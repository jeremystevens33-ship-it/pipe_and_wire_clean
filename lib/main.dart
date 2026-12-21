import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:pipe_and_wire_clean/bender_state.dart';
import 'package:pipe_and_wire_clean/home_screen.dart';
import 'package:flutter/foundation.dart';
import 'pw_file_open_coordinator.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final benderState = BenderState();
  await benderState.init();

  runApp(
    ChangeNotifierProvider.value(
      value: benderState,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  late final _fileOpener = PwFileOpenCoordinator(_navigator);
  Timer? _iosInboxTimer;
  void _watchIosInbox() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    _iosInboxTimer ??= Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) _fileOpener.drain();
    });
  }

  @override
  void initState() {
    super.initState();
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _fileOpener.start();
          if (WidgetsBinding.instance.lifecycleState ==
              AppLifecycleState.resumed) {
            _watchIosInbox();
          }
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fileOpener.drain();
      _watchIosInbox();
    } else {
      _iosInboxTimer?.cancel();
      _iosInboxTimer = null;
    }
  }

  @override
  void dispose() {
    _iosInboxTimer?.cancel();
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      WidgetsBinding.instance.removeObserver(this);
      _fileOpener.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'Pipe and Wire Clean',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}
