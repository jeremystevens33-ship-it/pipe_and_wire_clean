import 'job_board_info_bar.dart';
import 'swirling_help_button.dart';
import 'dart:convert';

import 'tablet_tool_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'job_material_catalog.dart';
import 'job_material_entry.dart';
import 'job_material_voice.dart';
import 'job_input_field.dart';
import 'app_share.dart';
import 'job_inventory.dart';
import 'job_material_button_editor.dart';
import 'crew_sharing_screen.dart';
import 'crew_changes.dart';
import 'crew_packet.dart';
import 'job_material_print.dart';
import 'pw_pdf_preview.dart';

const _silver = Color(0xFFC0C0C0);
const _red = Color(0xFFE53935);
const _storageKey = 'job_board_v1';

final _jobBoardTheme = ThemeData.dark().copyWith(
  scaffoldBackgroundColor: Colors.black,
  colorScheme: const ColorScheme.dark(
    primary: _red,
    onPrimary: Colors.white,
    secondary: _silver,
    onSecondary: Colors.black,
    surface: Color(0xFF212121),
    onSurface: Colors.white,
    error: _red,
    onError: Colors.white,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
        backgroundColor: _red,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 44),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: _silver, width: 1.2))),
  ),
  textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
    foregroundColor: _silver,
    minimumSize: const Size(48, 44),
    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: _silver)),
  )),
  outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
    foregroundColor: Colors.white,
    side: const BorderSide(color: _silver, width: 1.2),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
  )),
  dialogTheme: DialogThemeData(
    backgroundColor: const Color(0xFF212121),
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: _silver, width: 1.2)),
  ),
  textSelectionTheme: const TextSelectionThemeData(
      cursorColor: _silver,
      selectionColor: Color(0x665E9BD3),
      selectionHandleColor: _silver),
  snackBarTheme: const SnackBarThemeData(
      backgroundColor: Color(0xFF323236),
      contentTextStyle: TextStyle(color: Colors.white),
      actionTextColor: Colors.white),
);

// Dialog routes live above the screen's Theme in the navigator. Apply the
// board theme explicitly so they cannot inherit the app's light theme.
Future<T?> _showJobDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool waitForDismissal = false,
}) async {
  ModalRoute<T>? route;
  final result = await showDialog<T>(
    context: context,
    builder: (dialogContext) {
      if (waitForDismissal) route = ModalRoute.of<T>(dialogContext);
      return Theme(data: _jobBoardTheme, child: builder(dialogContext));
    },
  );
  await route?.completed;
  return result;
}

class JobMaterial {
  JobMaterial(
      {required this.name,
      required this.quantity,
      this.size = '',
      this.category = 'Custom',
      this.sizeKind = 'text',
      this.unit = 'each',
      this.state = 'Needed',
      this.materialType = '',
      this.length = '',
      this.specification = ''});
  String name;
  String quantity;
  String size;
  String category;
  String sizeKind;
  String unit;
  String state;
  String materialType, length, specification;
  Map<String, dynamic> toJson() => {
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'state': state,
        'size': size,
        'category': category,
        'sizeKind': sizeKind,
        'materialType': materialType,
        'length': length,
        'specification': specification
      };
  factory JobMaterial.fromJson(Map<String, dynamic> json) => JobMaterial(
        name: json['name'] as String,
        quantity: json['quantity'] as String,
        size: json['size'] as String? ?? '',
        category: json['category'] as String? ?? 'Custom',
        sizeKind: json['sizeKind'] as String? ?? 'text',
        unit: json['unit'] as String,
        state: json['state'] as String,
        materialType: json['materialType'] as String? ?? '',
        length: json['length'] as String? ?? '',
        specification: json['specification'] as String? ?? '',
      );
}

/// Keep closed task sections inset; reclaim that width while working inside one.
class _TaskSectionWidth extends StatefulWidget {
  const _TaskSectionWidth({required this.builder});
  final Widget Function(bool, ValueChanged<bool>, ExpansibleController) builder;
  @override
  State<_TaskSectionWidth> createState() => _TaskSectionWidthState();
}

class _TaskSectionWidthState extends State<_TaskSectionWidth> {
  bool _expanded = false;
  final _controller = ExpansibleController();
  _TaskAccordionState? _accordion;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _accordion = context
        .dependOnInheritedWidgetOfExactType<_TaskAccordionScope>()
        ?.owner;
  }

  @override
  void dispose() {
    _accordion?.remove(_controller);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_expanded, (expanded) {
        setState(() => _expanded = expanded);
        _accordion?.changed(_controller, expanded);
      }, _controller);
}

class _TaskAccordion extends StatefulWidget {
  const _TaskAccordion({super.key, required this.child});
  final Widget child;
  @override
  State<_TaskAccordion> createState() => _TaskAccordionState();
}

class _TaskAccordionState extends State<_TaskAccordion> {
  final _anchor = GlobalKey();
  final _controllers = <ExpansibleController>{};
  ExpansibleController? _active;
  int _revision = 0;
  void remove(ExpansibleController controller) {
    _controllers.remove(controller);
    if (identical(_active, controller)) _active = null;
    ++_revision;
  }

  void changed(ExpansibleController controller, bool expanded) {
    _controllers.add(controller);
    if (expanded) {
      ++_revision;
      _active = controller;
      for (final other in _controllers.toList()) {
        if (!identical(other, controller) && other.isExpanded) other.collapse();
      }
    } else if (identical(_active, controller)) {
      _active = null;
      final revision = ++_revision;
      Future<void>.delayed(const Duration(milliseconds: 280), () {
        final anchorContext = _anchor.currentContext;
        if (!mounted ||
            revision != _revision ||
            _active != null ||
            anchorContext == null) return;
        if (!anchorContext.mounted) return;
        Scrollable.ensureVisible(anchorContext,
            alignment: 0, duration: const Duration(milliseconds: 200));
      });
    }
  }

  @override
  Widget build(BuildContext context) => _TaskAccordionScope(
      owner: this, child: Container(key: _anchor, child: widget.child));
}

class _TaskAccordionScope extends InheritedWidget {
  const _TaskAccordionScope({required this.owner, required super.child});
  final _TaskAccordionState owner;
  @override
  bool updateShouldNotify(_TaskAccordionScope oldWidget) =>
      owner != oldWidget.owner;
}

class _TaskHeader extends StatefulWidget {
  const _TaskHeader({super.key, required this.builder});
  final Widget Function(bool, ValueChanged<bool>) builder;
  @override
  State<_TaskHeader> createState() => _TaskHeaderState();
}

class _TaskHeaderState extends State<_TaskHeader> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) =>
      widget.builder(_expanded, (value) => setState(() => _expanded = value));
}

class BoardTask {
  BoardTask(
      {required this.id,
      required this.title,
      this.worker = '',
      this.location = '',
      this.notes = '',
      this.status = 'Not started',
      this.start,
      this.due,
      this.completed,
      List<JobMaterial>? materials})
      : materials = materials ?? [];
  final String id;
  String title;
  String worker;
  String location;
  String notes;
  String status;
  DateTime? start;
  DateTime? due;
  DateTime? completed;
  final List<JobMaterial> materials;
  bool get isComplete => status == 'Completed';
  List<String> get workers => crewWorkerNames(worker);

  String get workerLabel => workers.isEmpty ? 'Unassigned' : workers.join(', ');
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'worker': worker,
        'location': location,
        'notes': notes,
        'status': status,
        'start': start?.toIso8601String(),
        'due': due?.toIso8601String(),
        'completed': completed?.toIso8601String(),
        'materials': materials.map((m) => m.toJson()).toList(),
      };
  factory BoardTask.fromJson(Map<String, dynamic> json) => BoardTask(
        id: json['id'] as String,
        title: json['title'] as String,
        worker: json['worker'] as String,
        location: json['location'] as String? ?? '',
        notes: json['notes'] as String,
        status: json['status'] as String,
        start: DateTime.tryParse(json['start'] as String? ?? ''),
        due: DateTime.tryParse(json['due'] as String? ?? ''),
        completed: DateTime.tryParse(json['completed'] as String? ?? ''),
        materials: (json['materials'] as List)
            .map((m) =>
                JobMaterial.fromJson(Map<String, dynamic>.from(m as Map)))
            .toList(),
      );
}

class JobBoardScreen extends StatefulWidget {
  const JobBoardScreen(
      {super.key, this.initialFileContents, this.onInitialFileHandled});
  final String? initialFileContents;
  final VoidCallback? onInitialFileHandled;
  static final List<_JobBoardScreenState> _openBoards = [];

  static Future<bool> openInCurrentBoard(String contents) async {
    for (final board in _openBoards.reversed) {
      if (board.mounted &&
          !board._loading &&
          !board._loadFailed &&
          ModalRoute.of(board.context)?.isCurrent == true) {
        await board._openCrewSharing(
            action: 'open', initialFileContents: contents);
        return true;
      }
    }
    return false;
  }

  static Future<void> refreshCurrentBoard() async {
    for (final board in _openBoards.reversed) {
      if (board.mounted && ModalRoute.of(board.context)?.isCurrent == true) {
        await board._pendingSave;
        if (board.mounted) {
          for (final controller in board._mainControllers.values) {
            if (controller.isExpanded) controller.collapse();
          }
          board.setState(() {
            board._taskListOpen = false;
            board._openMainSection = null;
            board._activeBoardSection = null;
            board._filter = 'All';
            board._taskPage = 0;
          });
          await board._load(openInitialFile: false);
        }
        return;
      }
    }
  }

  @override
  State<JobBoardScreen> createState() => _JobBoardScreenState();
}

class _JobBoardScreenState extends State<JobBoardScreen> {
  final List<BoardTask> _tasks = [];
  final BoardTask _generalMaterials =
      BoardTask(id: 'general-materials', title: 'Unassigned materials');
  final List<Map<String, String>> _daily = [];
  final List<MaterialChoice> _rememberedMaterials = [];
  final List<InventoryItem> _inventory = [];
  final List<String> _savedLocations = [];
  final List<String> _crewNames = [];
  final _workerControllers = <String, ExpansibleController>{};
  final _workerHeaderKeys = <String, GlobalKey>{};
  String _activeWorker = '';
  String _activeJobName = '';
  bool _activeForeman = true;
  final _workersHeaderKey = GlobalKey();
  final _locationsHeaderKey = GlobalKey();
  final _materialsHeaderKey = GlobalKey();
  bool _jobMaterialsOpen = false;
  final Map<String, int> _materialPickerRevision = {};
  bool _loading = true;
  bool _loadFailed = false;
  Future<void> _pendingSave = Future<void>.value();
  static const _savedJobsKey = 'job_board_saved_jobs_v1';
  static const _currentJobNameKey = 'job_board_current_name_v1';
  String _filter = 'All';
  bool _compactTasks = true;
  static const _tasksPerPage = 5;
  int _taskPage = 0;
  bool _taskListOpen = false;
  int? _openMainSection;
  final _sharingTileKey = GlobalKey();
  final _mainControllers = <int, ExpansibleController>{
    for (var i = 2; i <= 7; i++) i: ExpansibleController()
  };
  void _mainExpanded(int section, bool expanded) {
    if (expanded) {
      setState(() {
        _openMainSection = section;
        _activeBoardSection = section;
        _infoText = _mainSectionTip(section);
        if (section != 1) _taskListOpen = false;
      });
      for (final entry in _mainControllers.entries) {
        if (entry.key != section && entry.value.isExpanded)
          entry.value.collapse();
      }
    } else if (_openMainSection == section) {
      setState(() {
        _openMainSection = null;
        _activeBoardSection = null;
        _infoText = _gettingStartedTip;
      });
    }
  }

  @override
  void dispose() {
    JobBoardScreen._openBoards.remove(this);
    for (final controller in _workerControllers.values) {
      controller.dispose();
    }
    for (final controller in _mainControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  final _taskListHeaderKey = GlobalKey();
  bool _draggingTask = false;
  int? _activeBoardSection;

  String _cleanLocation(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');
  String _locationKey(String value) => _cleanLocation(value).toLowerCase();
  String _formatLocationList(String value) => value
      .replaceAll(RegExp(r'\bcomma\b', caseSensitive: false), ',')
      .split(RegExp(r'[,;\n]+'))
      .map(_cleanLocation)
      .where((label) => label.isNotEmpty)
      .join(', ');
  List<String> get _locations {
    final locations = <String, String>{};
    for (final value in _savedLocations) {
      final label = _cleanLocation(value);
      if (label.isNotEmpty)
        locations.putIfAbsent(_locationKey(label), () => label);
    }
    for (final task in _tasks) {
      final label = _cleanLocation(task.location);
      if (label.isNotEmpty)
        locations.putIfAbsent(_locationKey(label), () => label);
    }
    return locations.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  void _activateSection(int section) {
    if (_activeBoardSection != section) {
      setState(() {
        _activeBoardSection = section;
        _infoText = _mainSectionTip(section);
      });
    }
  }

  static const _gettingStartedTip =
      'Choose Foreman to organize the job or Worker to view your assignments. Open Task list to add or manage tasks, or choose another section below.';
  String _infoText = _gettingStartedTip;

  String get _defaultTip {
    if (_activeWorker.isEmpty) return _gettingStartedTip;
    if (!_activeForeman) {
      return '1. My Assignments: Review and update work. 2. Job Materials: Request supplies. 3. Daily Notes: Record progress. 4. Sharing & Files: Send updates or open a shared job.';
    }
    if (_tasks.isEmpty) return '1. Task List: Add the work to be completed.';
    if (_crewNames.isEmpty && !_tasks.any((task) => task.workers.isNotEmpty)) {
      return '4. Workers: Add your crew and assign them to tasks.';
    }
    return 'Review your tasks, materials, locations and workers. Open 7. Sharing & Files to send the job to your crew.';
  }

  String _mainSectionTip(int section) => _sectionTip(switch (section) {
        4 when !_activeForeman && _activeWorker.isNotEmpty =>
          '1. My assignments',
        1 => '1. Task list',
        2 => '2. Job materials',
        3 => '3. Location',
        4 => '4. Workers',
        5 => '5. Calendar & due dates',
        6 => '6. Daily notes',
        _ => '7. Sharing & files',
      });

  String _sectionTip(String title) {
    if (title.contains('Sharing'))
      return _activeForeman
          ? 'Send Update sends the updated job, including new assignments, to everyone you choose in your phone’s share menu. You can send it to your crew in a group message. Open Pipe & Wire File to receive worker updates, then open Received Reports and apply their changes. Restore Previous Board brings back the board contents from before your last import or applied report. Use Open jobs to switch between saved jobs.'
          : 'Send Update shares your task progress, material requests and optional message with the foreman. Use Open Pipe & Wire File to receive the latest assignments. Restore Previous Board brings back the board contents from before your last import. Use Open jobs to switch between saved jobs.';
    if (title.contains('My assignments'))
      return 'Open an assigned task to update progress or request materials.';
    if (title == '1. Task list') {
      return 'Open a task to see its workers, location, materials, progress and dates. Use Add for new tasks. Check a task’s box when complete; left/right arrows browse five tasks at a time.';
    }
    if (title == '4. Workers') {
      return 'View assignments and start/due dates. Update progress, request materials, or send a completion or blocker update. Open File reviews a received .pw update or opens a shared rack. Restore replaces this board with the backup saved before the last board import.';
    }
    if (title.contains('Location')) {
      return 'Add a location when editing a task. Open an area to see its tasks.';
    }
    if (title.contains('Materials') || title.contains('materials')) {
      return 'Choose a material or tap the microphone. Check its size and quantity before adding.';
    }
    if (title.contains('Workers') || title.contains('worker')) {
      return 'View or assign workers for this task. Enter full names separated by commas, using typing or voice.';
    }
    if (title.contains('Daily notes')) {
      return 'Write a note inside a task to link it. All notes appear in Daily notes.';
    }
    if (title.contains('Dates') || title.contains('Calendar')) {
      return 'Set start and due dates. Check a task’s box when the work is complete.';
    }
    if (title.contains('Details')) {
      return 'Record progress or a blocked reason. Highlight a word to correct it with typing or voice.';
    }
    return 'Open a task’s cards to edit its workers, materials, notes, and dates.';
  }

  @override
  void initState() {
    super.initState();
    JobBoardScreen._openBoards.add(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load({bool openInitialFile = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final tasks = (data['tasks'] as List)
            .map((t) => BoardTask.fromJson(Map<String, dynamic>.from(t as Map)))
            .toList();
        final daily = (data['daily'] as List)
            .map((n) => Map<String, String>.from(n as Map))
            .toList();
        final remembered = (data['materialButtons'] as List? ?? [])
            .map((entry) => MaterialChoice.fromJson(
                Map<String, dynamic>.from(entry as Map)))
            .toList();
        final generalMaterials = (data['generalMaterials'] as List? ?? [])
            .map((entry) =>
                JobMaterial.fromJson(Map<String, dynamic>.from(entry as Map)))
            .toList();
        final inventory = (data['inventory'] as List? ?? [])
            .map((entry) =>
                InventoryItem.fromJson(Map<String, dynamic>.from(entry as Map)))
            .toList();
        if (!mounted) return;
        _tasks
          ..clear()
          ..addAll(tasks);
        _compactTasks = data['compactTasks'] as bool? ?? true;
        _daily
          ..clear()
          ..addAll(daily);
        _rememberedMaterials
          ..clear()
          ..addAll(remembered);
        _generalMaterials.materials
          ..clear()
          ..addAll(generalMaterials);
        _inventory
          ..clear()
          ..addAll(inventory);
        _savedLocations
          ..clear()
          ..addAll((data['locations'] as List? ?? []).cast<String>());
      }
      await _loadCrewNames();
    } catch (_) {
      _loadFailed = true;
    }
    if (mounted) setState(() => _loading = false);
    if (openInitialFile && mounted && widget.initialFileContents != null) {
      final onHandled = widget.onInitialFileHandled;
      try {
        if (!_loadFailed) {
          await _openCrewSharing(
              action: 'open', initialFileContents: widget.initialFileContents);
        }
      } finally {
        onHandled?.call();
      }
    }
  }

  Map<String, dynamic> _boardData() => {
        'tasks': _tasks.map((t) => t.toJson()).toList(),
        'daily': _daily,
        'locations': _locations,
        'compactTasks': _compactTasks,
        'inventory': _inventory.map((item) => item.toJson()).toList(),
        'generalMaterials':
            _generalMaterials.materials.map((m) => m.toJson()).toList(),
        'materialButtons':
            _rememberedMaterials.map((choice) => choice.toJson()).toList(),
      };

  Future<void> _applySharedBoard(Map<String, dynamic> data,
      {bool backup = true}) async {
    // Parse everything before mutating the board. Malformed files leave it intact.
    final tasks = (data['tasks'] as List)
        .map((value) => BoardTask.fromJson(Map<String, dynamic>.from(value)))
        .toList();
    if (tasks.map((task) => task.id).toSet().length != tasks.length ||
        tasks.any((task) =>
            task.id.isEmpty ||
            task.title.trim().isEmpty ||
            !['Not started', 'In progress', 'Blocked', 'Completed']
                .contains(task.status)))
      throw const FormatException('Invalid or duplicate task IDs.');
    final daily = (data['daily'] as List)
        .map((value) => Map<String, String>.from(value))
        .toList();
    if (daily.any((note) => note['text'] == null || note['date'] == null))
      throw const FormatException('Invalid daily note.');
    final inventory = (data['inventory'] as List)
        .map(
            (value) => InventoryItem.fromJson(Map<String, dynamic>.from(value)))
        .toList();
    if (inventory.any((item) =>
            !item.balance.isFinite ||
            item.balance < 0 ||
            !item.low.isFinite ||
            item.low < 0 ||
            item.name.isEmpty ||
            item.unit.isEmpty) ||
        inventory.map((item) => item.identity).toSet().length !=
            inventory.length)
      throw const FormatException(
          'Invalid inventory counts or duplicate items.');
    final materials = (data['generalMaterials'] as List)
        .map((value) => JobMaterial.fromJson(Map<String, dynamic>.from(value)))
        .toList();
    final buttons = (data['materialButtons'] as List)
        .map((value) =>
            MaterialChoice.fromJson(Map<String, dynamic>.from(value)))
        .toList();
    if (buttons.any((button) =>
        button.units.isEmpty || button.name.isEmpty || button.category.isEmpty))
      throw const FormatException('Invalid material button.');
    final locations = (data['locations'] as List).cast<String>();
    final compact = data['compactTasks'] as bool? ?? true;
    await _pendingSave;
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    if (backup &&
        !await prefs.setString(
            'job_board_before_import_v1', jsonEncode(_boardData())))
      throw StateError(
          'Could not back up the current board. Import cancelled.');
    if (!mounted) return;
    _tasks
      ..clear()
      ..addAll(tasks);
    _daily
      ..clear()
      ..addAll(daily);
    _inventory
      ..clear()
      ..addAll(inventory);
    _generalMaterials.materials
      ..clear()
      ..addAll(materials);
    _rememberedMaterials
      ..clear()
      ..addAll(buttons);
    _savedLocations
      ..clear()
      ..addAll(locations);
    _compactTasks = compact;
    _filter = 'All';
    _taskPage = 0;
    _taskListOpen = false;
    _activeBoardSection = null;
    _materialPickerRevision.clear();
    _save(collectCrewChanges: false);
    await _pendingSave;
    if (prefs.getString(_storageKey) != jsonEncode(_boardData()))
      throw StateError(
          'Could not persist this update. Your previous board backup is available.');
  }

  CrewSharingScreen _crewScreen({
    String? action,
    bool? foreman,
    String? initialFileContents,
    bool inline = false,
  }) =>
      CrewSharingScreen(
          initialAction: action,
          initialFileContents: initialFileContents,
          initialForeman: foreman,
          inlineSharing: inline,
          onSharingReady: inline
              ? () {
                  final context = _sharingTileKey.currentContext;
                  if (mounted && _openMainSection == 7 && context != null) {
                    Scrollable.ensureVisible(context,
                        alignment: 0,
                        duration: const Duration(milliseconds: 250));
                  }
                }
              : null,
          profileOnly: !inline && action == null,
          sharingActionStyle: inline ? _boardSilverActionStyle : null,
          sharingDetailBuilder: inline
              ? (title, icon, children) => _card(title, icon, children,
                  leadingColor: _red,
                  arrowColor: _red,
                  bottomMargin: 8,
                  tileHeight: 60,
                  scrollOnOpen: true,
                  infoTip: _sectionTip('Sharing'))
              : null,
          onChanged: () async {
            if (!mounted) return;
            await _loadCrewNames();
            if (mounted) setState(() {});
          },
          addWorkers: _addWorkers,
          removeWorker: _removeWorker,
          getBoard: () async {
            await _pendingSave;
            return jsonDecode(jsonEncode(_boardData())) as Map<String, dynamic>;
          },
          applyBoard: _applySharedBoard,
          beforeReplaceBoard: _archiveBeforeImport,
          restoreBoard: () async {
            final raw = (await SharedPreferences.getInstance())
                .getString('job_board_before_import_v1');
            if (raw == null)
              throw StateError(
                  'No previous imported-board backup is available.');
            await _applySharedBoard(Map<String, dynamic>.from(jsonDecode(raw)),
                backup: false);
          });

  Future<void> _openCrewSharing(
      {String? action, bool? foreman, String? initialFileContents}) async {
    final result = await Navigator.push<String>(
        context,
        MaterialPageRoute<String>(
            builder: (_) => Theme(
                data: _jobBoardTheme,
                child: _crewScreen(
                    action: action,
                    foreman: foreman,
                    initialFileContents: initialFileContents))));
    await _loadCrewNames();
    if (mounted) {
      for (final controller in _mainControllers.values) {
        if (controller.isExpanded) controller.collapse();
      }
      setState(() {
        _taskListOpen = false;
        _openMainSection = null;
        _activeBoardSection = null;
        _infoText = _gettingStartedTip;
      });
      if (result == 'report_saved') _mainControllers[7]!.expand();
    }
  }

  Future<void> _loadCrewNames() async {
    final prefs = await SharedPreferences.getInstance();
    _activeJobName = prefs.getString(_currentJobNameKey) ?? '';
    _activeWorker = '';
    _activeForeman = true;
    _crewNames.clear();
    final raw = prefs.getString('pipe_wire_crew_v1');
    if (raw == null) return;
    final data = jsonDecode(raw) as Map;
    if (_activeJobName.isEmpty) _activeJobName = data['job'] as String? ?? '';
    _activeWorker = data['name'] as String? ?? '';
    _activeForeman = data['foreman'] as bool? ?? true;
    _crewNames
      ..clear()
      ..addAll((data['roster'] as List).map((p) => p['name'] as String));
  }

  Future<void> _addWorkers() async {
    final values = await _form(
        'Add workers', ['Names (separate with commas)'], [''],
        multiline: 0, confirmLabel: 'Done');
    if (values == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('pipe_wire_crew_v1');
    final data = raw == null
        ? <String, dynamic>{
            'name': '',
            'profileId': '',
            'job': '',
            'foreman': true,
            'roster': <dynamic>[],
            'reports': <dynamic>[],
            'applied': <dynamic>[]
          }
        : Map<String, dynamic>.from(jsonDecode(raw));
    final roster = data['roster'] as List;
    final known =
        roster.map((p) => (p['name'] as String).trim().toLowerCase()).toSet();
    final names = [
      ..._tasks.expand((task) => task.workers),
      ...formatSpokenWorkers(values.first).split(',')
    ];
    for (final name in names) {
      final label = name.trim();
      if (label.isNotEmpty && known.add(label.toLowerCase())) {
        roster.add({'id': newCrewId(), 'name': label, 'phone': ''});
      }
    }
    if (!await prefs.setString('pipe_wire_crew_v1', jsonEncode(data))) {
      if (mounted) _message('Could not save workers. Please try again.');
      return;
    }
    await _loadCrewNames();
    if (mounted) setState(() {});
  }

  Future<void> _editWorkerContact(String worker) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('pipe_wire_crew_v1');
    if (raw == null || !mounted) return;
    final data = Map<String, dynamic>.from(jsonDecode(raw));
    final roster = data['roster'] as List;
    final index = roster.indexWhere(
        (person) => _workerKey(person['name'] as String) == _workerKey(worker));
    final phone = index < 0 ? '' : roster[index]['phone'] as String? ?? '';
    final values =
        await _form('Crew contact', ['Phone number (optional)'], [phone]);
    if (values == null || !mounted) return;
    if (index < 0) {
      roster.add({'id': newCrewId(), 'name': worker, 'phone': values.first});
    } else {
      roster[index]['phone'] = values.first;
    }
    if (!await prefs.setString('pipe_wire_crew_v1', jsonEncode(data))) {
      if (mounted) _message('Could not save this contact.');
      return;
    }
    await _loadCrewNames();
    if (mounted) setState(() {});
  }

  Future<void> _removeWorker() async {
    final names = {..._crewNames, ..._tasks.expand((task) => task.workers)}
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final name = await _showJobDialog<String>(
        context: context,
        builder: (ctx) =>
            SimpleDialog(title: const Text('Remove worker'), children: [
              for (final name in names)
                SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, name),
                    child: Text(name))
            ]));
    if (name == null || !mounted) return;
    final confirmed = await _showJobDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text('Remove $name?'),
                content: const Text(
                    'Remove this name from the crew and task assignments. Tasks, notes, and other workers will stay.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Remove'))
                ]));
    if (confirmed != true || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('pipe_wire_crew_v1');
    if (raw != null) {
      final data = Map<String, dynamic>.from(jsonDecode(raw));
      (data['roster'] as List).removeWhere((person) =>
          (person['name'] as String).trim().toLowerCase() ==
          name.trim().toLowerCase());
      if ((data['name'] as String).trim().toLowerCase() ==
          name.trim().toLowerCase()) {
        data['name'] = '';
        data['profileId'] = '';
      }
      if (!await prefs.setString('pipe_wire_crew_v1', jsonEncode(data))) {
        if (mounted)
          _message('Could not remove this worker. Please try again.');
        return;
      }
    }
    if (!mounted) return;
    for (final task in _tasks) {
      task.worker = task.workers
          .where((worker) =>
              worker.trim().toLowerCase() != name.trim().toLowerCase())
          .join(', ');
    }
    _crewNames.removeWhere(
        (worker) => worker.trim().toLowerCase() == name.trim().toLowerCase());
    if (_activeWorker.toLowerCase() == name.toLowerCase()) _activeWorker = '';
    _save();
  }

  ButtonStyle get _boardActionStyle => FilledButton.styleFrom(
      backgroundColor: const Color(0xFF252528),
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 48),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: _red, width: 1.2)));

  ButtonStyle get _boardSilverActionStyle => _boardActionStyle.copyWith(
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: _silver, width: 1.2))));

  Widget _workerAction(String label, VoidCallback? onPressed,
          {IconData? icon}) =>
      FilledButton(
          style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              backgroundColor: const Color(0xFF252528),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                  side: const BorderSide(color: _red, width: 1.2))),
          onPressed: onPressed,
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[
                  Icon(icon, size: 22),
                  const SizedBox(width: 8)
                ],
                Text(label,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
              ])));

  Future<void> _requestWorkerMaterial(String worker) async {
    final tasks =
        _tasksForWorker(worker).where((task) => !task.isComplete).toList();
    if (tasks.isEmpty) {
      _message('Assign a task to this worker before requesting its materials.');
      return;
    }
    final task = tasks.length == 1
        ? tasks.first
        : await _showJobDialog<BoardTask>(
            context: context,
            builder: (ctx) => SimpleDialog(
                    title: const Text('Request materials for'),
                    children: [
                      for (final task in tasks)
                        SimpleDialogOption(
                            onPressed: () => Navigator.pop(ctx, task),
                            child: Text(task.title))
                    ]));
    if (task == null || !mounted) return;
    await _showJobDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
                insetPadding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
                title: Text('Materials • ${task.title}'),
                content: SizedBox(
                    width: double.maxFinite,
                    child: SingleChildScrollView(child: _materialPicker(task))),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Done'))
                ]));
  }

  String _workerKey(String name) => crewWorkerKey(name);

  List<String> _uniqueWorkerNames(Iterable<String> names) {
    final unique = <String, String>{};
    for (final name in names) {
      final key = _workerKey(name);
      if (key.isNotEmpty) unique.putIfAbsent(key, () => name.trim());
    }
    return unique.values.toList();
  }

  String _canonicalWorkers(String text) {
    final roster = {for (final name in _crewNames) _workerKey(name): name};
    final names = formatSpokenWorkers(text)
        .split(',')
        .map((name) => roster[_workerKey(name)] ?? name.trim());
    return _uniqueWorkerNames(names).join(', ');
  }

  Widget _taskWorkerPicker(TextEditingController controller) => StatefulBuilder(
      builder: (context, update) => ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final assigned = _canonicalWorkers(value.text)
                .split(',')
                .where((name) => name.trim().isNotEmpty)
                .map((name) => name.trim())
                .toList();
            final selected = assigned.map(_workerKey).toSet();
            final choices = _uniqueWorkerNames([
              ..._crewNames,
              if (_activeWorker.isNotEmpty) _activeWorker,
              ...assigned
            ]);
            return InputDecorator(
                decoration: const InputDecoration(
                    labelText: 'Assign workers', border: OutlineInputBorder()),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (choices.isEmpty) const Text('No crew members yet.'),
                      Wrap(spacing: 6, runSpacing: 4, children: [
                        for (final name in choices)
                          FilterChip(
                              label: Text(name),
                              selected: selected.contains(_workerKey(name)),
                              onSelected: (checked) {
                                final names = [
                                  ...assigned.where((worker) =>
                                      _workerKey(worker) != _workerKey(name)),
                                  if (checked) name
                                ];
                                controller.text =
                                    _canonicalWorkers(names.join(', '));
                              }),
                      ]),
                      TextButton.icon(
                          onPressed: () async {
                            await _addWorkers();
                            if (context.mounted) update(() {});
                          },
                          icon: const Icon(Icons.person_add_outlined),
                          label: const Text('Add worker')),
                      if (assigned.isEmpty)
                        const Text('Unassigned',
                            style: TextStyle(color: Colors.white70)),
                    ]));
          }));

  List<BoardTask> _tasksForWorker(String worker) {
    final assigned = _tasks
        .where((task) => worker == 'Unassigned'
            ? task.workers.isEmpty
            : task.workers
                .any((name) => _workerKey(name) == _workerKey(worker)))
        .toList();
    return [
      ...assigned.where((task) => !task.isComplete),
      ...assigned.where((task) => task.isComplete),
    ];
  }

  List<Widget> _workerTasks(String worker) {
    final assigned = _tasksForWorker(worker);
    return [
      Padding(
        padding: const EdgeInsets.all(8),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (assigned.isEmpty)
            Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                    !_activeForeman && _activeWorker.isNotEmpty
                        ? 'No assignments for $worker on this job. Verify the job name and select your name using the profile icon, or open the latest Job Board from your foreman.'
                        : 'No tasks assigned to $worker yet. Assign tasks from Task List, or open a shared Job Board file.',
                    style: const TextStyle(color: Colors.white70))),
          for (var i = 0; i < assigned.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _taskCard(assigned[i], section: 4),
          ],
        ]),
      ),
    ];
  }

  String? _workerAssignmentSummary(String worker) {
    final tasks =
        _tasksForWorker(worker).where((task) => !task.isComplete).toList();
    if (tasks.isEmpty) return null;
    return '${tasks.first.title}${tasks.length > 1 ? ' • +${tasks.length - 1} more' : ''}';
  }

  Widget _sectionActions(Widget first, Widget second, [Widget? third]) =>
      Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 16),
          child: SizedBox(
              height: 52,
              child: Row(children: [
                Expanded(child: first),
                SizedBox(width: third == null ? 12 : 8),
                Expanded(child: second),
                if (third != null) ...[
                  const SizedBox(width: 8),
                  Expanded(child: third)
                ]
              ])));

  Future<void> _removeLocation() async {
    final location = await _showJobDialog<String>(
        context: context,
        builder: (ctx) =>
            SimpleDialog(title: const Text('Remove location'), children: [
              for (final name in _locations)
                SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, name),
                    child: Text(name))
            ]));
    if (location == null || !mounted) return;
    final confirmed = await _showJobDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text('Remove $location?'),
                content: const Text(
                    'Tasks will stay on the board with no location assigned.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Remove'))
                ]));
    if (confirmed != true || !mounted) return;
    _savedLocations
        .removeWhere((name) => _locationKey(name) == _locationKey(location));
    for (final task in _tasks) {
      if (_locationKey(task.location) == _locationKey(location))
        task.location = '';
    }
    _save();
  }

  void _save({bool collectCrewChanges = true}) {
    final locations = _locations;
    _savedLocations
      ..clear()
      ..addAll(locations);
    setState(() {});
    final snapshot = jsonEncode(_boardData());
    _pendingSave = _pendingSave.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final previous = prefs.getString(_storageKey);
        await recordCrewChanges(
            prefs, Map<String, dynamic>.from(jsonDecode(snapshot)),
            previous: previous == null
                ? {'tasks': <dynamic>[], 'generalMaterials': <dynamic>[]}
                : Map<String, dynamic>.from(jsonDecode(previous)),
            collect: collectCrewChanges);
        if (!await prefs.setString(_storageKey, snapshot)) {
          throw StateError('Save failed');
        }
      } catch (_) {
        if (mounted) {
          _message('Could not save changes on this phone. Please try again.');
        }
      }
    });
  }

  Future<void> _saveCurrentJob() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final jobs = Map<String, dynamic>.from(
          jsonDecode(prefs.getString(_savedJobsKey) ?? '{}'));
      final current = prefs.getString(_currentJobNameKey);
      final crew =
          jsonDecode(prefs.getString('pipe_wire_crew_v1') ?? '{}') as Map;
      final controller =
          TextEditingController(text: current ?? crew['job'] as String? ?? '');
      final form = GlobalKey<FormState>();
      final name = await _showJobDialog<String>(
        context: context,
        waitForDismissal: true,
        builder: (context) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          titlePadding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          contentPadding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
          title: const Text('Save Job Board'),
          content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                  child: Form(
                      key: form,
                      child: JobInputField(
                        controller: controller,
                        decoration: const InputDecoration(
                            labelText: 'Job name',
                            border: OutlineInputBorder()),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter a job name'
                                : null,
                        inlineActions: (done) => Row(children: [
                          Expanded(
                              child: OutlinedButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'))),
                          if (done != null) ...[
                            const SizedBox(width: 6),
                            Expanded(
                                child: OutlinedButton(
                                    onPressed: done,
                                    child: const Text('Done'))),
                          ],
                          const SizedBox(width: 6),
                          Expanded(
                              child: FilledButton(
                                  onPressed: () {
                                    if (form.currentState!.validate())
                                      Navigator.pop(
                                          context, controller.text.trim());
                                  },
                                  child: const Text('Save'))),
                        ]),
                      )))),
        ),
      );
      controller.dispose();
      if (name == null || !mounted) return;
      if (jobs.containsKey(name) && current != name) {
        final replace = await _showJobDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
                    title: Text('Replace $name?'),
                    content: const Text(
                        'This replaces the saved version of this job.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Replace'))
                    ]));
        if (replace != true || !mounted) return;
      }
      _save();
      await _pendingSave;
      if (!mounted) return;
      if (prefs.getString(_storageKey) != jsonEncode(_boardData()))
        throw StateError('Save failed');
      jobs[name] = _namedJobSnapshot(prefs);
      if (!await prefs.setString(_savedJobsKey, jsonEncode(jobs)) ||
          !await prefs.setString(_currentJobNameKey, name))
        throw StateError('Save failed');
      if (mounted) {
        setState(() => _activeJobName = name);
        _message('Saved $name. Open saved jobs to continue.');
      }
    } catch (_) {
      if (mounted)
        _message('Could not save or open this job. Please try again.');
    }
  }

  Map<String, dynamic> _namedJobSnapshot(SharedPreferences prefs) => {
        'board': _boardData(),
        'crew': prefs.getString('pipe_wire_crew_v1'),
        'changes': prefs.getString(crewChangesKey),
        'beforeImport': prefs.getString('job_board_before_import_v1'),
      };

  Map<String, dynamic> _savedJobs(SharedPreferences prefs) =>
      Map<String, dynamic>.from(
          jsonDecode(prefs.getString(_savedJobsKey) ?? '{}'));

  Future<void> _newJob() async {
    try {
      final values = await _form('New job', ['Job name'], [''],
          confirmLabel: 'Create job');
      if (values == null || !mounted) return;
      final name = values.first.trim();
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final jobs = _savedJobs(prefs);
      final current = prefs.getString(_currentJobNameKey);
      if (jobs.keys.any((job) => job.toLowerCase() == name.toLowerCase()) ||
          _activeJobName.toLowerCase() == name.toLowerCase()) {
        _message('That job already exists. Use Open jobs to switch to it.');
        return;
      }
      final board = <String, dynamic>{
        'tasks': [],
        'daily': [],
        'locations': [],
        'compactTasks': true,
        'inventory': [],
        'generalMaterials': [],
        'materialButtons':
            _rememberedMaterials.map((choice) => choice.toJson()).toList(),
      };
      final selected = <String, dynamic>{
        'board': board,
        'crew': jsonEncode({
          'name': '',
          'profileId': '',
          'job': name,
          'foreman': true,
          'roster': [],
          'reports': [],
          'applied': []
        }),
        'changes': jsonEncode({'baseline': board, 'changes': []}),
      };
      await _switchJob(prefs, jobs, current, name, selected);
      if (mounted) _message('Created $name. Set up its crew to get started.');
    } catch (_) {
      if (mounted) _message('Could not create a new job. Please try again.');
    }
  }

  Future<void> _chooseSavedJob() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      await _openSavedJob(
          prefs, _savedJobs(prefs), prefs.getString(_currentJobNameKey));
    } catch (_) {
      if (mounted) _message('Could not open the saved job. Please try again.');
    }
  }

  Future<void> _archiveCurrentNamedJob() async {
    await _pendingSave;
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_currentJobNameKey);
    if (name == null) return;
    final jobs = Map<String, dynamic>.from(
        jsonDecode(prefs.getString(_savedJobsKey) ?? '{}'));
    jobs[name] = _namedJobSnapshot(prefs);
    if (!await prefs.setString(_savedJobsKey, jsonEncode(jobs)) ||
        !await prefs.remove(_currentJobNameKey))
      throw StateError('Could not preserve your current named job.');
  }

  Future<String?> _archiveBeforeImport(String incomingJob,
      {required bool preservePending}) async {
    await _pendingSave;
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getString(_currentJobNameKey);
    final outgoingName = _activeJobName.trim();
    final sameJob = crewWorkerKey(outgoingName) == crewWorkerKey(incomingJob);
    if (sameJob && !preservePending) return null;

    final hasWork = _tasks.isNotEmpty ||
        _daily.isNotEmpty ||
        _inventory.isNotEmpty ||
        _generalMaterials.materials.isNotEmpty ||
        _rememberedMaterials.isNotEmpty ||
        _savedLocations.isNotEmpty;
    if (!preservePending && current == null && !hasWork) return null;

    final jobs = _savedJobs(prefs);
    bool exists(String name) =>
        jobs.keys.any((key) => crewWorkerKey(key) == crewWorkerKey(name));
    String archiveName;
    if (!sameJob &&
        current != null &&
        crewWorkerKey(current) != crewWorkerKey(incomingJob)) {
      archiveName = current;
    } else if (!sameJob && outgoingName.isNotEmpty && !exists(outgoingName)) {
      archiveName = outgoingName;
    } else {
      final base =
          '${outgoingName.isEmpty ? 'Previous job' : outgoingName} (Local copy)';
      archiveName = base;
      var suffix = 2;
      while (exists(archiveName) ||
          crewWorkerKey(archiveName) == crewWorkerKey(incomingJob)) {
        archiveName = '$base $suffix';
        suffix++;
      }
    }
    final snapshot = _namedJobSnapshot(prefs);
    final rawCrew = snapshot['crew'] as String?;
    if (rawCrew != null) {
      final crew = Map<String, dynamic>.from(jsonDecode(rawCrew));
      final realJob = crew['localBackupOf'] as String? ??
          crew['job'] as String? ??
          outgoingName;
      if (realJob.isNotEmpty &&
          crewWorkerKey(realJob) != crewWorkerKey(archiveName)) {
        crew['localBackupOf'] = realJob;
        snapshot['crew'] = jsonEncode(crew);
      }
    }
    jobs[archiveName] = snapshot;
    if (!await prefs.setString(_savedJobsKey, jsonEncode(jobs))) {
      throw StateError('Could not save the previous job. Import cancelled.');
    }
    if (!sameJob &&
        current != null &&
        !await prefs.remove(_currentJobNameKey)) {
      throw StateError('Could not switch jobs. Previous work was saved.');
    }
    return archiveName;
  }

  Future<void> _openSavedJob(SharedPreferences prefs, Map<String, dynamic> jobs,
      String? current) async {
    final name = await _showJobDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Open saved jobs'),
              content: SizedBox(
                  width: double.maxFinite,
                  child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (jobs.isEmpty) const Text('No saved jobs yet.'),
                    for (final name in jobs.keys)
                      ListTile(
                          title: Text(name),
                          subtitle: name == current
                              ? const Text('Current job')
                              : null,
                          onTap: () => Navigator.pop(context, name)),
                  ]))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'))
              ],
            ));
    if (!mounted || name == null || name == current) return;
    await _switchJob(prefs, jobs, current, name,
        Map<String, dynamic>.from(jobs[name] as Map));
    if (mounted) _message('Opened $name. Your previous job was saved.');
  }

  Future<void> _switchJob(SharedPreferences prefs, Map<String, dynamic> jobs,
      String? current, String name, Map<String, dynamic> selected) async {
    await _pendingSave;
    if (!mounted) return;
    final previous = Map<String, dynamic>.from(
        jsonDecode(jsonEncode(_namedJobSnapshot(prefs))));
    final hasWork = _tasks.isNotEmpty ||
        _daily.isNotEmpty ||
        _generalMaterials.materials.isNotEmpty ||
        _inventory.isNotEmpty ||
        _rememberedMaterials.isNotEmpty ||
        _savedLocations.isNotEmpty ||
        _crewNames.isNotEmpty ||
        _activeWorker.isNotEmpty ||
        _activeJobName.isNotEmpty;
    if (current != null || hasWork) {
      final profileName = _activeJobName.trim();
      final backupName = current ??
          (profileName.isNotEmpty &&
                  !jobs.keys.any(
                      (job) => job.toLowerCase() == profileName.toLowerCase())
              ? profileName
              : 'Recovered job ${DateTime.now().toIso8601String()}');
      jobs[backupName] = previous;
    }
    jobs[name] = selected;
    if (!await prefs.setString(_savedJobsKey, jsonEncode(jobs)))
      throw StateError('Could not preserve current job');
    if (!mounted) return;
    try {
      await _restoreJobSnapshot(prefs, name, selected);
    } catch (_) {
      await _restoreJobSnapshot(prefs, current, previous);
      rethrow;
    }
    if (mounted) {
      for (final controller in _mainControllers.values) {
        if (controller.isExpanded) controller.collapse();
      }
      setState(() {
        _openMainSection = null;
        _jobMaterialsOpen = false;
        _infoText = _gettingStartedTip;
      });
    }
  }

  Future<void> _restoreJobSnapshot(SharedPreferences prefs, String? name,
      Map<String, dynamic> selected) async {
    await _applySharedBoard(Map<String, dynamic>.from(selected['board'] as Map),
        backup: false);
    for (final entry in {
      'pipe_wire_crew_v1': selected['crew'],
      crewChangesKey: selected['changes'],
      'job_board_before_import_v1': selected['beforeImport'],
    }.entries) {
      final value = entry.value;
      final saved = value is String
          ? await prefs.setString(entry.key, value)
          : await prefs.remove(entry.key);
      if (!saved) throw StateError('Could not restore job details');
    }
    final nameSaved = name == null
        ? await prefs.remove(_currentJobNameKey)
        : await prefs.setString(_currentJobNameKey, name);
    if (!nameSaved) throw StateError('Could not set current job');
    await _loadCrewNames();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  String _date(DateTime? date) =>
      date == null ? 'Not set' : '${date.month}/${date.day}/${date.year}';
  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String _attention(BoardTask task) {
    if (task.isComplete) return 'Completed ${_date(task.completed)}';
    if (task.due == null) return task.status;
    if (task.due!.isBefore(_today)) return 'Overdue • ${_date(task.due)}';
    if (task.due == _today) return 'Due today • ${task.status}';
    return '${task.status} • Due ${_date(task.due)}';
  }

  Future<List<String>?> _form(
      String title, List<String> labels, List<String> values,
      {int multiline = -1,
      String confirmLabel = 'Save',
      bool taskDates = false}) async {
    final controllers =
        values.map((v) => TextEditingController(text: v)).toList();
    final key = GlobalKey<FormState>();
    Widget dateBox(BuildContext dialogContext, bool start) {
      final controller = controllers[start ? 4 : 5];
      return FormField<DateTime>(
        validator: (_) {
          final first = DateTime.tryParse(controllers[4].text);
          final last = DateTime.tryParse(controllers[5].text);
          return !start && first != null && last != null && last.isBefore(first)
              ? 'Due date must follow start'
              : null;
        },
        builder: (field) => ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, child) => InkWell(
            onTap: () async {
              final selected = await showDatePicker(
                  context: dialogContext,
                  initialDate: DateTime.tryParse(controller.text) ??
                      (!start
                          ? DateTime.tryParse(controllers[4].text)
                          : null) ??
                      _today,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2200));
              if (selected == null || !dialogContext.mounted) return;
              controller.text = selected.toIso8601String();
              field.didChange(selected);
            },
            child: InputDecorator(
              decoration: InputDecoration(
                  labelText: start ? 'Start date' : 'Due date',
                  border: const OutlineInputBorder(),
                  errorText: field.errorText,
                  suffixIcon: value.text.isEmpty
                      ? const Icon(Icons.calendar_today_outlined, size: 20)
                      : IconButton(
                          tooltip: 'Clear date',
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: () {
                            controller.clear();
                            field.didChange(null);
                          })),
              child: Text(value.text.isEmpty
                  ? 'Not set'
                  : _date(DateTime.tryParse(value.text))),
            ),
          ),
        ),
      );
    }

    final result = await _showJobDialog<List<String>>(
      context: context,
      waitForDismissal: true,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
                top: Radius.circular(8), bottom: Radius.circular(8)),
            side: BorderSide(color: _silver, width: 1.2)),
        backgroundColor: const Color(0xFF212121),
        child: SizedBox(
            width: double.infinity,
            child: SafeArea(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      child: Text(title,
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w800))),
                  Flexible(
                      child: Form(
                          key: key,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                      'Tap a microphone to dictate, or a keyboard to type.',
                                      style: TextStyle(
                                          color: Colors.white70, fontSize: 16)),
                                  const SizedBox(height: 12),
                                  for (var i = 0; i < labels.length; i++)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12),
                                      child: taskDates &&
                                              labels[i].startsWith('Workers') &&
                                              _crewNames.isNotEmpty
                                          ? _taskWorkerPicker(controllers[i])
                                          : JobInputField(
                                              textStyle:
                                                  const TextStyle(fontSize: 20),
                                              controller: controllers[i],
                                              minLines: 1,
                                              maxLines: null,
                                              appendSpeech: true,
                                              speechSeparator: labels[i]
                                                          .startsWith(
                                                              'Workers') ||
                                                      labels[i].startsWith(
                                                          'Locations')
                                                  ? ', '
                                                  : ' ',
                                              speechPauseMillis: labels[i]
                                                          .startsWith(
                                                              'Workers') ||
                                                      labels[i].startsWith(
                                                          'Locations')
                                                  ? 3000
                                                  : null,
                                              speechTransform: labels[i]
                                                      .startsWith('Locations')
                                                  ? _formatLocationList
                                                  : labels[i]
                                                          .startsWith('Workers')
                                                      ? formatSpokenWorkers
                                                      : i == multiline ||
                                                              labels[i] ==
                                                                  'Task name'
                                                          ? formatInchMeasurements
                                                          : null,
                                              decoration: InputDecoration(
                                                  labelText: labels[i],
                                                  floatingLabelBehavior:
                                                      FloatingLabelBehavior
                                                          .always,
                                                  labelStyle: const TextStyle(
                                                      fontSize: 17),
                                                  helperText: labels[i].startsWith(
                                                          'Locations')
                                                      ? 'Speak or type locations separated by commas: Room 201, Room 104, Electric room. Tap Done to add them all.'
                                                      : null,
                                                  helperMaxLines: 3,
                                                  border: const OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                          color: _silver)),
                                                  enabledBorder:
                                                      const OutlineInputBorder(
                                                          borderSide: BorderSide(
                                                              color: _silver)),
                                                  focusedBorder:
                                                      const OutlineInputBorder(
                                                          borderSide: BorderSide(
                                                              color: _silver,
                                                              width: 1.5))),
                                              validator: (v) => i == 0 &&
                                                      (v == null ||
                                                          (labels[i].startsWith(
                                                                  'Locations')
                                                              ? _formatLocationList(
                                                                      v)
                                                                  .isEmpty
                                                              : v
                                                                  .trim()
                                                                  .isEmpty))
                                                  ? 'Enter ${labels[i].toLowerCase()}'
                                                  : null,
                                            ),
                                    ),
                                  if (labels.contains(
                                          'Location / room (optional)') &&
                                      _locations.isNotEmpty)
                                    OutlinedButton.icon(
                                        icon: const Icon(
                                            Icons.location_on_outlined),
                                        label:
                                            const Text('Choose saved location'),
                                        style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(
                                                double.infinity, 48)),
                                        onPressed: () async {
                                          final location =
                                              await _showJobDialog<String>(
                                            context: context,
                                            builder: (pickerContext) =>
                                                AlertDialog(
                                              title: const Text(
                                                  'Choose saved location'),
                                              content: SizedBox(
                                                  width: double.maxFinite,
                                                  child: SingleChildScrollView(
                                                      child: Column(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                        for (final saved
                                                            in _locations)
                                                          ListTile(
                                                              title:
                                                                  Text(saved),
                                                              onTap: () =>
                                                                  Navigator.pop(
                                                                      pickerContext,
                                                                      saved)),
                                                      ]))),
                                              actions: [
                                                TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            pickerContext),
                                                    child: const Text('Cancel'))
                                              ],
                                            ),
                                          );
                                          if (location == null ||
                                              !context.mounted) return;
                                          final controller = controllers[
                                              labels.indexOf(
                                                  'Location / room (optional)')];
                                          controller.value = TextEditingValue(
                                              text: location,
                                              selection:
                                                  TextSelection.collapsed(
                                                      offset: location.length));
                                        }),
                                  if (taskDates) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                              child: dateBox(context, true)),
                                          const SizedBox(width: 8),
                                          Expanded(
                                              child: dateBox(context, false)),
                                        ]),
                                  ],
                                ]),
                          ))),
                  Padding(
                      padding: const EdgeInsets.all(6),
                      child: SizedBox(
                          height: 48,
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                    child: TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Cancel'))),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: FilledButton(
                                        onPressed: () {
                                          if (key.currentState!.validate())
                                            Navigator.pop(
                                                context,
                                                controllers
                                                    .map((c) => c.text.trim())
                                                    .toList());
                                        },
                                        child: Text(confirmLabel))),
                              ]))),
                ]))),
      ),
    );
    for (final controller in controllers) {
      controller.dispose();
    }
    return result;
  }

  Future<void> _addLocation() async {
    final values = await _form(
        'Add locations', ['Locations (separate with commas)'], [''],
        multiline: 0, confirmLabel: 'Done');
    if (!mounted || values == null) return;
    final existing = _locations.map(_locationKey).toSet();
    for (final label in _formatLocationList(values.first).split(', ')) {
      if (label.isNotEmpty && existing.add(_locationKey(label))) {
        _savedLocations.add(label);
      }
    }
    _save();
  }

  Widget _locationActions(String location) => Padding(
      padding: EdgeInsets.only(
          top: 12,
          bottom: _tasks.any((task) =>
                  _locationKey(task.location) == _locationKey(location))
              ? 12
              : 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48)),
            onPressed: () => _editTask(null, location),
            icon: const Icon(Icons.add),
            label: const Text('ADD TASK HERE')),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48)),
            onPressed: () => _assignLocationTasks(location),
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('ASSIGN EXISTING TASKS')),
      ]));

  Future<void> _assignLocationTasks(String location) async {
    final available = _tasks
        .where((task) => !task.isComplete && task.location.trim().isEmpty)
        .toList();
    final selected = <String>{};
    final result = await _showJobDialog<Set<String>>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
                  insetPadding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
                  title: Text('Assign existing tasks to $location'),
                  content: SizedBox(
                      width: double.maxFinite,
                      child: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text(
                            'Choose tasks that do not have a location yet.'),
                        if (available.isEmpty)
                          const Padding(
                              padding: EdgeInsets.all(12),
                              child: Text(
                                  'No unassigned tasks. Use Add Task Here to create one for this location.')),
                        for (final task in available)
                          CheckboxListTile(
                              value: selected.contains(task.id),
                              title: Text(task.title),
                              subtitle: Text(task.location.isEmpty
                                  ? 'No location'
                                  : task.location),
                              onChanged: (value) => update(() {
                                    if (value == true) {
                                      selected.add(task.id);
                                    } else {
                                      selected.remove(task.id);
                                    }
                                  })),
                      ]))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () =>
                            Navigator.pop(context, Set<String>.from(selected)),
                        child: const Text('Save'))
                  ],
                )));
    if (!mounted || result == null) return;
    for (final task in _tasks) {
      if (result.contains(task.id) &&
          task.location.trim().isEmpty &&
          !task.isComplete) {
        task.location = location;
      }
    }
    _save();
  }

  Future<void> _editTask([BoardTask? task, String initialLocation = '']) async {
    final values = await _form(
        task == null ? 'Add task' : 'Edit task',
        [
          'Task name',
          'Workers (separate names with commas)',
          'Details / blocked reason (optional)',
          'Location / room (optional)'
        ],
        [
          task?.title ?? '',
          task?.worker ?? '',
          task?.notes ?? '',
          task?.location ?? initialLocation,
          task?.start?.toIso8601String() ?? '',
          task?.due?.toIso8601String() ?? '',
        ],
        multiline: 2,
        taskDates: true);
    if (values == null || !mounted) return;
    if (task == null) {
      _tasks.add(BoardTask(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: values[0],
          worker: _canonicalWorkers(values[1]),
          location: _cleanLocation(values[3]),
          start: DateTime.tryParse(values[4]),
          due: DateTime.tryParse(values[5]),
          notes: values[2]));
    } else {
      task.title = values[0];
      task.worker = _canonicalWorkers(values[1]);
      task.notes = values[2];
      task.location = _cleanLocation(values[3]);
      task.start = DateTime.tryParse(values[4]);
      task.due = DateTime.tryParse(values[5]);
    }
    if (task == null) {
      _filter = 'All';
      _taskPage =
          (_tasks.where((t) => !t.isComplete).length - 1) ~/ _tasksPerPage;
    }
    _save();
  }

  void _setStatus(BoardTask task, String status) {
    final reopening = task.isComplete && status != 'Completed';
    if (reopening) _filter = 'All';
    task.status = status;
    task.completed = task.isComplete ? DateTime.now() : null;
    if (status == 'In progress') task.start ??= _today;
    if (reopening)
      _taskPage = _tasks.where(_matchesTaskFilter).toList().indexOf(task) ~/
          _tasksPerPage;
    _save();
  }

  Future<void> _deleteTask(BoardTask task) async {
    final remove = await _showJobDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Delete task?'),
              content: Text(
                  'Delete “${task.title}”, its materials, and its linked daily notes from this phone?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete')),
              ],
            ));
    if (remove != true || !mounted) return;
    _tasks.remove(task);
    _daily.removeWhere((note) => note['task'] == task.id);
    _save();
  }

  Future<void> _pickDate(BoardTask task, bool start) async {
    final current = start ? task.start : task.due;
    final chosen = await showDatePicker(
      context: context,
      initialDate: current ?? _today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(data: _jobBoardTheme, child: child!),
    );
    if (chosen == null || !mounted) return;
    if (start) {
      task.start = chosen;
    } else {
      task.due = chosen;
    }
    _save();
  }

  Future<bool> _material(BoardTask task,
      {MaterialChoice? choice,
      JobMaterial? material,
      VoiceMaterialDraft? draft,
      String category = 'Custom'}) async {
    if (draft?.buttonOnly == true) {
      return _createMaterialButton(task, draft!.name, draft.size);
    }
    final values = await _showJobDialog<MaterialEntryResult>(
        context: context,
        builder: (_) => MaterialEntryDialog(
            choice: draft?.choice ?? choice,
            buttonOnly: draft?.buttonOnly ?? false,
            savedCategories:
                _rememberedMaterials.map((choice) => choice.category).toList(),
            editing: material != null,
            materialType: material?.materialType ?? '',
            length: material?.length ?? '',
            specification: material?.specification ?? '',
            name: draft?.name ?? material?.name ?? '',
            size: draft?.size ?? material?.size ?? '',
            quantity: draft?.quantity ?? material?.quantity ?? '',
            initialUnit: draft?.unit,
            sourceText: draft?.transcript,
            unit: material?.unit ?? 'each',
            category: draft?.category ?? material?.category ?? category,
            sizeKind: material?.sizeKind ?? 'text'));
    if (values == null || !mounted) return false;
    if (material == null && !values.buttonOnly) {
      task.materials.add(JobMaterial(
          name: values.name,
          size: values.size,
          quantity: values.quantity,
          unit: values.unit,
          category: values.category,
          sizeKind: values.sizeKind,
          materialType: values.materialType,
          length: values.length,
          specification: values.specification));
    } else if (material != null) {
      material.name = values.name;
      material.materialType = values.materialType;
      material.length = values.length;
      material.specification = values.specification;
      material.size = values.size;
      material.quantity = values.quantity;
      material.unit = values.unit;
      material.category = values.category;
      material.sizeKind = values.sizeKind;
    }
    if (values.remember) {
      final identity = MaterialChoice(values.category, values.name).identity;
      final existing =
          _rememberedMaterials.where((choice) => choice.identity == identity);
      final saved = MaterialChoice(values.category, values.name,
          units: values.unit == 'each' ? const ['each'] : [values.unit],
          sizeKind: values.sizeKind,
          quickSizes: <String>{
            for (final choice in existing) ...choice.quickSizes,
            if (values.size.isNotEmpty) values.size,
          }.toList());
      if (!materialChoices.any((choice) => choice.identity == saved.identity)) {
        _rememberedMaterials
            .removeWhere((choice) => choice.identity == saved.identity);
        _rememberedMaterials.add(saved);
      }
    }
    _materialPickerRevision.update(task.id, (value) => value + 1,
        ifAbsent: () => 1);
    _save();
    if (values.buttonOnly)
      _message(
          'Button ready in ${values.category == 'Custom' ? 'Misc. / Low Voltage' : values.category}.');
    return true;
  }

  Future<bool> _createMaterialButton(
      BoardTask task, String name, String size) async {
    final choices = await _showJobDialog<List<MaterialChoice>>(
        context: context,
        builder: (_) => MaterialButtonEditor(name: name, size: size));
    if (!mounted || choices == null || choices.isEmpty) return false;
    for (final choice in choices) {
      _rememberedMaterials
          .removeWhere((old) => old.identity == choice.identity);
      _rememberedMaterials.add(choice);
    }
    _materialPickerRevision.update(task.id, (value) => value + 1,
        ifAbsent: () => 1);
    _save();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text('Saved ${choices.first.category} in the material buttons.')));
    return true;
  }

  Future<void> _voiceMaterial(BoardTask task, {bool typed = false}) async {
    final draft = await _showJobDialog<VoiceMaterialDraft>(
        context: context,
        builder: (_) => VoiceMaterialDialog(
            remembered: _rememberedMaterials,
            autoListen: !typed,
            autoType: typed));
    if (draft != null && mounted) await _material(task, draft: draft);
  }

  Future<void> _forgetMaterial(MaterialChoice choice) async {
    final remove = await _showJobDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Remove saved button?'),
              content: Text(
                  'Remove “${choice.name}” from quick choices? Materials already added to tasks will stay.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Remove'))
              ],
            ));
    if (remove == true && mounted) {
      _rememberedMaterials.remove(choice);
      _save();
    }
  }

  Future<void> _clearBoard() async {
    var clearButtons = false;
    final clear = await _showJobDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
              builder: (context, update) => AlertDialog(
                title: const Text('Clear board?'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text(
                      'This removes all open and completed tasks, assigned and unassigned materials, and daily notes from this phone.'),
                  CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Also remove saved material buttons'),
                      value: clearButtons,
                      onChanged: (value) =>
                          update(() => clearButtons = value!)),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Clear board'))
                ],
              ),
            ));
    if (clear != true || !mounted) return;
    await _pendingSave;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final previousName = prefs.getString(_currentJobNameKey);
    if (previousName != null) {
      try {
        await _archiveCurrentNamedJob();
      } catch (_) {
        if (mounted)
          _message('Could not preserve the named job. Nothing was cleared.');
        return;
      }
    }
    if (!mounted) return;
    _tasks.clear();
    _daily.clear();
    _generalMaterials.materials.clear();
    _savedLocations.clear();
    _materialPickerRevision.clear();
    _filter = 'All';
    if (clearButtons) _rememberedMaterials.clear();
    ScaffoldMessenger.of(context).clearSnackBars();
    if (previousName != null) {
      await prefs.setString(crewChangesKey,
          jsonEncode({'baseline': _boardData(), 'changes': []}));
      if (!mounted) return;
    }
    _save(collectCrewChanges: previousName == null);
  }

  Future<void> _dailyNote({Map<String, String>? note, BoardTask? task}) async {
    final options = [
      'General',
      ...(!_activeForeman && _activeWorker.isNotEmpty
              ? _tasksForWorker(_activeWorker)
              : _tasks)
          .map((t) => t.id)
    ];
    String selected = task?.id ??
        (options.contains(note?['task']) ? note!['task']! : options.first);
    final controller = TextEditingController(text: note?['text'] ?? '');
    final clearSignal = ValueNotifier<int>(0);
    final result = await _showJobDialog<Map<String, String>>(
        context: context,
        waitForDismissal: true,
        builder: (context) => StatefulBuilder(
              builder: (context, update) => AlertDialog(
                title: Text(note == null ? 'Daily note' : 'Edit daily note'),
                content: SizedBox(
                    width: 420,
                    child: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      if (task != null)
                        Text(task.title,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold))
                      else
                        DropdownButtonFormField<String>(
                          initialValue: selected,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Link to task'),
                          items: options
                              .map((id) => DropdownMenuItem(
                                  value: id,
                                  child: Text(
                                      id == 'General'
                                          ? 'General'
                                          : _tasks
                                              .firstWhere((t) => t.id == id)
                                              .title,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) => update(() => selected = v!),
                        ),
                      const SizedBox(height: 12),
                      JobInputField(
                          controller: controller,
                          appendSpeech: true,
                          speechSeparator: '\n',
                          speechPauseMillis: 3000,
                          clearSignal: clearSignal,
                          minLines: 4,
                          maxLines: 8,
                          speechTransform: formatInchMeasurements,
                          decoration: const InputDecoration(
                              labelText: 'Daily note',
                              hintText: 'What did you work on today?',
                              helperText:
                                  'Speak or type; select a word to replace it.',
                              helperMaxLines: 2,
                              border: OutlineInputBorder())),
                    ]))),
                actions: [
                  SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                                child: TextButton(
                                    style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4)),
                                    onPressed: () => clearSignal.value++,
                                    child: const Text('Clear'))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: TextButton(
                                    style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4)),
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel'))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: FilledButton(
                                    style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4)),
                                    onPressed: () {
                                      if (controller.text.trim().isEmpty)
                                        return;
                                      Navigator.pop(context, {
                                        'text': controller.text.trim(),
                                        'task': selected,
                                        'date': note?['date'] ??
                                            _today.toIso8601String()
                                      });
                                    },
                                    child: const Text('Save'))),
                          ])),
                ],
              ),
            ));
    clearSignal.dispose();
    controller.dispose();
    if (result != null && mounted) {
      if (note == null) {
        _daily.insert(0, result);
      } else {
        note
          ..clear()
          ..addAll(result);
      }
      _save();
    }
  }

  Widget _card(String title, IconData icon, List<Widget> children,
          {bool open = false,
          bool nested = false,
          bool accent = false,
          bool compact = false,
          bool maintainState = true,
          Widget? headerLeading,
          VoidCallback? onEdit,
          Widget? headerAction,
          bool scrollOnOpen = false,
          int? taskSection,
          ValueChanged<bool>? onExpanded,
          ExpansibleController? expansionController,
          bool expandedBorder = false,
          Color? arrowColor,
          Color? leadingColor,
          int? mainSection,
          bool showCompactSubtitle = false,
          EdgeInsets? contentPadding,
          double? bottomMargin,
          double? tileHeight,
          String? subtitle,
          String? infoTip,
          Key? tileKey}) =>
      Builder(
          builder: (cardContext) => Listener(
              onPointerDown: mainSection != null
                  ? (_) => _activateSection(mainSection)
                  : taskSection != null
                      ? (_) => _activateSection(taskSection)
                      : null,
              child: Container(
                margin: EdgeInsets.only(
                    bottom: bottomMargin ??
                        (nested
                            ? 8
                            : compact
                                ? 6
                                : 10)),
                decoration: BoxDecoration(
                  color: nested ? const Color(0xFFB3BAC1) : null,
                  gradient: nested
                      ? null
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: accent ||
                                  (mainSection != null &&
                                      _activeBoardSection == mainSection)
                              ? const [Color(0xFF44383C), Color(0xFF211A1D)]
                              : const [Color(0xFF29292D), Color(0xFF111111)]),
                  border: Border.all(
                      color: nested && expandedBorder
                          ? _silver
                          : nested ||
                                  accent ||
                                  (mainSection != null &&
                                      _activeBoardSection == mainSection)
                              ? _red
                              : _silver,
                      width: 1.2),
                  borderRadius: BorderRadius.circular(nested ? 10 : 14),
                ),
                child: Material(
                    type: MaterialType.transparency,
                    borderRadius: BorderRadius.circular(nested ? 10 : 14),
                    clipBehavior: Clip.antiAlias,
                    child: Theme(
                        data: _jobBoardTheme.copyWith(
                            dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          controller: expansionController ??
                              _mainControllers[mainSection],
                          key: tileKey,
                          initiallyExpanded: open,
                          onExpansionChanged: (expanded) async {
                            if (mainSection != null)
                              _mainExpanded(mainSection, expanded);
                            onExpanded?.call(expanded);
                            if (!expanded) {
                              if (mainSection == null &&
                                  _infoText ==
                                      (infoTip ?? _sectionTip(title))) {
                                setState(() => _infoText =
                                    _openMainSection == null
                                        ? _gettingStartedTip
                                        : _mainSectionTip(_openMainSection!));
                              }
                              return;
                            }
                            setState(() =>
                                _infoText = infoTip ?? _sectionTip(title));
                            if (!scrollOnOpen && mainSection == null) return;
                            await Future<void>.delayed(
                                const Duration(milliseconds: 250));
                            if (expansionController != null &&
                                !expansionController.isExpanded) return;
                            if (mainSection != null &&
                                _openMainSection != mainSection) return;
                            if (cardContext.mounted) {
                              await Scrollable.ensureVisible(cardContext,
                                  alignment: 0,
                                  duration: const Duration(milliseconds: 200));
                            }
                          },
                          maintainState: maintainState,
                          minTileHeight: tileHeight ??
                              (nested
                                  ? 52
                                  : compact
                                      ? 48
                                      : null),
                          visualDensity: compact
                              ? const VisualDensity(vertical: -2)
                              : null,
                          tilePadding: nested
                              ? const EdgeInsets.symmetric(horizontal: 10)
                              : compact
                                  ? const EdgeInsets.symmetric(horizontal: 6)
                                  : null,
                          leading: headerLeading ??
                              Icon(icon,
                                  color: leadingColor ?? _red,
                                  size: nested ? 20 : 24),
                          iconColor:
                              arrowColor ?? (nested ? Colors.black87 : _silver),
                          collapsedIconColor:
                              arrowColor ?? (nested ? Colors.black87 : _silver),
                          title: Row(children: [
                            Expanded(
                                child: Text(title,
                                    maxLines: compact && !showCompactSubtitle
                                        ? 1
                                        : null,
                                    overflow:
                                        compact ? TextOverflow.ellipsis : null,
                                    style: TextStyle(
                                        color: nested
                                            ? Colors.black
                                            : Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: compact ? 16 : 18))),
                            if (headerAction != null) headerAction,
                            if (onEdit != null && !compact)
                              IconButton(
                                  tooltip: 'Edit task',
                                  onPressed: onEdit,
                                  icon: const Icon(Icons.edit_outlined,
                                      color: _silver)),
                          ]),
                          subtitle: subtitle == null ||
                                  nested ||
                                  (compact && !showCompactSubtitle)
                              ? null
                              : Text(subtitle,
                                  maxLines: compact && !showCompactSubtitle
                                      ? 1
                                      : null,
                                  overflow:
                                      compact ? TextOverflow.ellipsis : null,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13)),
                          childrenPadding: contentPadding ??
                              (nested || taskSection != null
                                  ? EdgeInsets.zero
                                  : const EdgeInsets.fromLTRB(6, 0, 6, 12)),
                          children: nested
                              ? [
                                  Material(
                                    color: const Color(0xFF212121),
                                    borderRadius: const BorderRadius.vertical(
                                        bottom: Radius.circular(9)),
                                    child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: children)),
                                  )
                                ]
                              : children,
                        ))),
              )));

  Widget _section(String title, IconData icon, List<Widget> children,
          {String? subtitle}) =>
      _TaskSectionWidth(
          builder: (expanded, onExpanded, controller) => Padding(
              padding: EdgeInsets.symmetric(horizontal: expanded ? 0 : 12),
              child: _card(title, icon, children,
                  subtitle: subtitle,
                  nested: true,
                  expandedBorder: expanded,
                  scrollOnOpen: true,
                  expansionController: controller,
                  onExpanded: onExpanded)));

  Widget _empty(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Text(text, style: const TextStyle(color: Colors.white70)));

  Widget _taskCard(BoardTask task, {int section = 1}) => _TaskHeader(
      key: ValueKey('header-${task.id}'),
      builder: (expanded, changed) => _TaskAccordion(
          key: ValueKey('accordion-${task.id}'),
          child: _card(
              task.title,
              task.isComplete ? Icons.check_circle : Icons.assignment_outlined,
              [
                Align(
                  alignment: Alignment.centerRight,
                  child: PopupMenuButton<String>(
                    tooltip: 'Task actions',
                    onSelected: (action) {
                      if (action == 'edit') {
                        _editTask(task);
                      } else if (action == 'complete') {
                        _setStatus(task,
                            task.isComplete ? 'Not started' : 'Completed');
                      } else if (['up', 'down', 'top', 'bottom']
                          .contains(action)) {
                        _moveTask(task, action);
                      } else {
                        _deleteTask(task);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'edit', child: Text('Edit task')),
                      PopupMenuItem(
                          value: 'complete',
                          child: Text(task.isComplete
                              ? 'Reopen task'
                              : 'Complete task')),
                      const PopupMenuDivider(),
                      const PopupMenuItem(value: 'up', child: Text('Move up')),
                      const PopupMenuItem(
                          value: 'down', child: Text('Move down')),
                      const PopupMenuItem(
                          value: 'top', child: Text('Move to top')),
                      const PopupMenuItem(
                          value: 'bottom', child: Text('Move to bottom')),
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                          value: 'delete', child: Text('Delete task')),
                    ],
                  ),
                ),
                _section('Location', Icons.location_on_outlined, [
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(task.location.isEmpty
                          ? 'No location assigned'
                          : task.location),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => _editTask(task)),
                  TextButton.icon(
                      onPressed: () => _editTask(task),
                      icon: const Icon(Icons.place_outlined),
                      label: const Text('Assign / change location')),
                ]),
                _section(
                    'Workers',
                    Icons.person_outline,
                    [
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(task.workerLabel),
                          subtitle:
                              const Text('Assignment is saved on this phone.'),
                          trailing: IconButton(
                              tooltip: 'Edit workers',
                              onPressed: () => _editTask(task),
                              icon: const Icon(Icons.edit_outlined))),
                    ],
                    subtitle: task.workerLabel),
                _section(
                    'Materials',
                    Icons.inventory_2_outlined,
                    [
                      const Text(
                          'Pick a category, then a type. Choose a size and enter the quantity.',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      _materialPicker(task),
                      if (task.materials.isNotEmpty)
                        _card(
                            'Added materials (${task.materials.length})',
                            Icons.list_alt_outlined,
                            task.materials
                                .map((material) => _materialRow(task, material))
                                .toList(),
                            tileKey: ValueKey(
                                'added-${task.id}-${_materialPickerRevision[task.id] ?? 0}')),
                      if (task.materials.isEmpty)
                        _empty('No materials added yet.'),
                    ],
                    subtitle: '${task.materials.length} items'),
                _section('Details & progress', Icons.notes, [
                  Align(
                      alignment: Alignment.centerLeft,
                      child: Text(task.notes.isEmpty
                          ? 'Add instructions or a blocked reason with Edit.'
                          : task.notes)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: task.status,
                      key: ValueKey('${task.id}-${task.status}'),
                      decoration: const InputDecoration(
                          labelText: 'Status', border: OutlineInputBorder()),
                      items: [
                        'Not started',
                        'In progress',
                        'Blocked',
                        'Completed'
                      ]
                          .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) _setStatus(task, v);
                      }),
                ]),
                _section('Daily notes', Icons.today_outlined, [
                  FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF323236),
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side:
                                  const BorderSide(color: _silver, width: 1.2)),
                          textStyle: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1)),
                      onPressed: () => _dailyNote(task: task),
                      icon: const Icon(Icons.note_add_outlined),
                      label: const Text('ADD DAILY NOTE')),
                  ..._daily.where((n) => n['task'] == task.id).map(_noteRow),
                  if (!_daily.any((n) => n['task'] == task.id))
                    _empty(
                        'Add a note here. It also appears in 6. Daily notes.'),
                ]),
                _section('Dates & completion', Icons.event_outlined, [
                  _dateRow(task, true),
                  _dateRow(task, false),
                  if (task.completed != null)
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Completed'),
                        subtitle: Text(_date(task.completed))),
                  const Text(
                      'Due dates flag unfinished work here. Phone notifications are not connected yet.',
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                ]),
              ],
              subtitle:
                  '${task.workerLabel}${task.location.isEmpty ? '' : ' • ${task.location}'} • ${_attention(task)}',
              headerLeading: Tooltip(
                  message: task.isComplete ? 'Reopen task' : 'Mark complete',
                  child: Checkbox(
                    key: ValueKey('complete-${task.id}'),
                    value: task.isComplete,
                    onChanged: (value) =>
                        _setStatus(task, value! ? 'Completed' : 'Not started'),
                  )),
              onEdit: () => _editTask(task),
              taskSection: section,
              maintainState: false,
              scrollOnOpen: true,
              bottomMargin: section == 4 ? 0 : null,
              compact: section != 4 && _compactTasks && !expanded,
              showCompactSubtitle: expanded,
              onExpanded: changed,
              tileKey: ValueKey('task-${task.id}'))));

  bool _matchesTaskFilter(BoardTask task) =>
      !task.isComplete &&
      (_filter == 'All' ||
          (_filter == 'Due today'
              ? task.due == _today
              : task.status == 'Blocked'));

  void _scrollTaskListHeader() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final headerContext = _taskListHeaderKey.currentContext;
      if (headerContext != null && mounted)
        Scrollable.ensureVisible(headerContext,
            alignment: 0, duration: const Duration(milliseconds: 200));
    });
  }

  void _showTaskPage(int page) {
    setState(() => _taskPage = page);
    _scrollTaskListHeader();
  }

  void _moveTask(BoardTask task, String action) {
    final matching = _tasks.where(_matchesTaskFilter).toList();
    final index = matching.indexOf(task);
    if (index < 0) return;
    final target = switch (action) {
      'top' => 0,
      'bottom' => matching.length - 1,
      'up' => (index - 1).clamp(0, matching.length - 1).toInt(),
      _ => (index + 1).clamp(0, matching.length - 1).toInt()
    };
    _taskPage = target ~/ _tasksPerPage;
    _reorderTasks(matching, index, target > index ? target + 1 : target);
    _scrollTaskListHeader();
  }

  Widget _taskControl(String label, bool selected, VoidCallback? onPressed,
          [IconData? icon]) =>
      SizedBox(
        height: 44,
        child: OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              backgroundColor: selected ? _silver : const Color(0xFF323236),
              foregroundColor: selected ? Colors.black : Colors.white,
              textStyle:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            child: icon == null
                ? FittedBox(
                    fit: BoxFit.scaleDown, child: Text(label, maxLines: 1))
                : Tooltip(
                    message: label, child: Icon(icon, semanticLabel: label))),
      );

  Widget _taskPageArrows(int total) => SizedBox(
      height: 44,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            child: OutlinedButton(
          style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: _draggingTask || _taskPage == 0
              ? null
              : () => _showTaskPage(_taskPage - 1),
          child: const Tooltip(
              message: 'Previous five tasks', child: Icon(Icons.chevron_left)),
        )),
        const SizedBox(width: 6),
        Expanded(
            child: OutlinedButton(
          style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: _draggingTask || (_taskPage + 1) * _tasksPerPage >= total
              ? null
              : () => _showTaskPage(_taskPage + 1),
          child: const Tooltip(
              message: 'Next five tasks', child: Icon(Icons.chevron_right)),
        )),
      ]));

  Widget _taskControls(int total) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
                child: _taskControl(
                    ['All', 'Due today', 'Blocked'][i],
                    _filter == ['All', 'Due today', 'Blocked'][i],
                    _draggingTask
                        ? null
                        : () => setState(() {
                              _filter = ['All', 'Due today', 'Blocked'][i];
                              _taskPage = 0;
                            }))),
          ],
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _taskControl(
                  'Collapse task summaries',
                  _compactTasks,
                  _draggingTask
                      ? null
                      : () {
                          _compactTasks = true;
                          _save();
                        },
                  Icons.keyboard_arrow_up)),
          const SizedBox(width: 8),
          Expanded(
              child: _taskControl(
                  'Expand task summaries',
                  !_compactTasks,
                  _draggingTask
                      ? null
                      : () {
                          _compactTasks = false;
                          _save();
                        },
                  Icons.keyboard_arrow_down)),
          const SizedBox(width: 8),
          Expanded(child: _taskPageArrows(total)),
        ]),
        if (total > _tasksPerPage)
          Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  '${_taskPage * _tasksPerPage + 1}–${((_taskPage + 1) * _tasksPerPage).clamp(0, total)} of $total',
                  style: const TextStyle(color: Colors.white70))),
      ]);

  void _toggleTaskList() {
    final opening = !_taskListOpen;
    setState(() {
      _taskListOpen = opening;
      _activeBoardSection = _taskListOpen ? 1 : null;
    });
    _mainExpanded(1, opening);
    if (_taskListOpen) _scrollTaskListHeader();
  }

  void _openTaskList() {
    setState(() {
      _taskListOpen = true;
      _activeBoardSection = 1;
    });
    _mainExpanded(1, true);
    _scrollTaskListHeader();
  }

  void _reorderTasks(List<BoardTask> visible, int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex--;
    if (oldIndex == newIndex) return;
    final ordered = List<BoardTask>.of(visible);
    ordered.insert(newIndex, ordered.removeAt(oldIndex));
    final ids = visible.map((task) => task.id).toSet();
    var next = 0;
    // Reordering a filtered view changes only its existing slots. Hidden and
    // completed tasks retain their positions and data.
    for (var index = 0; index < _tasks.length; index++) {
      if (ids.contains(_tasks[index].id)) _tasks[index] = ordered[next++];
    }
    _save();
  }

  Widget _taskListSliver(List<BoardTask> visible, List<BoardTask> open,
          List<BoardTask> completed, int totalVisible) =>
      SliverPadding(
        padding: const EdgeInsets.only(bottom: 10),
        sliver: DecoratedSliver(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _activeBoardSection == 1
                    ? const [Color(0xFF44383C), Color(0xFF211A1D)]
                    : const [Color(0xFF29292D), Color(0xFF111111)]),
            border: Border.all(
                color: _activeBoardSection == 1 ? _red : _silver, width: 1.2),
            borderRadius: BorderRadius.circular(14),
          ),
          sliver: SliverMainAxisGroup(slivers: [
            SliverToBoxAdapter(
                child: ListTile(
              key: _taskListHeaderKey,
              leading: const Icon(Icons.checklist, color: _red),
              title: const Text('1. Task list',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18)),
              subtitle: const Text('View and edit tasks • Five tasks per page',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              trailing: Icon(
                  _taskListOpen ? Icons.expand_less : Icons.expand_more,
                  color: _silver),
              onTap: _draggingTask ? null : _toggleTaskList,
            )),
            if (_taskListOpen) ...[
              SliverToBoxAdapter(
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: OutlinedButton.icon(
                                        style: _boardActionStyle,
                                        onPressed: () => _editTask(),
                                        icon: const Icon(Icons.add),
                                        label: const Text('ADD')))),
                            _taskControls(totalVisible),
                          ]))),
              SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  sliver: SliverReorderableList(
                    itemCount: visible.length,
                    findChildIndexCallback: (key) {
                      final index = visible.indexWhere(
                          (task) => ValueKey('order-${task.id}') == key);
                      return index < 0 ? null : index;
                    },
                    onReorderStart: (_) => setState(() => _draggingTask = true),
                    onReorderEnd: (_) => setState(() => _draggingTask = false),
                    onReorder: (oldIndex, newIndex) =>
                        _reorderTasks(visible, oldIndex, newIndex),
                    proxyDecorator: (child, index, animation) =>
                        AnimatedBuilder(
                            animation: animation,
                            child: child,
                            builder: (context, child) => Theme(
                                data: _jobBoardTheme,
                                child: Material(
                                    color: Colors.transparent,
                                    child: Container(
                                        decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                                color: _silver, width: 2),
                                            boxShadow: [
                                              BoxShadow(
                                                  color: _silver.withValues(
                                                      alpha: 0.25 *
                                                          animation.value),
                                                  blurRadius: 12,
                                                  spreadRadius: 2)
                                            ]),
                                        child: child)))),
                    itemBuilder: (context, index) =>
                        ReorderableDelayedDragStartListener(
                      key: ValueKey('order-${visible[index].id}'),
                      index: index,
                      child: _taskCard(visible[index]),
                    ),
                  )),
              SliverToBoxAdapter(
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (visible.isEmpty)
                              _empty(open.isEmpty
                                  ? 'Your working clipboard starts here. Add a task above.'
                                  : 'No tasks match this filter.'),
                            _card(
                                'Completed',
                                Icons.task_alt,
                                completed.isEmpty
                                    ? [
                                        _empty(
                                            'Completed tasks will move here.')
                                      ]
                                    : completed.map(_completedTaskRow).toList(),
                                subtitle: '${completed.length} tasks'),
                          ]))),
            ],
          ]),
        ),
      );

  Widget _completedTaskRow(BoardTask task) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Tooltip(
            message: 'Reopen task',
            child: Checkbox(
              key: ValueKey('complete-${task.id}'),
              value: true,
              onChanged: (_) => _setStatus(task, 'Not started'),
            )),
        title: Text(task.title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      );

  ButtonStyle get _wideMaterialButtonStyle => FilledButton.styleFrom(
      backgroundColor: const Color(0xFF171717),
      foregroundColor: Colors.white,
      minimumSize: const Size(double.infinity, 52),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: _silver, width: 1.2)));

  Widget _materialPicker(BoardTask task) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: TextButton.icon(
                  onPressed: () => _voiceMaterial(task, typed: true),
                  icon: const Icon(Icons.add),
                  label: const Text('ADD'))),
          Expanded(
              child: Center(
                  child: IconButton.outlined(
                      tooltip: 'Speak material',
                      style: IconButton.styleFrom(
                          minimumSize: const Size(56, 56),
                          foregroundColor: _red),
                      icon: const Icon(Icons.mic, size: 32),
                      onPressed: () => _voiceMaterial(task)))),
          const Expanded(child: SizedBox.shrink()),
        ]),
        const SizedBox(height: 8),
        MaterialCategoryPicker(
            key: ValueKey(
                'materials-${task.id}-${_materialPickerRevision[task.id] ?? 0}'),
            remembered: _rememberedMaterials,
            onPick: (choice) => _material(task, choice: choice),
            onCustom: (category) => _material(task, category: category),
            onForget: _forgetMaterial),
        const SizedBox(height: 8),
        FilledButton.icon(
            style: _wideMaterialButtonStyle,
            onPressed: () => _material(task),
            icon: const Icon(Icons.add),
            label: const Text('ADD CUSTOM MATERIAL')),
        if (identical(task, _generalMaterials)) ...[
          const SizedBox(height: 6),
          FilledButton.icon(
              style: _wideMaterialButtonStyle,
              onPressed: _openInventory,
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('INVENTORY')),
        ],
        const SizedBox(height: 8),
      ]);

  void _openInventory() => Navigator.push<void>(
      context,
      MaterialPageRoute(
          builder: (_) => Theme(
              data: _jobBoardTheme,
              child: JobInventoryScreen(
                  items: _inventory,
                  remembered: _rememberedMaterials,
                  onChanged: _save,
                  onRemember: (choice) {
                    if (!materialChoices
                            .any((item) => item.identity == choice.identity) &&
                        !_rememberedMaterials
                            .any((item) => item.identity == choice.identity)) {
                      _rememberedMaterials.add(choice);
                      _save();
                    }
                  },
                  onForget: _forgetMaterial))));

  Future<void> _shareJobMaterials() async {
    final groups = [
      _generalMaterials,
      ..._tasks.where((task) => !task.isComplete),
    ].where((task) => task.materials.isNotEmpty).toList();
    if (groups.isEmpty) return;
    final printGroups = [
      for (final task in groups)
        JobMaterialPrintGroup(
            title: task.title,
            location: task.location,
            rows: [
              for (final material in task.materials)
                JobMaterialPrintRow(
                  quantity:
                      material.quantity.isEmpty ? 'TBD' : material.quantity,
                  unit: material.unit == 'each'
                      ? 'ea'
                      : material.unit == 'feet'
                          ? 'ft'
                          : material.unit,
                  size: material.size,
                  name: _materialLabel(material),
                  details: [
                    if (material.materialType.isNotEmpty &&
                        material.materialType != material.name)
                      material.materialType,
                    if (material.length.isNotEmpty)
                      'Length: ${material.length}',
                    if (material.specification.isNotEmpty)
                      material.specification,
                  ].join('\n'),
                ),
            ]),
    ];
    var jobName = '';
    try {
      final raw = (await SharedPreferences.getInstance())
          .getString('pipe_wire_crew_v1');
      if (raw != null) {
        final profile = jsonDecode(raw);
        if (profile is Map && profile['job'] is String) {
          jobName = (profile['job'] as String).trim();
        }
      }
    } on FormatException {
      // The material list is still available when the optional profile is missing or unreadable.
    }
    if (!mounted) return;
    final preparedDate = _date(DateTime.now());
    final text = formatJobMaterialsText(
        printGroups.expand((group) => group.rows).toList(), preparedDate);
    final share = await _showJobDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
              title: const Text('Share current job materials list?'),
              content: SizedBox(
                  width: double.maxFinite,
                  child: SingleChildScrollView(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        const Text(
                            'Share a formatted PDF or send the quick text list. Choose the recipient in the phone’s share menu.'),
                        const SizedBox(height: 16),
                        SelectableText(text,
                            style: const TextStyle(fontSize: 16, height: 1.4)),
                      ]))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel')),
                TextButton.icon(
                    onPressed: () => Navigator.pop(context, 'text'),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share text')),
                FilledButton.icon(
                    onPressed: () => Navigator.pop(context, 'pdf'),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Share PDF')),
              ],
            ));
    if (share == null || !mounted) return;
    // Let the confirmation close before presenting a native share sheet.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    try {
      if (share == 'pdf') {
        final bytes = await buildJobMaterialsPdf(
            jobName: jobName, preparedDate: preparedDate, groups: printGroups);
        if (!mounted) return;
        await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PwPdfPreview(
                bytes: bytes,
                filename: 'pipe-and-wire-job-materials.pdf',
                pageFormat: jobMaterialsPageFormat)));
      } else {
        await AppShare.text(title: 'Job materials', text: text);
      }
    } on PlatformException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                error.message ?? 'Could not open sharing. Please try again.')));
    } on MissingPluginException {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Sharing is unavailable in this installed build.')));
    } catch (error) {
      if (mounted)
        _message('Could not prepare the materials export. Please try again.');
    }
  }

  Future<void> _assignMaterial(BoardTask from, JobMaterial material) async {
    final choices = [
      _generalMaterials,
      ..._tasks.where((t) => !t.isComplete || identical(t, from))
    ];
    var selected = from.id;
    final id = await _showJobDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
                  title: const Text('Assign material'),
                  insetPadding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
                  content: SizedBox(
                      width: double.maxFinite,
                      child: DropdownButtonFormField<String>(
                        initialValue: selected,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Task'),
                        items: choices
                            .map((task) => DropdownMenuItem(
                                value: task.id,
                                child: Text(
                                    '${task.title}${task.location.isEmpty ? '' : ' — ${task.location}'}',
                                    overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (value) => update(() => selected = value!),
                      )),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, selected),
                        child: const Text('Assign')),
                  ],
                )));
    if (!mounted || id == null || id == from.id) return;
    final target = choices.firstWhere((t) => t.id == id);
    from.materials.remove(material);
    target.materials.add(material);
    _save();
  }

  Widget _dateRow(BoardTask task, bool start) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(start ? 'Date started' : 'Due date'),
      subtitle: Text(_date(start ? task.start : task.due)),
      onTap: () => _pickDate(task, start),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
            tooltip: 'Choose date',
            onPressed: () => _pickDate(task, start),
            icon: const Icon(Icons.calendar_month_outlined)),
        if ((start ? task.start : task.due) != null)
          IconButton(
              tooltip: 'Clear date',
              onPressed: () {
                if (start) {
                  task.start = null;
                } else {
                  task.due = null;
                }
                _save();
              },
              icon: const Icon(Icons.clear)),
      ]));

  String _materialLabel(JobMaterial material) =>
      materialDisplayName(material.category, material.name);

  Widget _materialRow(BoardTask task, JobMaterial material) => Theme(
      data: _jobBoardTheme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
          key: ObjectKey(material),
          tilePadding: EdgeInsets.zero,
          title: Text(
              [
                _materialLabel(material),
                if (material.materialType.isNotEmpty &&
                    material.materialType != material.name)
                  material.materialType,
                if (material.category == 'Wire' &&
                    material.sizeKind == 'gauge' &&
                    material.materialType.isEmpty)
                  'Type not specified',
                if (material.size.isNotEmpty) material.size,
                if (material.length.isNotEmpty) 'Length: ${material.length}',
                if (material.specification.isNotEmpty) material.specification
              ].join(' • '),
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          subtitle: Text(
              '${material.quantity.isEmpty ? 'Quantity needed' : material.unit == 'each' ? 'Quantity: ${material.quantity}' : '${material.quantity} ${material.unit}'} • ${material.state}',
              style: const TextStyle(color: Colors.white70)),
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(task.id == _generalMaterials.id
                  ? 'Not assigned to a task yet.'
                  : 'Task: ${task.title}${task.location.isEmpty ? '' : '\nLocation: ${task.location}'}'),
              TextButton.icon(
                  onPressed: () => _assignMaterial(task, material),
                  icon: const Icon(Icons.assignment_outlined),
                  label: Text(task.id == _generalMaterials.id
                      ? 'Assign to task'
                      : 'Move to another task')),
              Row(children: [
                const Spacer(),
                IconButton(
                    tooltip: 'Edit material',
                    onPressed: () => _material(task, material: material),
                    icon: const Icon(Icons.edit_outlined)),
                IconButton(
                    tooltip: 'Remove material',
                    onPressed: () async {
                      final label = _materialLabel(material);
                      final remove = await _showJobDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                                  title: const Text('Remove material?'),
                                  content: Text(
                                      'Remove $label from this material list?'),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Keep')),
                                    FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('Remove')),
                                  ]));
                      if (!mounted ||
                          remove != true ||
                          !task.materials.contains(material)) return;
                      final index = task.materials.indexOf(material);
                      task.materials.remove(material);
                      _save();
                      ScaffoldMessenger.of(context).clearSnackBars();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          persist: false,
                          duration: const Duration(seconds: 8),
                          content: Text('Removed $label'),
                          action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () {
                                if (task.materials.contains(material)) return;
                                task.materials.insert(
                                    index.clamp(0, task.materials.length),
                                    material);
                                _save();
                              })));
                    },
                    icon: const Icon(Icons.delete_outline)),
              ]),
              Text(
                  material.quantity.isEmpty
                      ? 'Quantity needed'
                      : material.unit == 'each'
                          ? 'Quantity: ${material.quantity}'
                          : '${material.quantity} ${material.unit}',
                  style: const TextStyle(color: Colors.white70)),
              Wrap(
                  spacing: 6,
                  children: ['Needed', 'Purchased', 'On hand']
                      .map((s) => ChoiceChip(
                          label: Text(s),
                          selected: material.state == s,
                          onSelected: (_) {
                            material.state = s;
                            _save();
                          }))
                      .toList()),
            ])
          ]));

  Widget _noteRow(Map<String, String> note) {
    final linked = _tasks.where((t) => t.id == note['task']);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          border: Border.all(color: Colors.white24),
          borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(note['text']!),
        Row(children: [
          Expanded(
              child: Text(
                  '${_date(DateTime.tryParse(note['date']!))} • ${linked.isEmpty ? 'General' : linked.first.title}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12))),
          IconButton.outlined(
              tooltip: 'Edit daily note',
              onPressed: () => _dailyNote(note: note),
              icon: const Icon(Icons.edit_outlined)),
          const SizedBox(width: 4),
          IconButton.outlined(
              tooltip: 'Delete daily note',
              onPressed: () => _deleteNote(note),
              icon: const Icon(Icons.delete_outline)),
        ]),
      ]),
    );
  }

  Future<void> _deleteNote(Map<String, String> note) async {
    final remove = await _showJobDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Delete daily note?'),
              content: Text(note['text']!),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Keep note')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete note')),
              ],
            ));
    if (remove != true || !mounted) return;
    // Remove this exact entry even if another note has identical text.
    _daily.removeWhere((entry) => identical(entry, note));
    _save();
  }

  void _help() => _showJobDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            title: const Text('Job Board guide'),
            content: const SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                    child: Text(
                        'GETTING STARTED\nOpen the folder icon and tap New job to create a named job with its own crew and tasks. Your previous job is saved automatically. Use Open jobs in the folder menu to switch between jobs. Choose Foreman or Worker, then create or edit your profile, or select your name from the crew list as a Worker and tap That’s Me. Use the toolbar profile icon to switch roles or edit your profile.\n\n'
                        'FOREMAN\nCreate your profile first. 1. Task List: Add tasks. 2. Job Materials: Add supplies. 3. Location: Organize work by area. 4. Workers: Add your crew and manage assignments. When assignments are ready, expand Sharing & Files and tap Send Update. Choose the crew members in your phone’s share menu, or send the file through a group message. Each worker imports the updated board and sees their own assignments.\n\n'
                        'WORKER\nSelect Worker and choose your name, then tap My Assignments. If the foreman sends you a job file, save the attachment and open Sharing & Files and tap Open Pipe & Wire File. Review the job and confirm Replace board. Open My Assignments to see your work. Open an assigned task to update progress, add notes, request materials or mark it complete. Tap Send Update to review and send your changes to the foreman. Send pending updates before importing a replacement board.\n\n'
                        'RECEIVING UPDATES\nThe foreman opens Sharing & Files and taps Open Pipe & Wire File, reviews the received report and taps Save report. Expand Sharing & Files and open Received Reports and tap Apply Changes to update the board. Reports carry task status changes and material requests; include any additional notes in the update message. Share an updated Job Board when the crew needs the latest assignments. Your entries are saved on this phone. Tap the Save icon to name the current job or open a saved job. Importing and sending are manual. Use Restore Previous Board to recover the backup from before your last board import.\n\n'
                        'Sections: 1. Task List, 2. Job Materials, 3. Location, 4. Workers, 5. Calendar & Due Dates, 6. Daily Notes, 7. Sharing & Files. Workers see My Assignments, Job Materials, Daily Notes and Sharing & Files. Open a task to see its workers, materials, details, daily notes and dates.\n\n'
                        'Use the left/right arrows to browse five tasks at a time. Hold a task to drag it within its page. Your order is saved. The up arrow hides task summaries; the down arrow shows workers, location, progress and due dates. Opening a task shows those details in either view.\n\nCheck a task’s box to move it to Completed. Uncheck it to reopen it. Due dates show overdue and due-today work.\n\n'
                        'Materials: tap a category, then a type. Choose or type a size and enter the quantity. Custom materials can be saved as quick buttons for other tasks. Removing a saved button leaves task materials intact.\n\n'
                        'Speak material: try “Add twelve half-inch EMT connectors.” Review the heard sentence, then check the material, size and quantity before adding. One material per sentence for now. If the microphone is unavailable, type your entry.\n\n'
                        'Enter crew names separated by commas. Try a daily note such as “Finished boxes on level one. Waiting on fixtures.”\n\n'
                        'Tap the keyboard beside a field to type. Highlight a word to replace it with typing or voice. Tap the microphone again to stop recording.',
                        style: TextStyle(fontSize: 16, height: 1.4)))),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'))
            ],
          ));

  @override
  Widget build(BuildContext context) {
    final workerView = !_activeForeman && _activeWorker.isNotEmpty;
    final roleTasks = workerView ? _tasksForWorker(_activeWorker) : _tasks;
    final open = roleTasks.where((t) => !t.isComplete).toList();
    final completed = roleTasks.where((t) => t.isComplete).toList();
    final matching = open.where(_matchesTaskFilter).toList();
    final lastPage =
        matching.isEmpty ? 0 : (matching.length - 1) ~/ _tasksPerPage;
    _taskPage = _taskPage.clamp(0, lastPage).toInt();
    final visible =
        matching.skip(_taskPage * _tasksPerPage).take(_tasksPerPage).toList();
    final scheduled = open.where((t) => t.due != null).toList()
      ..sort((a, b) => a.due!.compareTo(b.due!));
    final workers = _uniqueWorkerNames([
      ..._crewNames,
      if (_activeWorker.isNotEmpty) _activeWorker,
      ..._tasks.expand((t) => t.workers.isEmpty ? ['Unassigned'] : t.workers)
    ])
      ..sort((a, b) {
        final first = _workerKey(a), second = _workerKey(b);
        final active = _workerKey(_activeWorker);
        if (first == active && second != active) return -1;
        if (second == active && first != active) return 1;
        return first.compareTo(second);
      });
    return Theme(
        data: _jobBoardTheme,
        child: Scaffold(
          appBar: AppBar(
              title: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('JOB BOARD',
                      style: TextStyle(
                          fontWeight: FontWeight.w900, letterSpacing: 2))),
              centerTitle: true,
              backgroundColor: Colors.black,
              leadingWidth: 120,
              leading: Row(children: [
                const SizedBox(width: 40, child: BackButton()),
                SizedBox(
                    width: 40,
                    child: PopupMenuButton<String>(
                        tooltip: 'Jobs and profile',
                        enabled: !_loading && !_loadFailed,
                        icon: const Icon(Icons.folder_open_outlined),
                        onSelected: (action) {
                          switch (action) {
                            case 'new':
                              _newJob();
                            case 'open':
                              _chooseSavedJob();
                            case 'clear':
                              _clearBoard();
                          }
                        },
                        itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: 'new', child: Text('New job')),
                              PopupMenuItem(
                                  value: 'open', child: Text('Open jobs')),
                              PopupMenuDivider(),
                              PopupMenuItem(
                                  value: 'clear', child: Text('Clear board')),
                            ])),
                SizedBox(
                    width: 40,
                    child: IconButton(
                        tooltip: 'Save current job',
                        onPressed:
                            _loading || _loadFailed ? null : _saveCurrentJob,
                        icon: const Icon(Icons.save_outlined))),
              ]),
              actions: [
                PopupMenuButton<bool>(
                    tooltip: 'Change profile',
                    icon: const Icon(Icons.manage_accounts_outlined),
                    onSelected: (foreman) => _openCrewSharing(foreman: foreman),
                    itemBuilder: (_) => const [
                          PopupMenuItem(value: true, child: Text('Foreman')),
                          PopupMenuItem(value: false, child: Text('Worker')),
                        ]),
                SwirlingHelpButton(
                    tooltip: 'Job Board guide',
                    onPressed: _help,
                    child: const Icon(Icons.info_outline))
              ]),
          body: tabletToolBody(context, _loading
              ? const Center(child: CircularProgressIndicator())
              : _loadFailed
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('Could not open saved Job Board data.'),
                      TextButton(
                          onPressed: () {
                            setState(() {
                              _loading = true;
                              _loadFailed = false;
                            });
                            _load();
                          },
                          child: const Text('Retry')),
                    ]))
                  : CustomScrollView(slivers: [
                      SliverPadding(
                          padding: const EdgeInsets.all(6),
                          sliver: SliverMainAxisGroup(slivers: [
                            SliverToBoxAdapter(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                  Container(
                                      decoration: const BoxDecoration(
                                          border: Border(
                                              top: BorderSide(
                                                  color: Colors.white38),
                                              bottom: BorderSide(
                                                  color: Colors.white38))),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 8),
                                      child: Text(
                                          [
                                            if (_activeWorker.isNotEmpty)
                                              _activeWorker.toUpperCase(),
                                            _activeJobName.isEmpty
                                                ? 'UNSAVED JOB'
                                                : _activeJobName.toUpperCase()
                                          ].join(' • '),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white))),
                                  const SizedBox(height: 6),
                                  if (_activeWorker.isEmpty)
                                    SizedBox(
                                        height: 52,
                                        child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Expanded(
                                                  child: _workerAction(
                                                      'FOREMAN',
                                                      () => _openCrewSharing(
                                                          foreman: true),
                                                      icon: Icons
                                                          .engineering_outlined)),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                  child: _workerAction(
                                                      'WORKER',
                                                      () => _openCrewSharing(
                                                          foreman: false),
                                                      icon: Icons
                                                          .person_outline)),
                                            ])),
                                  const SizedBox(height: 8),
                                ])),
                            if (!workerView)
                              _taskListSliver(
                                  visible, open, completed, matching.length)
                            else
                              SliverToBoxAdapter(
                                  child: _card(
                                      '1. My assignments',
                                      Icons.checklist,
                                      _workerTasks(_activeWorker),
                                      mainSection: 4,
                                      infoTip:
                                          'Open your assigned tasks to update progress or request materials.',
                                      tileKey: _workersHeaderKey)),
                            SliverList.list(children: [
                              _card(
                                  '2. Job materials',
                                  Icons.inventory_2_outlined,
                                  [
                                    if (workerView)
                                      Padding(
                                          padding: const EdgeInsets.only(
                                              top: 6, bottom: 8),
                                          child: FilledButton.icon(
                                              style: _boardSilverActionStyle,
                                              onPressed: () =>
                                                  _requestWorkerMaterial(
                                                      _activeWorker),
                                              icon: const Icon(Icons.add),
                                              label: const Text(
                                                  'REQUEST MATERIAL')))
                                    else
                                      _materialPicker(_generalMaterials),
                                    if (!workerView &&
                                        _generalMaterials.materials.isNotEmpty)
                                      _card(
                                          'Unassigned materials (${_generalMaterials.materials.length})',
                                          Icons.list_alt_outlined,
                                          _generalMaterials.materials
                                              .map((material) => _materialRow(
                                                  _generalMaterials, material))
                                              .toList(),
                                          tileKey: ValueKey(
                                              'unassigned-${_materialPickerRevision[_generalMaterials.id] ?? 0}'),
                                          bottomMargin: 8),
                                    for (final task in open
                                        .where((t) => t.materials.isNotEmpty))
                                      _card(
                                          task.title,
                                          Icons.assignment_outlined,
                                          task.materials
                                              .map((m) => _materialRow(task, m))
                                              .toList(),
                                          subtitle:
                                              '${task.materials.where((m) => m.state == 'Needed').length} items needed',
                                          bottomMargin: 8),
                                    if ((workerView ||
                                            _generalMaterials
                                                .materials.isEmpty) &&
                                        !open
                                            .any((t) => t.materials.isNotEmpty))
                                      _empty(
                                          'Add materials here, then assign them to a task when ready.'),
                                  ],
                                  mainSection: 2,
                                  contentPadding:
                                      const EdgeInsets.fromLTRB(6, 0, 6, 0),
                                  tileKey: _materialsHeaderKey,
                                  subtitle: 'Needed • Purchased • On hand',
                                  onExpanded: (expanded) => setState(
                                      () => _jobMaterialsOpen = expanded),
                                  headerAction: workerView || !_jobMaterialsOpen
                                      ? null
                                      : IconButton.outlined(
                                          tooltip: 'Share job materials',
                                          onPressed: _generalMaterials
                                                      .materials.isNotEmpty ||
                                                  open.any((task) =>
                                                      task.materials.isNotEmpty)
                                              ? _shareJobMaterials
                                              : null,
                                          icon: const Icon(
                                              Icons.share_outlined))),
                              if (!workerView)
                                _card(
                                    '3. Location',
                                    Icons.location_on_outlined,
                                    [
                                      _sectionActions(
                                          FilledButton.icon(
                                              style: _boardActionStyle,
                                              onPressed: _addLocation,
                                              icon: const Icon(Icons.add),
                                              label: const Text('ADD')),
                                          FilledButton.icon(
                                              style: _boardActionStyle,
                                              onPressed: _locations.isEmpty
                                                  ? null
                                                  : _removeLocation,
                                              icon: const Icon(Icons.remove),
                                              label: const Text('REMOVE'))),
                                      for (final location in [
                                        ..._locations,
                                        if (_tasks.any((task) =>
                                            task.location.trim().isEmpty))
                                          ''
                                      ])
                                        _card(
                                            location.isEmpty
                                                ? 'No location'
                                                : location,
                                            Icons.place_outlined,
                                            [
                                              if (location.isNotEmpty)
                                                _locationActions(location),
                                              ..._tasks
                                                  .where((task) =>
                                                      _locationKey(
                                                          task.location) ==
                                                      _locationKey(location))
                                                  .map((task) => _taskCard(task,
                                                      section: 3))
                                                  .toList()
                                            ],
                                            leadingColor: _tasks.any((task) =>
                                                    _locationKey(
                                                        task.location) ==
                                                    _locationKey(location))
                                                ? _red
                                                : Colors.white,
                                            arrowColor: _tasks.any((task) =>
                                                    _locationKey(
                                                        task.location) ==
                                                    _locationKey(location))
                                                ? _red
                                                : Colors.white,
                                            subtitle:
                                                '${_tasks.where((task) => _locationKey(task.location) == _locationKey(location)).length} tasks',
                                            bottomMargin: 8),
                                      if (_locations.isEmpty && _tasks.isEmpty)
                                        _empty(
                                            'Add a location when adding or editing a task.'),
                                    ],
                                    mainSection: 3,
                                    contentPadding:
                                        const EdgeInsets.fromLTRB(6, 0, 6, 0),
                                    tileKey: _locationsHeaderKey,
                                    subtitle: 'See tasks by room or area'),
                              if (!workerView)
                                _card(
                                    '4. Workers',
                                    Icons.groups_outlined,
                                    [
                                      _sectionActions(
                                          FilledButton.icon(
                                              style: _boardActionStyle,
                                              onPressed: _addWorkers,
                                              icon: const Icon(Icons.add),
                                              label: const Text('ADD WORKERS')),
                                          FilledButton.icon(
                                              style: _boardActionStyle,
                                              onPressed: workers.isEmpty
                                                  ? null
                                                  : _removeWorker,
                                              icon: const Icon(Icons.remove),
                                              label: const Text('REMOVE'))),
                                      for (final worker in workers)
                                        _card(worker, Icons.person_outline, _workerTasks(worker),
                                            headerAction: worker == 'Unassigned'
                                                ? null
                                                : IconButton(
                                                    tooltip:
                                                        'Edit crew contact',
                                                    onPressed: () =>
                                                        _editWorkerContact(
                                                            worker),
                                                    icon: const Icon(Icons
                                                        .contact_phone_outlined)),
                                            tileKey:
                                                _workerHeaderKeys.putIfAbsent(
                                                    worker, GlobalKey.new),
                                            contentPadding: EdgeInsets.zero,
                                            infoTip: _sectionTip('4. Workers'),
                                            scrollOnOpen: true,
                                            expansionController:
                                                _workerControllers.putIfAbsent(
                                                    worker,
                                                    ExpansibleController.new),
                                            leadingColor: worker.toLowerCase() ==
                                                    _activeWorker.toLowerCase()
                                                ? const Color(0xFF66BB6A)
                                                : _red,
                                            subtitle: _workerAssignmentSummary(worker),
                                            bottomMargin: 8),
                                      if (workers.isEmpty)
                                        _empty(
                                            'Assign a worker when adding or editing a task.'),
                                    ],
                                    mainSection: 4,
                                    contentPadding:
                                        const EdgeInsets.fromLTRB(6, 0, 6, 0),
                                    tileKey: _workersHeaderKey,
                                    subtitle: 'View tasks by worker'),
                              if (!workerView)
                                _card(
                                    '5. Calendar & due dates',
                                    Icons.calendar_month_outlined,
                                    [
                                      if (scheduled.isEmpty)
                                        _empty(
                                            'Set due dates inside your tasks to see upcoming work.'),
                                      for (final task in scheduled)
                                        ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            title: Text(task.title),
                                            subtitle: Text(_attention(task)),
                                            trailing: const Icon(
                                                Icons.edit_calendar_outlined),
                                            onTap: () =>
                                                _pickDate(task, false)),
                                    ],
                                    subtitle:
                                        '${scheduled.length} scheduled ${scheduled.length == 1 ? 'task' : 'tasks'}',
                                    mainSection: 5),
                              _card(
                                  workerView
                                      ? '3. Daily notes'
                                      : '6. Daily notes',
                                  Icons.today_outlined,
                                  [
                                    FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF323236),
                                          minimumSize:
                                              const Size(double.infinity, 52),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              side: const BorderSide(
                                                  color: _silver, width: 1.2)),
                                          textStyle: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 1),
                                        ),
                                        onPressed: _dailyNote,
                                        icon:
                                            const Icon(Icons.note_add_outlined),
                                        label: const Text('ADD DAILY NOTE')),
                                    ..._daily
                                        .where((note) =>
                                            !workerView ||
                                            note['task'] == 'General' ||
                                            roleTasks.any((task) =>
                                                task.id == note['task']))
                                        .map(_noteRow),
                                    if (_daily.isEmpty)
                                      _empty(
                                          'Capture today’s work, delays, and what comes next.'),
                                  ],
                                  subtitle:
                                      'Notes from tasks and general daily notes',
                                  mainSection: 6),
                              _card(
                                  workerView
                                      ? '4. Sharing & files'
                                      : '7. Sharing & files',
                                  Icons.folder_open_outlined,
                                  [_crewScreen(inline: true)],
                                  mainSection: 7,
                                  tileKey: _sharingTileKey,
                                  maintainState: false,
                                  contentPadding:
                                      const EdgeInsets.fromLTRB(6, 6, 6, 2),
                                  subtitle:
                                      'Share, open files and review reports'),
                            ]),
                          ]))
                    ]), maxWidth: 720, maxHeight: double.infinity),
          bottomNavigationBar: JobBoardInfoBar(
              text: _openMainSection == null ? _defaultTip : _infoText),
        ));
  }
}
