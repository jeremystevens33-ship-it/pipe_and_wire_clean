# Pipe & Wire — Pending

Updated December 7, 2026. Organized like the main menu, plus Website / YouTube.

[Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md)

Only unfinished checks, improvements and undecided ideas belong here.

## December 7 offset follow-up

- New Standard/Rolling Offset entry now highlights Distance to Obstruction,
  the first displayed field, instead of height. Regression checks exercise
  Results → Next Bend → Offsets → each mode.
- Jeremy confirmed Left for the reported rightmost P1 A=70, B=58 case.
  Rolling now subtracts graduation toward subsequent leftward pipes for Left,
  and adds for Right. P1 stays on the right and at the top of the picture.
  205 focused geometry, parity and workflow checks pass, including the
  70/58 → 69/57 → 68/56 Left fixture. Jeremy checked the updated behavior
  and accepted it December 7; he is ready to move on from offsets.
- Offset Show tips now uses the same 2px horizontal inset as the picture card
  and action row, replacing the 10px inset in standard and rolling modes.
- Jeremy chose to retain the current rolling picture. No new artwork requested.

## December 7 PW Messages — phone check closed

Jeremy completed Android export → Messages → iPhone attachment tap → share
arrow → Pipe & Wire and confirmed the correct editable layout opens. The
accepted preview/share flow is complete; no further opening-flow polish or
repeat debugging is needed. Obtain the Mac-local diff/commit before future
cross-machine merging; that source-sync task is separate from phone acceptance.

Phone-data recovery is closed at Jeremy's request: he needs no data recovered
and will rebuild from Android Studio. Source and local changes remain on PC.
The cleanup incident and prevention setting remain recorded in Release Work;
do not rerun cleanup-based device testing on this working phone.

**Check** means verify existing work. **Consider** means decide whether to do it;
it is not automatically required for the first release. Completed work and
Git/Mac/file-transfer logistics live in the two separate lists above.

November 29: Jeremy accepted the Feet - Inch - Fraction display-above-keypad
arrangement and chose to keep Triangle and Load Calculator layouts unchanged.
Remaining checks and optional decisions are listed below.

## December 4 iPhone review — current short list

- [x] Jeremy accepted December 5 standalone Kick angle button/wording polish
  and the extra gap between the straight result pipe and measuring-end caption.

- [ ] Phone check: Rack Builder kick warning angle chooser. Verify highlighted
  angles after MAX STUB keep the longest cut at 120 inches automatically;
  preview must show the adjusted stub and Apply must match without returning
  to the inputs. Manual stub lengths should stay fixed after changing angles.
  Also verify highlighted
  angles, preview/cancel/apply, selected-pipe marks and all-pipe recalculation;
  saved history must replace the current bend rather than add a second stage.
  Match Bend layouts should explain that their angles come from the distance.
  Jeremy positively reviewed the chooser and shortest-leg preview December 5;
  new concise overlap/short-leg warnings still need phone review. Duplicate-stage
  and Match Bend phone checks have not been explicitly confirmed.

Visual fit accepted on the installed iPhone build: Main Menu (dropdowns and large
logo), Kick 90's initial screen/scrolling, all six calculators (Triangle + Shrink,
Box Layout/tips, Feet - Inch - Fraction, Pipe + Box Fill, Load Calculator and
Radius / Arc Finder), Job Board and Code's general layout. Create / Edit Custom
Bender is visible in Change Bender. Do not restart those visual passes without a
specific new defect. This does not close calculations, saved-state, sensor or PW
transfer checks. Today's local Box recenter/card-height/portrait fixes still await
a new device build.

- [ ] Review other info/help menus using the simpler Box Layout wording as the
  model: short action-first explanations, clear measurement references and quoted
  button names. Choose screens one at a time; no blanket content rewrite.
- [x] Add a red YouTube action opposite OK in existing tool help dialogs,
  including expanded Box Layout. Jeremy chose the channel as the temporary
  destination until individual videos exist. Each screen has its own mapping key;
  the link says Walkthrough coming soon. Main-menu YouTube stays the channel link.
- [ ] Assign each help link its published walkthrough URL when available; channel
  organization/recording remains in Website / YouTube below.
- [x] Angle Finder: Jeremy confirmed the lower frame is no longer clipped on
  iPhone December 5. Sensor accuracy/permissions and portrait return remain
  separate checks; do not repeat the accepted frame review.
- [ ] Digital Reference Hub: correct lower frame clipping on both sides while
  retaining useful content scrolling. December 5 photo still shows slight clipping;
  added side/bottom border insets locally. Review this refinement on the next build.
- [ ] Power Hub Ohm's Law and AC Lab: compact the initial diagram/controls so the
  main content and answer fit more comfortably on medium/small phones. Explore a
  small two-line 'Show work' button within the diagram/load-phase panel instead
  of the separate full-width row. Implemented as a compact two-line action beside
  the answer; modestly larger Ohm's Law circles and tighter AC selectors preserve
  more diagram space. Medium-iPhone full-panel checks and small/larger-text flows
  pass. December 5: AC Lab accepted; Ohm's Law still clips its console border.
  Added a small diagram height reserve, including text scaling, while retaining
  the larger selector buttons. Review Ohm's Law only; Motor scrolling is unchanged.
- [x] Code: Jeremy accepted the wider cards on iPhone December 5.
- [x] Main-menu navigation: Jeremy confirmed the distracting strip is gone;
  the screen slides naturally on iPhone December 5.
- [ ] December 5 Box entry/Kick polish: verify fractional Space entry no longer
  changes calculator width, box-width '(tap check)' remains on its own line,
  and standalone Kick's measuring-end gap is reduced to the new middle ground.

December 5 follow-up: Jeremy reports the Mac Codex build succeeded and a saved
Box Layout PW file directly opens/imports on iPhone, including with the app closed.
Android Downloads direct opening is also confirmed. These Box opening paths are
accepted. Messages delivery iPhone-to-Android failed; iPhone-to-iPhone and other
document kinds remain separate transport checks in Release Work. The exact Mac
fix and its Git status still need recording before future cross-computer syncing.

December 1 review: custom-bender access and kick-result highlighting are implemented;
updated iPhone confirmation remains. Jeremy confirmed more leg length cleared the
kick warning and accepted leaving Max Stub calculations unchanged. PW email/opening
failures remain in Release Work. Box Layout tips/depth improvements are implemented
and await iPhone confirmation; the optional PDF/table trial is recorded below.

## Pipe

### Kick 90

- [ ] **December 4 phone check:** result labels now identify Mark A — Stub,
  Mark B — Kick and Mark C — Cut length. Measurement tips define leg length as
  free end to the back of the 90 before the kick is made. Overlap warnings offer
  shallower-angle guidance, suppress the duplicate generic close-to-90 advisory,
  and provide Review measurements without losing inputs. Calculations unchanged.
- [x] **December 4 — angle preview implemented:** compact Try another angle
  dropdown inside the fit warning. Presets 10, 15, 22.5, 30, 45 and 60 are evaluated
  using the completed result's bender, reference and inputs. Only candidates that
  pass modeled curve/stock/known-limit checks and the existing 12-inch tail planning
  allowance are clickable; failing choices are gray with a reason tooltip. Preview
  shows curve separation, remaining tail and marks. Use angle changes only angle
  then recalculates; Cancel changes nothing. Unknown shoe/grip limits stay explicit.
  Modified-but-not-recalculated inputs disable preview rather than mixing snapshots.
- [ ] **Phone check:** try the warning dropdown, disabled choices, preview,
  Cancel and Apply on the updated build. Check the selected reference's new Mark B,
  cut length and saved/Parallel handoff after recalculation.
  Reproduce Jeremy's 12-inch stub / 3-inch kick / 45-degree / 65-inch leg case:
  reported A 6, B 13 9/16, C 75 1/16, overlap 3. Jeremy recalled Ideal 3/4 EMT;
  current Ideal 74-032 catalog geometry reproduces all three rounded marks and
  the overlap. A 30-degree kick still overlaps; 22.5 clears the modeled overlap
  but does not verify shoe/grip clearance. Reference choice is not confirmed.

- [ ] **Consider later:** combined offset + 90 on one physical stick, including
  bend order, cut length, marks and space for the selected bender.

### Back to Back 90

- [ ] **Check:** both Klein models at 1/2-inch EMT; compare model and Radius/CLR
  readouts, then confirm bottom keypad clearance on the phone.

### Offset and Saddles

- [ ] **Check:** remembered bender/setup and three-bend saddle A/B/C mark order
  on the phone. Preserve the accepted formulas and measurement references.

### Segmented 90 + Radius

- [ ] **Check:** 16-inch radius / 7/8-inch strut example, Show All Marks, repeat
  spacing and first/last shot boundaries. Confirm keypad/tips flow while doing it.


- [ ] **Consider later:** physical notch/centerline and Arc Only feed checks,
  including hook reference measurements. No new hook conversion without validation.

### Rack Builder

#### December 6 — offset fixes awaiting phone review

Latest rolling follow-up: confirm the photo loads for legacy/default directions,
rightmost strut pipe matches the top picture pipe for both Left/Right,
and the keypad closes/reveals Continue after completing or editing measurements
or choosing Full Stick. Local fixes pass 212 focused checks. Accepted picture
card height and measuring-pipe thickness are preserved.

Standard left/right shift direction has been checked mathematically and against
the mirrored strip order (120 focused checks pass). Positive progression is
intentional in both directions; the calculations retain their pipe identities.
Following Jeremy's viewpoint clarification, the strip now looks forward along
the run: for Left, the rightmost selector matches the top photo pipe (P1);
Right mirrors the strip, while the top photo pipe is P1 (shortest A/B) for
the right-hand tape end in both directions. Check this orientation, the shift
and measuring end on the phone. Standard formulas remain unchanged; rolling
Left graduation is corrected in the December 7 follow-up above.

- [ ] **Selected pipe agreement — local fix implemented:** Jeremy reported the middle pipe highlighted
  in the offset picture while the far-right pipe is selected in the strut view.
  The final picture group now includes the last three actual pipes (P3–P5
  for a five-pipe rack), with the explanation in Show tips. This replaces the
  old P4–P6 modulo selection that highlighted the middle for P5. Regression
  checks cover last-pipe selection and matching marks for 1/2/3/5/6/7 pipes,
  left and right directions. Confirm on iPhone after rebuilding.
  Jeremy requested removing the caption and shortening the tips: implemented.
  Check the restored 8-pixel card/action/tips gaps and pinned action row on phone.
  Later correction fills the blank space above actions with a taller card for
  both offsets and rolling offsets, fits the full strut photo, and restores a
  thicker measuring pipe. Verify no top clipping, normal mark spacing, and
  top-to-bottom increasing A/B when measuring from the right (180 checks pass).
- [ ] **Keypad direction controls — local fix implemented:** after entering offset measurements,
  the keypad remains open over the direction choices. Confirming the final
  field should reveal the direction/next controls without requiring the user
  to collapse the measurements card. Reproduce at iPhone sizes with 85-inch
  distance to obstruction, 8-inch height, 30 degrees, full 120-inch stick,
  and 2-inch clear spacing (displayed centers 2 15/16 inches).
  Entry now follows screen order: Distance → Height → Angle → custom length
  if needed; the final confirmation dismisses the keypad. Rolling offsets
  similarly use Distance → Vertical → Horizontal → Angle → optional length.
  Both workflows pass full/custom-stick checks at iPhone size; phone review remains.
- [ ] **Parallel offsets walkthrough:** not yet tested by Jeremy. Check entry,
  keypad dismissal, direction selection, synchronized pipe highlights and
  corresponding marks in normal and expanded results. Keep this distinct from
  the accepted Rack Kick 90 review.
- [ ] **Phone review:** standalone Offset → Parallel → Rack Builder. Confirm Pipe
  Count advances to Spacing and a left or right handoff highlights the same pipe
  as its marks. In the Hub, check a non-24-inch corner support edit and the
  running bend degrees since the last pull point.
- [ ] **Pull-point setup:** offer a conduit or box choice and collect the box
  dimensions when Box is selected.

Confirmed causes: picture selection used `selectedPipe % 3`, so the fifth pipe
lit the middle dot; displayed marks still used the actual selected conduit.
The keypad's old order reopened Distance after Angle despite Distance being
the first visible field. Fixed locally December 6. 147 focused offset/Rack
regressions pass. Real iPhone review and the separate parallel-offset walkthrough
remain open.

Photo references: `IMG_20261205_212308361_HDR.jpg` (keypad) and
`IMG_20261205_213024313_HDR.jpg` (offset result picture).

- [ ] **Hub polish, revisit later:** seat Show tips against the Hub's bottom
  border without the blank gap. Spacing is already in View Results; consider
  making each stage's center-to-center / clear spacing easier to locate without
  duplicating it now.


- [ ] **December 1 — kick highlight iPhone check:** confirm affected Mark B and
  Straight after kick values appear orange for the existing short-tail caution,
  red when the kick curve extends off the piece, and return to normal when more
  leg room resolves it. A fitting cut length should keep its normal color. Check
  active results and Hub → View Results. Max Stub formulas remain unchanged.



- [ ] **Confirm only if needed:** Same Plane / Change Plane rise and drop,
  selected-pipe ticks and the four parallel-arrow directions in expanded Top/Side
  views. Jeremy believes this was already checked; this is Rack Builder behavior,
  not a standalone Kick 90 task. Do not automatically repeat the walkthrough.


- [ ] **Check:** material additions/subtractions.
  December 7: Jeremy confirmed removing the 12-inch straight returns stock
  footage from 300 to 250, but rejected charging five full sticks for five
  one-foot cuts. Local fix now pools compatible cuts across stages/branches,
  keeping sizes/materials separate and shared stages counted once. Actual Cut
  footage is shown separately. Five one-foot cuts add five cut-feet, and use
  existing matching offcuts or at most one extra 10-foot stick. Couplings still
  reflect installed joins. Rebuild and check the revised estimate on the phone.
  83 focused checks pass; custom entry also retains its inch mark while typing.
  December 7: Jeremy confirmed completed-90 Show/Hide Measurements works,
  preserving the drawing and restoring marks. That toggle check is closed.
  December 7: Jeremy confirmed Edit Step → Cancel preserves the saved work
  and later rolling offset. Cancel is closed; do not repeat that check.
  Jeremy also confirmed saving an earlier Kick edit displays Review on the next
  rolling offset. He then reviewed/saved the rolling offset: the notice cleared
  and both bends remained in the Hub. Review creation and resolution are closed.
  Jeremy also reopened the first Kick, confirmed its saved edit remained, and
  canceled out. Hub Edit Step Cancel, Save and downstream Review are closed.


- [ ] **Consider later:** further branch drawing refinements, multi-stick kicks,
  combined bends on one stick and pull-box sizing. Current accepted visuals stay closed.

### Shared bender questions

- [ ] **Mixed hand and machine benders:** Rack Builder stores bender data by
  pipe size, but the bend reference selection is shared across the rack. Check
  per-pipe Hook and Notch calculations and instructions before relying on a
  mixed rack's marks. User-submitted bender photos and data are in [Future](FUTURE.md).

- [x] **December 4 — custom bender access confirmed on iPhone:** Jeremy found
  Create / Edit Custom Bender in Change Bender. Do not repeat the missing-option
  investigation. Remembered setup and saved-bender editing remain implemented;
  this report specifically confirms access to the option.



- [ ] **Consider:** RMC pre-cut/reference allowances for locknuts versus installed
  hubs, with a clear per-end measurement basis and notice before final cut lengths.


- [ ] **Consider later:** additional machine grip/feed data, hydraulic operation
  and two-shot workflow, plus reviewed bender submissions. Existing named 555/881
  limits are implemented; the broader research is not an unfinished UI task.

Details when needed: [Rack/bender record](RACK_BUILDER_TODO.md),
[segmented audit](SEGMENTED_90_MATH_AUDIT.md).

## Calculators

### Triangle + Shrink / Feet - Inch - Fraction

- [x] **December 10 Motorola review:** Jeremy accepted Triangle's opening diagram,
  centered resizing, and the edit flow that locks a second measurement.
- [x] **December 10 Mac handoff:** Jeremy approved the iPhone results layout.
  Imported `2cd5fd7` and extended the keypad-free results, matching green
  Shrink styling, Memory Recall, and Clear to larger screens. Widget tests
  cover the height-based layout and resizing on Android and iOS profiles.
- [x] **December 10 Motorola follow-up:** Jeremy confirmed the diagram keeps
  its size through the first result. The 22½° preset now uses the same diagram
  text before and after confirmation, covered by the Triangle tests.
- [x] **November 29:** Feet - Inch - Fraction's revised arrangement was accepted.

### Box Layout

- [x] **December 10 — Box color:** Jeremy approved the blue-gray Space preview
  on the Motorola. The same fill now applies throughout the Box Layout workflow
  and in expanded view.

- [x] **December 10 — Results preview on Motorola:** Jeremy approved the
  proportional pipe sizes, darker silver strut, and white top measurements
  directly on the box. Box-back measurements sit in black on the strut.

- [ ] **Next phone pass:** from a fresh EMT layout, add a strut and three pipes
  (1 1/4″, 1 1/4″, 1″). Check that Space stays full width and the entry prompt is
  visible in both modes. Confirm spacing, finish the layout, and open Expanded
  View. Check the left depth dimension and right strut thickness ticks, then
  switch to Box View. These changes are on the December 10 Motorola build.

- [x] **iPhone Strut sheet and preview:** Jeremy confirmed the sheet's bottom
  corners, blue-gray box, and strut drawing on the December 10 phone checkpoint.
- [x] **iPhone Space and expanded views:** Jeremy confirmed Clear Gap and
  Center-to-center stay full width, depth and strut thickness appear on their
  respective sides in expanded Strut View, and Box View hides the strut.

- [ ] **December 4 phone check:** resize a manually edited expanded layout from
  24 to 36 inches: the row recenters while preserving its existing spacing; shrink
  it again and check Undo. Confirm portrait stays locked after visiting/leaving
  Angle Finder and returning to Box Layout or another tool. Both fixes are local
  and tested, pending a device update.
  December 5: Jeremy confirmed recentering preserves spacing and equal-height
  result cards look right. Keep Undo and portrait-return checks independent.

- [x] **December 10 — Distribute Between → Undo:** Jeremy confirmed that Undo
  restored the previous pipe positions on the Motorola.

- [ ] **December 3 — other Distribute Between phone checks:** select exactly two endpoint
  conduits in the expanded view. Preview Equal clear gaps / Equal center-to-center;
  check the endpoint positions and pipes outside the range stay unchanged. Cancel
  changes nothing; Apply moves only the middle conduits.
  Overlapping arrangements and adjacent endpoints must explain why Apply is disabled.
  PW exports should retain the new positions. Implementation, small-screen preview
  and 53 combined checks pass; Android build succeeds. Physical phone check pending.


- [ ] **December 3 — centerline / group phone check:** latest Android build is
  installed. Removed ruler ticks/numbers after Jeremy's review; only the dotted
  midpoint and compact C/L symbol remain, with a Centerline toggle. Long-press
  and release (or Select) opens the active row's checkboxes. Selected pipes drag
  without another hold, with a reduced movement threshold. Jeremy confirmed Done
  selecting hides the checkboxes without closing the drawing. Check the latest
  drag feel, preserved mixed-size spacing and one Undo; reopen a PW export to
  confirm positions. Updated iPhone review remains pending.


- [ ] **December 2 — spacing workflow phone check:** results → hold Space →
  confirm the displayed value, or enter a replacement and confirm, returns to
  results. The inline cancel X preserves the saved layout. During first entry and edits,
  choose Clear gap / Center-to-center or tap Space again to switch. Overlapping
  center spacing stays editable with an explanation. Implementation and six
  focused workflow tests passed; verify the updated build on the phone.
  Also check Space → Box confirms its displayed saved width, replacement widths
  can recover from a fit warning, and reset lights only the conduit-type step.
  PW-opened Box Layout results should show the usual Home button to the main menu.
  Jeremy confirmed Android spacing → Box → results and PW-opened results Home
  returning to the main menu. Keep the updated iPhone checks open.


- [x] **December 4 — Box tips iPhone visual confirmation:** Jeremy confirmed
  Box Layout and Show tips fit. Expanded help wording is easier to understand;
  the result arrows remain on single lines. The newly requested equal card heights
  are implemented locally and still await the next device build.


- [ ] **December 1 — depth-label iPhone confirmation:** tap different-sized pipes
  in expanded Box View. The selected readout now identifies row, pipe and trade
  size plus reference → center distance; the side dimension shows the number
  between its ticks where it fits. Check From BOX BACK / STRUT FACE / WALL. Each green bottom depth mark
  still belongs to its own pipe; tips explain the OD-radius difference. Geometry,
  multi-row editing, file and PDF regressions passed.


- [ ] **Consider a print trial:** improve the expanded Box Layout PDF with its
  drawing plus a compact conduit/measurement table. Evaluate Markdown for the
  explanatory/table content if useful; Markdown is source formatting, not the PDF
  format itself. Compare a sample page before replacing the current exporter.



- [ ] **Check:** smaller-phone/larger-text toolbar and row-menu usability.
  Current feature scope and Android physical printing are already accepted.


- [ ] **Consider:** catalog box-size presets with Enter custom and independent
  depth selection; optional confirmation before printing an AUTO-depth preview.

### Lighting Layout — future feature

Recorded December 3; planning only, not part of the current release.

- [ ] Enter rectangular room / hallway dimensions, units and a light count.


- [ ] Choose round, square or rectangular fixtures with diameter or length/width;
  include body depth and required clearance for recessed fixtures.


- [ ] Use an adjustable measured grid / reflected ceiling plan, including T-bar
  ceiling spacing and a defined room origin. Show room centerlines and live X/Y
  crosshair measurements while dragging fixtures.


- [ ] Offer several autofill arrangements for the chosen count, with wall margins
  and row/column spacing. Preview a physical maximum based on fixture envelopes
  and clearances; a count slider removes/adds lights and redistributes the pattern.


- [ ] Let users drag individual fixtures or groups after autofill, lock selected
  positions, and undo changes. Reuse Box Layout selection/measurement work where useful.


- [ ] Residential ceiling: enter measured joist locations, widths, direction and
  spacing, plus beams/other no-placement zones. Account for the fixture body,
  not just its visible trim, when identifying conflicts and proposing positions.


- [ ] Consider later: connected room sections, dimensioned print/share drawings,
  saved room templates and editable project files. Agree scope before implementation.


### Pipe + Box Fill — Derating + Voltage Drop

- [ ] **iPhone review:** open Pipe 1 setup and check the wider Panel keypad.
  In Box Design, verify the zoom, Fit, and device controls inside the frame.

- [ ] **Check:** Length/Load wheel feel and concise readable hints on the phone.
  Wheel/cue implementation is complete; this is the remaining hands-on check.


- [ ] **Check once, then leave Box View alone:** correct endpoint/splice selection,
  retained work, live percentage decrease for a true pass-through, and the compact
  Options menu. Reopen only a concrete defect; no new Box View feature pass planned.


- [ ] **Consider later:** exact device/pigtail gauge entry for mixed-size yoke
  allowances. Current device sizing conservatively uses the largest box wire.


- [ ] **Consider later:** multi-box tracing, automatic new conduit/switch-leg
  creation and terminal-level three-way switch modeling.

### Load Calculator

- [ ] **Check:** saved equipment voltage, linked panel rebuild/reopen and physical
  practice walkthrough where not yet confirmed. Do not restart the completed UI.


- [ ] **Consider later:** optional dwelling/2026 methods, broader equipment-specific
  branch protection, multiple-supply HVAC and printable panel schedules.

### Radius / Arc Finder

No separate unresolved feature request is recorded. Shared phone layout/tips
checks belong in the release walkthrough; no new task is invented here.

Details when needed: [Box Layout](BOX_LAYOUT_PLAN.md),
[Load Calculator](LOAD_CALCULATOR_PLAN.md),
[practice walkthrough](DWELLING_PRACTICE_WALKTHROUGH.md).

## Tools & Reference

### Power Hub Solver

Core feature pass closed November 29; December 4 visual refinements are in the
short list above. Basic results, Motor Show Work
and the revised three-phase view were reviewed on Android. The final Home/menu
and equal-button fixes are implemented and tested; current-device confirmation
remains in [Release Work](RELEASE_WORK.md).


- [ ] **Consider later:** broader AC Lab tools and shared formula-engine refactoring.


- [ ] **Later release — Circuit Lab (December 2, parked):** interactive DC series
  and parallel resistor circuits under Power Hub. Enter source voltage and resistor
  values; show total resistance, source/branch current, component voltage and watts.
  Add a resistor or open a branch switch to compare before/after readings, with a
  short explanation and Show Work. Distinguish disconnecting from bypassing. Mixed
  networks and AC components can follow later. Not required for this version.

### Angle Finder & Level / Digital Reference Hub

December 4 lower-frame clipping fixes are in the short list above. Current iPhone
sensor and permission verification remains in [Release Work](RELEASE_WORK.md).

Details when needed: [Power Hub](POWER_HUB_PLAN.md).

## Job Board

- [ ] **iPhone review:** open Task list, tap Add, and tap the Task name
  keyboard icon in landscape. Verify Done and Cancel typing remain reachable
  with larger text. Check that both Save and Cancel close the task form.

- **Parked December 7 at Jeremy's explicit request:** no new crew-message,
  self-phone or file-opening work. Message Crew/profile-phone additions were
  removed from active source; their code/test are backed up under
  `.dart_tool/rollback_dec7/`. Existing Send Update/Request Material remain.
  Android launch settings are restored to singleTop/empty affinity. Ten existing
  import checks pass. Retained the earlier filename/import-instruction fixes
  and accepted calculator/material work. Do not resume experiments automatically.
- [ ] **December 7 incoming Motorola download prompt:** user now sees Save
  attachment to Downloads when tapping an incoming worker report. Read-only
  UI inspection confirms this is Google Messages' dialog, before Pipe & Wire
  opens. Jeremy tapped Save: one attachment saved, no app opening. Public
  Downloads metadata identifies `job-update-c3422624.pw` (583 bytes) as
  application/octet-stream. A PC copy passes CrewPacket.decode as job_update
  (zero board tasks); it was not imported into a board. Android resolves this
  MIME to Pipe & Wire. Cause is not established; do not broaden generic handlers.
  Jeremy authorized a rollback to preserve the working flow. Only the unverified
  singleTask launch candidate was reverted to the previous singleTop/empty
  affinity; other work remains. Backup: `.dart_tool/rollback_dec7/`. Debug build
  passed and packaged old settings were verified. No phone install performed;
  the prompt still needs checking after the manual Android Studio rebuild.
  Follow-up: Jeremy confirmed the download prompt persisted after that rollback.
  An older Box Layout attachment opens Android's chooser without PW. Read-only
  intent inspection identified Messages' proxy URI ending in .txt and text/plain
  MIME for that chooser, outside the existing binary/PW filters. Jeremy then
  explicitly stopped further work and requested reverting. No new text/plain
  handler or reader fallback was added; leave this unresolved/parked.

- [ ] **December 7 worker/report phone check:** select worker G, assign a task
  to that same profile name, mark it Completed, use My Assignments → Send Update,
  and choose the foreman in Messages. On the receiving board, save the Crew
  Report and explicitly Apply Changes under Foreman → Received Reports. Existing
  code supports this; a completed task is not automatically transmitted.
- [ ] **Consider — streamline crew contact/group sharing:** Jeremy asked about
  workers entering their own phone number and sending one current-job update to
  the whole crew. Current profile stores name/job/selected role locally; it does
  not identify the person by phone number. Optional numbers are editable in the
  foreman's roster; profile self-entry and automatic recipient population are
  not implemented. Candidate UX: My Profile phone field, current-job crew/foreman
  contacts, and Messages drafts addressed to the foreman or the current crew.
  Group PW file delivery still needs testing with a file-capable group; recipients explicitly
  import, rather than live sync. No messages sent or new group feature built.

- [ ] **December 7 Motorola Messages return check:** Jeremy reports returning
  to Messages sometimes brings Pipe & Wire forward again after receiving Job
  Updates/Crew Reports. He confirmed this is Android. The current read-only
  task snapshot showed Messages alone, so the stuck state was not captured.
  The singleTask/default-affinity candidate was subsequently rolled back at
  Jeremy's request after the download-only report. Current source/APK restores
  singleTop/empty affinity. Neither causation nor a fix for the task-return issue
  is confirmed; do not reapply the candidate without further runtime evidence.
- Job Board exports now use `job-update.pw` and `crew-report.pw`; unique packet
  IDs remain inside for duplicate protection. Existing attachments keep their
  old names. 10 focused Flutter import/packet/change checks pass. Google Messages'
  Unsupported file preview label is separate and is not claimed fixed.

- [ ] **December 7 two-phone Crew Report application:** Jeremy received an
  attachment on iPhone and saw Import Crew Report, saved it, then saw a roster
  and task list. This confirms report reception/save, not automatic task or
  roster application. A report saves first; Foreman → Received Reports exposes
  Apply Changes only when structured changes exist. Message-only reports have
  no Apply action. Job Update instead replaces the board/roster after a separate
  Replace board confirmation. Local wording now distinguishes the two report
  cases and identifies the Apply path. Verify one known changed task on iPhone
  before/after explicit Apply; do not reopen the accepted Box Layout transport.
  Mac native changes still need transfer before cross-machine merging.
- [x] **Job Board forms:** wait for dialog dismissal before releasing task and
  daily-note text controllers. The updated `job_board_actions_test.dart`
  checks pass for task edits, completion and reopening, and daily-note edit,
  cancel, delete and reload.

- [ ] **Check:** current worker assignments, dated-task reopen/calendar behavior,
  long text and dictation on the installed build. Earlier confirmed clipboard,
  scrolling and local recall do not need to be treated as new defects.


- [ ] **Consider later:** Needed/Order and inventory sharing, receive/use/return
  tracking, work packets, shared crews and hosted sync. Existing local/manual
  file exchange is separate; these are product decisions, not beta prerequisites.

Details when needed: [Job Board plan](JOB_BOARD_PLAN.md).
Two-phone exchange and native file opening are in Release Work.

## Code

**Closed for now:** Jeremy accepted the November 28 shared-neutral/Code pass.
New/reset Pipe/Box Fill and Feeder work counts neutrals without a popup; verified
CC exclusions and saved choices remain. No further Code feature work today.
December 4: general iPhone appearance accepted; the narrower-than-needed content
cards are the specific visual adjustment in the short list above.


- [ ] **Later verification:** phone readability/navigation of revised pages, especially the
  shared dwelling/service topics. Content edits are already implemented.


- [ ] **Later verification:** the remaining recorded direct 2023 source rechecks and Table C.9
  comparison. Use [Code review details](CODE_CONTENT_TODO.md) for exact references;
  do not repeat the whole content rewrite.

## Website / YouTube

The actual website is deployed privately at pipeandwireapp.com. The large logo
is fixed; WEB and YouTube destinations are connected. Remaining work follows.

### Email updates

- [ ] **Build:** connect Notify me to a real signup destination. Store subscriber
  emails, show success/failure clearly, and optionally notify Jeremy of new signups.
  Get updates currently scrolls to the form; the form does not save/send emails.


- [ ] **Build:** choose how launch/version emails are sent, including signup
  confirmation and unsubscribe. Collecting signups and sending announcements
  are separate pieces; neither is implemented yet.

### Photos, videos and featured work

December 20 rollout idea: add a Submit a video / photo page at pipeandwireapp.com. Visitors will access submissions directly on the website. Use the existing Cloudflare deployment for a server-side intake endpoint, with private R2 storage, short-lived upload URLs, limits and server-validated Turnstile. Collect a contact address, credit name, optional job description, and explicit permission to review, edit and feature the media. Keep submitted media private until Jeremy reviews it and chooses whether to publish on YouTube. Plan as website work after the app beta; no public upload endpoint is enabled yet.

- [ ] **Build:** create a website submission page with private photo/video intake. Include contact/credit name, a short
  description and permission to feature/edit the submission on YouTube/website.
  Decide storage, file-size limits and the inbox Jeremy will review.


- [ ] **Build:** review submissions before featuring them. Jeremy chooses clips,
  adds commentary and credits the contributor; uploads do not publish directly
  to the YouTube channel. First-release scope versus later update is undecided.

### Store links and wording

- [ ] **Release link:** replace Google Play and App Store placeholders with the
  real listing URLs once available, and check both on phones. They currently
  point to # and do not download the app.


- [ ] **Review:** polish website/app wording for launch. Match descriptions to
  actual available tools and clearly label unfinished signup/store/upload actions.

### YouTube content

- [ ] **Create:** approximately 9–10 screen-specific walkthrough videos, expanding
  as needed for the actual screen list. Start with saving/sharing PW files, Rack
  Builder, Box Layout and the main calculator workflows. Plan each video's steps,
  record, edit and organize the channel with clear titles/playlists/thumbnails.
  Maintain the exact per-screen video URL mapping for the help-dialog actions.


- [ ] **Create:** real jobsite demonstrations and selected user-work videos with
  commentary and contributor credit. Decide recording/editing and publishing flow.

These items are recorded scope, not automatic requirements before the next
iPhone checkpoint. Publishing/distribution verification stays in Release Work.

## Miscellaneous — decisions, not release blockers

- [ ] **Review:** PW phone-icon candidate has been refined and integrated locally
  November 29. Check its small home-screen appearance before accepting final
  artwork; native installation/iPhone verification is in Release Work.


- [ ] **Consider:** review one recording and plan short narrated tool videos;
  decide cursor/tap cues, microphone and editing approach before a full series.


- [ ] **Consider later:** Box Layout tips-renderer consolidation, desktop/web
  versions and the larger Lighting/Underground/Material ideas in [Future](FUTURE.md).


- [ ] **Consider later:** original Code illustrations/charts for pull-box sizing,
  service/feeder bonding and box-fill examples. The current Code pass is closed;
  do not copy the Code Check book's artwork.

## How to use this list

Choose one tool or decision at a time. When something is finished, move its
summary to Completed. When it is deliberately postponed, keep it marked
Consider later or retain its detail in the linked plan. Do not interpret the
number of ideas here as the number of jobs required before an iPhone test.
