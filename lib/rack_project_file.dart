import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'bending_data.dart' show Bender;
import 'rack_branches.dart';
import 'rack_state.dart';

/// A rack handoff uses the same .pw envelope as other Pipe & Wire files.
class RackProjectFile {
  const RackProjectFile._(
      this.id, this.name, this.created, this._payload, this.contents);

  static const _kind = 'rack_project';
  static const _format = 'pipe-and-wire';
  static const _maxBytes = 1024 * 1024;
  final String id;
  final String name;
  final DateTime created;
  final Map<String, dynamic> _payload;
  final String contents;

  String get filename {
    final cleaned = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final label = cleaned.isEmpty
        ? 'rack'
        : cleaned.substring(0, min(cleaned.length, 48));
    return '$label.pw';
  }

  factory RackProjectFile.create(String name, RackBranches workspace,
      {Set<Object> expandedStages = const {}}) {
    final random = Random.secure();
    final id = List.generate(
            16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
    final stageIds = <Object, int>{};
    int idForStage(Object stage) =>
        stageIds.putIfAbsent(stage, () => stageIds.length);
    return RackProjectFile.decode(jsonEncode({
      'format': _format,
      'version': 1,
      'kind': _kind,
      'id': id,
      'created': DateTime.now().toUtc().toIso8601String(),
      'payload': {
        'name': name.trim(),
        'activeRack': workspace.active,
        'expandedStages': [
          for (final (index, stage)
              in workspace.branches[workspace.active].rack.runSequence.indexed)
            if (expandedStages.contains(stage.id)) index,
        ],
        'racks': [
          for (final branch in workspace.branches)
            {
              'name': branch.name,
              'spacing': branch.spacing,
              'centerToCenter': branch.centerToCenter,
              'conduitType': branch.conduitType,
              'strutLength': branch.strutLength,
              'benders': branch.benders
                  .map((key, bender) => MapEntry(key, bender.toJson())),
              'state': branch.rack.toProjectJson(idForStage),
            },
        ],
      },
    }));
  }

  static bool isRackFile(String contents) {
    try {
      final data = jsonDecode(contents);
      return data is Map && data['format'] == _format && data['kind'] == _kind;
    } on FormatException {
      return false;
    }
  }

  factory RackProjectFile.decode(String contents) {
    if (contents.length > _maxBytes ||
        utf8.encode(contents).length > _maxBytes) {
      throw const FormatException('Rack file is too large (maximum 1 MB).');
    }
    final data = jsonDecode(contents);
    if (data is! Map || data['format'] != _format || data['kind'] != _kind) {
      throw const FormatException('Choose a Rack Builder .pw file.');
    }
    if (data['version'] != 1) {
      throw const FormatException(
          'This rack needs a newer version of Pipe & Wire.');
    }
    final id = data['id'];
    final timestamp = data['created'];
    final created = timestamp is String ? DateTime.tryParse(timestamp) : null;
    final payload = data['payload'];
    final name = payload is Map ? payload['name'] : null;
    if (id is! String ||
        !RegExp(r'^[a-f0-9]{32}$').hasMatch(id) ||
        name is! String ||
        name.trim().isEmpty ||
        name.length > 80 ||
        created == null ||
        payload is! Map<String, dynamic>) {
      throw const FormatException('Invalid rack file details.');
    }
    return RackProjectFile._(id, name, created, payload, contents);
  }

  RackBranches restore() {
    final branches = <RackBranch>[];
    try {
      final racks = _payload['racks'] as List;
      final active = _payload['activeRack'] as int;
      if (racks.isEmpty ||
          active < 0 ||
          active >= racks.length ||
          !_numbersAreFinite(racks)) {
        throw const FormatException('Invalid rack project.');
      }
      final names = <String>{};
      for (final raw in racks) {
        final data = raw as Map<String, dynamic>;
        final name = data['name'] as String;
        final spacing = (data['spacing'] as num).toDouble();
        final strut = (data['strutLength'] as num).toDouble();
        final conduitType = data['conduitType'] as String;
        if (name.trim().isEmpty ||
            !names.add(name.toLowerCase()) ||
            spacing < 0 ||
            strut < 0 ||
            !const ['EMT', 'RMC', 'Rigid'].contains(conduitType)) {
          throw const FormatException('Invalid rack layout.');
        }
        final centerToCenter = data['centerToCenter'] as bool;
        final benders = (data['benders'] as Map<String, dynamic>).map(
            (key, bender) =>
                MapEntry(key, Bender.fromJson(bender as Map<String, dynamic>)));
        final rack =
            RackState.fromProjectJson(data['state'] as Map<String, dynamic>);
        branches.add(RackBranch(
            name: name,
            rack: rack,
            spacing: spacing,
            centerToCenter: centerToCenter,
            conduitType: conduitType,
            benders: benders,
            strutLength: strut));
      }
      expandedStageIds(branches[active].rack);
      return RackBranches(branches.first)
        ..projectName = name
        ..branches.addAll(branches.skip(1))
        ..active = active;
    } catch (_) {
      for (final branch in branches) {
        branch.rack.dispose();
      }
      throw const FormatException(
          'This Rack Builder file is incomplete or damaged.');
    }
  }

  Set<Object> expandedStageIds(RackState rack) => {
        for (final index
            in (_payload['expandedStages'] as List? ?? const []).cast<int>())
          rack.runSequence[index].id,
      };

  static bool _numbersAreFinite(Object? value) {
    if (value is num) return value.isFinite;
    if (value is List) return value.every(_numbersAreFinite);
    if (value is Map) return value.values.every(_numbersAreFinite);
    return true;
  }
}

class RackProjectStore {
  static const _key = 'rack_builder_saved_projects_v1';

  static Future<List<RackProjectFile>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return [
      for (final contents in prefs.getStringList(_key) ?? const <String>[])
        RackProjectFile.decode(contents),
    ];
  }

  static Future<void> save(RackProjectFile project) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = prefs.getStringList(_key) ?? [];
    if (!await prefs.setStringList(_key, [project.contents, ...entries])) {
      throw StateError('Could not save the rack on this device.');
    }
  }
}
