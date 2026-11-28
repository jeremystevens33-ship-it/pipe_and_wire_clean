# Mac / iPhone checkpoint — November 28, 2026

Purpose: transfer the current Windows draft, build it on the iPhone, then test
one Pipe/Box Fill editable-file round trip. This is a testing checkpoint, not a
release-ready certification or an instruction to start new feature work.

## Preserve the Mac's work first

In the existing project, inspect `git status`, the current branch and origin.
Fetch origin. If there are local modifications or divergent commits, preserve
them and reconcile deliberately; do not reset, clean or force-pull. The intended
upstream is origin/master at jeremystevens33-ship-it/pipe_and_wire_clean.

When the Mac working tree is clean and the branch can fast-forward:

```bash
git pull --ff-only origin master
flutter pub get
flutter devices
```

Keep the existing CocoaPods installation and Podfile/Podfile.lock. Resolve pods
using the existing installation if the updated Flutter plugins require it.
Do not run a blanket pod/toolchain upgrade. BUILD_COMPATIBILITY.md records the
current sensors_plus 7.1.1 and iOS 15 minimum baseline. Android Gradle settings
do not configure Xcode.

Build/run on the connected iPhone using Android Studio or `flutter run -d DEVICE_ID`
with the actual iOS device ID shown by `flutter devices`. Windows cannot perform
that iOS compilation or verify signing/permissions.

## Bounded phone check

1. Inspect the main menu, Pipe/Box Fill and Box View, keyboard/safe areas.
2. Send one Android .pw file to the iPhone and save it in Files.
3. Use the app's PW menu → Open File to import it. Verify inventory, circuits,
   shared neutrals, splices and devices.
4. Share the editable file back to Android, reopen it and compare the same data.
5. Check PDF preview/share separately. Printing is a separate acceptance check.

External tap-to-open attachment routing is not implemented. Use in-app Open File;
do not confuse that known limitation with a failed file-format round trip.

## Windows verification at this checkpoint

- Fresh `flutter build apk --debug --no-pub`: succeeded November 28.
- Whole-project analysis: 0 errors, 102 warnings, 454 informational findings.
- Full Flutter test run: 816 passed, 36 failed. This is not an all-green suite.
  Recent focused menu/device/file and extension-ring runs passed, but do not
  substitute those narrower runs for the full-suite result.
- Failure groups: box metadata/pull-through selector; 881 catalog message
  expectations; Job Board/input/material suites; tips; saved circuits;
  voltage-drop controls; default widget smoke test. Some assertions target
  superseded UI, but all failures still need individual triage before release.
- Machine-local logs (not committed): .dart_tool/iphone_checkpoint_analyze.log,
  iphone_checkpoint_tests.log and iphone_checkpoint_android_build.log.
- No iPhone build/install, sensor permission acceptance or actual cross-phone
  exchange is claimed from the Windows checks.

## Scope and source

The checkpoint includes source, native sharing/sensor changes, tests, locked
dependencies and project records. The Mac's CocoaPods files are not rewritten.
Local branding concepts in output/branding and recording helpers stay on Windows;
they are not required by the app build and are not part of this transfer.

Current work lists: [Pending](CURRENT_FINISH_LIST.md),
[Completed](COMPLETED_WORK.md), [Release Work](RELEASE_WORK.md).
Record concrete iPhone issues, finish the round trip, then return to the chosen
pending work. Do not reopen the accepted Box View feature pass for new ideas.
