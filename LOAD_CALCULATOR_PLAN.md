# Load Calculator — proposed workflow and finish plan

Current work lists: [Pending](CURRENT_FINISH_LIST.md) · [Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md). Tool notes below are detail/history; use those three lists for current decisions.

## November 26 evening reconciliation

- [x] Current 2023 standard-method dwelling/panel feature pass implemented and
  closed; saved voltage, neutral/panel allocation and panel dragging are recorded.
- [ ] Cold-restart/reopen on current Android/iPhone builds and outstanding
  physical practice/readability checks remain unclaimed.
- [ ] Optional method, broader equipment-specific protection and 2026 comparison
  stay deferred; do not restart the original proposed workflow below.

CURRENT_FINISH_LIST.md's November 26 evening section is the next-session queue.

## October 23 — occupied-space and empty-space dragging

- Long-press drops now accept occupied spaces. Directly displaced circuits move
  into freed spaces first; mixed pole counts can reflow the remaining layout
  when needed. All previously placed loads must remain placed, without overlap.
- Empty spaces are draggable too: drop a gap onto a circuit to move the gap to
  that position (including a bottom position) and relocate the displaced circuit.
- Two-pole breakers remain atomic same-column pairs. A target that cannot fit
  the complete arrangement in the selected panel size remains unavailable.
- Explicit rearrangement may move circuits previously locked for balancing;
  changed circuit positions are kept. Automatic balancing is not run after a
  manual drop. Line totals, shared neutral allocation and local storage update.
- 49 focused panel, connection, service and save/reopen tests pass, including
  occupied and empty-space UI gestures, full-panel mixed-pole rearrangement,
  pair integrity, line totals and persistence. Changed-code analysis is clean;
  actual phone gesture acceptance pending.

## October 23 — save/reopen and direct panel access

- Found a save-flow gap: equipment Save updated the current worksheet, but local
  reopen depended on a separate Save Progress. Committed equipment edits/deletes
  now save automatically, with ordered writes and captured snapshots; valid
  general input changes debounce-save and section navigation also saves.
- Voltage already exists in every nameplate input basis and serialized record.
  Add regression coverage for VA, W and kW entries through save/reopen into the
  panel. Previously absent data cannot be recovered by inventing voltage.
- Refresh matching saved panel rows that lack voltage from known worksheet
  equipment, retaining explicit breaker values and differing manual rows.
- Added **10. Panel Schedule** as a direct entry below wire sizing. It opens the
  existing panel and reuses the current worksheet without requiring Results.
- 72 focused dwelling, source-refresh and panel tests pass, including a five-load
  VA/W/kW save/reopen walkthrough without Save Progress, followed by direct panel
  entry with every circuit placed and each equipment voltage retained. Changed
  source/test analysis is clean. Phone close/reopen remains an acceptance check.
  No reset, installation or saved-device-data removal done.

## October 23 — entry and NEC-reference closeout

- Removed the dryer-only motor-entry controls and per-appliance Assumed / Practice
  checkbox. Stored component data is retained; practice status is automatic from
  the example mode or existing record. No demand formulas changed.
- User approved two topics under the existing Load Calculations & Services
  category: Dwelling Load Calculations and Service & Neutral Sizing. The existing
  calculator NEC route now opens that shared dwelling topic, not a separate app
  progress page. Related links reuse Continuous Load, Branch Circuit Load Basics,
  Motors, Panelboards, neutral CCC and Grounding topics; branch/neutral CCC link back.
- Removed stale What Is Included So Far/status prose, optional-manual neutral
  instructions, and the old HVAC add-all-by-default description. New Q&A covers
  demand versus connected loads, motor allowance purpose, standard versus optional
  rules, automatic neutral connections/minimum checks and linked panel positions.
- Sources rechecked: Mike Holt 2023 Grounding of Services (newsletter 2959),
  Article 220 introduction (23_CALC_220.70.pdf), NFPA CMP-2 2023 baseline provisions
  in the 2026 development records (not proposed edits), and Goodman GPH16M
  equipment/heat-kit electrical data. References are recorded with each Code topic.
- Optional 220.82 is not implemented in this closeout. It requires its own eligible
  dwelling calculation, raw connected-load grouping, heating/cooling selections
  and validation. First 10,000 VA at 100%, remainder at 40% applies to its general
  group; it is not a shortcut applied to already-reduced standard subtotals.
- Validation: all 42 focused entry/HVAC/cooking/service/help/navigation checks
  passed together. Tests verify hidden dryer fields preserve existing motor and
  practice metadata, both Code-menu topics are reachable, calculator NEC shares
  the dwelling page and related-topic return navigation works. Scoped analysis
  has no errors/warnings; existing Code-menu controller/const informational lints
  remain. No APK install, commit or push performed.

## October 23 — linked panel styling and manual placement

- Matching muted accents, paired position labels and connecting stripes identify
  each two-pole circuit. Tap either half to edit the same circuit.
- Press and hold a placed circuit to drag onto valid highlighted spaces. Both
  poles move together, preserving which half was grabbed. Occupied/out-of-range
  destinations cannot displace other circuits. Edge scrolling resolves the actual
  visible space at release rather than a stale pre-scroll hover target.
- A manual drop updates line totals and the parent connection plan without
  rebalancing unrelated circuits. The moved circuit locks its chosen position;
  unlocking is available in Edit. Placement saves automatically. Source refresh
  retains an unchanged arranged layout, while changed source data/new eligible
  circuits can still trigger automatic allocation.
- 43 focused panel/connection/service checks passed. No commit, push or install.

## October 22 — automatic neutral connections and saved panel refresh

- Neutral sizing is on by default, including migration of pre-v10 worksheets.
  The same planned circuit allocation supplies the panel and neutral calculation.
  Saved 115/120 V ratings select planned L1/L2 connections automatically. At entry,
  230/240 V equipment records confirmed no-neutral or mixed 120/240 V wiring;
  voltage alone never establishes neutral use. Old missing facts have direct
  equipment-edit actions. Unknowns retain full-size neutral sizing and cannot
  confirm a reduced neutral. Manual connection overrides remain collapsed.
- Wire results show calculated L1/L2 currents, prominent neutral demand, a neutral
  category breakdown, selected neutral wire and full-size alternative. These are
  planning allocations, subject to actual installation verification. Perfect
  balance does not cancel the calculated service neutral demand. Mixed connection
  categories in an aggregate cooking/dryer group conservatively retain full
  neutral demand; no unsupported mixed-group reduction is taken.
- Panel records now save imported source snapshots. Source refresh updates
  untouched imported circuits while retaining user metadata edits, explicit breaker
  choices, deletions and locked positions. Legacy source fingerprints reconstruct
  known baselines; untouched old general/quantity groups become individual planning
  circuits. A source that cannot be reconstructed is preserved with the older-panel
  notice. Missing imported voltage opens the original equipment form and returns
  to the panel. The panel's actual saved allocation is reused after reopening.
- Info dialog and dwelling bottom tips have larger type and spacing on a lighter
  dark background. Motor help explains the extra 25% allowance first. Neutral
  minimum help separates the minimum floor from the selected neutral and GEC.
- Validation: 91 focused dwelling/panel/input/help tests passed. Includes automatic
  neutral connection resolution, balanced/unequal allocation, per-line motor
  allowance, schema migration, legacy panel refresh and preservation of edits/locks.
- Still pending: complete rule-specific branch protection and HVAC multi-circuit
  nameplate capture. Existing limited breaker suggestions are planning only; the
  app must not select HVAC protection from operating VA alone. No APK installed,
  no commit or push performed. Check the revised flow on the user's phone.

## October 21 — help restored and equipment-driven motor review

- Dwelling and Panel app bars include the Info control alongside NEC. Info gives
  a short overall workflow; Show Tips remains contextual. NEC and Info decorative
  rings repeat continuously, including after viewing help, and honor reduced motion.
  Test accessibility defaults disable decorative motion; dedicated tests enable it
  to verify continued animation beyond the previous three-rotation cutoff.
- Cooling button is now Add Air Conditioner. Standard thermostat comparison is
  the default for new worksheets; the switch is under Heating / Cooling Setup.
  Saved explicit mode choices are retained. Backup strips still count with a
  heat pump in heating mode; this does not change the demand engine formulas.
- Equipment entries accept an individual compressor/motor current and optional
  differing motor voltage. Metadata persists backward-compatibly on the appliance.
  Saving links its component automatically; existing manually entered motor data
  prefills when editing that equipment. Largest eligible motors are selected by the
  existing per-mode engine. Unknown component ratings are not inferred from total
  unit amps; incomplete HVAC entries have direct Complete Equipment Details actions.
  The manual picker and practice-only examples are collapsed secondary controls.
- View Results has a green border when the calculation is ready. Breaker/Wire Sizes
  has a direct Start Panel Schedule footer. Full-size neutral status explains when
  its selected wire matches the hots; reduced neutral still requires its own review.
- Panel cards label incomplete line totals PARTIAL and suppress the final imbalance
  card while loads remain unplaced. Placed-circuit counts and missing-voltage messages
  identify scope. Changed worksheet inputs produce an OLDER SAVED PANEL notice and
  explicit rebuild action; user-edited saved layouts are not silently overwritten.
- Validation: 83 focused dwelling/panel/input/help checks passed, including motor
  capture/save/reopen/edit reuse, legacy manual draft retention, continuous rings,
  reduced motion and partial saved panel behavior. Scoped Dart analysis clean.
- Follow-ups: extend shared collapsible tips to remaining app screens; finish
  rule-specific branch protection and HVAC multi-circuit nameplate capture. A full
  repository test pass is not claimed; older Job Board UI tests still need an audit.

## October 19 — input visibility, simpler sizing and automatic panel draft

- Equipment voltage is required at appliance entry for every rating basis. W/VA
  entries retain volts, preview current and persist it. Old entries without volts
  remain readable but require voltage when edited; do not guess their supply.
- Panel imports normalize equipment 115/230 V to nominal 120/240 V positions while
  preserving rated voltage/current and entered VA. Individual imports show voltage
  and current. Small-appliance/laundry circuits carry proposed 20 A ratings; a known
  120 V built-in microwave up to 1920 VA gets a labeled 20 A planning suggestion.
  These are not verified manufacturer protection selections. General floor-area VA
  is split into equal planning circuits (target 1500 VA), explicitly assumed.
- Opening, editing or rebuilding balances eligible panel circuits automatically.
  Locked positions remain protected. The balancing example is in a collapsed
  optional dropdown; no balance button is required for the real schedule. Unknown
  voltages remain unresolved with a specific message; existing edited drafts are
  not silently replaced when upstream inputs change.
- Input labels are separate, 17 px, white on dark screens. Inline keyboard scrolls
  the input header below the app bar; Done is a rectangular outlined button.
  Appliance Save/Cancel have equal size and shape; eligibility details collapse.
- Sizing options collapse together, leaving breaker/hot/neutral/GEC cards visible.
  Full-size neutral status is explicit. Next actions have green borders after valid
  general input (and complete motor check for that stage). HVAC cards/totals enlarged.
  Choosing motor equipment prefills its name and the appropriate current basis.
- Validation: 66 focused dwelling/panel/input tests passed; scoped Dart analysis
  clean. Includes mandatory voltage, 1500 VA / 120 V = 12.5 A, 230 V current
  preservation, automatic allocation, and keyboard header geometry.
- Remaining: complete rule-specific branch breaker selection and early capture of
  HVAC MCA/MOCP, heater multiple-circuit details and manufacturer instructions.
  Narrow the motor picker to relevant equipment without hiding legitimate motor
  components. An older Job Board test suite still has stale navigation/modal-keypad
  expectations; audit it before claiming a full repository test pass.

Current direction (October 18): basic circuits plus a staged 2023 single-family
dwelling calculation. Service/main sizing and conductor selection precede an
optional panel schedule. Preserve existing circuit and bending formulas. User
performs phone walkthroughs; use independent numerical checks for calculation changes.

## October 19 — simpler heating/cooling entry

- Main HVAC choices are Central Heating & Cooling (explicitly a heat pump) and
  Air Conditioning Only. Separate electric heaters and fans are tucked into Other
  Heating or a Separate Fan; gas/oil systems explain electrical-only fan/control input.
- Once a heat pump is entered, Add Backup Heat appears with an included-rating
  reminder. Each equipment editor now has a short, equipment-specific explanation
  above its fields. Bottom tips focus on nameplate units and avoiding double counts.
- Mode-comparison wording shortened; it still counts simultaneous heat-pump and
  backup-strip loads in the heating case. No formulas or saved equipment changed.
- Validation: 32 focused HVAC/load/service/practice tests passed, including a
  phone-size central-system and backup-heat entry walkthrough.

## October 18 — optional panel schedule draft (current)

- Results now ends with Start Panel Schedule. The separate saved draft copies
  connected load inputs, not service demand subtotals. Imported allowances and
  appliance groups need review/splitting into actual circuits; no breaker is guessed.
- L1/L2 cards show assigned VA, current and known input watts. Unknown/unassigned
  loads remain visible and excluded from line totals. Conventional odd/even panel
  positions support full-size 120 V and two-pole 240 V circuits, with position locks.
- Auto-Balance suggests circuit positions without changing loads or breaker ratings.
  It preserves locked circuits and never displaces an already placed circuit into
  unassigned. Example imbalance improves from 27.5 A to 2.5 A; example changes do
  not overwrite the saved real schedule. This is a heuristic, not a global optimum.
- Screenshot follow-up: panel and circuit editor explicitly retain a dark theme
  even under a light app theme. Each position labels its line; both columns
  alternate L1/L2 by row. The 12-space demo now has two named small-appliance
  circuits and explicitly says it is not a complete dwelling panel. Revised demo
  imbalance: 40 A before, 5 A after. All 16 panel tests pass; scoped analysis clean.
- Panel totals are a connected-load planning scenario, separate from service
  demand and neutral sizing. Verify the actual panel layout. No tandem/MWBC design,
  automatic branch breaker/wire sizing or code-complete panel design is implied.
- Validation: 73 focused dwelling/panel tests passed; phone-sized balance and
  breaker-grid previews inspected. Continue phone walkthrough before committing.

## October 18 — simpler progression and optional neutral reduction

- Every input stage now ends with full-width silver Next and Worksheet actions.
  Next closes the current stage, opens the following stage and scrolls to it.
- Cooking shows the demand allowance subtraction and explains why service demand
  can be lower than nameplate input. Motor Check shows a completion/needed status,
  explicit practice versus actual instructions and a direct worksheet action.
- Smaller-neutral calculation is now OPTIONAL, saved in calculateNeutral. The
  default uses neutral ampacity for the selected main without a reduction and does
  not require connection assignments. This does not establish actual line loading
  or automatically balance circuits; that remains an installation check. Completed
  connection assignments still provide a line-current check for main selection.
- Enabling Calculate a Smaller Neutral retains the connection-based engine below;
  incomplete choices block confirmation only in that mode. Existing saved choices
  remain available, but records without the new option default to no reduction.
  Old installation confirmations invalidate because the options fingerprint changes.
- The calculated-neutral demand is now a large result card when that option is
  enabled. Selected neutral wire is also a large card. Help text/checkboxes shortened;
  NEC help retains the detailed rule explanation. Ordinary wire-sizing baseline
  and all motor/calculation checks remain in force.
- Validation: all 57 focused dwelling tests passed, including full-width Next
  navigation through every input stage, default no-reduction completion and saved
  optional neutral choices. Scoped Dart analysis clean.

## October 18 — automatic neutral engine and service-only sizing

- Section 9 now focuses on service entrance; the service/feeder selector and
  manually calculated neutral/current fields are removed. The neutral derives
  from explicit load connections, not full-main ampacity or an inferred balance.
- Neutral Connections offers line 1/line 2 at 120 V, straight 240 V with no neutral,
  explicit equal distribution of general circuits, and the 120/240 V household
  cooking/dryer demand option. Unknown connections carry the full demand on both
  lines as a conservative preview and block installation confirmation.
- Applies 220.61(A) larger line-to-neutral demand and supported 220.61(B)(1)
  cooking/dryer 70% demand after category factors. Small cooking loads and cooking
  full-nameplate fallback portions are not reduced. No further over-200 A neutral
  reduction is taken. General distribution must match the actual installation.
- Separately compares heating/cooling neutral cases, includes neutral-connected
  motor increments without recounting their base, and preserves a conservative
  complete-unit A/C comparison floor when it involves neutral-connected equipment.
  Per-line motor allowances may conservatively exceed an overall-only allowance.
- Main selection also checks calculated line currents from the connection choices.
  Neutral selection satisfies calculated ampacity AND 250.24(D)/250.102(C)(1).
  Feeder EGC remains an explanatory reference under expandable help, not a service
  conductor choice. GEC remains a separate selected conductor.
- Version 9 saves per-load connection snapshots. Versions 1–8 retain load/motor
  progress; old manual-neutral/feeder choices are superseded and installation
  confirmation is cleared. Changing a load requires reviewing its connection.
- Benchmarks: the supplied book's category totals with explicitly equal 120 V
  distribution give 22,909.75 VA equivalent neutral / 240 = 95.4573 A; 175 A main,
  1/0 Cu hot with dwelling allowance, 3 AWG Cu neutral, 6 AWG Cu GEC. Actual single
  120 V appliances instead use their assigned line and 120 V, never an assumed half.
- Rule references: [2023 service neutral minimum and maximum unbalance](https://www.mikeholt.com/newsletters.php?action=display&letterID=2959),
  [Mike Holt's explanation of 220.61 neutral demand and reductions](https://www.ecmweb.com/national-electrical-code/code-basics/article/21129110/loads-calculations-part-2).
- Remaining: optional dwelling method, full panel/circuit schedule, automatic
  special loads, correction/adjustment/cable restrictions, voltage-drop upsizing
  and equipment/AIC/utility checks. The 75°C baseline still applies.
- Validation: 56 focused dwelling tests passed, including textbook totals,
  asymmetric 120 V loads, both HVAC modes, neutral motor allowances, phone menus
  at enlarged text, v8 migration and v9 save/reopen/connection invalidation.

## October 18 — results cards and initial breaker/wire sizing (superseded above)

- Results now use large demand/current/service cards and separate category demand
  boxes. Breaker & Wire Sizes follows Results as section 9.
- Main rating, two hot conductors, neutral, copper feeder EGC and copper GEC are
  selected for one 120/240 V conductor set under the stated 75°C baseline.
  Copper/aluminum, service/feeder, optional qualifying 310.12 dwelling allowance,
  main override and electrode connection are selectable. Supported mains 100–400 A.
- Neutral defaults to conservative full-main ampacity; reduced neutral accepts a
  separately calculated 220.61 current and checks the service/feeder minimum.
  Automatic neutral-demand calculation and individual leg allocation remain pending.
- Version 8 preserves sizing choices and installation confirmation; versions 1–7
  reopen without losing prior loads/motors. Load or sizing edits invalidate review.
- Outside this stage: correction/adjustment, cable-specific restrictions, parallel
  conductors, voltage-drop upsizing, fault/AIC selection and utility requirements.
- Reference tables: NEC 2023 240.6, 310.16, 310.12, 250.102(C)(1), 250.122,
  250.66; neutral minimums 250.24(D), 215.2(A)(2). Manufacturer ampacity cross-check:
  https://www.cerrowire.com/wp-content/uploads/2021/04/Cerrowire_Ampacity_Chart_210405.pdf
- Separate follow-up: audit the legacy Feeder Calculator aluminum ampacity table;
  this new stage uses its own verified 75°C table, not that older data source.
- Validation: all 43 focused dwelling tests passed; scoped analysis clean.
  Includes main/phase/neutral/ground numerical checks, 310.12 rating-table checks,
  phone layout at enlarged text, save/reopen, v7 migration and invalidation.

## October 18 — optional-field spacing and simpler motor entry

- Other Equipment dropdown has 24 px top inset before its first field, shorter
  field labels and consistent child spacing. Widget geometry check at 390×844
  and 130% text verifies the floating label clears the dropdown subtitle.
- Motor section shows practice action and View Results first. Actual motor
  entry is a separate dropdown, initially closed for practice. Assumed legacy
  motor drafts also expose the practice action even when the global practice
  switch was off; adding examples explicitly enables practice mode.
- Manual entry asks which equipment contains the motor and displays equipment
  names as full-width choices. A sole possible source is selected automatically.
  It is captured when confirmed and cannot silently switch to a changed source;
  source confirmation is deliberately cleared when restoring a manual draft.
- Manual button now says Save Motor. Error messages identify the single missing
  step rather than saying “choose existing load.” Calculation rules unchanged.
- Back from ANY expanded section, including worksheet/results, collapses it and
  keeps the section near the viewport. It does not reopen General Inputs or
  reset values. Only Back from the collapsed list leaves Dwelling Load.
- Validation: all 35 focused dwelling tests passed. The 10 results/navigation
  tests were rerun successfully after the source-confirmation guard.
- Next remains the separate 2023 optional dwelling method; do not mix demand
  rules between methods. Neutral/conductor sizing follows.

## October 18 — clearer Results and practice flow (earlier stage)

- Results now lead with numerical VA and equivalent current. If motor review is
  unfinished, show a prominently labeled RUNNING SUBTOTAL, excluding stale,
  overallocated or uncommitted motor entries. Do not show a service rating or
  enable completed-review confirmation for that incomplete subtotal.
- The detailed demand calculation and valid linked-motor results are unchanged.
  Invalid additional demand still prevents a result instead of silently becoming 0.
- Other calculated equipment demand and notes are under an optional dropdown,
  with EV charging/pool/spa/outbuilding examples. Supply voltage is explicitly
  labeled, so “120/240 V” is not mistaken for a calculated result.
- Practice action adds/links missing HVAC motor examples immediately and only
  once. Uses each whole-unit VA as an illustrative motor placeholder at assumed
  240 V; this is NOT a verified individual motor FLC/RLA or an actual equipment
  rating. Saved components have an explicit practice current basis and assumed
  flag. Success/duplicate notices are inline so they do not cover navigation.
- Motor explanation distinguishes the existing equipment base from its extra
  allowance and explains heating/cooling operating cases in plain language.
- Back from input sections collapses the section and stays in Dwelling Load.
  Back from worksheet/results returns to general inputs; another Back closes
  the inputs. Only Back from the collapsed section list leaves for Mode.
- Validation: all 34 focused dwelling tests passed, scoped analysis clean.
  New phone tests cover incomplete-but-visible numeric subtotals, one-click
  practice additions, duplicate prevention, saved practice provenance/reopen,
  exclusion of stale motor contributions and hardware/toolbar Back behavior.
- Next requested workflow: add the 2023 optional dwelling method as a separate
  method choice and calculation engine, sharing the Results layout. Keep
  standard/optional rules separate. Then continue neutral and conductor sizing.

## October 18 — connected motor review and demand results (previous stage)

- Largest Motor Check now commits individual motor components to a review list,
  linked to an existing fixed-appliance, dryer, cooking or HVAC input snapshot.
  Base load is not added twice. Enter the applicable Article 430 FLC or Article
  440 compressor current and voltage; the app does not infer these from HP,
  MCA, breaker ratings or complete combined-appliance current.
- The engine selects one largest applicable motor per operating case, applying
  its extra 25% outside category demand factors. With confirmed noncoincident
  operation, compare the motor-adjusted cases BEFORE choosing the result.
  Without that confirmation, all entered HVAC equipment plus one largest-motor
  increment is counted. Shared-mode equipment is counted once in each case.
- For 2023 220.60's smaller noncoincident A/C case, a complete entered A/C group
  can be larger than an individual compressor component. A conservative
  complete-unit comparison floor is applied and DISCLOSED when it governs the
  comparison increment. It can overstate a component-only calculation; this is
  a load-based starting point, not a claim to minimum final installation sizing.
- Motor-bearing HVAC entries require a linked component review. Missing/stale
  source links, component sums exceeding the original unit VA, unfinished motor
  entry fields, invalid/overflowing totals and invalid additional demand block
  Results. Changed source snapshots require removing/relinking the motor.
- Results show category demands, motor-adjusted HVAC case, other calculated
  demand, total VA and equivalent current at 240 V. After completeness review,
  show the next listed load-based service rating, with the one-family 100 A
  minimum. Above 400 A refers for larger-service design instead of extrapolating.
- Additional demand is a MANUAL already-calculated VA amount, with notes
  required for nonzero entries. EVSE, pools/spas, managed loads, outbuildings,
  continuous-load requirements and other special rules are NOT automated here.
  User must calculate and reconcile those loads and any included allowances
  before completing review. Do not describe this as a universal full NEC engine.
- Review is tied to a fingerprint of inputs, committed motor records, mode
  confirmation and additional demand. Changing those inputs invalidates review;
  v7 save/reopen preserves an unchanged reviewed worksheet. v1–v6 migrate, with
  legacy motor preview inputs kept as an uncommitted draft, never auto-applied.
- Accordion navigation scrolls the newly opened section into view. A scrollable
  column preserves all eight section headers and reliable direct navigation.
- Validation: all 32 focused dwelling tests passed; scoped analysis clean.
  Smith-house check: 38,809.75 VA / 240 = 161.7072917 A → 175 A load-based rating.
  Tests cover motor-driven mode changes, dominant heating, shared loads,
  simultaneous heat pump/strips, the conservative A/C floor, exact-rating versus
  slightly-over boundaries, overflow, linked-entry save/reopen and stale links.
- Remaining: neutral demand, service/neutral conductor selection, grounding,
  individual leg loading and final equipment/main-breaker selection. Panel
  schedule follows. Add automated special-load support separately as needed.
- References: 2023 220.50, 220.60; 430.24; Article 440 Part IV;
  230.79(C); Table 240.6(A). Published 2023 reader:
  https://link.nfpa.org/free-access/publications/70/2023

## October 18 — largest motor allowance preview (earlier stage, superseded above)

- Added a separate Largest Motor Check before the worksheet. Records equipment
  name, calculation amps/volts, Article 430 FLC versus Article 440 compressor
  current source, base-inclusion confirmation and practice flag. Single-phase only.
- Shows base VA, extra 25% and the 125% reference total separately. Practice
  example 40 A × 240 V gives 9,600 VA base plus 2,400 VA allowance.
- This is deliberately an allowance PREVIEW, not automatically added to the
  combined subtotal. It does not yet select/verify the largest motor across
  all entries, reconcile 220.53 treatment or resolve the motor-inclusive 220.60
  comparison. Do not mark those checks complete or enable final service sizing.
- Avoids treating a complete appliance rating as one motor or adding a motor
  base twice. Does not use starting amps, MCA or breaker ratings as motor FLC.
- Save format v6 retains older drafts and stores the motor-review inputs;
  reset clears them, worksheet Back keeps them. Existing v5 HVAC data preserved.
- Validation: all 25 focused dwelling tests passed; scoped analysis clean.
- Primary manufacturer reference for the 430.24 allowance structure:
  https://productinfo.se.com/0100db2301_elecdistfunddesignguide/viewer?docidentity=LoadPlanning-A48A0BDD&extension=xml&lang=en&manualidentity=DocumentTypeProductCategoryRangeNam-A482E1D1

## October 18 — heating and cooling base-load stage

- Added electric space heat, air conditioners, heat pumps, auxiliary electric
  heat and blowers/air handlers. Each supports editable nameplate units,
  quantity, practice examples, edit/remove and saved original input values.
- Each entry identifies Heating, Cooling or Both modes. Shared loads count
  once in each scenario; heat pumps remain included with auxiliary heat.
- Default counts all equipment together. A user-confirmed noncoincident choice
  compares heating and cooling scenarios, without presuming interlocks or
  non-simultaneous operation for independently controlled systems.
- Worksheet explicitly labels this as an HVAC BASE before motor allowances.
  Published 2023 220.60 also has motor/A/C provisions; the larger raw scenario
  alone is not the completed motor-inclusive demand. Implement that next,
  alongside 220.50 and applicable 430/440 rules, before service/main sizing.
- Input guidance distinguishes electrical input from BTU/h, tons, motor output,
  MCA and breaker/MOCP ratings, and warns against duplicating an included blower.
- Save format v5 retains v1–v4 drafts and adds HVAC entries and mode confirmation.
- Validation: all 23 dwelling/general, dryer, cooking and HVAC tests passed;
  scoped analysis clean. Includes shared-load comparison, heat pump plus
  auxiliary heat, overflow rejection, input provenance, phone-width entry,
  v4 migration, save/reopen and worksheet Back navigation.

## October 18 — household cooking stage

- Added “Ranges, Ovens & Cooktops” before the worksheet, with explicit equipment
  types and per-entry nameplate/quantity, edit/remove, practice examples and all
  existing input units. Cooking starts in kW; actual ratings are blank.
- Separate 2023 220.55 service/feeder engine: Column C baseline; optional Note 3
  Columns A/B checked when ALL table appliances fit those smaller bands. Mixed
  A/B groups use each column's own group count. Entries <=1.75 kW stay at 100%.
- Range-only groups in the verified Notes 1/2 bands use the 5%-per-kW increase,
  with >=0.5 kW as a major fraction; unequal qualifying ranges below 12 kW are
  counted at 12 kW for the average before applying that increase.
- Mixed large groups outside implemented notes, non-range equipment >12 kW and
  equipment >27 kW retain full connected nameplate load, visibly identified.
  This is a conservative baseline, not an assertion that no reduction is possible.
- Scope remains single-phase household feeder/service demand. Does not calculate
  range branch circuits, group separate cooktop/ovens as one branch appliance,
  address commercial kitchens, or perform three-phase phase allocation.
- Save format v4 adds cooking type and entries; v1–v3 drafts retain existing
  inputs, fixed appliances and dryers. W/kW assumptions and practice flags persist.
- Cooking demand is in the PARTIAL combined subtotal. NEC guide now explains
  the table paths and separate branch-circuit requirements.
- Published 2023 Table 220.55 and notes checked in NFPA free reader, page 100/918:
  https://link.nfpa.org/free-access/publications/70/2023
- Example checks: 12 kW range → 8 kW; 16 kW → 9.6 kW; one 6 kW wall oven → 4.8 kW;
  12.49/12.5 kW major-fraction boundary, 3.5/8.75 kW band boundaries, unequal
  ranges, mixed A/B counts and full-nameplate fallback are covered by tests.

Next: motor additions, motor-inclusive HVAC comparison and other applicable
loads. Final service/main, neutral and conductor/grounding
sizing still follow those equipment stages. Neutral question-led guide remains queued.

## October 17 — fixed-appliance stage and worksheet navigation

Validation: sixteen focused tests passed across dwelling, mixed-circuit and
overload/save flows. New dwelling/NEC code has no analysis issues. Checks include
per-dryer floors, table boundaries, a 4 kW dryer contributing 5,000 VA, separate
saved dryer entries, reopening old v2 drafts and NEC-guide navigation.

Latest step: separate Electric Clothes Dryers section and 220.54 model. Floor
each dryer at 5,000 W/VA (or its larger nameplate) before summing and applying
Table 220.54, for this single-phase workflow. Gas dryers excluded. Input basis,
practice flags and worksheet conversion assumptions are retained. Save format v3
adds a separate dryer list and reads old v1/v2 drafts. Dryers never enter the
220.53 appliance count. Worksheet remains PARTIAL; no branch breaker, neutral or
service conductor result is implied. Published rule/table checked in 2023 NFPA
free reader page 99 of 918. Table factors: 1–4 100%; 5 85%; 6 75%; 7 65%; 8 60%;
9 55%; 10 50%; 11 47%; 12–23 47% minus 1% per dryer over 11; 24–42 35% minus
0.5% per dryer over 23; 43+ 25%. Three-phase allocation is outside this workflow.

Replaced duplicate saved-folder toolbar icon with a white NEC button and rotating
intro ring; Saved Circuits labeled buttons remain. Added the same NEC access to
Dwelling Load. Guide links to existing branch-current, neutral CCC, bond-location,
GEC and full code index screens. Add/Review controls now use rectangular silver
gradient styling rather than default pill outlines.

Neutral guide is queued: existing NeutralCccCodeScreen covers 310.15(E) counting,
GroundingBondingCodeScreen covers bond locations/parallel paths, and GEC topic
covers 250.66 sizing/electrode exceptions. The Load Calculations & Services menu
currently contains continuous-load and branch-load topics; add a dedicated
question-led service neutral topic there. Cover 220.61 unbalance, 250.24(D)(1)
minimum Table 250.102(C)(1), normal return and service fault-return purposes,
required route with service conductors, downstream isolation, EGC/GEC differences,
and why a smaller neutral must satisfy BOTH calculated load and applicable minimum.
Consider parallel-service details separately. Verify actual code text before
numeric sizing. Planning source: Mike Holt, Grounding of Services (2023):
https://www.mikeholt.com/newsletters.php?action=display&letterID=2959
Practice/examples clarity is also queued for a short walkthrough after equipment.

IMPORTANT correction after textbook comparison: directly read published 2023 NEC
Informative Annex D in the NFPA free reader (reader pp. 837–838 of 918). Its opening
Power Factor note assumes the same PF for all loads for convenience. Example D2(a)
(OPTIONAL method, 220.82) explicitly assumes range, water heater, dishwasher, space
heating and dryer kW ratings equivalent to kVA; the listed dishwasher is 1.2 kW.
This is a stated example convention, not a blanket requirement or proof of actual
PF=1 for every appliance, nor a standard-method rule inferred from an optional
example. The user's 2011 standard-method textbook also explicitly uses W/kW
numerically as VA. Previous advice demanding PF before any dwelling worksheet
entry was too categorical. Proposed next UX: ordinary input watts accepted with
a clearly recorded worksheet-equivalence assumption when used as calculation VA;
known VA/amps and optional PF remain available. Do not silently label an assumption
as measured apparent power, or transfer it to exact branch-current/motor sizing.
Implemented follow-up: input choices are VA, Amps + volts, Watts, kW and kVA.
W/kW with blank PF use the explicitly labeled worksheet-equivalence assumption;
known PF remains a collapsed optional section and invalid nonblank PF is rejected.
kW/kVA scale by 1,000 once; original units/value and optional PF persist for edits.
Conversion assumptions stay separate from practice-rating flags, appear in entry
summaries and are called out in results. Reworked the review dialog with pinned
bottom tips, independently scrollable inputs and a short optional PF label.
Basic Circuit already offered optional PF: preserved its formulas/defaults and
moved the expanded PF explanation into its bottom info bar. Thirteen combined
checks passed before adding kilo units; all twelve dwelling tests passed afterward.
Source: https://link.nfpa.org/free-access/publications/70/2023 (Annex D, D2(a)).

Earlier nameplate implementation (superseded by optional PF above): offered VA, Amps + volts
and Watts + PF. Single-phase VA = A x V, or electrical input W / known PF;
PF is never silently assumed for motors/appliances. Explicit resistive PF 1
shortcut is available. Live preview and saved nameplate provenance retain the
original input basis/values for editing and worksheet review. Older VA-only
entries remain readable. Guidance distinguishes an identified total operating
rating from component amps, breaker size, MCA and starting/locked-rotor amps.
User's described dishwasher, IF OPER 10 A is the total rating: 120 V x 10 A =
1200 VA; don't add the listed motor/other components to that total. Label/model
interpretation is conditional until confirmed from the appliance documentation.
Conversion reference: https://www.fluke.com/en-au/learn/blog/electrical/electrical-glossary

Phone feedback follow-up: replaced the light appliance dialog with an explicit
dark theme, silver border and red controls (the dialog route had inherited the
outer app theme instead of the dwelling screen theme). Added common-appliance
checkboxes for dishwasher, disposer, electric tank water heater, built-in microwave
and trash compactor. Checking opens review before adding; pencil edits, unchecking
removes. Custom entries remain available without duplicating common entries below.

Practice suggestions are editable assumed VA: 1500, 756, 4500, 1800 and 960
respectively. They are teaching examples, not universal nameplates, code allowances
or appliance output wattages. Actual mode leaves the rating blank. Saved assumption
flags persist independently of turning practice mode off. Suggestions do not
automatically confirm 220.53 eligibility. The disposal example uses 120 V x 6.3 A:
https://www.insinkerator.com/documents/badger-5-specifications-en-us-70752.pdf
The tank-water-heater example represents non-simultaneous resistive elements:
https://files.rheem.com/blobazrheem/wp-content/uploads/sites/2/PPE-SE-Rev-1_Smart_Electric_WH_PlumberBrochure.pdf
Other suggestions are illustrative editable planning assumptions. Cooking, dryers,
HVAC and EVSE remain separate future sections. Eight focused tests passed; scoped
analysis found no issues, including light-host/dark-dialog and practice-only prefills.

- Added fixed-appliance entries: name, nameplate VA, identical-unit quantity,
  explicit 220.53 eligibility confirmation and assumed/practice flag; edit/remove.
- Count qualifying appliances, not entry rows. Four or more qualifying appliances
  permit 75% on that group; other entries remain at 100%. Eligibility requires at
  least 500 W OR 1/4 hp, fixed in place, on the same feeder/service. VA by itself
  does not establish the wattage threshold.
- Household cooking, dryers, space heat, A/C and EVSE are expressly excluded from
  this group and remain future dedicated sections. Motor additions remain pending.
- Worksheet shows general demand, individual fixed-appliance connected loads,
  appliance demand and their PARTIAL combined total. No service/neutral/wire result.
- Save Progress v2 retains appliance details and assumed flags; reads v1 general-only
  drafts without losing their area/circuit counts.
- App-bar and Android Back from worksheet return to inputs, retaining current entries.
- Verified 2023 text reprinted with NFPA permission by manufacturer Leviton:
  https://captaincode2023.leviton.com/node/319
- Seven focused tests passed: threshold/count logic, validation, precision,
  legacy draft migration, adding/saving/reopening appliances and Back behavior.

## October 17 — confirmed 2023-only first implementation

Latest user decision supersedes the comparison proposal below: implement 2023
first; defer a separate 2026 Changes category. Do not mix editions in a calculation.

Implemented a separate Dwelling Load route from the calculator Mode section:
- Single-family, standard method, 120/240 V single phase.
- General floor-area load at 3 VA/ft², small-appliance and laundry allowances,
  and the Table 220.45 demand tiers, with every subtotal shown.
- Practice example explicitly marks assumed inputs; local Save Progress reopens
  this worksheet. Appliance example ranges are still a future step.
- Verified the published 2023 free reader: 220.5(C) floor-area wording no longer
  lists garages among exclusions; 220.41, Table 220.45 and 220.52 govern this stage.
  Source: https://link.nfpa.org/free-access/publications/70/2023
- Numerical reference: 3,575 ft² + two small-appliance circuits + one laundry
  circuit = 15,225 VA connected and 7,278.75 VA general demand, before equipment.

Next: ranges/cooking, dryers, HVAC/noncoincident loads and
motor treatment. Then complete service/main rating, separate neutral demand,
service conductors and grounding selection. Panel schedule follows those results.
This partial worksheet is NOT a completed service sizing calculation.

## October 17 — edition selection and adoption follow-up (earlier discussion)

User reconsidered 2023-only priority after viewing the published 2026 reader and
suggested an in-app 2023/2026 comparison. Recommendation: explicit 2023 / 2026
selection per job, with a separate Compare Editions result; final delivery order
is still being discussed, not a completed dual-edition engine.

- Availability of the national model code does not establish the edition required
  for an individual permit/job. Adoption and amendments are jurisdiction-specific;
  distinguish an effective date from an adoption announcement or future transition.
- Official Massachusetts page confirms the 2026-based state electrical code,
  effective April 24, 2026, with state amendments:
  https://www.mass.gov/info-details/massachusetts-electrical-code
- Texas TDLR September 1 adoption announcement and the August 28 adopted-rule
  publication confirm 2026 adoption with an outdoor-GFCI modification:
  https://www.tdlr.texas.gov/news/category/electricians/
  https://www.sos.state.tx.us/texreg/pdf/backview/0828/0828is.pdf
- California's official 2025 CEC history note adopts the 2023 NEC with amendments,
  effective January 1, 2026 (a 2026 effective date is not a 2026 NEC edition):
  https://www.dgs.ca.gov/-/media/Divisions/BSC/02-Codes/Errta-01012026-Pt3-CEC-locked.pdf
- No audited national count of electricians using 2026 was established. Unofficial
  trackers disagree; do not turn a state-edition tally into practitioner usage.
- Store edition and calculation method with each saved project/result. Never
  silently switch an existing calculation when the default/new edition changes.
- Comparison uses separately verified edition-specific engines, input requirements
  and references, not merely a 3-to-2 VA/ft² toggle. Show demand and conductor/rating
  differences, as supported, while keeping the selected job edition authoritative.
- National NEC calculation support must not be presented as automatic coverage of
  every state/local amendment; jurisdiction confirmation remains a job setup item.
- 2026 free-reader legal agreement was accepted by the user. Article 120 was then
  opened at viewer page 81 of 1005; prior access-agreement pending notes are historical.

## October 17 — revised flow, Practice Mode and edition comparison

User clarified the desired order: single-family dwelling demand calculation,
service/main protective-device rating, hot/neutral service-entrance conductors
and grounding selections, THEN an optional Panel Schedule action at the end of
Results. A panel schedule must not be a prerequisite for service sizing.
Keep inputs separated into expandable sections; no new engine implemented yet.

### Practice Mode / planning assumptions

- Separate Practice/Planning from a calculation using verified job/nameplate data.
- Offer explicitly identified sample appliance inputs, or editable low/high ranges,
  for users who do not know the equipment yet. No arbitrary universal oven/HVAC
  rating. Curate input ratings from identified manufacturer examples before
  supplying numerical presets; do not confuse appliance output power with input.
- Preserve provenance per load: actual nameplate, user assumption, sample model,
  or code-required minimum/demand rule. An example rating is not a code allowance.
- Display assumptions alongside the worksheet and keep a Practice/Estimated
  label on saved/exported results. An assumed range yields scenario results,
  not proof that unknown final equipment is covered.
- Let the user replace example inputs with actual equipment later, retaining the
  original scenario as a separate saved copy if desired. Required NEC allowances
  continue to apply in practice calculations.

### Result-to-panel continuation

- At the bottom of the completed service/conductor Results: Create Panel Schedule.
- Carry entered equipment/load identities, voltage/system and service/panel data
  forward. Do not treat demand-reduced service VA as actual branch-circuit loads.
- Assign circuits/poles to actual legs/phases; show totals and imbalance. Neutral
  calculations need the actual load connections; harmonic/nonlinear and system
  cases require applicable separate treatment. Do not infer a zero neutral from
  superficially balanced phase totals.

### Initial confirmed 2023/2026 comparison (not a completed rule audit)

- User still wants 2023 first. Keep 2026 as a separate explicit edition, never a
  mixture of reference numbers and factors.
- NFPA specialist Dean Austin's May 19, 2026 article describes Article 220 moving
  to Article 120, and dwelling minimum feeder/service unit load moving from
  2023 220.41, 3 VA/ft², to 2026 120.41, 2 VA/ft².
- The same article identifies 2026 120.13 as the separate dwelling branch-circuit
  load calculation retaining 3 VA/ft². Do not apply the service-unit-load reduction
  indiscriminately to the number of general branch circuits.
- Verify all other demand tables, optional-method changes, neutral and conductor
  provisions against the published chosen edition before implementation. NFPA
  development reports are navigation/context, not substitutes for adopted text.
- Author's article (NFPA technical specialist, not an official NFPA interpretation):
  https://www.ecmweb.com/national-electrical-code/article/55371139/changes-to-dwelling-unit-calculations-in-the-2026-nec

### Reference access opened October 17

- Existing Mike Holt 2023 grounding/neutral and Eaton selector tabs retained.
- Official NFPA 2023 free reader opened and moved to Informative Annex D (viewer
  page 837 of 918): https://link.nfpa.org/free-access/publications/70/2023
- Official 2026 free reader opened:
  https://link.nfpa.org/free-access/publications/70/2026
  It currently requires the user to review/accept its legal access agreement;
  agent did not click I AGREE. Paid LiNK route showed the trial had expired.
- NFPA provides free online reading and paid LiNK digital access. The free
  agreement describes online-only reading without print/save/copy functions.
  LiNK advertises online/offline access; this is distinct from a standalone PDF.
  A current official standalone 2023/2026 NEC PDF purchase was not verified.
- No subscription, account changes or paid purchase performed.

## October 17 — dwelling/service and motor scope discussion

User supplied two NJATC Code Calculations textbook photos (Chapter 8, Smith house,
Problems 8-9 through 8-12). The second page explicitly says based on the 2011 NEC.
User confirmed **2023 first, matching the app** in response to the edition question.
This section records the proposed workflow; no new calculation engine or motor
sizing results are implemented by this discussion.

### Proposed next useful slice

- Replace the vague Service Check name with a clearly identified Building Load
  or Service & Feeder workflow (final label still proposed).
- Start with one dwelling, 120/240V single-phase, standard method, 2023 NEC.
  A named panel schedule is useful but need not block this requested dwelling
  worksheet. Optional dwelling, multifamily and non-dwelling methods remain
  separate delivery chunks with eligibility checks.
- Guided entries: job/method/supply, floor area, small-appliance/laundry circuits,
  fixed appliances, dryers, cooking equipment, heating/cooling, motors and other
  applicable loads. Track each load once; avoid a second largest-motor adder.
- Results: a transparent worksheet of entered connected VA, allowed demand,
  line demand, neutral demand and calculated current. Each applied rule needs
  an edition-specific citation; retain full precision until display.
- Follow demand/current with explicit service rating and conductor selection.
  Distinguish hot/ungrounded conductors, neutral/grounded conductor, GEC, and
  the feeder EGC where applicable. Neutral and grounding are separate calculations.
- Before promising wire outputs, collect Cu/Al, insulation, terminals, applicable
  adjustment/correction inputs, dwelling allowance eligibility and electrode type.
  Do not copy the textbook's old conductor sizes into a 2023 lookup table.

### User's historical comparison example

The photographed book reports 38,810 VA line demand and 22,910 VA neutral demand,
then divides each by 240V to show 161.71A and 95.46A. It selects a 175A rating,
1/0 Cu hot conductors, #3 Cu neutral and #6 Cu GEC for its stated example.
These are a historical 2011 benchmark, not verified 2023 app recommendations.
Reconcile original exercise assumptions, line-item rounding and actual 2023 rules
before using a modern worked example as a regression oracle.

### Motors require a distinct calculation path

- General loads vs Motors vs HVAC: repeating/mixed describes quantities and
  composition, not the applicable protection/conductor-sizing rule set.
- An ordinary motor workflow needs HP, voltage, phase/type/duty, applicable NEC
  table FLC, nameplate FLA, service-factor/temperature-rise data and device type.
- Keep conductor ampacity, short-circuit/ground-fault device and overload results
  distinct. HVAC/refrigeration uses its appropriate equipment/nameplate workflow.
- Start with a supported single ordinary motor. Several motors on a feeder and
  several motors on one branch circuit are different cases; the latter requires
  the 430.53 group-installation/eligibility checks, not just quantity × amps.
- Existing Motor Calculations reference is lib/code_sections/
  motor_calculations_code_screen.dart; reuse its distinctions when planning,
  but verify rules against the actual 2023 source before adding an engine.

### Research references reviewed for scope

- Mike Holt 2023 Article 220 introduction (scope and Annex D examples):
  https://www.mikeholt.com/files/PDF/23_CALC_220.70.pdf
- Eaton 2023 NEC code updates, motor current-basis changes:
  https://www.eaton.com/content/dam/eaton/products/electrical-circuit-protection/fuses/code-updates/bus-ele-br-11318-2023-NEC-code-changes.pdf
- Eaton Motor Protection selector separates branch protection and overload:
  https://motorprotectionselector.eaton.com/
- NFPA 2023 development-cycle second-revision record for 430.53 (scope context;
  use the published adopted text for implementation, not draft markup):
  https://www.nfpa.org/api/files?path=%2Ffiles%2FAboutTheCodes%2F70%2F70_A2022_NEC_P11_SD_SRStatements.pdf
- Mike Holt 2023 services grounding/neutral reference:
  https://www.mikeholt.com/newsletters.php?action=display&letterID=2959
- NFPA specialist Dean Austin's 2026 dwelling changes article confirms why
  2011/2023/2026 must not be silently mixed; 2026 is outside this first engine:
  https://www.ecmweb.com/national-electrical-code/article/55371139/changes-to-dwelling-unit-calculations-in-the-2026-nec

## October 16 — user review: overload saving and visibility

- User reported Save Circuit saying “finish entry,” despite visible results,
  and a live preview appearing inconsistently. The save guard depended on a
  keypad-confirmation flag, not overload. Repeating-load Save now validates the
  actual current load/quantity/PF and permits over-capacity circuits.
- Repeating Load preview stays visible while entering valid values, with an
  explicit OVER CAPACITY label when applicable. Invalid partial quantity/PF
  values show guidance rather than a plausible fallback total.
- Results now shows Your Inputs: breaker/voltage, per-unit entered value,
  quantity, operation and PF (or the individual mixed entries).
- Removed the example circuit-name hint. New saves have an empty name field;
  updating retains only the user's own existing saved name.
- Added labeled Saved Circuits actions in Mode and Results; the folder shortcut
  remains. Save preserves an overloaded assessment for later review; Save a Copy
  can keep a separate proposed change.
- Focused regression enters 1200W × 6 without keypad confirmation, confirms live
  overload, opens Results and successfully saves the unchanged inputs. All five
  focused overload/save/mixed workflow checks pass; analysis has no errors.
- Next discussion: group named circuits into a room/panel with phase/leg totals.
  Service Check is the planned code-based feeder/service workflow, not currently
  implemented. Agree on code edition, occupancy and calculation method before
  adding a service-sizing engine; do not just sum breaker ratings.

## October 16 — saved circuit first step

- Save Circuit in Results stores a named Repeating or Mixed Load circuit locally,
  including breaker, voltage, load names, quantities, original watts/amps basis,
  power factor and continuous settings. Totals are recalculated from these inputs.
- The folder button reopens a saved circuit directly in Results. Update replaces
  the selected saved entry; Save a copy creates a separate entry. Reset clears
  only the working calculation, not the saved circuits.
- Invalid/unsupported saved data is rejected without silently discarding it.
- Calculation formulas and the deferred Service Check are unchanged. Saving is
  not a panel/phase schedule or a feeder/service calculation.
- Focused persistence/invalid-data/reopen-and-update tests pass. The existing
  Mixed Load workflow test also passes. No device installation was performed.
- User review: save a circuit, reset, reopen it, edit/update it, and try a copy.
  Named panel/room grouping and phase assignments remain next.

## Current findings

Implemented foundation update: existing decimal keypad replaces the system
keyboard for watts, amps, quantity and power factor. The last entered watts/amps
basis drives conversion and totals at full precision. Changing voltage or power
factor updates the companion value. Repeating-load preview is preserved; mode
guidance is selection-specific and unfinished modes do not show circuit results.
Numerical checks passed; keypad placement and appearance await the user's phone
walkthrough. The broader schedule and theme work below remains planned.

Phone screenshot follow-up: the displayed 60W / 0.5A at 120V and PF 1 confirms
conversion. Labels now say watts/amps per unit, with total amps/watts in the live
preview. Load Calculator uses a taller version of the shared decimal keypad;
other callers retain its original height. Darker app-red gradients, smaller step
corners, green input borders, a brighter outlined bottom instruction card and a
shorter conversion note are implemented for manual appearance review. The home
icon now has an explicit white color. No calculation formulas changed in this pass.

Second phone follow-up: amps per unit and result unit current now display at most
two decimal places, suppressing unnecessary trailing zeros. Positive currents
below 0.01A display as <0.01A rather than zero. All calculations retain full
precision. Power factor is collapsed by default behind an optional control;
the current factor stays visible and collapsing never resets an entered factor.
Default PF remains 1 and the compact guidance identifies that assumption.

Visual reference correction: use the supplied Rack Builder/Kick 90 screenshots
as the style baseline. Step cards now have silver outlines and black backgrounds,
with inset, silver-edged headers instead of red enclosing frames. Choice buttons
remain gray with a small red check for the selected option; red fill is limited
to the active step header. Button/content corners are tightened to 8 pixels
(large results cards 10). Calculations and navigation are unchanged. Focused Dart
analysis passed; user checks appearance manually after hot reload.

Spacing follow-up: copied Kick 90's 6-pixel screen inset and group inset,
1.5-pixel silver group border, 2-pixel vertical group margin and 4-pixel gap
between groups. Removed the extra 14-pixel horizontal inset inside expanded
steps so controls align with their header edges. Mode rows use 12-pixel vertical
spacing; selection buttons have a 48-pixel minimum height and 17-pixel labels.
Red selection checks remain. Focused analysis passed; manual phone review pending.

End-of-evening polish: mode buttons now use 6-pixel horizontal/vertical gaps.
Bottom instructions use 18-pixel text and 18-pixel vertical padding. Manual phone
appearance review remains pending; no calculation behavior changed.

Mixed Load implementation: Basic Circuit now supports named saved-in-screen load
entries with per-entry quantity, input basis, PF and continuous status. Add appends;
Edit/Update replaces; Cancel preserves the saved entry; Remove recalculates totals.
Only added/updated entries count in the preview. Switching between styles retains
the mixed list and restores the repeating draft. Voltage changes recalculate all
saved entries from their original input basis. Results show actual amps/watts,
sizing amps (125% continuous + 100% noncontinuous), remaining sizing headroom and
the capacity meter. Empty lists show guidance instead of results. No device disk
save is implemented yet. Service Check remains deferred.

Validation: independent mixed examples, full-capacity and overload checks passed.
A focused Flutter workflow test passed for add, quantity edit without duplication,
remove/empty results and retaining the repeating draft; Dart analysis is clean.
The workflow test exposed a narrower-width results overflow; cards now allow
content height and scale long result values. Phone appearance acceptance is manual.
2023 rule reviewed: [Branch Circuits, 210.20(A)](https://www.mikeholt.com/newsletters.php?action=display&letterID=2881).

- The screen uses brighter red gradients (EF5350/E53935/D32F2F), 18-pixel step
  corners and several 14–16-pixel card corners. Its action buttons and instruction
  area do not consistently follow the familiar red/gray/silver app treatment.
- The bottom instruction area has a faint top border rather than a full outlined
  card. Generic mode instructions also appear inside the first step.
- Basic Circuit and Service Check currently calculate the same repeating load.
  Mixed Load does not yet provide a list of distinct loads.
- Original issue (now corrected): entered amps overrode watts for current, while
  entered watts independently determined the displayed watt total.

## Starting choices

1. **Quick Circuit** — one load or repeating units on a circuit. Keep the fast
   light-count check; allow a small mixed-load list when needed.
2. **Panel Schedule** — named circuits and loads for a room, store or other
   project. Show connected load and phase distribution in a usable schedule.
Later: **Building Load** — a guided feeder/service calculation for a selected
occupancy and calculation method, with applicable demand rules. Do not expose an
unfinished third choice on the first-release screen.

## First-release target agreed with the user

Build a circuit, then combine saved circuits into a room or lighting panel.
Use lighting as the first fully verified workflow, keeping quick checks available.

- Enter different fixture types, their quantities and nameplate load values.
- Combine those loads into named circuits; show actual current and the applicable
  sizing load, with a proposed standard breaker rating for supported circuit types.
- Add circuits to a named panel and assign phase/leg. Show side-by-side totals
  and an imbalance indicator. Offer an editable balance suggestion if it can be
  delivered without expanding the initial scope; manual assignment is sufficient
  for the first working schedule. Exact equality is not always possible.
- Preserve each circuit's identity and inputs when moving it between phases.
  Physical breaker-slot layouts and automatic slot placement are later work.
- Save/reopen the project so the schedule is useful beyond one calculation.
- Conductor recommendations require explicit material, insulation, temperature
  limits and applicable correction/adjustment inputs. Do not infer wire size from
  watts or breaker rating alone. Verify this as a separate calculation chunk.
- Equipment such as AC or elevator motors can be recorded in the schedule with
  supplied/nameplate circuit requirements. Specialized automatic motor, HVAC and
  elevator circuit sizing is outside the initial lighting calculation engine;
  equipment entries must not inherit ordinary lighting breaker-sizing formulas.

The elevator machine room illustrates the intended grouping of circuits, not a
promise that the first version designs every specialized system in that room.
Full dwelling, restaurant, store-service and apartment-building demand engines,
automatic feeder/neutral sizing and export remain later additions.

Panel scheduling and NEC feeder/service demand calculations are separate jobs.
A schedule can feed a building calculation, but a service demand factor must not
silently reduce a branch circuit's required rating.

## Shared visual treatment and instructions

- Reuse established app red headers, gray buttons, silver outlines and green
  input focus instead of creating another independent theme. Compare against
  accepted screens before choosing exact colors and corner sizes.
- Keep rounded corners and safe-area clearance suitable for iPhone. Match the
  app's visual language without changing the accepted Motorola layout globally.
- Use one prominent bottom instruction card with readable white text and a full
  visible outline. Its message should identify the next action or missing input.
  Remove duplicate general instructions inside Step 1; keep specific input help
  and warnings close to the controls that need them.
- Example instructions: “Choose Quick Circuit or Panel Schedule.”
  “Enter the current per light, then the number of lights.”
  “Add a circuit and assign its loads and phase.”
- Any hide/minimize behavior should follow the shared info-bar approach once
  agreed, rather than introducing a separate interaction for this screen.
- Use the same responsive Flutter screen on Android and iOS. Do not fork files
  by platform to solve available-height differences.

## Quick Circuit foundation

- Choose a clear input basis: amps, VA, or watts with the conversion inputs that
  are actually necessary. Do not accept contradictory independent amps/watts.
  Nameplate current is a useful direct path for lights and appliances.
- Enter supply, breaker, quantity and continuous/noncontinuous status. For a
  mixed list, classify each load rather than treating the entire circuit alike.
- Show connected current, sizing load, remaining capacity, overload status and
  maximum whole units where that result is meaningful.
- Distinguish actual current from required sizing current. Apply applicable
  continuous-load provisions and exceptions explicitly; do not present an 80%
  shortcut as a universal equipment rating rule.
- Invalid or missing inputs must produce an instruction, not a plausible fallback
  result. Keep unnecessary advanced fields hidden until relevant.

## Panel Schedule

- Project/panel name, supply voltage/system, panel rating and circuit positions.
- Add named loads: lighting, receptacles, equipment, appliances, motors, HVAC,
  heating and other loads. Record quantity, input basis and continuous status.
- Assign loads to circuits, poles and phases/legs. Start with explicit manual
  assignment; any automatic balancing can come later. Use the actual panel
  arrangement rather than assuming every panel has the same slot pattern.
- Display circuit totals, connected VA, phase/leg current and imbalance. Keep
  nameplate values, design allowances and calculated totals identifiable.
- Save, reopen and edit projects. Plan a readable export/share schedule after
  the calculation model is stable; do not make export block the first prototype.
- Example project: a store with lighting circuits, general receptacles, an HVAC
  unit and refrigeration. Build its circuit schedule first, then separately
  evaluate the feeder/service demand for the occupancy.

## Building Load

- Select occupancy and an eligible calculation method before entering loads.
  Support dwelling standard/optional methods separately; retail, restaurants and
  multifamily calculations require their own applicable rules and eligibility.
- Include floor area and required general-load allowances, applicable appliance
  groups, motors, HVAC/heating, permitted noncoincident loads and neutral sizing.
  Do not assume entered equipment alone captures every required load.
- Restaurants need commercial kitchen equipment rules where applicable, not a
  blanket assumption that every appliance runs continuously.
- Show connected VA, each applied allowance/demand factor, calculated demand and
  feeder/service current, with the relevant 2023 NEC section beside each rule.
- Keep actual load, demand load and circuit/conductor/protection selection distinct.
  A larger conduit does not solve conductor ampacity or service capacity.
- Phase calculations must distinguish balanced estimates from actual unbalanced
  schedules. Do not simply divide every project total evenly across phases.
- Verify rule inputs and eligibility directly against the 2023 NEC before coding
  an engine. Article 220 and Informative Annex D are the main calculation review
  path; also check applicable branch/feeder, motor and HVAC provisions.

## Delivery chunks

1. Bring Quick Circuit styling/instructions into
   the app's established treatment and fix its ambiguous input basis.
2. Add named mixed loads and a basic room/store panel schedule, with editable
   circuits and transparent totals. Verify one worked example independently.
3. Add phase assignment and project saving; review the schedule on both phones.
4. Later: implement one dwelling calculation method and benchmark against the exact
   2023 Annex D examples and applicable rules before adding more methods.
5. Add retail/commercial calculation rules, then restaurant kitchen demand.
6. Add multifamily/other methods and export only as separately reviewable chunks.

This is a substantial expansion. Do not label Building Load complete while it
still uses a basic circuit formula. Keep unfinished workflows clearly unavailable
until their required rules and independent examples pass.

## Reference reviewed for this plan

[Mike Holt's 2023 Article 220 introduction](https://www.mikeholt.com/files/PDF/23_CALC_220.70.pdf)
identifies the branch/feeder/service calculation scope and directs review of
Annex D examples. Exact examples and calculation factors have not been verified
for a new engine in this planning pass; that is a prerequisite for implementation.

## Entry flow cleanup — October 7, 2026

- New repeating and mixed loads start with blank watts/amps fields.
- Numeric and name keypads type into the original field; watts/amps conversion updates live. Selected fields scroll above the keypad, with no duplicate keypad display.
- The first mixed-load editor opens automatically on entry to Load Inputs when no loads are saved. Saving closes it; Add Additional Load has a green border and opens the next draft.
- Results scroll to their header; breaker ratings omit decimal places. Actual Current and Capacity Used distinguish load current from the 125% continuous allowance.
- Focused mixed-load workflow and existing full-precision numerical checks passed. Phone appearance remains for manual review.

- Mode, Circuit Inputs and Load Inputs now have Done actions that collapse the current section, open the next and scroll it into view. Calculate uses Open Results; Results has Done to close. Selected choices have a green border with the existing red check. Unsaved mixed entries must be saved or canceled before continuing.

- Load entry uses equal input cards: name/quantity above watts/amps. Mixed-load Continuous/Non-Continuous sits immediately below them; optional Power Factor stays collapsed and comes last before Done/Cancel. Done saves or updates the entry; the keypad check confirms individual fields.
- App-bar Reset beside Home clears saved loads, drafts, inputs and results and returns to Mode with the initial circuit settings.
- Updated the focused workflow test for first-load opening, input arrangement, Done and Reset. The focused Flutter test passed, including live conversion, save/edit/remove, results scrolling and reset defaults. Manual phone appearance review remains.
