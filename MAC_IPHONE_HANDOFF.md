# Mac / iPhone checkpoint

## December 8 — next device build

Use `origin/codex/phone-sync` for the next iPhone build. Its base `a0ce1fb`
combines the Windows checkpoint with the Mac iPhone sharing and Quick Look
commit `8dd8f98`. Fetch and verify the branch in the Mac checkout before
building. Preserve any local edits and use a clean checkout if needed.

Run `flutter pub get`, then `pod install` in `ios`. Open
`ios/Runner.xcworkspace` in Xcode and install the signed Release build over the
existing Pipe & Wire app. Verify launch and saved projects. The main device
checks are the Box Layout Strut sheet bottom border, width of the Space screen
and Pipe 1 Panel keypad, and the expanded Box Layout dimension ticks.

## December 7 — Android attachment opening and Mac source sync

Jeremy rejected treating Downloads as the solution and wants the previously
working behavior back, without new features. The earlier crew-message/profile
additions and Android launch candidate remain rolled back and backed up.

Verified by direct source comparison: Android onCreate/onNewIntent/receivePwFile,
MainActivity file intent filters and singleTop launch mode match checkpoint
8aa81ba. Remaining Android differences concern outgoing Messages compatibility,
which enabled the already-confirmed Android → iPhone delivery. Do not remove
that working transport blindly. No separate older APK was found; the two debug
APK locations both contain the latest December 7 build.

The actual chooser intent observed on Motorola for the older attachment was
text/plain through Google Messages' ProxyProvider, with a .txt URI. Separately,
the newly saved Job Update is valid PW JSON with application/octet-stream MIME.
Jeremy previously opened PW attachments with a single tap even when Messages
showed Unsupported file. The .txt/text/plain handoff explains why Pipe & Wire
was absent from the observed chooser. The reason for that handoff is still open.

Keep the Mac source sync as a separate task. Its unmerged code could affect a
new file sent from an updated iPhone, while the older Motorola attachment can
be investigated independently. If the exact previously working message is
available, its current tap behavior is the next useful comparison.

## December 7 — Messages preview/share flow confirmed and accepted

Jeremy reports that the updated Mac build now opens the received PW attachment
with a single tap, showing the bottom share arrow and Pipe & Wire as an opening
option. He considers that flow sufficient and wants to stop further convenience
polish. He then completed a fresh Android export → Messages delivery → iPhone
attachment tap → share arrow → Pipe & Wire → editable layout test and confirmed
it worked. The phone check is closed. Do not repeat the debugging walkthrough
or pursue additional opening-flow polish without a newly reported failure.

The December 6 failure/diagnostic instructions below are historical context.
The latest Mac code/diff/commit has not been received on Windows; preserve the
Mac changes and obtain them before merging across machines.

## December 6 — Mac sharing fix reported in photos

Jeremy supplied `IMG_20261206_141403529_HDR.jpg` and
`IMG_20261206_141410740_HDR.jpg`, showing Mac Codex's read-only report. Treat
this as evidence of the local Mac change, not a complete patch to apply here.

- Base is still `8aa81ba`; the Mac edits were not committed or pushed.
- PW sharing changed from `UIActivityItemsConfiguration` with a custom
  `NSItemProvider` advertising the PW type and `public.data` to a single real,
  named file URL in `UIActivityViewController(activityItems: [item],
  applicationActivities: nil)`. The UTF-8 data is written atomically into the
  existing unique cache folder. Retention was already present. Which provider
  detail caused failure was not isolated.
- iOS PDF sharing now uses that same single-file native route. Reported affected
  files include `ios/Runner/AppDelegate.swift`, `lib/app_share.dart`,
  `lib/pw_pdf_preview.dart`, and `ios/RunnerTests/RunnerTests.swift` (retired
  provider test removed). Incoming PW registration/opening were unchanged.
- CocoaPods was a separate Mac fix: a stray character before the Pods include
  in `ios/Flutter/Debug.xcconfig` was removed; the lockfiles already matched.
  The local Podfile.lock difference predated that fix. The Windows include is
  currently syntactically normal; do not invent a CocoaPods change here.
- Signed Release installed/launched. Jeremy confirmed direct app → iPhone
  Messages → Motorola PW delivery and one-tap import. The conversation list
  could say Unsupported file. Direct PDF and Motorola → iPhone delivery were
  still unconfirmed in the report.

Obtain the full Mac diff/commit before the next cross-machine merge. The photos
do not include enough PDF/native code to transplant all changes safely.

Android already sends a real FileProvider URI. The connected Motorola query
returned no SEND handler for PW/custom JSON/generic binary types, but did return
Google Messages for `text/plain`. The Windows candidate retains ordinary PW
sharing and adds a default-Messages initial intent for the same named UTF-8
file, with a URI-specific text type. Both intent and provider agree; `.pw`
filename/contents are preserved. This requires a real attachment/delivery test;
matching an intent filter alone does not prove the app will transmit the file.

Physical follow-up: Jeremy confirmed Android Messages accepts the named PW,
delivers `box-layout.pw` to iPhone, and saving to Files enables immediate direct
Pipe & Wire opening. Direct tapping in Messages does not open the app.

Latest receiving-iPhone evidence: the Messages share sheet identifies
`box-layout.pw` as **Pipe & Wire Project, 430 bytes**, with its document icon,
and lists Pipe & Wire in the app row. Jeremy tapped that app entry; it appears
to try opening but stays in Messages with no visible error. Do not ask again
whether the icon is available or whether the app comes forward. Registration
is recognized in this sheet; a missing association is not an established cause.

### Next Mac check: trace the incoming Messages handoff

Preserve the local outgoing single-file URL/PDF changes and the working Files
opening path. Run against the existing iPhone app without uninstalling it.
Reproduce the same received attachment's Share → Pipe & Wire action, then the
working Files → tap action for comparison, with the app running and closed.

- Break/log at `application(_:open:options:)` and `receiveDocument`. Establish
  first whether Messages delivers a callback at all. Record source application,
  URL scheme, actual extension, open-in-place option and return value; avoid
  logging document contents or private full paths.
- Current Windows source rejects non-file URLs/non-`.pw` extensions, and catches
  coordinated-read failures with only `return false`. Inspect the actual error
  domain/code and callback URL before changing acceptance rules. The Mac source
  must be checked because its full current diff is not available here.
- If the native read succeeds, trace queue insertion, `incomingFileAvailable`,
  `takeIncomingFile`, and the Dart coordinator. If no callback arrives, inspect
  the installed build's document/lifecycle configuration before editing imports.
- Fix the observed failing step and verify Messages opens the editable layout;
  recheck Files opening and outgoing iPhone sharing. Do not broaden generic text
  ownership or change the working Android transport based on this symptom alone.

No receiving-type/native patch has been applied on Windows. Windows cannot
observe this iPhone callback or compile/verify the Mac's native changes.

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
