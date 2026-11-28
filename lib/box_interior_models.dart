import 'package:flutter/material.dart';
import 'box_conductor_uses.dart';

class BoxInteriorWire {
  const BoxInteriorWire(
      {required this.label,
      required this.role,
      this.id = '',
      this.matchKey = '',
      this.use = BoxConductorUse.spliceOrTermination,
      this.partnerId});
  final String label, role, id, matchKey;
  final BoxConductorUse use;
  final String? partnerId;
  Color get color => role == 'G'
      ? const Color(0xFF65CF80)
      : role == 'N'
          ? const Color(0xFFF1F1F1)
          : const Color(0xFFC9B18A);
}

class BoxInteriorPipe {
  const BoxInteriorPipe(
      {required this.id, required this.label, required this.wires});
  final String id, label;
  final List<BoxInteriorWire> wires;
}
