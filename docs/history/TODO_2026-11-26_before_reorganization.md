# Pipe & Wire — general to-do

**Current short finish list:** [CURRENT_FINISH_LIST.md](../../CURRENT_FINISH_LIST.md).

## November 26 evening — current closeout

- [x] Box Design / Box View feature pass closed by Jeremy for now. One final
  observation-only Android walkthrough remains; future ideas wait for updates.
- [x] Reconciled completed work versus phone verification across project lists.
- [x] PW file-menu implementation, optional device connections, switch-leg
  colors, endpoint-selection fixes and shared tips migrations are implemented.
- [ ] Tomorrow: final walkthrough outcome → reviewed Git checkpoint → Mac sync
  and full iPhone build → short device/file-exchange checks. The evening section
  of CURRENT_FINISH_LIST.md has the exact order and remaining release gates.

Older dated unchecked implementation requests are history where superseded;
they do not reopen accepted Rack Builder, Box Layout or Box View feature work.

- [ ] November 24 layout experiment: try the display above the keypad on the
  Feet/Inch/Fraction calculator first; review before extending to Triangle/others.
  Keep this queued for now; no calculator rearrangement requested in this pass.

November 24: voltage-drop wheel cues/arrow controls, the next eight shared Show
Tips migrations and Back-to-Back keypad safe-area padding are implemented.
Klein and compact Box Layout checks pass. See the main finish list for the
remaining phone acceptance checks; dated November 6 entries below are history.

November 22 review: the reconciled remaining-work section at the top of that
list supersedes old next-step notes here. Jeremy is doing Rack Builder phone
acceptance. Cross-phone .pw exchange awaits a current Mac/iPhone build; local
Android save/restart/reopen remains available. Git checkpoint and native
attachment routing are separate release tasks, not completed transfers.

## November 6 — coworker walkthrough / next pass

- [x] Refresh main-menu Guide; remove universal red/green-button claims. Third
  section now explains scrolling wheels, check mark/Done and the next prompt.
- [x] Implement clearer Pipe & Box Fill voltage-drop wheels/scroll cues; November 24
  changes cover Length/Load controls and contextual guidance. Final phone feel
  remains an acceptance check, not unfinished implementation.
- [x] Segmented 90: dismiss keypad after radius confirmation (implemented).
  Final radius/strut and Show All Marks phone review remains open.
- [ ] Box Layout: discuss catalog-size dropdown at size entry, with Enter custom;
  optional confirmation of actual dimensions before printing AUTO preview.
- [ ] Plan short narrated tool videos with pointer/tap highlighting and captions;
  main-menu YouTube button is now connected to the verified @pipeandwire channel.
- [x] User confirmed physical Box Layout printing worked.
Detailed scope and suggested order are in CURRENT_FINISH_LIST.md. No app code or
YouTube publishing changes made as part of recording this feedback.

## November 2 — shared tips first pass

- [x] General collapsible tips widget in `lib/collapsible_tips_bar.dart`, closed on
  new screens with independent visibility. Existing JobBoardInfoBar delegates to
  it; two fraction calculators migrated. Focused widget/navigation/panel checks pass.
- [x] Implement the remaining bending/rack/fill tips migrations, preserving their
  context and validation. Active rollout checklist is in CURRENT_FINISH_LIST.md.

## November 2 — consolidated beta closeout

- [x] Box Layout current feature scope accepted and closed by Jeremy.
- [x] Reconcile the main finish list: remove duplicated/superseded Box Layout tasks
  and old already-implemented Power Hub UI work from the active queue.
- [ ] Next: Power Hub numerical/AC Lab audit, followed by targeted data/sharing,
  Mac/iPhone and beta-build/distribution checks in CURRENT_FINISH_LIST.md.
- Website, app-wide tips polish and larger feature ideas are separate from the
  first small invited native beta. No release/upload/commit performed here.


- October 23: user accepted occupied/empty-space panel dragging and asked to
  move on. Current Load Calculator feature pass closed; keep phone restart and
  release checks on the short list. Power Hub resumed: unfinished VARs/S/R/Phi
  goals now visibly defer instead of returning a false 0.0; availability widget
  regression passes. Numerical and responsive-layout audits remain next.
October 23 reconciliation separates active closeout from the dated history below.
In particular, the current dwelling engine/panel supersede old “Service Check
not implemented” and manual connection/rebuild notes. Retain those as history.

- October 23 follow-up: committed dwelling equipment entries now trigger local
  persistence without a separate Save Progress tap; direct **10. Panel Schedule**
  access added. 72 focused regression tests pass; changed-code analysis is clean.
  Actual phone restart acceptance remains. App-wide
  compact Show Tips, real WEB/YouTube destinations and website/private testing
  setup are explicit pending items in CURRENT_FINISH_LIST.md.

- October 23: two-pole panel circuits now use matching muted accent borders,
  tinted cards, a continuous stripe between their two spaces and position-pair
  labels. Either half opens the same circuit editor. 21 panel tests passed.
  Long-press dragging is now implemented: valid free spaces highlight, two-pole
  pairs move atomically from either half, edge scrolling reaches lower spaces,
  and line totals update on drop. Moved circuits lock their chosen positions;
  Edit can unlock them. Unchanged-source reopening retains the arranged layout.
  43 focused panel/connection/service tests pass, including real drag gestures,
  edge-scroll drops, invalid-space rejection and save/reopen persistence.

- October 23 closeout: dryer motor entry controls and the per-appliance
  “Assumed / practice rating” checkbox are removed. Existing motor details and
  automatic practice provenance survive edits. Two approved shared Code topics,
  Dwelling Load Calculations and Service & Neutral Sizing, now live inside the
  existing Load Calculations & Services category. The calculator NEC action uses
  the same dwelling topic and cross-links; old app-progress/manual-neutral prose
  is replaced. Optional 220.82 calculator remains a separate feature, not a new
  selector wired to the existing standard-method engine.

- October 22: automatic neutral calculation now reuses equipment wiring and the
  same saved/planned L1/L2 allocation as the panel. Prominent neutral demand and
  full-size alternative replace the hidden optional workflow; missing older
  equipment details link back to their entry and retain full-size neutral.
  Saved panel imports refresh automatically while keeping manual edits and locks.
  Larger dwelling tips and clearer motor/minimum-size help. 91 focused tests pass.
  Remaining: manufacturer/rule-specific branch protection, multi-circuit HVAC
  data and phone acceptance. No commit, push or APK install this turn.

- October 21: Info restored beside NEC in Dwelling/Panel; both rings continue
  spinning and honor reduced motion. Add Air Conditioner wording replaces the
  cooling-only wording. Thermostat mode comparison is in an advanced dropdown.
- Motor/compressor ratings are captured with equipment and automatically linked
  into per-mode largest-motor review. Existing manual ratings prefill on equipment
  edit. Unknown ratings require their actual component data; no whole-unit guess.
  Manual entry and practice examples are collapsed. View Results gets a green
  border; wire sizing links directly to Start Panel Schedule.
- Incomplete panels say PARTIAL and do not show final imbalance. Changed source
  worksheets identify an older saved panel, with an explicit rebuild action.
  83 focused checks passed; scoped analysis clean. Extend common Show Tips across
  remaining screens later; finish HVAC/nameplate branch-protection work separately.

- October 19 latest: voltage is required up front for ALL appliance rating units;
  saved voltage/current flow into a newly built panel. Panel balances automatically;
  example collapsed. General circuits are assumed equal planning allocations.
  Breaker suggestions are limited/labeled; complete HVAC/manufacturer-specific
  branch protection and multi-circuit heater capture before treating this as a
  complete automatic panel designer. Old entries need voltage filled once; old
  edited panel drafts require explicit rebuild when worksheet changes.
- Visual cleanup: white non-floating labels, keyboard header positioning, rectangular
  Done and equal Save/Cancel buttons, green Next borders, HVAC totals, collapsed
  sizing options. 66 focused tests pass; analysis clean. Audit stale Job Board
  navigation/modal-keypad tests before release; broader repository pass not claimed.

- October 19: HVAC entry simplified to Central Heating & Cooling / Air Conditioning
  Only; backup heat offered after heat-pump entry; separate heaters/fans in a dropdown.
  Short explanations sit with each entry. 32 focused tests pass. Next phone check:
  enter complete heat pump once, add separately rated strips, verify no duplicate blower.

Job Board feature work and captured ideas: [JOB_BOARD_PLAN.md](../../JOB_BOARD_PLAN.md).
Current implementation handoff: [JOB_BOARD_HANDOFF.md](../../JOB_BOARD_HANDOFF.md).

## October 18 — current Load Calculator status

- Panel screenshot follow-up: dark theme fixed for schedule/editor routes,
  per-position L1/L2 labels and row explanation added. Demo is now 12 spaces with
  two explicit small-appliance circuits (40 A to 5 A difference). It remains
  separate from the saved actual schedule. All 16 panel tests pass; analysis clean.

- Optional Start Panel Schedule now follows dwelling Results: saved editable
  connected-load draft, L1/L2 VA/current/known watts, conventional breaker grid,
  circuit position locks and suggested automatic balancing. The separate example
  reduces imbalance from 27.5 A to 2.5 A without overwriting the real draft.
  Imported load groups need review as actual circuits; service demand/neutral
  sizing stay separate. No automatic branch breaker/wire selection or MWBC/tandem
  layout. Validation: 73 focused dwelling/panel tests passed. Next: phone walkthrough
  of import, split/edit, balance, lock and reopen; no commit requested yet.

- Simplified dwelling flow: full-width Next/Worksheet footers, automatic stage
  closing/opening/scrolling, clear cooking-demand subtraction and direct Motor
  Check guidance. Smaller-neutral reduction is now optional; default neutral is
  rated for the main without a reduction. No mandatory line assignment in that
  default flow. Completed assignments still check main line current; actual line
  loading remains an installation check. Reduced-neutral demand is a large card.
  Validation: 57 focused dwelling tests passed; scoped Dart analysis clean.

- Basic Load Calculator (including Mode) now uses the same collapsible tips bar
  as Dwelling Load / Job Board, including the shared remembered hide/show choice.
  Long instructions scroll within a capped height. Follow-up: extend this common
  treatment to remaining app info bars as those screens are reviewed.

- Automatic service neutral calculation now uses explicit Neutral Connections:
  120 V line assignment, confirmed 240 V-only exclusions, distributed general
  circuits and supported cooking/dryer neutral demand. Checks its own governing
  HVAC/motor case and the service-neutral minimum. Main sizing also checks lines.
  The feeder selector/manual neutral input are removed; downstream EGC is a help
  reference. Version 9 retains loads and saves connection snapshots; older sizing
  confirmations require review. The previous full-main-neutral fallback is replaced.
  Validation: 56 focused dwelling tests passed, including connection menus at
  enlarged phone text, old progress migration and saved review invalidation.

- Mode now uses only the bottom instructions, explaining Basic Circuit repeating/
  mixed loads versus the separate Dwelling Load workflow. Sizing labels simplified;
  long conditions and neutral minimum moved into expandable help so the minimum
  cannot be mistaken for the selected neutral. 19 targeted tests passed. Analysis
  reports no errors/warnings; four existing brace-style infos in load_calculator2.

- Results restyled as large demand/current/service cards plus category boxes.
  Added section 9, Breaker & Wire Sizes: 100–400 A main, hot/neutral selections,
  separate copper feeder EGC and GEC; copper/aluminum and qualifying whole-dwelling
  allowance supported under an explicit 75°C baseline. Version 8 saves choices.
  Initial full-main neutral fallback is superseded by automatic connection-based
  neutral sizing above. A full panel schedule and optional method remain pending.
  Validation: all 43 focused dwelling tests passed; scoped Dart analysis clean.
- Audit legacy Feeder Calculator aluminum table separately; new dwelling sizing
  uses an independent 75°C table.

- Optional-equipment dropdown spacing/labels corrected, including large-text
  verification. Practice motor actions now precede a separate manual-entry
  dropdown; manual equipment choices are visible by name and Save Motor replaces
  “Add Motor to Review.” Back collapses the current section without reopening
  General Inputs or resetting values. All 35 focused dwelling tests passed.
- Results now show VA/amps first. Incomplete motor review shows a labeled running
  subtotal, with service rating withheld; uncommitted/stale motor values excluded.
- Practice action now adds and links missing HVAC motor placeholders in one click,
  marks them as assumptions and preserves them on save/reopen. Back from inputs
  now stays inside Dwelling Load. All 34 focused dwelling tests passed.
- Next requested addition: separate 2023 Standard / Optional dwelling methods
  with shared Results layout. Do not mix their demand-factor or HVAC rules.
- Motor review now links components to existing loads, selects the applicable
  largest motor by operating case and incorporates the adjustment in Results.
  Missing/stale HVAC motor links and invalid totals block the result.
- Results added: entered-load total VA, equivalent amps at 240 V, and a reviewed
  load-based service rating (100 A minimum, supported through 400 A). Review is
  invalidated when inputs change; v7 progress preserves motor links and review.
- Special/continuous loads remain a manual calculated-VA addition with notes;
  EVSE/pools/managed-load rules are not automatically computed. The conservative
  complete-unit A/C comparison floor is explicitly labeled when applicable.
- Cooking stage added: ranges, wall ovens and cooktops with separate 220.55
  demand and saved equipment entries; full nameplate fallback for unhandled
  large combinations is explicitly labeled. NEC explanation updated.
- HVAC base-load entries added, with Heating/Cooling/Both modes, editable
  practice values and saved progress. Default counts all equipment; confirmed
  noncoincident comparison is labeled BEFORE motor allowances.
- After the optional-method workflow: neutral demand → service/neutral conductor and grounding sizing, plus
  leg loading and final equipment/main selection. Automated special loads can
  be added separately. See LOAD_CALCULATOR_PLAN.md for exact implemented scope.
- Neutral sizing/purpose reference topic remains queued as described below.
- Panel schedule follows completed service results. 2023 remains the only active edition.

## October 17 — implementation history

- Added NEC shortcut on Basic Circuit and Dwelling Load; Saved Circuits button
  remains and duplicate toolbar folder is removed. Initial code guide links to
  the existing code topics. Electric dryer calculation stage added separately.
- Next code topic: “How do I size the service neutral, and why is it needed?”
  under Load Calculations & Services; link from neutral CCC and bonding topics.
  Compare 220.61 neutral demand with 250.24(D) and Table 250.102(C)(1) minimum,
  explain normal return versus service fault-return roles, required routing,
  service versus downstream bonds, and distinguish neutral/EGC/GEC sizing.
  Verify published 2023 provisions before implementing numeric neutral sizing.
- Practice mode: clarify examples versus actual nameplates after the next
  equipment-load stages. Future sections: ranges/cooking, HVAC and motors.

- 2023 only for now; 2026 Changes deferred.
- Dwelling Load general-load worksheet implemented, including practice example and local saved progress.
- Fixed-appliance entry and 220.53 demand stage completed; worksheet Back retains inputs.
- Next: cooking/ranges, dryers, HVAC, motors and other applicable loads; then
  service/main rating and conductor/neutral/grounding sizing.
- Panel schedule follows completed service results. See LOAD_CALCULATOR_PLAN.md.

## October 17 — earlier Load Calculator clarification

- Capture Practice/Planning Mode with clearly marked sample appliance inputs or
  editable ranges; actual/nameplate inputs and code-required allowances stay distinct.
- Priority order: dwelling calculation → service rating/main protection → hot,
  neutral and grounding selections → optional Panel Schedule from Results.
- Keep 2023 first, compare 2026 separately. NFPA 2023 Annex D and the 2026 free
  access page are open; 2026 access terms were accepted by the user.
- Plan details: [LOAD_CALCULATOR_PLAN.md](../../LOAD_CALCULATOR_PLAN.md). At that discussion stage, no app-engine
  changes or subscription purchases in this discussion.

## October 17 — Load Calculator scope update

- User confirmed 2023 NEC first. Discuss a guided one-dwelling standard-method
  worksheet using the photographed 2011 textbook as a teaching reference, with
  actual 2023 rules and independently checked worked examples for implementation.
- Proposed first engine: 120/240V dwelling demand and separate neutral demand,
  then current; conductor/GEC outputs need their own verified eligibility/inputs.
- Motor calculations need a distinct workflow; do not reuse ordinary repeating
  load capacity as permission to place multiple motors on a branch circuit.
- Full proposed scope and sources: [LOAD_CALCULATOR_PLAN.md](../../LOAD_CALCULATOR_PLAN.md).
- No new building/motor engine implemented yet. Existing uncommitted work and
  Mac/iPhone/.pw checks remain pending; no commit/push requested in this discussion.

## Tomorrow — October 16, 2026

October 15 closeout: user is satisfied with the direction and wants to pause for
night. Screenshots show the selected worker first, an assigned task above worker
actions, and the Foreman four-shortcut layout with uniform file/report buttons.
Current source remains uncommitted/unpushed at the user's request. No new feature
expansion is needed to begin a small controlled beta; cross-device acceptance is
still pending. Current build status: [BUILD_COMPATIBILITY.md](../../BUILD_COMPATIBILITY.md).

1. **October 16 wording/help pass implemented:** “1 scheduled task” is corrected;
   Due Date is used consistently in task entry. Full Workers guidance stays, with
   a persistent hide/show control. Foreman sharing/restore prose is collapsible.
   User visual acceptance remains pending.
2. **Finish the targeted Job Board checks:** long Details text while typing/voice;
   create/reopen a task with dates; saved wire color + stranded/solid; bulk crew
   names. Do not repeat already accepted clipboard/dictation/persistence checks.
3. **Real .pw exchange:** share a board to a second app copy, choose its worker,
   complete/update a task or request material, send the report back, preview/apply
   changes, then return an updated board. Confirm duplicate/conflict handling and
   understand that Restore is the one backup before a board import, not general undo.
   This is manual file exchange, not automatic crew sync. Structured stock
   Take/Return reports remain a future phase.
4. **When the user is ready, commit/push the whole project**, then pull on the Mac.
   Perform a full iPhone build for native sharing/file-picker and sensor changes;
   hot restart alone is insufficient for native code. Windows Android Gradle/AGP/
   Kotlin migration is complete and the user reports a clean emulator startup.
5. **Mac/iPhone follow-up:** resolve the locked sensors_plus 7.1.1 dependency with
   the existing CocoaPods installation; preserve CocoaPods 1.13.0 unless a concrete
   build failure requires a change. Build, inspect actual current Xcode warnings,
   and check Angle Finder/Level, motion permission, voice and native file sharing.
   Flutter versions already match; do not automatically upgrade Flutter/Xcode/Pods.
6. **Beta distribution plan:** choose a small invited iPhone TestFlight group and
   plan private Cloudflare web testing separately (native features need browser
   equivalents). Review the remaining Flutter launcher icon before distributing;
   display name is already Pipe & Wire. No deployment/upload is authorized tonight.
7. **Load Calculator October 16:** named local Save/Open/Update/Save a Copy is
   implemented. Review follow-up fixes overload saves (real inputs instead of
   keypad confirmation), keeps a live overload preview, shows inputs in Results,
   removes the example name and adds labeled Saved Circuits access. Five focused
   checks pass. User phone review next; then discuss room/panel grouping and
   phase assignment. Full Service Check needs its own occupancy/code/method scope.
   Power Hub remains a separate later pass; cloud sync/photos/APP/JW remain future.

## Previous closeout — October 12 / 13, 2026

- Check today's GitHub version on the Mac/iPhone and report any differences;
  user confirmed repeated worker dictation, Copy/Paste, accordion scrolling,
  and saved entries surviving restart. Do not keep those as unresolved bugs.
- Spot-check the final pipe default (feet, with sticks optional) and inventory
  populated-first categories on the phone; preserve existing quantities/bases.
- Return to Load Calculator: review Repeating/Mixed Load progress and choose
  the next saved-circuit / room-lighting panel-schedule chunk.
- Review Power Hub's bubble layout and supported goals using
  [POWER_HUB_PLAN.md](../../POWER_HUB_PLAN.md); agree on a small first pass.
- Keep crew sync/order reconciliation and private Cloudflare web testing queued;
  they are separate future work, not tonight's Job Board closeout.

October 12 acceptance: user confirms repeated worker dictation, Copy/Paste,
accordion scrolling, and saving/reopening entries all work. Locations, section
order, box quantity entry, and cursor-position dictation were also reviewed
positively. New pipe defaults and final inventory polish remain available for
normal phone use/review; no additional broad UI test round is requested.

Active Android/iPhone layout work: [COMPATIBILITY_TODO.md](../../COMPATIBILITY_TODO.md).
As of 2026-09-29, the user has the app running on a physical iPhone from the Mac;
older Mac/iOS deferral notes below are historical.

Updated 2026-09-23. General app tasks belong here; future feature ideas belong in
[FUTURE.md](../../FUTURE.md). Existing Rack Builder checks and other-screen finish chunks
remain in [RACK_BUILDER_TODO.md](../../RACK_BUILDER_TODO.md); do not duplicate their status.

## Active finish checklist — 2026-10-06

Smaller-phone/iPhone viewability stays with the user's Mac walkthroughs under
COMPATIBILITY_TODO.md. Use one shared Flutter layout that responds to available
width/height; do not create separate iOS/Android copies of these screens.
Preserve the accepted Motorola baseline and review incoming Mac changes before
merging. The following is the current non-layout priority order.

1. [ ] **Load Calculator** — `lib/load_calculator2.dart` (first).
   - Proposed expansion and delivery order: [LOAD_CALCULATOR_PLAN.md](../../LOAD_CALCULATOR_PLAN.md).
   - First-release target: Quick Circuit + a saved room/lighting panel schedule,
     with named circuits and visible phase totals. Full building/service demand
     methods and specialized automatic equipment sizing are later work.
   - [x] Remove the development number from the visible Load Calculator title.
   - [x] Initial source inventory: circuit capacity, repeating-unit maximum,
     entered watts/amps and quantity, continuous/noncontinuous capacity toggle.
   - [x] Reuse the existing decimal keypad for load inputs; link watts/amps using
     the last entered basis, voltage and explicit power factor. Preserve full
     precision for totals and maximum-unit calculations. Focused numerical checks
     passed; phone keypad walkthrough remains with the user.
   - [x] Make mode guidance selection-specific and withhold repeating-load results
     for the unfinished Mixed Load and Service Check selections.
   - [x] Make the entered load unambiguous: the last entered watts or amps drives
     consistent conversion. Validate keypad confirmation, require whole positive
     quantities and power factor above 0 through 1; zero load has no unit maximum.
   - [ ] Finish and verify Basic Circuit + Repeating Load: unit current, actual
     connected total, remaining capacity, maximum whole units and overload state.
   - [x] Implement Basic Circuit + Mixed Load: named entries, quantities, individual
     continuous settings, optional power factor, Add/Edit/Remove, actual totals,
     sizing allowance and remaining capacity. Edit replaces the selected entry.
     Independent numerical checks and focused workflow test pass. Manual phone
     acceptance remains pending; circuit/project saving is a separate next chunk.
   - [ ] Service Check remains visibly deferred. Do not imply an Article 220
     service calculation from a basic circuit preview.
   - [ ] Align instructions/results with the reviewed continuous-load code page;
     mixed calculation now uses 125% continuous plus 100% noncontinuous for
     ordinary branch circuits. Equipment-specific rules remain outside this path.
   - [ ] User walkthrough of one accepted example; focused numerical checks for
     calculation changes only. Cosmetic acceptance remains manual.
2. [ ] **Power Hub Solver** — `lib/power_equations_solver.dart`,
   `lib/power_formulas.dart`.
   - [ ] Verify a complete single-phase and three-phase equation path, input
     units, required inputs, invalid/unsolvable states, and result labels.
   - [ ] Audit motor current basis, conductor/overload/protection calculations,
     motor-type distinctions, standard-rating selection and displayed references
     against the revised 2023 motor Code page. Do not assume code-copy edits
     already corrected the calculator implementation.
   - [ ] Fix only established findings, with independent worked examples for
     numerical changes; user checks the completed flow.
3. [ ] **Digital Reference Hub** — `lib/reference_hub.dart`.
   - [ ] Review its seven existing tabs: Bending, Color Codes, Pipe O.D.,
     Breakers/Ground, Box Fill, Support, and Decimals.
   - [ ] Check table values, units, explanatory limits and references against
     shared data/current reviewed Code content. Distinguish trade conventions
     from mandated phase identification. Preserve accepted bending formulas.
   - [ ] Correct specific findings; user checks category/chart swipes and return
     navigation. No broad redesign or whole-app automated screen tour.
4. [ ] **Website / YouTube buttons** — connect once exact destinations are supplied.
5. [ ] **Closeout reviews** — Code phone review and recorded source rechecks;
   retain specific Rack Builder/physical verification items in its existing list.

Angle Finder/Level: user reports it works on Android and iPhone. Occasional
startup movement remains an observation to monitor, not a current rewrite task.
Code content sweep is implemented; CODE_CONTENT_TODO.md records its remaining
manual acceptance and source checks. No store-readiness claim is implied.

## Website and YouTube button details

- [x] Identify the website domain and existing source: `pipeandwireapp.com`,
  registered with Cloudflare. Complete landing-page folder found at
  `C:\Users\jerem\OneDrive\Desktop\website` (`index.html`, `styles.css`,
  and `assets/images/pipe-wire-logo.png`).
- [x] Verify YouTube channel: https://www.youtube.com/@pipeandwire (November 6).
- [x] Connect the existing YouTube icon through url_launcher, with an error message
  and copy-link fallback. No channel settings or videos changed.
- [ ] Confirm the website is ready, then connect the WEB footer button. WEB and
  UPLOAD remain placeholders; YouTube is connected in `lib/main_menu_screen.dart`.
- [ ] Manually verify both buttons and return-to-app behavior on Android;
  include iOS verification when that build environment is available.

Done when both existing buttons open the user-supplied destinations successfully.
The adjacent UPLOAD button is also a placeholder, but its behavior is unspecified
and is not part of this link-wiring task. Do not invent an upload destination.

## Private website and app testing — captured October 12, 2026

Queued for a later session; no website upload, publication, or access-policy
change has been made. Domain registration is complete, but the signed-in
Cloudflare Workers & Pages dashboard showed no projects. The local HTML page
is a marketing website; it does not contain a playable Flutter app.

- [ ] Resume in Cloudflare **Workers & Pages** and set up the landing-page
  hosting from the complete Desktop `website` folder. Keep this private while
  the website and app are unfinished.
- [ ] Configure Cloudflare Zero Trust / Access for invite-only testing: begin
  with the owner's email, then explicitly allowed tester emails using emailed
  sign-in codes. Review any plan/billing prompts with the user.
- [ ] Protect every deployed address, including the custom domain, production
  `pages.dev` address, and preview addresses. Arrange protection before uploading
  actual draft content; a hidden link alone is not private access.
- [ ] Verify signed-out access is blocked and an allowed tester can sign in
  before distributing the testing link.
- [ ] Add Flutter web support to this project (no `web/` folder at the initial
  inspection), adapt native microphone/share features for browser use, and
  review browser support for sensor-dependent tools. Preserve phone builds.
- [ ] Build the browser app into `build/web` and host it behind the same private
  access setup, with a clear entry from the landing page. Website upload and
  Flutter app upload are separate steps.
- [ ] Establish a simple update/feedback workflow for invited testers while
  continuing the user's Android and iPhone checks. Browser testing does not
  automatically add crew sharing or sync locally saved Job Board data.

When resumed, walk through the actual Cloudflare screen one step at a time.
Useful setup references:
- [Cloudflare Pages direct upload](https://developers.cloudflare.com/pages/get-started/direct-upload/)
- [Access policies for specific emails](https://developers.cloudflare.com/cloudflare-one/access-controls/policies/common-policies/)
- [Pages preview access protection](https://developers.cloudflare.com/pages/configuration/preview-deployments/)

## App identity / finishing touches — October 13

- [x] Set Android launcher label and iPhone CFBundleDisplayName to **Pipe & Wire**.
  Applies after a full native rebuild/update; internal project/bundle identifiers
  remain unchanged so this does not create a different app or reset saved data.
- [ ] Replace Flutter launcher icons on Android/iPhone with a readable branded
  icon. Existing artwork is in assets/images/logo/pw_pipes.png and sticker_logo.png.
  Prepare a square source, Android launcher/adaptive assets, and iOS AppIcon sizes;
  verify it remains recognizable at phone home-screen size.
- [ ] User checks the updated home-screen name and icon on both phones.

## Existing app completion work

- Code reference: [CODE_CONTENT_TODO.md](../../CODE_CONTENT_TODO.md) tracks the page-by-page
  question-and-answer review. First-release content sweep is implemented through
  Grounding, Loads, Voltage Drop and Motors; phone acceptance and recorded source
  rechecks remain. User performs screen walkthroughs.

- Rack Builder: navigation/commit-once, Starting Point/imports, support choices,
  materials/MAX STUB checks and bender-clearance work — active checklist A1–A5.
- Load Calculator, Power Hub Solver, Code pages and Digital Reference Hub —
  active checklist B1–B4; remaining calculator walkthroughs in B5.
- Optional circle/keypad polish and later physical/iOS/release checks — active
  checklist C–D. User drives testing; investigate specific reported problems.

## Later planning

Paid new-feature packs and user-update communication are recorded in FUTURE.md.
Mac upgrade/setup remains deferred. No app or website publishing is authorized
by these planning entries.
