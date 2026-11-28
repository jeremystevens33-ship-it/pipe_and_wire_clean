import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'wire_data.dart';

class PipeFillFile {
  const PipeFillFile._(this.id, this.created, this.data);
  final String id;
  final DateTime created;
  final Map<String, dynamic> data;
  static const maxBytes = 1024 * 1024;
  String get filename => 'pipe-box-fill-${id.substring(0, 8)}.pw';
  String get label =>
      '${data['settings']['box'] ?? 'Box not selected'} · ${(data['pipes'] as List).length} pipes';
  static bool isFile(String text) {
    try {
      final value = jsonDecode(text);
      return value is Map &&
          value['format'] == 'pipe-and-wire' &&
          value['kind'] == 'pipe_box_fill';
    } on FormatException {
      return false;
    }
  }

  factory PipeFillFile.create(Map<String, dynamic> data) =>
      PipeFillFile.decode(jsonEncode({
        'format': 'pipe-and-wire',
        'version': 2,
        'kind': 'pipe_box_fill',
        'id': List.generate(
            16,
            (_) => Random.secure()
                .nextInt(256)
                .toRadixString(16)
                .padLeft(2, '0')).join(),
        'created': DateTime.now().toUtc().toIso8601String(),
        'payload': data,
      }));
  String encode() => jsonEncode({
        'format': 'pipe-and-wire',
        'version': 2,
        'kind': 'pipe_box_fill',
        'id': id,
        'created': created.toUtc().toIso8601String(),
        'payload': data
      });

  factory PipeFillFile.decode(String text) {
    try {
      if (text.length > maxBytes || utf8.encode(text).length > maxBytes)
        throw const FormatException('File is too large (maximum 1 MB).');
      final raw = jsonDecode(text);
      if (raw is! Map ||
          raw['format'] != 'pipe-and-wire' ||
          raw['kind'] != 'pipe_box_fill') {
        throw const FormatException('Choose a Pipe & Box Fill .pw file.');
      }
      if (raw['version'] != 1 && raw['version'] != 2)
        throw const FormatException(
            'This file needs a newer version of Pipe & Wire.');
      if (raw['id'] is! String ||
          !RegExp(r'^[a-f0-9]{32}$').hasMatch(raw['id']) ||
          raw['created'] is! String)
        throw const FormatException('Invalid file details.');
      final created = DateTime.tryParse(raw['created']);
      if (created == null || raw['payload'] is! Map)
        throw const FormatException('Invalid file date or contents.');
      final data = Map<String, dynamic>.from(raw['payload']);
      if (data['connections'] is Map) {
        final connections = Map<String, dynamic>.from(data['connections']);
        connections.putIfAbsent('showDevices', () => true);
        connections.putIfAbsent('deviceKinds', () => <String, dynamic>{});
        connections.putIfAbsent('deviceLinks', () => <dynamic>[]);
        data['connections'] = connections;
      }
      _validate(data);
      return PipeFillFile._(raw['id'], created, data);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException(
          'This Pipe & Box Fill file is incomplete or damaged.');
    }
  }

  static void _validate(Map<String, dynamic> d) {
    Never invalid() => throw const FormatException(
        'Invalid Pipe & Box Fill inventory or connection data.');
    bool number(dynamic n, double max) =>
        n is num && n.isFinite && n >= 0 && n <= max;
    bool text(dynamic s) => s is String && s.isNotEmpty && s.length <= 120;
    bool optional(dynamic s, Iterable<String> choices) =>
        s == null || s is String && choices.contains(s);
    if (d['pipes'] is! List ||
        d['pipes'].isEmpty ||
        d['pipes'].length > 200 ||
        d['settings'] is! Map ||
        d['connections'] is! Map) invalid();
    final s = d['settings'] as Map, c = d['connections'] as Map;
    final wires = <String, Map>{},
        pipeFor = <String, String>{},
        pipeIds = <String>{};
    final insulation = ConduitDB.wireAreas.values.expand((m) => m.keys).toSet();
    for (final p in d['pipes'] as List) {
      if (p is! Map ||
          !text(p['id']) ||
          !pipeIds.add(p['id']) ||
          !optional(p['size'], ConduitDB.emtTotalArea.keys) ||
          !['emt', 'rmc'].contains(p['type']) ||
          !['straight', 'angle'].contains(p['pull']) ||
          !['top', 'bottom', 'left', 'right', 'back'].contains(p['side']) ||
          p['wires'] is! List) invalid();
      for (final w in p['wires'] as List) {
        if (w is! Map ||
            !text(w['id']) ||
            wires.containsKey(w['id']) ||
            wires.length >= 5000 ||
            !ConduitDB.wireVolumes.containsKey(w['size']) ||
            !insulation.contains(w['insulation']) ||
            !['copper', 'aluminum'].contains(w['material']) ||
            !['H', 'N', 'G'].contains(w['role']) ||
            w['cc'] is! bool ||
            !['spliceOrTermination', 'pullThrough', 'longLoop']
                .contains(w['use']) ||
            w['partner'] != null && !text(w['partner'])) invalid();
        wires[w['id']] = w;
        pipeFor[w['id']] = p['id'];
      }
    }
    for (final entry in wires.entries) {
      final w = entry.value, peer = wires[w['partner']];
      if (w['partner'] != null &&
          (w['use'] != 'pullThrough' ||
              peer == null ||
              peer['partner'] != entry.key ||
              peer['use'] != 'pullThrough' ||
              pipeFor[entry.key] == pipeFor[w['partner']] ||
              w['role'] == 'G' ||
              ['role', 'size', 'material', 'insulation']
                  .any((k) => w[k] != peer[k]))) invalid();
    }
    if (s['volumes'] is! Map ||
        s['volumes'].length > 200 ||
        s['volumes']
            .entries
            .any((e) => !text(e.key) || !number(e.value, 1000000000)) ||
        s['box'] != null && !s['volumes'].containsKey(s['box']) ||
        !optional(s['wire'], ConduitDB.wireVolumes.keys) ||
        !optional(s['insulation'], insulation) ||
        !['copper', 'aluminum'].contains(s['material']) ||
        !optional(s['mud'], ConduitDB.mudRingVolumes.keys) ||
        !optional(s['extension'], ConduitDB.extensionRingVolumes.keys) ||
        !optional(s['ambient'],
            ConduitDB.temperatureCorrectionFactors['90C']!.keys) ||
        s['active'] is! int ||
        s['active'] < 0 ||
        s['active'] >= pipeIds.length ||
        ![
          'pipe',
          'box',
          'wire',
          'insulation',
          'ambientTemp',
          'boxSetup',
          'free'
        ].contains(s['step']) ||
        ['devices', 'clamps', 'supports', 'terminals', 'extensionCount']
            .any((k) => s[k] is! int || !number(s[k], 1000)) ||
        ['setup', 'neutralPrompt', 'neutralCC', 'threePhase']
            .any((k) => s[k] is! bool) ||
        !number(s['length'], 100000) ||
        !number(s['load'], 100000) ||
        !number(s['voltage'], 10000) ||
        s['voltage'] == 0) invalid();
    if (!['lowVoltage', 'highVoltage'].contains(c['system']) ||
        c['groundBar'] is! bool ||
        c['showInterior'] is! bool ||
        ['circuits', 'panels', 'colors'].any((k) => c[k] is! Map) ||
        c['splices'] is! List ||
        c['splices'].length > wires.length) invalid();
    for (final entry in c['circuits'].entries) {
      if (!wires.containsKey(entry.key) ||
          entry.value is! List ||
          entry.value.length > 42 ||
          entry.value.any((n) => n is! int || n < 1 || n > 42)) invalid();
    }
    for (final entry in c['panels'].entries) {
      if (!wires.containsKey(entry.key) ||
          entry.value is! String ||
          entry.value.length > 100) invalid();
    }
    for (final entry in c['colors'].entries) {
      if (!wires.containsKey(entry.key) ||
          entry.value is! int ||
          !number(entry.value, 0xFFFFFFFF)) invalid();
    }
    final spliced = <String>{};
    for (final ids in c['splices']) {
      if (ids is! List ||
          ids.length < 2 ||
          ids.any((id) => !wires.containsKey(id) || !spliced.add(id)) ||
          ids.map((id) => wires[id]!['role']).toSet().length != 1 ||
          ids.any((id) => wires[id]!['use'] != 'spliceOrTermination'))
        invalid();
    }
    if (c['showDevices'] is! bool ||
        c['deviceKinds'] is! Map ||
        c['deviceLinks'] is! List ||
        c['deviceLinks'].length > 10000) invalid();
    for (final entry in c['deviceKinds'].entries) {
      final index = int.tryParse(entry.key.toString());
      if (index == null ||
          entry.key != index.toString() ||
          index < 0 ||
          index >= s['devices'] ||
          !['light', 'receptacle', 'switchDevice'].contains(entry.value))
        invalid();
    }
    final destinations = <String>{}, direct = <String>{};
    for (final link in c['deviceLinks']) {
      if (link is! Map ||
          link['device'] is! int ||
          link['device'] < 0 ||
          link['device'] >= s['devices'] ||
          !wires.containsKey(link['wire']) ||
          link['pigtail'] is! bool) invalid();
      if (link.containsKey('switchLeg') &&
          (link['switchLeg'] is! int ||
              link['switchLeg'] < 0 || link['switchLeg'] > 2)) {
        invalid();
      }
      final wire = wires[link['wire']]!;
      final inSplice =
          (c['splices'] as List).any((g) => (g as List).contains(link['wire']));
      if (!destinations.add('${link['device']}|${link['wire']}') ||
          (link['pigtail']
              ? wire['role'] != 'G' && !inSplice
              : wire['role'] == 'G' ||
                  wire['use'] != 'spliceOrTermination' ||
                  inSplice ||
                  !direct.add(link['wire']))) invalid();
    }
  }
}

class PipeFillStore {
  static const key = 'pipe_box_fill_files_v1';
  static Future<List<PipeFillFile>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(key) ?? []).map(PipeFillFile.decode).toList();
  }

  static Future<void> save(PipeFillFile file) async {
    final files = await load();
    files.removeWhere((f) => f.id == file.id);
    files.insert(0, file);
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList(
        key, files.take(10).map((f) => f.encode()).toList()))
      throw StateError('Could not save this file.');
  }
}
