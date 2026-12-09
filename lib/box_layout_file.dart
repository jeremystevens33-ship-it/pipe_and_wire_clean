import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Box layouts share the .pw envelope, but never decode as crew/board updates.
class BoxLayoutFile {
  BoxLayoutFile._(this.id, this.created, this.layout);
  final String id;
  final DateTime created;
  final Map<String, dynamic> layout;
  static const maxBytes = 1024 * 1024;

  factory BoxLayoutFile.create(Map<String, dynamic> layout) {
    final id = List.generate(
            16,
            (_) =>
                Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
    return BoxLayoutFile.decode(jsonEncode({
      'format': 'pipe-and-wire',
      'version': 1,
      'kind': 'box_layout',
      'id': id,
      'created': DateTime.now().toUtc().toIso8601String(),
      'payload': {'layoutVersion': 1, 'layout': layout},
    }));
  }
  String encode() => jsonEncode({
        'format': 'pipe-and-wire',
        'version': 1,
        'kind': 'box_layout',
        'id': id,
        'created': created.toIso8601String(),
        'payload': {'layoutVersion': 1, 'layout': layout},
      });

  factory BoxLayoutFile.decode(String text) {
    try {
      if (text.length > maxBytes || utf8.encode(text).length > maxBytes) {
        throw const FormatException('File is too large (maximum 1 MB).');
      }
      final value = jsonDecode(text);
      if (value is! Map ||
          value['format'] != 'pipe-and-wire' ||
          value['kind'] != 'box_layout') {
        throw const FormatException(
            'Choose a Box Layout .pw file. Job Board files open in Job Board.');
      }
      if (value['version'] != 1 ||
          value['payload'] is! Map ||
          value['payload']['layoutVersion'] != 1) {
        throw const FormatException(
            'This layout needs a newer version of Pipe & Wire.');
      }
      final id = value['id'];
      if (id is! String ||
          !RegExp(r'^[a-f0-9]{32}$').hasMatch(id) ||
          value['created'] is! String ||
          (value['created'] as String).length > 80) {
        throw const FormatException('Invalid layout file details.');
      }
      final created = DateTime.tryParse(value['created']);
      if (created == null)
        throw const FormatException('Invalid layout file date.');
      final raw = value['payload']['layout'];
      if (raw is! Map) throw const FormatException('Missing box layout.');
      final data = Map<String, dynamic>.from(raw);
      _validate(data);
      // Only recognized display preferences enter the editor.
      final view = data['view'] as Map;
      data['view'] = <String, dynamic>{
        for (final key in [
          'showStruts',
          'spacingCenters',
          'mainCenterToCenter'
        ])
          if (view[key] is bool) key: view[key],
        if (view['reference'] is int &&
            view['reference'] >= 0 &&
            view['reference'] <= 2)
          'reference': view['reference'],
      };
      return BoxLayoutFile._(id, created, data);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException(
          'This Box Layout file is incomplete or damaged.');
    }
  }

  static void _validate(Map<String, dynamic> d) {
    Never invalid() => throw const FormatException(
        'This Box Layout file has invalid dimensions or rows.');
    bool number(dynamic v, {bool positive = false}) =>
        v is num && v.isFinite && v >= (positive ? .0001 : 0) && v <= 10000;
    bool integer(dynamic v, int max) => v is int && v >= 0 && v <= max;
    double? inches(dynamic v) {
      if (v is! String || v.length > 32 || v.trim().isEmpty) return null;
      if (!RegExp(r'^\d+(?:\.\d+)?(?:\s+\d+/\d+)?$|^\d+/\d+$')
          .hasMatch(v.trim())) return null;
      var result = 0.0;
      for (final part in v.trim().split(RegExp(r'\s+'))) {
        final fraction = part.split('/');
        if (fraction.length == 2) {
          final divisor = double.parse(fraction[1]);
          if (divisor == 0) return null;
          result += double.parse(fraction[0]) / divisor;
        } else {
          result += double.parse(part);
        }
      }
      return result.isFinite ? result : null;
    }

    bool dimension(dynamic s, {bool positive = false}) =>
        number(inches(s), positive: positive);
    bool pipes(dynamic p) =>
        p is List &&
        p.isNotEmpty &&
        p.length <= 200 &&
        p.every((s) =>
            [.5, .75, 1, 1.25, 1.5, 2, 2.5, 3, 3.5, 4].contains(inches(s)));
    if (!dimension(d['width'], positive: true) ||
        !dimension(d['space']) ||
        !pipes(d['pipes']) ||
        !integer(d['type'], 2) ||
        !integer(d['fitting'], 2) ||
        !number(d['strutDepth']) ||
        !integer(d['strutCount'], 100) ||
        !number(d['depth']) ||
        !number(d['wall']) ||
        d['view'] is! Map) invalid();
    final rows = d['rows'];
    if (rows is! List ||
        rows.isEmpty ||
        rows.length > 100 ||
        !integer(d['active'], rows.length - 1)) invalid();
    final ids = <int>{};
    var count = 0;
    for (final r in rows) {
      if (r is! List ||
          r.length != 13 ||
          !integer(r[0], 1000000) ||
          !ids.add(r[0]) ||
          !pipes(r[1]) ||
          !dimension(r[2]) ||
          !integer(r[3], 2) ||
          !number(r[4]) ||
          !integer(r[5], 100) ||
          !number(r[6]) ||
          r[8] is! List ||
          (r[8] as List).length > 100 ||
          !(r[8] as List).every((v) => number(v, positive: true)) ||
          r[9] is! bool ||
          r[10] is! bool ||
          !number(r[11]) ||
          (r[12] != null && !number(r[12], positive: true))) invalid();
      final marks = r[7];
      if ((marks != null &&
              (marks is! List ||
                  marks.length != (r[1] as List).length ||
                  !marks.every(
                      (v) => v is num && v.isFinite && v.abs() <= 10000))) ||
          (r[9] == true && marks == null)) invalid();
      count += (r[1] as List).length;
      if (count > 4000) invalid();
    }
    final active = rows[d['active']];
    if (jsonEncode(d['pipes']) != jsonEncode(active[1]) ||
        d['type'] != active[3]) invalid();
  }
}

class BoxLayoutStore {
  static const _key = 'box_layout_files_v1';

  static Future<List<BoxLayoutFile>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? []).map(BoxLayoutFile.decode).toList();
  }

  static Future<void> save(BoxLayoutFile file) async {
    final files = await load();
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList(
        _key, [file.encode(), ...files.take(9).map((item) => item.encode())])) {
      throw StateError('Could not save this layout.');
    }
  }
}
