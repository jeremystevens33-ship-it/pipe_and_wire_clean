class BoxWireOrderEntry {
  const BoxWireOrderEntry(
      this.id, this.role, this.panel, this.circuits, this.order);
  final String id, role, panel;
  final Set<int> circuits;
  final int order;
}

/// Display order only: explicit neutral circuit sets define the groups.
/// Ambiguous matches stay ungrouped; this never changes electrical assignments.
List<String> orderBoxWires(List<BoxWireOrderEntry> entries) {
  int first(BoxWireOrderEntry e) =>
      e.circuits.isEmpty ? 999 : (e.circuits.toList()..sort()).first;
  int compare(BoxWireOrderEntry a, BoxWireOrderEntry b) {
    final panel = a.panel.toLowerCase().compareTo(b.panel.toLowerCase());
    if (panel != 0) return panel;
    if (a.circuits.isEmpty != b.circuits.isEmpty) {
      return a.circuits.isEmpty ? 1 : -1;
    }
    final parity = (first(a).isOdd ? 0 : 1).compareTo(first(b).isOdd ? 0 : 1);
    if (parity != 0) return parity;
    final circuit = first(a).compareTo(first(b));
    return circuit != 0 ? circuit : a.order.compareTo(b.order);
  }

  final neutrals = entries
      .where((e) => e.role == 'N' && e.circuits.isNotEmpty)
      .toList()
    ..sort(compare);
  final groups = <String, List<BoxWireOrderEntry>>{};
  for (final hot
      in entries.where((e) => e.role == 'H' && e.circuits.isNotEmpty)) {
    final matches = neutrals
        .where((n) =>
            n.panel.toLowerCase() == hot.panel.toLowerCase() &&
            n.circuits.containsAll(hot.circuits))
        .toList();
    if (matches.length == 1) {
      groups.putIfAbsent(matches.single.id, () => []).add(hot);
    }
  }
  final ordered = <String>[];
  for (final neutral in neutrals) {
    final hots = groups[neutral.id];
    if (hots == null) continue;
    hots.sort(compare);
    ordered.addAll(hots.map((e) => e.id));
    ordered.add(neutral.id);
  }
  final used = ordered.toSet();
  final remaining = entries.where((e) => !used.contains(e.id)).toList()
    ..sort((a, b) {
      int role(BoxWireOrderEntry e) => e.role == 'H'
          ? 0
          : e.role == 'N'
              ? 1
              : 2;
      if (role(a) != role(b)) return role(a).compareTo(role(b));
      return compare(a, b);
    });
  return [...ordered, ...remaining.map((e) => e.id)];
}
