import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/dwelling_cooking_math.dart';
import 'package:pipe_and_wire_clean/dwelling_hvac_math.dart';
import 'package:pipe_and_wire_clean/dwelling_service_math.dart';
import 'package:pipe_and_wire_clean/panel_schedule_math.dart';

void main() {
  test('3000 square foot walkthrough matches worksheet and panel checkpoints',
      () {
    DwellingAppliance load(String name, double va) => DwellingAppliance(
        name: name, unitVa: va, qualifies: true, assumed: true);
    final general = DwellingGeneralLoad2023(areaSquareFeet: 3000);
    final fixed = DwellingApplianceLoad2023([
      load('Water heater', 4500),
      load('Dishwasher', 1200),
      load('Disposer', 600),
      load('Built-in microwave', 1500),
    ]);
    final dryer = DwellingDryerLoad2023([load('Dryer', 5000)]);
    final cooking = DwellingCookingLoad2023([
      DwellingCookingAppliance(
          kind: CookingEquipmentKind.range, load: load('Range', 12000))
    ]);
    final hvac = DwellingHvacBase2023([
      DwellingHvacEntry(
          kind: HvacEquipmentKind.electricHeat,
          use: HvacUse.heating,
          load: load('Electric space heat', 5000)),
      DwellingHvacEntry(
          kind: HvacEquipmentKind.airConditioner,
          use: HvacUse.cooling,
          load: load('Outdoor AC', 6000)),
      DwellingHvacEntry(
          kind: HvacEquipmentKind.blower,
          use: HvacUse.both,
          load: load('Indoor blower', 600)),
    ], noncoincidentConfirmed: true);
    final service = DwellingServiceDemand2023(
        commonVa: general.demandVa +
            fixed.demandVa +
            dryer.demandVa +
            cooking.demandVa,
        hvac: hvac,
        motors: [
          DwellingMotorInMode(va: 20 * 240, use: HvacUse.cooling),
          DwellingMotorInMode(va: 5 * 240, use: HvacUse.cooling),
          DwellingMotorInMode(va: 5 * 120, use: HvacUse.both),
          DwellingMotorInMode(va: 5 * 120, use: HvacUse.both),
          DwellingMotorInMode(va: 1.1 * 120, use: HvacUse.both),
          DwellingMotorInMode(va: 3 * 120, use: HvacUse.both),
          DwellingMotorInMode(va: 1 * 120, use: HvacUse.both),
        ]);
    expect(general.demandVa, 6675);
    expect(fixed.demandVa, 5850);
    expect(dryer.demandVa, 5000);
    expect(cooking.demandVa, 8000);
    expect(service.heatingWithMotorVa, 5750);
    expect(service.coolingWithMotorVa, 7800);
    expect(service.demandVa, 33325);
    expect(service.equivalentAmps240, closeTo(138.8541666667, 1e-8));
    expect(service.loadBasedServiceRating, 150);
    final circuits = <PanelCircuit>[];
    void circuit(String name, double va, int voltage) =>
        circuits.add(PanelCircuit(
            id: name, name: name, va: va, voltage: voltage, assumed: true));
    for (var n = 1; n <= 6; n++) {
      circuit('General $n', 1500, 120);
    }
    circuit('Small appliance 1', 1500, 120);
    circuit('Small appliance 2', 1500, 120);
    circuit('Laundry', 1500, 120);
    circuit('Water heater', 4500, 240);
    circuit('Dishwasher', 1200, 120);
    circuit('Disposer', 600, 120);
    circuit('Microwave', 1500, 120);
    circuit('Dryer', 5000, 240);
    circuit('Range', 12000, 240);
    circuit('Electric heat', 5000, 240);
    circuit('Outdoor AC', 6000, 240);
    circuit('Indoor blower', 600, 120);
    final panel = PanelSchedule(spaces: 24, circuits: circuits).autoBalance();
    expect(panel.placedCount, 18);
    expect(panel.pendingCount, 0);
    expect(panel.circuits.expand((c) => c.positions).length, 23);
    expect(panel.lineVa(1) + panel.lineVa(2), 49900);
    // The selected algorithm can exactly balance this invented connected case.
    expect(panel.differenceVa, 0);
    expect(panel.lineVa(1), 24950);
  });
}
