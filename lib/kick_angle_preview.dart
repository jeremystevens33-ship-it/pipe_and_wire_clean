import 'package:flutter/material.dart';
import 'kick_angle_options.dart';

class KickAnglePreview extends StatefulWidget {
  final List<KickAngleOption> options;
  final double currentAngle;
  final String Function(double) formatLength;
  final ValueChanged<KickAngleOption> onApply;
  final String Function(KickAngleOption)? previewText;
  final String? scopeLabel;
  const KickAnglePreview(
      {super.key,
      required this.options,
      required this.currentAngle,
      required this.formatLength,
      this.previewText,
      this.scopeLabel,
      required this.onApply});
  @override
  State<KickAnglePreview> createState() => _KickAnglePreviewState();
}

class _KickAnglePreviewState extends State<KickAnglePreview> {
  bool _expanded = false;
  KickAngleOption? _selected;
  String angle(double value) =>
      '${value == value.roundToDouble() ? value.toInt() : value}°';
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: OutlinedButton.icon(
            key: const ValueKey('kick-angle-toggle'),
            onPressed: () => setState(() {
                  _expanded = !_expanded;
                  _selected = null;
                }),
            icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
            label: const Text('Try another angle'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.amber,
              backgroundColor: const Color(0xFF333028),
              minimumSize: const Size(0, 48),
              side: const BorderSide(color: Color(0xFFC8C8C8), width: 1.3),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            )),
        ),
        if (_expanded) ...[
          if (widget.scopeLabel case final label?)
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          Text(
              'Current angle: ${angle(widget.currentAngle)}',
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 2, children: [
            for (final option in widget.options)
              Tooltip(
                  message: option.reason ?? option.clearanceAdvisory ??
                      'Preview ${angle(option.angle)}',
                  child: ChoiceChip(
                      key: ValueKey('kick-angle-${option.angle}'),
                      label: Text(angle(option.angle)),
                      selected: _selected?.angle == option.angle,
                      onSelected: option.enabled
                          ? (_) => setState(() => _selected = option)
                          : null,
                      selectedColor: option.clearanceAdvisory == null
                          ? const Color(0xFF20533F) : const Color(0xFF54401E),
                      backgroundColor: option.clearanceAdvisory == null
                          ? const Color(0xFF182B23) : const Color(0xFF342A18),
                      disabledColor: const Color(0xFF333333),
                      labelStyle: TextStyle(
                          color: option.enabled
                              ? (option.clearanceAdvisory == null
                                  ? Colors.greenAccent : Colors.amber)
                              : Colors.white38),
                      side: BorderSide(
                          color: option.enabled
                              ? (option.clearanceAdvisory == null
                                  ? Colors.greenAccent : Colors.amber)
                              : Colors.white24))),
          ]),
          if (!widget.options.any((o) => o.enabled))
            const Text(
                'No listed angle clears these checks. Review the measurements or plan a different piece.',
                style: TextStyle(color: Colors.amber, fontSize: 13)),
          if (_selected case final option?) ...[
            const SizedBox(height: 6),
            if (option.clearanceAdvisory case final advisory?)
              Text(advisory, style: const TextStyle(color: Colors.amber, fontSize: 13)),
            Text(
                widget.previewText?.call(option) ??
                'End of 90 to start of kick: ${widget.formatLength(option.curveGap)}\n'
                'Leg length after kick: ${widget.formatLength(option.straightAfterKick)}\n'
                'A · Stub ${widget.formatLength(option.markA)}\n'
                'B · Kick ${widget.formatLength(option.markB)}\n'
                'C · Cut ${widget.formatLength(option.cutLength)}',
                key: const ValueKey('kick-angle-preview'),
                style: const TextStyle(color: Colors.white, fontSize: 14)),
            const SizedBox(height: 4),
          ],
          const Text(
              'These options leave at least 12″ of straight leg after the kick as an extra planning margin. '
              'That is not a verified grip requirement for your bender. '
              'Check its instructions for grip and bending clearance.',
              style: TextStyle(color: Colors.white70, fontSize: 12)),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(
                key: const ValueKey('kick-angle-cancel'),
                onPressed: () => setState(() {
                      _expanded = false;
                      _selected = null;
                    }),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.white70))),
            Flexible(
                child: OutlinedButton(
                    key: const ValueKey('kick-angle-apply'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.greenAccent,
                      disabledForegroundColor: Colors.white38,
                      backgroundColor: _selected == null
                          ? const Color(0xFF333333) : const Color(0xFF20533F),
                      minimumSize: const Size(0, 48),
                      side: BorderSide(color: _selected == null
                          ? Colors.white24 : Colors.greenAccent, width: 1.3),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _selected == null
                        ? null
                        : () => widget.onApply(_selected!),
                    child: Text(_selected == null
                        ? 'Use angle'
                        : 'Use ${angle(_selected!.angle)}'))),
          ]),
        ],
      ]);
}
