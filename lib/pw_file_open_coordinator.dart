import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_share.dart';
import 'box_layout_file.dart';
import 'box_layout_mode.dart';
import 'crew_packet.dart';
import 'job_board_screen.dart';
import 'pipe_fill_file.dart';
import 'pipe_and_box_fill.dart';
import 'rack_project_file.dart';
import 'rack_builder_11.dart' show openRackProject;

/// Receives copied file contents from mobile platforms, including cold starts.
/// Existing tool import confirmations remain in control of replacing local data.
class PwFileOpenCoordinator {
  final GlobalKey<NavigatorState> navigatorKey;
  bool _draining = false;
  bool _drainRequested = false;
  bool _disposed = false;
  PwFileOpenCoordinator(this.navigatorKey);

  Future<void> start() async {
    AppShare.onIncomingFile(drain);
    await drain();
  }

  void dispose() {
    _disposed = true;
    AppShare.onIncomingFile(null);
  }

  // Only one import confirmation at a time. The editor may stay open while
  // another attachment arrives, and closing it early must release the queue too.
  Future<void> _openForImport(Widget Function(VoidCallback) build,
      {Future<void> Function()? onClose}) {
    final handled = Completer<void>();
    void complete() {
      if (!handled.isCompleted) handled.complete();
    }

    unawaited(navigatorKey.currentState!
        .push<void>(MaterialPageRoute<void>(builder: (_) => build(complete)))
        .then<void>((_) async {
      complete();
      await onClose?.call();
    }, onError: (Object error, StackTrace stack) {
      if (!handled.isCompleted) handled.completeError(error, stack);
    }));
    return handled.future;
  }

  Future<void> drain() async {
    if (_disposed || navigatorKey.currentState == null) return;
    if (_draining) {
      _drainRequested = true;
      return;
    }
    _draining = true;
    try {
      do {
        _drainRequested = false;
        while (!_disposed) {
          final file = await AppShare.takeIncomingFile();
          if (file == null || _disposed) break;
          final context = navigatorKey.currentContext;
          if (context == null || !context.mounted) break;
          try {
            final contents = file['contents'];
            if (contents is! String ||
                utf8.encode(contents).length > 1024 * 1024) {
              throw const FormatException(
                  'Choose a Pipe & Wire file smaller than 1 MB.');
            }
            final raw = jsonDecode(contents);
            if (raw is! Map || raw['format'] != 'pipe-and-wire') {
              throw const FormatException('This is not a Pipe & Wire file.');
            }
            final kind = raw['kind'];
            if (kind == 'box_layout') {
              BoxLayoutFile.decode(
                  contents); // Validate before opening an editor.
              await _openForImport((complete) => BoxLayoutModeScreen(
                  initialFileContents: contents, onInitialFileHandled: complete));
            } else if (kind == 'rack_project') {
              final project = RackProjectFile.decode(contents);
              final approved = await showDialog<bool>(
                  context: context,
                  builder: (dialog) => AlertDialog(
                          title: const Text('Open shared rack?'),
                          content: Text(project.name),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(dialog, false),
                                child: const Text('Cancel')),
                            TextButton(
                                onPressed: () => Navigator.pop(dialog, true),
                                child: const Text('Open Rack')),
                          ]));
              if (approved == true && context.mounted)
                unawaited(openRackProject(context, project));
            } else if (PipeFillFile.isFile(contents)) {
              final project = PipeFillFile.decode(contents);
              final approved = await showDialog<bool>(
                  context: context,
                  builder: (dialog) => AlertDialog(
                          title: const Text(
                              'Open shared Pipe + Box Fill project?'),
                          content: const Text(
                              'Open an editable copy of the received project.'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(dialog, false),
                                child: const Text('Cancel')),
                            TextButton(
                                onPressed: () => Navigator.pop(dialog, true),
                                child: const Text('Open project')),
                          ]));
              if (approved == true && context.mounted)
                unawaited(openPipeFillProject(context, project));
            } else if (kind == 'job_update' || kind == 'report') {
              CrewPacket.decode(contents);
              if (!await JobBoardScreen.openInCurrentBoard(contents)) {
                await _openForImport(
                    (complete) => JobBoardScreen(
                        initialFileContents: contents,
                        onInitialFileHandled: complete),
                    onClose: JobBoardScreen.refreshCurrentBoard);
              }
            } else {
              throw const FormatException(
                  'This file needs a newer version of Pipe & Wire.');
            }
          } catch (error) {
            if (!context.mounted || _disposed) continue;
            await showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                        title: const Text('Could not open PW file'),
                        content: Text(error is FormatException
                            ? error.message.toString()
                            : 'The file could not be opened. Try PW → Open .pw file.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(dialog),
                              child: const Text('OK'))
                        ]));
          }
        }
      } while (_drainRequested && !_disposed);
    } on MissingPluginException {
      // Older native builds and platforms without document opening remain usable.
    } on PlatformException {
      // The normal in-app picker remains available if native handoff is unavailable.
    } finally {
      _draining = false;
    }
  }
}
