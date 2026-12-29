import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bender_catalog.dart';

/// A preference for NEW work, never a replacement for a saved calculation.
/// Store identity only; resolve current catalog/custom values when reopening.
class RememberedBenderSetup {
  static const storageKey = 'last_bending_setup_v1';
  static int _saveRevision = 0;

  static Bender? resolve({required String? brand, required String? size,
    required ConduitType type, Iterable<Bender> custom = const [], String? model}) {
    if (brand == null || size == null) return null;
    final key = double.tryParse(size)?.toString() ?? size;
    final matches = [...custom, ...benderDatabase].where((b) =>
      b.brand == brand && b.conduitSize == key && b.conduitType == type &&
      (model == null || (b.model ?? b.brand) == model)).toList();
    return matches.length == 1 ? matches.single : null;
  }

  static Future<Bender?> load({Iterable<Bender> custom = const []}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return resolve(brand: data['brand'] as String, size: data['size'] as String,
        type: ConduitType.values.byName(data['type'] as String),
        model: data['model'] as String?, custom: custom);
    } catch (_) {
      return null;
    }
  }

  static Future<void> remember(Bender bender) async {
    final revision = ++_saveRevision;
    final value = jsonEncode({'brand': bender.brand, 'model': bender.model ?? bender.brand,
      'size': bender.conduitSize, 'type': bender.conduitType.name});
    try {
      final prefs = await SharedPreferences.getInstance();
      if (revision != _saveRevision) return;
      if (prefs.getString(storageKey) != value) await prefs.setString(storageKey, value);
    } catch (_) {
      // A preference-write failure must not interrupt the calculation.
    }
  }
}

/// The stored setup is a suggestion. Only a selection in the current
/// workflow may supply a brand automatically when changing sizes.
mixin RemembersBenderSetup<T extends StatefulWidget> on State<T> {
  Bender? previousBenderSetup;
  Bender? currentBenderSetup;
  String? lastBenderBrand;

  Future<void> loadPreviousBenderSetup(Iterable<Bender> custom) async {
    final previous = await RememberedBenderSetup.load(custom: custom);
    if (!mounted || previous == null || previousBenderSetup != null || currentBenderSetup != null) return;
    setState(() => previousBenderSetup = previous);
  }

  void clearActiveBenderSetup() {
    currentBenderSetup = null;
    lastBenderBrand = null;
  }

  void forgetDeletedBender(String brand) {
    if (previousBenderSetup?.brand == brand) previousBenderSetup = null;
    if (lastBenderBrand == brand) clearActiveBenderSetup();
  }

  Bender? compatibleLastBender({String? brand, String? size,
    required ConduitType type, Iterable<Bender> custom = const []}) {
    return RememberedBenderSetup.resolve(brand: brand ?? lastBenderBrand,
      size: size, type: type, custom: custom);
  }

  void rememberBenderSetup(Bender? bender) {
    currentBenderSetup = bender;
    if (bender == null) return;
    previousBenderSetup = bender;
    lastBenderBrand = bender.brand;
    RememberedBenderSetup.remember(bender);
  }
}

class CurrentBenderSetup extends StatelessWidget {
  const CurrentBenderSetup({
    super.key,
    required this.bender,
    required this.onChange,
    this.margin = const EdgeInsets.symmetric(vertical: 6),
  });
  final Bender bender;
  final VoidCallback onChange;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onChange,
    behavior: HitTestBehavior.opaque,
    child: Container(
    key: const ValueKey('current-bender-setup'),
    margin: margin,
    padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
    decoration: BoxDecoration(color: const Color(0xFF202020),
      borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white24)),
    child: Row(children: [
      Expanded(child: Text('${bender.displayLabel} · ${pipeSizes[bender.conduitSize] ?? bender.conduitSize} '
        '${bender.conduitType == ConduitType.rigid ? 'RMC' : bender.conduitType.name.toUpperCase()}',
        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600))),
      Flexible(child: TextButton(onPressed: onChange, style: TextButton.styleFrom(foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)), child: const Text('Change Bender'))),
    ]),
  ));
}
