import 'job_board_info_bar.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_share.dart';
import 'crew_packet.dart';
import 'crew_changes.dart';
import 'job_input_field.dart';
import 'rack_builder_11.dart' show openRackProject;
import 'rack_project_file.dart';
import 'pipe_fill_file.dart';
import 'pipe_and_box_fill.dart' show openPipeFillProject;

class CrewSharingScreen extends StatefulWidget {
  const CrewSharingScreen(
      {super.key,
      required this.getBoard,
      required this.applyBoard,
      required this.restoreBoard,
      required this.addWorkers,
      required this.removeWorker,
      this.beforeReplaceBoard,
      this.initialForeman,
      this.initialFileContents,
      this.initialAction,
      this.inlineSharing = false,
      this.profileOnly = false,
      this.onChanged,
      this.onSharingReady,
      this.sharingActionStyle,
      this.sharingDetailBuilder});
  final String? initialFileContents;
  final bool? initialForeman;
  final Future<void> Function() addWorkers, removeWorker;
  final String? initialAction;
  final bool inlineSharing, profileOnly;
  final Future<void> Function()? onChanged;
  final VoidCallback? onSharingReady;
  final ButtonStyle? sharingActionStyle;
  final Widget Function(String title, IconData icon, List<Widget> children)?
      sharingDetailBuilder;
  final Future<Map<String, dynamic>> Function() getBoard;
  final Future<void> Function(Map<String, dynamic>) applyBoard;
  final Future<String?> Function(String job, {required bool preservePending})?
      beforeReplaceBoard;
  final Future<void> Function() restoreBoard;
  @override
  State<CrewSharingScreen> createState() => _CrewSharingScreenState();
}

class _CrewSharingScreenState extends State<CrewSharingScreen> {
  static const _key = 'pipe_wire_crew_v1';
  String _name = '', _job = '';
  String _profileId = '';
  int _lastUpdateNumber = 0;
  int _lastReportNumber = 0;
  String? _localBackupOf;
  bool _showIdentity = false;
  int _taskCount = 0;
  int _locationCount = 0;
  bool _hasMaterials = false;
  bool _showRoster = false;
  bool _reportSaved = false;
  final _profileChoices = ExpansibleController();
  void _ensureRosterIds() {
    for (final person in _roster) {
      person.putIfAbsent('id', newCrewId);
    }
  }

  @override
  void dispose() {
    _profileChoices.dispose();
    super.dispose();
  }

  bool _foreman = true, _loading = true, _busy = false, _failed = false;
  final _roster = <Map<String, String>>[];
  final _reports = <Map<String, dynamic>>[];
  final _applied = <String>[];
  final _outgoing = <Map<String, dynamic>>[];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _roster.clear();
      _reports.clear();
      _applied.clear();
      _outgoing.clear();
      _lastUpdateNumber = 0;
      _lastReportNumber = 0;
      _localBackupOf = null;
      final board = await widget.getBoard(); // Wait for task/material saves.
      final tasks = board["tasks"] as List;
      _taskCount = tasks.length;
      _locationCount = (board["locations"] as List? ?? []).length;
      _hasMaterials =
          tasks.any((task) => (task["materials"] as List? ?? []).isNotEmpty) ||
              (board["generalMaterials"] as List? ?? []).isNotEmpty;
      final prefs = await SharedPreferences.getInstance();
      final changes = prefs.getString(crewChangesKey);
      if (changes != null) {
        _outgoing
            .addAll(compactCrewChanges(jsonDecode(changes)['changes'] as List));
      }
      final raw = prefs.getString(_key);
      if (raw != null) {
        final data = jsonDecode(raw) as Map;
        _name = data['name'] as String;
        _job = data['job'] as String;
        _profileId = data['profileId'] as String? ?? '';
        _lastUpdateNumber =
            (data['lastUpdateNumber'] as int? ?? 0).clamp(0, 999999).toInt();
        _lastReportNumber = (data['lastReportNumber'] as int? ?? 0);
        _localBackupOf = data['localBackupOf'] as String?;
        _foreman = data['foreman'] as bool;
        _roster.addAll((data['roster'] as List)
            .map((item) => Map<String, String>.from(item)));
        _reports.addAll((data['reports'] as List)
            .where((item) => item['changesApplied'] != true)
            .map((item) => Map<String, dynamic>.from(item)));
        _applied.addAll((data['applied'] as List).cast<String>());
        _ensureRosterIds();
      }
      final namedJob = prefs.getString('job_board_current_name_v1')?.trim();
      if (_localBackupOf == null && namedJob != null && namedJob.isNotEmpty) {
        if (crewWorkerKey(_job) != crewWorkerKey(namedJob)) {
          _lastUpdateNumber = 0;
          _lastReportNumber = 0;
        }
        _job = namedJob;
      }
      _foreman = widget.initialForeman ?? _foreman;
      _showIdentity = widget.profileOnly || _name.isEmpty;
      final known = _roster.map((p) => crewWorkerKey(p['name']!)).toSet();
      for (final task in board['tasks'] as List) {
        for (final name in crewWorkerNames(task['worker'] as String? ?? '')) {
          final label = name.trim();
          if (label.isNotEmpty && known.add(crewWorkerKey(label))) {
            _roster.add({'id': newCrewId(), 'name': label, 'phone': ''});
          }
        }
      }
      _ensureRosterIds();
      if (!widget.profileOnly && mounted) await _save();
    } catch (_) {
      _failed = true;
    }
    if (mounted) {
      setState(() => _loading = false);
      if (widget.inlineSharing && !_failed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onSharingReady?.call();
        });
      }
    }
    if (mounted && !_failed && widget.initialAction != null) {
      await _quickAction();
    }
  }

  Future<void> _quickAction() async {
    var completed = true;
    final success = await _run(() async {
      if (widget.initialAction == 'send') {
        completed = await _send(false);
      } else if (widget.initialAction == 'open') {
        await _open(contentsOverride: widget.initialFileContents);
      } else if (await _confirm(
          'Restore previous board?',
          'Replace the current tasks, materials, notes, locations and inventory with the backup from before the last board import or applied report? Your current profile stays active. Use Open jobs for a different saved job.',
          'Restore')) {
        await widget.restoreBoard();
      }
    });
    if (success && completed && mounted)
      Navigator.pop(context, _reportSaved ? 'report_saved' : null);
  }

  Future<void> _save() async {
    final ok = await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode({
          'name': _name,
          'profileId': _profileId,
          'lastUpdateNumber': _lastUpdateNumber,
          'lastReportNumber': _lastReportNumber,
          if (_localBackupOf != null) 'localBackupOf': _localBackupOf,
          'job': _job,
          'foreman': _foreman,
          'roster': _roster,
          'reports': _reports,
          'applied': _applied
        }));
    if (!ok) throw StateError('Could not save crew details.');
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_busy || _failed) return false;
    final onChanged = widget.inlineSharing ? widget.onChanged : null;
    var success = true;
    setState(() => _busy = true);
    try {
      await action();
      await onChanged?.call();
    } catch (error) {
      success = false;
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error is MissingPluginException
                ? 'Rebuild this app to enable file sharing and importing.'
                : error is PlatformException
                    ? error.message ?? 'File operation failed.'
                    : error is FormatException
                        ? error.message
                        : error is StateError
                            ? '${error.message}'
                            : 'Could not complete this operation.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return success;
  }

  Future<List<String>?> _entry(
      String title, List<String> labels, List<String> values,
      {bool bulkNames = false,
      bool allowEmpty = false,
      String? information,
      String actionLabel = 'Save'}) async {
    final controllers =
        values.map((value) => TextEditingController(text: value)).toList();
    final key = GlobalKey<FormState>();
    final result = await showDialog<List<String>>(
        context: context,
        builder: (context) => AlertDialog(
                insetPadding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
                title: Text(title),
                contentPadding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                content: SizedBox(
                    width: double.maxFinite,
                    child: SingleChildScrollView(
                        child: Form(
                            key: key,
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (information != null)
                                    Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 12),
                                        child: Text(information)),
                                  for (var i = 0; i < labels.length; i++)
                                    Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 12),
                                        child: JobInputField(
                                            controller: controllers[i],
                                            maxLines: null,
                                            appendSpeech: true,
                                            speechSeparator: bulkNames && i == 0
                                                ? ', '
                                                : ' ',
                                            speechTransform: bulkNames && i == 0
                                                ? formatSpokenWorkers
                                                : null,
                                            speechPauseMillis:
                                                bulkNames && i == 0
                                                    ? 3000
                                                    : null,
                                            decoration: InputDecoration(
                                                labelText: labels[i],
                                                border:
                                                    const OutlineInputBorder()),
                                            validator: (value) => !allowEmpty &&
                                                    i == 0 &&
                                                    (value == null ||
                                                        value.trim().isEmpty)
                                                ? 'Enter ${labels[i]}'
                                                : null)),
                                ])))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () {
                        if (key.currentState!.validate())
                          Navigator.pop(
                              context,
                              controllers
                                  .map((item) => item.text.trim())
                                  .toList());
                      },
                      child: Text(actionLabel))
                ]));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    for (final controller in controllers) {
      controller.dispose();
    }
    return result;
  }

  Future<void> _profile() async {
    final values =
        await _entry('My profile', ['Your name', 'Job name'], [_name, _job]);
    if (values == null || !mounted) return;
    if (crewWorkerKey(values[0]) != crewWorkerKey(_name)) _profileId = '';
    _name = values[0];
    if (!_foreman) {
      for (final person in _roster) {
        if (crewWorkerKey(person['name']!) == crewWorkerKey(_name)) {
          _name = person['name']!;
          _profileId = person['id']!;
          break;
        }
      }
    }
    if (_profileId.isEmpty) _profileId = newCrewId();
    _job = values[1];
    _showIdentity = false;
    await _save();
    if (widget.profileOnly && mounted) Navigator.pop(context);
  }

  Future<void> _person([Map<String, String>? person]) async {
    final values = await _entry(
        person == null ? 'Add crew members' : 'Crew member',
        person == null
            ? ['Names (separate with commas)']
            : ['Name', 'Phone number (optional)'],
        person == null ? [''] : [person['name'] ?? '', person['phone'] ?? ''],
        bulkNames: person == null);
    if (values == null || !mounted) return;
    if (person == null) {
      final known =
          _roster.map((item) => item['name']!.trim().toLowerCase()).toSet();
      for (final name in formatSpokenWorkers(values[0]).split(',')) {
        final clean = name.trim();
        if (clean.isNotEmpty && known.add(clean.toLowerCase())) {
          _roster.add({'id': newCrewId(), 'name': clean, 'phone': ''});
        }
      }
    } else {
      person['name'] = values[0];
      person['phone'] = values[1];
    }
    await _save();
  }

  Future<void> _useProfile(Map<String, String> person) async {
    final previousName = _name, previousId = _profileId;
    final previousRole = _foreman;
    _name = person['name']!;
    _profileId = person['id']!;
    try {
      await _save();
    } catch (_) {
      _name = previousName;
      _profileId = previousId;
      _foreman = previousRole;
      rethrow;
    }
    if (!mounted) return;
    if (!_foreman) _profileChoices.collapse();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Active profile: $_name')));
    if (!_foreman || widget.profileOnly) Navigator.pop(context, 'workers');
    if (_foreman) setState(() => _showIdentity = false);
  }

  Future<bool> _confirm(String title, String message, String action) async =>
      await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                  title: Text(title),
                  content: SizedBox(
                      width: double.maxFinite,
                      child: SingleChildScrollView(
                          child: SelectableText(message))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(action))
                  ])) ??
      false;

  Future<bool> _send(bool update) async {
    if (_name.isEmpty || _job.isEmpty) {
      await _profile();
    }
    if (!mounted || _name.isEmpty || _job.isEmpty)
      throw StateError('Enter your name and job before sharing.');
    Map<String, dynamic> payload;
    String? title;
    final nextUpdateNumber =
        (update ? _lastUpdateNumber : _lastReportNumber) + 1;
    if (update) {
      payload = await widget.getBoard();
      payload['crewRoster'] = _roster;
      if (!mounted) return false;
      final values = await _entry('Share Job Update', ['Update name'],
          ['${_job.toUpperCase()} - Update $nextUpdateNumber'],
          information:
              'Includes ${(payload['tasks'] as List).length} tasks and the latest crew assignments. Choose the recipients in Messages or another sharing app.',
          actionLabel: 'Choose recipient');
      if (values == null || !mounted) return false;
      title = values.first;
      if (title.length > 200)
        throw StateError('Keep the update name under 200 characters.');
    } else {
      if (_outgoing.isNotEmpty &&
          !await _confirm(
              '${_outgoing.length} changes ready to send',
              _outgoing.map(describeCrewChange).join('\n\n'),
              'Continue')) return false;
      final values = await _entry(
          'Send update',
          [
            _outgoing.isEmpty
                ? 'Update message — completed work or materials needed'
                : 'Additional message (optional)'
          ],
          [''],
          allowEmpty: _outgoing.isNotEmpty,
          actionLabel: 'Share PW file');
      if (!mounted || values == null) return false;
      if (values.first.length > 10000) {
        throw StateError(
            'Split this report into smaller updates (maximum 10,000 characters).');
      }
      title = '$_job - $_name - Crew Report $nextUpdateNumber';
      payload = {
        'message': values.first.isEmpty
            ? '${_outgoing.length} task or material changes'
            : values.first,
        'changes': _outgoing
      };
    }
    final packet = CrewPacket(
        kind: update ? 'job_update' : 'report',
        sender: _name,
        job: _job,
        title: title,
        payload: payload);
    final contents = packet.encode();
    if (utf8.encode(contents).length > 1024 * 1024)
      throw StateError('This update exceeds the 1 MB file limit.');
    if (!mounted) return false;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return false;
    await AppShare.file(filename: packet.filename, contents: contents);
    if (update) {
      final namedNumber = int.tryParse(
              RegExp(r'\bupdate\s+(\d+)\s*$', caseSensitive: false)
                      .firstMatch(title ?? '')
                      ?.group(1) ??
                  '') ??
          nextUpdateNumber;
      _lastUpdateNumber =
          namedNumber > nextUpdateNumber ? namedNumber : nextUpdateNumber;
    } else {
      _lastReportNumber = nextUpdateNumber;
    }
    await _save();
    if (mounted &&
        await _confirm(
            'Finished sharing?',
            'Mark shared after you have sent the attachment. Cancel keeps any unsent changes ready for another attempt. The next attachment gets a new number.',
            'Mark shared')) {
      if (_outgoing.isEmpty) return true;
      final prefs = await SharedPreferences.getInstance();
      final data = Map<String, dynamic>.from(
          jsonDecode(prefs.getString(crewChangesKey)!));
      final ids = _outgoing.map((c) => c['id']).toSet();
      data['changes'] = compactCrewChanges(data['changes'] as List)
        ..removeWhere((c) => ids.contains(c['id']));
      if (!await prefs.setString(crewChangesKey, jsonEncode(data))) {
        throw StateError('Could not update the outgoing list.');
      }
      _outgoing.clear();
    }
    return true;
  }

  Future<void> _open({String? contentsOverride}) async {
    final contents = contentsOverride ?? await AppShare.openFile();
    if (!mounted || contents == null) return;
    if (PipeFillFile.isFile(contents)) {
      await openPipeFillProject(context, PipeFillFile.decode(contents));
      return;
    }
    if (RackProjectFile.isRackFile(contents)) {
      final rack = RackProjectFile.decode(contents);
      if (await _confirm('Open shared rack?', rack.name, 'Open Rack') &&
          mounted) {
        await openRackProject(context, rack);
      }
      return;
    }
    final packet = CrewPacket.decode(contents);
    if (_applied.contains(packet.id))
      throw StateError('This file has already been imported.');
    final heading =
        '${packet.title == null ? '' : '${packet.title}\n'}Job: ${packet.job}\nFrom: ${packet.sender}\nPrepared: ${packet.created.toLocal()}\n\n';
    if (packet.kind == 'report') {
      if (_job.trim().isNotEmpty &&
          _job.trim().toLowerCase() != packet.job.trim().toLowerCase()) {
        throw StateError(
            'This report belongs to ${packet.job}. Open that job before importing it.');
      }
      final changes = packet.payload['changes'] as List? ?? [];
      final changeSummary = changes.isEmpty
          ? ''
          : '\n\n${changes.map((change) => describeCrewChange(change as Map)).join('\n\n')}';
      final instructions = changes.isEmpty
          ? 'This report contains a message only. Saving it does not change tasks, requested materials, or inventory. No Apply Changes step is needed.'
          : 'After Save report, open Job Board → Sharing & Files → Received Reports and tap Apply Changes to update your task list and material requests.';
      if (!await _confirm(
              'Import Crew Report?',
              '$heading${packet.payload['message']}$changeSummary\n\n$instructions',
              'Save report') ||
          !mounted) return;
      _reports.insert(0, {
        'id': packet.id,
        'sender': packet.sender,
        if (packet.title != null) 'title': packet.title,
        'job': packet.job,
        'message': packet.payload['message'],
        'changes': packet.payload['changes'] ?? [],
        'created': packet.created.toIso8601String()
      });
      if (_reports.length > 100) _reports.removeLast();
    } else {
      final payload = packet.payload;
      final tasks = payload['tasks'] as List;
      final people = <String, Map<String, String>>{};
      for (final item in payload['crewRoster'] as List? ?? []) {
        final person = Map<String, String>.from(item);
        final name = person['name']?.trim() ?? '';
        if (name.isEmpty) continue;
        people.putIfAbsent(
            crewWorkerKey(name),
            () => {
                  'name': name,
                  'id': person['id']?.isNotEmpty == true
                      ? person['id']!
                      : newCrewId(),
                  'phone': person['phone'] ?? '',
                });
      }
      for (final task in tasks) {
        for (final name in crewWorkerNames(task['worker'] as String? ?? '')) {
          people.putIfAbsent(crewWorkerKey(name),
              () => {'name': name, 'id': newCrewId(), 'phone': ''});
        }
      }
      final roster = people.values.toList();
      int assignments(String name) => tasks
          .where((task) => crewWorkerNames(task['worker'] as String? ?? '')
              .any((worker) => crewWorkerKey(worker) == crewWorkerKey(name)))
          .length;
      final sameJob = crewWorkerKey(_job) == crewWorkerKey(packet.job);
      Map<String, String>? worker;
      if (!_foreman) {
        if (sameJob && _profileId.isNotEmpty) {
          for (final person in roster) {
            if (person['id'] == _profileId) {
              worker = person;
              break;
            }
          }
        }
        worker ??= people[crewWorkerKey(_name)];
      }
      final assignmentSummary = roster.map((person) {
        final count = assignments(person['name']!);
        return '${person['name']}: $count ${count == 1 ? 'assignment' : 'assignments'}';
      }).join('\n');
      final workerSummary = !_foreman
          ? worker == null
              ? '\nChoose your name from the received crew before importing.'
              : '\nYour assignments: ${worker['name']} — ${assignments(worker['name']!)}'
          : '';
      if (!await _confirm(
              'Replace current Job Board?',
              '$heading${tasks.length} tasks\n${(payload['inventory'] as List).length} stock entries\n${(payload['materialButtons'] as List).length} saved button choices\n${roster.length} crew members\n$assignmentSummary$workerSummary\n\nThis replaces the current board and inventory. A backup of the current board is kept.${_outgoing.isEmpty ? '' : '\nYou can send your pending changes first or save them in a separate local copy.'}',
              'Replace board') ||
          !mounted) return;
      if (!_foreman && worker == null && roster.isNotEmpty) {
        worker = await showDialog<Map<String, String>>(
            context: context,
            builder: (dialog) => SimpleDialog(
                  title: const Text('Choose your name'),
                  children: [
                    for (final person in roster)
                      SimpleDialogOption(
                          onPressed: () => Navigator.pop(dialog, person),
                          child: Text(
                              '${person['name']} — ${assignments(person['name']!)} assignments')),
                    SimpleDialogOption(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Cancel')),
                  ],
                ));
        if (worker == null || !mounted) return;
      }
      var preservePending = false;
      while (_outgoing.isNotEmpty) {
        final choice = await showDialog<String>(
            context: context,
            builder: (dialog) => AlertDialog(
                    title: const Text('Pending local changes'),
                    content: Text(
                        'This phone has ${_outgoing.length} unsent changes for $_job. You can send them first, or keep the current board and changes in a separate saved job before importing ${packet.job}.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dialog),
                          child: const Text('Cancel')),
                      if (!_foreman)
                        OutlinedButton(
                            onPressed: () => Navigator.pop(dialog, 'send'),
                            child: const Text('Send update first')),
                      if (widget.beforeReplaceBoard != null)
                        FilledButton(
                            onPressed: () => Navigator.pop(dialog, 'archive'),
                            child: const Text('Save local copy & import')),
                    ]));
        if (choice == null || !mounted) return;
        if (choice == 'archive') {
          preservePending = true;
          break;
        }
        await _send(false);
        if (!mounted) return;
      }
      final getBoard = widget.getBoard;
      final applyBoard = widget.applyBoard;
      final archive = await widget.beforeReplaceBoard
          ?.call(packet.job, preservePending: preservePending);
      if (preservePending && archive == null)
        throw StateError(
            'Could not preserve the pending changes. Import cancelled.');
      await applyBoard(payload);
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(crewChangesKey,
          jsonEncode({'baseline': await getBoard(), 'changes': []}))) {
        throw StateError(
            'Could not reset the imported board’s pending changes.');
      }
      _outgoing.clear();
      if (archive != null && preservePending && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Previous work saved as $archive.')));
      }
      if (!sameJob) {
        _lastUpdateNumber = 0;
        _lastReportNumber = 0;
        _reports.clear();
        _applied.clear();
      }
      _localBackupOf = null;
      _job = packet.job;
      _roster
        ..clear()
        ..addAll(roster);
      _ensureRosterIds();
      if (worker != null) {
        _name = worker['name']!;
        _profileId = worker['id']!;
      }
      // The coordinator's board supersedes these local edits only after warning.
    }
    _applied.add(packet.id);
    // Keep duplicate protection for all imported files, even if report display is trimmed.
    await _save();
    if (packet.kind == 'report') _reportSaved = true;
    if (packet.kind == 'job_update') {
      final prefs = await SharedPreferences.getInstance();
      final currentName = prefs.getString('job_board_current_name_v1');
      if (currentName == null ||
          crewWorkerKey(currentName) != crewWorkerKey(_job)) {
        if (!await prefs.setString('job_board_current_name_v1', _job)) {
          throw StateError('Could not name the imported job.');
        }
      }
    }
    if (packet.kind == 'job_update' && mounted) {
      final count = (packet.payload['tasks'] as List)
          .where((task) => crewWorkerNames(task['worker'] as String? ?? '')
              .any((name) => crewWorkerKey(name) == crewWorkerKey(_name)))
          .length;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_foreman
              ? 'Imported ${packet.job}.'
              : 'Imported ${packet.job}. $_name has $count ${count == 1 ? 'assignment' : 'assignments'}.')));
    }
  }

  Future<void> _applyReport(Map<String, dynamic> report) async {
    if (_job.trim().toLowerCase() !=
        (report['job'] as String).trim().toLowerCase()) {
      throw StateError(
          'This report belongs to a different job. Check your profile job name first.');
    }
    final changes = report['changes'] as List;
    applyCrewChanges(await widget.getBoard(), changes);
    if (!mounted ||
        !await _confirm(
            'Apply worker changes?',
            changes.map((c) => describeCrewChange(c as Map)).join('\n\n'),
            'Apply changes')) return;
    // Recheck against current data after the preview, before committing.
    await widget.applyBoard(applyCrewChanges(await widget.getBoard(), changes));
    _reports.remove(report);
    await _save();
  }

  final _actionStyle = FilledButton.styleFrom(
      backgroundColor: const Color(0xFF252528),
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 52),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: Color(0xFFE53935))));

  int get _nextStep {
    if (_name.isEmpty) return 0;
    if (_taskCount == 0) return 1;
    if (_roster.isEmpty) return 2;
    if (_locationCount == 0) return 3;
    if (!_hasMaterials) return 4;
    return 5;
  }

  String get _foremanTip => switch (_nextStep) {
        0 => 'Start by creating your foreman profile.',
        1 => '1. Task List: Add the work you need completed.',
        2 => '2. Workers: Add your crew, then assign them to tasks.',
        3 => '3. Location: Add rooms or areas and organize the tasks.',
        4 =>
          '4. Materials: Add what the crew needs. Assign materials to tasks when ready.',
        _ =>
          'Use Send Update to share the Job Board with your crew from Sharing & Files. Open received updates there and apply their changes.',
      };

  ButtonStyle _stepStyle(int step) => _nextStep == step
      ? _actionStyle.copyWith(
          backgroundColor: const WidgetStatePropertyAll(Color(0xFFB71C1C)))
      : _actionStyle;

  Widget _sharingDetail(String title, IconData icon, List<Widget> children) =>
      widget.sharingDetailBuilder?.call(title, icon, children) ??
      ExpansionTile(title: Text(title), children: children);

  Widget _sharingButton(String label, IconData icon, VoidCallback action) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton(
              style: (widget.sharingActionStyle ?? _actionStyle).copyWith(
                  minimumSize: const WidgetStatePropertyAll(Size(0, 60)),
                  padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
                  textStyle: const WidgetStatePropertyAll(
                      TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  shape: const WidgetStatePropertyAll(RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      side: BorderSide(color: Color(0xFFC0C0C0), width: 1.2)))),
              onPressed: _busy ? null : action,
              child: Row(children: [
                Icon(icon, color: const Color(0xFFE53935), size: 24),
                const SizedBox(width: 16),
                Expanded(child: Text(label)),
              ])));

  List<Widget> _sharingActions() => [
        _sharingDetail(
            'RECEIVED REPORTS (${_reports.length})', Icons.inbox_outlined, [
          if (_reports.isEmpty)
            const Padding(
                padding: EdgeInsets.all(8), child: Text('No pending reports.')),
          for (final report in _reports)
            Column(children: [
              ListTile(
                  title: Text(report['title'] as String? ??
                      '${report['sender']} • ${report['job']}'),
                  subtitle: Text(report['message'] as String)),
              if (_foreman && (report['changes'] as List? ?? []).isNotEmpty)
                OutlinedButton(
                    onPressed:
                        _busy ? null : () => _run(() => _applyReport(report)),
                    child: const Text('APPLY CHANGES'))
              else if ((report['changes'] as List? ?? []).isEmpty)
                OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                              _reports.remove(report);
                              await _save();
                            }),
                    child: const Text('MARK READ')),
            ]),
        ]),
        if (_foreman)
          _sharingButton(
              'SEND UPDATE', Icons.send_outlined, () => _run(() => _send(true)))
        else ...[
          _sharingButton(
              _outgoing.isEmpty
                  ? 'SEND UPDATE'
                  : 'SEND UPDATE (${_outgoing.length})',
              Icons.send_outlined,
              () => _run(() => _send(false))),
        ],
        _sharingButton(
            'OPEN PIPE & WIRE FILE', Icons.folder_open, () => _run(_open)),
        _sharingButton(
            'RESTORE PREVIOUS BOARD',
            Icons.restore,
            () => _run(() async {
                  if (await _confirm(
                      'Restore previous board?',
                      'Replace the current tasks, materials, notes, locations and inventory with the backup from before the last board import or applied report? Your current profile stays active. Use Open jobs for a different saved job.',
                      'Restore')) await widget.restoreBoard();
                })),
        _sharingDetail('SHARING HELP', Icons.help_outline, [
          Text(_foreman
              ? 'Send Update sends the complete updated job to the recipients you choose. Use a group message to distribute assignments to your crew. Each worker opens the attachment and views their own assignments. When a worker completes work or requests materials, they tap Send Update and send the report to you. Open the received attachment, tap Save report, then expand Received Reports in Sharing & Files. Tap Apply Changes and confirm to update your task list and materials. Share the updated Job Board with the crew when ready.'
              : 'Send Update sends your changed task statuses, material requests and optional message to the foreman. Open Pipe & Wire File to import the latest job and review your assignments.'),
          const SizedBox(height: 12),
          const Text(
              'Choose recipients in your phone’s share menu. Save received attachments to Files or Downloads, then open them here.'),
          const SizedBox(height: 12),
          const Text(
              'Restore Previous Board replaces the current board contents with the backup from before the last board import or applied report. To switch between saved jobs, use Open jobs in the folder menu.'),
        ]),
        if (widget.sharingDetailBuilder == null) const SizedBox(height: 8),
      ];

  Widget _inlineSharing() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_failed) return const Text('Could not open saved crew data.');
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _sharingActions());
  }

  @override
  Widget build(BuildContext context) => widget.inlineSharing
      ? _inlineSharing()
      : Scaffold(
          appBar: AppBar(
              title: Text(widget.initialAction == null
                  ? (_foreman ? 'FOREMAN' : 'WORKER')
                  : widget.initialAction == 'send'
                      ? 'SEND UPDATE'
                      : widget.initialAction == 'open'
                          ? 'OPEN FILE'
                          : 'RESTORE'),
              actions: widget.initialAction != null
                  ? null
                  : [
                      IconButton(
                          tooltip: 'Change profile',
                          onPressed: _busy || _loading
                              ? null
                              : () => setState(
                                  () => _showIdentity = !_showIdentity),
                          icon: const Icon(Icons.manage_accounts_outlined)),
                    ]),
          bottomNavigationBar: widget.initialAction != null
              ? null
              : JobBoardInfoBar(
                  text: _showIdentity
                      ? 'Choose your name and tap “That’s Me,” or create a profile.'
                      : _foreman
                          ? _foremanTip
                          : 'Open your assignments to update progress, request materials, or send an update.'),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : _failed
                  ? const Center(
                      child: Text(
                          'Could not open saved crew data. Nothing was changed.'))
                  : widget.initialAction != null
                      ? Center(
                          child: _busy
                              ? const CircularProgressIndicator()
                              : FilledButton(
                                  style: _actionStyle,
                                  onPressed: _quickAction,
                                  child: const Text('TRY AGAIN')))
                      : SafeArea(
                          child: ListView(
                              padding: const EdgeInsets.all(6),
                              children: [
                              if (!_showIdentity && _name.isNotEmpty)
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    child: Text(
                                        _job.isEmpty
                                            ? _name
                                            : '$_name • ${_job.toUpperCase()}',
                                        style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold))),
                              if (_showIdentity) ...[
                                OutlinedButton.icon(
                                    onPressed:
                                        _busy ? null : () => _run(_profile),
                                    icon: const Icon(Icons.person_add_outlined),
                                    label: const Text('CREATE / EDIT PROFILE')),
                                const SizedBox(height: 12),
                                if (!_foreman && _roster.isNotEmpty)
                                  ExpansionTile(
                                      controller: _profileChoices,
                                      initiallyExpanded: true,
                                      title: const Text('CHOOSE YOUR NAME'),
                                      children: [
                                        for (final person in _roster)
                                          ListTile(
                                              title: Text(person['name']!),
                                              subtitle:
                                                  Text(person['phone'] ?? ''),
                                              leading: Icon(
                                                  _profileId == person['id']
                                                      ? Icons.check_circle
                                                      : Icons.person_outline),
                                              onTap: _busy
                                                  ? null
                                                  : () => _run(() =>
                                                      _useProfile(person)),
                                              trailing: TextButton(
                                                  onPressed: _busy
                                                      ? null
                                                      : () => _run(() =>
                                                          _useProfile(person)),
                                                  child: Text(
                                                      _profileId == person['id']
                                                          ? 'ACTIVE'
                                                          : 'THAT’S ME'))),
                                      ]),
                                const SizedBox(height: 12),
                              ],
                              if (!widget.profileOnly &&
                                  !_foreman &&
                                  !_showIdentity)
                                FilledButton(
                                    style: _actionStyle,
                                    onPressed: _busy
                                        ? null
                                        : () =>
                                            Navigator.pop(context, 'workers'),
                                    child: const Text('MY ASSIGNMENTS')),
                              if (!widget.profileOnly && _foreman) ...[
                                Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                          child: FilledButton(
                                              style: _stepStyle(1),
                                              onPressed: _busy
                                                  ? null
                                                  : () => Navigator.pop(
                                                      context, 'tasks'),
                                              child: const FittedBox(
                                                  child:
                                                      Text('1. TASK LIST')))),
                                      const SizedBox(width: 8),
                                      Expanded(
                                          child: FilledButton(
                                              style: _stepStyle(2),
                                              onPressed: _busy
                                                  ? null
                                                  : () => setState(() =>
                                                      _showRoster =
                                                          !_showRoster),
                                              child: const FittedBox(
                                                  child: Text('2. WORKERS')))),
                                    ]),
                                const SizedBox(height: 12),
                                Row(children: [
                                  Expanded(
                                      child: FilledButton(
                                          style: _stepStyle(3),
                                          onPressed: _busy
                                              ? null
                                              : () => Navigator.pop(
                                                  context, 'locations'),
                                          child: const FittedBox(
                                              child: Text('3. LOCATION')))),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: FilledButton(
                                          style: _stepStyle(4),
                                          onPressed: _busy
                                              ? null
                                              : () => Navigator.pop(
                                                  context, 'materials'),
                                          child: const FittedBox(
                                              child: Text('4. MATERIALS')))),
                                ]),
                                const SizedBox(height: 12),
                                if (_showRoster) ...[
                                  Text('Crew roster (${_roster.length})'),
                                  SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton(
                                          onPressed: _busy
                                              ? null
                                              : () => Navigator.pop(
                                                  context, 'workers'),
                                          child: const Text(
                                              'VIEW WORKER ASSIGNMENTS'))),
                                  SizedBox(
                                      width: double.infinity,
                                      child: FilledButton.icon(
                                          style: _actionStyle,
                                          onPressed: _busy
                                              ? null
                                              : () => _run(() => _person()),
                                          icon: const Icon(Icons.add),
                                          label:
                                              const Text('ADD CREW MEMBERS'))),
                                  for (final person in _roster)
                                    ListTile(
                                        title: Text(person['name']!),
                                        subtitle: Text(person['phone']!),
                                        onTap: _busy
                                            ? null
                                            : () => _run(() => _person(person)),
                                        trailing: IconButton(
                                            icon: const Icon(
                                                Icons.delete_outline),
                                            onPressed: _busy
                                                ? null
                                                : () => _run(() async {
                                                      if (await _confirm(
                                                          'Remove crew member?',
                                                          'Remove ${person['name']} from this roster?',
                                                          'Remove')) {
                                                        _roster.remove(person);
                                                        await _save();
                                                      }
                                                    }))),
                                ],
                              ],
                              if (!widget.profileOnly && _foreman)
                                ExpansionTile(
                                    title: Text(_reports.isEmpty
                                        ? 'SHARING & FILES'
                                        : 'SHARING & FILES (${_reports.length})'),
                                    leading:
                                        const Icon(Icons.folder_open_outlined),
                                    expandedCrossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: _sharingActions()),
                            ])));
}
