# Pipe & Wire — current finish list

Updated November 26, 2026. Use the priorities immediately below for the first invited beta; older dated sections are working history.

## November 26 evening — stop feature work; prepare the iPhone handoff

This is the current checklist for tomorrow, November 27. Jeremy has closed the
Box Design / Box View feature pass and is doing one final observation-only
walkthrough. Do not add more features or reopen accepted Rack Builder/Box Layout
work. Fix a newly reproduced blocker separately. Checked means implemented or
specifically confirmed below; it does not mean every physical-device check passed.

### Completed — keep closed

- [x] Final Options cleanup: silver-bordered menu with separators, ordered
  Splice → Pass through → Connect to device → Wire color → Disconnect → Assign
  circuit. Removed duplicate Undo/Redo, Cancel changes, Select circuit, pipe
  details and device controls from this menu. Diagram Undo/Redo and Show/Hide
  remain directly available; tap the device to edit its symbol. Phone look pending.
- [x] Final counting defect corrected: Box View percentage/volume now previews
  confirmed splice-to-pass-through changes immediately, before Done. Undo/Redo
  and Cancel restore the corresponding draft/saved total; Done commits inventory.
  Regression verifies a 2.25 in³ reduction, visible percentage decrease and retained
  total after switching Details/Box View. Final physical phone check remains open.
- [x] Box View single-box editing: anchored vertical spacing/scrolling, consistent
  side connectors, vertical P1/P2 labels, organized splice placement and highlights.
- [x] Exact endpoint selection and stable rows through splice confirmation;
  unconfirmed color/circuit previews roll back instead of contaminating other wires.
- [x] Circuit/shared-neutral edits preserve connections; shared-neutral labels can
  show 1/3/5 and 7/9/11. Session drafts, undo/redo and styled reset are implemented.
- [x] Optional Light / Receptacle / Switch selection in Details; Show/Hide device,
  direct connections and splice pigtails. Direct device wires now go from their
  endpoint dots to side terminals without a manufactured center splice circle.
- [x] Explicit switch Feed / Switch leg 1 (pink) / Switch leg 2 (purple) choices;
  feed retains assigned color. Selections round-trip in files and appear in reports.
  These are diagram assignments, not a terminal-level three-way switch simulator.
- [x] Direct entering/device wires and outgoing switch legs count once; inside-only
  pigtails add no conductor allowance. Calculator/export regression covers these.
- [x] Simple panel-name keypad, dash/slash beside M, styled input dialogs and a
  docked splice-review panel that leaves the diagram vertically scrollable.
- [x] Main pipe swipe switching, chevrons, multi-pipe swipe hint, working +/− targets,
  enlarged pipe/box graphics, collapsed hints and voltage-specific color swatches.
- [x] Shared PW menu on Pipe & Box Fill, Box Design, Rack Builder and Box Layout;
  editable files, local recall and PDF preview/share/print are implemented.
- [x] Shared tips migration across the eight remaining bending/fill screens is
  implemented. Box Layout renderer consolidation stays deferred.
- [x] Back-to-Back keypad safe-area repair and voltage-drop wheel/cue changes are
  implemented; physical feel/clearance acceptance remains separate below.
- [x] Rack Builder current feature/visual pass accepted November 22; Android rack
  restart/reopen and Rack Files access were explicitly phone-confirmed.
- [x] Box Layout current feature pass accepted; Android physical printing confirmed.
- [x] Load Calculator standard-method/panel and Job Board UI/help feature passes
  implemented. Cross-device acceptance is still open.
- [x] Android build-tool/built-in-Kotlin and sensors_plus migration implemented;
  earlier successful APK build recorded in BUILD_COMPATIBILITY.md. No new APK or
  iPhone build was made during this checklist audit.
- [x] Latest targeted device/file/perimeter run: 19 tests passed
  (.dart_tool/switch_leg_final_test.log). Earlier splice/selection run: 55 passed
  (.dart_tool/confirm_splice_full.log). Separate runs, not a fresh whole-app pass.
  Scoped analysis found no errors; existing file/report style notices remain.
- [x] Today's requested list reconciliation is complete. No application source,
  dependencies, Git commits, pushes or installations changed during this audit.

### Tomorrow night — do these in order

1. [ ] Record the outcome of Jeremy's final Android Box View walkthrough. If there
   is no work loss, wrong-wire splice, blocked connection or incorrect count, keep
   the feature frozen. Cosmetic ideas go to a future update.
2. [ ] Prepare one reviewed Git checkpoint. Current local HEAD is e9ee02d; the
   checkout contains substantial later tracked changes and untracked code/tests.
   Include required Dart modules, native files, assets and dependency locks;
   separate generated output/recordings from source. Preserve unrelated edits.
   Review before staging; no blanket add or push is authorized by this audit.
3. [ ] Sync that checkpoint to the Mac, preserving its working CocoaPods setup.
   Build/install the current app on the iPhone. Use BUILD_COMPATIBILITY.md's
   October 15 migration as the baseline, not older upgrade instructions. Native
   changes require a full build; hot reload cannot validate native file handling.
4. [ ] One short iPhone smoke pass: home/menu, Box View, Rack Builder, Box Layout,
   Load Calculator and Job Board; check keyboard/safe areas, speech/microphone
   and Angle Finder/Level sensor permission/readings. Check normal/larger text.
5. [ ] Verify save/reopen and exchange using two current builds: Pipe/Box Fill,
   Rack and Box Layout .pw, then Job Board/update/report repeat import and restore.
   Check cold-restart local recall and PDF share/print preview separately.

### Still open — release work, not another Box View feature pass

- [ ] External attachment opening: Android has no VIEW filter and iOS no document
  type declarations in this checkout. In-app Open File exists. Implement and test
  cold/warm native attachment routing before promising tap-to-open .pw attachments.
- [ ] Cold-restart/reopen a saved Load Calculator panel and Box Layout memory on
  current builds. Rack Hub Edit Step/material changes and remembered setup/A-B-C
  phone checks remain where not explicitly confirmed.
- [ ] Finish the outstanding short phone checks: voltage-drop Length/Load feel,
  Back-to-Back Klein/CLR and bottom keys, Segmented 16-inch radius / 7/8-inch strut
  and Show All Marks, Box Layout compact/larger-text toolbar. Do not redo accepted
  rack visual work to satisfy historical duplicate checkboxes.
- [ ] Power Hub supported numerical/invalid-input audit and AC Lab names/units.
  The frequency helper still uses X/(2πL); resolve its intended label/inputs.
  Keep unsupported choices unavailable; broader AC Lab features are deferred.
- [ ] Code reference: revised content is implemented, including Neutral-Ground
  Bond. Remaining work is physical readability/navigation, direct 2023 source
  rechecks recorded in CODE_CONTENT_TODO.md and the Table C.9 comparison.
- [ ] Website/working WEB and feedback destination, home-link phone acceptance,
  version/build numbers, signing, privacy/store details and invited beta setup.
  pubspec.yaml is still 1.0.0+1; no release readiness is implied by this audit.

### Deferred — leave out of this closeout

Multi-box tracing; automatic new conduit/switch-leg creation; full three-way
terminal simulation; exact per-device/pigtail gauge entry (current yoke sizing
uses largest box wire conservatively); new logo/launcher integration; box catalog
presets; calculator display/keypad experiments; tutorial production; desktop/web
builds; broader AC Lab, optional dwelling/2026 methods and formula refactoring.

### List audit map

| Records | Reconciled result |
| --- | --- |
| TODO.md; CURRENT_FINISH_LIST.md | This evening checklist controls; older queues are dated history. |
| RACK_BUILDER_TODO.md; RACK_BUILDER_HISTORY.md; CONSTRUCTION_HUB_HANDOFF.md | Accepted feature pass stays closed; explicit remaining device/file checks only. |
| BOX_LAYOUT_PLAN.md | Accepted scope/Android print closed; compact iPhone and exchange checks open. |
| POWER_HUB_PLAN.md; FORMULA_ENGINE_PLAN.md | UI implemented; numerical/AC Lab audit open; shared-engine refactor deferred. |
| LOAD_CALCULATOR_PLAN.md; DWELLING_PRACTICE_WALKTHROUGH.md | Standard-method feature pass closed; restart/panel/practice device checks remain unclaimed. |
| JOB_BOARD_PLAN.md; JOB_BOARD_HANDOFF.md; JOB_BOARD_FEEDBACK.md; JOB_BOARD_INPUT_PLAN.md; CREW_FILES.md | Implemented local/manual exchange workflow; real two-phone/native acceptance open. Future collaboration ideas are not beta requirements. |
| CODE_CONTENT_TODO.md | Content edits done; retained source/readability checks still open. |
| BUILD_COMPATIBILITY.md; COMPATIBILITY_TODO.md; COMPATIBILITY_PART_TWO_TODO.md; SCREEN_VIEWABILITY_HANDOFF.md | Existing migration recorded; current Mac/iPhone verification pending. Older SDK/layout prescriptions do not override current code. |
| GREENLEE_881_AUDIT.md; GREENLEE_LAYOUT_COMPARISON.md; OFFSET_FORMULA_AUDIT.md; SEGMENTED_90_MATH_AUDIT.md | Retain sourced math/fit limits and open physical checks; no new bender research pass. |
| FUTURE.md; LAYOUT_GUIDELINES.md; README.md | Future ideas/design references, not additional completion gates. |

Everything below is retained implementation history. This evening section takes
precedence when an old unchecked entry duplicates completed work.

## November 26 — current focus after the morning phone review

### Final bounded polish — implemented, phone acceptance pending

- Device-fill audit: an entering wire terminated directly on a device counts
  once; an outgoing switch leg also counts once. Separate spliced entering
  ends each retain an allowance. Only a pigtail wholly inside the box adds no
  conductor allowance, and it must not be entered in pipe inventory. Device
  links already distinguish direct/pigtail and do not create inventory wires.
  Dialog/report text now makes this explicit. Actual calculator/export tests
  cover direct receptacle wires, splice+pigtail, and switch line/leg. Yoke
  sizing still uses largest box wire conservatively; per-device/pigtail gauge
  entry and automatic switch-leg/conduit creation remain outside this release
  cleanup. Add each switch leg to its actual pipe and use Connect to device.
- Splice confirmation now keeps endpoint rows fixed throughout editing, not
  only during the temporary preview. Done performs the planned reorganization.
  The regression continues through Splice and checks both wire IDs and row
  positions, including when pipe setup already started the editing session.
- Dense wire-end taps resolve to the nearest visible endpoint even when the
  finger-sized controls overlap at fitted zoom. Preview assignments no longer
  reorder the display rows before a connection is confirmed. Regression covers
  first/second/third right-side wire selection at two crowded zoom levels and
  verifies only the intended wire changes color/circuit.
- Automatic circuit/color inheritance is now a temporary connection preview.
  Deselecting/tapping blank space, Back, Done without connecting, and leaving
  the screen restore original assignments; PW saves and undo history exclude
  unconfirmed previews. Splice/pass-through confirmation commits the preview.
  Loose same-panel ends can be reassigned by a new source, recovering stale
  labels left by the earlier behavior without changing confirmed connections.
  Panel entry uses a fixed label and places dash/slash beside M in the simple
  keypad; other users of that keypad retain their existing blank keys.
- Same-side splice members now enter the central point on separate inlet rows;
  the device pigtail leaves between them, removing the apparent neutral trunk
  crossing. True reciprocal pass-throughs use outer side lanes, with opposite
  sides joined along a bottom corridor. Device symbols reserve clearance above
  those corridors. This changes drawing paths only, not splice membership,
  pass-through use, device links or fill calculations.
- Latest reported defects: explicit same-panel neutral joins combine their
  shared circuit labels instead of splitting them into single-end groups;
  different named panels get a specific message. Joining a device-connected
  wire preserves its branch as a pigtail. Undo/Redo are visible at the upper
  right of the diagram and remain in Options. Reset rebinds with the workspace
  controller, clears saved/draft connections and history, and uses the styled
  confirmation. Device terminals use neutral-left/hot-right side entry for all
  symbol types. Drawn-wire taps have a wider target; end selection remains
  immediate. The collapsed multi-pipe hint explicitly mentions swiping.
- Panel names use the simple custom-bender AlphaInputKeypad with the green
  confirm key; clipboard/voice tools stay on the Job Board screens. Circuit,
  neutral, setup and device editors share bordered dialogs with readable white
  labels and actions. Tap a drawn wire (or hold its end) to review its splice,
  device destination or unbroken pass-through; ordinary end taps still select
  wires for editing. This is the final bounded cleanup before release checks.
  Device runs now use separate perimeter lanes just inside the grounds: neutral
  on the left, hot on the right, with the center reserved for splice routing.
- Final phone-pass usability: dashboard pipe/box graphics enlarged by up to 20%
  within the available column width; subtle top/bottom chevrons indicate pipe
  swiping. Pipe setup uses three direct color swatches for the selected voltage.
  Receptacle drawing connections enter neutral on the left and hot on the right.
  Splice review is a bordered gradient panel below the diagram with grouped
  actions; the highlighted diagram remains available for vertical scrolling.
- Circuit/color edits now relabel existing splices and continuous pass-throughs
  instead of disconnecting them, including pipe setup and selected wire edits.
  Device destinations remain attached. Direct device wires now connect from
  their endpoint dots without a center junction; pigtails retain the actual
  splice point. Shared-neutral details name the full circuit set, connected
  pipe ends and device pigtail so an onward splice is distinct from an unbroken
  pass-through. Check the 7/9/11 neutral plus receptacle example on the phone.
- Small device boxes now offer Show device / Hide device beside Fit. Larger
  labeled Light, Receptacle and Switch symbols are optional; tapping a symbol
  changes its type. Details also offers a type dropdown under Devices
  (switches/outlets), one per device, before opening Box View.
  Select a wire and use Options → Connect to device, or use
  Connect to device on a splice to draw a pigtail. Undo/disconnect are supported.
  Hiding preserves destinations and fill totals. PW files/reports retain the
  links; the new file version reads older files. Check these on the phone, then
  freeze this single-box feature and continue the Mac/iPhone release checks.
- Shared-neutral editing now offers a multi-select circuit grid instead of the
  hidden one-at-a-time append switch. Select 1/3/5 together; the full set appears
  on the neutral splice, its detail rows, pipe setup's Neutral sharing summary,
  and exported files/reports. Access it through a neutral splice's Circuit / panel
  button, or select a neutral end and use Options → Assign circuit. Relabeling
  includes existing connected neutral ends and preserves splices/pass-throughs,
  conductor allowances and the separate CCC/derating setting.
- Box Design's PW menu now stays on the left beside Back, balancing Reset/Info.
- Main dashboard pipe: swipe up for the next pipe, down for the previous one;
  tap still opens Pipe Dashboard. H/N/G edits the displayed pipe. Switching does
  not add/remove pipes or wrap at either end; the expanded hint explains it.
- Unassigned hot wires start tan. Assigned circuit/manual colors, neutral
  white/gray and green grounds retain their existing roles.
- Splice drawing order follows connected endpoint heights rather than creation
  order, with nonoverlapping vertical placement. Done returns to the fitted
  overview. This changes drawing positions only, not group membership or fill.
- Selected routes/endpoints get a stronger white halo and the splice-details
  popup no longer darkens the diagram with a modal overlay.
- P1/P2 markers are stacked vertically in white inside 20-by-44 connectors.
  Both sides use the same solid shape; wires meet the inner edge and grounds
  retain their perimeter path. The anchored vertical-only zoom stays in place.

### Acceptance and release order

1. **Accept the Box View correction on the phone.** This draft replaces uniform
   canvas magnification with vertical spacing and vertical scrolling. Pipe mouths,
   wire origins, endpoints and touch regions share one viewport layout; their X
   positions stay fixed. Grounds follow the perimeter to a fixed corner splice.
   Assigned splice labels show circuit numbers (shared groups show 1/3/5), with
   panel details still available by tapping. Pinch, +/−, mouse-wheel scroll and
   reopening the view are covered; the actual phone feel still needs acceptance.
2. **Finish the Pipe & Box Fill walkthrough.** Check quick splicing versus pipe
   setup, switching back between the two four-button rows, pass-through, and
   retention after visiting Pipe Dashboard. The hint now names the available
   next step; an extra selected end gets a specific pass-through message. Keep
   larger flow redesigns on hold until this draft is reviewed. Also close the
   remaining Length/Load voltage-drop flick-feel check.
3. **Prepare the reviewed Git checkpoint for the Mac.** Review tracked changes,
   untracked source/assets, tests, dependency locks and both native platforms.
   Preserve the Mac's working CocoaPods setup. Then sync/build and install the
   current iPhone build. No new commit, push or Mac transfer has been performed
   as part of this viewport correction.
4. **Test PW files on two current builds.** Android ↔ iPhone editable-file
   save/share/open for Pipe & Box Fill, Rack Builder and Box Layout; verify IDs,
   circuits, shared neutrals, splices and counts. Check cold-restart local recall,
   in-app Open .pw, native attachment opening on cold/warm launch, PDF share and
   print preview separately. Job Board/report exchange also remains on the
   cross-device acceptance list. File-menu implementation is done; physical
   Android/iPhone transfer acceptance remains pending.
5. **Complete the bounded release checks.** iPhone safe areas/keyboards,
   microphone/sensor permissions, saved Load Calculator/Box Layout reopening,
   and the existing Back-to-Back/Segmented/Box Layout phone checks. Finish the
   supported Power Hub calculation/invalid-input audit and remaining code-content
   review, then website/feedback destination, signing/versioning and invited beta.

**Stopping point:** freeze the optional single-box feature after acceptance.
Rack Builder's accepted work stays closed unless a new defect is found. Logo
concepts are saved under output/branding; launcher integration, multi-box tracing
and terminal-by-terminal device simulation remain deferred.

## November 26 — earlier release stopping point (working history)

1. **Phone-review this reliability draft.** Confirm visible +/− controls, collapsed
   hints, anchored vertical Box View, app text entry, and retention of circuit
   assignments and splices when leaving/returning. Fix reproduced failures that
   lose work, change counts or block ordinary use. Do not add more planner features.
2. **Freeze the current single-box feature set after acceptance.** Keep it optional.
   Selected splices now brighten their routes, source pipes and endpoints, and
   frame the selected connection. Fit returns the overview; tapping blank space
   restores normal visibility for all wires at the current zoom.
   This is enough visual polish for this pass.
3. **Return to the remaining finish/release checks.** Resume the agreed phone
   checks and supported-calculation audit, local save/reopen verification, then
   the reviewed Git/Mac/iPhone checkpoint and beta walkthrough. Rack Builder's
   accepted pass stays closed unless a new concrete defect is reported.

### Completed in this draft

- Shared **PW** file-menu button added to Pipe & Box Fill, Box Design, Box Layout
  and Rack Builder. Box Layout's expanded Print/Share control uses the same PW
  button. PDF preview/print/share now uses one common screen.
- Pipe & Box Fill supports editable `.pw` sharing/opening plus local save/recall
  (ten recent snapshots). Files preserve stable pipe/wire IDs, wire properties,
  shared neutrals, panel/circuit/color assignments, splices, pass-through pairs,
  box accessories and voltage-drop inputs. Imports validate inventory and links;
  results are recalculated on reopen. Crew Files can also open this file kind.
- Pipe/box PDF includes current totals, per-pipe inventory and connection lists.
  Exporting from visible Box View also includes its current diagram on a separate
  printable page. Rack PDF lists project materials and committed stage results;
  existing rack/layout editable file behavior stays in place.
- **Phone handoff still required:** tap PW, share/reopen a `.pw` on Android, then
  check Print / Share PDF with the actual phone share sheet and print preview.
  This is the final authorized feature before returning to release checks.
- Dashboard +/− hit regions now share the FittedBox coordinate space with their
  visible buttons. The old independent overlays could drift onto the opposite
  action. Tests tap the visible + ten times at both screen sizes and verify one
  addition each time; the visible minus removes exactly one pipe.
- Main +/− sit at the wire-count height, with whiter glyphs. New-pipe hints remain
  collapsed, including after returning from Pipe Dashboard. Expanded text no
  longer repeats the short ready/add-wires headline.
- Conduit mouths stay fixed to the left/right frame walls while zooming. The
  interior pans vertically; pipe-entry drags also scroll vertically. Wire origins
  track the fixed mouths. Each explicitly assigned shared neutral stays after
  its hot group (1/3/5 + N, 7/9/11 + N, then 2/4/6 + N); ambiguous pairings are not
  guessed and conductor counts do not change from display ordering.
- Panel names use JobInputField's app keypad. Android Back/barrier dismissal of
  setup keeps edited assignments in the working draft; explicit Cancel discards
  that dialog's changes. Existing neutral pair choices restore when reopening.
- Connection drafts checkpoint after changes. Regression: splice, leave without
  Done, visit Pipe Dashboard, return, and save—the splice survives. Existing
  saved counting and pass-through behavior remain covered. This is current
  calculator-session retention; explicit PW save/share now also supports reopening.

Seventeen focused checks passed for controls, anchored zoom/pan, custom keypad,
draft retention, shared-neutral ordering, connection counts and focus visibility.

### Deferred expansion

- **Multi-box/run planner:** optional tracing of conduits to downstream boxes,
  circuits/home runs and final outlets/lights, including load/device notes.
  Preserve room for this later; do not build it in the current release pass.

## November 25 — compact controls and persistent Box View (phone review pending)

Box View uses four equal bottom tiles: Voltage, Method, Pipe, Set up. Selecting
a pipe highlights Set up. Applying setup opens the second four-tile page:
Splice (or selected Pass through), Options, Back, Done. Undo/Cancel and advanced
wire actions live in Options. Voltage limits hot color menus to black/red/blue
or brown/orange/yellow. The compact top readout shows box name and percent full;
the detailed volume remains available. Fit aligns conduit entries to the wall.

Details/Box View switching keeps the live workspace mounted. Returning from the
main dashboard restores the current view, workflow, selected pipe, draft,
selection, undo snapshots and zoom, while accepting inventory updates. The app
bar Reset Box View action clears connection setup with confirmation and preserves
pipes, wires, devices and long-loop allowances. Details no longer has the
Pull-through wires row; that connection option stays in Box View.

Main pipe +/− visuals are smaller, transparent and inset, with 44px touch areas.
Voltage Drop uses the same title font size as Derating. Both neutral choices
start unchecked in the initial dialog and CC editor; existing wire flags remain
unchanged until edited. The first additional pipe can open tips once; subsequent
pipes do not reopen them. Main and Box View tips show a live one/two-line topic
hint with a chevron; expanded text supplies the explanation.

Nineteen focused checks passed, plus final state/neutral cleanup checks. Reusable
view/state modules are analyzer-clean. Phone review is next; device/pigtail work
remains deferred.

## November 25 — guided Box View flow (phone review pending)

Replaced Edit connections and the scrolling action strip with numbered Voltage,
Method (By color / By circuit), and Pipe controls, followed by Set up. A selected
pipe highlights red in the drawing; tapping the pipe also opens its setup. The
setup dialog uses the chosen method without asking again. Short-screen controls
use one setup row, with Set up immediately below the drawing.

The bottom of Box View now shows a live one/two-sentence next-step prompt instead
of the long Show tips content. Details retains its existing info controls. Wire
ends are directly selectable; after matching ends are selected, Splice is the
default action. Its arrow offers Pass through explicitly. Starting another
connection returns to Splice. Undo, Cancel and normal-size Done stay visible in
the stationary bottom row; the large Box View Done footer is removed. Done saves
and stays in Box View; the normal back arrow returns to the main dashboard.

Fourteen focused checks passed, including real bottom-prompt updates, default
splice/alternate pass-through, optional panels, Undo/Cancel/save, fill counts,
fixed zoom frame and compact layouts. Final labeled-control checks also passed.
No device/pigtail changes in this pass.

## November 25 — fixed-frame Box View (phone review pending)

Box View now uses the available width and height without the second bordered
card or an outer content scroll. Details/Box View stay above the drawing, along
with a compact box-size/fill readout. The colored box frame stays fixed; only
the internal schematic pans and zooms. Pipe groups spread through the taller
interior. The voltage dropdown is replaced with a tap-to-switch 120/208V ↔
277/480V button below the frame, beside zoom and Fit. Editing actions sit in one
horizontal toolbar below that, with a visible scroll thumb; Splice and Pass
through are first. Tips remain outside at the screen bottom. Details keeps its
existing controls and card. Device enlargement/show-hide/pigtails are deferred.

Fourteen focused checks passed across layout, inventory, color/circuit setup,
splice/pull-through counting and Details. Follow-up spacing checks passed on
both viewport profiles and the real Box Design connection flow. View modules
are analyzer-clean. Phone review is next.

## November 25 — quicker Box View setup (phone review pending)

Edit connections, then tap a pipe for one By color / By circuit setup window.
Colors require no circuit numbers; panel names are optional. Circuit setup can
explicitly pair a neutral with a hot, including a shared neutral. Selecting a
configured wire then an unassigned matching end copies its color/circuit/panel;
quick color mode also recolors color-only ends. Tap blank space to start over.
Different assigned panels/circuits stay separate. Splice and Pass through still
use the existing counting engine; Done saves and Cancel discards the draft.

Splice points contain H1/N1-style labels and open panel/circuit details when
tapped. Other connections dim while one is focused. Grounds automatically draw
along the edges to a corner splice, with a Ground bar drawing option. That option
does not create terminal allowances or change inventory. High-voltage neutrals
draw gray. No dragging; routes use separate lanes, though crossings remain possible.
Metadata and the drawing still belong to the current calculator session.

Eight focused checks cover both setup paths, color inheritance, later circuit
assignment, separate panels with the same circuit number, four-pipe layout,
ground drawing, Undo/Cancel, and existing pull-through volume behavior.

## November 25 — main dashboard pipe controls

Added +/− beside the main pipe graphic, with separate 44px touch targets.
On short screens they sit directly below the circle to avoid overlapping.
Adding copies the active size/type, selects the new empty pipe, and opens tips
with its number, size/type, destination box, and wire-entry guidance. Removing
a populated pipe asks before deleting its wires; the last pipe stays available.
Dashboard controls remain, with larger invisible touch regions and the accepted
circle/selector geometry preserved. Two screen-size widget checks cover main
add/remove, preserved wires, dashboard edge taps, and unchanged layout positions.
Phone touch review pending.

## November 25 — circuit-based Box View prototype

Reused the Digital Reference Hub's existing phase tables through shared
circuit_phase_colors.dart: 120/208 black/red/blue, 277/480 brown/orange/yellow,
conventional paired circuit-number rows repeating through the reference's 42
positions. Reference Hub and Box View consume the same palettes. These are
selected reference presets, not inferred site voltage or automatic neutral rules.

Box View uses the available frame as a grid with short inside conduit entries,
initial straight wire ends, stable wire IDs and consistent H/N/G ordering. Explicit
circuit assignments then order wires by circuit and role; shared N/G labels may
contain more than one circuit. Existing neutral CCC flags are unchanged. Pinch/pan,
zoom +/− and Fit are available. Edit connections exposes Assign circuit, Select
circuit, Splice, Pull-through, Disconnect, Undo and Cancel. Select circuit groups
only known assigned hot/neutral entries; grounds stay explicit. Unassigned mixed
roles, conflicting circuit groups, long loops and invalid pull-through pairings
are blocked rather than guessed. Circuit-level connections are split by role and
assignment, not joined hot-to-neutral.

Done commits the draft and arranges labeled S splice junctions / T continuous
routes. Splices preserve entering-wire allowances; valid matching pull-throughs
use the existing shared conductor-count calculation. Actual inventory is unchanged.
Cancel, switching to Details during a draft, and Undo preserve the prior committed
state. Legacy pipe-tap pull-through edits remove conflicting splice drawings.
Distinct splice nodes and separate continuous routing lanes are used; line crossings
alone do not indicate connections. Pipe inventory is collapsed to keep the front
view quiet. Device counts remain tied to Details; device terminal wiring and
inside-only pigtail drawing are not added in this prototype.

Assignments and splice sketches persist across view switches and reopening the box
within this calculator session, and clear on calculator Reset. They are not new
file-export/persistent-storage features. Nine distinct focused existing/new checks
passed across final runs (counting, circuit presets, explicit assignments, draft
Save/Cancel/Undo, real Done/live totals/reopen, empty conduits, zoom and compact
views). Rendered splice and pull-through previews were inspected. Phone interaction
and appearance acceptance PENDING. Circuit compatibility/protection is user-assigned;
this visual connection model does not certify a circuit design.

## November 25 — four-bend saddle field review

Follow-up: enlarged shared remembered-bender name and Change Bender text from
14/default to 16, semibold white. Seven focused remembered-setup/field-example
checks passed. Revised phone example (70-inch center, 16-inch obstruction length,
3 1/2-inch rise, 30 degrees, same CLR) reproduces A 87 9/16, B 80 9/16,
C 61 5/16, D 54 5/16. Jeremy explicitly confirmed the 115 1/2 entry is the required
finished run length; adding both offsets' shrink gives 117 3/8 straight-pipe length.
Pending wording clarification: the optional input currently says Total Pipe Length;
it should clearly distinguish requested finished run from available stock in a
future focused pass. No calculation changes made for this follow-up.

Reproduced Jeremy's 3/4 EMT custom Benfield #2 centerline example: CLR 6 5/16,
take-up 6, height 3 1/2, distance to center 37 1/2, obstruction length 30 1/2,
30 degrees, optional stock length blank. Current marks round to A 14 9/16,
B 21 9/16, C 55 5/16, D 62 5/16. Radius adjustment is half the developed
30-degree arc (R*theta/2), approximately 1 5/8, added to each half-width;
offset mark spacing is 7 and tangent shrink approximately 15/16 per offset.
This is not an added air-clearance margin or verified outside-conduit envelope.
No formula, take-up, gain, radius or shrink values changed in this pass.

Corrected lower four-bend schematic: larger measured distances appear farther
left from the fixed right-hand measuring end. Normal order reads D-C-B-A from
left to right; reversed feed order reads A-B-C-D. Numeric result/first-bend order
is preserved. Display/feed hint now uses the calculation's center-distance rule
instead of adding half obstruction length a second time. Centerline result tips
refer to the calibrated selected-angle center mark rather than telling the user
to use a notch. Fourteen focused field-reproduction/mark-order checks passed.

PENDING: phone review of four-bend labels; decide explicit user-selected height/
edge clearance and audit actual curved outside-conduit clearance before claiming
guaranteed obstacle clearance. A true developed-arc midpoint reference does not
shift merely because bender direction is reversed; the custom physical calibration
and actual springback/radius are not verified by this code review.

## November 24 night closeout — next-session focus

User stopped for the night. Latest Box Design refinements are implemented but
PENDING phone acceptance; do not mark them accepted or start another redesign.

1. Phone-review Box View: conduit stops at wall, lockrings inside, longer clean
   90-degree wire folds, four-conduit up/down grouping and larger centered device.
2. Confirm conduit-tap pull-through editing, live totals, Save/Cancel and unlinking.
   Check rectangular view buttons, independent view scrolling, outside bottom
   Show tips, and yellow at 70% / red at 90% (capacity validation unchanged).
3. Finish quick outstanding acceptance: voltage-drop Length/Load flick feel and
   expanded ranges; Back-to-Back bottom keypad clearance; Segmented 16-inch radius /
   7/8-inch strut and Show All Marks. Address concrete failures only.
4. If the above is settled, try the queued display-above-keypad layout on the
   Feet/Inch/Fraction calculator only, preserving calculations and key behavior.
5. Next larger work: prepare the reviewed Git checkpoint and Mac/iPhone handoff;
   then attachment-open / two-phone exchange and the remaining Power Hub audit.
   No commit/push, Mac build or exchange is claimed complete.

Already phone-confirmed: Ground minus, independent neutral settings, earlier Box
Design color treatment; Pipe Dashboard accepted as good enough for now. Latest
70/90 cues and Box View refinements remain pending. Rack Builder stays closed
unless a new issue is reported. No automation or overnight work requested.

## November 24 — short-list implementation pass

Latest Box View phone follow-up: tapping a conduit with two or more pipes now
opens pull-through editing focused on that pipe, with matching entries from other
pipes available and live fill updates on Save. The drawing stops conduit at the
outer wall, places lockrings inside, and uses longer nested 90-degree wire folds.
Top/bottom pipe groups alternate up/down; later groups route farther inward.
Device symbols are larger and centered. Details / Box View use the familiar
rectangular gradient buttons, with separate saved scroll positions. Show tips is
outside the card at the bottom of the screen. Box fill color cues are green below
70%, yellow at 70%, red at 90% in Box Design and the dashboard box; actual capacity
violation remains above 100%. Five focused diagram/control/counting workflows
passed across final runs; the four-conduit preview was visually inspected.
Phone acceptance of these latest refinements pending.

Latest simplification: removed the duplicate Conductor use / splices front-screen
button and explanatory paragraphs. Pull-through wires is now a compact row above
Devices: linked count plus Add (none linked) / Edit. Counting explanations and the
long-loop / wire-details action live in a collapsed bottom Show tips bar. Existing
info-dialog wording reflects this location. Details / Box View remain pinned at
the top of the card. Five focused controls/counting/view-switch checks passed
across the final runs; compact dialog control visibility was corrected in its test.

Simple live Box View: Details / Box View buttons now switch between the existing
controls and an open-box schematic. Actual pipe inventory is shown as short
conduit stubs alternating left/right, with individual H/N/G wire ends inside.
Additional pipes are arranged in rows. Existing device count appears as yokes
(up to four symbols plus an explicit remainder). Tap a conduit or its summary
to inspect actual wire sizes/material/insulation. Role colors are explained;
no assumed splices, terminal connections, entry-wall changes or calculation
changes. Details retains conductor-use/pull-through editing and accessories.
Four focused compact/enlarged-text/view-switching/inventory checks passed; the
diagram was inspected from a rendered preview. Phone appearance acceptance pending.

Pull-through simplification: Box Design now shows Pull-through wires immediately
above Devices when there are two or more conduits. Select wires opens a matching-
entry selector directly, with no conductor-type step first. A live summary counts
validated linked conductors once; Save/Cancel and unlinking preserve pipe inventory.
Long loops remain in the existing conductor-use editor and cannot be changed by
the simplified selector. The on-screen explanation distinguishes continuous wire
from separate spliced ends. Summary header wraps on narrow screens instead of
overflowing. Five focused checks passed, including one-conduit absence and a
360x640 two-conduit link/cancel/unlink workflow. Phone appearance review pending.

Box-fill counting review: inspected NFPA 70 (2023), 314.16(B)(1)–(6), printed
pages 70-195/196 (free viewer 198/199). Removed the incorrect zero-volume
pull-through stepper. New Conductor use / splices editor marks each non-ground
wire as spliced/terminated, unbroken pull-through or qualifying ≥12-inch loop.
Pull-throughs count once and loops twice at the conductor's own size. Matching
entries in two pipes may be linked as one continuous conductor; separate splice
ends cannot be linked. Invalid/deleted/mismatched links do not discard fill.
Pigtails wholly inside the box stay out of the pipe inventory; no new pigtail
wire is added. Save applies the draft; Cancel leaves wires unchanged. Dashboard
and Box Design now share the conductor-volume calculation. Corrected mixed-size
detail fill and missing dashboard terminal-block assembly allowances. Support
fittings are counted by type (stud/hickey, at most two). Accessory basis remains
conservatively the largest wire present, disclosed in the screen/help; individual
device/terminal connections, wider multi-gang equipment and special canopy/fixture
exceptions are not modeled. Existing 314.28 large-wire sizing is unchanged.
Four focused counting/editor/live-total workflows passed, including returning
to the dashboard, mixed-size wires and a long loop. Scoped analysis has no errors;
existing warnings/style findings remain. Phone acceptance of the new editor pending.
Source: https://link.nfpa.org/free-access/publications/70/2023

Latest phone acceptance: Ground minus and independent neutral settings work;
Pipe Dashboard accepted as good enough for now; Box Design colors accepted.
Voltage-drop follow-up: Length and Load use lower fling friction while retaining
snapping and ordinary drag control. Length is 0–500 ft in 5-ft steps, then 525–1000
in 25-ft steps. Load retains Auto, 1–50 A in 1-A steps, then 55–500 A in 5-A steps.
Selections map through their actual value lists, not indices. Voltage unchanged.
Seven focused range/momentum/compact-layout checks passed; phone flick feel pending.

Box Design visual follow-up: the main detail card border now uses its live
local fill status, with a restrained diagonal status-color-to-dark-gray gradient.
Latest visual refinement: the tint starts at bottom right and fades toward the
dark top left. The summary background and border/accent are neutral charcoal/gray;
the outer border and fill readout retain the live status color. The focused live
fill workflow passed with the summary remaining neutral across status changes.
Existing warning thresholds
are retained (yellow above 90% within capacity, red on the existing violation);
large-wire dimensional status retains its own existing validation. Capacity and
allowance math are unchanged. One focused UI workflow verified yellow to green
after added ring capacity, then yellow/red as device allowances were increased.
Phone appearance acceptance remains pending.

Pipe Dashboard regression follow-up: the latest photo comparison supersedes the
saved Git positioning. The accepted June 29
screenshot has a lower selector and roomier internal gaps. Matched the top inset
to 25% of screen height and internal gaps to 10/10/30/24 logical pixels, preserving
circle placement, control sizes and functional fixes. Phone appearance review pending.
Retained selector sizing, round-button layout, new return-button wording and
functional add/ground fixes. The fill row only scales down if it cannot fit.
Ground minus now passes the correct Ground type in Pipe & Box Fill and Feeder;
focused checks verify removal down to zero without changing hot/neutral counts.
Four dashboard/CC checks passed, including compact and enlarged-text placement.
Phone appearance acceptance remains pending. Adding
uses a new list snapshot so detail-view count/selection updates are reliable;
the new pipe inherits size and EMT/RMC type. Empty-pipe return says Add wires
on main dashboard; populated-pipe return says Back to main dashboard. Returning
after adding a fresh pipe opens guidance once, identifying the active pipe and
selected box, H/N/G entry, changing Wire Size/Insulation and tapping the pipe
to review its wire sizes. Generic ready-state/help copy includes wire-size entry.
Earlier targeted dashboard/CC/voltage checks passed; the regression follow-up
verifies one center tap per addition, 360x640, larger text and retaining old pipe wires
when adding a different size to the new pipe. Phone acceptance remains pending.

CC neutral selector follow-up: Pipe & Box Fill and Feeder now keep the CC badge
inside the tappable footer above N. Latest November 24 correction supersedes
the earlier bulk edit: CC opens Neutral settings with a separate Next neutral
added default and an individual counted/not-counted switch for each existing
neutral in the active pipe, labeled by number, size, material and insulation.
Changing the default never changes existing wires. Save applies only the draft
choices; Cancel changes nothing. No wire is added by editing settings. Mixed
classifications remain per-wire in the existing model and update CCC totals.
Nine focused neutral/dashboard/voltage regressions passed, including default-only,
individual changes, Cancel and compact controls. Classification rules/tables were
not changed; NEC guidance remains available. Analyzer found no errors; warnings
and style notices remain. Phone acceptance of this editor is pending.

- [x] Pipe & Box Fill voltage-drop controls: November 24 phone follow-up replaces
  the oversized arrow cards with compact wheels showing neighboring values and
  a selected-row guide. One shared Swipe cue; no per-wheel arrows/repeated text.
  DERATING / VOLTAGE DROP titles are uppercase. The normal derating view retains
  its previous 45-pixel top inset; only expanded voltage drop reclaims that room.
  Latest wheels are roomier (110px when space allows), compress on short phones,
  and have one larger Swipe cue with white chevrons instead of the emoji arrow.
  Expanded voltage drop has no surrounding scroll view: all three values fit
  in the available height and a wheel gesture only changes that wheel. Existing
  voltage values and calculation formulas are retained; the latest length/load
  ranges and increments are recorded above. No direct-entry
  workflow added; the hint timer cancels on exit. Fourteen focused controls/tips
  checks passed, including 360x640, 432x960 and 1.3x text. Phone feel review pending.
- [x] Back-to-Back 90: numeric and naming keypads now respect the bottom safe
  area. A simulated 24-pixel gesture inset passes for both keypads; the two Klein
  model/catalog readout checks pass. Actual phone acceptance remains separate.
- [x] Shared collapsed Show Tips migrated to Back-to-Back, Kick, Saddle, Bender
  Starting Point, Offset, Radius Finder, Pipe & Box Fill and Feeder. Contextual
  guidance remains live and visibility reversible; validation/fit notices stay
  outside the guidance bar. Segmented/Rack/Power/Load/Job Board were already
  migrated. Box Layout keeps its accepted renderer; consolidation is deferred.
- [x] Compact layout fixes needed by this pass: fill diagrams and feeder result
  data can scroll when tips occupy space; narrow dropdown labels and count rows
  fit their columns; Radius choice text wraps within its button. No formula,
  source-table, bender take-up or bend-reference changes.
- [x] Box Layout toolbar/menu checks repeated at 320x568 and 360x640 with 1.3x
  text; no new Box Layout production changes required.
- [ ] Jeremy's phone check: voltage-drop wheel feel/arrows, new collapsed tips,
  Back-to-Back bottom keypad clearance, Segmented 16-inch radius / 7/8-inch strut
  and Show All Marks, and Box Layout larger-text toolbar. Automated checks do not
  replace these acceptance checks or physical bending verification.

Verification: 11 voltage-wheel/eight-screen tips checks passed, plus one keypad
safe-area check, two Klein checks and two Box Layout compact-menu checks. Existing
setup, saddle-order and segmented guidance/math suites were exercised (34 cases;
the restart test was updated to scroll the action clear of the collapsed footer
and passed on rerun). Analyzer reports no errors; warnings/style findings remain.
Keep tests focused. Rack Builder remains accepted. Next larger work is the
reviewed Git/Mac/iPhone update, attachment-open routing and cross-phone exchange,
then the remaining Power Hub audit. No commit, push or native install this pass.

## November 22 — reconciled remaining work

November 24 deferred layout trial: test moving the display above the keypad on
the Feet/Inch/Fraction calculator only. Small reversible layout experiment;
keep arithmetic/key behavior unchanged and review on the phone before deciding
whether to extend it to Triangle or other calculators. Recorded, not implemented.

### Night closeout — Rack Builder accepted

Jeremy accepted the current Rack Builder pass November 22: labels, wall faces
meeting boxes and the restored rounded outside-pipe strut-to-strut measurement
are phone-confirmed. Earlier restart/reopen, terminal 36-inch warning, panning,
zoom and Rack Files access are also confirmed. Move to the small app follow-ups;
reopen Rack Builder only for a newly reported issue. This closes the current
feature/visual pass, not unperformed device tests. Hub edit/material-count phone
acceptance is not explicitly recorded, and cross-phone exchange still awaits
the current iPhone build; keep those as release follow-ups rather than new features.

Tomorrow's short list:
1. Pipe & Box Fill voltage-drop scroll cues, length/amps touch areas and guidance.
2. Back-to-Back 90 Klein model/CLR and bottom-keypad clearance checks.
3. Remaining Show Tips migrations, one screen at a time.
4. Segmented 90 final radius/strut example and Show All Marks phone check.
5. Box Layout smaller-phone/larger-text toolbar check.
Then prepare the reviewed Git checkpoint and Mac/iPhone update; retain native
.pw attachment-open routing, two-phone exchange and Power Hub numerical/AC Lab
audit as the larger release work. No commit/push or release performed tonight.

This section takes precedence over dated investigation and unchecked historical
notes below. Reviewed the main TODO, Rack Builder, Box Layout, Power Hub, Job
Board/input, Load Calculator, code-content, formula-engine and compatibility/
viewability records. Implementation checks are distinct from phone acceptance.

### Now: Jeremy's Rack Builder walkthrough

November 22 Top strut guide follow-up: the selected strut's previous-support
route now draws outside the outer conduit silhouette with a visible gap and
endpoint ticks around the 90, rather than along the conduit centerline. The
physical outside-pipe distance is unchanged; no adjacent extra span or floating
actions restored. Two focused 90/kick outside-route checks passed.

November 22 late phone acceptance: saved rack reopened after restart; Wall view,
axis-aligned panning, pinch zoom and terminal support warning changing back within
36 inches are confirmed. Panel-symbol follow-up implemented: Wall silhouette is
taller than wide while retaining conduit entry positions. Side wall lines meet
the boxes' outside mounting faces (left at end, right at start); shading remains
outside the box. Labels are Start wall / End wall, with lines beginning below
the text. No actual box-size/floor-placement assumptions or bend geometry changes.
Fourteen focused wall/edit/start-box checks passed; phone appearance check pending.

November 22 night pass: regular vertical 90s now offer Wall view without requiring
a preceding change-plane kick. It projects the full conduit row to the panel;
Side has pale blue start/end wall references and Wall has a subtle face tint.
These are layout references, not independently surveyed/locked destinations.
The toolbar group is centered. Rack naming uses AlphaInputKeypad instead of the
native keyboard; naming actions and edit-step Cancel are white.

Straight length edits/removals now explain their downstream effect before
changing the rack. Change run length moves later bends/box; Keep end position
compensates with an immediately adjoining, nonshared straight when it can remain
positive. Cancel leaves lengths unchanged. No bend is resized to compensate and
no fixed-wall constraint solver is claimed. Existing support locations remain;
the support-gap/end notices still follow the edit. Ineligible layouts explain
that another compensating section must be planned instead.
Jeremy phone-confirmed Rack Files is available from the beginning; opening a
saved project is also available during a build. Latest verification: 23 focused
wall/edit/removal/file/Hub checks passed; the expanded-view/support run passed
83 checks initially, and its two drawing-assertion failures passed on targeted
reruns after distinguishing new wall shading/labels from box geometry. No app
analyzer errors; existing warnings/style findings remain. New visuals and edit
choices await phone acceptance.

November 22 evening phone acceptance: Jeremy confirmed expanded label visibility,
the separate post-90 straight measurement, final strut-to-box measurement,
toolbar appearance and increased pan travel. Hub editing, material count changes
and local save/restart/reopen are still separate checks.

Walkthrough fixes: Change Bender explicitly white; fit checks fall back to the
known conduit OD when the kick-specific field is unset. Routine unknown-grip/
sequence/setup notes no longer create warning cards. Verified-limit/geometry/
stock failures remain; kicks with less than 12 inches beyond the curve get a
specific fractional-tail caution (planning threshold, not a manufacturer grip
minimum). Warning lengths use nearest-sixteenth fractions. Floating strut
plus/minus overlays removed in favor of the existing toolbar menu; Wall gives
the next around-corner span priority over the preceding straight span. Top pans
along either axis again while keeping the greater travel range. 169 existing
regressions and four new focused walkthrough checks passed across the final runs.

- [ ] Expanded pipe selection, supports, couplings, around-corner spacing and
  last strut-to-box entry distance; completed-90 Show/Hide Measurements.
- [ ] Hub Edit Step: Cancel preserves the rack; Calculate/Save replaces the
  step. Check downstream Review notices and material additions/subtractions.
- [ ] Remembered setup and three-bend A/B/C order on the phone.
- [x] Save a .pw rack, cold-restart and reopen on the current Android phone.
  Confirmed in the November 22 late phone acceptance above.
  Cross-phone transfer is deferred until a current iPhone build is available;
  its absence does not prevent the local save/reopen check.

### Small, bounded follow-ups after Rack Builder

1. [ ] Pipe & Box Fill: clearer voltage-drop wheel/arrow cues and length/amps
   touch areas, plus concise readable guidance. This remains an open reported
   usability item, not an invitation to rewrite the whole screen.
2. [ ] Back-to-Back 90: phone-check both Klein models and CLR; inspect the
   reported bottom-keyboard/gesture-bar overlap. Reproduce before changing it.
3. [x] Implement shared Show Tips: Back-to-Back, Kick,
   Saddle and Starting Point/Radius Arc, then fill/feeder. Segmented 90 already
   uses CollapsibleTipsBar and its keypad-confirmation change is implemented.
   November 24 implementation closes this item; phone review stays separate.
4. [ ] Segmented 90: phone-check the 16-inch radius / 7/8-inch strut example,
   Show all marks and repeat spacing. Physical feed/fit checks stay separate.
5. [ ] Box Layout: smaller-phone/larger-text toolbar and row-menu acceptance;
   iPhone PDF/print and editable-file acceptance after the iPhone build.
   Rack-to-box strut transfer, imported width tips and toolbar changes are
   implemented and phone-confirmed. Catalog box presets remain optional.

### Important release work, not small polish

- [ ] Prepare a reviewed Git checkpoint, then sync/build on the Mac and install
  the current iPhone build. Local HEAD is e9ee02d (October 12); many later
  tracked changes and untracked files are present. This is a local finding,
  not a statement about the live remote. No commit/push was performed here.
  Preserve the Mac's working CocoaPods setup and include native sharing/sensor
  changes as well as Dart, assets and dependency locks in the review.
- [ ] Finish native attachment-open routing for .pw files, including cold/warm
  launch, then phone-test it. In-app Open File exists; Android manifest has no
  VIEW attachment filter and iOS plist has no document-type declarations in
  this checkout. Sharing a file and opening it from another app are separate.
- [ ] Test Rack/Box Layout and Job Board/report exchange on two current builds;
  check repeat import, restore and retained per-pipe/support information.
- [ ] Cold-restart/reopen a saved Load Calculator panel and Box Layout memory;
  check iPhone microphone/speech, sensor permissions and safe areas.
- [ ] Power Hub: audit supported numerical/invalid-input paths and remaining
  AC Lab names/units. Source still has solveResonantFrequency(X,L) returning
  X/(2*pi*L); clarify intended operation before calling this a resonance solver.
  Keep unfinished tools unavailable. Do not reopen completed workbench UI work.
- [ ] Remaining code-content verification: Neutral-Ground Bond and other page
  edits are implemented; finish the retained direct-source/readability checks
  in CODE_CONTENT_TODO.md rather than reimplementing the content sweep.
- [ ] Website/WEB destination, beta feedback/access, release signing/versioning
  and Android/iPhone distribution checks remain on the beta list below.

### Explicit back burner

RMC termination/cut allowances; additional bender grip/feed research, hydraulic
radius/shrink changes and two-shot operation; combined offset/90 on one stick;
box presets; tutorial recordings; desktop/web versions; larger formula refactors,
optional dwelling methods and broader AC Lab. These do not reopen the accepted
555/881 warning/Max scope or the current Box Layout feature pass.

Remember Last Setup implemented November 22: new Kick, Back-to-Back, Offset,
Saddle, general bender and Segmented screens restore the last valid bender/shoe,
material and size. New Rack Builder setups restore material/default size and
assign the compatible remembered bender after pipe count is entered. Count,
spacing and bend dimensions are not remembered. The setup summary has Change
Bender; existing material/size controls remain available. Compatible size/type
changes retain the bender family using the matching data; unsupported combinations
clear its data and require selection. Saved/Hub edits, imports, branches and
recalled projects retain their own assignments. Preferences store identity,
not duplicate catalog values; deleted custom benders are not resurrected.
Start New Bend retains the latest setup while clearing bend measurements.
No calculation formula changed.
Verification: 13 focused setup-memory tests passed; the combined bender/Hub/
handoff regression run passed 222 checks, and setup plus segmented workflows
passed 23 checks (these runs overlap). Analyzer found no errors; existing
warnings and style notices remain. Late loads defer to user input.

CURRENT DECISION — bender-clearance warning work is closed for now. Named 555
Classic/Single/Combo and 881CT One-Shot checks, per-pipe cut/coupling boundaries
and saved/Hub notices are implemented; 271 closeout regressions passed.
Keep exact tangent shrink and existing mark formulas. Unknown grip/feed-order
limits remain advisories. No automatic whole-sequence fit solver is claimed.
Further radius research, machine-setting readouts, two-shot operation and shop
testing are deferred, not requirements to close this warning task. This
decision supersedes the earlier investigation/next-step notes immediately below.

Hydraulic Max follow-up completed: Rack Builder MAX STUB reserves every
881CT one-shot pipe's published stub/mark minimum and checks kick curve bounds;
MAX PIPE/full-stick starting plans use the hydraulic measuring-side minimum.
An impossible Max leaves dimensions unchanged; existing leg/kick inputs are
not silently redesigned. 68 focused tests passed. Unknown grip/feed clearance
remains an advisory, and shrink geometry is unchanged.

Latest user constraint: scope production geometry/shrink corrections to the
verified Greenlee hydraulic setup only. Keep all other bender math, including
555, unchanged. The audit's circular-arc shrink is independently derived and
chart-cross-checked; it is not a published shrink table or shop measurement.

Next bounded package: complete the 881/555 procedure checklist in
GREENLEE_881_AUDIT.md. Start with reference-matched past/toward offset and
three-bend-saddle examples, resolve formula/chart differences, then attach
method-specific minimums and readable marking/machine-setting instructions.
Complete the two-shot workflow and physical acceptance afterward. Keep scope
to these Greenlee setups; no general audit of every bender is requested.

Worked comparisons completed: GREENLEE_LAYOUT_COMPARISON.md records ten 881
offset/three-bend-saddle cases, a limited 555 sample and 43 audit tests. Curved
geometry reproduces the worked manufacturer chart; the current production
spacing/shrink/saddle formulas do not meet the sixteenth-inch target in these
cases. Full-precision trig and final rounding are already used, but they do not
replace finite-radius geometry. Keep the familiar workflow and correct the
underlying geometry/reference conversion next. Runtime marks were not changed
by this audit; minimum checks must follow the same corrected layout method.

OPEN procedure audit for 881/555: manufacturer obstruction-table mark spacing
and endpoints, approximate hydraulic ram/555 scale settings with calibration,
and the older two-shot sequence. Catalog and minimum-length checks are not a
complete machine-operation validation. Geometric `90° Travel` is now explicitly
labeled `90° Arc Length`; no ram chart was substituted into that formula.

November 22 bender audit: separate Classic, CX/DX Single Shoe and CX/DX Combo
Shoes catalog selections are implemented for 1/2–2-inch EMT/RMC, with manual
source fixtures and automated checks. See RACK_BUILDER_TODO.md for exact source
revisions and verification. Shared bend-clearance/offset-spacing warnings and
physical acceptance remain pending; shoe selection/data verification alone
does not establish that every requested bend fits the machine.

First 555 fit checks are now implemented: published minimum stubs and offset
capacity at 15/30/45 degrees, nominal kick/curve bounds, both back-to-back
stubs, per-pipe notices and saved Rack/Hub review. Unpublished partial-bend
gripping and feed-order limits remain explicit check-fit notices. The broader
validator and other bender families remain pending; see RACK_BUILDER_TODO.md.

881CT One-Shot is implemented: exact shoe identities, corrected 3-inch and
3-1/2-inch nominal radii/gains, hydraulic minimum stub/saddle-mark distances
and published offset minimum H. 291 focused tests passed. Two-shot shoes have
reference-only Details entries; their dedicated calculation workflow remains
pending. Legacy saved results retain captured values. See GREENLEE_881_AUDIT.md.

## Three-bend saddle mark order — November 22

Corrected three-bend results to always label A farthest from the indicated
measuring end, B middle, and C closest. Physical mark locations, reference
conversions, shrink and cut length are retained; four-bend ordering is unchanged.
Result labels, diagram and help now describe the same measuring-end convention.
Eleven focused calculation/diagram checks passed, covering hook, notch and
centerline references and saddles in either half of the stick.

## Current Rack Builder closeout — November 21

Work in this order, with Jeremy driving the phone walkthrough. Implementation
and automated checks do not replace phone or physical bending verification.

1. [ ] **Verify the latest Rack Builder fixes.** Tap pipes for measurements;
   use Strut → Add strut to place one support, Cancel to exit, then drag/remove/Undo.
   Check Top, Side and Wall, zoom readability, selector-dot progression,
   stub/leg labels, separate straight-piece highlights and coupling boundaries,
   and the outside-pipe distance around the 90 between struts.
   Phone-confirmed: label clearance, centered readouts and Strut Add/Remove/Cancel.
   Still check the newer Show/Hide Tips, freer diagonal Top panning in Detail
   and Fit All, and Fit All reset after zooming/panning.
   Also check the optional box/panel destination on upward/downward regular
   90s and Parallel/Forward kicks: entered height, extra straight pieces,
   couplings, and Skip followed by another bend. Implemented November 21;
   114 focused destination/rack/persistence checks passed, phone review pending.
   November 22: terminal strut selection now retains the previous-strut distance
   and adds distance to the box/panel entry. Side and Wall show endpoint ticks
   on the final leg; gaps over 36 inches show a notice and amber dimension.
   Automatic terminal support placement was already present. 83 focused
   destination/wall-support checks passed; phone acceptance remains pending.
   Work-note polish also implemented November 22: starting-point silver border,
   consistent picture/action spacing, full-width tips and saved measurement
   review; equal Hub file/expand buttons and a styled save/open/share menu.
   88 focused handoff/kick/file tests passed, including 360x640 save/share.
   Review appearance and the retained adjacent corner-strut spans on the phone.
2. [x] **Verify Rack Builder → Box Layout on Jeremy's phone.** Export the rack, enter box width,
   and confirm the imported strut is included in back-of-box to conduit-center
   depth. Open expanded view; check Strut View / Box View / Strut Setup, the
   retained Row setup, and measurement controls before Fit Width / Scroll View.
   Jeremy confirmed the imported strut, width guidance opening with tips,
   and improved toolbar. Smaller-phone toolbar/menu checks are automated;
   physical small-phone and larger-text acceptance remain separate checks.
3. [x] **Implement the completed-90 measurement toggle.** Show Measurements
   should offer Hide Measurements below the arrows instead of Calculate &
   Finish. Keep Calculate & Finish on the original calculation form.
   Implemented November 21; phone acceptance remains pending.
4. [x] **Add Hub Edit Step.** Preserve View Results and Remove Step. Reopen
   the selected bend's original inputs, apply edits to that same step, and
   check downstream bends, heights, supports, couplings and material counts.
   Cancel must preserve the original rack.
   Implemented November 22: the stage menu opens the existing 90/Kick/offset/
   rolling-offset form with frozen inputs and benders. Calculate, then Save
   Changes replaces that stage; Cancel/back discards the isolated draft.
   Stable stage/pipe identities, label, riser pieces and support offsets remain;
   downstream supports shift with the edited stage's length and material totals
   derive from its new saved cuts. Later bend snapshots retain their numbers
   and show Review after earlier edit until reopened/recalculated. Shared
   pre-split history and stages without saved inputs remain view-only. Phone
   walkthrough remains useful; no physical bend test is required.
5. [x] **Implement shared bender-fit checks — current 555/881 scope closed.**
   See the current decision above and RACK_BUILDER_TODO.md A5. The following
   is historical investigation, not remaining work for this closeout:
   The five-step plan and initial
   manufacturer findings are in `RACK_BUILDER_TODO.md`, November 22 bender-fit
   section. Start with Greenlee 555, prioritize 1-1/4-inch and larger, then
   extend to all supported benders. Include short stubs, gripping/end length,
   kick-to-90 clearance, offsets and Back-to-Back 90. First resolve 555
   shoe-group/take-up discrepancies; do not derive enforced limits from
   unverified catalog values. Keep Mark B 111-7/16 on a 120-inch stick as a
   regression example. Initial research is recorded; the new shared checker
   and the reported kick end-clearance warning are not implemented yet.
   Follow-up audit: checked the current linked April 2025 Classic manual and
   Greenlee's single-shoe manual for all 12 catalog entries. Rigid take-ups
   match Classic; EMT mixes values and needs an explicit machine/shoe profile.
   One-inch EMT differs between the two verified tables. Full take-up/CLR/gain
   matrix and source conflicts are recorded in the work list. Runtime values
   remain unchanged pending profile selection and verified corrections.
   History traced the 2-inch EMT replacement to May 17 commit e7b82e6; no
   manufacturer citation was recorded there. A separate reproduced reset/
   material-switch defect is fixed: incompatible per-pipe overrides clear,
   and bender Reset clears its entire size group. 93 regressions plus two
   targeted four-pipe reset tests passed. This does not correct or certify
   the legacy generic-555 catalog values.
   Classic-first correction is now implemented: active selection is Greenlee
   555C Classic with all 12 EMT/rigid take-ups checked against April 2025 p.15.
   Six EMT values corrected; matching rigid values retained. 128 focused tests
   passed, including legacy saved-mark preservation. The follow-up geometry
   check verified all 12 nominal radii against Greenlee's explicit Classic
   catalog table and corrected EMT 1-1/2 and 2-inch gains to 5.335 and 6.167.
   129 broad regressions passed, followed by 15 overlapping catalog checks.
   Phone acceptance, other 555 configurations and shared fit warnings remain.
6. [ ] **Verify save, reopen and share.** Use H → Rack Files to save an editable
   .pw rack, cold-restart, reopen, and send/open it on another phone. Compare
   bends, per-pipe marks, struts, couplings, floor references and Hub totals.
   Also check Box Layout editable sharing and PDF output. Rack file support
   is implemented; the physical-device round trip remains pending. November 22:
   Jeremy has no current iPhone build; defer cross-phone exchange until the
   Git/Mac/iPhone update. Local Android save/cold-restart/reopen can proceed.
7. [ ] **Close the Rack Builder checklist.** Run the remaining agreed bend
   examples and reconcile the Hub's straight pieces, couplings and material
   totals. Record any actual blockers, then choose the next app area together.

Latest focused checks: 74 rack/result tests passed for explicit strut placement;
82 Box Layout/rack handoff tests passed for strut export and expanded controls.
These are separate runs with overlapping coverage, not a combined test count.

## Beta checklist

1. [ ] **Close out Rack Builder.** Run the phone checks below. Fix any issue
   that changes a bend mark, measuring end, support location, coupling, or
   material count, or blocks the workflow.
2. [ ] **Finish Pipe & Box Fill and Box Layout.** Improve the voltage-drop
   scroll cues and length/amps controls. Decide whether to include the
   standard box-size picker in this beta. Verify PDF printing and editable
   layout sharing. Check that Show tips starts collapsed where already migrated.
3. [ ] **Close out Power Hub and Job Board.** Verify the supported Ohm's Law
   and Motor calculations with independent examples. Keep unverified AC Lab
   paths out of the beta. On two phones, export and reimport a Job Board and
   a worker report, then check repeat import and restore. Cold-restart and
   reopen a saved Load Calculator panel and a Box Layout memory.
4. [ ] **Put the website and home links to work.** Bring up the existing
   landing page on pipeandwireapp.com. Give testers a way to request access,
   opt in to updates, and report issues. Wire the home-screen WEB button
   to the working site and check the existing YouTube button on-device.
   Give the UPLOAD control a working destination or hide it for beta.
5. [ ] **Make a release checkpoint and test both platforms.** Review tests
   and analyzer findings, agree on a Git checkpoint, and make signed builds.
   Walk through Android and a physical iPhone, including restart and reopen,
   file sharing, permissions, speech, sensors, and safe areas. Verify app
   IDs, version/build numbers, signing, and privacy disclosures.
6. [ ] **Send the first beta to people we know.** Set up TestFlight and
   Google Play test groups after the builds are ready. Confirm the account's
   current testing requirements then. Ask for build number, phone/OS, steps,
   expected result, and a screenshot when useful. Use the same groups for fixes.
7. [ ] **Decide when the first public version is ready.** Close beta blockers,
   verify store and website links, and publish release notes. Keep new cards
   and add-on packs on the later-update list.

## Rack Builder phone checks

- [x] **Run the focused Rack Builder regression suite.** All 104 checks passed
  on November 14, including the 225-inch starting point, strut editing,
  branch materials, and Kick, Parallel 90, and Offset calculations.
- [x] **Starting point and Expanded Rack View changes implemented.** Multi-stick
  risers, piece cut lengths, couplings, wall/box strut readouts, add/remove,
  drag, Undo, and the simplified results card are in the app.
- [ ] **Run the 225-inch starting-point example.** Use 2-inch EMT, Greenlee 1818,
  TOP, 48 inches off wall, and 1-5/8-inch strut. Check the 46-3/8-inch run,
  120-inch straight, 27-7/16-inch straight, and 120-inch Mark C. In Top and Side,
  check the shorter readouts, the minus button above the strut, and add, drag,
  release, undo, and reopen the Hub. Spot-check BOT and Full Stick.
- [ ] **Continue the same rack.** Add a straight, an offset, and a 90. Check
  Top and Side, Detail/Fit All, the far turn swipe, and the first and last
  couplings. Hand-count pieces and couplings against the Hub. Check the strut
  preview and size-first bender picker with a wide mixed-size rack.
- [ ] **Check the mixed-bender 90.** Include 1-inch EMT on a Greenlee 555
  and 4-inch EMT on a Greenlee 881. Try the 28-inch incoming dimension.
  Record spacing, outgoing dimension, the measuring end for each Mark A,
  and whether the pipes can land together. Check a tight case and a fitting case.
- [ ] **Check both Same Angle kicks in Up + Left.** Select Pipe 1 at the left
  end of the rack strip. It should highlight the bottom dot for Change Plane
  and the left dot for Same Plane. Check the outside pipe in each view too.
- [ ] **Check Kick 90 dimensions in Expanded Top.** Select the bend to see
  Pipe 1's leg and stub. Tap an outer pipe to see its own dimensions. Compare
  Pipe 1's stub with the value shown after using MAX STUB.

## Later Rack Builder work

- [x] Implement saving/sharing an editable rack as a Pipe & Wire (`.pw`) attachment
  through Rack Files / the PW menu. Physical two-phone acceptance of bends,
  per-pipe marks, couplings, supports and layout references stays open in the
  evening release queue; this checkbox closes implementation only.
- [ ] Size straight and 90-degree pull boxes with the applicable code checks
  and entry spacing. Keep the current rack workflow usable in the beta.
- [ ] Revisit branch and bend drawing refinements, multi-stick starting kicks,
  and additional bender-specific clearance data after the beta walkthrough.
- [ ] Phone-check the Kick 90 rise and drop in Expanded Side for Same Plane
  and Change Plane. Check the selected pipe's ticks against the new drawing.
- [ ] Phone-check the four Parallel arrow combinations. Check both sideways
  directions in Top, each with the vertical 90 up and down in Side. Verify
  that the outlet row stays parallel to the incoming run and 2" on center
  becomes 4" at 30°. Check Forward against its reference photo.
- [ ] Prototype an offset and a 90 on a single stick, starting with a
  standalone calculator. Check combined cut length, a common measuring end,
  bend order, and room between bends for the selected bender. For Rack Builder,
  link both stages to the same physical piece so stock and coupling counts and
  the expanded drawing agree.

### Video and launch follow-ups

- [ ] **Review one existing recording** once the clip or a viewable Drive link is shared. The first iPhone playback had crisp phone borders. Check pointer visibility, pacing, and audio.
- [ ] Try a more visible cursor or click cue and the external mic. Use the freestyle recording to capture the workflow, then trim pauses, mute the scratch audio, and record a short scripted voiceover with some energy and language electricians use.
- [ ] Prepare a few tutorials privately on YouTube. Keep portrait and expanded Box Layout footage available separately. Link the tutorials from the website at launch and point promo stickers to the website.
- [ ] Record a Rack Builder emulator walkthrough from 90 Up from Box through
  the Hub. Show automatic riser cuts and moving a strut in Side view.
- [ ] Plan creator demos and a way for users to submit electrical job clips, app walkthroughs, or feedback. Get permission before editing or reposting submitted footage.

### Bender research follow-up

- [x] **Separate the built-in bender catalog.** `lib/bender_catalog.dart` is
  the shared source for both Klein models and the other factory profiles.
  Existing tools can keep importing Bending Data, which re-exports the catalog.
- [ ] **Plan bender submissions.** Collect the exact model, shoe, conduit
  material and size, measured values, and a manufacturer source or test notes.
  Review entries before adding them to the shared catalog. Keep personal
  custom benders separate from the factory list. Audit the legacy custom
  storage key before consolidating personal profiles.
- [ ] **Standardize Bender & Conduit setup across tools.** Use Kick 90 as the
  starting layout, with conduit type and trade size selected before the bender.
  Audit Kick 90, Back-to-Back 90, Rack Builder, Segmented 90
  and the other bending screens for consistent picker behavior and visible
  model numbers. Resolve each selection to the same catalog entry by model,
  conduit type and size. Verify the Klein 51606 and 56206 side by side,
  including saved Rack Builder selections and the radius used in calculations.
  - [x] Kick 90, Back-to-Back 90, and Bender Starting Point use the size-first
    order and filter the picker by conduit type and trade size.
  - [x] Offset and Saddle Bends use the same size-first order. Segmented 90
    uses the same dropdown styling and grouped list, with mode selection in Step 1.
  - [x] Rack Builder phone check passed. With 1-inch EMT, the list showed
    compatible hand and electric benders and omitted the Klein Angle Setter
    and hydraulic benders. Switching to 1/2-inch EMT brought back the Angle Setter.
    The selected label shows 51606 once, verified on the phone.
  - [ ] Back-to-Back 90 phone check. Select 1/2-inch EMT with each Klein
    bender and check the model and Radius / CLR fields.

- [ ] **RMC pre-cut lengths across the app.** Audit Segmented 90 Mark C and
  other bending and rack tools that output a cut length. Define the measurement
  face and end treatment separately for each end (plain conduit end, through
  knockout with locknuts/bushing, Myers hub, or other threaded fitting). Use
  verified installed take-up or a measured allowance for the selected fitting
  and size. Keep thread-cut length separate from installed engagement. Verify
  both the cut length and the shift in shot marks measured from the cut end.
  First pass: offer **Locknuts both ends** with an editable 3/4-inch allowance
  per end (1-1/2 inches total), and **Myers hubs both ends** using the installed
  hub entry points as the measurement reference. Explain that measurements
  taken to the hub mouths may need an adjustment for installed engagement.
  Base that adjustment on the actual hub and a properly made test thread
  from the job's threader and die setup, measured at installed make-up.
  Keep mixed terminations on the per-end follow-up list.
- [ ] **Add a shared RMC cut-length notice.** Prompt users to confirm whether
  their dimensions reference locknuts or installed Myers hubs before final
  cut lengths. Evaluate a short pre-results notice and an optional results
  adjustment using the measured allowance for each end.
### Back burner — Segmented 90

- [ ] **Stubbed 90 field check.** Compare Use notch with Use centerline on
  the same shoe and shot angle. Confirm Show all marks agrees with repeat
  spacing. Check keypad dismissal and Show Tips during the walkthrough.
- [ ] **Stubbed 90 shot boundaries.** Check that rounding repeat spacing for
  high custom shot counts keeps the first and last shots inside the developed
  arc. Verify both arc boundaries separately from the shot marks.

- [ ] **Arc Only closeout — last task.** Keep the current layout with the
  note about possible reverse feed and checking room. Later, validate shallow
  forward and reverse shots on the Greenlee 1818 and 555 with matching shoes.
  Check hook placement and physical stock support at each end and joint.
  For hand benders, measure the hook-to-arrow or hook-to-bend-center offset
  before offering hook marks.
  Klein 51606 is a separate model from the listed 56206. Klein publishes a 4.625-inch centerline radius. Jeremy measured 2-7/8 inches from the front of the hook to the 45-degree reference. Confirm the actual saddle notch and validate that measurement as a mark separation on straight stock before using it for a hook conversion. The existing notch conversion can be evaluated first with the matching shoe radius and a known feed direction.
- [x] Record the published 90-degree bend-mark clearance for the Greenlee
  1818 and 881, Greenlee 555, Gardner Bender Cyclone B2000, and Ultra Eegor.
- [ ] Verify the catalog take-ups against each manufacturer's shoe chart.
  Record minimum conduit, mark spacing, and support requirements for offset,
  kick, push-through, and other setups by model, shoe, material, and size.

## November 6 — coworker walkthrough feedback / next pass

These are newly reported usability items, not completed fixes. Suggested order:
main-menu Guide, Pipe/Box Fill controls, Segmented 90, then box-size presets.

- [x] **Main-menu Pipe & Wire Guide:** removed the blanket red/green-button rule.
  Three concise sections now cover top Info menus, contextual instruction bars /
  Show Tips, and Scroll, Enter & Confirm (wheels, check mark/Done when shown,
  next prompt/Next button). Video guidance waits for a working YouTube destination.
- [ ] **Pipe & Box Fill — voltage-drop controls:** make scrolling obvious at a
  glance. Review larger arrows with a connecting line/track, taller dial hit
  areas, and more separation between neighboring controls. Prioritize length;
  inspect amps too. Evaluate quick-tap numeric entry alongside wheel scrolling,
  preserving live calculations and the established custom keypad. Validate thumb
  use on a small phone rather than increasing the whole screen indiscriminately.
- [ ] **Pipe & Box Fill — guidance legibility:** review a modest font-size increase
  in the contextual info bar and clarify what to do next. Keep copy concise;
  do not make the entire bar taller by default. Coordinate with shared Show Tips.
- [x] **Segmented 90 guidance:** confirmation/Next dismiss the custom keypad,
  tips start collapsed and remain available during entry, and duplicate inch
  suffixes are removed. Impossible stub/leg layouts show a visible warning.
- [x] **Segmented 90 proposal audit:** checked 15/18/30-shot odd/even centering,
  fractional repeat spacing and individually rounded tape marks using independent
  vector reconstruction. See SEGMENTED_90_MATH_AUDIT.md for results and limits.
- [x] **Segmented math consolidation:** reviewed formulas and explanation now live
  in the existing bending_data.dart. Centered stub layout, arc helpers and From
  Length conversion are connected; Show all marks uses the same repeat spacing.
  19 focused tests passed. Rounded repeat spacing can produce more error than
  individually rounded marks; physical bender fit/springback remain unmodeled.
- [ ] **Segmented phone acceptance:** recheck the 16-inch radius / 7/8 strut
  outside-surface example, Show all marks and actual bender spacing before closing.
- [ ] **Box Layout presets:** at the existing box-size entry, consider a dropdown
  of verified catalog sizes with **Enter custom** at the bottom. Keep exact custom
  dimensions and independent depth choices. Optional end/pre-print confirmation
  should distinguish AUTO preview from actual box dimensions. No new mandatory
  workflow step or universal box-sizing approval. See BOX_LAYOUT_PLAN.md.
- [x] **Box Layout physical printing:** Jeremy reports the print worked and the
  revised drawing looks good. Keep new feature work limited to the size-selector
  discussion unless another reproducible issue is reported.
- [ ] **Short tool videos / YouTube:** draft a narrated screen walkthrough per tool,
  starting with Box Layout and Pipe & Box Fill. Explore desktop/emulator capture
  with a visible pointer/tap highlight, short captions/callouts, and an actual
  input-to-result demonstration. Draft outline: purpose, inputs, interaction,
  results and one useful extra. Keep video help optional alongside readable tips.
- [ ] **Windows desktop recording pilot:** add a Windows runner for recording
  short narrated demos in a portrait-shaped window, with visible mouse/click cues.
  November 6 check: no windows/ project folder; Windows target is enabled, but
  Visual Studio with Desktop development with C++ is not installed. No desktop
  project generation or toolchain installation performed yet. Existing Windows
  plugin registrations include printing, preferences and URL launching; custom
  AppShare channel has Android/iOS implementations only, and Angle Finder uses
  phone sensors. Limit first demo to calculator interactions; check mouse wheel,
  drag behavior, text sizing and expanded Box Layout orientation. Compare with
  recording the Android emulator for a closer match to the phone app. Start with
  a short Box Layout or Pipe/Box Fill clip before planning a full desktop release.
- [ ] **Preferred first video: Android emulator recording.** November 6 local
  check confirmed Snipping Tool 11.2608.41.0 and Xbox Game Bar are installed;
  emulator-5562 is currently offline. Start with existing tools, no Visual Studio
  or new recorder installation. Frame a standalone emulator against a plain black
  backdrop and record only that area; test microphone/cursor capture with a short
  clip first. Compare emulator-native recording for app-only footage. Windows
  desktop support above is deferred unless needed after this recording trial.
- [x] **Video destination:** verified https://www.youtube.com/@pipeandwire in the
  browser (Pipe & Wire title and owner management controls). Red play button now
  launches this channel externally, with copy-link fallback on failure. Guide
  points to it; it does not claim tutorial videos are already published.
- [ ] Phone acceptance of YouTube app/browser opening, including iPhone. Plan
  actual videos and optional per-tool links. No publishing/privacy changes made.

Keep the shared Show Tips rollout and Power Hub audit in the queue below; this
walkthrough adds a focused usability pass rather than replacing those tasks.

## November 3 — new Box Layout print/share request

November 5 fixes: explicit X/Done exits on print preview, first-step-only Open
Layout File, native picker navigation exposed, and dimensioned drawings replacing
the measurement tables. Phone cancellation/printing acceptance remains open.

- [x] First print pass: expanded-view Print / Share opens a landscape Letter PDF
  preview with native printing/PDF sharing; full layout plus exact row measurement sheets.
- [x] User confirmed a physical Box Layout print worked on Android.
- [ ] iPhone printing/sharing and real two-phone acceptance remain open.
- [x] Editable Box Layout .pw export and Open Layout File with validated import
  preview, saved current-layout MR and editable copy. 22 focused checks passed.
- [ ] Next: cold/warm attachment-open routing; real two-phone/iPhone acceptance.
  Website/store fallback is a later link feature.
- [ ] Resume shared Show Tips rollout, then remaining Power Hub audit.
  See BOX_LAYOUT_PLAN.md for the staged sharing work.

## Closed feature passes

- [x] **Box Layout — current scope complete and accepted by Jeremy on November 2.**
  Expanded multi-row editor, mixed strut/offset setups, live pipe/row dragging,
  center matching, gap/C-C display, exact centers, hide/show struts, Undo, full MR,
  fullscreen, responsive bounds, finished help/labels and sourced Myers reference.
  Final scope keeps the short grounding-bushing caution without a new selector.
  Fourteen focused checks passed; final copy-only check passed. Android debug
  build was verified during the fullscreen pass; no current iOS verification claimed.
- [x] **Load Calculator — current standard-method dwelling/panel feature pass closed.**
  Saved equipment voltage, shared NEC topics, automatic neutral/panel allocation,
  linked two-pole circuits and occupied/empty-space dragging are implemented.
  Remaining restart/device checks and declared protection limits are below.
- [x] **Job Board — foreman/worker UI and help changes implemented.**
  Active-worker assignments, foreman shortcuts, dates, sharing/restore guidance
  and collapsible tips are recorded. Real two-device exchange still needs acceptance.
- [x] **Power Hub — main Ohm’s Law / Motor workbenches implemented.**
  Three-button navigation, AC/DC/phase distinctions, live dials/results, Show Work,
  supported motor table/nameplate calculations, conditional small-motor setup help
  and collapsed tips are implemented. This does not close the remaining AC Lab audit.
- [x] **Android build-tool / sensor migration implemented.**
  Gradle 9.1.0 / AGP 9.0.1 / built-in Kotlin migration and sensors_plus 7.1.1
  recorded in BUILD_COMPATIBILITY.md. Do not repeat the old dependency upgrade.
  Preserve the Mac’s working CocoaPods; check the actual current iPhone build.

## Shared Show Tips rollout — November 2 first pass

- [x] Add `lib/collapsible_tips_bar.dart` as the one shared renderer: closed on a
  fresh screen, full-width header, live contextual text/optional rich content,
  bounded scrollable body and instance-local visibility. No global preference
  opens guidance on unrelated screens.
- [x] Existing JobBoardInfoBar is now a thin compatibility wrapper. Job Board,
  role/sharing, load/dwelling/appliance/panel and Power Hub consumers use the shared
  renderer without duplicating its implementation.
- [x] Fraction Calculator and Feet/Inch Fraction Calculator now use it too.
- [x] Shared-widget/context-change/independent-screen/large-text checks, both
  fraction-screen walkthroughs, Power Hub mode/navigation and panel checks pass.
  Analysis has no errors; unrelated style findings remain.
- [x] Migration implemented November 24: Back-to-Back 90, Kick 90 / Saddle / Radius Arc /
  Starting Point screens, one layout at a time. Segmented 90 already migrated.
- [x] Rack Builder uses the shared collapsed Show tips bar for its contextual
  bottom guidance, including setup, bend workflows, results, and the Hub.
- [x] Pipe/Box Fill / Feeder migrated November 24: preserve contextual guidance, footer constraints,
  and visible validation while migrating to the shared tips bar.
- [ ] Box Layout already has accepted collapsed tips; consolidate its rich-content
  renderer later without reopening the completed geometry/interaction work.
- [ ] Phone visual check of the shared bar before continuing the next screen batch.

## Scope boundaries to retain in beta notes

- Dwelling calculation: NEC 2023 standard single-family method and connected-load
  panel planning. Complete equipment-specific branch protection and multiple-supply
  HVAC design are not established. Label limited breaker suggestions accordingly.
- Power Hub: supported ordinary cases, with unfinished AC Lab choices unavailable
  until verified; preserve the Check Setup path for motor cases outside support.
- Myers spacing: a named Eaton reference for RMC planning, not a universal locknut,
  grounding-bushing, wrench-clearance or NEC-minimum guarantee.
- Job Board uses local data and explicit file exchange; do not imply live crew sync.

## After beta

- [ ] Finish the shared Show Tips rollout listed above; first-pass renderer and initial consumers are complete.
- [ ] Consider a playable Flutter web build, including browser handling for
  native sensors, voice, and files.
- [ ] Optional dwelling method, commercial/multifamily, 2026 comparison,
  printable/exportable panel schedules, broader AC Lab and shared formula refactoring.
- [ ] Grounding-bushing model/lug-specific allowance and broader fitting selectors
  remain research, not required work for the accepted Box Layout pass.

## Working records and distribution references

- Box Layout: BOX_LAYOUT_PLAN.md; Power Hub: POWER_HUB_PLAN.md.
- Load Calculator: LOAD_CALCULATOR_PLAN.md; Job Board: JOB_BOARD_PLAN.md.
- Build environment: BUILD_COMPATIBILITY.md supersedes older compatibility versions.
- General website/account/idea history: TODO.md and FUTURE.md.
- Apple TestFlight: https://developer.apple.com/testflight/
- Google Play test tracks: https://support.google.com/googleplay/android-developer/answer/9845334
- Google Play production access for personal accounts. Check the requirements
  that apply to this account during beta setup.
  https://support.google.com/googleplay/android-developer/answer/14151465

