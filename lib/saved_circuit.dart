import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'circuit_load_math.dart';

const circuitBreakerPages = [
  ['15A', '20A', '30A', '40A', '50A'],
  ['60A', '70A', '80A', '90A', '100A'],
];

/// Save inputs rather than rounded results so reopening uses the same math.
class SavedCircuit {
  SavedCircuit(
      {required this.id,
      required this.name,
      required this.breaker,
      required this.voltage,
      required this.mixed,
      required List<CircuitLoadEntry> loads})
      : loads = List.unmodifiable(loads) {
    if (id.isEmpty ||
        name.trim().isEmpty ||
        !circuitBreakerPages.any((page) => page.contains(breaker)) ||
        !['120V', '208V', '240V', '277V', '480V'].contains(voltage) ||
        loads.isEmpty ||
        (!mixed && loads.length != 1)) {
      throw const FormatException('Invalid saved circuit');
    }
    // Reuse the existing input validation without storing derived totals.
    MixedCircuitSummary(
        loads: loads,
        voltage: double.parse(voltage.replaceAll('V', '')),
        breakerAmps: double.parse(breaker.replaceAll('A', '')));
  }
  final String id, name, breaker, voltage;
  final bool mixed;
  final List<CircuitLoadEntry> loads;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'breaker': breaker,
        'voltage': voltage,
        'mixed': mixed,
        'loads': [
          for (final load in loads)
            {
              'name': load.name,
              'value': load.value,
              'enteredWatts': load.enteredWatts,
              'powerFactor': load.powerFactor,
              'quantity': load.quantity,
              'continuous': load.continuous,
            }
        ],
      };

  factory SavedCircuit.fromJson(Map<String, dynamic> json) => SavedCircuit(
        id: json['id'] as String,
        name: json['name'] as String,
        breaker: json['breaker'] as String,
        voltage: json['voltage'] as String,
        mixed: json['mixed'] as bool,
        loads: [
          for (final item in json['loads'] as List)
            CircuitLoadEntry(
              name: item['name'] as String,
              value: (item['value'] as num).toDouble(),
              enteredWatts: item['enteredWatts'] as bool,
              powerFactor: (item['powerFactor'] as num).toDouble(),
              quantity: item['quantity'] as int,
              continuous: item['continuous'] as bool,
            )
        ],
      );
}

class SavedCircuitStore {
  static const key = 'saved_load_circuits_v1';

  Future<List<SavedCircuit>> read() async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null) return [];
    final data = jsonDecode(raw) as Map;
    if (data['version'] != 1)
      throw const FormatException('Unsupported saved circuits');
    final circuits = [
      for (final item in data['circuits'] as List)
        SavedCircuit.fromJson(Map<String, dynamic>.from(item as Map))
    ];
    if (circuits.map((c) => c.id).toSet().length != circuits.length) {
      throw const FormatException('Duplicate saved circuit IDs');
    }
    return circuits;
  }

  Future<void> write(List<SavedCircuit> circuits) async {
    final saved = await (await SharedPreferences.getInstance()).setString(
        key,
        jsonEncode({
          'version': 1,
          'circuits': circuits.map((c) => c.toJson()).toList()
        }));
    if (!saved) throw StateError('Could not save circuits');
  }
}
