# Power Hub — next direction

## November 29 consistency pass

Short-phone follow-up: main-menu border hugs its content, capped to reserve
logo space on short screens. The logo fills the remaining area prominently
without overlap, including while a section is expanded. Opening a
tool collapses sections; Power Hub Home creates a collapsed main menu.
Power Hub now reserves bottom safe-area space for all tabs. Ohm's Law adapts
dial sizes to available height and omits the extra phase heading/description
on short viewports; mode buttons, pinned answer, Show Work and tips remain.
Latest iPhone installation still requires the next checkpoint and rebuild.
Thirteen focused menu/Power Hub tests passed, including three menu sizes,
iPhone safe insets, enlarged text and landscape. Scoped analysis reports no
errors (three existing unused declarations/parameters and eight style notices).

Final closeout: Home now explicitly returns to MainMenuScreen like Reference
Hub, rather than popping to whichever route was first (opening screen or menu).
Main-menu submenu buttons use clipped neutral feedback instead of a red ripple.
AC choices have equal 56 px heights, widths and 8 px gaps; long labels scale to
one line. The AC result strip is compact and aligned with Show Work/Show tips.
Five focused regression tests passed (`.dart_tool/power_hub_closeout_tests.log`),
including a stack with the opening screen underneath the menu. Further device
confirmation is release verification; no additional Power Hub feature pass queued.

Three-phase follow-up: removed the stacked explanatory header above the input
circles. Load connection is now a compact Wye/Delta menu directly below impedance.
Show tips explains balanced loads, line-to-line voltage, current in one line,
total power, equipment connection versus supply connection, and the 480 V / 10 A
example. It also explains that using impedance as an input requires the actual
load connection. Existing calculation paths remain unchanged. 29 focused math
and widget checks passed (`.dart_tool/three_phase_compact_tests.log`).

AC tool buttons and the Ohm's Law/AC Show Work controls use the same rounded
rectangle style: 10 px corners, 1.4 px silver borders, inherited app typography
and matching edge alignment with Show tips. The AC Ohm's Law readout identifies
real power in watts and displays apparent power in VA/kVA alongside the PF
relationship. Calculation formulas are unchanged. Seven focused interaction/
layout checks passed (`.dart_tool/power_button_consistency_tests.log`).

## November 28 calculation audit

AC Lab follow-up: the five supported tools (Z, XL, L, C and frequency from XL/L)
are now listed together by name, with descriptions, units, a formula and the
shared Show Work sheet. The screen no longer exposes unfinished S/R/phase-angle
choices or a hidden second page. Results and Show Work remain accessible, with
a compact footer for short landscape views. Frequency accepts exact keypad
values as well as presets. This adds no new calculation modes.
Validation: `.dart_tool/ac_lab_polish_tests.log`; portrait and sheet previews in
`build/power_preview_qa/ac_lab.png` and `ac_lab_work.png`. Phone appearance remains
for Jeremy to confirm after reload.

Follow-up phone polish: Ohm's Law and Motor now share a bordered, gradient,
scrollable Show Work sheet. Ohm's Law groups known inputs, formulas with actual
values, the answer and symbol explanations; internal k/q notation is expanded.
The AC power-factor dial sits beside impedance, which remains centered. The
result strip and Show Work button stay visible below the scrolling controls.
Focused interaction/layout checks: `.dart_tool/power_work_sheet_tests.log`.

- Completed: 47 focused Flutter tests and 51 standalone motor numeric/rejection
  checks passed. Scoped analysis: no errors; one existing unused-field warning
  and eight style notices.
- Corrected the AC Lab frequency name: the existing XL / (2πL) operation finds
  frequency from inductive reactance and inductance, not LC resonance. No new
  resonance feature was added. XL and XC inputs are now distinguished.
- AC component helpers reject invalid/nonfinite inputs and unsupported numeric
  ranges; the screen displays CHECK AC INPUTS. Unimplemented goals stay unavailable.
- Main workbench input pairs, phase paths, motor controls and compact layouts
  passed existing tests. Current device navigation/Show Work review remains pending.
- Reference: [OpenStax reactance relationships](https://openstax.org/books/college-physics-2e/pages/23-11-reactance-inductive-and-capacitive).
- Logs: `.dart_tool/power_hub_audit_tests.log`,
  `.dart_tool/power_hub_motor_audit.log`, `.dart_tool/power_hub_audit_analyze.log`.
  These are local changes after Git checkpoint 2474c4d, not an iPhone verification.

Current work lists: [Pending](CURRENT_FINISH_LIST.md) · [Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md). Tool notes below are detail/history; use those three lists for current decisions.

## November 26 evening reconciliation

- [x] Main workbench/Motor UI and shared tips are implemented; no new UI pass.
- [x] Supported numerical/invalid-input audit and AC Lab naming/units checked
  November 28; see audit above.
- [ ] Current iPhone walkthrough and permission/help checks remain unclaimed.

Follow the evening handoff order in CURRENT_FINISH_LIST.md. Broader AC Lab and
shared-engine refactoring stay outside this release cleanup.

November 2: Box Layout accepted/closed. Next active task is the numerical and AC Lab
closeout below, not reimplementing the completed workbench UI. CURRENT_FINISH_LIST.md
is the consolidated beta queue.


## Tonight's wrap-up — October 26, 2026

Completed:

- [x] Front navigation is three full-width buttons: Ohm's Law, Motor, AC Lab.
  No separate chevron buttons. AC Lab has its chevron inside; tap it again or
  swipe the lab row for the second set of tools. Earlier Power formulas remain
  in source, without HP/kVA/Amps/Volts/Watts/Ohms crowding the main navigation.
- [x] Slightly stronger top-left to bottom-right console gradient, keeping the
  dark background; taller main buttons and a substantial full-width Show Work.
- [x] Combined DC/single-phase/balanced-three-phase workbench, load connection
  labels, PF, full-precision math, green result quarter and bubble.
- [x] Direct two-input selection: pulse on available choices, solid numbered
  inputs, optional pencil keypad, live results, compact result strip.
- [x] Contextual Show Tips, expanded top Info and shared console enclosures.
- [x] Motor table/current distinction, live preview, overload visibility,
  supported small-motor separate-overload setup, filtered choices and Show Work.

Tomorrow — Power Hub:

- [ ] Phone review: new three-button navigation, direct input swapping, Show
  Work, and DC/AC mode changes. Check readability with Show Tips both ways.
- [ ] AC Lab audit: review Z, X, L, C and frequency inputs, names, units and
  formulas. In particular the existing frequency tool is labeled resonant
  frequency but uses X/(2πL); resolve that before calling the lab complete.
- [ ] Keep S, R and phase-angle tools explicitly Coming Soon until implemented.
- [ ] Complete the broader numerical/invalid-input audit for retained legacy
  Power formulas. Do not reintroduce every formula as a separate front tab.
- [ ] Final motor phone checks and Code/help consistency; wire gauge selection,
  specialized motors and HVAC compressor design remain separate scope.
- [ ] Review changes before a future commit/release; nothing committed here.

Box Layout follow-up — completed and accepted November 2:

- [x] Start measurements from the BOX / bottom of the box, rather than from the
  strut going upward. Review labels and diagrams around that reference point.
- [x] Replace the current Hub / Locknut choice with a Strut / Distance from wall
  input. Final label to be settled during the tool walkthrough.
- [x] Include that strut/wall distance in the final result instead of using
  hub/locknut dimensions as the controlling basis.
- [x] If the in-between spacing is too close, show a warning; define the actual
  clearance condition during implementation rather than inventing a threshold.

These October 26 notes are satisfied by the expanded editor; see BOX_LAYOUT_PLAN.md.
No further Box Layout feature pass is required before returning to the Power Hub audit.

Detailed historical entries below are superseded by this wrap-up where needed.

## Current phone review — October 26

### Implemented — combined Ohm's Law & AC Power workbench

#### Direct selection and compact layout — October 26

- [x] Matching rounded console enclosures: subtle silver border and charcoal
  gradient behind the Ohm's Law workbench and Motor bubble controls. Reuse one
  panel style, preserve live preview/readout borders and existing interactions.
- [x] Phone contrast revision: a short gray highlight at the top fades quickly
  into near-black; brighter silver outline. Remove the broad gray wash from
  both control panels so the bubbles and red/green states remain distinct.

- [x] Green center quarter and matching answer bubble. New target clears the
  selected pair and shows ? until two inputs are chosen; preserve stored values.
- [x] Eligible input borders gently pulse red (static with reduced motion).
  Selected inputs use solid red borders, numbered Input 1 / Input 2 captions
  and wheels. Tap a selected input to deselect; tapping the third eligible
  bubble replaces Input 1 while retaining the other input. No modal pair picker.
- [x] Pencil is the only exact-keypad action. Plain taps select/deselect and
  scrolling adjusts the selected input. Secondary calculated value is neutral.
- [x] Shorter top/bottom bubbles, tighter spacing and compact horizontal result
  strip. Whole volts/watts and short amps/ohms display; full precision retained
  in the model and Show Work. Expanded text/short views retain scroll fallback.
- [x] Tips and top Info updated for the direct workflow. Math rules unchanged.
- [x] Four interaction/layout tests pass, including actual pulse color changes,
  direct swaps, optional keypad validation, fresh-target ?, and result strip
  above collapsed tips at 390x800 with a readable font. All 25 model tests pass.
  Smaller/enlarged-text layouts retain scrolling. Analysis has no errors;
  existing Power Hub unused AC state/style findings remain.

Earlier implementation notes below describe the initial pair-picker flow where
they conflict with the direct-selection behavior above.

- [x] Clarify visible labels: Load phase; Line-to-line volts in three-phase;
  Load connection—for impedance above Wye/Delta. Keep the main screen compact.
- [x] Bottom Show Tips now follows the actual workbench mode, selected Wye/Delta
  load and highlighted answer. Top Info groups fuller explanations under clear
  headings; no additional setup fields or calculation changes.

- [x] New default first tool. Retain individual Amps/Volts/Watts/Ohms paths on
  the next selector page; preserve VARs/AC Lab and Coming Soon navigation.
- [x] One circular layout: Volts, Amps, Watts and Ohms around a four-quarter Solve for
  selector. Select two independent known inputs; derive the remaining two live.
- [x] Mark the two entered values as Known and the derived values as Calculated.
  Editing a third value asks which known input it replaces; avoid silently
  over-constraining the calculation. Changing the highlighted result alone does
  not discard entered values.
- [x] Three initial choices: DC, AC single-phase, balanced AC three-phase. AC
  uses equipment PF and impedance magnitude, not resistance. Three-phase uses
  exact sqrt(3), line-to-line RMS volts, line amps and total real watts. Choose
  Wye/Delta for actual per-load-phase impedance. No unbalanced/harmonic analysis.
- [x] Reuse circular controls, app keypad, live green results, Show Work and
  collapsible Show Tips. Motor and HP remain distinct tools.
- [x] Verify all six pairs of known quantities, invalid/zero input behavior,
  retained values, small screens and enlarged text before replacing navigation.
- [x] In-session state retained while visiting Motor/other tools. Top Info and
  tips explain input replacement, PF, line quantities and scope. NEC opens the
  existing Voltage category; Motor retains its direct shared Code topic.
- [ ] Hands-on phone walkthrough. Hot restart an existing debug session to
  initialize the new default tool and selector order.

Reference: Iowa State, Applied Industrial Electricity, AC Wye/Delta and Reactive
Power chapters: https://iastate.pressbooks.pub/electriccircuits/
Info now distinguishes load phase from supply: 277 V line-neutral and 208 V
line-line single-phase loads; 208/480 V balanced three-phase examples; 240 V
high-leg delta versus its 120/208 V neutral voltages. Wye/Delta means the load
connection. High-leg panel layout/mixed-load neutral analysis is not implemented.
Cross-check: Continental Control Systems, Electrical Service Types and Voltages.
Numeric tests cover all 24 pair/mode/connection cases, invalid values/PF and
overflow. Widget tests cover exact entry, input replacement, mode switching,
retained state, clipped quarters and small screens with enlarged text.
The 29 new math/widget checks pass, along with 11 retained Power/Motor/AC Lab
regression checks. Visual capture inspected at 390 px; 320 px / 150% text passes.
Analysis reports no errors; pre-existing AC-state/style findings remain.

### Current keypad and spacing pass

- [x] Replace remaining Power Hub numeric-entry Android TextField dialog with
  the existing app keypad (Watts, Amps, Reactance, Inductance). Preserve current
  values and reject nonpositive/nonfinite entries.
- [x] Replace overlapping fixed Power input positions with responsive circular
  rows. PF/efficiency share a row on HP paths; Volts no longer stacks Watts and
  PF in the same position. Motor preview width stays unchanged.
- [x] Add HP efficiency and input-watts guidance to tips/top Info. No Power
  formulas changed. Existing broader numerical audit and AC Lab work remain.
- [x] Eleven Power Hub regression/layout tests passed; the two new keypad and
  small-screen checks also passed with actual fonts and settled animations.
  Analysis found no errors, with existing unused AC state/style findings.

The live motor preview is a set of **ampacity and protective-device checks**.
It does not yet choose a conductor gauge or a complete installed motor circuit.

- [x] One top Power/AC Lab row, Coming Soon placeholders, retained inputs.
- [x] Show/Hide Tips, saved visibility and finite introductory border cue.
- [x] Magnified selected dials, split Watts/HP circle and rounded live preview.
- [x] Common phase-aware voltage presets, line-to-line label and PF explanation.
- [x] Automatic Table FLC distinguished from the nameplate-current dial;
  temperature rise is a bubble and the separate overload form is removed.
- [x] Motor NEC opens the existing shared Code topic; direct 2023 current-basis
  verification completed. Ten focused UI and 45 independent motor checks pass.

**One phone checkpoint:** choose 5 HP, 240 V, single-phase, squirrel-cage and
inverse-time Breaker. Expect Table FLC 28.0 A; minimum wire ampacity 35.0 A;
breaker limit 70 A; minimum disconnect ampere rating 32.2 A. This is a preview
test, not a completed installation design. Nameplate amps/markings should change
the supported separate overload result without changing these table-based checks.

Remaining motor finish work:

- [x] Make readout labels/help plainer: minimum wire **ampacity**, selected
  breaker/fuse **limit**, minimum disconnect **ampere rating**, and separate
  overload **trip/rating limit**. Keep code details in NEC / optional Show Work.
- [x] Small-motor (<=1 HP) setup: explicit separate-device path for automatic
  start/permanently installed motors; nameplate-based 115/125% result. Built-in
  protection and uncertain/nonpermanent manual setups give method guidance,
  not an invented separate-device setting.
- [x] Filter current Motor presets: single-phase 120/208/240 V and up to 10 HP;
  three-phase 208/240/480 V and up to 20 HP. Squirrel-cage for either phase,
  wound rotor only for three-phase. No synchronous option. Notify preset
  adjustments on entering Motor or changing phase; re-synchronize dial values.
- [ ] Final hands-on phone review of small-motor setup and filtered dials.
- [x] Add a Show Work bubble in the bottom control row. Open a scrollable sheet
  with the actual table FLC, wire, selected protection, disconnect and supported
  overload arithmetic; distinguish device rating from instantaneous trip setting.
- [ ] Resume the remaining Power formula/input audit. AC Lab expansion and
  automatic wire-gauge selection are separate scope.

## October 26 — overload visibility and small-motor setup

- [x] Larger green live overload number; amber for missing input/setup. Table
  checks stay independent of nameplate amps.
- [x] Verified 2023 NFPA free-access viewer page 350: 430.32(B)(1) refers a
  separate overload device to (A)(1); (D)(1) covers permanently installed,
  nonautomatically started motors. Keep factory protection distinct and do not
  apply the separate-device limit to all small motors automatically.
- [x] Add Small motor setup bubble only at <=1 HP. Update Show Work, tips, top
  Info and existing shared motor Code topic with this supported scope.
- [x] Filter unsupported choices while retaining the independent engine's
  rejection checks. Other Power calculation voltage choices remain available.
- [x] 51 independent motor numeric/rejection checks pass, including small-motor
  separate overload at .5/.75/1 HP with both marking-based percentages.
- [x] Eight focused controls/phase/layout/navigation tests pass, including
  small-motor setup, green overload result, HP/voltage filtering, preset-change
  notice and magnified/landscape layouts. Analysis has no errors; existing unused
  AC state and style findings remain.

## October 26 — motor help and calculation steps

- [x] Expand top Info with table FLC versus actual nameplate current, readout
  meanings, inverse-time breaker, dual-element time-delay fuse, non-time-delay
  fuse and instantaneous-trip breaker explanations. The latter is not a fuse
  and requires a listed combination motor controller.
- [x] Rename Fast fuse to Non-delay fuse; show Breaker limit, Fuse limit or Trip
  limit in the live preview, alongside Wire ampacity min. Keep concise tips and
  optional Show Work rather than another input form.
- [x] Filtering audit identified and subsequently closed these gaps: synchronous
  type, single-phase HP above 10 and single-phase 277/480 V presets. The UI now
  filters them; the engine retains rejection checks for independent callers.

Device terminology cross-check: Eaton Bussmann Selecting Protective Devices
handbook 3002 and Schneider Electric Instantaneous Trip Circuit Breakers.
This help pass changes no motor table entries, percentage rules or <=1 HP scope.

Detailed implementation history follows; older descriptions are superseded by
the latest entries above.

## October 26 — current basis, load phase and nameplate bubbles

- [x] Verified the unlocked NFPA 2023 viewer, Article 430, section 430.6(A)(1)
  and (A)(2) (viewer page 343): ordinary motor table FLC supplies conductor and
  branch SC/GF calculations; separate overload protection uses nameplate current.
  Keep the stated motor scope/exceptions in the shared Code topic.
- [x] Rename the phase bubble **Load phase**. Use common 208/240/480 V line-to-line
  presets for three-phase; use the existing 120/208/240/277/480 V presets for
  single-phase. An explicit phase change from a 120/277 V preset selects 208 V
  and explains the adjustment. Choosing 208 or 240 alone does not choose phase:
  both can supply single- or three-phase loads. These presets are not every
  possible supply voltage or a complete set of motor-table columns.
- [x] Recreate/synchronize the voltage wheel when its phase-specific list changes;
  preserve a still-applicable voltage and its visible dial position.
- [x] Explain PF (watts/VA) and its effect on amps in contextual tips. Expose PF
  on both Watts-to-Amps and HP-to-Amps paths; prevent a zero-PF wheel choice.
- [x] Replace the separate Overload Details form with **Nameplate amps** and
  **Temp. rise** bubbles alongside service factor. Swipe nameplate amps in 0.5 A
  steps, or tap for an exact positive value. Retain exact custom values and keep
  an explicit unset position; never copy table FLC into the nameplate input.
- [x] Label the live automatic current **Table FLC**. Nameplate edits alter the
  supported overload result without changing FLC or table-based branch checks.
- [x] Motor's NEC button opens the existing shared "Which motor current do I use:
  table or nameplate?" Code topic, not another new category or heading.
- [x] Ten focused UI/navigation/motor/tips checks and all 45 independent motor
  numeric/rejection checks pass. Exact 10.25 A input, clearing/reselecting it,
  marking temperature rise, phase/voltage consistency, PF effects and shared
  Code navigation are exercised. Motor portrait preview inspected; analysis has
  no errors, with existing unused AC state/style findings retained for audit.
- [ ] Still pending: small-motor overload applicability/setup, complete table-valid
  HP/phase/type choices, and the rest of the ordinary Power/AC numerical audit.
  This UI pass does not expand the overload engine to all <=1 HP cases.

References: NFPA free-access 2023 viewer / 430.6; Eaton's 2023 NEC changes,
publication 11318 (430.6 current-basis reorganization); Continental Control
Systems electrical service types/voltages; Fluke 1735 manual PF definition.
No conductor/protection multiplier or motor-table values changed in this pass.

## October 26 — dial focus and motor readout polish

- [x] Magnify the centered wheel value and dim neighboring values on all dials.
- [x] Clip Watts/HP choices into two semicircles, with Solve Via outside the
  circle. Preserve both existing calculation paths and their inputs.
- [x] Give the live motor preview a full rounded border and subtle dark gradient;
  keep its portrait pinning and short/enlarged-text scroll fallback.
- [x] Round and simplify the overload input card, strengthen the entry button,
  and distinguish missing-setup prompts from numeric results. Replace raw
  "See 430.32(B)" in the result with Check Setup and contextual tips.
- [x] Power Hub tips reach the horizontal safe edges. A gentle border cue runs
  twice over six seconds on opening, then settles; respect reduced-motion mode.
  Shared tips defaults on other screens are unchanged.
- [x] Nine focused UI/navigation/motor/tips tests pass; portrait preview inspected.
  Existing analyzer findings are separate from this UI pass; no motor formula
  or NEC percentage changed.
- [ ] Next motor calculation work: explicitly identify protection/starting
  setup for motors 1 HP or smaller, then support appropriate overload results
  with nameplate data and direct 2023 source verification. Do not apply the
  existing >1 HP separate-device calculation to every small motor automatically.
  Thermal/electronic/integral protection and manually started cases require
  different applicability checks. This remains a visible scope gap, not a
  completed overload calculator for every motor.

Background reviewed for that distinction: Eaton 2020 NEC update 10970
(430.32(A)(2)/(B)(2)), NFPA CMP-11 development records and the app's existing
45 numeric/rejection checks. This review does not replace the adopted 2023 text.

## October 26 — approved navigation implementation

- [x] Keep one top selector row; remove the permanently displayed bottom row.
- [x] Add **AC Lab** at the end of the Power choices and **Power** at the end of
  the AC choices. Return to each mode's selected page/calculation and retain its
  input values. The selector arrows now work as well as swiping.
- [x] Preserve all existing Power/AC formulas and choices. No helpers removed.
  Unimplemented VARs / S / R / Phi have **Coming Soon** button labels and result
  placeholders, without fabricating numeric answers.
- [x] Add the shared collapsible Show/Hide Tips bar with guidance for the active
  mode/calculation; reuse its saved visibility preference. Keep Info and NEC.
- [x] Let the non-motor work area scroll above tips; show only the active input
  set and place its result below it. Keep the motor's portrait live preview.
- [x] Verify mode switching, dial/input retention, hide/show/reopen preference,
  coming-soon behavior and compact/large-text motor layout. Six widget tests pass;
  portrait preview inspected. Analyzer has no errors; existing unused AC state
  and style findings remain for the formula/layout audit.
- [x] Synchronize mounted/re-mounted dials with their stored input values. This
  also corrects the resistance wheel's old starting-value mismatch. Allow the
  motor preview to scroll in short/enlarged-text views; bound expanded tips so
  the controls retain usable room.
- [ ] Phone acceptance of the top-row mode switch and bottom tips.
- [ ] Later design option: evaluate a familiar **Ohm's law wheel** as a guide for
  choosing the unknown/known values. Preserve the live experimental interaction;
  no wheel redesign or new formula scope is part of this navigation pass.

Next implementation pass: close motor choice/state consistency and perform the
ordinary Power formula audit below. AC Lab remains accessible but still needs
its previously recorded input/formula review; navigation does not certify it.

## October 26 — finish decision and section-by-section checklist

User requested a review and short finish plan before further expansion. This
pass reviews source and updates the plan; it does not change the app UI or math.

**Recommendation: keep a focused working version.** Its useful distinction is
live cause and effect: choose an unknown, change known inputs, watch the answer.
Motor adds a practical circuit preview. Full game mechanics, new solver goals
and a broad automatic design tool are outside this first finish pass.

### Initial navigation proposal (superseded by approved implementation above)

- Keep one top selector for the existing Power/Motor calculations. Offer working
  choices; defer VARs instead of consuming a first-pass calculation slot.
- Remove the permanently visible bottom symbol row from the main workbench.
  Preserve its calculations for a later optional **AC Lab** entry, rather than
  deleting them. Do not require that lab to finish the main workbench.
- Put the familiar collapsible **Show Tips** bar at the bottom, with short help
  for the active calculation. Retain the top Info and NEC entry points.
- Have one clearly active calculation. Currently both rows can independently
  highlight a selection even though only one row drives the result.

### Finish in this order

1. [x] **Navigation and tips:** implement the agreed single-row layout, contextual
   Show/Hide Tips, clear active target and reachability above bottom safe areas.
   Test hide/show, goal switching, enlarged text and short views.
2. [ ] **Close the motor pass:** offer supported phase/HP/voltage/type choices or
   clearly explain unavailable combinations before they become a preview error.
   The current UI offers Synchronous, 277 V and larger single-phase HP choices
   that the existing engine rejects. Keep dials in sync with their stored inputs
   when switching goals. Exercise protection, service factor, temperature rise,
   optional nameplate amps and preview updates on a real phone. Retain the
   existing independent 45 numeric/rejection checks; verify any rule changes
   against current primary sources before implementing them.
3. [ ] **Audit ordinary Power goals:** Amps (Watts and HP paths), Volts, Watts,
   HP, Ohms and kVA. Show every input actually used, label units/phase clearly,
   reject invalid/nonfinite values and zero denominators rather than inventing
   a 0.0 answer. Use independent known examples, including balanced three-phase.
   The missing HP-to-Amps PF control is now fixed; the remaining input/math audit
   is still pending.
4. [ ] **Make the remaining Power layout responsive:** use the motor workbench's
   readable input/output separation; retain live dial changes and animation.
   The other Power paths still use a fixed 450-high input stack. Their results
   now follow below in a scrollable work area instead of floating over inputs.
   Do not claim the motor viewport tests verify those separate paths.
5. [ ] **Add optional Show Work:** one equation, the entered values with units,
   substitution and result. For Motor, explain each separate preview check with
   the shared NEC references. Keep ordinary tips short and details collapsible.
6. [ ] **Go/no-go phone walkthrough:** the selected unknown and necessary inputs
   are obvious; every visible control works; displayed dial values match those
   used; answers update immediately and remain readable; no overlap or hidden
   final controls. User decides whether this live experiment feels useful enough
   to keep. A working Power/Motor version can finish without an AC Lab.

### AC Lab findings — preserve and defer

- Z, XL, L, C and f have solve branches. S, R and Phi do not; they now show an
  unavailable message rather than a false zero. S overlaps apparent power/kVA;
  R overlaps Ohms. A later lab should clarify these relationships, not duplicate
  unexplained symbol buttons.
- The f helper uses reactance and inductance but the result says Resonant
  Frequency. Verify its intended question and name before presenting it as
  resonance; it currently does not use capacitance.
- Reactance bubbles in the L/C/f paths supply scroll items without a controller.
  The shared bubble builds a wheel only with both, and suppresses its tap for
  scroll items: those controls currently have no working entry route.
- The resistance state started at 10 while its wheel started at index 9 of a
  2,4,6,... list (20). Mounted-dial synchronization now reconciles that starting
  value; the remaining AC input/formula audit still applies.
- The lab needs its own formula/input/units and layout review before release.

History and already completed motor work follow below.

October 23, 2026: resumed after user accepted Load Calculator panel dragging.
Sources: `lib/power_equations_solver.dart` and `lib/power_formulas.dart`.

## October 23 — motor workbench direction and layout

- Keep Power Hub as a live "what happens if?" workbench: change a known input,
  see the outputs respond, and optionally explore the explanation. A future
  predict/reveal exercise can sit on top; no game mechanics needed for utility.
- Motor controls now wrap into separate, responsive dial cells instead of
  overlapping hard-coded positions. Ordinary Power/AC puzzle layouts remain
  separate follow-up work; their old fixed-size paths are not broadly verified.
- A compact motor preview is pinned above the scrolling controls in portrait,
  showing table current, minimum conductor ampacity, protection maximum,
  disconnect minimum and overload status. Very short views put it in the scroll
  so content is reachable. Full motor details remain below.
- Higher contrast nameplate controls, a rectangular input button, readable
  result cards and wrapping device labels replace the cramped two-column readout.
- No motor formulas changed; the existing 45 numeric/rejection checks pass.
  Four widget tests pass: motor layout at 390x800, 320x568 with 150% text and
  short 640x360 landscape, plus unavailable-goal behavior. HP changes update the
  preview, and portrait scrolling leaves it pinned. Preview image inspected.
- Remaining: numerical audit for ordinary Power/AC goals, responsive layouts for
  those non-motor paths, optional Show Work, and phone acceptance of this layout.

## October 23 — first solver correction

- Unsupported VARs / S / R / Phi selections now say Not Available Yet, with no
  numeric answer or unrelated input bubbles. Removed the generic 0.0 fallback.
- The Watts/HP Solve via selector is shown only when solving Amps.
- No formulas or motor-preview rules changed. Numerical paths, responsive bubble
  layout and the incorrectly named frequency goal still need their listed audit.
- The widget regression passes: VARs/S/R/Phi show no numeric answer, returning
  to Amps restores 12.5 A, and Watts retains 2400 W without Solve via. Analyzer
  reports no errors; existing unused capacitance/isEnabled warnings and layout
  style infos remain for the upcoming solver/layout pass.

Keep the bubble concept as an interactive equation workbench: choose what to
solve, enter known values in labeled bubbles, then see the answer and how it
was obtained. Give it a practical use and an optional learning view.

## First small pass to discuss

- [ ] Space the bubbles according to available screen width/height, following
  LAYOUT_GUIDELINES.md. Current grids are fixed at 450 high, with 100–140 sized
  bubbles and hard-coded positions; the result overlays the same space.
  Reserve a predictable result area and keep inputs reachable on small phones.
- [ ] Clearly mark the target bubble and distinguish entered inputs from the
  calculated answer. Show only the inputs needed for the selected equation.
- [x] Visibly defer goals that lack a solve path. VARs above and S/R/Phi below
  show an unavailable message instead of a generic 0.0 result. Implementing these
  calculation paths remains separate work.
- [ ] Add a Show Work foldout: equation, entered values with units, substitution,
  and result. Keep explanatory detail optional for quick field use.
- [ ] Review required inputs, zero denominators, nonfinite results, unit handling,
  and the supported single/three-phase paths before changing calculation logic.
  Numerical changes get independent worked examples; the user checks layout.

## Later possibilities

- Guided examples for apprentices: enter known values and explore their effects.
- Optional bubble rearrangement / swapping the unknown, after supported paths
  and compact-phone spacing are stable. Current bubbles animate; this review
  does not establish existing drag-and-drop equation solving.
- Saved worked examples and shareable results using the app's sharing pattern.
- A power-triangle illustration for watts, apparent power, reactive power, and
  power factor, with explicit assumptions and reviewed formulas.

Motor Circuit Preview already exists with separate table-current/nameplate
checks. Keep its code-specific audit in TODO.md; do not infer correctness from
this interface review or expand automatic conductor/protection selection here.

The October 26 checklist above supersedes the old cross-screen priority order.
Navigation is proposed for review; a broad solver rebuild or extra game features
are not implied by this document.
