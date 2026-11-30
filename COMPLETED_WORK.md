# Pipe & Wire — Completed

Updated November 26, 2026.

[Pending](CURRENT_FINISH_LIST.md) · [Release Work](RELEASE_WORK.md)

Checked items below describe implemented work or a specifically recorded phone
confirmation. They do not claim every iPhone or physical test is complete.

## Pipe

- [x] **Rack save/share cleanup (November 29):** saved rack names are reused
  on Share; fresh names start blank with a real cursor, a wider custom keypad
  and a bordered gradient dialog. Export names are clean `.pw` filenames;
  document IDs remain inside the file. **Save in app** now explains where to
  reopen the local copy. Seven focused dialog/file/workflow tests passed,
  including edits made after Save. Scoped Dart analysis has no errors.
  Native iOS attachment retention is implemented but awaits Xcode/device checks
  in Release Work; Yahoo delivery is not claimed fixed.

- [x] **Rack Builder:** current feature/visual pass accepted November 22.
  Android restart/reopen and Rack Files access were phone-confirmed.


- [x] **Bender setup:** shared catalog, named 555/881 profiles, supported minimum
  checks and Remember Last Setup implemented. Unverified machine limits stay explicit.


- [x] **Bending screens:** shared collapsed tips migrated; Back-to-Back keypad
  safe-area repair and Segmented radius-confirmation keypad dismissal implemented.

## Calculators

- [x] **Box Layout phone fit (November 29):** calculator fits the available
  height; one expandable tips bar remains fixed at the bottom. Removed duplicate
  Open Layout File action; PW provides file actions. Combined repeated guidance
  while retaining calculation readouts and result actions. 35 focused Flutter
  checks passed across layout/file/import workflows. Native iPhone PW badge and
  direct-open integration are prepared; Xcode/device verification is Release Work.

- [x] **Box Layout file exchange (November 29):** Jeremy confirmed Android
  export through Gmail to Yahoo on iPhone, Save to Files and successful in-app
  import as a new layout. Direct tapping, a PW file icon and reverse-direction
  sending remain release work. Subsequent export filename cleanup uses
  `box-layout.pw`; the internal file ID remains in the data.

- [x] **Pipe + Box Fill:** dashboard controls/swipe switching, voltage-drop wheels,
  neutral settings, concise tips and shared fill counting implemented.


- [x] **Box View:** anchored vertical view, organized splices, shared-neutral
  labels, exact endpoint selection, preview rollback, retained drafts and history.


- [x] **Devices:** optional Light/Receptacle/Switch, direct wire and pigtail
  connections, perimeter routing and explicit pink/purple switch-leg choices.


- [x] **Latest Box View corrections:** live percentage change for pass-throughs;
  six-action bordered Options menu. Latest targeted run: 27 tests passed;
  scoped workspace analysis found no issues. Phone review is separate.


- [x] **Box Layout:** current editor scope accepted; Android physical printing
  confirmed. Multi-row/strut editing, memory and rack transfer implemented.


- [x] **Load Calculator:** current standard-method dwelling/panel feature pass
  implemented, including saved equipment voltage and neutral/panel allocation.


- [x] **Small calculators:** shared tips implemented on fraction screens.
  Feet–Inch–Fraction's display-above-keypad trial is implemented locally November
  29; four phone-fit checks passed. Jeremy accepted the display first, Feet/Inches
  below it, and tips immediately below the operators. Triangle and Load Calculator
  keep their current layouts.


- [x] **November 29 calculator fit:** Feet–Inch–Fraction keeps its frame and
  tips above the safe area, with measurement-first instructions. Pipe/Box Fill
  sizes both visuals to their combined available height with less gap. Shared
  alpha-keyboard gaps are narrower, widening keys across its callers. Nineteen
  focused checks passed; the neutral prompt correction was already local.
  Follow-up: lowered both Pipe/Box visuals together to balance their position
  beside the derating panel; six focused fit/neutral-workflow checks passed.

## Tools & Reference

- [x] **PW launcher-icon trial:** cleaned circular badge with a simpler silver
  rim replaces Flutter launcher artwork. Android legacy/round/adaptive resources
  and all 15 opaque iOS AppIcon sizes generated and validated. Android native
  resource/APK builds passed and the update was installed on the Moto. Home-screen
  appearance and the next Xcode/iPhone build remain acceptance checks.



- [x] **Private website phone preview:** replaced the temporary Coming soon page
  with Jeremy's actual draft at pipeandwireapp.com. Packaged its stylesheet and
  logo correctly and enlarged the top artwork; checked phone-width rendering.
  The same encrypted password gate remains. Page, CSS and logo requests require
  sign-in on both live addresses. Phone review remains in Release Work; Desktop
  originals are preserved.



- [x] **November 29 short-phone layout:** bounded main-menu logo area replaces
  the measured, enlarged overlay; opening tools collapses sections. Power Hub
  reserves bottom safe-area space, uses height-aware dials and condenses extra
  headings on short screens. Device confirmation stays in Release Work.



- [x] **Power Hub:** main Ohm's Law/Motor workbenches, mode navigation, Show Work
  and tips implemented.


- [x] **Power Hub calculation audit — November 28:** 47 focused tests passed,
  plus 51 motor numeric/rejection checks. AC Lab frequency is correctly labeled
  as f = XL / (2πL), with XL/XC inputs distinguished. Invalid AC inputs and
  numeric overflow show a message instead of a fabricated zero. Scoped analysis
  has no errors (one existing unused-field warning and eight style notices).
  Current phone review remains pending;
  this does not close the separate full-suite failure triage or iPhone checks.

- [x] **Power Hub phone polish — November 28:** tips now lead with three setup
  steps and explain that two known inputs are required. Center answer sectors
  match the outside circles (V top, A left, W right, R/Z bottom). Motor Show Work
  has a silver border, dark gradient and header divider. Nine focused interaction/
  layout tests passed, including the sheet at small-phone, enlarged-text and
  landscape sizes. Jeremy confirmed the basic calculation results on Android;
  the latest appearance still needs a quick phone look.

- [x] **Power Hub compact layout:** Ohm's Law and Motor share a styled Show Work
  pop-up. Ohm's Law explains known inputs, formulas with actual values, the answer
  and symbols. PF is beside centered impedance; result and Show Work stay fixed
  below the scrolling controls. Nine focused tests passed, with an additional
  four-test Ohm's Law run confirming footer access and explanation sections.

- [x] **AC Lab presentation:** five named tools shown together, no Coming Soon
  choices or hidden second page; descriptions, formulas, units and shared Show
  Work added. Compact result/footer handles landscape; exact inputs update the
  answer. Focused checks include navigation, keypad entry, formulas, small-phone
  enlarged text and landscape. Latest phone appearance remains to be confirmed.

## Job Board



- [x] Foreman/worker UI, assignment/date/help changes and local file workflows
  implemented. Earlier Android dictation, clipboard, scrolling and local recall
  were phone-confirmed; current two-phone exchange is not claimed.

## Code

- [x] **November 28 stopping point:** Jeremy accepted the shared-neutral/Code
  clarification and chose to move on. This closes the feature/content pass;
  remaining physical/source verification is retained for later, not claimed done.


- [x] **November 28 conservative neutral default:** new/reset Pipe/Box Fill and
  Feeder work counts added neutrals automatically, without a first-neutral
  classification popup. CC retains explicit verified exclusions; saved choices
  are preserved. Added the 18-versus-12 CCC example (both 50%, but different fill).
  Twenty-seven focused neutral/Code/file regressions passed.


- [x] **November 28 shared-neutral clarification:** separate permitted MWBC
  arrangements from neutral CCC counting under 310.15(E)(1)–(3); add quick-count
  table, practical derating examples, grouping/disconnect/continuity notes and
  clear main-dashboard CC instructions. Pipe/Box Fill and Feeder no longer label
  every shared neutral as excluded from derating. Existing stored choices are
  preserved. Thirteen focused tests passed; physical acceptance remains pending.


- [x] First-release content edits and shared dwelling/service topics implemented.
  Recorded source rechecks and physical readability checks remain pending.

## Shared app work

- [x] **November 26 phone confirmation:** Jeremy used the PW menu, closed the
  screen and reopened an existing file with the work restored. Android file
  reopening is confirmed for the reviewed Pipe/Box Fill workflow; actual printing
  and Android/iPhone exchange were not established by this check.


- [x] PW file-menu button shared across Pipe/Box Fill, Box Design, Rack Builder
  and Box Layout; editable files, local recall and PDF workflows implemented.


- [x] Android build-tool/built-in-Kotlin and sensors_plus migration implemented;
  an earlier successful Android debug build is recorded in BUILD_COMPATIBILITY.md.


- [x] App display name set to Pipe & Wire; home-screen YouTube link implemented.
  Current iPhone acceptance and launcher artwork integration remain separate.

## Detailed records

Older notes are preserved for lookup, not another active checklist:
[previous finish list](docs/history/CURRENT_FINISH_LIST_2026-11-26_before_reorganization.md),
[previous general TODO](docs/history/TODO_2026-11-26_before_reorganization.md).
The tool-specific plan/audit files retain detailed implementation and test history.
