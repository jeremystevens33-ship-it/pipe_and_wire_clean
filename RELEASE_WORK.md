# Pipe & Wire — Release Work

Updated December 5, 2026.

## December 5 checkpoint and rebuild

Jeremy authorized committing/pushing the December 4–5 work for a full current
iPhone rebuild and PW sharing verification. Use the December 5 section at the
top of MAC_IPHONE_HANDOFF.md: Gemini must verify the canonical project/workspace
and actual Pods lock/build paths before retrying installation. Android Studio
can then close while Xcode builds. Preserve Mac stashes and installed app data.
The previous iOS opening candidate is already in c221b1a; its native/device
acceptance remains open. Messaging attachment transport will be checked after
Motorola service is active. Job Board phone numbers do not prefill recipients yet.

Checkpoint validation on Windows: 298 changed-screen, bender, Box/Rack and PW
file/save/share/coordinator tests passed. The final December 5 Android debug build
succeeded. iOS Info.plist XML parsing and whitespace checks pass; Windows cannot
compile Runner or execute RunnerTests. Mac build/install and actual phone sharing
remain separate required acceptance, not implied by these automated results.

## December 4 review — supersedes older visual-check reminders

- [x] Jeremy confirmed iPhone visual fit for the main menu/dropdowns/large logo,
  Kick 90 initial screen, Triangle, Box Layout/tips, Feet - Inch - Fraction,
  Pipe + Box Fill, Load Calculator, Radius / Arc Finder, Job Board and Code's
  general layout. Create / Edit Custom Bender is now visible in Change Bender.
  No repeat broad visual pass on these screens without a concrete new defect.
- [ ] Specific visual work remains: Angle Finder and Digital Reference Hub bottom
  frame safe areas; Power Hub Ohm's Law/AC Lab fit and compact Show Work placement;
  Code card width. Details and help/video tasks are in CURRENT_FINISH_LIST.md.
- [ ] Today's local portrait-restore, expanded Box width-recenter and equal-height
  results-card fixes need a later updated device build. They are not validated
  by today's review of the installed build.
- [ ] iPhone external PW opening remains unresolved. The coordinated in-place
  candidate fix c221b1a was pushed, but the subsequent Xcode build hit the recurring
  CocoaPods sandbox/lock mismatch. Its installed-device status is unconfirmed.
  Next Mac session: use Jeremy's preferred Android Studio project, verify the exact
  source/build paths and pod/lock differences before another install/build attempt.
  Preserve the Mac stashes; avoid repeating unverified folder/pod instructions.

## Earlier records and remaining release checks

December 3 rebuilt iPhone report: after Xcode pull, flutter pub get and pod install,
the app built and ran. Android Gmail → another Gmail account delivered the Box
Layout attachment to iPhone. Gmail allowed saving, but the saved Files item did
not open on tap and Open With did not list Pipe & Wire. iOS file association is
still failing on the rebuilt phone, not only the November 29 build. Source declares
the custom PW UTI and document handler; actual installed registration and the saved
attachment's complete filename/type still need inspection. Android opening works.

Photo follow-up: `box-layout 2.pw`, 733 bytes, displays Pipe & Wire Project and
our PW icon. Always Open With lists only Fieldwire. Type recognition is confirmed;
handler selection remains broken. A candidate fix enables opening documents in
place and coordinates bounded snapshot reads without changing the original. Native
RunnerTests and a new iPhone build/device check remain required; do not mark fixed.

December 3 phone report: Jeremy confirmed an emailed Box Layout PW attachment
was received and opened Pipe & Wire directly on Android. Do not repeat that
Android test as though it failed. Cross-phone acceptance is deferred until the
updated iPhone build is installed. Rack file exchange remains a separate check.
The reported Open-file screen is Android's system document picker; this phone
uses gesture navigation, so Back is an inward swipe from a side edge rather
than an app-owned Cancel button. Jeremy subsequently confirmed a right-edge
swipe returned to Box Layout and accepted moving on. One earlier attempt was
reported to close the app; its cause was not established. Revisit only if it recurs.

[Pending by tool](CURRENT_FINISH_LIST.md) · [Completed](COMPLETED_WORK.md)

This list is logistics and cross-device acceptance. It does not replace the
pending improvements you may still choose before release. No transfer or
publishing action is authorized just by appearing here.

November 29 checkpoint: updated source/native resources are ready for a full Mac
and iPhone rebuild. The older iPhone build has been tested; the new native share,
document-opening and launcher-icon changes still need iPhone verification.
Android → iPhone Box Layout import is confirmed. iPhone → Android sharing remains
the main cross-device check. Use MAC_IPHONE_HANDOFF.md for the short sequence.

## 1. Git → Mac → iPhone

- [ ] **December 1 — confirm reviewed build:** Jeremy has rebuilt and tested on
  iPhone at work. Verify Mac/iPhone source is checkpoint f9e84b2 before comparing
  Rack Builder with Android; the matching inputs still need to be recorded.



- [ ] **November 29 calculator appearance:** after syncing, verify the
  Feet–Inch–Fraction frame closes around tips above the home indicator, the
  updated measurement-first tips, Pipe/Box Fill visuals without slight clipping,
  and wider naming-keyboard keys. The older neutral-type prompt Jeremy reported
  is absent from current source; confirm the counted/not-counted wording and
  conservative new-neutral default on the rebuilt phone.



- [ ] **Rack file sharing follow-up (November 29):** sync/rebuild the local
  naming and share fixes. Saved/reopened racks reuse their name on Share;
  exported filenames no longer have a random ID suffix. Save is labeled
  **Save in app** (private Rack Files library); Share → Save to Files chooses
  an iPhone/iCloud folder. Native iOS exports now use separate cache folders
  and remain available after the share sheet closes, with week-old exports
  pruned on later sharing. This hardening is not a confirmed Yahoo fix.
  Check Xcode compilation, then direct Yahoo sharing versus Save to Files
  followed by attaching from Yahoo. Regular Yahoo mail already sent successfully
  on Jeremy's phone; real mail attachment delivery/reopening remain unconfirmed.
  Follow-up: the older iPhone build also rejected the `.pw` attachment in Gmail
  with “can't be sent as an attachment.” Treat attachment sharing as an open
  release bug, not a Yahoo-only issue. Updated native handoff is not installed
  on that phone yet. Sync and fully rebuild in Xcode before the next comparison;
  hot reload cannot apply AppDelegate changes. Gmail's published blocked-extension
  list does not list `.pw`; the exact rejection cause remains unconfirmed.
  December 2: Jeremy confirmed the iPhone is still on Nov 29. Gmail → Gmail
  delivered the Box Layout file but previews data on that build; Gmail → Yahoo
  remains unverified/failing. Test Box Layout and Rack files independently after
  rebuilding. Also check Done saves without clearing, the inline spacing cancel X,
  and To the Rack → Back to Box Layout preserves the original layout.
  Android Open with registration and cold/warm fixture imports were built,
  installed and verified on the Moto December 2. Retry the actual downloaded
  attachment and Gmail → Yahoo delivery on this build; iPhone still needs rebuilding.
  Jeremy subsequently confirmed Gmail → Open with Pipe & Wire → Open shared Box
  Layout → Open as new layout succeeded on Android with an older attachment.
  Fresh self-email delivery remained uncertain; keep delivery separate from opening.
  Updated build also fixes saved Box width confirmation and restores the regular
  Home header for PW-opened Box Layout results; verify those in the next walkthrough.

- [x] **Main menu iPhone visual check (December 4):** Jeremy confirmed the menu,
  dropdown behavior and larger logo look good. External-link destinations and
  Upload are separate work; Upload remains a placeholder.


- [ ] **Power Hub final device smoke check:** Home returns to the main menu;
  submenu taps have no red flash; AC choices are equally sized. Verify input
  swapping, Show Work and Motor guidance on the synced build. Android basic
  calculation results and the revised three-phase layout were already reviewed.
  November 29 short-phone follow-up: check the logo below Code with sections
  closed/open and after returning Home, bottom tips border above the iPhone
  home indicator, and first-opening answer/Show Work visibility. Local layout
  changes are not installed on the older iPhone build yet.

- [ ] Prepare the next checkpoint for the local neutral/Code clarification;
  initial checkpoint 2474c4d is already pushed. Include
  required untracked source/tests/assets, native files and dependency locks;
  separate generated output/recordings. Preserve unrelated local work.


- [ ] Transfer the reviewed checkpoint to the Mac. Preserve its working
  CocoaPods setup; use BUILD_COMPATIBILITY.md's October 15 migration baseline.


- [ ] Perform a full current iPhone build and install. Hot reload does not
  validate native sharing, sensors or permission changes.

## 2. Current-build device checks

- [ ] **December 2 Box Layout spacing:** verify Clear gap / Center-to-center entry
  before results, tap Space to switch entry mode, hold Space from results, confirm
  a displayed value or a new fractional value, and Cancel edit. Confirm results
  return and MR retains center pitch. Six targeted workflow tests passed locally.


- [ ] **December 1 Box Layout:** confirm the full tips border above the home
  indicator, step preview/expansion, and original measurement legend/arrows.
  In expanded Box View, tap mixed conduit sizes and cycle From references;
  selected pipe/size/depth text and the P-number side dimension should agree
  with that pipe's bottom mark. Widget/file/PDF regressions passed locally.


- [ ] Short Android/iPhone walkthrough: key screens, normal/larger text,
  keyboard/safe areas, app name and home links. Record any specific failures.


- [ ] Verify iPhone microphone/speech and Angle Finder/Level permissions/readings.


- [ ] Cold-restart/reopen saved Pipe/Box Fill work, a Rack project, a Load
  Calculator panel and Box Layout memory on current builds.

## 3. PW files, PDF and printing

- [ ] **December 1 attachment hardening — full Xcode build required:** iOS exports
  now use a named NSItemProvider file representation with a generic-file fallback;
  PW type registration uses data/content instead of JSON. Incoming-file handling
  retries a concurrent delivery and checks the native queue on resume. All 23
  focused Flutter import/export/share tests passed. New RunnerTests cover native
  UTI registration and file loading, but await Mac execution. Follow the December 1
  section in MAC_IPHONE_HANDOFF.md; actual Gmail/Yahoo delivery remains unconfirmed.


- [ ] **December 1 — Box Layout iPhone sharing remains inconsistent:** Jeremy
  could not attach a PW file directly through Gmail from the app. Yahoo sending
  worked, but tapping the received attachment showed raw file contents rather
  than opening Pipe & Wire. Retest direct app→Gmail and app→Yahoo, Save to Files,
  in-app PW Open, Files tap-to-open and mail Share/Open-in separately, with cold
  and running app states. Verify document registration/MIME/file URL handoff on
  the actual rebuilt iPhone; preserve the working manual-import fallback. Do not
  mark native sharing or tap-to-open solved from the earlier implementation/tests.



- [x] **Box Layout: Android → iPhone (November 29, Jeremy confirmed).** Newer
  Android build shared a `.pw` attachment through Gmail to Yahoo on the older
  iPhone build. Saved it to Files, then imported through Box Layout → PW →
  Open .pw file → Open as new layout. Layout appeared successfully; phone UI
  looked different but contents were visible. This confirms that one path,
  not Rack/other tool transfers or the reverse iPhone sending direction.

- [ ] Exchange editable .pw files Android ↔ iPhone for Pipe/Box Fill, Rack
  Builder and Box Layout. Check circuits, splices, shared neutrals and geometry.


- [ ] Exchange Job Board/update/report files on two phones. Check repeat import,
  restore and preservation of worker/material information.


- [ ] **iPhone PW document integration — full rebuild/device verification:**
  native document declarations, a PW page badge, queued file-URL reception and
  Flutter import routing are implemented locally. Test a newly exported file
  from Files and email with the app closed and already running. Confirm type/
  icon recognition, import cancellation, Box Layout and Rack opening, and the
  existing Pipe/Box Fill and Job Board confirmations. Native Xcode compilation
  and system behavior are not verified from Windows. Include the PNG resource,
  Xcode project, Info.plist, AppDelegate and new Dart source/tests in the next
  checkpoint. In-app Open .pw file remains available as a fallback.


- [x] Android external opening is implemented and Jeremy confirmed an emailed
  Box Layout attachment opens Pipe & Wire and imports. Other document kinds and
  reverse iPhone sharing remain separate checks.


- [x] **Box Layout current iPhone appearance (December 4):** Jeremy confirmed
  layout/tips fit and clearer help wording. Equal-height results cards and width
  recentering are newer local changes and await their own updated-device review.


- [ ] Check actual phone PDF share sheets, preview and printing, especially
  iPhone. Existing Android Box Layout physical printing was already confirmed.

## 4. Website, identity and feedback

- [ ] **Website phone acceptance:** actual draft is privately deployed at
  https://pipeandwireapp.com with the repaired large logo. Domain is Active with
  SSL, encrypted site password and Fail closed protection. Page/CSS/logo requests
  require sign-in on both live addresses. Confirm the full page looks right on
  the phone using WEB; Jeremy already confirmed the initial protected site works.
  Working source: website/site; Desktop originals are preserved.


- [ ] **Website / YouTube launch readiness:** email signup/delivery, app and web
  photo/video submissions, contributor review/credit, real store links and
  walkthrough videos are recorded in CURRENT_FINISH_LIST.md under Website /
  YouTube. Choose what belongs in the first release; do not mark placeholders
  complete. No Zero Trust subscription or additional billing was activated.

- [ ] **Launcher icon phone acceptance:** PW circular badge has a simplified
  silver rim and updated Android legacy/round/adaptive icons plus all 15 iOS
  AppIcon sizes. Android resources compile successfully; PNG dimensions,
  adaptive safe areas and opaque iOS assets checked. Source is
  assets/branding/pw_launcher_badge_v1.png; regenerate with
  scripts/generate_launcher_icons.ps1. Judge the home-screen icon on Android
  and after the next iPhone rebuild. Full Android debug build and update install
  succeeded on the connected Moto; no uninstall/data reset was used. Visual
  acceptance is still Jeremy's check. Hot reload does not update launcher icons.
  iPhone tile follow-up: neutral black outside the circular badge, with a very
  thin muted silver rounded border. All 15 opaque iOS sizes regenerated and
  verified; this refinement still needs the next Xcode build.

## 5. Invited beta → public release

- [ ] Triage the November 28 whole-suite result: 816 passed, 36 failed, as
  recorded in MAC_IPHONE_HANDOFF.md. Separate outdated UI expectations from
  actual calculation/workflow defects; focused passing tests do not close this.


- [ ] Review outstanding tool decisions and calculation/reference checks;
  identify actual beta blockers and record anything deliberately postponed.


- [ ] Make the final test/build checkpoint; verify app IDs, version/build
  numbers, signing and privacy/store information. pubspec is currently 1.0.0+1.


- [ ] Prepare invited Android/iPhone testing and concise tester instructions.
  Verify current store/account requirements when performing distribution setup.


- [ ] After beta feedback, decide public-release readiness and prepare release
  notes. No store submission, commit or push has been performed by this list edit.
