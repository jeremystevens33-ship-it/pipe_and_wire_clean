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
      this.initialAction});
  final String? initialFileContents;
  final bool? initialForeman;
  final Future<void> Function() addWorkers, removeWorker;
  final String? initialAction;
  final Future<Map<String, dynamic>> Function() getBoard;
  final Future<void> Function(Map<String, dynamic>) applyBoard;
  final Future<void> Function()? beforeReplaceBoard;
  final Future<void> Function() restoreBoard;
  @override
  State<CrewSharingScreen> createState() => _CrewSharingScreenState();
}

class _CrewSharingScreenState extends State<CrewSharingScreen> {
  static const _key = 'pipe_wire_crew_v1';
  String _name = '', _job = '';
  String _profileId = '';
  bool _showIdentity = false;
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
      final board = await widget.getBoard(); // Wait for task/material saves.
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
        _foreman = data['foreman'] as bool;
        _roster.addAll((data['roster'] as List)
            .map((item) => Map<String, String>.from(item)));
        _reports.addAll((data['reports'] as List)
            .map((item) => Map<String, dynamic>.from(item)));
        _applied.addAll((data['applied'] as List).cast<String>());
        _ensureRosterIds();
      }
      _foreman = widget.initialForeman ?? _foreman;
      _showIdentity = _name.isEmpty;
      final known = _roster.map((p) => p['name']!.trim().toLowerCase()).toSet();
      for (final task in board['tasks'] as List) {
        for (final name in formatSpokenWorkers(task['worker'] as String? ?? '')
            .split(',')) {
          final label = name.trim();
          if (label.isNotEmpty && known.add(label.toLowerCase())) {
            _roster.add({'id': newCrewId(), 'name': label, 'phone': ''});
          }
        }
      }
      _ensureRosterIds();
      await _save();
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _loading = false);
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
          'Replace this board with the backup kept before the last imported Job Update?',
          'Restore')) {
        await widget.restoreBoard();
      }
    });
    if (success && completed && mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    final ok = await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode({
          'name': _name,
          'profileId': _profileId,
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
    var success = true;
    setState(() => _busy = true);
    try {
      await action();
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
                content: SizedBox(
                    width: double.maxFinite,
                    child: SingleChildScrollView(
                        child: Form(
                            key: key,
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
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
    _name = values[0];
    if (_profileId.isEmpty) _profileId = newCrewId();
    _job = values[1];
    _showIdentity = false;
    await _save();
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
    _profileChoices.collapse();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Active profile: $_name')));
    if (!_foreman) Navigator.pop(context, 'workers');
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
    if (update) {
      payload = await widget.getBoard();
      payload['crewRoster'] = _roster;
      if (!mounted ||
          !await _confirm(
              'Share Job Update?',
              'Includes this job’s tasks, notes, materials, inventory, saved material buttons, locations, and crew names/phone numbers. The recipient previews it before replacing their board.',
              'Choose recipient')) return false;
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
        payload: payload);
    final contents = packet.encode();
    if (utf8.encode(contents).length > 1024 * 1024)
      throw StateError('This update exceeds the 1 MB file limit.');
    if (!mounted) return false;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return false;
    await AppShare.file(filename: packet.filename, contents: contents);
    if (_outgoing.isNotEmpty &&
        mounted &&
        await _confirm(
            'Finished sharing?',
            'Only mark these changes shared after you have sent the attachment. Cancel keeps them ready to send.',
            'Mark shared')) {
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
        'Job: ${packet.job}\nFrom: ${packet.sender}\nPrepared: ${packet.created.toLocal()}\n\n';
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
          : 'Saving keeps this report without changing the board. To apply its task and requested-material changes, open Job Board → Foreman → Received Reports and tap Apply Changes. Inventory counts are not changed.';
      if (!await _confirm(
              'Import Crew Report?',
              '$heading${packet.payload['message']}$changeSummary\n\n$instructions',
              'Save report') ||
          !mounted) return;
      _reports.insert(0, {
        'id': packet.id,
        'sender': packet.sender,
        'job': packet.job,
        'message': packet.payload['message'],
        'changes': packet.payload['changes'] ?? [],
        'created': packet.created.toIso8601String()
      });
      if (_reports.length > 100) _reports.removeLast();
    } else {
      if (_outgoing.isNotEmpty) {
        throw StateError(
            'Send your pending changes and mark them shared before importing a replacement board.');
      }
      final payload = packet.payload;
      final roster = (payload['crewRoster'] as List? ?? [])
          .map((item) => Map<String, String>.from(item))
          .toList();
      if (!await _confirm(
              'Replace current Job Board?',
              '$heading${(payload['tasks'] as List).length} tasks\n${(payload['inventory'] as List).length} stock entries\n${(payload['materialButtons'] as List).length} saved button choices\n${roster.length} crew members\n\nThis REPLACES the current board and inventory; counts are not added together. A backup of the current board is kept. Local changes must be reported first. Sender names are not verified.',
              'Replace board') ||
          !mounted) return;
      await widget.beforeReplaceBoard?.call();
      await widget.applyBoard(payload);
      _job = packet.job;
      _roster
        ..clear()
        ..addAll(roster);
      _ensureRosterIds();
      // The coordinator's board supersedes these local edits only after warning.
    }
    _applied.add(packet.id);
    // Keep duplicate protection for all imported files, even if report display is trimmed.
    await _save();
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
    report['changesApplied'] = true;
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

  @override
  Widget build(BuildContext context) => Scaffold(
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
                          : () =>
                              setState(() => _showIdentity = !_showIdentity),
                      icon: const Icon(Icons.manage_accounts_outlined)),
                ]),
      bottomNavigationBar: widget.initialAction != null
          ? null
          : JobBoardInfoBar(
              text: _showIdentity
                  ? 'Choose your name and tap “That’s Me,” or create a profile.'
                  : _foreman
                      ? 'Open tasks, assign workers, or manage the crew. Share Job Board sends the board to your crew.'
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
                      child:
                          ListView(padding: const EdgeInsets.all(6), children: [
                      if (!_showIdentity && _name.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            child: Text(_job.isEmpty ? _name : '$_name • $_job',
                                style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold))),
                      if (!_foreman && !_showIdentity)
                        FilledButton(
                            style: _actionStyle,
                            onPressed: _busy
                                ? null
                                : () => Navigator.pop(context, 'workers'),
                            child: const Text('MY ASSIGNMENTS')),
                      if (_foreman) ...[
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                  child: FilledButton(
                                      style: _actionStyle,
                                      onPressed: _busy
                                          ? null
                                          : () =>
                                              Navigator.pop(context, 'tasks'),
                                      child: const FittedBox(
                                          child: Text('TASK LIST')))),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: FilledButton(
                                      style: _actionStyle,
                                      onPressed: _busy
                                          ? null
                                          : () =>
                                              Navigator.pop(context, 'workers'),
                                      child: const FittedBox(
                                          child: Text('WORKERS')))),
                            ]),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                              child: FilledButton(
                                  style: _actionStyle,
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                          Navigator.pop(context, 'locations'),
                                  child: const FittedBox(
                                      child: Text('LOCATION')))),
                          const SizedBox(width: 8),
                          Expanded(
                              child: FilledButton(
                                  style: _actionStyle,
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                          Navigator.pop(context, 'materials'),
                                  child: const FittedBox(
                                      child: Text('MATERIALS')))),
                        ]),
                        const SizedBox(height: 12),
                        ExpansionTile(
                            title:
                                Text('MANAGE CREW ROSTER (${_roster.length})'),
                            children: [
                              SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                      style: _actionStyle,
                                      onPressed: _busy
                                          ? null
                                          : () => _run(() => _person()),
                                      icon: const Icon(Icons.add),
                                      label: const Text('ADD CREW MEMBERS'))),
                              for (final person in _roster)
                                ListTile(
                                    title: Text(person['name']!),
                                    subtitle: Text(person['phone']!),
                                    onTap: _busy
                                        ? null
                                        : () => _run(() => _person(person)),
                                    trailing: IconButton(
                                        icon: const Icon(Icons.delete_outline),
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
                            ]),
                      ],
                      if (_showIdentity) ...[
                        ListTile(
                            title: Text(_name.isEmpty
                                ? (_roster.isEmpty
                                    ? 'Create a profile or add workers'
                                    : 'Choose your name below')
                                : _name),
                            subtitle:
                                Text(_job.isEmpty ? 'Choose a job name' : _job),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: _busy ? null : () => _run(_profile)),
                        ExpansionTile(
                            controller: _profileChoices,
                            initiallyExpanded: true,
                            title: const Text('CHOOSE YOUR NAME'),
                            trailing: !_foreman
                                ? null
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        IconButton(
                                            tooltip: 'Add workers',
                                            icon: const Icon(Icons.add),
                                            onPressed: _busy
                                                ? null
                                                : () => _run(() async {
                                                      await widget.addWorkers();
                                                      await _load();
                                                    })),
                                        IconButton(
                                            tooltip: 'Remove worker',
                                            icon: const Icon(Icons.remove),
                                            onPressed: _busy || _roster.isEmpty
                                                ? null
                                                : () => _run(() async {
                                                      await widget
                                                          .removeWorker();
                                                      await _load();
                                                    })),
                                      ]),
                            children: [
                              for (final person in _roster)
                                ListTile(
                                    title: Text(person['name']!),
                                    subtitle: Text(person['phone'] ?? ''),
                                    leading: Icon(_profileId == person['id']
                                        ? Icons.check_circle
                                        : Icons.person_outline),
                                    onTap: _busy
                                        ? null
                                        : () => _run(() => _useProfile(person)),
                                    trailing: TextButton(
                                        onPressed: _busy
                                            ? null
                                            : () =>
                                                _run(() => _useProfile(person)),
                                        child: Text(_profileId == person['id']
                                            ? 'ACTIVE'
                                            : 'THAT’S ME'))),
                            ]),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                            onPressed: _busy ? null : () => _run(_profile),
                            icon: const Icon(Icons.person_add_outlined),
                            label: const Text('CREATE / EDIT PROFILE')),
                        const SizedBox(height: 12),
                      ],
                      if (_foreman) ...[
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(_outgoing.isEmpty
                                ? 'No task or material changes waiting to send. Complete a task or update its materials, then return here. You can also send a message below.'
                                : '${_outgoing.length} task or material changes ready to review and send.')),
                        FilledButton.icon(
                            style: _actionStyle,
                            onPressed:
                                _busy ? null : () => _run(() => _send(false)),
                            icon: const Icon(Icons.send_outlined),
                            label: Text(_outgoing.isEmpty
                                ? 'SEND REPORT'
                                : 'SEND REPORT (${_outgoing.length})')),
                        if (_foreman) ...[
                          const SizedBox(height: 12),
                          FilledButton.icon(
                              style: _actionStyle,
                              onPressed:
                                  _busy ? null : () => _run(() => _send(true)),
                              icon: const Icon(Icons.share_outlined),
                              label: const Text('SHARE JOB BOARD'))
                        ],
                        const SizedBox(height: 12),
                        FilledButton.icon(
                            style: _actionStyle,
                            onPressed: _busy ? null : () => _run(_open),
                            icon: const Icon(Icons.folder_open),
                            label: const Text('OPEN PIPE & WIRE FILE')),
                        const SizedBox(height: 12),
                        FilledButton(
                            style: _actionStyle,
                            onPressed: _busy
                                ? null
                                : () => _run(() async {
                                      if (await _confirm(
                                          'Restore previous board?',
                                          'Replace this board with the backup kept before the last imported Job Update?',
                                          'Restore'))
                                        await widget.restoreBoard();
                                    }),
                            child: const Text('RESTORE PREVIOUS BOARD')),
                        const SizedBox(height: 12),
                        const ExpansionTile(
                          tilePadding: EdgeInsets.symmetric(horizontal: 12),
                          title: Text('SHARING & RESTORE HELP'),
                          childrenPadding: EdgeInsets.all(12),
                          children: [
                            Text(
                                'Send Report shares work changes or material requests. Share Job Board sends the whole board for the crew to import.'),
                            SizedBox(height: 12),
                            Text(
                                'Share through a phone app that supports files. Save received attachments to Files/Downloads, then open them here. No automatic sync or automatic sending. Saved phone numbers are a reference; choose recipients in the share app.'),
                            SizedBox(height: 12),
                            Text(
                                'Restore Previous Board replaces the current board with the backup saved before your last board import. It is not an undo button for individual edits.'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ExpansionTile(
                            title:
                                Text('RECEIVED REPORTS (${_reports.length})'),
                            children: [
                              for (final report in _reports)
                                Column(children: [
                                  ListTile(
                                      title: Text(
                                          '${report['sender']} • ${report['job']}'),
                                      subtitle:
                                          Text(report['message'] as String)),
                                  if ((report['changes'] as List? ?? [])
                                      .isNotEmpty)
                                    OutlinedButton(
                                        onPressed: _busy ||
                                                report['changesApplied'] == true
                                            ? null
                                            : () => _run(
                                                () => _applyReport(report)),
                                        child: Text(
                                            report['changesApplied'] == true
                                                ? 'CHANGES APPLIED'
                                                : 'APPLY CHANGES')),
                                ]),
                            ]),
                      ],
                    ])));
}
