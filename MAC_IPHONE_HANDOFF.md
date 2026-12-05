# Mac / iPhone checkpoint — December 5, 2026

## December 5 rebuild — read this first

Jeremy authorized the new checkpoint and push so the iPhone can test current PW
sharing. This includes December 4–5 Kick/Rack angle previews and concise warnings,
Box recentering/results-card height, portrait restoration, safe-area/Power Hub/Code
layout fixes, help YouTube actions and the stable main-menu transition. The iOS PW
opening candidate from c221b1a is already an ancestor; no new dependency or CocoaPods
upgrade is part of this checkpoint. Native compilation and external iPhone opening
are still unverified. A successful Windows build does not close those checks.

### Gemini on the Mac: establish one project and workspace

1. Inspect the project Android Studio actually has open. The last verified path
   was `/Users/apple/Documents/pipe_and_wire_clean`, with `pubspec.yaml` and `ios`
   directly inside it. Confirm this from the filesystem and Git; do not pick a
   similarly named folder from Finder's recent/search results.
2. Record the absolute Git root, branch, remote, HEAD, working-tree status and
   existing stashes. Preserve Mac changes and stashes. Do not reset/clean, delete
   Pods/locks/DerivedData, force-pull, pop stashes blindly or reinstall the app.
3. Fetch origin. Confirm the remote is
   `https://github.com/jeremystevens33-ship-it/pipe_and_wire_clean.git` and compare
   local HEAD with origin/master. Fast-forward only after preserving any local
   changes. Stop and explain divergence/conflicts instead of overwriting them.
4. From that exact updated project run the existing `flutter pub get`. Do not
   upgrade Flutter, package versions, CocoaPods or Ruby as a routine fix.
5. Before repeating pod installation, inspect:
   - Whether `ios/Podfile.lock` and `ios/Pods/Manifest.lock` exist and match.
   - Xcode's actual open workspace path. It must be this project's
     `ios/Runner.xcworkspace`, not Runner.xcodeproj or another clone's workspace.
   - Debug build settings: SRCROOT, PROJECT_DIR, PODS_ROOT,
     PODS_PODFILE_DIR_PATH and FLUTTER_APPLICATION_PATH. All must refer to the
     same clone. Inspect the full failing Check Pods Manifest.lock log if needed.
   - Flutter/Debug.xcconfig and the generated Pods debug configuration. Keep the
     Flutter base configuration; do not replace it blindly with a Pods config.
6. If Pods are missing or out of sync in this verified clone, use the Mac's
   existing CocoaPods installation once, targeting the explicit directory:

   ```bash
   pod install --project-directory=/Users/apple/Documents/pipe_and_wire_clean/ios
   ```

   Use that path only after confirming step 1. Recompare both locks afterward.
   If they match but Xcode still reports a mismatch, investigate the actual build
   settings/log paths rather than repeating installation. Never copy one lock
   over the other merely to silence the build phase.
7. Open the verified absolute `ios/Runner.xcworkspace`. Android Studio can be
   closed after saving and handing off the path/diagnosis; it is not required to
   stay open for Xcode to build these same Flutter project files. Select Runner
   and the connected iPhone, then perform a fresh Run/install. Preserve app data.
8. Run RunnerTests on the Mac as supported by the selected test destination.
   They cover PW declarations, coordinated reads, original-file preservation,
   invalid/oversized input and outgoing item providers. Report actual build/test
   outcomes separately from the physical phone checks below.

### PW acceptance — record each result separately

- Send a newly exported Box Layout `.pw` Android → iPhone through Gmail. Confirm
  actual attachment delivery, Files save, Files tap/Open With and mail Open in /
  Share handoff. Repeat with the iPhone app closed and already running. Reopening
  the layout must preserve the saved sizes, spacing, width and custom positions.
- Repeat with a Rack project and verify name, pipes and saved bend stages.
- Test iPhone → Android sharing/opening too. Keep in-app PW → Open as a separate
  fallback test; success there does not prove external tap-to-open registration.
- Once the Motorola has working messaging service, try sharing an actual `.pw`
  attachment through Messages in both directions. Record whether Messages is an
  offered target, accepts the attachment, delivers it and preserves the file.
  Transport acceptance and the receiving app opening are different results.
- Job Board currently uses the regular file share sheet. Saved roster numbers
  are references, not automatic message recipients. A number-prefilled Send by
  text feature is not implemented in this checkpoint; first verify `.pw` transport.

Do not mark sharing solved from a build alone. Older dated instructions below
are historical; this verified-path/lock workflow supersedes their generic sequence.

## iPhone Open With follow-up after the first rebuild

Jeremy's Files screenshot identifies `box-layout 2.pw` (733 bytes) as Pipe & Wire
Project and shows the PW document icon, but Always Open With offers only Fieldwire.
Type recognition is confirmed; app handler selection still fails.

The follow-up enables LSSupportsOpeningDocumentsInPlace and reads external URLs
through NSFileCoordinator while security-scoped access is held. The reader only
takes a bounded UTF-8 snapshot; it never writes to the original file. Flutter's
existing validation and Open as new layout confirmation still apply.

This is a targeted candidate fix, not confirmed iPhone acceptance. Rebuild/install
Runner.xcworkspace without uninstalling. Check Files → Get Info → Always Open With
and a direct tap, then Gmail attachment handoff, with the app closed and running.
Run RunnerTests on the Mac for installed UTI/handler settings, coordinated reads,
original-file preservation, oversized/invalid UTF-8 rejection and outgoing providers.
Windows XML/whitespace validation does not compile or run these native tests.

No Podfile, dependency or CocoaPods tool upgrade is needed for this follow-up.

Latest Android review: group dragging and Done selecting were accepted; the
expanded drawing now keeps only a dotted centerline/C-L marker, without ruler
ticks or numbers. The add-pipe marker has a complete circle and plus; the info
menu has simplified measurement/edit instructions. Android email attachment
opening and system-picker Back cancellation are confirmed. Cross-phone file
tests wait for this updated iPhone build. Older dated notes below are history.

## December 2 device report — rebuild still required

December 3 checkpoint additions: expanded Box ruler, same-row group selection,
and fixed-endpoint Distribute Between previews (equal gaps / equal centers,
Apply/Cancel and one Undo). Android build and 53 editor checks pass; physical
review of these additions remains. PW Open uses Android Back / iOS Cancel to
dismiss the native picker; the shared menu now explains that exit. Ten file-flow
checks cover cancel/retry and preservation of existing work. No extra browsing
confirmation screen was added.

Later Android walkthrough: an actual older Gmail attachment successfully opened
Pipe & Wire and imported the shared Box Layout. Fresh self-email delivery was
uncertain. The subsequent Box width-loop / normal shared-file Home fixes are in
local source and the updated Android build; include both in the next iPhone build.

Jeremy confirmed the iPhone is still on the November 29 build. Android → Gmail
→ Gmail delivered a Box Layout attachment, but the older iPhone previews its data;
Gmail → Yahoo delivery still failed. Neither the newer iOS file registration nor
the revised attachment provider has been device-tested yet. Box Layout and Rack
Builder both call AppShare.file / native shareFile; both Flutter export/import
regressions pass. Do not mark mail delivery or tap-to-open accepted until the full
rebuild below is installed and both document kinds pass the physical mail tests.

Also check Box Layout Done saves without clearing, spacing cancel X avoids the
extra row, and To the Rack → Back to Box Layout returns to the same results.
Normal-screen PW/PDF actions must retain normal system-bar mode when returning;
expanded-view sharing/printing should return to its full-screen view. Windows
regression checks cover both sharing entry points and preserve the same row data.

## December 1 PW attachment follow-up — not yet committed

The local source now offers each iOS export as one named file attachment with
both the PW document type and a generic data representation for mail extensions.
PW conforms to data/content instead of JSON, so it is registered as a project
document rather than a generic code preview. File URL reception remains in the
AppDelegate; Flutter retries queued delivery on resume and after concurrent
incoming notifications. Existing import validation/confirmation remains.

Windows: 23 file/import/share regression tests passed, including a notification
race. The new RunnerTests exercise iOS UTI registration and loading the attachment
through both representations; they have NOT run on Windows. On the Mac, build
the updated Runner workspace and run Product → Test before physical acceptance.

After the next commit/sync, fully rebuild and install. Do not uninstall or clear
app data merely to test registration. Send a newly exported Box Layout and Rack
file through Gmail and Yahoo separately; verify the actual received attachment
and import its measurements. Test Files → tap and mail → Open in / Share → Pipe
& Wire with the app terminated and already running. Opening from mail must not
require Save to Files first when the mail app supports the Open in handoff.
Some mail apps choose a preview on tap; that behavior belongs to the mail app.
The intended fallback is Share → Pipe & Wire, with manual Save / PW Open retained.

Attachment delivery and tap-to-open are still pending real iPhone confirmation;
these source changes are not a confirmed fix for Gmail/Yahoo delivery.

This checkpoint is for the next full iPhone build and tomorrow's device review.
It includes the PW sharing/import changes, launcher icons, menu/Power Hub and
calculator layout fixes, neutral guidance, work lists and private website source.
It is a testing checkpoint, not a public-release certification.

## Update the Mac safely

In the existing project, check git status and branch first. Preserve any Mac
changes or divergent commits; do not reset, clean or force-pull. The intended
upstream remains origin/master at jeremystevens33-ship-it/pipe_and_wire_clean.
When the Mac is clean and can fast-forward:

```bash
git pull --ff-only origin master
flutter pub get
flutter devices
```

Keep the Mac's working CocoaPods installation, Podfile and Podfile.lock. Use
that installation if pod resolution is needed; no blanket toolchain upgrade.
BUILD_COMPATIBILITY.md records the sensors_plus 7.1.1 / iOS 15 baseline.

Perform a full build/run on the connected iPhone using Xcode, Android Studio,
or flutter run with its actual device ID. Hot reload cannot apply AppDelegate,
Info.plist, document-icon or launcher-icon changes. Windows cannot compile or
verify the native iPhone code, signing or system document association.

## Tomorrow's short device check

1. Check the PW launcher icon (neutral black iPhone tile with a faint silver
   outer border), main-menu logo/Home return and bottom safe-area clearance.
2. Save/name a Rack project, close/reopen it, share its .pw file from the iPhone
   to Android, and compare geometry/measurements. Saved names should be reused;
   Rack and Box Layout export names no longer carry random ID suffixes.
3. Try a Box Layout .pw file from Files/email with the app closed and already
   running. Native iOS tap-to-open routing and a PW document badge are prepared
   in this checkpoint. Verify import confirmation/cancel; in-app PW Open remains
   available. Android Open with is implemented and was verified December 2 on
   the Moto with cold VIEW / warm SEND fixtures reaching Box Layout confirmation.
   Real received attachments and cross-phone mail delivery still need acceptance.
4. Review Power Hub, Feet–Inch–Fraction's accepted display-first layout, Box
   Layout's original arrow/measurement legend and Pipe/Box Fill's visual spacing
   and revised neutral guidance. Triangle and Load Calculator keep their layouts.
5. Check iPhone PDF preview/share/printing and remaining microphone/sensor
   permissions when practical. These are separate from editable PW exchange.

Android → iPhone Box Layout transfer through Gmail/Yahoo and in-app import was
already phone-confirmed on the older iPhone build. The reverse sharing failures
in Yahoo/Gmail still need this rebuilt iPhone test; the native cache-lifetime
changes are hardening, not a previously confirmed fix.

## Windows verification

- 99 focused Flutter tests passed for menu/navigation, Power Hub/math, Box Layout,
  Rack naming/save/share, incoming-file routing, neutrals, keyboards and tips.
- 51 standalone motor calculation/rejection checks passed.
- 20 private-site authorization checks passed.
- App-source analysis: zero errors, 102 existing warnings, 417 style notices.
- Android native resources and full debug APK built successfully; the update was
  installed over the existing Moto app. Launcher PNG dimensions, adaptive safe
  areas and all 15 opaque iOS AppIcon sizes were validated.
- The earlier November 28 whole-suite run had 816 passed and 36 failed. That
  full suite has not been rerun or declared resolved by these focused checks;
  individual triage remains in RELEASE_WORK.md before public release.

The website is already privately deployed at https://pipeandwireapp.com.
Username is pipeandwire; use the password Jeremy set directly in Cloudflare.
The password is not in this repository. Source is website/site; store links,
email signup and media intake remain planned work in Website / YouTube.

Source, native resources, icon-generation scripts, tests and website source are
included. Generated build/website ZIP files, output/ and recording/ stay local.
Current lists: CURRENT_FINISH_LIST.md, COMPLETED_WORK.md and RELEASE_WORK.md.
