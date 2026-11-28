import 'box_interior_models.dart';
export 'box_interior_models.dart';
import 'box_connection_workspace.dart';
import 'box_connection_plan.dart';
import 'package:flutter/material.dart';

/// A view of the existing inventory, not a separate wiring or sizing model.
class BoxInteriorView extends StatelessWidget {
  const BoxInteriorView(
      {super.key,
      required this.pipes,
      required this.deviceCount,
      required this.boxLabel,
      required this.fillLabel,
      required this.statusColor,
      this.onEditPullThrough,
      this.connectionPlan,
      this.workspaceController,
      this.onSaveConnections,
      this.onDraftChanged,
      this.onEditingChanged,
      this.displayFillLabel,
      this.fillAvailableSpace = false});
  final List<BoxInteriorPipe> pipes;
  final int deviceCount;
  final String boxLabel, fillLabel;
  final String? displayFillLabel;
  final Color statusColor;
  final ValueChanged<String>? onEditPullThrough;
  final BoxConnectionPlan? connectionPlan;
  final BoxWorkspaceController? workspaceController;
  final ValueChanged<BoxConnectionDraft>? onSaveConnections;
  final VoidCallback? onDraftChanged;
  final ValueChanged<bool>? onEditingChanged;
  final bool fillAvailableSpace;

  void _showPipe(BuildContext context, BoxInteriorPipe pipe) {
    if (onEditPullThrough != null) {
      onEditPullThrough!(pipe.id);
      return;
    }
    showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
              backgroundColor: const Color(0xFF242424),
              title:
                  Text(pipe.label, style: const TextStyle(color: Colors.white)),
              content: SizedBox(
                  width: 400,
                  child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(context).height * .5),
                      child: SingleChildScrollView(
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            if (pipe.wires.isEmpty)
                              const Text('No wires added yet.',
                                  style: TextStyle(color: Colors.white70)),
                            for (final wire in pipe.wires)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text('${wire.role} · ${wire.label}',
                                      style: TextStyle(color: wire.color))),
                          ])))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close',
                        style: TextStyle(color: Colors.white)))
              ],
            ));
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (fillAvailableSpace)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 10,
                  children: [
                    Text(boxLabel,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    Text(displayFillLabel ?? fillLabel,
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 17,
                            fontWeight: FontWeight.bold)),
                  ]))
        else ...[
          Text(boxLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(fillLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: statusColor,
                  fontSize: 17,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
        ],
        if (fillAvailableSpace)
          Expanded(child: _workspace(context))
        else
          _workspace(context),
        if (!fillAvailableSpace) ...[
          const SizedBox(height: 8),
          _inventory(context),
          if (deviceCount > 0)
            Text(
                '$deviceCount ${deviceCount == 1 ? 'device yoke' : 'device yokes'}',
                key: const ValueKey('box-view-device-count'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white)),
        ],
      ]);

  Widget _workspace(BuildContext context) => BoxConnectionWorkspace(
      allowDevices: const ['4o', '4s', '5s', 'Device', 'Masonry', 'FS', 'FD']
          .any(boxLabel.startsWith),
      fillAvailableSpace: fillAvailableSpace,
      pipes: pipes,
      deviceCount: deviceCount,
      statusColor: statusColor,
      plan: connectionPlan,
      controller: workspaceController,
      onSaved: onSaveConnections,
      onDraftChanged: onDraftChanged,
      onEditingChanged: onEditingChanged,
      onPipeTap: (pipe) => _showPipe(context, pipe));

  Widget _inventory(BuildContext context) => ExpansionTile(
          title: const Text('Pipe inventory'),
          textColor: Colors.white,
          collapsedTextColor: Colors.white,
          iconColor: Colors.white,
          collapsedIconColor: Colors.white,
          children: [
            for (var i = 0; i < pipes.length; i++)
              Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextButton(
                      onPressed: () => _showPipe(context, pipes[i]),
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF303030),
                          alignment: Alignment.centerLeft),
                      child: Text(
                          '${pipes[i].label} · ${pipes[i].wires.length} wires',
                          key: ValueKey(
                              'box-view-pipe-summary-${pipes[i].id}')))),
          ]);
}
