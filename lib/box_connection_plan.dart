import 'box_conductor_uses.dart';
import 'circuit_phase_colors.dart';
import 'box_device.dart';

/// Box connections/assignments belong to this calculator session, not the
/// separate neutral CCC classification or any inferred electrical circuit.
class BoxConnectionPlan {
  CircuitColorSystem system = CircuitColorSystem.lowVoltage;
  Map<String, Set<int>> circuits = {};
  List<Set<String>> splices = [];
  Map<String, int> colors = {};
  Map<String, String> panels = {};
  bool groundBar = false;
  bool showDevices = true;
  Map<int, BoxDeviceKind> deviceKinds = {};
  List<BoxDeviceLink> deviceLinks = [];
  bool showInterior = false;
  bool presented = false;
  BoxConnectionDraft? workingDraft;
  String? selectedPipe;
  int workflowStep = 0, workflowPage = 0;
  bool byColor = true;
  String? hint;
  List<double>? zoom;
  Set<String> selectedEnds = {};
  List<BoxConnectionDraft> undo = [];
  List<BoxConnectionDraft> redo = [];
  void clear() {
    system = CircuitColorSystem.lowVoltage;
    circuits.clear();
    splices.clear();
    colors.clear();
    panels.clear();
    groundBar = false;
    showDevices = true;
    deviceKinds.clear();
    deviceLinks.clear();
    workingDraft = null;
    selectedPipe = null;
    workflowStep = 0;
    workflowPage = 0;
    byColor = true;
    hint = null;
    zoom = null;
    showInterior = false;
    presented = false;
    selectedEnds.clear();
    undo.clear();
    redo.clear();
  }
}

class BoxConnectionDraft {
  BoxConnectionDraft(
      {required this.uses,
      required this.circuits,
      required this.splices,
      required this.system,
      Map<String, int>? colors,
      Map<String, String>? panels,
      Map<int, BoxDeviceKind>? deviceKinds,
      List<BoxDeviceLink>? deviceLinks,
      this.showDevices = true,
      this.groundBar = false})
      : colors = colors ?? {},
        panels = panels ?? {},
        deviceKinds = deviceKinds ?? {},
        deviceLinks = deviceLinks ?? [];
  Map<String, BoxConductorChoice> uses;
  Map<String, Set<int>> circuits;
  List<Set<String>> splices;
  CircuitColorSystem system;
  Map<String, int> colors;
  Map<String, String> panels;
  bool groundBar;
  bool showDevices;
  Map<int, BoxDeviceKind> deviceKinds;
  List<BoxDeviceLink> deviceLinks;
  BoxConnectionDraft copy() => BoxConnectionDraft(
      uses: Map.of(uses),
      circuits: {
        for (final entry in circuits.entries) entry.key: Set.of(entry.value)
      },
      splices: [for (final group in splices) Set.of(group)],
      system: system,
      colors: Map.of(colors),
      panels: Map.of(panels),
      showDevices: showDevices,
      deviceKinds: Map.of(deviceKinds),
      deviceLinks: List.of(deviceLinks),
      groundBar: groundBar);

  /// Editing labels/colors must not change the physical connection graph.
  Set<String> connectedEnds(Set<String> seeds) {
    final result = Set<String>.of(seeds);
    var before = -1;
    while (before != result.length) {
      before = result.length;
      for (final group in splices) {
        if (group.intersection(result).isNotEmpty) result.addAll(group);
      }
      for (final id in result.toList()) {
        final peer = uses[id]?.partnerId;
        if (peer != null && uses[peer]?.partnerId == id) result.add(peer);
      }
    }
    return result;
  }

  void propagateMetadata(Set<String> changed) {
    final handled = <String>{};
    for (final source in changed) {
      if (handled.contains(source)) continue;
      final connected = connectedEnds({source});
      for (final id in connected) {
        if (circuits.containsKey(source) || circuits.containsKey(id)) {
          circuits[id] = Set.of(circuits[source] ?? {});
        }
        if (panels.containsKey(source) || panels.containsKey(id)) {
          panels[id] = panels[source] ?? '';
        }
        if (colors.containsKey(source)) {
          colors[id] = colors[source]!;
        } else {
          colors.remove(id);
        }
      }
      handled.addAll(connected);
    }
  }

  void pruneDevices(Set<String> live, Set<String> grounds, int count) {
    deviceKinds.removeWhere((index, _) => index < 0 || index >= count);
    deviceLinks.removeWhere((link) =>
        link.device < 0 ||
        link.device >= count ||
        !live.contains(link.wireId) ||
        (link.pigtail
            ? !grounds.contains(link.wireId) &&
                !splices.any((g) => g.contains(link.wireId))
            : uses[link.wireId]?.use != BoxConductorUse.spliceOrTermination ||
                grounds.contains(link.wireId) ||
                splices.any((g) => g.contains(link.wireId))));
  }

  void disconnect(Set<String> ids, {bool detachDevices = true}) {
    if (detachDevices) {
      deviceLinks.removeWhere((link) => ids.contains(link.wireId));
    }
    for (final id in ids) {
      final old = uses[id];
      final partner = uses[old?.partnerId];
      if (partner?.partnerId == id) {
        uses[old!.partnerId!] =
            const BoxConductorChoice(BoxConductorUse.spliceOrTermination, null);
      }
      if (old != null && old.use != BoxConductorUse.longLoop) {
        uses[id] =
            const BoxConductorChoice(BoxConductorUse.spliceOrTermination, null);
      }
    }
    splices = [for (final group in splices) group.difference(ids)]
      ..removeWhere((group) => group.length < 2);
  }
}
