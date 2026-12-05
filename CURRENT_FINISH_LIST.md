# Pipe & Wire — Pending

Updated December 5, 2026. Organized like the main menu, plus Website / YouTube.

[Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md)

Only unfinished checks, improvements and undecided ideas belong here.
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
- [ ] Angle Finder: keep both lower frame corners above the iPhone home-indicator
  safe area. Implemented locally with a fixed safe-area frame and internal scroll
  fallback for short phones; awaits device review. Sensors are a separate check.
- [ ] Digital Reference Hub: correct lower frame clipping on both sides while
  retaining useful content scrolling. Safe-area fix implemented; awaits device review.
- [ ] Power Hub Ohm's Law and AC Lab: compact the initial diagram/controls so the
  main content and answer fit more comfortably on medium/small phones. Explore a
  small two-line 'Show work' button within the diagram/load-phase panel instead
  of the separate full-width row. Implemented as a compact two-line action beside
  the answer; modestly larger Ohm's Law circles and tighter AC selectors preserve
  more diagram space. Medium-iPhone full-panel checks and small/larger-text flows
  pass; awaits physical review. Motor scrolling is unchanged.
- [ ] Code: widen the content cards to use more of the available phone width,
  retaining side padding. Index/topic margins reduced locally to 8; awaits phone
  review. Content and other visual behavior remain accepted.
- [ ] Main-menu navigation: Jeremy reported a distracting moving strip at the
  left edge on iPhone. Deferred section collapse until the next screen covers
  the menu, keeping the outgoing card/logo geometry steady. Native transitions
  are retained; verify the artifact on the next iPhone build.

PW/iPhone file opening and the Mac CocoaPods/project-path mismatch remain separate
open work in Release Work. Jeremy prefers to defer returning to that setup for now.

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


- [ ] **Check:** Hub Edit Step Cancel/Save behavior, downstream Review notices
  and material additions/subtractions; completed-90 Show/Hide Measurements.


- [ ] **Consider later:** further branch drawing refinements, multi-stick kicks,
  combined bends on one stick and pull-box sizing. Current accepted visuals stay closed.

### Shared bender questions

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

No pending layout change. Feet - Inch - Fraction's revised arrangement was
accepted November 29; Triangle keeps its existing layout.

### Box Layout

- [ ] **December 4 phone check:** resize a manually edited expanded layout from
  24 to 36 inches: the row recenters while preserving its existing spacing; shrink
  it again and check Undo. Confirm portrait stays locked after visiting/leaving
  Angle Finder and returning to Box Layout or another tool. Both fixes are local
  and tested, pending a device update.

- [ ] **December 3 — Distribute Between phone check:** select exactly two endpoint
  conduits in the expanded view. Preview Equal clear gaps / Equal center-to-center;
  check the endpoint positions and pipes outside the range stay unchanged. Cancel
  changes nothing; Apply moves only the middle conduits; one Undo restores them.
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
  size plus reference → center distance; the side dimension includes the pipe
  number. Check From BOX BACK / STRUT FACE / WALL. Each green bottom depth mark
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

- [ ] **Build:** connect the app's UPLOAD button and a website submission page
  to the same private photo/video intake. Include contact/credit name, a short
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
