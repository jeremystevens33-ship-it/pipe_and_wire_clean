# Build compatibility review — October 14, 2026

Current work lists: [Pending](CURRENT_FINISH_LIST.md) · [Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md). Tool notes below are detail/history; use those three lists for current decisions.

## November 26 evening handoff status

- [x] Android toolchain/built-in-Kotlin and sensors_plus 7.1.1 migration is
  implemented; the October 15 successful debug build below is historical evidence.
- [x] Current source retains motion permission text and native file-picker/share
  methods. No fresh native build/install was performed in this list audit.
- [ ] Review the complete later working tree, create the requested Git checkpoint
  in a separate step, sync to Mac and perform a full current iPhone build/install.
- [ ] Verify sensors, speech, native sharing and safe areas on that build.
- [ ] External .pw attachment routing and cold/warm launch acceptance remain open.

Keep the Mac's working CocoaPods installation. Older tool-upgrade instructions
are superseded by the October 15 migration. Tomorrow's sequence is at the top of
CURRENT_FINISH_LIST.md; no SDK/package upgrade is part of this closeout audit.

## Built-in Kotlin migration — October 15, 2026

User authorized completing the app/sensor migration now, with Mac verification
afterward rather than blocking Android work. CocoaPods itself remains unchanged.

- sensors_plus upgraded to 7.1.1; platform interface to 2.0.2. No other package
  versions changed in pubspec.lock.
- Removed `kotlin-android` application from the Android app and enabled
  `android.builtInKotlin=true`. The separate newDsl=false Flutter compatibility
  setting remains; it is not the Kotlin migration opt-out.
- AGP 9.0.1's default Kotlin compiler 2.2.10 is below this Flutter SDK's minimum
  2.2.20. Compiler version 2.3.20 is declared with apply=false in settings, where
  this project's Android plugins resolve. It supplies a compiler dependency;
  the legacy plugin is not applied to the app. Root-buildscript-only override
  was ineffective because the settings plugin classpath had already resolved.
- Existing compilerOptions/JVM target 11 and angle calculations are unchanged.
- Added NSMotionUsageDescription to iOS Info.plist and verified the plist parses
  with microphone/speech descriptions preserved.
- Installed plugin source confirms iOS 13 minimum and Swift 5; existing project
  iOS 15 target meets that declaration. CocoaPods installation, Podfile and
  Podfile.lock have not been updated. Actual Mac/iPhone build and sensor behavior
  verification remain required; Windows cannot perform them.
- Android debug APK build succeeded (107.1s on the final verification attempt)
  with neither app nor sensor-plugin legacy-Kotlin migration warning. No phone
  installation performed. APK: build/app/outputs/flutter-apk/app-debug.apk.
- Mac follow-up: sync the updated project, resolve its new locked sensor package,
  run CocoaPods install using the existing installation if required, then perform
  a full iPhone build and verify Angle Finder/Level readings and permission flow.
  No iOS build is claimed from Windows.

## Authorized Android update (October 14)

User explicitly requested keeping the Mac's working CocoaPods setup and fixing
the Windows Android/Kotlin version warnings. Preserve CocoaPods, Podfile/lock,
sensors_plus 5.0.1 and shared dependency constraints for this update.

Android settings changed to Gradle 9.1.0, AGP 9.0.1 and Kotlin Gradle plugin
2.3.20. Existing builtInKotlin=false/newDsl=false compatibility flags are kept
for the current native plugins; enabling built-in Kotlin is a separate migration.
Android debug APK verification succeeded (182.1s on the retry). Nothing was
installed. Output: build/app/outputs/flutter-apk/app-debug.apk.

The first upgraded build rejected deprecated Kotlin script accessors. The app
now configures the public ApplicationExtension and Kotlin compilerOptions while
preserving Java/Kotlin bytecode target 11. The retry passes that script stage.
The three old-version warnings no longer appear, but Flutter reports a separate
future migration warning for legacy KGP in the app and sensors_plus. This is not
suppressed. Moving to built-in Kotlin requires compatible native plugins; do not
blindly replace the shared sensor dependency given the working Mac setup.

Windows `flutter doctor -v` confirms its configured JDK is Temurin Java 21
at C:/src/java21/jdk-21.0.12.1+1, not the stale local.properties jdk.dir.
Android SDK 36/build-tools 36 and licenses pass. Flutter's user-branch label and
missing Visual Studio for Windows desktop are separate doctor findings; neither
is the three Android version warnings addressed here.

## Current findings

### Remaining warnings reviewed from 15:55 screenshot

- Both red messages are the legacy Kotlin Gradle Plugin migration: one for the
  app and one for sensors_plus 5.0.1. Current APK still builds and installs.
- Upstream sensors_plus changelog now identifies 7.1.0 built-in Kotlin support
  and 7.1.1 conditional KGP application. A proper supported migration exists;
  earlier notes about keeping 5.0.1 are the current working baseline, not a claim
  that no compatible upstream release exists.
- Complete migration requires updating the shared sensor dependency and the
  app's Kotlin configuration together, then enabling built-in Kotlin after
  compatible plugin confirmation. This review does not apply that shared upgrade.
- sensors_plus 6+ adds an iOS NSMotionUsageDescription requirement. The current
  Info.plist lacks that key. Include an accurate motion-use explanation if/when
  upgrading, and check Angle Finder/Level on the Mac/iPhone before release.
- Preserve the user's working CocoaPods version; no Android migration requires
  changing that installed Mac tool merely to edit Android configuration. A newer
  sensor dependency still requires a real Mac build/phone check.
- The white `I/FlutterActivityAndFragmentDelegate ... --start-paused` line is an
  engine informational log, not a Gradle/Kotlin failure. Local SDK source confirms
  the Flutter debug launcher passes this Intent extra and the engine logs an
  advance notice when it sees it. No app/IDE project custom flag was found.
  Do not patch Flutter engine code or remove debug behavior to hide the log.
- The screenshot no longer shows the previous three outdated-version warnings
  or the ListTile diagnostic; it does not establish every screen is warning-free.

Sources checked:
- https://pub.dev/packages/sensors_plus/changelog (7.1.1 / 7.1.0 / 6.0.0)
- https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers
- https://github.com/flutter/flutter/issues/180686
- Installed SDK android_device.dart and FlutterActivityAndFragmentDelegate.java.

- Screenshot confirms Android debug APK built despite Gradle/AGP/Kotlin warnings.
- Local cached Flutter metadata: 3.47.5, Dart 3.13.4, channel `[user-branch]`.
- Project: Gradle 8.14.3, AGP 8.11.1, Kotlin Gradle plugin 2.2.20.
- Installed Flutter checker minimums: Gradle 8.14.0, AGP 8.11.1, Kotlin 2.2.20,
  Java 17. Advance warning targets: Gradle 9.1.0, AGP 9.0.1, Kotlin 2.3.20.
  Warnings use `logger.error`, explaining red output without a failed build.
- Java source/bytecode target 11 is separate from the JDK running Gradle.
- `android/local.properties` has an outdated `jdk.dir` pointing at Android
  Studio1/jbr. Installed Studio2 has Java 25.0.3. Actual Flutter/IDE-selected Java
  is not yet verified; do not replace paths based only on directory discovery.
- sensors_plus is locked at 5.0.1 and constrained to ^5.0.1. Package 7.1.0 lists
  Flutter >=3.19, Dart >=3.3, iOS >=12, Java 17, Kotlin 2.2, AGP >=8.12.1,
  Gradle >=8.13. The local Podfile targets iOS 15. The Mac's Xcode/Flutter
  versions and exact sensor-related warnings remain unknown.

## Changes made in this review

Main-menu direct links, expansion headers, and the shared Job Board card builder
now have a local transparent, clipped Material layer inside their decoration.
This addresses Flutter's ListTile background/ink-hidden diagnostic rather than
suppressing it. Home Enter uses a subtle white pressed effect rather than the
explicit red splash; its ink is clipped to the rounded button.

No Flutter, Android build-tool, sensor package, CocoaPods or iOS target versions
were changed in this review. Phone confirmation of the visual fix remains pending.

## Next steps

### Mac photo received October 14 (IMG_6244.heic)

- Flutter 3.47.5 stable, Dart 3.13.4, framework 6a19cca564: matches the Windows
  framework version/revision; Windows's user-branch channel label still differs.
- Intel Mac (darwin-x64), macOS 15.8 build 24H23; Xcode 26.3 build 17C529.
- Doctor recognizes Xcode and a connected iPhone. It does not show a sensors_plus
  compilation error in this photo.
- CocoaPods 1.13.0 is installed; doctor recommends 1.16.2. Determine whether pod
  is installed by Homebrew, Ruby gems or Bundler before choosing the update command.
- Android SDK command-line tools are missing and Android license status unknown.
  These are Mac Android-build setup items, separate from iPhone builds. Install
  SDK command-line tools before accepting licenses if Android builds are needed.
- Flutter warns that future versions will require Apple Silicon to build apps.
  Current doctor output does not indicate this current Flutter/Xcode build is
  blocked by the Intel CPU. No removal version/deadline is specified in the photo.
- IDE also shows a Git executable response problem; investigate separately if
  fetching/pushing or Flutter upgrade checks fail.

The Flutter/Xcode/macOS version information has now been supplied; no need to ask
for those three version commands again. The exact Xcode sensor-build warning and
actual Windows JDK selection remain pending.

1. Capture `flutter doctor -v` on Windows and the Mac; on Mac also capture
   `xcodebuild -version` and `sw_vers`. Check the SDK channel/version and actual JDK.
2. Choose a reproducible Flutter version on both computers; verify why the Windows
   SDK reports user-branch before changing its channel.
3. Upgrade Android Gradle/AGP/Kotlin together, checking Gradle/JDK compatibility,
   Flutter's AGP 9 migration and native plugin requirements; perform one APK build.
4. Review sensors_plus separately against the real Mac/Xcode warning and motion
   API usage. Shared pubspec/lock updates affect both platforms; Android-only
   Gradle settings do not configure Xcode's iOS build.
5. Validate the Angle Finder/Level on both phones after any sensor upgrade.

References:
- https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers
- https://developer.android.com/build/releases/agp-9-0-0-release-notes
- https://pub.dev/packages/sensors_plus/versions/7.1.0
- https://api.flutter.dev/flutter/material/ListTile-class.html
