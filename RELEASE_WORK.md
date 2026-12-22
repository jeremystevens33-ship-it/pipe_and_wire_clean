# Pipe & Wire — Release Work

Updated December 21, 2026.

## Current release checklist

### Phone review

This section supersedes older device-review queues in CURRENT_FINISH_LIST.md and the history below.

1. [x] **Job Materials** — Jeremy accepted the main catalog, final material request workflow and line-spaced parentheses text export after phone testing. Catalog and material entry checks passed in the full suite.
2. [x] **Fraction Calculator** — Jeremy verified on iPhone that history fits, the entire Recall row expands, and Recall answer brings the result back to the display. Previous Motorola history check passed.
3. [x] **Job Board saving** — New job and Open jobs controls plus named saving; each job retains its own tasks, crew, inventory, reports and pending changes. Jeremy confirmed saving, reopening and switching between jobs on both phones. Widened Save Job Board dialog passes the narrow-screen geometry test; Jeremy accepted the revised naming keypad appearance on iPhone.
4. [x] **Material sharing** — Jeremy accepted the line-spaced parentheses text format and sent the PDF. Jeremy confirmed the revised PDF transferred and opened from iPhone to Motorola.
5. [x] **Box Layout** — landscape PDF and editable PW export transferred from iPhone to Motorola. Jeremy accepted the rendered refined PDF with shaded strut, side dimensions and an example crosshair.
6. [x] **iPhone layout** — Pipe & Box Fill tips/control spacing accepted on iPhone. Offset, Custom Bender and Power Hub keypad clearance passed on iPhone. Jeremy approved the revised Ohm's Law panel and confirmed no top/bottom overflow on iPhone (40 focused tests passed, including DC/AC single/three-phase fit). Home logo stays fixed when menus open (confirmed on iPhone).
7. [x] **Field and saved work** — Jeremy confirmed the 1-inch Ideal iron Kick 90 worked after selecting the correct bender and gain. Saved rack continuation and expanded view passed on both phones. Rack naming keypad widened and tested. Saved Load Calculator circuit and full-precision results passed six automated tests. Rack support and stock checks covered by the full suite.
8. [x] **Job Board sharing** — Jeremy verified successive Office Renovation Updates 3 and 4 on iPhone without restarting the app, worker assignments, numbered crew reports, task completion and material requests returning to Motorola, and explicit Apply Changes. Motorola opened both recent attachments directly from Messages. Earlier Messages download-only behavior was intermittent. Jeremy accepted the final Sharing & Files layout on Motorola, with matching rows and Send Update.

#### Two-phone Job Board walkthrough

- Foreman (Motorola): use Jeremy's Office Renovation demo board with assigned tasks. Open Sharing & Files → Send Update and send through Messages or Files.
- Worker (iPhone): open the received file under Sharing & Files → Open Pipe & Wire File, preview and replace the demo board. Choose Priscilla with the profile icon; verify My Assignments shows only her tasks. Complete one task and request materials on another. Send Update, review changes, add an optional message, Share PW file, then mark shared only after sending.
- Foreman: open the returned report, Save report, then Received Reports → Apply Changes. Verify the task completion and exact material quantity. Inventory stays unchanged. Send a separate message-only report to confirm it does not require Apply Changes.

### Release preparation

9. [x] Full Flutter suite — 1,226 passed, zero failures after the rigid-conduit allowance rollout. Final focused rerun after the stock-length guard: 83 passed. Offset and Kick 90 controls visually accepted by Jeremy; further bend checks were delegated to automated testing.
10. [x] **Reference-source review** — recorded targeted 2023 NEC comparisons complete: branch/feeder sizing, shared-neutral demand and derating, grounding/bonding and electrode connections, motor protection and major disconnect requirements. Table C.9 displayed RMC values match an NFPA-authorized 2023 reproduction. Reference corrections and exact source sections are documented in CODE_CONTENT_TODO.md.
11. [ ] **Beta distribution** — confirm permanent store app identifiers and version/build (currently 1.0.0+1). Android release currently uses debug signing; establish the production upload key and signed AAB. On Mac, verify distribution signing for Runner and PWImport with the shared App Group and create the TestFlight build. Complete privacy/store information and concise tester instructions.
12. [ ] **Public launch** — confirm the protected website, privacy/support links and real store links; finish website signup and store links. Prepare at least three Pipe & Wire videos for the website and YouTube, including “More coming soon.”

#### iPhone Messages share-extension trial (`codex/ios-share-import`)

- The trial adds a Pipe & Wire share-sheet target and an on-device import inbox. It accepts the `.pw` document type and the plain-text transport used by Motorola Messages, validates the payload, then queues it for the existing in-app import preview. Return to Pipe & Wire after tapping Done in the extension.
- Mac checkpoint: open `ios/Runner.xcworkspace`, check that Runner and PWImport use the same signing team, and verify App Groups is enabled for both with `group.com.example.pipeandwireclean.imports`. Xcode may need to register the group and regenerate the provisioning profiles. If the team cannot support App Groups, use the existing `codex/phone-sync` build for the phone walkthrough.
- On iPhone, share a received `.pw` attachment from Messages, select Pipe & Wire (check More if needed), return to the app, and confirm the job and worker assignment count. Repeat with a worker report. Mac signing and the physical share-sheet test succeeded on the current iPhone build. The existing Files import remains available.

13. [ ] **Update reminders** — Main menu checks Google Play update availability on Android, and compares the App Store published version on iPhone. Both offer Update or Later and open the official store. For the iPhone release build, supply the numeric App Store Connect Apple ID using `--dart-define=PW_APP_STORE_ID=<id>`. Test after the listings exist and a newer store build is available; TestFlight has its own update notifications.

December 20 checkpoint: 51 focused Job Board, materials, voice and sharing tests passed. The iPhone history and home logo checks passed. The catalog includes low-voltage choices, 11.25° prefab elbows and spring/channel nuts. The physical two-phone exchange passed on December 20. Final physical visual checks are limited to the new Ohm panel and naming dialog refinements. Android debug build succeeded with the update-check dependency; Motorola was disconnected during the last install.

December 20 release test checkpoint (`1dd9e66`): 1,191 passed, 22 failed. Remaining failures cluster in Box Design junction metadata, Greenlee 881 warning expectations, Kick/Rack catalog and reset workflows, optional vertical-destination labels, and the obsolete Flutter counter smoke test. Job Board focused tests passed and no Job Board failures appeared in the full suite. All 22 were traced to outdated test expectations: 8 Greenlee 881 stock-length warning checks, 8 removed optional Kick 90 destination cases, 4 bender-selection workflow checks, 1 direct-device junction layout check, and 1 starter counter smoke test. Updated tests exercise the current UI and retain numerical, direction, saved-result, and metadata checks. Full rerun: 1,213 passed, zero failed. No production code changed during this triage. Logs: `.dart_tool/release_1dd9e66_full.log` and `.dart_tool/release_triage_full.log`.

December 21 rigid conduit checkpoint: shared signed 1/16-inch sliders, saved pairs by conduit size, condensed threading warning and green applied button on Offset, Kick 90, Back-to-Back 90s, three- and four-point saddles, single-piece segmented Stub 90, and individual Rack Builder pipes. Rack allowances are supported for single-piece ordinary 90, kick and offset results; fixed-length sticks, vertical/box-transition rack cuts and multi-stick arc-only calculations retain their existing layout workflow. Rack allowances are captured with the selected pipe result and restored through saved PW data. Both Back-to-Back mark methods retain the same tape origin. Jeremy requested automated verification for remaining bend screens before beta.

### Future development

- Contributor photo/video intake is recorded in CURRENT_FINISH_LIST.md under Website / YouTube; the in-app Upload action was removed. Submissions will be handled on the website.

- Verify the applicable Ugly’s edition and pages for concentric 90s.
- Compound 90s with two angles totaling 90°, one tape pull and existing centerline adjustment.
- Back-to-Back photo refresh and other items in [FUTURE.md](FUTURE.md).

## December 16 walkthrough and release checklist

The latest `origin/codex/phone-sync` checkpoint includes the December 17 walkthrough updates and branded PDF exports. The matching Android build is installed on the Motorola. Build this checkpoint on the Mac for iPhone. This checklist supersedes the older walkthrough statuses below. A completed walkthrough can still have a targeted device or field check listed separately.

1. **Done · Digital Reference Hub** — Jeremy accepted the latest chart layout; optional follow-up during field use.
2. **Done · Power Hub Solver walkthrough** — iPhone accepted. Enlarged dials, selection haptics and keypad safe area added; Jeremy confirmed 120 V × 5 A = 600 W, AC Lab controls and Show Work accessible, and Home returns to main menu. Verify revised keypad, dial sizing and haptics on next iPhone build.
3. **Done · Job Board walkthrough** — Material text export cleaned up, unit suffix added, threadless rigid fittings added and Undo timeout corrected. Material list spacing balanced; nuts and screws/bolts options expanded, simplified nut entry, kit option and a four-row scrolling wire gauge picker added. Review the new material entry layout and PDF sharing on both phones.
   - **PDF formatting:** Jeremy selected Option 2, the charcoal/red branded style. Implemented Job Materials PDF preview/sharing (job name, assigned/unassigned groups, clear quantities and specifications) and Box Layout PDF (branded header, dimensioned vector diagram, center-mark tables, paginated detailed views). Quick text sharing uses a flat dated materials list with quantities, material sizes and relevant specifications; job names, assignments and locations are omitted from the message. Quantity separators use fixed-width spacing and long descriptions/specifications use explicit hanging indents; recipient fonts can affect visual alignment. Eleven focused export/preview and pagination tests passed; rendered examples reviewed. Android debug build installed successfully on the Motorola. Jeremy confirmed the material PDF sent through Messages and opened successfully on the first attempt. Refined the portrait PDF to a narrower 6 × 11 inch page, larger type, three columns, inline details and compact continuation headers. The 11-item example fits on one page; all 65 rows in a pagination test are present. Review readability and confirm the reverse sharing direction.
   - **Dec. 17 Job Board test review:** All 57 tests in `job*_test.dart` passed, including the previous 14 failures. Updated outdated controls, field finders, accordion navigation and compact viewport checks. Verified inline keypad Done retains the draft and Cancel discards it, reordering and edge scrolling, daily-note linkage, task creation/completion/reopening and material reuse.
   - **Guidance:** Closing main or nested sections restores context-appropriate tips. Main help now explains Foreman and Worker profiles, My Assignments, Share Job Board, Send Update, and saving and applying received reports. Confirm presentation on the next phone build. The user completed the main Job Board walkthrough; cross-device PDF export remains open.
4. **Done · iPhone checkpoint** — Jeremy confirmed the Pipe Dashboard, Wire Summary, Box View and Box Layout tips/results. Follow up on first-screen Pipe & Box Fill tips spacing and the Offset/custom-bender keypad bottom inset.
5. **Verify · Saved work and Rack Builder Hub** — Check saved rack continuation, supports, degrees and stock totals, and a saved Load Calculator circuit. The new four-pipe 555C kick results matched; revisit the invalid-dimensions warning only if it recurs.
6. **Verify · Kick 90 in the field** — Retry the 1-inch Ideal iron 74-003 case with the matching bender selected and record the result before revisiting the math.
7. **Deferred · Two-phone Job Board exchange** — When resumed, check a known worker update through receipt, save, and explicit Apply Changes; keep direct Messages opening and crew phone shortcuts parked.
8. **Release · Rerun the full suite and triage remaining failures** — Start from the Dec. 8 baseline; the pull-through preview and Saved Circuits test expectations have since been updated.
9. **Release · Prepare signed beta builds** — Verify app IDs, version/build numbers, signing, privacy/store information, and tester instructions before deciding on public release.
10. **Done · Bending walkthroughs** — Kick 90, Back-to-Back 90, Offsets, Saddles, Segmented 90, and Rack Builder’s bend-order and multi-stick review.
11. **Done · Calculator walkthroughs** — Triangle & Shrink, Box Layout, Feet–Inch–Fraction, Pipe & Box Fill/Derate/Voltage Drop, Load Calculator, and Radius Arc Finder; see item 4 for current-build iPhone checks.
12. **Done · Angle Finder and Code UI** — Keep their accepted layouts; include outstanding reference-source checks in release triage.
13. **Later · Website, YouTube and feature backlog** — Keep photo/video uploads, help-video links, the Back-to-Back photo, two bends on one pipe, Quick Regular 90, duct-bank sizing, and bender photo/spec contributions on the list.

<details>
<summary>Walkthrough notes</summary>

- **Digital Reference Hub** — The existing swipe pages remain; tap a row to select it. Color Codes scales as a whole with its original proportions and centered columns. Box Fill uses field names 4S, 4/O and 5S, including their shallow/deep variants; the 5S note identifies 4-11/16-inch square boxes. Common Bending, Pipe O.D. and Decimals frames now fit their contents. The support chart distinguishes ordinary intervals from size-based and installation-dependent allowances. Corrected the 25 A grounding row to #10 Cu / #8 Al. Reference cross-checks: [NFPA 2023 cycle box-fill report](https://docinfofiles.nfpa.org/files/AboutTheCodes/70/70_A2022_NEC_P09_FD_BallotFinal.pdf), [NFPA support report](https://docinfofiles.nfpa.org/files/AboutTheCodes/70/70_A2022_NEC_P08_SD_PCStatements.pdf), [EC&M 2023 metal-conduit guide](https://www.ecmweb.com/national-electrical-code/code-basics/article/21262943/nec-requirements-for-metal-conduits). Jeremy accepted Bending, Pipe O.D. and Breakers/Ground readability; check the latest frame and color-chart refinements on phone.
- **Box Layout** — Jeremy confirmed the iPhone Strut sheet, full-width Clear Gap/Center-to-Center switch, expanded depth/thickness ticks, and the later tips/results layout.
- **Pipe & Box Fill** — Jeremy confirmed the iPhone Pipe Dashboard, Wire Summary and Box View; the first-screen Show Tips still hugged the bottom. Added six logical pixels below the tips and safe-area padding to the Offset, Kick 90, Saddles and standalone bender numeric/naming keypads. Targeted widget tests passed; check the changes on the next iPhone build.
- **Rack Builder warning** — Jeremy could not reproduce the invalid-dimensions warning and accepted moving on. The 2-inch EMT Greenlee 555C example (8-inch kick, 15°, 65-inch leg) matches every reported mark with the same-angle/same-plane layout, hook reference and 2-inch inferred clear spacing. MAX STUB calculates 34 15/16 inches, while the reported input was 34 5/16 inches; the reported marks match the calculated maximum. Revisit only if the discrepancy or warning recurs. Renamed the setup readout 90° Travel and reduced the gap above Continue.
- **Job Board** — The older landscape keyboard note is superseded by the portrait workflow. Android-to-iPhone editable Box Layout import was previously accepted. Direct Messages attachment opening on Motorola remains unresolved. A saved Crew Report only establishes receipt until a known change is applied.
- **Full suite** — Dec. 8 logged 1,111 passes and 34 failures on `e8bb62e`. Reassess remaining failures on the release checkpoint, including stale test labels, Greenlee 881 warning expectations, and the 245-inch rise support-count expectation. The accepted multi-stick cut workflow and the support-count expectation are separate checks.
- **Reference and launch** — Keep recorded source checks such as Table C.9 in triage. Decide which website items are needed for launch, including privacy/store links and any public signup or upload promises. Future calculator and bender-content ideas are in [FUTURE.md](FUTURE.md).

</details>

## December 10 phone checkpoint

- 51 focused Box Layout, Triangle Calculator, and Angle Finder orientation tests passed. The Motorola walkthrough confirmed the Triangle edits and the Box Layout results preview, and the latest Box Layout build installed and launched.
- 54 focused Rack Builder tests passed across stage order, fit, offsets, saved rack files, and sharing. The joint device walkthrough still needs to cover Hub and expanded view, then saving, reopening, and continuing a sample rack.
- On iPhone, check the Strut sheet bottom corners, both Space prompts, and the measurements in expanded Strut and Box views. The December 8 full-suite findings below remain open for release triage.

## December 8 release walkthrough · `e8bb62e`

**Checkpoint results:** the full Flutter test suite passed 1,111 tests and
failed 34. The Android debug APK built and contains `com.example.pipe_and_wire_clean`
version `1.0.0+1`. The Motorola was unavailable for installation, and the
iPhone run remains with the Mac. Public release readiness is still open.

- Some failures are outdated test expectations, including the Flutter starter
  counter and tests looking for old Job Board button labels. Keep the affected
  workflows in the device walkthrough.
- Two Box Design failures reproduce on the previous checkpoint `a0ce1fb`.
  Verify the device circuit indicator and the box-fill preview and saved result
  when joining two conductors as a pull-through.
- Eight Greenlee 881 catalog tests expect shoe model numbers in warnings that
  now report piece-fit limits. Verify the warning expectations independently of
  the catalog measurements.
- Both 245″ Rack Builder rise tests found five supports where they expected six
  on `e8bb62e` and `a0ce1fb`. Verify the intended support layout. Also check the
  saved-circuit workflow where the test could not find its open control.
- Local logs are `.dart_tool/release_e8bb62e_full.log` and
  `.dart_tool/release_e8bb62e_android_build.log`.

Use the same Git checkpoint on both phones. Record the build, phone, OS and
result for each workflow. Run the main path in portrait, then check larger text
or landscape where applicable. For each screen, start from Home, complete a
realistic sample, check the result, change one input, and confirm the result
updates. Where the feature saves work, close the app and reopen the saved item.
Use sample projects for edits and imports.

| Screen | Walkthrough and expected result | Android | iPhone |
| --- | --- | --- | --- |
| Home | Open every section and return Home. Check back navigation, Help, and visible buttons. | Pending | Pending |
| Kick 90 | Select the actual bender, enter stub and kick dimensions, calculate and review marks, cut length and measuring end. Change the angle and recalculate. | Pending | Pending |
| Back to Back 90 | Enter two stubs and the back-to-back dimension. Match both marks and the cut to a known layout from the same tape end. | Pending | Pending |
| Offset | For Quick, use an 8″ offset at 30° and expect 16″ between bends. In Full, finish measurements with the check mark, then run both left and right Parallel handoffs and match the selected pipe to its marks. Run one Rolling Offset too. | Pending | Pending |
| Saddles | Run a three-point and four-point saddle. Follow the measuring-end arrow and confirm that label positions agree with the numbers. For the three-point saddle, A is farthest, B is middle and C is closest. | Pending | Pending |
| Segmented 90 + Radius | Enter a known radius and segment count. Check the bend list and recalculate after changing the count. | Pending | Pending |
| Rack Builder | Plan a bend, straight section and second bend. Confirm stage order, support edits, degrees and stock totals in Hub and expanded view. Save, leave, reopen and continue. Use one bender family for this pass. | Pending | Pending |
| Triangle + Shrink | Solve a 3–4–5 triangle and change one leg. Check the updated triangle and shrink results. | Pending | Pending |
| Box Layout | Add mixed-size pipes, enter a clear gap, and verify centers in expanded view. Check the Strut sheet border and right-side thickness ticks. Change spacing, save in MR, reopen, and export an editable layout. | Pending | Pending |
| Feet - Inch - Fraction | Add 1′ 6″ and 6″ and expect 2′. Test a fractional edit and Clear. | Pending | Pending |
| Pipe + Box Fill / Derate + V Drop | Enter a known conduit and wire set. Review fill, derating and voltage drop. Open Pipe 1 setup and check the Panel keypad, then verify the zoom and device controls inside Box Design. Save and reopen. | Pending | Pending |
| Load Calculator | Enter a sample panel, review totals, edit a load, and reopen the saved panel. | Pending | Pending |
| Radius / Arc Finder | Use a known radius and angle. Check the reported arc and verify that it updates when an input changes. | Pending | Pending |
| Angle Finder & Level | Compare a flat surface with a known tilt. Check updates, zero/reset and orientation behavior. | Pending | Pending |
| Digital Reference Hub | Open a chart, find a known conduit OD, open phase colors, and return without losing navigation. | Pending | Pending |
| Power Hub Solver | In the DC equation, enter 120 V and 5 A and expect 600 W. Switch to AC Lab and check controls and Show Work. | Pending | Passed Dec. 17 |
| Job Board | Add a sample worker and task, assign it, complete it, add a daily note and reopen after relaunch. Check the keyboard and Save/Cancel in portrait. | Pending | Pending |
| Code | Find a known reference, open it and return. Check that longer content scrolls and headings stay readable. | Pending | Pending |

For the shared-file pass, send one sample editable Box Layout between the two
phones, reopen it and verify the geometry. Record delivery and opening as
separate results. During release review, a confirmed wrong calculation, crash,
lost project, or blocked core workflow takes priority over cosmetics and new features.

## Motorola Messages direct opening parked

The Motorola had the test build registered for text attachments from Google
Messages' proxy. Jeremy retried and still got Save attachment to Downloads.
The activity log captured no attachment launch after that install. The brief
apparent website detour was unverified. The test handler was removed from
source. Direct opening remains unresolved.

## December 7 restoration comparison

Jeremy wants the previous working PW flow restored, rather than accepting a
Downloads workaround. Compared source to 8aa81ba: Android receive lifecycle,
receivePwFile, file intent filters and launch mode match. The partial rollback
did not establish restoration of the working cross-device flow. No older APK
is retained in the checked build/backup locations. Both debug APK paths contain
the current build. The Mac sharing changes remain absent from all remote branches
(master still 8aa81ba) and no Mac chat is accessible here. Mac source sync is
separate from investigating older attachments on Motorola. Jeremy previously
opened PW files with a single tap even when the preview said Unsupported file.
The observed text/plain chooser explains the missing PW option in that case.
The exact previously working message is the best comparison if available.
All current work remains backed up.

## December 7 stop request and crew-feature rollback — current state

Jeremy confirmed download-only behavior remained after the launch rollback.
An old Box Layout attachment instead opens a chooser without PW. Read-only
inspection caught its actual VIEW intent: Google Messages ProxyProvider URI
ending in .txt, MIME text/plain. No matching new filter/reader was implemented.
Jeremy explicitly said to revert and do nothing new. Stop further investigation.

Removed the new Message Crew/profile-phone code and its active test. Copies
remain in `.dart_tool/rollback_dec7/crew_message_feature.saved.dart` and
`crew_message_test.saved.dart`; earlier tracked-work/manifest backups remain.
Android uses original singleTop/empty affinity. Retained the preceding filename
and report-instruction fixes and accepted calculator/material work. Existing
10 import tests pass (`.dart_tool/crew_feature_rollback_dec7.log`). File-opening
behavior is unresolved and must not be called fixed or automatically reopened.
No phone app install, uninstall, data reset or automatic text sending was done.
The feature/candidate entries below describe history, not the active build.

## December 7 targeted Android launch rollback

Jeremy confirmed Save attachment to Downloads saves a file without opening PW
and authorized reverting if needed to preserve the earlier flow. Before changing
source, saved the singleTask manifest, current crew files/test and full tracked
binary diff under `.dart_tool/rollback_dec7/`. All other source work is retained.
Restored only MainActivity's previous singleTop/empty taskAffinity. Debug build
passed in 5s (`.dart_tool/messages_launch_rollback_dec7.log`); APK manifest was
verified launchMode=1 and empty affinity. No phone install/uninstall was done.

The saved 583-byte `job-update-c3422624.pw` has public MIME
application/octet-stream. A PC copy passes the existing CrewPacket decoder as
job_update with zero board tasks; it was not applied/imported to any board.
Android package resolution still lists PW for this binary content type. This
does not establish why Google Messages chooses download-only or prove rollback
fixes it. Recheck after Jeremy's manual rebuild; do not broaden file handlers or
reapply singleTask without evidence. The earlier candidate notes below are history.

## December 7 plain crew messages and profile phone

Foreman Message Crew now prepares plain text with job/sender context via the
existing shareText channel on both platforms. Users choose Messages/the group
and send themselves; there are no prefilled recipients or automatic messages.
No new native channel/dependency was needed; Mac native file-share fixes were
not touched. Optional My Profile phone is saved with the selected roster member,
and switching profiles loads the correct number. 13 focused tests pass in
`.dart_tool/crew_group_dec7.log`. No real messages were sent by tools.
Android debug build passed in 30s (`.dart_tool/crew_group_build_dec7.log`).
Ready for a manual Android Studio rebuild/install; no device install performed.

Separately, the connected Motorola's UI was inspected read-only: the current
Save attachment to Downloads prompt belongs to Google Messages, with no PW
activity opened. Installed PW/custom-binary intent filters remain present.
No new report is in public Downloads yet. Jeremy was asked to save once and
report the result for metadata inspection. The opening regression is unresolved;
do not change working file types or blame the launch-mode candidate without
evidence. Mac-local source still must be obtained before cross-machine merging.

## December 7 Android Messages return candidate and clean filenames

Jeremy confirmed Motorola/Android for the symptom of Messages reopening Pipe &
Wire. MainActivity used singleTop and empty taskAffinity, allowing external file
opens in a caller task. Candidate now uses singleTask/default package affinity.
Reference: https://developer.android.com/guide/components/activities/tasks-and-back-stack
The live read-only snapshot showed only Messages, not the stuck state; runtime
confirmation is pending a manual rebuild and open-file/return-to-Messages check.
No phone installation or cleanup/instrumentation run was performed.

`job-update.pw` and `crew-report.pw` replace visible ID suffixes on new exports;
internal packet IDs and unique native cache folders remain. 10 focused Flutter
checks pass (`.dart_tool/crew_filenames_dec7.log`); 5 local native tests and debug
build pass (`.dart_tool/messages_task_dec7.log`, 20s). Packaged APK manifest
verified singleTask (launchMode=2), no empty affinity. Google's Unsupported file
preview is separate and has not been verified changed. Old attachments keep names.

Remote master was checked read-only and remains at 8aa81ba; no Mac fixes were
available there, and no merge/reset/push was performed. Obtain the Mac diff/commit
before combining changes; do not overwrite its working incoming/outgoing fixes.

## December 7 Job Board import audit

Separate Job Board report check: Jeremy received/saved a Crew Report on iPhone.
Do not infer task/roster import from the board visible afterward. Local code and
10 focused tests confirm report Save versus explicit Apply, unchanged report
inventory, and full Job Update replacement/roster behavior. Wording-only native-
independent clarification is in `lib/crew_sharing_screen.dart`; include it in a
future sync without overwriting Mac native work. Logs:
`.dart_tool/crew_import_review_dec7.log` (focused) and
`.dart_tool/crew_import_broader_dec7.log` (two task/note UI finder failures).

## December 7 PW Messages acceptance

Jeremy confirmed the full Android export → Messages → iPhone attachment tap →
share arrow → Pipe & Wire → correct editable layout flow. This closes the
receiving-iPhone Messages failure; the preview/share interaction is accepted.
Preserve and obtain the Mac-local native diff/commit before cross-machine merges.
Phone acceptance does not mean those changes have already reached Windows/Git.

## December 7 stock estimate correction

December 7 material follow-up: compatible offcut reuse is now included in the
10-foot stock estimate across the whole rack/branches. It uses best-fit decreasing
packing, not a claim of optimal purchasing. Separate actual Cut footage avoids
confusing installed cuts with purchased stock; connection counts are preserved.
New straight-stage size/type snapshots are optional project fields; legacy files
remain readable and use path-identity inference where available. 83 focused tests
passed (`.dart_tool/stock_reuse_dec7.log`), and the final UI assertions passed
(`.dart_tool/stock_reuse_ui_dec7.log`). No phone install or instrumentation run.
Android `:app:assembleDebug` also passed in 35s
(`.dart_tool/stock_reuse_build_dec7.log`). Ready for the manual Android Studio
rebuild/install and physical stock-total check.

## December 7 rolling-offset correction

New standard/rolling forms highlight Distance to Obstruction first. Rolling
uses a fixed rightmost P1 for both directions; Left now subtracts progression
toward subsequent leftward pipes and Right adds it. This supersedes the older
December 6 top/shortest-in-both-directions claim for rolling offsets. Standard
formulas and artwork are unchanged. 205 focused Flutter checks pass; log:
`.dart_tool/rolling_left_dec7.log`. No device installation or cleanup test run.
Android `:app:assembleDebug` passed (1m 13s), recorded in
`.dart_tool/rolling_left_build_dec7.log`; APK is ready for the normal manual
Android Studio rebuild/install workflow.

## December 6 device-test cleanup incident and recovery

The agent ran connectedDebugAndroidTest on Jeremy's working Motorola without
first checking AGP cleanup behavior. The two native transport tests passed,
but cleanup uninstalled the target application and removed its private app data.
This was an agent error, disclosed immediately; do not describe the session as
an uneventful update or claim that saved data was preserved.

The app was reinstalled. Package-scoped Android backup restore finished with
status 0 but did not recover private files/preferences. The surviving public
`/sdcard/Download/box-layout.pw` was copied to
`.dart_tool/recovery_dec6/box-layout.pw`; it contains a six-conduit Box layout.
Jeremy subsequently declined recovery, confirmed that only the PC source/local
changes matter to him, and chose to rebuild from Android Studio. Recovery is
closed at his request. Source code on Windows/Mac was unaffected. No message
was sent by tools.

Prevention: android/gradle.properties now sets
`android.injected.androidTest.leaveApksInstalledAfterRun=true` (AGP's stable
option). Do not run device-test tasks on working phone data without a verified
separate backup; prefer a disposable emulator or a test-only device. Do not
rerun the cleanup task on this phone to verify the setting.

Sharing candidate details: ordinary PW exports retain the custom MIME type.
The default SMS application's compatibility initial intent uses text/plain for
the same named UTF-8 file via a query-qualified URI; provider and intent types
agree. No file renaming/conversion, no extra text/body/subject, and read grants
are carried through the chooser. Motorola instrumentation verified readable
bytes, original filename, matching MIME/ClipData and default Messages component
(2 tests, no skips). Five native unit tests, 20 Flutter file-flow tests and build
also pass. Attachment acceptance and real Motorola → iPhone delivery/import
remain unverified. Do not confuse passing intent/provider tests with delivery.

Later physical-phone result supersedes the attachment part of that status:
Jeremy reports Messages now appears immediately during export and accepts the
named Box Layout PW file cleanly, with no unsupported-file message. Android
share-target and attachment acceptance are confirmed. Receiving-iPhone delivery
and editable-layout opening still require explicit confirmation.

Latest result: Jeremy confirms Motorola → iPhone delivery, but the received PW
does not open on iPhone. This closes delivery and identifies receiving app
association/import as the next investigation. Need actual received extension,
preview behavior, and in-app Open after saving to Files to separate type metadata
from payload damage. Do not call the Android route end-to-end complete yet.

Follow-up resolves the payload/Files part: Jeremy confirms received filename
`box-layout.pw` and immediate direct Pipe & Wire opening after saving to Files.
Do not describe the received file as corrupt or all iPhone opening as broken.
Direct opening from the Messages attachment view remains unresolved. Next
observe whether Messages' Share/More offers Pipe & Wire before choosing any
native type-registration or share-extension change. Windows iOS native files
are still unchanged; preserve the Mac's working outgoing share modifications.

## December 5 checkpoint and rebuild

December 6 local follow-up: Rack offset final photo group corrected;
offset/rolling keypad order follows visible fields and closes
after the final measurement. 147 focused offset geometry/Rack workflow checks
pass; iPhone-size layout captures reviewed. Awaiting device review and the next
authorized commit/push. Mac changes still need reconciliation before syncing.
Later viewpoint correction: the offset strip now looks forward along the run,
so Left puts P1 on the right and matches the top photo pipe. Right is mirrored.
Marks and graduation are unchanged; 120 focused selection/geometry checks pass.
Later layout polish: removed the picture caption, moved guidance solely into
tips, shortened Expand instructions, and pinned offset actions above tips with
8-pixel gaps. 98 Rack workflow/layout checks pass; phone review remains.
Latest correction: offset/rolling photos use contained aspect ratio and cards
fill available height to the action row. Measuring-pipe region is 28px tall.
Right-hand tape view maps the top photo pipe to reference P1/shortest A/B in
both directions; marks themselves are unchanged. 180 focused checks pass and
normal/tall captures reviewed. Awaiting phone review; not committed/pushed.
Rolling follow-up supersedes prior selector assumptions: rolling P1 now stays
on the right of the strut and top of the photo for both directions. Legacy
Up/Down rolling results get a valid picture asset; new input must select Left
or Right before continuing. Completed-form checks, edits and Full Stick changes
dismiss the keypad/reveal Continue. 212 tests pass; accepted card sizing kept.

Local follow-up: Rack kick MAX STUB now remains active when applying a suggested
angle. Preview uses the new maximum stub and checks every resulting pipe; Apply
uses that same stub and replaces the current bend. Manual stub input clears
the MAX STUB choice. Saved results record the choice for editing. Awaiting
phone review and the next authorized commit/push.

### Later December 5 device confirmation — supersedes older opening failures

**Evening update:** Jeremy reports iPhone Messages PW delivery to Motorola now
succeeds after the Mac sharing work, and tapping the attachment opens Box Layout.
Messages may initially call the attachment unsupported; application import works.
Do not repeat iPhone-to-Android PW delivery as a currently failing path. Obtain
the Mac sharing/build diff or commit before the next cross-machine sync. This
Windows checkout has no Android native sharing modification after 8aa81ba;
Motorola's outgoing PW-to-Messages MIME limitation remains a separate check/fix.

Evening visual acceptance: Angle Finder frame, AC Lab, Code width, menu transition,
Box equal result-card heights and expanded width recentering/preserved spacing.
Specific remaining local refinements are Reference border insets, Ohm panel fit,
Box entry sizing/prompt wrap and Kick caption gap; see Pending/Completed.

**Latest isolation result:** Jeremy saved the received PDF on iPhone and shared
that same PDF from Files back to Motorola; it arrived. A saved PW file shared
from iPhone Files also arrived on Motorola and one tap launched Pipe & Wire into
Box Layout. Direct app-originated iPhone sends had failed. Cross-platform document
delivery is therefore possible on this route. Prioritize diagnosing the direct
app attachment handoff before building Drive-link transport or assuming a carrier
file ban. Android's outgoing PW MIME filter is still a separate limitation.

Windows source comparison: PW uses UIActivityItemsConfiguration with a custom
NSItemProvider; PDF preview uses printing 5.15.1. That plugin's iOS share routine
passes `[fileURL, body as Any]` even when body is nil. This is a candidate to inspect,
not a proven root cause. Compare durable, single named file-URL attachments with
no nil/extra items and check completion/provider logs on Mac. Preserve the now-
working cold-start import registration and the Mac's local build fix; obtain its
diff/commit before syncing native changes from Windows. No share implementation
was changed by this Windows diagnosis.

- [x] Jeremy reports the Mac Codex session resolved the build and the current
  iPhone app runs. The exact Mac fix/commit is not yet recorded here; native
  RunnerTests results were not reported.
- [x] Box Layout PW in iPhone Files opens Pipe & Wire and the new-layout import
  directly, including with Pipe & Wire closed. Android Downloads direct file
  tapping also opens Pipe & Wire. This closes those reported Box document-opening
  paths; Rack and other document kinds remain independent checks.
- [ ] iPhone Messages offered the PW attachment, but sending to the Motorola
  failed. The actual RCS versus MMS route and ordinary text/photo delivery still
  need checking; a share target appearing does not establish successful transport.
  iPhone-to-iPhone PW delivery remains to be tested. Do not classify the failure
  as a confirmed Apple PW ban or confirmed carrier fault from this report alone.
  Follow-up control: a PDF exported by Pipe & Wire also failed to send on this
  iPhone-to-Motorola route, while a photo arrived. This is not isolated to PW's
  extension. Document transport/setup remains suspect, but RCS versus MMS is still
  unconfirmed; a PDF from an unrelated app has not yet been compared. Photo success
  alone does not establish document support or rule out our export handoff.
  Motorola RCS was initially disconnected; Jeremy enabled it and now sees
  Connected, but the document retry still failed. Automatic SMS/MMS resend was
  enabled too. The iPhone conversation's actual RCS versus MMS route remains
  unconfirmed. Do not repeat Android activation as though it is still disconnected.
  Later control: Jeremy confirms the iPhone conversation says RCS and a Pipe &
  Wire Box Layout PDF sent Motorola-to-iPhone arrived. Android PW still does not
  offer Messages. iPhone-to-Motorola document delivery remains failing. Compare
  sending the exact received PDF back from iPhone Files to isolate document bytes
  from the app's export handoff. Jeremy also reported seeing three files/pages;
  whether these are PDF pages, duplicate downloads or separate attachments is
  not established and needs a screenshot/clarification.
- [x] Read-only inspection of the connected Motorola's Google Messages confirms
  ACTION_SEND supports PDF/text/images but not PW's custom MIME type or generic
  application/octet-stream. No messages were sent by the inspection. This explains
  Android's missing PW share target, not all possible incoming transport behavior.
- [ ] Automatic Drive-link/text sharing is discussed, not implemented. Current
  roster numbers remain references; normal file/email sharing is unchanged.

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
  website work remains. The Upload placeholder was subsequently removed.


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

- [ ] Finish triaging the December 8 whole-suite result recorded above. Separate
  outdated UI expectations from actual calculation and workflow defects, and
  verify the remaining cases during the device walkthrough.


- [ ] Review outstanding tool decisions and calculation/reference checks;
  identify actual beta blockers and record anything deliberately postponed.


- [ ] Make the final test/build checkpoint; verify app IDs, version/build
  numbers, signing and privacy/store information. pubspec is currently 1.0.0+1.


- [ ] Prepare invited Android/iPhone testing and concise tester instructions.
  Verify current store/account requirements when performing distribution setup.


- [ ] After beta feedback, decide public-release readiness and prepare release
  notes. No store submission, commit or push has been performed by this list edit.
