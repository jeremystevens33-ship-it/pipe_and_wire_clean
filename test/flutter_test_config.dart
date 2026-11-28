import 'dart:async';
import 'package:flutter_test/flutter_test.dart';

// Honor reduced-motion accessibility in tests so decorative continuous help
// animations do not prevent pumpAndSettle from completing.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  });
  await testMain();
}
