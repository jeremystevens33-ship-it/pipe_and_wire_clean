# Greenlee 881 / 881CT audit — November 22, 2026

Scope: the existing eight EMT/RMC catalog entries, 2-1/2 through 4 inches.
This records the audit and subsequent implementation. The initial audit did
not change runtime data; the one-shot implementation below now does. Existing
saved measurements remain captured. No other family was audited.

## Implementation — November 22

- Added `Greenlee 881CT One-Shot` as the active hydraulic selection for all
  eight supported EMT/RMC size/material combinations. Each model identifies
  its actual shoe group. Corrected 3-inch and 3-1/2-inch nominal CLR and
  calculated gain; retained the eight verified deducts. The generic active
  881 choice is retired, with legacy saved numbers preserved.
- The shared fit checker now uses Table 2 minimum finished stubs AND minimum
  saddle-mark distance. It identifies the shoe and outside-saddle alignment.
  Regular Rack 90s, every kick pipe, standalone Kick and Back-to-Back use these
  checks; notices retain the existing saved/Hub review behavior.
- Added explicit minimum-offset-H rows at 15, 22.5, 30, 45 and 60 degrees for
  one-shot profiles, keeping finished-curve chart radii separate from nominal
  shoe CLR. The source's 10.13591-inch value is preserved in the comparison.
  Unlisted angles still return unknown.
- Two-shot shoes are recorded as separate reference-only setups, with groups,
  radii, minimum stub/mark and second-shot spacing. Their selector Details
  entry cannot select a one-shot calculation. A dependable two-shot developed
  length and dedicated operation/results workflow remain unfinished; no
  calculated gain or compatibility is invented for that setup.
- All four selectors now share the compatible catalog/custom/setup-info row
  builder. A small-phone picker test opens and closes two-shot details, then
  selects the supported one-shot model without losing selection state.
- Fixture: `test/fixtures/greenlee_881_im981_rev20.json`. Tests cover every
  one-shot size/material, nominal gain, minimum-length and offset boundaries,
  custom-deduct mark checks, saved legacy preservation, picker behavior and
  standalone EMT/RMC calculations.
  Final regression run: 291 tests passed, including 31 881-specific checks.

Manufacturer sources inspected visually:

- [Greenlee 99980711 / IM981 Rev20, March 2020](https://cdn.greenlee.com/resources/media?countryCode=US&key=3a828182-5ef7-4324-9981-144707da57e2&languageCode=en&type=document):
  printed/PDF p.22 Table 2, p.24 two-shot instructions, pp.98–99 shoe groups.
- [Greenlee catalog](https://assets.usesi.com/product-media/catalogs/USESI_912067_catalog.pdf):
  printed p.161 / PDF p.163 explicitly identifies the one-shot shoe groups for
  881CT, 881CTD and 881BASIC; corroborates the nominal radii in the parts list.

## Shoe configurations matter

The one-shot groups are:

| Size | Catalog group | Manual group part | Nominal CLR |
| --- | --- | --- | --- |
| 2-1/2 | 27554 | 50275542 | 13-1/2 |
| 3 | 27555 | 50275550 | 16 |
| 3-1/2 | 31281 | 50312812 | 18-5/8 |
| 4 | 31274 | 50312740 | 20-7/8 |

The manual separately describes older 45-degree/two-shot shoes and follow bars
for 3-1/2 and 4-inch conduit (p.24, 881-only procedure). They cannot be exchanged
with the one-shot components. The second bending mark is an additional 14-1/2
or 15-1/2 inches from the first, respectively; that is an operating procedure,
not the ordinary Mark B of a kick or offset. Do not enable a two-shot profile
merely by copying one-shot catalog numbers into the current single-90 workflow.
The parts list also contains a 4-inch, 21-inch-radius group (50275577), distinct
from the 20-7/8-inch one-shot group. Its lower p.99 heading is inconsistent
with the model limitation in p.24; identify the actual assembly before use.

## Pre-change app comparison

All eight current deducts match Table 2. Minimum lengths are separate values:

| Material / dimension | 2-1/2 | 3 | 3-1/2 | 4 |
| --- | --- | --- | --- | --- |
| EMT deduct | 21-1/2 | 24 | 27-3/4 | 32-1/4 |
| EMT minimum stub | 24 | 27 | 31-1/4 | 36-1/4 |
| EMT minimum mark from end | 2-1/2 | 3 | 3-1/2 | 4 |
| Rigid deduct | 21-1/2 | 24-1/4 | 28-1/4 | 32-1/2 |
| Rigid minimum stub | 24 | 26-3/4 | 30-3/4 | 35 |
| Rigid minimum mark from end | 2-1/2 | 2-1/2 | 2-1/2 | 2-1/2 |

The existing `minimum90MarkFromEnd` 881 rows matched this table. The shared fit
checker initially recognized only 555 profiles; it now recognizes the named
881CT one-shot configuration too, using the hydraulic table's own limits.

The current generic 881 CLR/gain data needs correction for a one-shot profile:

| Size | App CLR | One-shot CLR | App gain | Calculated nominal gain |
| --- | --- | --- | --- | --- |
| 2-1/2 | 13.5 | 13.5 | 8.669 | 8.669 |
| 3 | 15 | 16 | 9.938 | 10.367 |
| 3-1/2 | 17.5 | 18.625 | 11.511 | 11.994 |
| 4 | 20.875 | 20.875 | 13.460 | 13.460 |

These gains use the app's outside-leg convention `(2 - pi/2) * CLR + OD`,
rounded to 0.001 inch. They are calculated geometry, not a measured gain chart.
EMT and rigid have the same ODs at these sizes. Existing generic 881 saved
results must retain their captured numbers when the corrected choice is added.

## Machine procedure review — follow-up November 22

### Procedure closeout checklist — 881 first, then supported 555 shoes

Latest scope instruction: any production geometry/shrink correction is limited
to the verified Greenlee hydraulic setup (currently 881CT One-Shot). Preserve
all other benders' existing math, including 555. Earlier 555 comparisons remain
audit evidence only; they do not authorize a global formula replacement.
The circular-arc model was independently constructed for comparison. Its
derived shrink is not a published Greenlee shrink value or a physical bend
measurement. It reproduces the sampled chart layout values, which is a useful
cross-check rather than complete physical acceptance.

This is the next bounded work package. Do not expand it to other bender
families while these reference and minimum-distance checks are unfinished.

- [x] Identify supported shoe groups; separate nominal pipe geometry,
  finished bend angle, machine setting and operating sequence.
- [x] Identify the manual's marking references: Y, X, Z, L1 and L2, plus
  outside-saddle alignment for 881 and front-hook alignment for applicable 555.
- [x] Build source-backed worked cases for past/toward offsets and a
  three-bend saddle. Match material, shoe, size, angle, H, measuring end and
  the precise distance endpoint before comparing numerical marks. Include
  881 3-inch EMT H=12 at 30 degrees (chart L1=23.80) and the checked 555 sample.
  Completed in GREENLEE_LAYOUT_COMPARISON.md: ten 881 worked cases and a
  limited 555 additional-table sample. 43 audit checks passed, including
  characterization of production mismatches; production accuracy is NOT
  signed off by those passing characterization checks.
- [ ] Reconcile ordinary multiplier layout with finite-radius/reference
  treatment. Keep geometric calculations where they match the specified
  method. Apply verified shoe/method corrections where required. Do not mix
  basic offset-table and additional-chart values or silently reinterpret a
  saved input's distance endpoint. Do not ask users to choose an algorithm.
  The comparison now establishes that finite circular geometry reproduces
  the worked 881 chart examples. Current offset shrink/spacing and saddle
  geometry miss the sixteenth-inch target. Next is the production correction
  with the same user workflow, not a chart-letter input screen.
- [ ] Attach minimums to that SAME method: finished stub, mark-to-piece-end,
  offset H, between-bend curve/clearance and actual available gripping length.
  Reconcile basic 555 capacity rows with additional MINIMUM H before treating
  either as a universal limit. Every unknown must remain explicitly unknown.
  Test below/at/above limits, each pipe, and the real cut/coupling boundaries.
- [ ] Show a short marking sequence using the user's familiar Mark A/B/C,
  exact measuring end and physical alignment point. Show finished angle
  separately from approximate ram/scale target and snug-up/overbend guidance.
  Retain the method, marks, settings and notices in saved/Hub results.
- [ ] Add the older two-shot operation only after its extra mark positions,
  first/second ram settings, feed order and developed-length calculation are
  verified together. Keep its current selector entry reference-only meanwhile.
- [ ] Complete chart comparisons and phone/physical acceptance for 881,
  then repeat for the supported Classic/Single/Combo 555 configurations.

### Rough marking guide for the verified chart method

Select the correct shoe/material/size/angle/H first; check its applicable
minimums. Use the particular manual diagram's distance endpoint, not a generic
distance field with an unstated meaning. X/Y/Z are chart marking corrections;
L1/L2 are chart spacings, not extra mystery bends.

| Layout | Entered distance D | Chart-based marks from the same measuring end |
| --- | --- | --- |
| Offset past obstruction | To start of first bend | First = D − X; second = first + L1 |
| Offset toward obstruction | To end of second bend | First = D − Z; second = first + L1 |
| Three-bend saddle | To center of saddle | First = D − Z; second = first + L1; third = second + L2 |

For a stub, Y is the chart's mark measured from the conduit end. For a
three-bend saddle the outside bends use the listed angle and the middle bend
uses twice that angle. L1 and L2 need not match: follow the specified physical
reference and bend sequence. Four-bend saddles have a different L2 reference
and are not interchangeable with this three-bend procedure. A two-shot 90 is
a separate case: two working positions create one 90, rather than an offset.

The app should perform these conversions automatically for a validated setup
and provide ordinary, readable marking instructions. Generic geometry remains
useful; its outputs cannot be called manufacturer saddle/hook marks until the
matching chart cases and reference conversion pass. No mark formula was
changed by this checklist/guide update.

Reviewed the actual diagrams and tables on 881 manual pp.22–31, plus the 555
single-shoe manual pp.11–15 and a sample additional bending table on p.17.
The preceding catalog/minimum-length work does not complete this procedure
audit. Existing mark calculations are nominal geometric layouts; automated
internal consistency tests are not proof of conformity to the machine charts.

- Table 2: IMC/rigid minimum mark is 2-1/2 inches for 2-1/2, 3, 3-1/2 and
  4-inch trade sizes. The 4.5 figure in the special chart is 4-inch conduit OD,
  not a supported 4-1/2-inch trade size. The two independent Table 2 checks
  already implemented are the minimum finished stub and minimum saddle mark.
- Table 3: ram-scale readings are separate from conduit arc length. For
  3-inch EMT with a 90-degree shoe, nominal snug-up is 3-7/8 and the 90-degree
  target is 10-3/8. The nominal increment between those readings is 6-1/2;
  nominal conduit arc length at CLR 16 is about 25.133. Read at the block edge
  and apply the actual snug-up variance as directed; do not label arc length
  as ram travel or treat the chart as a guaranteed stroke measurement.
- EMT, IMC and rigid have distinct ram tables even though some values match.
  Keep the 90-degree shoe columns separate from the older 45-degree shoe
  columns. The tables cover specific angles, not every angle between 10 and
  90; unlisted angles require a documented method rather than interpolation.
- Table 4: two-shot means two locations on the SAME 90. First bending mark
  is desired stub minus deduct; second location is another 14-1/2 inches for
  3-1/2 conduit or 15-1/2 for 4 conduit. Use the first- and second-shot ram
  settings from Table 4. Do not substitute two identical 45-degree settings.
  The existing reference-only status is retained until the separate workflow
  and developed-length treatment are verified.
- Y is the stub marking distance. X locates the first offset mark when working
  past an obstruction. L1 provides offset mark spacing. Z locates the first
  mark when working toward an obstruction, using distance to the END of the
  second bend. L2 participates in saddle layouts with the reference shown in
  each diagram; it is not a universal replacement for L1.
- Numerical comparison requiring follow-up: 881 3-inch EMT, H=12, 30 degrees
  has chart L1=23.80 on p.28, whereas the app's H/sin(angle) spacing is 24.
  The current radius/reference conversions shift both marks equally and do
  not remove that spacing difference. Exact endpoint and saddle/hook reference
  mapping must be checked before changing the field input interpretation.
- The 555 has the same X/Y/L1/L2/Z style instructions and separate approximate
  scale-reading/overbend tables by material and shoe group. Visual p.17 sample:
  1-inch EMT, H=12, 30 degrees gives L1=23.91 versus generic spacing 24.
  Reconcile its additional-table references with the selected Classic/Single/
  Combo configuration. Basic offset capacity rows and additional MINIMUM H
  rows must not be treated as interchangeable universal limits across methods.
- Immediate clarity fix: the geometric readout now says `90° Arc Length`
  throughout Rack Builder, standalone Kick and Back-to-Back. Its formula and
  existing marks are unchanged. Ram targets and 555 machine scale targets are
  not yet exposed as verified operating instructions.

Next: build reference-matched regression cases for 881 one-shot and each 555
shoe configuration; resolve finite-radius mark spacing and distance endpoints;
then add independent approximate machine-setting readouts with calibration
guidance. Keep finished bend angle, machine setting, pipe arc length and mark
spacing separate. Complete two-shot operation afterward. These gaps cannot be
closed merely by asking the user to interpret the charts themselves.

The label clarification passed 195 focused screen/catalog/fit regressions.
That checks the app change, not physical bending or chart-conformance gaps.

## Remaining work limited to this family

### Warning coverage closeout — November 22

#### Follow-up: hydraulic Max controls

- MAX STUB now evaluates the existing full-stick candidate against each
  881CT one-shot pipe's published minimum finished stub AND mark-from-end
  distance, plus nominal kick-curve bounds. A take-up-only candidate is no
  longer accepted. The entered leg and kick geometry remain fixed; an
  impossible candidate leaves the entries unchanged and directs the user to
  shorten the leg or adjust the kick before trying Max again.
- MAX PIPE now uses a nullable fitting maximum, with 90-degree measuring-end
  selection accounting for the hydraulic minimum stub as well as the marking
  distance. Initial full-stick box plans use that same required marking side.
  Panel-drop planning checks the minimum even when no straight extension is
  required. No undocumented grip allowance is inferred by these controls.
- At 3-inch EMT the published minimum is a 27-inch finished stub and a
  3-inch mark from the end, not a universal take-up-plus-two rule. Every
  hydraulic size/material retains its own table entries.
- 68 focused tests passed: eight hydraulic size/material combinations just
  below/at/above the limiting stub, mixed-size Max checks, automatic measuring
  end selection and existing kick/parallel-90/piece-boundary regressions.
- Production bend geometry/shrink formulas remain unchanged. Unknown grip
  and bend-order requirements still appear as advisories, even after Max.

- Finished the software warning pass while retaining existing shrink/mark math.
  No physical test bend is required from Jeremy to complete this app work.
- Rack checks use each pipe's assigned bender. Offsets now also check nominal
  curve bounds against the actual cut/120-inch stock boundary; standalone full
  offset layouts use the same checker. Quick offset mode has no entered bend
  location/piece length and therefore does not fabricate a piece-boundary check.
- Kicks retain the actual required cut length for an oversize-piece notice;
  available tail stops at the cut or 120 inches, not across an extension.
- Parallel 90s check the bent piece. Final panel-drop notices are calculated
  from the shortened drop ending at its coupling, captured in saved settings,
  and displayed with that saved result. Separate straight pieces cannot provide
  bending room. Existing saved notices remain snapshots.
- Back-to-back results now include stock/curve-boundary and unknown end-grip
  notices as well as the existing two-stub and bend-order checks. Three-point
  saddle results get curve/stock bounds and an explicit unverified-spacing
  notice. Four-point saddles also receive the offset minimum-height check;
  this does not certify the whole saddle sequence or obstruction clearance.
- All of these are warnings/advisories, not machine-fit approval. Manufacturer
  minimum violations, nominal curve bounds, and undocumented grip/feed limits
  remain distinct. No invented universal grip minimum was added.
- The focused bender/catalog suite passed 162 tests, including actual-cut and
  coupling boundaries, hook/notch/arrow consistency and saved panel warnings.
  Another 109 saved-result, parallel-90 and kick-handoff regressions passed.
  Static analysis of the six changed production files reported no errors;
  existing warnings/style findings remain outside this change.
- Radius-aware shrink and older two-shot operation remain deferred. Source
  chart agreement is not a claim of field accuracy. Future shop measurements
  can refine undocumented setup limits without blocking this closeout.

1. [x] Add an explicitly named 881CT one-shot selection with source-backed radii,
   gains and unchanged verified deducts. Retire the ambiguous generic active
   choice while preserving legacy saved results and assignments.
2. [x] Connect Table 2 minimum stub AND saddle-mark distance to the shared checker
   and all relevant calculators. Test both material rows at each boundary.
3. [x] Review pp.25–31 before applying offset limits. The Special Bending Chart
   publishes minimum H by size/material/angle but uses finished-curve radii
   (13.9, 16.48, 19.18, 21.5), different from nominal shoe CLR. Do not replace
   shoe CLR with those chart values. The 4-inch rigid 30-degree minimum H is
   actually printed as 10.13591; preserve the source and handle rounding
   conservatively rather than silently treating it as 10.13.
4. [ ] Keep undocumented kick/end-grip/sequence limits unknown. Two-shot operation
   needs a separate deliberate workflow if supported later. Physical acceptance
   is still required; manufacturer table checks do not certify a whole sequence.
