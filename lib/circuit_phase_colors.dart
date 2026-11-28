import 'package:flutter/material.dart';

enum CircuitColorSystem { lowVoltage, highVoltage }

// Shared with the Digital Reference Hub's existing panel color tables.
const lowVoltagePhaseColors = [Colors.black, Colors.red, Colors.blue];
const highVoltagePhaseColors = [
  Color(0xFF795548),
  Colors.orange,
  Colors.yellow
];

String circuitSystemLabel(CircuitColorSystem system) =>
    system == CircuitColorSystem.lowVoltage ? '120/208V' : '277/480V';

int circuitPhase(int circuit) {
  assert(circuit > 0);
  return ((circuit - 1) ~/ 2) % 3;
}

Color circuitPhaseColor(CircuitColorSystem system, int circuit) =>
    (system == CircuitColorSystem.lowVoltage
        ? lowVoltagePhaseColors
        : highVoltagePhaseColors)[circuitPhase(circuit)];
