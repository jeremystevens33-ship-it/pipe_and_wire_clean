import 'pipe_fill_file.dart';
import 'pw_report.dart';
import 'box_device.dart';

List<PwReportSection> pipeFillReportSections(PipeFillFile file) {
  final d = file.data, s = d['settings'] as Map, c = d['connections'] as Map;
  final r = d['results'] as Map? ?? {};
  final dimensionalSizing = (d['pipes'] as List)
      .expand((p) => p['wires'] as List)
      .any((w) => !const {
            '18 AWG',
            '16 AWG',
            '14 AWG',
            '12 AWG',
            '10 AWG',
            '8 AWG',
            '6 AWG'
          }.contains(w['size']));
  String value(String key, {String unit = ''}) =>
      r[key] is num ? '${(r[key] as num).toStringAsFixed(2)}$unit' : '--';
  final sections = <PwReportSection>[
    PwReportSection('Box and settings', [
      'Box: ${s['box'] ?? 'Not selected'}',
      if (dimensionalSizing)
        'Dimensional sizing applies for #4 AWG and larger. Review Box Design Details for pull/entry spacing; volume percentage is not a sizing check.'
      else
        'Box volume: ${value('totalBoxVolume', unit: ' in³')} / ${value('maxBoxVolume', unit: ' in³')} | ${value('boxFillPercent', unit: '% of capacity')}',
      'Devices: ${s['devices']} | Clamps: ${s['clamps']} | Support fitting types: ${s['supports']} | Terminal blocks: ${s['terminals']}',
      'Mud ring: ${s['mud'] ?? 'None'} | Extension: ${s['extension'] ?? 'None'} x ${s['extensionCount']}',
      'Ambient: ${s['ambient'] ?? 'Not selected'} | Active pipe: ${(s['active'] as int) + 1}',
      'Selected wire: ${s['wire'] ?? 'Not selected'} ${s['material']} ${s['insulation'] ?? ''}',
      'Voltage drop inputs: ${s['voltage']}V, ${s['threePhase'] == true ? '3-phase' : '1-phase'}, ${s['length']} ft, ${s['load'] == 0 ? 'Auto load' : '${s['load']} A'}',
      'Active-pipe selected-wire result: ampacity ${value('newAmpacity', unit: ' A')}, breaker ${r['finalBreakerSize'] ?? '--'} A; voltage drop ${value('voltageDrop', unit: ' V')} (${value('voltageDropPercent', unit: '%')})',
    ])
  ];
  final names = <String, String>{};
  final pipes = d['pipes'] as List;
  for (var i = 0; i < pipes.length; i++) {
    final p = pipes[i] as Map, wires = p['wires'] as List;
    final counts = <String, int>{};
    final lines = <String>[];
    for (final w in wires.cast<Map>()) {
      final role = w['role'] as String;
      final n = counts.update(role, (n) => n + 1, ifAbsent: () => 1);
      final name = 'P${i + 1}-$role$n';
      names[w['id']] = name;
      final circuits = (c['circuits'] as Map)[w['id']] as List? ?? [];
      final panel = (c['panels'] as Map)[w['id']] as String? ?? '';
      lines.add('$name | ${w['size']} ${w['material']} ${w['insulation']}'
          '${panel.isEmpty ? '' : ' | Panel $panel'}${circuits.isEmpty ? '' : ' | C${circuits.join('/')}'}'
          '${role == 'G' ? ' | Ground' : ' | ${w['cc'] ? 'Counts for derating' : 'Not counted for derating'}'}'
          ' | ${w['use'] == 'longLoop' ? 'Long loop' : w['use'] == 'pullThrough' ? 'Pass through' : 'Splice / termination'}');
    }
    final pr = (d['pipeResults'] as Map? ?? {})[p['id']] as Map?;
    sections.add(PwReportSection(
        'Pipe ${i + 1}: ${p['size'] ?? 'Size not selected'}" ${(p['type'] as String).toUpperCase()}',
        [
          '${wires.length} conductors${pr == null ? '' : ' | ${(pr['conduitFillPercent'] as num).toStringAsFixed(1)}% of allowed conduit fill'}',
          'Pull: ${p['pull']} | Entry wall: ${p['side']}',
          if (lines.isEmpty) 'Empty pipe',
          ...lines,
        ]));
  }
  final connections = <String>[];
  for (final group in c['splices'] as List) {
    connections.add(
        'Splice: ${(group as List).map((id) => names[id] ?? id).join(' + ')}');
  }
  final seen = <String>{};
  for (final w in pipes.expand((p) => p['wires'] as List).cast<Map>()) {
    if (w['partner'] != null && seen.add(w['id'])) {
      seen.add(w['partner']);
      connections
          .add('Pass through: ${names[w['id']]} to ${names[w['partner']]}');
    }
  }
  sections.add(PwReportSection('Connections', [
    if (connections.isEmpty) 'No explicit splice/pass-through groups saved.',
    ...connections,
    'Ground display: ${c['groundBar'] == true ? 'Ground bar' : 'Grouped splice'}',
    'Separate entering/spliced ends retain their conductor allowances. A linked unbroken pass-through is counted once.',
  ]));
  if (s['devices'] > 0)
    sections.add(PwReportSection('Device destinations', [
      for (var i = 0; i < s['devices']; i++)
        'D${i + 1}: ${BoxDeviceKind.values.byName(c['deviceKinds'][i.toString()] ?? 'light').label}',
      for (final link in c['deviceLinks'])
        '${link['pigtail'] ? 'Pigtail from splice at' : 'Wire'} ${names[link['wire']] ?? link['wire']} to D${link['device'] + 1}'
        '${c['deviceKinds'][link['device'].toString()] == 'switchDevice' && (link['switchLeg'] ?? 0) > 0 ? ' · switch leg ${link['switchLeg']} (${link['switchLeg'] == 1 ? 'pink' : 'purple'})' : ''}',
      if ((c['deviceLinks'] as List).isEmpty) 'No device connections assigned.',
      'Direct pipe wires and outgoing switch legs retain their conductor allowances. Inside-only pigtails add no conductor allowance; the device/yoke allowance is separate.',
      if (c['showDevices'] == false)
        'Device symbols hidden; connections retained.',
    ]));
  return sections;
}
