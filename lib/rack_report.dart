import 'rack_branches.dart';
import 'rack_state.dart';
import 'pw_report.dart';

List<PwReportSection> rackReportSections(RackBranches workspace) {
  final m = workspace.materials;
  return [
    PwReportSection('Project materials', [
      '${m.sticks} stock sticks | ${m.footage} ft | ${m.couplings} couplings | ${m.fittings} fittings',
      'Shared upstream stages are counted once in the project total. Marks below are saved stage values.'
    ]),
    for (final branch in workspace.branches) ...[
      PwReportSection(branch.name, [
        '${branch.conduitType} | ${branch.rack.allConduits.map((p) => '${p.size}"').join(', ')}',
        'Spacing: ${RackState.inchFmt(branch.spacing)} ${branch.centerToCenter ? 'center to center' : 'edge to edge'} | Strut: ${RackState.inchFmt(branch.strutLength)}',
        if (branch.rack.runSequence.isEmpty) 'No committed stages.',
      ]),
      for (final stage in branch.rack.runSequence)
        PwReportSection(stage.label, [
          '${stage.type.name} | Length ${RackState.inchFmt(stage.length)} | ${stage.multiplier} pipe(s)${stage.direction == null ? '' : ' | ${stage.direction}'}',
          if (stage.savedResult != null) ...[
            'Mode: ${stage.savedResult!.mode} | ${stage.savedResult!.inputs.entries.map((e) => '${e.key}: ${RackState.inchFmt(e.value)}').join(' | ')}',
            for (final (i, p) in stage.savedResult!.pipes.indexed)
              'Pipe ${i + 1} ${p.size}" ${p.conduitType}: A ${RackState.inchFmt(p.markA)}, B ${RackState.inchFmt(p.markB)}, C ${RackState.inchFmt(p.markC)}, D ${RackState.inchFmt(p.markD)} | ${p.angle} deg | Measure from ${p.measureFromTail ? 'tail' : 'start'} | ${p.bender ?? 'Bender not recorded'}',
          ],
        ]),
    ],
  ];
}
