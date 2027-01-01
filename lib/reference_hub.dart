import 'help_video_actions.dart';
import 'dart:math' as math;
import 'tablet_tool_body.dart';
import 'package:flutter/material.dart';
import 'circuit_phase_colors.dart';
import 'wire_data.dart';
import 'package:flutter/services.dart';
import 'main_menu_screen.dart';

void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
      ),
      home: const ReferenceHub(),
    ),
  );
}

// --- STYLE CONSTANTS ---
const kRed = Color(0xFFE53935);
const kBlack = Colors.black;
const kLight = Colors.white;
const kSilver = Color(0xFFC0C0C0);

class ReferenceHub extends StatefulWidget {
  const ReferenceHub({super.key});

  @override
  State<ReferenceHub> createState() => _ReferenceHubState();
}

class _ReferenceHubState extends State<ReferenceHub> with TickerProviderStateMixin {
  // --- STATE ---
  final List<String> _categories = [
    "Bending", "Color Codes", "Pipe O.D.", "Breakers/Ground",
    "Box Fill", "Support", "Decimals"
  ];
  String _selectedCategory = "Bending";
  final Map<String, String> _selectedRows = {};
  late final PageController _categoryPageController = PageController();
  late final PageController _bendingChartPageController = PageController();
  late final PageController _pipeODPageController = PageController();
  int _bendingPage = 0;
  int _pipeODPage = 0;

  late final AnimationController _infoAnimCtrl;
  bool _hasViewedInfo = false;

  @override
  void initState() {
    super.initState();
    _infoAnimCtrl = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _infoAnimCtrl.dispose();
    _categoryPageController.dispose();
    _bendingChartPageController.dispose();
    _pipeODPageController.dispose();
    super.dispose();
  }

  // --- HELPERS ---
  String _toFraction(double decimal) {
    if (decimal == 0) return '0';
    
    // Handle large multipliers by extracting whole number
    int whole = decimal.floor();
    double remainder = decimal - whole;
    
    // Round to nearest 16th
    int sixteenths = (remainder * 16).round();
    
    if (sixteenths == 16) {
      whole += 1;
      sixteenths = 0;
    }
    
    if (sixteenths == 0) return whole.toString();
    
    // Reduce fraction
    int num = sixteenths;
    int den = 16;
    int common = _gcd(num, den);
    num ~/= common;
    den ~/= common;
    
    if (whole == 0) return '$num/$den';
    return '$whole $num/$den';
  }

  int _gcd(int a, int b) {
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a.abs();
  }

  // --- UI COMPONENTS ---

  static const _categoryHelp = {
    'Bending': 'Tap an angle to highlight its multiplier and shrink factor. Multiply the offset height by the multiplier for the theoretical bend spacing, or by the shrink factor for the theoretical shortening. Swipe sideways for all angles. Decimal factors are more precise than the rounded fractions.',
    'Color Codes': 'Use the phase columns to identify typical circuit numbering in 120/208V and 277/480V three-phase panels. Verify the actual panel schedule, voltage and conductor identification on the job.',
    'Pipe O.D.': 'Tap the trade size to compare outside diameters and half diameters. These are rounded to the nearest 1/16 inch. Swipe for PVC and IMC. Use actual outside diameter for precise measurements.',
    'Breakers/Ground': 'Use the breaker or fuse rating to find the ordinary minimum wire-type equipment grounding conductor. Table 250.122 uses the next listed rating when a size falls between rows. Upsizing or installation conditions may require a larger conductor. See NEC 250.122 and 250.120.',
    'Box Fill': 'The maximum counts assume conductors of one size and no other items consuming box volume. Use the actual marked capacity where applicable. Scroll below the chart for wire allowances and how to count other items. Installations with large conductors may require pull-box sizing under 314.28.',
    'Support': 'The first table shows the normal maximum distances. Scroll down for the trade-size tables and exceptions for EMT, RMC, IMC, PVC, RTRC, flexible metal conduit and cable. These are based on the 2023 NEC; check the adopted edition, applicable exceptions and product listing.',
    'Decimals': 'Use this chart to convert sixteenths of an inch into decimal inches for measuring and calculation.',
  };

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: kSilver, width: 1.4),
        ),
        title: Text(
          '$_selectedCategory Help',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22),
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: SingleChildScrollView(
            child: Text(_categoryHelp[_selectedCategory]!,
              style: const TextStyle(color: Colors.white70, fontSize: 17, height: 1.4)),
          ),
        ),
        actions: [HelpVideoActions(screen: 'Digital Reference Hub', onClose: () => Navigator.pop(context))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBlack,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F1F1F),
        foregroundColor: kLight,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.home, color: kLight),
          onPressed: () => Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const MainMenuScreen()),
            (route) => false,
          ),
        ),
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            "Reference Hub",
            style: TextStyle(
              color: kLight,
              fontWeight: FontWeight.w700,
              fontSize: 22,
            ),
          ),
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              if (!_hasViewedInfo)
                RotationTransition(
                  turns: _infoAnimCtrl,
                  child: AnimatedBuilder(
                    animation: _infoAnimCtrl,
                    builder: (context, child) {
                      return ShaderMask(
                        shaderCallback: (rect) {
                          return SweepGradient(
                            colors: [
                              kLight.withValues(alpha: 0.0),
                              kLight.withValues(alpha: 0.2 + (0.7 * (0.5 + 0.5 * math.sin(_infoAnimCtrl.value * 2 * math.pi)))),
                              kLight.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ).createShader(rect);
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: kLight, width: 2.0),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.info_outline, color: kLight),
                onPressed: () {
                  setState(() => _hasViewedInfo = true);
                  _showHelpDialog();
                },
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: tabletToolBody(context, SafeArea(top: false, minimum: const EdgeInsets.only(bottom: 8), child: Column(
        children: [
          _buildCategorySelector(),
          Expanded(
            child: Align(alignment: Alignment.topCenter, child: _buildContent()),
          ),
        ],
      )), maxWidth: 720, maxHeight: double.infinity),
    );
  }

  Widget _buildCategorySelector() {
    return Container(
      height: 70,
      color: const Color(0xFF111111),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Expanded(
            child: PageView(
              controller: _categoryPageController,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildCategoryPage(_categories.sublist(0, 4)),
                _buildCategoryPage(_categories.sublist(4)),
              ],
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildCategoryPage(List<String> subList) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: subList.map((cat) {
          final bool isSelected = _selectedCategory == cat;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              child: _StyledButton(
                label: cat,
                isActive: isSelected,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  setState(() => _selectedCategory = cat);
                },
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildContent() {
    return Container(
      key: const ValueKey('reference-frame'),
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
      ),
      padding: const EdgeInsets.all(12),
      child: KeyedSubtree(
        key: ValueKey(_selectedCategory),
        child: _buildContentInternal(),
      ),
    );
  }

  Widget _buildContentInternal() {
    switch (_selectedCategory) {
      case "Bending": return _buildBendingChart();
      case "Color Codes": return _buildColorCodes();
      case "Pipe O.D.": return _buildPipeOD();
      case "Breakers/Ground": return _buildBreakerGroundTable();
      case "Box Fill": return _buildBoxFillRef();
      case "Support": return _buildSupportRef();
      case "Decimals": return _buildDecimalEquivalents();
      default: return const Center(child: Text("Select a category"));
    }
  }

  TextStyle _headerStyle() => TextStyle(
    color: kRed,
    fontWeight: FontWeight.w900,
    fontSize: _selectedCategory == 'Pipe O.D.' ? 14 : _selectedCategory == 'Decimals' ? 11 : 15,
    letterSpacing: 0.1,
  );

  TextStyle _rowStyle({required bool emphasized, required bool withVerticalLines}) => TextStyle(
    color: emphasized ? Colors.white : Colors.white70,
    fontSize: _selectedCategory == 'Decimals' ? 14 : withVerticalLines ? 15 : 16,
    fontWeight: emphasized ? FontWeight.bold : FontWeight.w500,
  );

  // A PageView needs a bounded viewport even when the current table is short.
  // Measure using the same text styles and cell spacing as the displayed rows.
  double _tableLineHeight(BuildContext context, List<String> cells, double width, {
    bool header = false, bool withVerticalLines = false,
  }) {
    final cellWidth = (width - 24) / cells.length;
    final normalStyle = header ? _headerStyle() : _rowStyle(
      emphasized: false, withVerticalLines: withVerticalLines);
    final boldStyle = header ? normalStyle : _rowStyle(
      emphasized: true, withVerticalLines: withVerticalLines);
    var height = withVerticalLines ? (header ? 14.0 : 20.0) : 0.0;
    for (var i = 0; i < cells.length; i++) {
      final available = math.max(1.0,
        cellWidth - (withVerticalLines && i < cells.length - 1 ? 9.5 : 0));
      for (final style in [normalStyle, boldStyle]) {
        final painter = TextPainter(
          text: TextSpan(text: cells[i], style: DefaultTextStyle.of(context).style.merge(style)),
          textScaler: MediaQuery.textScalerOf(context),
          textDirection: Directionality.of(context),
        )..layout(maxWidth: available);
        height = math.max(height, painter.height);
        painter.dispose();
      }
    }
    return height + (header ? 17 : 21);
  }

  Widget _buildTableHeader(List<String> headers, {bool withVerticalLines = false}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white54, width: 1)),
      ),
      child: Row(
        children: List.generate(headers.length, (i) {
          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(headers[i],
                      textAlign: TextAlign.left,
                      style: _headerStyle()),
                ),
                if (withVerticalLines && i < headers.length - 1)
                  Container(
                    width: 1.5,
                    height: 14,
                    color: Colors.white54,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTableRow(List<String> cells, {
    bool highlight = false,
    bool withVerticalLines = false,
    String? selectionId,
  }) {
    final category = _selectedCategory;
    final id = selectionId ?? cells.first;
    final selectable = category != 'Decimals';
    final selected = selectable && _selectedRows[category] == id;
    return Semantics(
      selected: selectable ? selected : null,
      child: InkWell(
        key: ValueKey('reference-row-$category-$id'),
        onTap: selectable
            ? () => setState(() {
                if (selected) {
                  _selectedRows.remove(category);
                } else {
                  _selectedRows[category] = id;
                }
              })
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(
                color: withVerticalLines ? Colors.white38 : Colors.white24)),
            color: selected
                ? const Color(0xFF672928)
                : highlight ? Colors.white.withValues(alpha: 0.06) : Colors.transparent,
          ),
          child: Row(
            children: List.generate(cells.length, (i) {
              return Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(cells[i],
                        textAlign: TextAlign.left,
                        style: _rowStyle(emphasized: selected || highlight,
                          withVerticalLines: withVerticalLines),
                      ),
                    ),
                    if (withVerticalLines && i < cells.length - 1)
                      Container(
                        width: 1.5,
                        height: 20,
                        color: Colors.white38,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildBendingChart() {
    const commonAngles = [10.0, 15.0, 22.5, 30.0, 45.0, 60.0];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildTableHeader(["ANGLE", "MULTIPLIER", "SHRINK"]),
        Flexible(
          child: LayoutBuilder(builder: (context, constraints) {
            final chartHeight = _bendingPage == 0
                ? commonAngles.fold<double>(0, (height, angle) =>
                    height + _tableLineHeight(context, _bendingCells(angle), constraints.maxWidth))
                : constraints.maxHeight;
            return SizedBox(
              height: math.min(chartHeight, constraints.maxHeight),
              child: PageView(
                key: const PageStorageKey('reference-bending-pages'),
                controller: _bendingChartPageController,
                onPageChanged: (page) => setState(() => _bendingPage = page),
                physics: const PageScrollPhysics(),
                children: [
                  _buildCommonBendsPage(commonAngles),
                  _buildBendingChartPage(1, 30),
                  _buildBendingChartPage(31, 60),
                  _buildBendingChartPage(61, 90),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        const Text("Swipe chart for all angles", 
          style: TextStyle(color: kLight, fontSize: 14, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)
        ),
      ],
    );
  }

  List<String> _bendingCells(double angle) {
    final rad = angle * (math.pi / 180.0);
    final multiplier = 1.0 / math.sin(rad);
    final shrink = math.tan(rad / 2.0);
    final angleLabel = angle == 22.5 ? '22.5°' : '${angle.toInt()}°';
    return [angleLabel, multiplier.toStringAsFixed(2),
      '${shrink.toStringAsFixed(3)} (${_toFraction(shrink)}")'];
  }

  Widget _buildCommonBendsPage(List<double> commonAngles) {
    return ListView.builder(
      itemCount: commonAngles.length,
      itemBuilder: (context, index) => _buildTableRow(
        _bendingCells(commonAngles[index]), highlight: true),
    );
  }

  Widget _buildBendingChartPage(int start, int end) {
    return ListView.builder(
      itemCount: (end - start) + 1,
      itemBuilder: (context, index) {
        final angle = (start + index).toDouble();
        final bool isCommon = angle == 10 || angle == 15 || angle == 22 || angle == 30 || angle == 45 || angle == 60;
        return _buildTableRow(_bendingCells(angle), highlight: isCommon);
      },
    );
  }

  Widget _buildColorCodes() {
    final List<String> phaseA = ["1, 2", "7, 8", "13, 14", "19, 20", "25, 26", "31, 32", "37, 38"];
    final List<String> phaseB = ["3, 4", "9, 10", "15, 16", "21, 22", "27, 28", "33, 34", "39, 40"];
    final List<String> phaseC = ["5, 6", "11, 12", "17, 18", "23, 24", "29, 30", "35, 36", "41, 42"];

    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: constraints.maxWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildColorPanel("120/208V PANEL", lowVoltagePhaseColors, [phaseA, phaseB, phaseC]),
              const SizedBox(height: 24),
              _buildColorPanel("277/480V PANEL", highVoltagePhaseColors, [phaseA, phaseB, phaseC]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildColorPanel(String title, List<Color> colors, List<List<String>> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(title,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
                letterSpacing: 0.8)),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildColorColumn("PHASE A", colors[0], data[0]),
            _buildColorColumn("PHASE B", colors[1], data[1]),
            _buildColorColumn("PHASE C", colors[2], data[2]),
          ],
        ),
      ],
    );
  }

  Widget _buildColorColumn(String title, Color color, List<String> numbers) {
    final bool isBlackPhase = color == Colors.black;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(title,
              style: TextStyle(
                  color: isBlackPhase ? Colors.white : color,
                  fontWeight: FontWeight.w900,
                  fontSize: 13)),
          const SizedBox(height: 10),
          ...numbers.map((n) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: isBlackPhase
                    ? Stack(
                        children: [
                          // White Stroke/Outline
                          Text(
                            n,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              foreground: Paint()
                                ..style = PaintingStyle.stroke
                                ..strokeWidth = 1.0
                                ..color = Colors.white,
                            ),
                          ),
                          // Black Fill
                          Text(
                            n,
                            style: const TextStyle(
                              fontSize: 22,
                              color: Colors.black,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      )
                    : Text(n,
                        style: TextStyle(
                            color: color,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            backgroundColor: Colors.transparent)),
              )),
        ],
      ),
    );
  }

  Widget _buildPipeOD() {
    final pages = [
      (_pipeODHeaders('EMT', 'RIGID'), _pipeODRows([
        [0.5, 0.706, 0.840], [0.75, 0.922, 1.050], [1.0, 1.163, 1.315],
        [1.25, 1.510, 1.660], [1.5, 1.740, 1.900], [2.0, 2.197, 2.375],
        [2.5, 2.875, 2.875], [3.0, 3.500, 3.500], [3.5, 4.000, 4.000], [4.0, 4.500, 4.500],
      ])),
      (_pipeODHeaders('PVC (40/80)', 'IMC'), _pipeODRows([
        [0.5, 0.840, 0.815], [0.75, 1.050, 1.029], [1.0, 1.315, 1.290],
        [1.25, 1.660, 1.638], [1.5, 1.900, 1.883], [2.0, 2.375, 2.360],
        [2.5, 2.875, 2.857], [3.0, 3.500, 3.476], [3.5, 4.000, 3.971], [4.0, 4.500, 4.466],
      ])),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: LayoutBuilder(builder: (context, constraints) {
            final (headers, rows) = pages[_pipeODPage];
            final width = constraints.maxWidth;
            final chartHeight = rows.fold<double>(
              _tableLineHeight(context, headers, width, header: true, withVerticalLines: true),
              (height, row) => height + _tableLineHeight(context, row, width, withVerticalLines: true),
            );
            return SizedBox(
              height: math.min(chartHeight, constraints.maxHeight),
              child: PageView(
                key: const PageStorageKey('reference-od-pages'),
                controller: _pipeODPageController,
                onPageChanged: (page) => setState(() => _pipeODPage = page),
                children: [
                  for (final (headers, rows) in pages)
                    ListView(children: [
                      _buildTableHeader(headers, withVerticalLines: true),
                      for (final row in rows) _buildTableRow(row, withVerticalLines: true),
                    ]),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        const Text("Swipe for PVC & IMC", style: TextStyle(color: kLight, fontSize: 14, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
      ],
    );
  }

  List<String> _pipeODHeaders(String leftType, String rightType) =>
      ['SIZE', '$leftType (O.D.)', '1/2 O.D.', '$rightType (O.D.)', '1/2 O.D.'];

  List<List<String>> _pipeODRows(List<List<double>> data) => data.map((row) {
          final size = row[0];
          String trade = size == size.toInt() ? "${size.toInt()}\"" : "$size\"";
          if (size == 0.5) trade = '1/2"';
          if (size == 0.75) trade = '3/4"';
          if (size == 1.25) trade = '1 1/4"';
          if (size == 1.5) trade = '1 1/2"';
          if (size == 2.5) trade = '2 1/2"';
          if (size == 3.5) trade = '3 1/2"';

          String od1 = _toFraction(row[1]);
          String rad1 = _toFraction(row[1] / 2);
          String od2 = _toFraction(row[2]);
          String rad2 = _toFraction(row[2] / 2);

          return [trade, od1, rad1, od2, rad2];
        }).toList();

  Widget _buildBreakerGroundTable() {
    final List<List<dynamic>> data = [
      [15, "#14", "#12"], [20, "#12", "#10"], [25, "#10", "#8"], [30, "#10", "#8"], [35, "#10", "#8"],
      [40, "#10", "#8"], [45, "#10", "#8"], [50, "#10", "#8"], [60, "#10", "#8"], [70, "#8", "#6"],
      [80, "#8", "#6"], [90, "#8", "#6"], [100, "#8", "#6"], [110, "#6", "#4"], [125, "#6", "#4"],
      [150, "#6", "#4"], [175, "#6", "#4"], [200, "#6", "#4"], [225, "#4", "#2"], [250, "#4", "#2"],
      [300, "#4", "#2"], [350, "#3", "#1"], [400, "#3", "#1"], [450, "#2", "1/0"], [500, "#2", "1/0"], [600, "#1", "2/0"],
    ];

    return ListView(
      children: [
        const Text("SIZING THE GROUND WIRE TO THE BREAKER (250.122)", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
        const SizedBox(height: 16),
        _buildTableHeader(["BREAKER", "COPPER", "ALUMINUM"]),
        ...data.map((row) => _buildTableRow(["${row[0]}A", row[1], row[2]])),
      ],
    );
  }

  Widget _buildBoxFillRef() {
    final boxes = [
      ('4S shallow (1¼″)', ConduitDB.boxVolumes['4s Shallow']!),
      ('4S (1½″)', ConduitDB.boxVolumes['4s']!),
      ('4S deep (2⅛″)', ConduitDB.boxVolumes['4s Deep']!),
      ('4/O shallow (1¼″)', ConduitDB.boxVolumes['4o Shallow']!),
      ('4/O (1½″)', ConduitDB.boxVolumes['4o']!),
      ('4/O deep (2⅛″)', ConduitDB.boxVolumes['4o Deep']!),
      ('5S shallow (1¼″)', ConduitDB.boxVolumes['5s Shallow']!),
      ('5S (1½″)', ConduitDB.boxVolumes['5s']!),
      ('5S deep (2⅛″)', ConduitDB.boxVolumes['5s Deep']!),
    ];
    return ListView(
      children: [
        _referenceNote('Conductor-only maximums for #12 or #10 of the same size. Deduct other required allowances before using these counts.'),
        _buildTableHeader(["BOX TYPE", "VOL (in³)", "MAX #12", "MAX #10"]),
        for (final (label, volume) in boxes)
          _buildTableRow([label, volume.toStringAsFixed(1),
            (volume / ConduitDB.wireVolumes['12 AWG']!).floor().toString(),
            (volume / ConduitDB.wireVolumes['10 AWG']!).floor().toString()]),
        _referenceNote('5S here refers to the 4-11/16″ square box. Use the marked volume for other boxes. Marked rings and covers may add capacity. (314.16(A))'),
        const SizedBox(height: 12),
        _buildTableHeader(['WIRE SIZE', 'in³ / ALLOWANCE']),
        for (final size in [18, 16, 14, 12, 10, 8, 6])
          _buildTableRow(['#$size', ConduitDB.wireVolumes['$size AWG']!.toStringAsFixed(2)],
            selectionId: 'allowance-$size'),
        const SizedBox(height: 12),
        _buildTableHeader(['WHAT COUNTS', 'ALLOWANCE']),
        _buildTableRow(['Entered / through wire', '1 per conductor, own size']),
        _buildTableRow(['Internal pigtail', '0 if entirely inside']),
        _buildTableRow(['Long unbroken loop', '2 when at least twice the required free length']),
        _buildTableRow(['Grounds entering', '1 for up to 4; ¼ per extra, largest entering ground']),
        _buildTableRow(['Internal clamps', '1 total, largest conductor present']),
        _buildTableRow(['External clamps', '0']),
        _buildTableRow(['Fixture studs / hickeys', '1 per fitting type, largest conductor present']),
        _buildTableRow(['Device yokes', '2 per gang, largest conductor connected']),
        _buildTableRow(['Terminal block assemblies', '1 each, largest conductor terminated']),
        _referenceNote('2023 NEC 314.16(B)(1)–(6). Use Pipe & Box Fill for mixed wire sizes and actual allowances. For #4 and larger, review the dimensional sizing rules in 314.28 where applicable.'),
      ],
    );
  }

  Widget _referenceNote(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.35)),
  );

  Widget _buildSupportRef() {
    return ListView(
      children: [
        _buildTableHeader(["TYPE", "FROM END", "MAX SPACING"]),
        _buildTableRow(["EMT", "3 ft", "10 ft"]),
        _buildTableRow(["Rigid / IMC", "3 ft", "10 ft*"]),
        _buildTableRow(["PVC / RTRC", "3 ft", "3-8 ft**"]),
        _buildTableRow(["FMC (Flex)", "12 in", "4.5 ft"]),
        _buildTableRow(["LFMC (Liquid Tight)", "12 in", "4.5 ft***"]),
        _buildTableRow(["MC Cable", "12 in†", "6 ft"]),
        _buildTableRow(["NM (Romex)", "12 in", "4.5 ft"]),
        _referenceNote('EMT (358.30) normally requires 3 ft near terminations and 10 ft between supports. Where framing prevents the 3 ft fastening, the unbroken section to the support can extend to 5 ft under the exception. Ordinary couplings do not start a new termination distance.'),
        _referenceNote('*RMC/IMC (344.30 / 342.30): straight runs with threaded couplings may use these longer spans when supports keep bending stress away from terminations. A 5 ft termination allowance also applies where structural members prevent 3 ft securement.'),
        _buildTableHeader(['RMC / IMC SIZE', 'MAX STRAIGHT SPAN']),
        for (final row in const [
          ['½–¾″', '10 ft'], ['1″', '12 ft'], ['1¼–1½″', '14 ft'],
          ['2–2½″', '16 ft'], ['3–6″', '20 ft'],
        ]) _buildTableRow(row, selectionId: 'metal-${row.first}'),
        _referenceNote('**PVC/RTRC (Tables 352.30(B) / 355.30(B)): normally secure within 3 ft of each termination and use these size-based support intervals. Follow a different spacing if specifically permitted by the conduit listing.'),
        _buildTableHeader(['PVC / RTRC SIZE', 'MAX SPACING']),
        for (final row in const [
          ['½–1″', '3 ft'], ['1¼–2″', '5 ft'], ['2½–3″', '6 ft'],
          ['3½–5″', '7 ft'], ['6″', '8 ft'],
        ]) _buildTableRow(row, selectionId: 'plastic-${row.first}'),
        _referenceNote('***FMC/LFMC (348.30 / 350.30): the 6 ft exception applies to qualifying equipment or luminaire connections in accessible ceilings, measured from the last securement. It is not the ordinary support interval. Other exceptions depend on installation and flexibility.'),
        _referenceNote('†MC (330.30): the 12 in. rule applies to cable containing four or fewer conductors of #10 AWG or smaller. NM (334.30): the normal 12 in. distance and 4½ ft spacing apply, with an 8 in. securement rule for certain unclamped nonmetallic boxes (314.17).'),
      ],
    );
  }

  Widget _buildDecimalEquivalents() {
    return ListView(
      shrinkWrap: true,
      children: [
        _buildTableHeader(["FRACTION", "DECIMAL", "FRACTION", "DECIMAL"]),
        _buildTableRow(["1/16\"", ".0625", "9/16\"", ".5625"]),
        _buildTableRow(["1/8\"", ".1250", "5/8\"", ".6250"]),
        _buildTableRow(["3/16\"", ".1875", "11/16\"", ".6875"]),
        _buildTableRow(["1/4\"", ".2500", "3/4\"", ".7500"]),
        _buildTableRow(["5/16\"", ".3125", "13/16\"", ".8125"]),
        _buildTableRow(["3/8\"", ".3750", "7/8\"", ".8750"]),
        _buildTableRow(["7/16\"", ".4375", "15/16\"", ".9375"]),
        _buildTableRow(["1/2\"", ".5000", "1\"", "1.000"]),
      ],
    );
  }
}

class _StyledButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;
  final bool isActive;

  const _StyledButton({required this.onPressed, required this.label, this.isActive = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: isActive ? [kRed, const Color(0xFFD43D37)] : [const Color(0xFF4E4E52), const Color(0xFF2C3030)],
          ),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: kSilver.withValues(alpha: 0.5), width: 1.1),
        ),
        child: Center(child: Text(label, style: const TextStyle(color: kLight, fontSize: 12, fontWeight: FontWeight.w700), textAlign: TextAlign.center)),
      ),
    );
  }
}
