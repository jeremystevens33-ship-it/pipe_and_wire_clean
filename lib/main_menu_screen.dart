import 'dart:async';

import 'tablet_tool_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';
import 'package:pipe_and_wire_clean/feet_inch_fraction_calculator.dart';
import 'package:pipe_and_wire_clean/triangle_calculator.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart';
import 'package:pipe_and_wire_clean/kick_90.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/back_to_back_90_2.dart';
import 'package:pipe_and_wire_clean/code_screen.dart';
import 'package:pipe_and_wire_clean/load_calculator2.dart';
import 'package:pipe_and_wire_clean/segmented_90_plus_radius_screen.dart';
import 'package:pipe_and_wire_clean/radius_arc_finder_screen.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';
import 'package:pipe_and_wire_clean/reference_hub.dart';
import 'offset_starting_point_screen.dart';
import 'package:pipe_and_wire_clean/saddle_bend_screen.dart';
import 'package:pipe_and_wire_clean/angle_finder_screen.dart';
import 'job_board_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'app_update_notice.dart';
import 'privacy_policy_screen.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

enum _MenuSection { pipe, calculators, tools }

enum _MenuPart { panel, logo }

const _menuPanelFraction = .65;

double _expandedMenuHeight(double availableHeight) {
  final budget = availableHeight * _menuPanelFraction;
  // Trim the tall-phone cards a little, retaining usable buttons on medium
  // phones and the existing scroll fallback on shorter screens.
  return budget > 431 ? (budget - 28).clamp(431.0, budget) : budget;
}

/// Hug the closed headings; use a balanced window when a section opens.
class _MenuBodyLayout extends MultiChildLayoutDelegate {
  _MenuBodyLayout({required this.expanded});
  final bool expanded;

  @override
  void performLayout(Size size) {
    final panelLimit = _expandedMenuHeight(size.height);
    final panel = layoutChild(
        _MenuPart.panel,
        BoxConstraints(
            minWidth: size.width,
            maxWidth: size.width,
            minHeight: expanded ? panelLimit : 0,
            maxHeight: panelLimit));
    positionChild(_MenuPart.panel, Offset.zero);
    final logoHeight = size.height - panelLimit;
    layoutChild(
        _MenuPart.logo, BoxConstraints.tight(Size(size.width, logoHeight)));
    positionChild(_MenuPart.logo, Offset(0, panelLimit));
  }

  @override
  bool shouldRelayout(_MenuBodyLayout oldDelegate) =>
      expanded != oldDelegate.expanded;
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static final _videoChannel =
      Uri.parse('https://www.youtube.com/@pipeandwire');
  static final _website = Uri.parse('https://pipeandwireapp.com');
  bool _openingLink = false;
  bool _openingJobBoard = false;
  static String? _shownUpdate;
  DateTime? _lastUpdateCheck;
  bool _checkingUpdate = false;

  Future<void> _checkForUpdate() async {
    if (!mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        _checkingUpdate) return;
    final now = DateTime.now();
    if (_lastUpdateCheck != null &&
        now.difference(_lastUpdateCheck!) < const Duration(hours: 6)) return;
    _checkingUpdate = true;
    try {
      final notice = await AppUpdateNotice.check();
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      _lastUpdateCheck = now;
      if (notice == null || _shownUpdate == notice.version) return;
      _shownUpdate = notice.version;
      final update = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
                  title: const Text('Update available'),
                  content: const Text(
                      'A new version of Pipe & Wire is available. Update now or continue using this version.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialog, false),
                        child: const Text('Later')),
                    FilledButton(
                        onPressed: () => Navigator.pop(dialog, true),
                        child: const Text('Update')),
                  ]));
      if (update == true && mounted)
        await _openLink(notice.url, 'the app store');
    } finally {
      _checkingUpdate = false;
    }
  }

  Future<void> _openLink(Uri url, String name) async {
    if (_openingLink) return;
    _openingLink = true;
    try {
      // Try the installed app/browser first, then the browser sheet if rejected.
      for (final mode in [
        LaunchMode.externalApplication,
        LaunchMode.inAppBrowserView
      ]) {
        try {
          if (await launchUrl(url, mode: mode)) return;
        } catch (_) {
          // One unavailable launch mode should not prevent the fallback.
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'Could not open $name. Copy the link and open it in your browser.'),
          action: SnackBarAction(
              label: 'COPY LINK',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url.toString()));
              })));
    } finally {
      _openingLink = false;
    }
  }

  late AnimationController _infoAnimCtrl;
  static const _sectionDuration = Duration(milliseconds: 200);
  final _sections = {
    for (final section in _MenuSection.values)
      section: (key: GlobalKey(), controller: ExpansibleController()),
  };
  _MenuSection? _openSection;
  Timer? _sectionFocusTimer;

  void _openTool(Widget Function() builder) {
    _sectionFocusTimer?.cancel();
    final route = MaterialPageRoute<void>(builder: (_) => builder());
    Navigator.of(context).push(route);
    // iOS keeps a strip of the outgoing route visible during its slide. Wait
    // until it is covered before collapsing cards and resizing the logo.
    // Navigator installs the route (and its animation) on the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final animation = route.animation;
      if (animation == null) return;
      if (animation.status == AnimationStatus.completed) {
        _closeSections();
        return;
      }
      void onStatus(AnimationStatus status) {
        if (status != AnimationStatus.completed &&
            status != AnimationStatus.dismissed) return;
        animation.removeStatusListener(onStatus);
        if (status == AnimationStatus.completed && mounted) _closeSections();
      }

      animation.addStatusListener(onStatus);
    });
  }

  void _closeSections() {
    _sectionFocusTimer?.cancel();
    for (final section in _sections.values) {
      section.controller.collapse();
    }
    if (_openSection != null) setState(() => _openSection = null);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdate());
    _infoAnimCtrl = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sectionFocusTimer?.cancel();
    for (final section in _sections.values) {
      section.controller.dispose();
    }
    _infoAnimCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkForUpdate();
  }

  void _onSectionExpansionChanged(_MenuSection section, bool expanded) {
    if (!expanded) {
      if (_openSection == section) {
        _sectionFocusTimer?.cancel();
        setState(() => _openSection = null);
      }
      return;
    }

    final previous = _openSection;
    setState(() => _openSection = section);
    if (previous != null && previous != section) {
      _sections[previous]!.controller.collapse();
    }
    _sectionFocusTimer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _openSection != section) return;
      _sectionFocusTimer = Timer(_sectionDuration, () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _sections[section == _MenuSection.tools
                  ? _MenuSection.calculators
                  : section]!
              .key
              .currentContext;
          if (!mounted || _openSection != section || target == null) return;
          final card = target.findRenderObject() as RenderBox?;
          final position = Scrollable.of(target).position;
          if (card == null || !card.hasSize) return;
          final offset = RenderAbstractViewport.of(card)
                  .getOffsetToReveal(card, 0)
                  .offset -
              12;
          position.animateTo(
              offset.clamp(position.minScrollExtent, position.maxScrollExtent),
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut);
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      });
    });
  }

  Future<void> _showLinks() async {
    final link = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Dialog(
        alignment: Alignment.topLeft,
        insetPadding: const EdgeInsets.fromLTRB(12, 56, 12, 24),
        backgroundColor: const Color(0xFF19191C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF9E9E9E), width: 1.4),
        ),
        child: SizedBox(
          width: 320,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                const SizedBox(width: 12),
                const Expanded(
                    child: Text('Links',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold))),
                IconButton(
                    tooltip: 'Close links',
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(dialogContext)),
              ]),
              for (final item in [
                ('youtube', 'YouTube', Icons.play_circle_fill),
                ('website', 'Website', Icons.language),
                ('privacy', 'Privacy Policy', Icons.privacy_tip_outlined),
              ])
                _buildStyledButton(
                    context: dialogContext,
                    title: item.$2,
                    leadingIcon: item.$3,
                    onTap: () => Navigator.pop(dialogContext, item.$1)),
            ]),
          ),
        ),
      ),
    );
    if (!mounted || link == null) return;
    switch (link) {
      case 'youtube':
        await _openLink(_videoChannel, 'YouTube');
      case 'website':
        await _openLink(_website, 'the website');
      case 'privacy':
        _openTool(() => const PrivacyPolicyScreen());
    }
  }

  void _showGeneralHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFC0C0C0), width: 1.4),
        ),
        title: const Text(
          "Pipe & Wire Guide",
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 24),
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: const SingleChildScrollView(
            child: ListBody(
              children: [
                Text(
                  "Choose a tool and follow its prompts, from your first input to the results.",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                _HelpBullet(
                  icon: Icons.info_outline,
                  title: "Info Menus",
                  text:
                      "Look for the (i) icon at the top for an overview of the tool, its controls, and how to read the results.",
                ),
                SizedBox(height: 12),
                _HelpBullet(
                  icon: Icons.chat_bubble_outline,
                  title: "Instruction Bar",
                  text:
                      "The bar at the bottom of most screens explains the current step. Where you see Show tips, tap to open the instructions and hide them when you need more room.",
                ),
                SizedBox(height: 12),
                _HelpBullet(
                  icon: Icons.unfold_more,
                  title: "Scroll, Enter & Confirm",
                  text:
                      "Look for scrolling wheels: swipe up or down to change a value. Use the check mark (✓) or Done to confirm an entry when shown. Then follow the tool’s next prompt or Next button to continue.",
                ),
                SizedBox(height: 12),
                _HelpBullet(
                  icon: Icons.play_circle_outline,
                  title: "Video Walkthroughs",
                  text:
                      "Open Links (the globe at the top-left), then choose YouTube for the Pipe & Wire channel. Look there for tool walkthroughs as videos become available.",
                ),
                SizedBox(height: 16),
                Text(
                  "Tap any section to get started.",
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "GOT IT",
              style: TextStyle(
                  color: Color(0xFFFF3B30),
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = GoogleFonts.orbitron(
      fontSize: MediaQuery.sizeOf(context).height < 750 ? 24 : 30,
      fontWeight: FontWeight.w700,
      color: Colors.red,
      letterSpacing: 1.5,
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF000000), // Deep black
              Color(0xFF1A1A1A), // Gunmetal
              Color(0xFF0A0A0A), // Back to dark
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: tabletToolBody(context, SafeArea(
            top: false,
            child: Column(
              children: [
                AppBar(
                  backgroundColor:
                      Colors.transparent, // Let the gradient show through
                  elevation: 0,
                  centerTitle: true,
                  automaticallyImplyLeading: false,
                  leading: IconButton(
                    key: const ValueKey('main-menu-links'),
                    tooltip: 'Links',
                    icon: const Icon(Icons.language, color: Colors.white),
                    onPressed: _showLinks,
                  ),
                  title: Text(
                    'MENU',
                    style: GoogleFonts.orbitron(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white70,
                      letterSpacing: 2,
                    ),
                  ),
                  actions: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        RotationTransition(
                          turns: _infoAnimCtrl,
                          child: AnimatedBuilder(
                            animation: _infoAnimCtrl,
                            builder: (context, child) {
                              return ShaderMask(
                                shaderCallback: (rect) {
                                  return SweepGradient(
                                    colors: [
                                      Colors.white.withAlpha(0),
                                      Colors.white.withAlpha(200),
                                      Colors.white.withAlpha(0),
                                    ],
                                    stops: const [0.0, 0.5, 1.0],
                                  ).createShader(rect);
                                },
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2.0),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.info_outline,
                              color: Colors.white),
                          onPressed: _showGeneralHelpDialog,
                          tooltip: 'General Help',
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
                Expanded(
                  child: CustomMultiChildLayout(
                    delegate: _MenuBodyLayout(expanded: _openSection != null),
                    children: [
                      // MENU CONTENT
                      LayoutId(
                          id: _MenuPart.panel,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
                            child: Container(
                              key: const ValueKey('main-menu-panel'),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color:
                                        const Color(0xFFC0C0C0).withAlpha(80),
                                    width: 1.0),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10.0, vertical: 12.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      // 1. PIPE
                                      _buildExpansionSection(
                                        section: _MenuSection.pipe,
                                        title: 'Pipe',
                                        style: titleStyle,
                                        children: [
                                          _buildMenuButton(context, 'Kick 90',
                                              () => const Kick90Screen()),
                                          _buildMenuButton(
                                              context,
                                              'Back to Back 90',
                                              () =>
                                                  const BackToBack90ScreenV2()),
                                          _buildMenuButton(
                                            context,
                                            'Offset',
                                            () =>
                                                const OffsetStartingPointScreen(),
                                          ),
                                          _buildMenuButton(context, 'Saddles',
                                              () => const SaddleBendScreen()),
                                          _buildMenuButton(
                                              context,
                                              'Segmented 90 + Radius',
                                              () =>
                                                  const Segmented90PlusRadiusScreen()),
                                          _buildMenuButton(
                                              context, 'Rack Builder', () {
                                            return ChangeNotifierProvider(
                                              create: (_) => RackState(),
                                              child: const RackBuilderScreen(),
                                            );
                                          }),
                                          const SizedBox(height: 4),
                                        ],
                                      ),
                                      SizedBox(
                                          height:
                                              _openSection == null ? 8 : 24),

                                      // 2. CALCULATORS
                                      _buildExpansionSection(
                                        section: _MenuSection.calculators,
                                        title: 'Calculators',
                                        style: titleStyle,
                                        children: [
                                          _buildMenuButton(
                                              context,
                                              'Triangle + Shrink',
                                              () => const TriangleCalculator()),
                                          _buildMenuButton(
                                              context,
                                              'Box Layout',
                                              () =>
                                                  const BoxLayoutModeScreen()),
                                          _buildMenuButton(
                                              context,
                                              'Feet - Inch - Fraction',
                                              () =>
                                                  const FeetInchFractionCalculator()),
                                          _buildMenuButton(
                                            context,
                                            'Pipe + Box Fill / Derate + V Drop',
                                            () => const PipeAndBoxFill(),
                                          ),
                                          _buildMenuButton(
                                              context,
                                              'Load Calculator',
                                              () => const LoadCalculator2()),
                                          _buildMenuButton(
                                              context,
                                              'Radius / Arc Finder',
                                              () =>
                                                  const RadiusArcFinderScreen()),
                                          const SizedBox(height: 4),
                                        ],
                                      ),
                                      SizedBox(
                                          height:
                                              _openSection == _MenuSection.tools
                                                  ? 4
                                                  : _openSection == null
                                                      ? 8
                                                      : 24),

                                      // TOOLS & REFERENCE
                                      _buildExpansionSection(
                                        section: _MenuSection.tools,
                                        title: 'Tools & Reference',
                                        style: titleStyle,
                                        children: [
                                          _buildMenuButton(
                                              context,
                                              'Angle Finder & Level',
                                              () => const AngleFinderScreen(),
                                              subtitle: 'Real-time Tilt Meter'),
                                          _buildMenuButton(
                                              context,
                                              'Digital Reference Hub',
                                              () => const ReferenceHub(),
                                              subtitle:
                                                  'Charts, ODs, & Phase Colors'),
                                          _buildMenuButton(
                                              context,
                                              'Power Hub Solver',
                                              () =>
                                                  const PowerEquationsSolver(),
                                              subtitle:
                                                  'Ohm\'s Law Bubble Puzzle'),
                                          const SizedBox(height: 4),
                                        ],
                                      ),
                                      SizedBox(
                                          height:
                                              _openSection == _MenuSection.tools
                                                  ? 4
                                                  : 8),

                                      _buildNavigationSection(
                                          title: 'Job Board',
                                          style: titleStyle,
                                          builder: () =>
                                              const JobBoardScreen()),
                                      SizedBox(
                                          height:
                                              _openSection == null ? 8 : 24),

                                      // 4. CODE
                                      _buildNavigationSection(
                                        title: 'Code',
                                        style: titleStyle,
                                        builder: () => const CodeScreen(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          )),
                      LayoutId(
                        id: _MenuPart.logo,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(0, .05),
                              radius: .75,
                              colors: [
                                Color(0xFF302619),
                                Color(0xFF1B1711),
                                Color(0x00120F0B),
                              ],
                              stops: [0, .5, 1],
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                          child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                  width: 900,
                                  height: 660,
                                  key: const ValueKey('main-menu-logo-frame'),
                                  child: ClipRect(
                                      child: OverflowBox(
                                          maxWidth: 1536,
                                          maxHeight: 1024,
                                          child: Transform.translate(
                                              offset: const Offset(0, 42),
                                              child: Image.asset(
                                                'assets/images/logo/sticker_logo.png',
                                                key: const ValueKey(
                                                    'main-menu-logo'),
                                                width: 1536,
                                                height: 1024,
                                                fit: BoxFit.contain,
                                                filterQuality:
                                                    FilterQuality.high,
                                              )))))),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ))),
      ),
    );
  }

  Widget _buildNavigationSection(
          {Key? key,
          required String title,
          required TextStyle style,
          required Widget Function() builder}) =>
      AnimatedContainer(
          key: key,
          duration: const Duration(milliseconds: 100),
          decoration: BoxDecoration(
              color: title == 'Job Board' && _openingJobBoard
                  ? const Color(0xFF59595D)
                  : Colors.black.withAlpha(180),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white38, width: 1.2)),
          child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                  height: 64,
                  child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 2),
                      title: Text(title, style: style),
                      splashColor:
                          title == 'Job Board' ? Colors.transparent : null,
                      trailing:
                          const Icon(Icons.chevron_right, color: Colors.white),
                      onTap: () async {
                        if (_openingJobBoard) return;
                        HapticFeedback.lightImpact();
                        if (title == 'Job Board') {
                          setState(() => _openingJobBoard = true);
                          await Future<void>.delayed(
                              const Duration(milliseconds: 220));
                          if (!mounted) return;
                          setState(() => _openingJobBoard = false);
                        }
                        _openTool(builder);
                      }))));

  Widget _buildExpansionSection(
      {required _MenuSection section,
      required String title,
      required TextStyle style,
      required List<Widget> children}) {
    // Budget the entire selected section, including its heading and border,
    // inside the menu window. Keep a usable minimum and scroll on short screens.
    final media = MediaQuery.of(context);
    final viewportHeight = _expandedMenuHeight(
            media.size.height - media.padding.vertical - kToolbarHeight) -
        2;
    final minimumSlot =
        55.0 + 2 * (media.textScaler.scale(18) - 18).clamp(0.0, 36.0);
    final slotHeight = section == _MenuSection.tools
        // Include the collapsed Calculators and Job Board cards in this frame.
        ? ((viewportHeight - 263.2) / 3).clamp(minimumSlot, double.infinity)
        : ((viewportHeight - 94.4) / 6).clamp(minimumSlot, double.infinity);
    return Container(
      key: _sections[section]!.key,
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white38, width: 1.2),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
              listTileTheme: const ListTileThemeData(minVerticalPadding: 0)),
          child: ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            controller: _sections[section]!.controller,
            expansionAnimationStyle:
                const AnimationStyle(duration: _sectionDuration),
            title: SizedBox(
                height: section == _MenuSection.tools ? 92 : 64,
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(title, style: style))),
            iconColor: Colors.white,
            collapsedIconColor: Colors.white,
            onExpansionChanged: (expanded) =>
                _onSectionExpansionChanged(section, expanded),
            children: [
              for (final child in children)
                if (child is SizedBox)
                  child
                else
                  SizedBox(height: slotHeight, child: child)
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton(
      BuildContext context, String title, Widget Function() builder,
      {String? subtitle}) {
    return _buildStyledButton(
      context: context,
      title: title,
      subtitle: subtitle,
      onTap: () {
        HapticFeedback.lightImpact();
        _openTool(builder);
      },
    );
  }

  Widget _buildStyledButton({
    required BuildContext context,
    required String title,
    required VoidCallback onTap,
    String? subtitle,
    IconData? leadingIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 8.0),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4E4E52), Color(0xFF2C2C30)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF9E9E9e), width: 1.5),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.white.withAlpha(16),
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon,
                          color: leadingIcon == Icons.play_circle_fill
                              ? Colors.redAccent
                              : Colors.white70,
                          size: 22),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                              child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              title,
                              maxLines: 1,
                              style: TextStyle(
                                  fontSize: leadingIcon == null ? 20 : 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                          )),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  subtitle,
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.grey[400]),
                                )),
                          ]
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: Colors.white54, size: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpBullet extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _HelpBullet(
      {required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.red, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(text,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 16, height: 1.3)),
            ],
          ),
        ),
      ],
    );
  }
}
