import 'dart:async';

import 'package:flutter/material.dart';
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

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

enum _MenuSection { pipe, calculators, tools }

class _MainMenuScreenState extends State<MainMenuScreen>
    with TickerProviderStateMixin {
  static final _videoChannel =
      Uri.parse('https://www.youtube.com/@pipeandwire');
  static final _website = Uri.parse('https://pipeandwireapp.com');
  bool _openingFooterLink = false;

  Future<void> _openFooterUrl(Uri url, String name) async {
    if (_openingFooterLink) return;
    _openingFooterLink = true;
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
      _openingFooterLink = false;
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
    _infoAnimCtrl = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _sectionFocusTimer?.cancel();
    for (final section in _sections.values) {
      section.controller.dispose();
    }
    _infoAnimCtrl.dispose();
    super.dispose();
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
          final target = _sections[section]!.key.currentContext;
          if (!mounted || _openSection != section || target == null) return;
          final card = target.findRenderObject() as RenderBox?;
          final viewport = Scrollable.of(target).position.viewportDimension;
          if (card == null || !card.hasSize) return;
          Scrollable.ensureVisible(target,
              alignment: card.size.height <= viewport ? 0.5 : 0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut);
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      });
    });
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
                      "Tap the red play button at the bottom of the main menu to open the Pipe & Wire YouTube channel. Look there for tool walkthroughs as videos become available.",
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
      fontSize: 30,
      fontWeight: FontWeight.w700,
      color: Colors.red,
      letterSpacing: 1.5,
    );

    return Scaffold(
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
        child: SafeArea(
            top: false,
            child: Column(
              children: [
                AppBar(
                  backgroundColor:
                      Colors.transparent, // Let the gradient show through
                  elevation: 0,
                  centerTitle: true,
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
                  child: LayoutBuilder(
                      builder: (context, bounds) => Column(
                            children: [
                              // MENU CONTENT
                              ConstrainedBox(
                                  constraints: BoxConstraints(
                                      maxHeight: (bounds.maxHeight - 100)
                                          .clamp(0.0, double.infinity)),
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.fromLTRB(8, 0, 8, 0),
                                    child: Container(
                                      key: const ValueKey('main-menu-panel'),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                            color: const Color(0xFFC0C0C0)
                                                .withAlpha(80),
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
                                                  _buildMenuButton(
                                                      context,
                                                      'Kick 90',
                                                      () =>
                                                          const Kick90Screen()),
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
                                                  _buildMenuButton(
                                                      context,
                                                      'Saddles',
                                                      () =>
                                                          const SaddleBendScreen()),
                                                  _buildMenuButton(
                                                      context,
                                                      'Segmented 90 + Radius',
                                                      () =>
                                                          const Segmented90PlusRadiusScreen()),
                                                  _buildMenuButton(
                                                      context, 'Rack Builder',
                                                      () {
                                                    return ChangeNotifierProvider(
                                                      create: (_) =>
                                                          RackState(),
                                                      child:
                                                          const RackBuilderScreen(),
                                                    );
                                                  }),
                                                  const SizedBox(height: 4),
                                                ],
                                              ),
                                              const SizedBox(height: 4),

                                              // 2. CALCULATORS
                                              _buildExpansionSection(
                                                section:
                                                    _MenuSection.calculators,
                                                title: 'Calculators',
                                                style: titleStyle,
                                                children: [
                                                  _buildMenuButton(
                                                      context,
                                                      'Triangle + Shrink',
                                                      () =>
                                                          const TriangleCalculator()),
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
                                                    'Pipe + Box Fill',
                                                    () =>
                                                        const PipeAndBoxFill(),
                                                    subtitle: 'Derate + V Drop',
                                                  ),
                                                  _buildMenuButton(
                                                      context,
                                                      'Load Calculator',
                                                      () =>
                                                          const LoadCalculator2()),
                                                  _buildMenuButton(
                                                      context,
                                                      'Radius / Arc Finder',
                                                      () =>
                                                          const RadiusArcFinderScreen()),
                                                  const SizedBox(height: 4),
                                                ],
                                              ),
                                              const SizedBox(height: 4),

                                              // TOOLS & REFERENCE
                                              _buildExpansionSection(
                                                section: _MenuSection.tools,
                                                title: 'Tools & Reference',
                                                style: titleStyle,
                                                children: [
                                                  _buildMenuButton(
                                                      context,
                                                      'Angle Finder & Level',
                                                      () =>
                                                          const AngleFinderScreen(),
                                                      subtitle:
                                                          'Real-time Tilt Meter'),
                                                  _buildMenuButton(
                                                      context,
                                                      'Digital Reference Hub',
                                                      () =>
                                                          const ReferenceHub(),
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
                                              const SizedBox(height: 4),

                                              _buildNavigationSection(
                                                  title: 'Job Board',
                                                  style: titleStyle,
                                                  builder: () =>
                                                      const JobBoardScreen()),
                                              const SizedBox(height: 4),

                                              // 4. CODE
                                              _buildNavigationSection(
                                                title: 'Code',
                                                style: titleStyle,
                                                builder: () =>
                                                    const CodeScreen(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  )),
                              Expanded(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 16, 16, 0),
                                  child: ClipRect(
                                      child: Transform.scale(
                                          scale: 1.595,
                                          child: Image.asset(
                                            'assets/images/logo/sticker_logo.png',
                                            key: const ValueKey(
                                                'main-menu-logo'),
                                            fit: BoxFit.contain,
                                            filterQuality: FilterQuality.high,
                                          ))),
                                ),
                              ),
                            ],
                          )),
                ),
                // FIXED FOOTER BUTTONS
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildFooterLink(
                        label: 'YOUTUBE',
                        icon: Icons.play_circle_fill,
                        color: const Color(0xFFFF0000), // YouTube Red
                        onTap: () => _openFooterUrl(_videoChannel, 'YouTube'),
                      ),
                      _buildFooterDivider(),
                      _buildFooterLink(
                        label: 'WEB',
                        icon: Icons.language,
                        onTap: () => _openFooterUrl(_website, 'the website'),
                      ),
                      _buildFooterDivider(),
                      _buildFooterLink(
                        label: 'UPLOAD',
                        icon: Icons.cloud_upload_outlined,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Uploads are not available yet.')));
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            )),
      ),
    );
  }

  Widget _buildNavigationSection(
          {Key? key,
          required String title,
          required TextStyle style,
          required Widget Function() builder}) =>
      Container(
          key: key,
          margin: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
              color: Colors.black.withAlpha(180),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white38, width: 1.2)),
          child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  title: Text(title, style: style),
                  trailing:
                      const Icon(Icons.chevron_right, color: Colors.white),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _closeSections();
                    Navigator.push(
                        context, MaterialPageRoute(builder: (_) => builder()));
                  })));

  Widget _buildExpansionSection(
      {required _MenuSection section,
      required String title,
      required TextStyle style,
      required List<Widget> children}) {
    return Container(
      key: _sections[section]!.key,
      margin: const EdgeInsets.symmetric(vertical: 3),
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
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            controller: _sections[section]!.controller,
            expansionAnimationStyle:
                const AnimationStyle(duration: _sectionDuration),
            title: Text(title, style: style),
            iconColor: Colors.white,
            collapsedIconColor: Colors.white,
            onExpansionChanged: (expanded) =>
                _onSectionExpansionChanged(section, expanded),
            children: children,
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
        _closeSections();
        Navigator.push(
            context, MaterialPageRoute(builder: (context) => builder()));
      },
    );
  }

  Widget _buildStyledButton({
    required BuildContext context,
    required String title,
    required VoidCallback onTap,
    String? subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                                fontSize: 13, color: Colors.grey[400]),
                          ),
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
    );
  }

  Widget _buildFooterLink(
      {String? label,
      IconData? icon,
      Color? color,
      required VoidCallback onTap}) {
    return Expanded(
        child: Tooltip(
            message: label ?? 'YouTube',
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: color ?? Colors.white70, size: 34),
                      if (label != null) const SizedBox(height: 5),
                    ],
                    if (label != null)
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: GoogleFonts.orbitron(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white70,
                              letterSpacing: 1.2,
                            ),
                          )),
                  ],
                ),
              ),
            )));
  }

  Widget _buildFooterDivider() {
    return const Text(
      '/',
      style: TextStyle(
        color: Colors.white24,
        fontSize: 20,
        fontWeight: FontWeight.w300,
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
