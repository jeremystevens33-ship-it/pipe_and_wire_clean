# Pipe & Wire — active work list

Current work lists: [Pending](CURRENT_FINISH_LIST.md) · [Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md). Tool notes below are detail/history; use those three lists for current decisions.

## November 26 evening reconciliation

- [x] Current feature/visual pass accepted November 22; keep it closed.
- [x] Android saved-rack restart/reopen and initial Rack Files access explicitly
  confirmed in CURRENT_FINISH_LIST.md's November 22 phone record.
- [x] PW app-bar menu and PDF/file workflow implemented.
- [ ] Current iPhone build, real two-phone exchange and unconfirmed Hub edit /
  material-count / remembered-setup phone checks remain release follow-ups.

Use CURRENT_FINISH_LIST.md's November 26 evening section for tomorrow's order.
Historical unchecked visual/feature proposals below are not a new active queue.
Mac/iPhone verification is now the next handoff, superseding old deferral notes.

Updated 2026-09-23. This is the master checklist for the next work sessions.
General app tasks (including website/YouTube links): [TODO.md](TODO.md).
Future feature ideas and paid-add-on planning: [FUTURE.md](FUTURE.md).
The complete previous list, test history, field examples and accepted tuning are
preserved in [RACK_BUILDER_HISTORY.md](RACK_BUILDER_HISTORY.md).
Hub implementation history: [CONSTRUCTION_HUB_HANDOFF.md](CONSTRUCTION_HUB_HANDOFF.md).
Screen observations: [SCREEN_VIEWABILITY_HANDOFF.md](SCREEN_VIEWABILITY_HANDOFF.md).

## Working agreement

November 22 night closeout: Jeremy accepted the current Rack Builder pass,
including the wall/box alignment, labels and rounded outside strut-to-strut
guide on the phone. Move to CURRENT_FINISH_LIST.md's short tomorrow list.
Do not restart historical Rack Builder feature/audit tasks without a new issue;
unperformed cross-device/release checks remain explicitly separate.

November 22 night pass: regular vertical 90 Wall view; pale blue layout-wall
references; centered toolbar; AlphaInputKeypad for rack names and white Cancel
in Hub editing. Straight edits/removals offer Change run length or, when an
adjoining nonshared straight can compensate, Keep end position; Cancel preserves
the rack. Wall references follow the layout and are not fixed site coordinates.
Rack Files access from the initial setup is phone-confirmed. Details and current
verification are in CURRENT_FINISH_LIST.md. Phone-check the new edit choices.

November 22 evening walkthrough follow-up: see CURRENT_FINISH_LIST.md for the
accepted label/straight/final-box measurements and fixes to warning noise,
known conduit OD lookup, fractional warning distances, white Change Bender,
axis-aligned pan and menu-only strut actions. Physical marks/take-ups unchanged.

### Remember Last Setup — implemented November 22

- [x] Share the last valid bender/shoe, conduit material and size between new
  calculator screens and app launches, with Change Bender on the setup summary.
- [x] Restore Rack Builder material/default size without inventing a pipe count
  or overwriting per-size assignments. Match a retained bender to each new
  size/material; leave unsupported groups unassigned.
- [x] Protect Hub edits, saved results, imported calculations, branches and
  recalled projects from the new-work default. Keep original data snapshots.
- [x] Persist catalog/custom identity only and resolve current data on load.
  Missing/deleted custom entries and corrupt preferences fall back to selection.
- [x] Keep the setup for Start New Bend; clear bend dimensions. Segmented
  screens retain only their supported reference benders and do not enable an
  unsupported hydraulic workflow by remembering it.


- User drives manual emulator/phone walkthroughs; investigate reported issues.
  Do not restart a broad automated screen tour. Cosmetic work uses manual checks.
- Medium Phone is the current practical test device; Motorola remains the
  accepted tall-screen baseline. Small Phone stress testing is deferred.
- Preserve existing work, stages, accepted pictures, selector dots and bending
  formulas. Do not delete existing duplicate stages to make checks pass.
- Mac setup is deferred. iOS testing and store preparation remain future work;
  Android screen acceptance does not establish release readiness.
- Implemented, manually verified and physically verified are different states.
  Close only the specific check actually completed; fix one reported issue at a time.

## November 22 — last strut to box entry

- Implemented: select the last strut to see its distance to the box/panel entry
  alongside the previous-strut distance. The readout updates during dragging.
- Side/Wall dimensions mark the gap on the final leg, including across straight
  couplings; over-36-inch gaps use amber and an explicit notice.
- Automatic terminal support placement within 36 inches was already present.
- 83 focused destination and wall-support tests passed. Phone review pending.

## November 22 — work-note review

- Implemented: starting-point picture uses the standard silver border and an
  8-pixel gap before the result buttons. Starting-point tips now use the full
  result-screen width, including their outer padding.
- Fixed: starting-point Show Measurements reviews saved box-to-strut/rack,
  rise and off-wall measurements instead of opening the older editable form
  with a potentially blank Box Top to Strut input. Hide Measurements closes
  the review without changing the saved bend.
- Implemented: Hub Rack Files and Expand Rack View are equal-width, 52-pixel
  buttons. Rack Files opens a styled menu with icons and explanations for
  Save, Open Saved, Share/Export and Open File. Hub tips explain these actions.
  The menu scrolls on short screens and keeps Cancel accessible.
- Existing kick inside-pipe selection retained; Same Angle and Match Bend
  coverage remains in the focused rack tests.
- 88 focused handoff, kick and project-file tests passed, including the
  floor-driven starting-point review and a 360x640 save/reopen/share workflow.
  Phone appearance review remains pending.
- Corner-strut behavior retained for Jeremy's review: selected support shows
  its previous span and the next span when that next span crosses a 90.

## November 22 — bender fit and minimum lengths

Follow-up machine-procedure audit remains OPEN for 881 and 555. Reviewed ram
Table 3, two-shot Table 4 and obstruction/saddle diagrams; see the procedure
section in GREENLEE_881_AUDIT.md. Conduit arc length is now labeled explicitly.
Ram/scale targets, finite-radius chart mark spacing, toward/past input endpoints
and method-specific minimums still need reference-matched manufacturer cases.
Example: 881 3-inch EMT, H=12 at 30 degrees has chart L1=23.80 versus generic
24.00. Do not call full machine operating procedures verified based only on
catalog and minimum-length tests. Keep 555 shoe/material scale settings distinct.

881 follow-up implemented November 22: see `GREENLEE_881_AUDIT.md`.
The named 881CT One-Shot profile retains all eight verified deducts and corrects
3-inch and 3-1/2-inch nominal CLR/gain. Shared checks now include hydraulic
minimum stubs, saddle-mark distances and published offset H at 15/22.5/30/45/60
degrees. Actual shoe group and saddle alignment are identified. Older two-shot
shoes are recorded separately and listed as reference-only selector details;
their calculation/operation workflow is still pending. Legacy saved results
remain captured. 291 focused regressions passed, including 31 new 881 checks.
Other families were not included in this audit.

Agreed scope: shared checks for Rack Builder, standalone Kick 90, offsets and
Back-to-Back 90. Prioritize 1-1/4-inch and larger conduit, without excluding
smaller conduit or hand benders. Full-stick fit is separate from bender fit.
Work in the following small steps; keep accepted marks unchanged until the
applicable bender data and measurement convention are established.

1. [x] **Resolve the Greenlee 555 setup and document known/unknown limits.**
   - [x] Inspect existing catalog and clearance checks; locate manufacturer
     instructions for minimum stubs and offset limits.
   - [x] Reconcile catalog take-ups by shoe group. Classic, CX/DX Single and
     CX/DX Combo now have distinct selections and source fixtures (below).
   - [x] Record the first 555 limits, units, source pages and unknown limits in
     `test/fixtures/greenlee_555_limits.json` and `lib/bender_fit.dart`.
2. [ ] **Add shared clearance data and checks.** Keep take-up, minimum stub,
   end/gripping requirements and between-bend limits distinct. Key verified
   rules by applicable model/shoe, conduit type, size, angle and bending method.
   An unknown limit must remain unknown rather than defaulting to zero or
   implying a verified fit. Distinguish geometric curve overlap from a
   manufacturer-specific shoe or roller clearance limit.
3. [ ] **Connect the checks to the calculators.** Check every conduit and
   every bend, both ends and the proposed bend order. Do not count straight
   pieces across couplings as gripping length. Verify the alternative setup
   before recommending reversal. Cover 90 stubs, kick end clearance, kick-to-90
   clearance, offset spacing and both bends of a back-to-back layout. Preserve
   warnings in results, Hub review and saved/shared results.
4. [ ] **Verify the first complete 555 implementation.** Test just below, at
   and above each known boundary; 1-1/4, 1-1/2 and 2-inch EMT/rigid; full-stick
   layouts; mixed sizes; reverse setups; and unsupported/custom benders.
   Keep Jeremy's Mark B 111-7/16 on a 120-inch stick as a regression example.
   Known violations should identify the pipe and available/required dimensions;
   unknown fit should explicitly request a bender-fit check. Physical acceptance
   remains separate from calculated and manufacturer-table checks.
5. [ ] **Extend the same rules to the remaining catalog.** Next batches:
   Greenlee 1818 and Gardner Bender Sidewinder/Cyclone B2000, then Greenlee 881
   and Gardner Bender Ultra-E, then remaining hand-bender models. Reuse the
   checker rather than building separate warning logic for each screen.

### First shared 555 minimum-distance checks — November 22

- [x] Added the published minimum 90 stub (selected setup's deduct + 2 inches)
  and minimum offset HEIGHT capacity rows at 15, 30 and 45 degrees, for all
  six EMT/rigid sizes and all three explicit 555 selections. Sources: Classic
  99936372 / IM1448 Rev14 pp.15–16; Single 52065584 Rev3 pp.11–12; Combo
  52055799 Rev3 pp.17–18. No interpolation for 10, 22.5 or 60 degrees.
- [x] Connected shared checks to regular Rack 90 results, every kick pipe,
  Rack offsets/rolling offsets, standalone Kick/Offset and Back-to-Back 90.
  Geometric checks identify nominal curve overlap and curves beyond the cut.
  A kick's available trailing straight is measured after its actual curve,
  capped at the 120-inch piece boundary; attached straight pieces do not add
  gripping room. Hook/notch/centerline references produce the same fit report.
- [x] Back-to-back checks both stubs and nominal curve separation. Neither
  reversing nor fitting on a full stick is described as a verified solution.
- [x] Unknown shoe/roller/end-grip and feed-order limits remain explicit
  notices. The offset capacity table is not reused as a kick separation rule.
  Existing kick-near-90 advice remains an advisory, not a manufacturer limit.
- [x] Fit notices use a compact expandable amber panel to retain access to
  result controls. Rack notices are captured in saved/shared result settings
  and shown in Hub saved review. Historical saved results are not rewritten.
- [x] Boundary tests cover 1/16 below/at/above each published limit, both
  materials, all 555 profiles, Jeremy's Mark B 111-7/16 example, curve bounds,
  unknown/custom setups, mixed-size racks, reference invariance and persistence.
  Standalone phone-size tests cover all three calculators; an offset button
  label now scales down to avoid its existing narrow-width overflow.
  Final focused regression run: 260 tests passed.
- [ ] Still pending: manufacturer-specific gripping length for partial bends,
  kick-to-90 shoe clearance, second-bend feed-order clearance and offset angles
  without published capacity rows. These are explicitly UNKNOWN in this batch,
  not zero and not certified safe. Physical bending acceptance and extending
  rules to the other bender families remain pending.

### Classic take-ups implemented — November 22

- [x] Replaced the ambiguous active `Greenlee 555` catalog choice with
  `Greenlee 555C Classic`, model 555C. No CX/DX or SG4 configuration is implied.
- [x] Applied the April 2025 Classic manual's six EMT deducts; checked all six
  rigid deducts and retained their matching values. Source: 99936372 / IM 1448
  Rev 14, printed p.15, front edge of hook. Subsequent radius/gain verification
  and corrections are recorded immediately below.
- [x] Recorded all six sizes for EMT, Rigid/PVC and IMC from that table in
  `test/fixtures/greenlee_555c_rev14_takeups.json`. Active Rack Builder materials
  remain EMT and RMC. No ordinary-PVC entry was created from a coated-rigid row.
- [x] Retained the minimum-mark check for the explicitly named Classic and
  electric-bender classification/capacity. The active picker no longer offers
  the mixed generic entry. Existing saved numeric results are not migrated.
- [x] 128 focused tests passed: all 12 take-ups and Rack assignments,
  standalone Kick/Back-to-Back displays, four-pipe Reset, existing rack/kick
  regressions, project files and legacy generic-555 saved mark preservation.
- [ ] Phone-check the new Classic selection; 2-inch EMT should show 15-3/8
  take-up, 2-inch RMC 16-1/8, and 1-inch EMT 10-3/4.
- [ ] Continue shared short-stub/end-grip/offset-spacing warning work and
  separate supported CX/DX configurations. Take-up verification does not
  establish full shoe-fit clearance or physical bending acceptance.

### Classic radius and gain follow-up — November 22

- [x] Located and directly inspected Greenlee's model-specific `555C BENDING
  RADII` catalog table: printed p.156, PDF p.158 of
  [Greenlee catalog](https://assets.usesi.com/product-media/catalogs/USESI_912067_catalog.pdf).
  This page explicitly identifies Classic 555C, 555ESC and EMT shoe group 23803.
  It corroborates all 12 existing nominal EMT/rigid radii in the single-shoe
  manual. Those radii remain because they match, rather than being unreviewed.
- The accessory web metadata conflict is still recorded below; nominal data
  is now referenced to the model-specific manufacturer catalog and manual,
  not inferred from a take-up change or averaged across conflicting pages.
- [x] Verified all gains against outside/back-of-90 leg dimensions: each leg
  includes CLR + OD/2; subtract the straight tangent legs and quarter-circle
  developed length. This gives `(2 - pi/2) * CLR + OD`. These are geometric
  nominal gains, not a manufacturer-measured gain table or springback allowance.
- [x] Corrected Classic EMT 1-1/2 gain 5.336 -> 5.335 and 2-inch gain
  6.176 -> 6.167 at the catalog's 0.001-inch precision. All other Classic
  gains already agree at that precision. Take-ups and other benders unchanged.
- [x] Added all 12 manufacturer radius references to the source fixture and
  an independent quarter-circle geometry check for every Classic gain.
  129 broad catalog/rack/kick/file/result checks passed; the subsequent 15
  catalog checks passed after adding the explicit radius fixture assertions.
  These runs overlap and should not be added together.
- Historical saved benders/marks remain frozen; new Classic calculations use
  the corrected nominal gains. Physical bending acceptance and the broader
  shoe/end-grip/offset-spacing validator remain separate pending work.

### CX/DX shoe selections implemented — November 22

- [x] Added separate `Greenlee 555CX/DX Single Shoe` and
  `Greenlee 555CX/DX Combo Shoes` choices, alongside Classic. CX and DX share
  these applicable attachment tables; no unsupported machine-specific numbers
  were invented. All three choices are classified as electric benders.
- [x] Checked all six EMT and six rigid sizes for each new profile. Single-shoe
  deduct/radius source: Greenlee 52065584 Rev 3 (January 2019), pp.11–12,
  EMT group 13934 and rigid group 28008. Combo source: Greenlee 52055799 Rev 3
  (August 2013), pp.17–18, specifically the COMBO SHOE deduct rows and
  `Combo Shoe Group and Single-Shoe Groups` radius table. The 2013 document
  is not represented as the latest manual. These profiles exclude the older
  180-degree shoe table and SG4 Shotgun attachments.
- Both checked attachments publish the same nominal EMT/rigid tables. Several
  deducts differ from Classic, including 2-inch EMT: Classic 15-3/8 versus
  CX/DX 16-3/8. Nominal radii match; gains follow the documented CLR/OD
  calculation above. Both manuals specify minimum stub = deduct + 2 inches.
- [x] Source fixture and 24 size/material/profile checks cover deduct, radius,
  gain, rack assignments, saved identity/marks and picker availability.
  Profile changes replace the active take-up; saved historical results remain
  captured. 156 focused catalog/rack/kick/file checks passed, followed by 29
  new-profile checks including two narrow-phone picker tests (overlapping runs).
- [ ] Phone-check the shoe choices against the actual attachment identification.
  Physical bending acceptance and the shared end-grip/offset-spacing validator
  are still pending. Adding these profiles does not complete that validator.

### Full 555 catalog audit — November 22 follow-up (pre-correction snapshot)

Status: all 12 existing EMT/rigid entries compared; no runtime catalog, formula,
saved result or clearance threshold changed by this audit. The earlier 2011
comparison was preliminary. In particular, 16-3/8 is not a universal 2-inch
EMT replacement for every 555. Model and shoe group must be established first.

The data lives in `lib/bender_catalog.dart:169` and is exported by
`lib/bending_data.dart`. All 12 values also occur in the committed HEAD version
of `bending_data.dart`; they were not introduced by the recent UI polish.
Each entry currently has brand `Greenlee 555` and an empty model, so the app
cannot distinguish Classic from CX/DX or identify the shoe configuration.

Sources checked directly:

- **A — current Classic manual:** Greenlee's current 555C product page links
  publication 99936372, IM 1448 Rev 14, April 2025, serial codes AFB/ADE.
  Read and visually inspected printed page 15, including hook alignment and
  separate Rigid/PVC, EMT and IMC rows. This is the current linked revision
  found on November 22, not a claim about every historical 555 model.
  [Product page](https://www.greenlee.com/us/en/classic-electric-bender-power-unit-555c),
  [official manual](https://cdn.greenlee.com/resources/media?key=c621b4f4-74d7-4f13-9e55-148f75359848&languageCode=en&type=document).
- **B — single-shoe manual:** Greenlee's 28008 and 23803 accessory pages link
  publication 52065584 Rev 3, January 2019. Read and visually inspected
  printed pages 11-12. It distinguishes EMT group 23803 for Classic from
  13934 for CX/DX and specifies a different deduct table from A. Do not merge
  these manuals into a single supposedly universal 555 configuration.
  [Official manual](https://cdn.greenlee.com/resources/media?key=ef718feb-3f4e-434a-95f2-a90e3199e8df&languageCode=en&type=document).
- The alternate official download key `96a1a1a3-3ab8-426d-97a5-e659ff9c3cef`
  was also downloaded: identical file length and the same printed revision;
  its search-engine upload age does not establish a newer technical revision.
- A distributor-hosted 52055799 Rev 4 download contained only its first two
  pages. Its cover was checked, but it is not used as table evidence.
- [Greenlee shoe-group brochure](https://cdn.greenlee.com/resources/media?key=adef3561-26d2-4a64-ae32-34dc4d22718d&languageCode=en&type=document),
  MA5956 Rev 12/18, confirms distinct Classic/CX EMT accessory groups.

All dimensions below are inches. B is that manual's stated table, not an
assertion that it overrides A for a Classic machine. App rigid matches A in
every size; its identical column is therefore combined with A below.

| Size | App EMT take-up | A: 2025 Classic EMT | B: 2019 single-shoe EMT | App rigid / A Classic rigid | B: single-shoe rigid |
|---|---:|---:|---:|---:|---:|
| 1/2 | 7-1/4 | 7 | 7-1/2 | 7-1/2 | 7-1/2 |
| 3/4 | 9 | 8-7/8 | 9 | 9 | 9 |
| 1 | 11 | 10-3/4 | 11 | 11 | 11 |
| 1-1/4 | 14 | 13-1/8 | 13-5/8 | 14 | 13-5/8 |
| 1-1/2 | 12-3/4 | 13-7/8 | 14-7/8 | 14-1/4 | 14-7/8 |
| 2 | 13-3/8 | 15-3/8 | 16-3/8 | 16-1/8 | 16-1/8 |

Findings: current rigid is consistent with Classic. EMT is not a coherent
match to either verified table. EMT 3/4 and 1 match B; EMT 1/2, 1-1/4, 1-1/2
and 2 match neither A nor B. In particular, the 1-inch EMT value cannot be
declared universally right or wrong without identifying the setup.

Radius audit against B page 12:

| Size | App EMT CLR / B | App rigid CLR / B |
|---|---:|---:|
| 1/2 | 4-5/16 | 4-1/4 |
| 3/4 | 5-1/2 | 5-7/16 |
| 1 | 7 | 6-15/16 |
| 1-1/4 | 8-13/16 | 8-3/4 |
| 1-1/2 | 8-3/8 | 8-1/4 |
| 2 | 9-1/4 | 9 |

All 12 match B. However, Greenlee's current EMT accessory specification pages
list the rigid-like radius sequence instead, conflicting with B's EMT table:
[23803](https://www.greenlee.com/us/en/emt-shoe-group--1-2---2-23803),
[13934](https://www.greenlee.com/us/en/shoe-group-emt-1-2---2-555dxcx-13934).
Record this conflict; do not silently replace accepted CLR or claim that a
product page and manual independently verify the same EMT radii. The current
Classic manual A does not give a separate nominal CLR table that resolves it.

Gain audit: independently recomputed all 12 entries using the app's declared
formula `(2 - pi/2) * CLR + actual OD`, with its EMT/rigid OD tables. Ten match
to the stored 0.001-inch precision. EMT 1-1/2 stores 5.336 versus computed
5.335 rounded; EMT 2 stores 6.176 versus computed 6.167 rounded. These are
internal consistency differences, not newly verified manufacturer gains.
Do not change them as a side effect of a take-up correction.

Next concrete work: confirm the intended machine/shoe, provide explicitly
named 555 configurations instead of one empty-model entry, then add source
fixtures and regression tests before updating active defaults. Preserve
captured numerical data in existing saved racks. If supported documents for
the same setup still conflict, obtain manufacturer clarification or actual
shoe verification rather than averaging or inventing a replacement.

Jeremy's follow-up: check what the current generic entry represents and add
separate versions where needed, rather than guessing that he has a Classic.
The audit cannot honestly assign the current mixed entry to one version.
Configuration work should distinguish 555C Classic / EMT 23803, CX/DX / EMT
13934, rigid single-shoe setup and combination shoes where supported. These
are candidate named configurations, not a claim that every parameter is now
verified. Do not group rigid single and rigid combo under one take-up row.
Use the existing bender model-selection flow; do not silently migrate old
saved racks or select a replacement based only on the generic brand name.

### Follow-up: reported take-up readings and reset — November 22

- Traced catalog history to commit `e7b82e6`, May 17, 2026, titled
  `more bender data and sync. removed unused files`. That change replaced
  2-inch EMT deduct 16.375 with 13.375; rigid 16.125 was retained. It also
  changed EMT 1/2, 1-1/4 and 1-1/2 and rigid 1-1/4 and 1-1/2 take-ups.
  The diff records no manufacturer citation for those replacements. No
  explanation beyond the recorded change is established by the history.
- Reproduced the user's four-pipe selection: generic 555 loads 13-3/8 for
  2-inch EMT and 16-1/8 for 2-inch rigid from the catalog. These readings do
  not themselves establish that Reset failed or that a material was misread.
- Separately reproduced a real state defect: changing material could leave
  all four pipes with overridden bender data from the previous material.
  Changing material now invalidates those overrides, refreshes OD/spacing,
  and restores a remembered assignment only for the matching material/size.
- Fixed bender Reset to clear every pipe in the assigned size group, including
  take-up, gain, CLR and override flags. Other size groups and captured saved
  results remain intact. Full rack Reset also clears the global brand/radius
  fallback, so old defaults cannot immediately repopulate a cleared selection.
- 93 mixed-bender/rack/kick/project-file regressions and two additional
  four-pipe EMT/rigid selector/reset/reselection widget checks passed. These
  tests verify state and catalog loading, not physical bender specifications.
- Catalog take-ups, CLR and gain values remain unchanged by the reset fix.
  Selecting generic 555 EMT therefore still loads its audited legacy value;
  the sourced model/shoe configuration work remains required before corrected
  catalog defaults or new enforced bender-fit thresholds are introduced.

Verification: independently parsed exactly 12 catalog rows, compared all
take-ups/radii and recomputed all gains. No app tests run for this documentation
audit; calculator tests cannot establish manufacturer data correctness.
Verified source copies are retained under ignored `build/555-audit-sources/`.
SHA256 A: `0E01D2D418265D3FA9A1F1380CBDF0271B4891FF0C771F9BD79A37F1635F6F0F`.
SHA256 B: `F93816FB59BA4317F4BADF8C9154A5974D1F91A8188D73CDC807D0C7DA89FB2E`.

### Initial 2011 reference (superseded by the comparison above)

Source: Greenlee 555 Series instructions, document 52055799 Rev 2 (May 2011),
printed pages 13-14. This is a manufacturer document hosted by a distributor:
[555 manual](https://www.grainger.ca/ec/pdf/Greenlee-555-Series-Electric-Benders-Instruction-Manual.pdf).

- Page 13 specifies minimum stub = deduct + 2 inches for its documented
  hook procedure. This is not proof that reversing an already-bent piece fits.
- The combination-shoe table gives EMT deducts of 13-5/8, 14-7/8 and 16-3/8
  for 1-1/4, 1-1/2 and 2-inch conduit. The current app has 14, 12-3/4 and
  13-3/8 respectively. The discrepancy must be resolved before deriving
  enforced clearance thresholds from catalog take-up.
- Page 14 lists offset support by size/angle. For 2-inch conduit, the first
  listed supported heights are 6 inches at 15 degrees, 10 at 30 degrees and
  14 at 45 degrees. Treat these as tabulated support boundaries, not a newly
  inferred universal minimum straight distance. Do not extrapolate limits for
  unlisted angles or interchange center spacing, mark spacing and tangent gaps.
- The manual labels its figures approximate. Shoe-group and reference-point
  matching remain required before implementation.

Additional manufacturer sources found for the next batch:
[1818 instructions, bending chart on printed page 8](https://cdn.greenlee.com/resources/media?key=d1a2b4e8-dc42-4a26-96e5-c361d6206c33&languageCode=en&type=document)
and [881/881CT instructions, Table 2 on printed page 22](https://cdn.greenlee.com/resources/media?countryCode=US&key=3a828182-5ef7-4324-9981-144707da57e2&languageCode=en&type=document).
Both distinguish minimum stub from deduct; 881 also tabulates minimum mark
distance from the end. Full offset/gripping/sequence audits of these and
the other benders are still pending.

Existing code status: `minimum90MarkFromEnd` has partial model coverage,
regular Rack 90s check bend envelope and mark room, and Kick has a proximity
advisory. No shared manufacturer-specific offset-spacing check was located.
Back-to-Back calculates marks but does not use the shared minimum-90 helper.
The generic 2-inch kick advisory is not a verified universal shoe-fit limit.

## Already settled — do not reopen without a new issue

- All 24 Rack Builder Kick photographs and selector-dot tuning accepted.
- Starting Point reopens its original populated form; final Next Bend scroll accepted.
- Hub additions append. Kick, Parallel 90 and Offset results save to Hub;
  commit-once protection implemented. Specific round trips below remain to check.
- Saved historical results/pipe selection and return to the unchanged current
  bend were confirmed on 2026-09-21. No repeat general saved-review task needed.
- Material counts now use per-pipe saved cuts and separate-stage joins; Pull Box
  resets all material paths. Focused tests passed; manual totals check remains.
- Stage resize/removal choices and future-support handling are implemented and
  tested. The task is now a manual check, not another policy-design exercise.
- Medium Phone: user reports usable scrolling/banners in Rack Builder and other
  visited screens. Screenshots show readable Rack results, Pipe/Box Fill main,
  Triangle and Back-to-Back results; Back-to-Back numeric/name keyboards are usable.
  This is not an exhaustive pass of every route, input state or larger text size.
- Back-to-Back custom radius: source comparison confirms the same gain-to-CLR
  helper as Kick 90. Select pipe size before entering Gain90; screenshots had no
  size selected. No formula fix established; actual retry is not yet confirmed.

## A. Rack Builder — finish one walkthrough at a time

### November 21 — optional box/panel destination in either vertical direction

- [x] Offer Box / Panel Entry Height (Optional) and Skip on upward/downward
  regular 90s and Parallel / Forward kick-90 exits. Leaving the field blank
  or using Skip keeps a continuing run with no terminal destination.
- [x] Use the appropriate upward/downward back-of-90 floor reference. An
  imported rack without a floor datum offers Set rack height first only when
  the optional destination is chosen; Skip requires no floor entry.
- [x] Preserve the kick's bend marks and selected bent stub. Split any added
  straight length into stock pieces, capture it with the result and include
  its couplings and support near the box in the Hub/material model.
- [x] Draw the terminal box for upward and downward exits. Side view separates
  extension selection/highlighting from the bent piece; Wall view supports
  upward destinations as well. Saved-result review retains extension values.
- [x] All 114 focused calculation, widget, saved-result and project-file checks
  passed. Includes both directions, both kick styles, regular 90s, Skip,
  missing floor references, stock boundaries and straight-piece selection.
- [ ] Phone-check each vertical exit with a destination, then Skip on another
  run and continue to the next bend. Use the actual entry height above the
  finished floor (top for a downward top entry; bottom/entry for an upward run).

### November 21 — expanded controls and results-card polish

Jeremy confirmed label clearance, centered readouts, and Strut Add/Remove/Cancel
on the phone. The next adjustments below still need his phone review.

- [x] Add Show/Hide Tips to collapse the whole bottom panel to a small button
  on the right; include pinch-to-zoom and drag-to-pan instructions when open.
- [x] Style Detail, Fit All, Undo, Rotate and Close as rectangular buttons like
  Top / Side / Wall. Keep Undo in place, disabled until an edit is available.
- [x] Allow free diagonal panning in Top and expand controller travel in both
  directions, so endpoints and dimensions can move past the viewport center.
  Preserve Fit All reset. All 75 focused rack/result checks passed, including
  collapsed tips, free panning in Fit All/Detail and reset behavior.
- [ ] Review Jeremy's next wall-view photo before choosing any canvas background
  change. Keep the existing dark charcoal for now; compare a slightly lighter
  slate if needed.
- [x] Move Strut to the top toolbar, with Add strut / Remove strut / Cancel
  choices in the expanded view's landscape orientation. Placement and removal
  are explicit one-shot actions; existing handle selection, drag and Undo remain.
- [x] Use rectangular Top / Side / Wall controls and center the full-width
  measurement readout and instructions in a framed slate info bar.
- [x] Keep wall dimension labels clear of strut handles, including the incoming
  leg label above the last 90. Preserve separate bent and straight-piece spans.
- [x] Reduce the wall-90 result marking strip's height using width rather than
  the tall-phone viewport. Preserve the photo, selector dots, marks and measuring end.
- [ ] Phone-check the November 21 layout, menu actions and compact result card.
- [ ] Image polish: the slight lower-strut tilt is present in the source
  `assets/images/rack_builder/parallel_90s_left.png`, which is displayed with
  `BoxFit.contain` and a horizontal flip only. Review/redraw the asset separately;
  rotating the entire image would also tilt the otherwise horizontal pipes.

### November 22 — Hub bend editing implemented

- [x] Keep View Results and add an Edit Step action beside it or in the
  existing Remove Step menu. Reopen the form that created the selected bend,
  including Kick 90, with its saved inputs populated so the user can revise it.
- [x] Apply the revised calculation to that same Hub step. Review effects on
  later bends, floor heights, supports, couplings, branches, and material counts.
  Cancel returns to the existing rack. Preserve the original step until edits
  are applied. Implemented with isolated drafts, explicit Save Changes/Cancel,
  stable stage/pipe identities, saved bender inputs, preserved riser pieces,
  support-position shifts and recalculated material counts. Later bend snapshots
  keep their marks but show a review notice; they are not silently recalculated
  against a changed preceding run. Shared pre-split history remains view-only.
  Eleven editor tests cover menu entry, Save/Cancel, 90/kick/offset/rolling forms,
  branch protection, supports and starting heights. Fifty-five related saved
  project, branch, bend and support regressions also passed. Existing analyzer
  warnings remain; no Dart errors. Phone walkthrough is the remaining acceptance.

### November 19 — 90 results measurement review

- [x] When Show Measurements is opened from completed 90 results, replace
  Calculate & Finish below the direction arrows with Hide Measurements.
  Hide Measurements returns to the completed results. Check the final downward
  wall 90 in particular. Keep Calculate & Finish on the initial calculation form.
- [ ] Phone-check the completed-90 toggle. Focused regression verifies that
  hiding measurements preserves the existing Hub stage count.

### Continuing rack configuration (2026-09-24)

- 2026-09-26: Next Bend now offers one Continue / Branch / End Pipes editor.
  Taps cycle gray (continue), yellow (branch), red (end here). Group previews
  show preserved spacing, widths and suggested strut lengths. Only yellow
  selections require a branch name; at least one gray pipe must remain.
  Apply preserves earlier stages and uses existing continuation/branch logic.
  Removed the size/spacing/add-pipe editor from Next Bend. This supersedes
  the broader continuing-rack UI described below. Manual walkthrough pending;
  focused Dart analysis run, no automated walkthrough or test suite.

- [x] 2026-09-25 source verification: Space Between converts each neighboring
  pair using gap + half of each actual OD, then accumulates center positions.
  Parallel 90, Kick, Standard Offset and Rolling Offset consume those positions
  (with their existing direction/style rules). No bend-formula changes needed
  for the proposed mixed-size spacing choice. No automated tests run.
- [x] Mixed-size spacing card above setup-preview rack dimensions: Keep Center
  to Center dismisses the question; Use Equal Gaps opens the existing green gap
  input/keypad. A uniform rack's gap before changing size is suggested when known;
  otherwise the gap is left blank for entry. Quick setup remains intact. Converted
  mixed-size spacing uses neighboring actual ODs and shows a range when needed.
  No bend formulas changed; no automated tests run. User accepts the interaction
  and will try it in ongoing use (2026-09-25).
- [x] User accepts inline pipe interaction and shared-before-split Hub stages.
  Removed Active Rack heading, kept selector buttons, and hid dimensions when
  collapsed. Change/Split editors show dimensions while editing.
- [x] Next Bend → 90s resets stored parallel measurements as well as fields;
  the old MAX PIPE value can no longer refill the new bend. One focused widget
  regression passed; saved stages and Back/recalculate behavior retained.
- [x] Hide the continuing-rack preview/editor on initial Skip Starting Point →
  Next Bend. Show it only once a bend exists in the Hub. Manual check pending.
- [x] Revised to inline Next Bend editor: pipe circles above Change Continuing
  Rack; expand to tap pipes off/on, Apply/Cancel collapses. Black/red/gray controls
  and app keypad; size/spacing controls stay collapsed initially. Pull Box returns
  to Next Bend without a rack-change popup. No continuing-count sentence.
- [x] Removing outside pipes trims the width; removing an interior pipe retains
  its gap. Relative center positions persist into subsequent calculations and
  edge-to-edge width. Explicit spacing edits can re-space slots. One focused
  Next Bend integration test passed for middle removal; visual approval is manual.
- [x] Next Bend → Change Continuing Rack: choose existing pipes, add pipes,
  change sizes/spacing, and choose a strut length (blank uses the suggestion).
  Cancel leaves the rack unchanged.
- [x] Preserve earlier stages/snapshots and selected pipe identities/bender
  overrides. Material joins follow continuing identities; new pipes start new paths.
  Latest Results after a configuration change opens the frozen prior result;
  new calculations become the latest result. Bending formulas unchanged.
- [x] 27 focused tests passed, including selection/validation, material counts,
  preserved history, and the Next Bend editor → add straight → prior-results path.
- [ ] User Medium Phone walkthrough: reduce the continuing count, check spacing
  and strut fields, add the next stage, and confirm earlier stages are unchanged.
- [x] Named branches: Split Rack expands inline; select red pipes, name the new
  rack using the app keypad, then Create Branch. At least one pipe stays in each
  rack. Active Rack buttons in Next Bend and Hub preserve each rack's work.
  Shared upstream stages/supports are view-only; branch additions remain editable.
  Hub material totals include all racks and count shared stages once. Degree
  warnings and support planning follow the active rack's path. Clear Hub on a
  branch clears only additions after its split. Session-only, as before.
- [x] Nine focused branch/handoff checks passed: 9→5+4 split, nested splits,
  independent supports, material/coupling totals, invalid names/selections, and
  switching racks through the actual screen. Bending formulas unchanged.
- [ ] User walkthrough: split pipes, name branch, add a bend/straight on each
  rack, switch back and forth, and inspect Hub stages/supports/material totals.

### Current follow-up — Kick Hub direction (2026-09-24)

- [x] User confirms one Kick stage at Results (120 degrees). Next Bend/Back/
  Latest Results duplicate check remains open.
- [x] Map Kick leg to Hub Distance to Back of 90 (IN), and Kick stub to Distance
  from Back of 90 (OUT). Corner support creation/editing uses that same reference.
  Keep original inputs, MAX STUB, marks, formulas and authored support positions.
- [ ] Manually verify a fresh Kick: leg 65, stub after MAX STUB 40 11/16,
  rise 12, angle 30. Hub should show IN 65 and OUT 40 11/16. With default 24-inch
  corner offsets, fresh supports are at run stations 41 and 89. Existing supports
  are not automatically moved; do not clear an existing rack merely to test this.
- [x] Run focused support-planning regression tests: new cases cover Kick
  direction, support placement/editing, renaming and legacy leg recovery.
  Initially declined; subsequently authorized and passed on 2026-09-24.

Superseded 2026-09-24: MAX STUB and Parallel MAX PIPE now retain exact lengths;
only the editable display is fractional. Longest calculated cut reaches 120, with
manual edits returning to entered values. Existing overlength warnings remain.
38 focused tests passed, including six button/Continue/Calculate/saved-snapshot
checks across marking methods and spacing modes. User screen check remains pending.

### A1. Results and navigation (implemented; manual checks remaining)

- [x] 2026-09-24: Back from current Results, edit, and Calculate now replaces
  that Hub stage and its saved result instead of appending. Selecting a new bend
  starts a new stage identity. Stage names, identity and authored supports survive.
  27 focused tests passed, including Kick Back/recalculate and Next Bend → Latest
  Results → Back/recalculate across all three marking methods and both spacing modes.
  User emulator confirmation remains pending; existing duplicates are untouched.
- [ ] Complete Kick, Parallel 90, Standard Offset and Rolling Offset; for each,
  check Hub count at Results, Next Bend, Back and Latest Results. No duplicate
  stage; the intended previous result and input state return.
- [ ] Results → Back → change Kick Type → Continue opens measurements with values.
- [ ] Confirm the two latest transitions specifically: Rack Setup results →
  Continue → Bender keeps its heading visible; Skip Starting Point → Next Bend
  uses the accepted heading scroll. Source verified; no explicit user sign-off yet.

Done when these paths work on the user's test device without duplicate commits
or lost inputs. Generic scrolling acceptance alone does not close this chunk.

### A2. Starting Point and standalone handoff (implemented; manual checks remaining)

- [ ] Actual box-transition Starting Point: explicit spacing choice, overlength
  Go Back/Continue Anyway, Hub entry and support references; Next Bend adds no duplicate.
- [x] Standalone Kick → Parallel: user confirms the handoff worked and retained
  its results in Rack Builder (2026-09-24).
- [ ] Remaining handoff checks: blank count/spacing validation, Back to standalone,
  one Hub stage through Calculate/Next Bend, and saved View Results.
- [x] Standalone Full Standard Offset → Rack: user confirms preserved results,
  three selectable pipes and Mark C at 120 inches. Example: height 6, angle 30,
  obstruction distance 66, full stick, toward obstruction, Notch/Forward,
  three pipes at 3-inch C2C, direction right.
- [x] User confirms Rolling Offset handoff works, but reported Hub creation
  waited for Next Bend. Fixed 2026-09-25: imported Standard/Rolling results commit
  after input/bender initialization, when Results opens. Next Bend uses the same
  commit guard. No automated tests run per user request.
- [ ] User retry: Rolling Results already has one Hub stage; Next Bend adds none.
- [x] Offset measurement inputs now use green borders/active tint; mode-choice
  buttons retain their red styling. Manual visual check pending. Quick Offset
  behavior, overall-length result row and Parallel availability left unchanged
  at the user's request; revisit only when requested.

Done when source inputs/results survive navigation and imported bends save once.

### A3. Hub support editing (implemented; manual checks remaining)

- 2026-09-26 supersedes the shifting choices below: normal stage edits keep
  support locations; support edits move only the selected support; insertion
  keeps other supports fixed. Changed gaps over the current 120-inch planning
  interval prompt Add Support / Not Now. Add Support opens the existing input
  at that gap. Newly beyond-end supports get a short notice. Stage deletion
  retains a brief Remove / Cancel confirmation. Dark bordered Hub styling;
  manual walkthrough pending. Historical shifting checks below are history,
  not requirements to restore those choices.

- [x] User confirms Just this support moved one support and enlarged the next
  gap as expected. User also confirms Move downstream preserved the next
  120-inch gap (2026-09-25). Cancel remains to check.
- [x] Apply support change dialog restyled with Hub dark background, silver
  border, white text and existing red/gray beveled buttons. Visual check pending;
  behavior unchanged and no automated tests run.
- [x] Added support-row menu → Insert after this support, with entered distance
  from that support and Cancel / Add only / Move downstream choices. Moving
  downstream shifts later supports by the inserted distance, not conduit stages.
  Selecting an existing support preserves its value until the first typed key.
  Manual verification pending; no automated tests run per user preference.
- [ ] Support edit: Cancel, Just this support, Move downstream; verify affected
  distances. Remove a corner support: its numeric diagram measurement disappears.
- [ ] Resize/remove a stage: Cancel, Keep locations, Shift downstream; verify
  the dialog's effects, removed-portion supports and later support movement.
- 2026-09-25: User shortened a straight stage 240 → 200 → 150 inches.
  Observed removal of a support in the cut-away portion while a remaining
  support kept its 79-inch gap. Source confirms only supports beyond the old
  stage end shift; remaining in-stage supports are not redistributed. Other
  resize/remove choices remain pending. Clarified zero-movement wording and
  styled the stage dialog charcoal/silver with red/gray buttons; softened the
  support-move dialog too. Manual visual check pending; no automated tests run.
- [ ] Planned support beyond conduit remains visible/editable; suggested
  120-inch gap is editable. Inspect stage/reference labels and existing supports.
- [ ] Spot-check expanded/edit targets after nearby stage removal and append.
  Do not restore historical middle-insertion behavior; additions now append.

Done when each explicit choice has its stated effect and existing layouts survive.

### A4. Totals and overlength warnings (implemented; manual checks remaining)

- User confirms the corrected six-pipe mixed-bender measurements match the
  audit table below. That specific example is manually verified.
- Bender assignment now offers Choose Bender for the next unassigned size,
  selects that group and scrolls to the bender section. Continue appears once
  all sizes are assigned. Removed Continue Anyway / Apply to Entire Rack from
  this flow; unlisted benders use Custom. Focused analysis found no errors;
  user navigation walkthrough pending.

- 2026-09-26 six-pipe audit reproduced the user's reported results exactly:
  2-inch Greenlee 1818 x3, 1-inch Ideal x3, 1 13/16 gap, 60-inch IN, MAX.
  Root cause: assignment affected only the selected pipe; unassigned peers
  inherited the last global brand (P5/P6 used Greenlee's 1-inch data).
  Fixed assignments to cover the whole matching size/type group and restore
  saved group assignments after size changes. Bend formulas unchanged.
  Focused regression passes, including repeated size edits and selection.
  Correct MAX OUT = 29.242 inches (29 1/4 displayed); A/C by pipe:
  14 1/4 / 83 1/8; 18 1/4 / 91 1/8; 22 1/4 / 99 1/8;
  32 3/4 / 108 1/8; 35 3/4 / 114 1/16; 38 11/16 / 120.
  Uses stored gains 6.145 and 4.167, not rounded label values. Manual fresh-rack
  confirmation pending; this is not physical bender calibration or all-size signoff.
  Follow-up: mixed-size spacing range on the 90 measurement screen; global
  Rack Builder reset button requested for consideration.

- [ ] Mixed-size/mixed-bender calculation audit requested: check each pipe's
  take-up, gain, CLR, marks and MAX PIPE with different assigned benders, including
  1-inch, 2-inch and 3-inch conduit; compare against independent worked examples.
  Bender picker compatibility filtering is optional polish, not part of this audit.
- [ ] Check stock sticks/couplings against one hand-counted rack with different
  per-pipe cuts and a Pull Box. Separate stage pieces; no offcut reuse assumed.
- [ ] Recheck MAX STUB's former zero-overage report; warning identifies the
  longest pipe, and Continue Anyway preserves Stub Height and Leg Length.

### A5. Clearance warnings — closed for current scope, November 22

- [x] Complete warning coverage for the named 555 Classic/Single/Combo and
  881CT One-Shot configurations: published stub/mark/offset minimums,
  per-pipe checks, actual cut/stock/coupling boundaries and saved/Hub notices.
- [x] Retain unknown grip, feed-order and saddle-sequence limits as explicit
  advisories rather than inventing a clearance or declaring a bend feasible.
- [x] Verify the closeout: 162 focused bender/catalog tests and 109 saved-result,
  parallel-90 and kick-handoff regressions passed. Shrink/mark math unchanged.
- Complete for now by user decision. Shop bending is optional future evidence,
  not an open requirement for this warning work. No universal automatic fit
  solver is implemented; existing Max controls/end selection do not certify
  machine fit. Radius corrections, two-shot operation and further model audits
  stay deferred. See GREENLEE_881_AUDIT.md for current implementation details.

Historical kick advisory details:

- User selected a 2-inch advisory threshold: calculated hook position less
  than 2 inches past the 90 curve end. Not a physical fit guarantee or blocker.
- Replaced standalone collision claim and angle search with "Kick is close to
  the 90. Check bender fit before bending." Normalized marking references;
  Rack results name affected pipes and saved results retain the advisory.
  Existing bend marks/formulas unchanged. Unknown/invalid geometry advises
  checking fit rather than implying clearance.
- 14 focused checks passed: boundary below/at/above 2 inches, all six Kick
  styles with mixed benders across Notch/Centerline/Hook, saved warning capture,
  adequate separation, and six existing handoff/mark regressions.
- Manual visual acceptance and physical bender fit remain unverified. The old
  0.5/5-inch rules and angle recommendation below are superseded, not remaining
  implementation requirements.

- 2026-09-26: Ran five characterization tests in
  `test/kick_clearance_audit_test.dart` against Ideal 1-inch EMT and Greenlee
  1818 2-inch EMT. All reproduced existing shortcomings; passing these audit
  tests does NOT mean physical clearance is validated. Same bend can pass/fail
  solely on Notch/Centerline/Hook reference; trigger is 0.5 inches but angle
  search target is 5 inches; exhausted search can recommend a failing 1-degree
  angle. Kick uses Notch/Centerline/Hook (not a separate Arrow clearance mode).
  Source review confirms no per-pipe Rack clearance validation; standalone
  inherited warning is insufficient. No production formulas changed in audit.

- [x] Review standalone Kick's 0.5-inch trigger versus 5-inch suggested target,
  hook versus selected marking-method reference, and no-passing-angle fallback.
- [x] Agree on advisory rules, then implement focused warning tests
  and per-pipe Rack Builder checks with warnings retained in saved results.

Do not claim whole-rack clearance from the inherited standalone warning. Preserve
trusted bend-mark formulas. Detailed investigation is in the history file.

## B. Other screens — bounded work chunks

| Chunk | Current menu / source | Next deliverable |
|---|---|---|
| B1 Load Calculator | Calculators → Load Calculator; `lib/load_calculator2.dart` | Walk through the current screen, list concrete missing behavior, agree initial scope, then implement and verify one item. Do not confuse it with `lib/code_sections/Load_Calculator.dart`. |
| B2 Power Hub Solver | Tools & Reference → Power Hub Solver; `lib/power_equations_solver.dart` | Agree the intended workflow; review Ohm's-law and motor starting paths, then finish one complete path. |
| B3 Code content | Code → NEC Code Reference; `lib/code_screen.dart`, `lib/code_sections/` | Inventory linked pages and identify actual incomplete/generic content; verify sources and finish one page at a time. No blanket redesign or unverified code advice. |
| B4 Digital Reference Hub | Tools & Reference → Digital Reference Hub; `lib/reference_hub.dart` | Check charts/content and navigation; fix specific findings. No redesign currently requested. |
| B5 Remaining calculators/tools | Box Layout, Feet-Inch-Fraction, Segmented 90, Radius/Arc, Angle Finder; standalone bend screens | User walkthrough with a completed example and relevant keyboard states; record only concrete failures. Check Offset Hook Faces Toward/Past × Forward/Reverse. |

## C. Optional screen polish — low priority

- [ ] Pipe Dashboard circle slightly clips at left/right on Medium Phone.
  Inspect width constraints; small local correction only if pursued.
- [ ] Back-to-Back numeric and nickname keyboards: Android gesture bar overlaps
  the bottom key row in screenshots. Review bottom safe-area spacing.
- [ ] Truncated Rack Builder title, crowded Ambient Temp label and narrow outer
  margins: observations, not authorization for a broad redesign.
- [ ] Hub straight-adder's old 8.3-pixel widget overflow: reproduce manually
  before calling it a current on-device failure.

Broad collapsible-info-bar and Pipe/Box Fill layout rewrites are deferred; current
Medium Phone feedback does not justify them. Larger-text and real iOS checks remain
unverified. No orientation changes requested.

## D. Keep visible for later verification

- [ ] Physical Forward Kick progression, Rolling Offset centerline/reverse-radius
  behavior, and four-bend Saddle Notch centering when conduit is available.
- [ ] Reconcile Saddle bend-order decision with the central helper when Saddle
  work resumes; retain the original field example and do not change correction signs speculatively.
- [ ] Extend custom-bender/mixed-size handoff parity and retain trusted field
  examples where coverage is missing; do not rerun broad suites for screen polish.
- [ ] Real iOS setup/testing, wider release checks and store submission checklist
  after feature scope is settled. Check every retained feature before release.

## Deferred enhancements, not the active finish list

Historical bend editing; multiple bends per stock stick/offcut reuse; extra Hub
metrics; wholesale formula relocation; asset renaming; widget extraction; tuning
object refactors; duplicate-file cleanup. Preserve session-only Hub storage as a
known limitation; saved result snapshots currently do not survive app restarts.

## November 22 reconciliation

Use CURRENT_FINISH_LIST.md's reconciled remaining-work section for the active
queue. Hub bend editing and editable .pw rack persistence are implemented;
the old deferred/session-only statements above are historical, not current
limitations. Three-bend A/B/C label order was corrected November 22 while
retaining physical marks/reference conversions. Four-bend feed/centering and
physical fit verification remain distinct deferred checks. Jeremy is doing
the final Rack Builder walkthrough; cross-phone sharing awaits a current
iPhone build. No Git commit/push or iPhone build is claimed.

## Earlier suggested next session (historical)

Start A1 with one completed Kick and confirm its Hub stage count through Next Bend,
Back and Latest Results. Then choose A2/A3 or B1 according to the user's priority.
Do not attempt every chunk in one session.
