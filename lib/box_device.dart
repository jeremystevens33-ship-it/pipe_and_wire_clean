import 'box_app_dialog.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';

enum BoxDeviceKind { light, receptacle, switchDevice }

extension BoxDeviceKindDisplay on BoxDeviceKind {
  String get label => switch (this) {
        BoxDeviceKind.light => 'Light',
        BoxDeviceKind.receptacle => 'Receptacle',
        BoxDeviceKind.switchDevice => 'Switch',
      };
  IconData get icon => switch (this) {
        BoxDeviceKind.light => Icons.lightbulb_outline,
        BoxDeviceKind.receptacle => Icons.outlet_outlined,
        BoxDeviceKind.switchDevice => Icons.toggle_on_outlined,
      };
}

/// A destination for an existing wire, or a drawn pigtail from its splice.
/// This never adds a conductor to the box inventory.
class BoxDeviceLink {
  const BoxDeviceLink(this.device, this.wireId,
      {this.pigtail = false, this.switchLeg = 0});
  final int device;
  final String wireId;
  final bool pigtail;
  /// Zero is the feed/unassigned terminal; one and two identify switch legs.
  final int switchLeg;
  Color? get switchLegColor => switch (switchLeg) {
        1 => const Color(0xFFFF80AB),
        2 => const Color(0xFFB388FF),
        _ => null,
      };
  String get switchLegLabel => switch (switchLeg) {
        1 => 'Switch leg 1 · pink',
        2 => 'Switch leg 2 · purple',
        _ => 'Feed · keep wire color',
      };
  Map<String, dynamic> toJson() =>
      {'device': device, 'wire': wireId, 'pigtail': pigtail,
        if (switchLeg != 0) 'switchLeg': switchLeg};
  factory BoxDeviceLink.fromJson(Map value) =>
      BoxDeviceLink(value['device'], value['wire'], pigtail: value['pigtail'],
          switchLeg: value['switchLeg'] as int? ?? 0);
}

List<({int index, Rect rect})> boxDevicePositions(int count, Size size,
    {int page = 0, double bottomClearance = 0}) {
  final first = page * 4;
  final shown = math.min(4, count - first);
  if (shown <= 0) return [];
  final available = math.max(1.0, size.width - 80);
  final width = math.min(64.0, (available - (shown - 1) * 8) / shown);
  final start = (size.width - (width * shown + (shown - 1) * 8)) / 2 - 10;
  return [
    for (var i = 0; i < shown; i++)
      (
        index: first + i,
        rect: Rect.fromLTWH(start + i * (width + 8),
            size.height - 112 - bottomClearance, width, 88)
      )
  ];
}

class BoxDeviceSymbol extends StatelessWidget {
  const BoxDeviceSymbol(
      {super.key,
      required this.index,
      required this.kind,
      required this.onTap});
  final int index;
  final BoxDeviceKind kind;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      label: 'Device ${index + 1}: ${kind.label}',
      child: Material(
          color: Colors.transparent,
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(7),
              child: Column(children: [
                Expanded(
                    child: Container(
                        alignment: Alignment.center,
                        width: double.infinity,
                        decoration: BoxDecoration(
                            color: const Color(0xFF30383D),
                            borderRadius: BorderRadius.circular(7),
                            border:
                                Border.all(color: Colors.white70, width: 1.5)),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                                width: 46,
                                height: 52,
                                child: CustomPaint(
                                    painter: _DeviceGlyph(kind)))))),
                const SizedBox(height: 4),
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('D${index + 1} · ${kind.label}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold))),
              ]))));
}

/// Simple device drawings remain legible without relying on an icon font.
class _DeviceGlyph extends CustomPainter {
  const _DeviceGlyph(this.kind);
  final BoxDeviceKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 46, size.height / 52);
    final outline = Paint()
      ..color = const Color(0xFFE7E5D8)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (kind == BoxDeviceKind.light) {
      canvas.drawPath(
          Path()
            ..moveTo(17, 35)
            ..lineTo(17, 31)
            ..cubicTo(17, 27, 10, 25, 10, 17)
            ..cubicTo(10, 1, 36, 1, 36, 17)
            ..cubicTo(36, 25, 29, 27, 29, 31)
            ..lineTo(29, 35)
            ..close(),
          outline);
      canvas.drawLine(const Offset(17, 40), const Offset(29, 40), outline);
      canvas.drawLine(const Offset(19, 45), const Offset(27, 45), outline);
      canvas.drawPath(
          Path()
            ..moveTo(23, 34)
            ..lineTo(23, 22)
            ..moveTo(19, 19)
            ..lineTo(23, 23)
            ..lineTo(27, 19),
          outline);
    } else {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(7, 2, 32, 48), const Radius.circular(4)),
          Paint()..color = const Color(0xFFE7E5D8));
      final dark = Paint()
        ..color = const Color(0xFF30383D)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      for (final y in [6.0, 46.0]) {
        canvas.drawCircle(Offset(23, y), 1, dark);
      }
      if (kind == BoxDeviceKind.receptacle) {
        for (final y in [13.0, 29.0]) {
          canvas.drawLine(Offset(18, y), Offset(18, y + 5), dark);
          canvas.drawLine(Offset(28, y), Offset(28, y + 5), dark);
          canvas.drawCircle(Offset(23, y + 10), 1.8, dark);
        }
      } else {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(15, 13, 16, 26), const Radius.circular(2)),
            dark);
        canvas.drawLine(const Offset(19, 20), const Offset(27, 20), outline);
        canvas.drawLine(const Offset(19, 22), const Offset(19, 30), outline);
        canvas.drawLine(const Offset(27, 22), const Offset(27, 30), outline);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DeviceGlyph oldDelegate) => oldDelegate.kind != kind;
}

Future<(int, BoxDeviceKind, int)?> chooseBoxDevice(
    BuildContext context, int count, Map<int, BoxDeviceKind> kinds,
    {bool connecting = true, int initial = 0,
      bool allowSwitchLeg = true, int initialSwitchLeg = 0}) async {
  if (count < 1) return null;
  var index = initial.clamp(0, count - 1);
  var kind = kinds[index] ?? BoxDeviceKind.light;
  var switchLeg = initialSwitchLeg;
  return showDialog<(int, BoxDeviceKind, int)>(
      context: context,
      builder: (dialog) => StatefulBuilder(
          builder: (dialog, update) => BoxAppDialog(
                title: Text(connecting ? 'Connect to device' : 'Devices',
                    style: const TextStyle(color: Colors.white)),
                backgroundColor: const Color(0xFF242424),
                content: SizedBox(
                    width: 320,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (count > 1)
                        DropdownButton<int>(
                            key: const ValueKey('box-device-destination'),
                            isExpanded: true,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16),
                            dropdownColor: const Color(0xFF303030),
                            menuMaxHeight: 240,
                            value: index,
                            items: [
                              for (var i = 0; i < count; i++)
                                DropdownMenuItem(
                                    value: i, child: Text('Device ${i + 1}'))
                            ],
                            onChanged: (value) => update(() {
                                  index = value!;
                                  kind = kinds[index] ?? BoxDeviceKind.light;
                                })),
                      DropdownButton<BoxDeviceKind>(
                          key: const ValueKey('box-device-kind'),
                          isExpanded: true,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16),
                          dropdownColor: const Color(0xFF303030),
                          value: kind,
                          items: [
                            for (final type in BoxDeviceKind.values)
                              DropdownMenuItem(
                                  value: type,
                                  child: Row(children: [
                                    Icon(type.icon,
                                        size: 22, color: Colors.white70),
                                    const SizedBox(width: 10),
                                    Text(type.label)
                                  ]))
                          ],
                          onChanged: (value) => update(() => kind = value!)),
                      if (connecting && allowSwitchLeg &&
                          kind == BoxDeviceKind.switchDevice)
                        DropdownButton<int>(
                            key: const ValueKey('box-device-switch-leg'),
                            isExpanded: true,
                            value: switchLeg,
                            dropdownColor: const Color(0xFF303030),
                            style: const TextStyle(color: Colors.white, fontSize: 16),
                            items: [
                              for (var leg = 0; leg <= 2; leg++)
                                DropdownMenuItem(value: leg,
                                    child: Text(BoxDeviceLink(0, '', switchLeg: leg)
                                        .switchLegLabel))
                            ],
                            onChanged: (value) => update(() => switchLeg = value!)),
                      const SizedBox(height: 8),
                      const Text(
                          'A wire entering from a pipe counts once, even when it lands directly on the device. An inside-only pigtail adds no conductor allowance.',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 8),
                      const Text('Device allowance is set in Details.',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 13)),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Cancel')),
                  TextButton(
                      key: const ValueKey('box-device-connect-confirm'),
                      onPressed: () => Navigator.pop(dialog, (index, kind,
                          allowSwitchLeg && kind == BoxDeviceKind.switchDevice
                              ? switchLeg : 0)),
                      child: Text(connecting ? 'Connect' : 'Show'))
                ],
              )));
}
