# Greenlee worked-layout comparison — November 22, 2026

The familiar offset and three-bend saddle workflow can remain. X, Z, L1 and L2
describe machine-reference marking positions and spacings. They do not require
a new class of bend or a chart-letter input screen.

This comparison found actual geometric differences in the current formulas,
not just decimal-display differences. Current shrink uses full-precision
trigonometry and final sixteenth-inch formatting, but its H × tan(angle/2)
model treats the bends as sharp corners. Circular bends consume length and
change both spacing and shrink. The current saddle gap also adds OD as an
allowance rather than deriving its finite-radius geometry.

No runtime mark or shrink formula was changed by this comparison.

## Source and scope

- [Greenlee IM981 Rev20, March 2020](https://cdn.greenlee.com/resources/media?key=3a828182-5ef7-4324-9981-144707da57e2&languageCode=en&type=document):
  marking diagrams pp.25–26 and Special Bending Information Chart pp.28–31.
  Eight 30-degree cases cover all four supported 881CT one-shot sizes in EMT
  and rigid at 12-inch rise. Two further cases use 3-inch EMT/rigid, 45-degree
  outside bends and 24-inch rise; the saddle center bend is 90 degrees.
- [555 Single-Shoe Rev3 instructions](https://cdn.greenlee.com/resources/media?key=ef718feb-3f4e-434a-95f2-a90e3199e8df&languageCode=en&type=document):
  visual p.17 sample, 1-inch EMT, 12-inch H, 30-degree outside angle. Its
  additional-table spacing agrees with a finite-radius model within a sixteenth;
  this limited sample does not establish every 555 shoe's native mark zero.
- Source numbers are stored at printed precision in
  test/fixtures/greenlee_layout_worked_cases.json. Raw computed values remain
  unrounded in build/greenlee-layout-comparison.json. Only the presentation
  below rounds to the closest sixteenth.

## Offset comparison

The curved model uses the chart's published finished-curve radius to reproduce
that chart. This is separate from the nominal shoe CLR already verified in
the catalog. No nominal CLR or 90-degree gain was overwritten.

| Conduit | Rise / outside angle | Current spacing | Chart spacing | Current shrink | Curved-model shrink |
| --- | --- | --- | --- | --- | --- |
| 3″ EMT | 24″ / 45° | 33 15/16″ | 33 1/4″ | 9 15/16″ | 8 1/2″ |
| 3″ Rigid | 24″ / 45° | 33 15/16″ | 33 1/4″ | 9 15/16″ | 8 1/2″ |
| 2 1/2″ EMT | 12″ / 30° | 24″ | 23 13/16″ | 3 3/16″ | 2 7/8″ |
| 2 1/2″ Rigid | 12″ / 30° | 24″ | 23 13/16″ | 3 3/16″ | 2 7/8″ |
| 3″ EMT | 12″ / 30° | 24″ | 23 13/16″ | 3 3/16″ | 2 13/16″ |
| 3″ Rigid | 12″ / 30° | 24″ | 23 13/16″ | 3 3/16″ | 2 13/16″ |
| 3 1/2″ EMT | 12″ / 30° | 24″ | 23 3/4″ | 3 3/16″ | 2 3/4″ |
| 3 1/2″ Rigid | 12″ / 30° | 24″ | 23 3/4″ | 3 3/16″ | 2 3/4″ |
| 4″ EMT | 12″ / 30° | 24″ | 23 3/4″ | 3 3/16″ | 2 11/16″ |
| 4″ Rigid | 12″ / 30° | 24″ | 23 3/4″ | 3 3/16″ | 2 11/16″ |

These are calculated comparisons, not measurements from an actual bent pipe.
The chart does not directly publish an offset-shrink row; curved-model shrink
was derived independently from developed length minus horizontal advance.

## Three-bend saddle reconstruction

Manufacturer marks were built exactly from D − Z, then +L1, then +L2. They
were translated to arc midpoints using the chart's X and the angle of EACH
bend. The middle bend is twice the outside angle, so its reference correction
differs. Independently integrating straight tangents and circular arcs recovers
the requested height, center position and final baseline within a sixteenth
for all ten worked chart cases.

The current app was then called with its actual catalog shoe, OD and
centerline method and reconstructed with nominal shoe CLR. This compares the
finished geometry, rather than treating manufacturer saddle marks as if they
were already centerline or notch marks.

| Conduit | Rise / outside angle | Current model height error | Current model center-position error |
| --- | --- | --- | --- |
| 3″ EMT | 24″ / 45° | -1 1/2″ | 2″ |
| 3″ Rigid | 24″ / 45° | -1 1/2″ | 2″ |
| 2 1/2″ EMT | 12″ / 30° | -1/4″ | 3/8″ |
| 2 1/2″ Rigid | 12″ / 30° | -1/4″ | 3/8″ |
| 3″ EMT | 12″ / 30° | -1/4″ | 7/16″ |
| 3″ Rigid | 12″ / 30° | -1/4″ | 7/16″ |
| 3 1/2″ EMT | 12″ / 30° | -5/16″ | 9/16″ |
| 3 1/2″ Rigid | 12″ / 30° | -5/16″ | 9/16″ |
| 4″ EMT | 12″ / 30° | -3/8″ | 5/8″ |
| 4″ Rigid | 12″ / 30° | -3/8″ | 5/8″ |

A negative height error means the modeled saddle is below its requested rise.
These are model errors, not asserted physical shop measurements. Extra saddle
clearance should be a deliberate separate dimension, not an unexplained OD
addition used to substitute for bend geometry.

## What the tests establish

43 audit tests passed: chart reproduction, independent finished-path
reconstruction, characterization of the current mismatches, a limited 555
sample and final-rounding behavior. A passing characterization test records an
unresolved mismatch; it does NOT mean current production marks meet the target.

For the ten 881 examples, the curved model reproduces L1, L2 and Z within the
chart's printed precision, and reconstructed chart endpoints within a
sixteenth. Ordinary formulas remain useful for approximate layout, but current
spacing/shrink/saddle formulas do not meet the requested sixteenth-inch target
in these cases. Rounding once at the end cannot remove that geometry error.

## Independent shrink research — November 22, 2026

Production shrink and mark formulas remain unchanged. The user requested
independent evidence before adopting the candidate geometry. Any eventual
change is restricted to the verified Greenlee hydraulic setup; the 555 and
other benders' production math are outside that authorization.

- [Gerald Newton, Mathematics of the Offset Bend, revised January 26, 2006](https://electrician2.com/electa1/offset.html):
  an original practitioner account explicitly discusses large-conduit/radius
  errors, including 2- and 4-inch benders. His calculator includes circular
  arcs. He reports a 71-bender calculation comparison, but his two documented
  physical offset tests use 3/4-inch EMT and an Ideal hand bender. This is
  independent precedent, not a measured 3-/4-inch 881 validation. His separate
  single-bend "shrink" equation describes corner gain and must not be confused
  with total offset run loss. Do not adopt his suggested inter-bend clearance
  as a manufacturer-verified minimum; he explicitly qualifies its verification.
- [Electrical Conduit Math, January 14, 2018, Eq.3](https://www.mathscinotes.com/2018/01/electrical-conduit-math/):
  an independently published mathematical derivation gives offset shrink
  `S = (H - 4R) tan(theta/2) + 2R theta`, with radians in the arc term.
  This is algebraically identical to the audit's candidate, so that geometry
  was not newly invented for this app. It is a mathematical article, not an
  881 manufacturer instruction or large-conduit field test.
- [Greenlee 884/885 IM961 Rev11, February 2019, pp.8–9](https://cdn.greenlee.com/resources/media?countryCode=US&key=7b356e19-00c8-41d3-8e38-0c2c4325930b&languageCode=en&type=document):
  direct manufacturer counterbalance: these hydraulic instructions retain
  conventional offset/shrink multipliers, including 1/4 inch per inch at
  30 degrees. The offset table includes 3- and 4-inch conduit. These are
  rounded practical instructions, not exact H*tan(theta/2), and are for
  different machines from the 881. Page 9 describes shrink as a forward
  marking adjustment toward an obstruction. That reference must be reconciled
  with end-to-end run loss before comparing numbers or changing marks.
- [iBend Pipe, Centerline radius vs. multipliers](https://ibendpipe.com/centerline-radius-vs-multipliers):
  an existing calculator developer describes radius-aware spacing and shrink,
  including 3-/4-inch examples. This corroborates an existing software method,
  not independent physical verification. Its illustrative NEC minimum radii
  must not replace the actual Greenlee shoe or finished-curve radius.

The evidence supports investigating finite-radius geometry; it does not
establish a universal industry changeover, prove 1/16-inch physical accuracy,
or establish EMT and rigid as interchangeable on a particular machine.
The 881 chart agreement above remains a numerical reconstruction, not a
published manufacturer shrink value or an actual test-bend measurement.

## Verification gate before any production correction

User decision after the independent-source review: retain existing exact
trigonometric shrink in production unless concrete machine-specific evidence
establishes a necessary change. Do not add a new 884/885 catalog audit to this
task; those manuals were research comparisons only. Keep verified machine
minimum-clearance work separate from this unresolved geometry question.

At 30 degrees, tan(15 degrees) = 0.2679491924, versus the rounded field factor
0.25. With no intermediate rounding, the existing tangent method produces:

| Rise | Quarter-inch rule | Exact tangent, displayed to 1/16 | Difference, displayed to 1/16 |
| --- | --- | --- | --- |
| 12 inches | 3 inches | 3 3/16 inches | 3/16 inch |
| 24 inches | 6 inches | 6 7/16 inches | 7/16 inch |
| 48 inches | 12 inches | 12 7/8 inches | 7/8 inch |
| 96 inches | 24 inches | 25 3/4 inches | 1 3/4 inches |

This is multiplier rounding error, independent of conduit size. A possible
finite-radius effect is a separate question: the tangent model treats each
turn as a sharp corner while actual bends have arcs. For fixed angle and
radius, the candidate ideal-circle correction is independent of rise; it must
not be confused with the rounding discrepancy above or treated as a validated
881 production correction.

1. Keep total end-to-end offset shrink separate from the mark adjustment
   toward an obstruction, bend-center spacing, hook/notch marks and 90 gain.
2. For the exact 881 shoe/material, reconcile those references against its
   published X/Z/L1/L2 procedure. Never substitute another model's tables.
3. Obtain manufacturer clarification or documented controlled 3-/4-inch test
   bends. Record actual rise, angle, finished radius, original length,
   horizontal advance and reference marks. Compare traditional exact tangent,
   the manual's rounded method and the candidate radius-aware model on the
   same measured bend. Keep EMT and rigid results separate.
4. Only then decide whether a hydraulic-specific calculation change is
   warranted, preserving saved results and the familiar workflow. Do not
   promise sixteenth-inch field accuracy from display rounding or chart
   reconstruction alone.

## December 22 — short offset and three-point saddle clearance research

- The current `lib/bender_fit.dart` already checks documented 555 basic-table and 881 minimum offset heights. Standalone Quick and Full offsets and Rack offsets call this check. Unknown limits are suppressed in the results notice. Other models such as the 1818 and hand benders have no general adjacent-curve check yet. Saddle uses the piece-boundary check with angles `[outside, 2 * outside, outside]`, but that function currently checks the ends of the piece, not separation of adjacent curves.
- Greenlee 1818 IM1101 Rev18 (May 2021), printed pp.9–17: [manual](https://cdn.greenlee.com/resources/media?key=d1a2b4e8-dc42-4a26-96e5-c361d6206c33&languageCode=en&type=document). The special charts include explicit minimum H by conduit type, size and angle, as well as distinct L1/L2/Z instructions for offsets and saddles. For example, 1-inch RMC at 30 degrees specifies H = 3.39 inches, and 2-inch EMT at 30 degrees specifies H = 4.75 inches. Verify the exact chart scope and marking method before integrating these values.
- Greenlee 555 Single-Shoe Rev3, printed pp.16–22: [manual](https://cdn.greenlee.com/resources/media?key=ef718feb-3f4e-434a-95f2-a90e3199e8df&languageCode=en&type=document). For 2-inch EMT at 30 degrees, the additional chart gives minimum H = 4.94 inches, while the basic offset table starts at 10 inches for that size and angle. Classic Rev14 pp.20–22 [manual copy](https://device.report/m/0e01d2d418265d3fa9a1f1380cbdf0271b4891ff0c771f9bd79a37f1635f6f0f) gives the same example. Treat limits as method-specific; retain the distinction between a basic-table warning and an absolute minimum. Review the combo manual separately before changing its values.
- Hand tools: [Klein guide](https://data.kleintools.com/sites/all/product_assets/documents/instructions/klein/ConduitBenderGuide.pdf), [Milwaukee manual](https://documents.milwaukeetool.com/58-14-4060d3.pdf), [Greenlee Site-Rite guide](https://manualsnet.com/greenlee/aluminum-and-iron-site-rite), and [IDEAL offset demonstration](https://www.youtube.com/watch?v=MbER7lx_zrk). IDEAL recommends 10-degree bends for small box offsets; Milwaukee and Klein explicitly list a 1-inch saddle with 45-degree center and 22.5-degree sides. A universal minimum based on take-up, bend radius, or missing rows in a generic hand-bending table would create false warnings. Field reports describe selecting lower angles to clear shoes ([offset discussion](https://www.reddit.com/r/electricians/comments/nvd9ay), [saddle discussion](https://www.reddit.com/r/electricians/comments/u6n7o3)); they are anecdotal, not verified tool capacities.
- Proposed conservative general geometry check: for neighboring developed arc centers separated by distance D, subtract the sum of both arc half-lengths, `R * pi * (abs(a) + abs(b)) / 360` for a shared CLR. Negative straight length means the nominal arcs overlap; zero or positive clearance alone does not establish that the hook/rollers can fit. For Quick offset use available calculated center spacing; for three-point saddle use the actual center marks (including the current OD allowance), with the middle bend twice the outside angle. Check actual adjacent pairs in four-point saddle too. Preserve the current tape-mark workflow. Only recommend a lower angle after recalculation, and keep manufacturer clearance and geometric overlap findings distinct. For field validation, test a two-inch 30-degree offset and one-inch 45-degree-center saddle across different bender sizes, plus normal cases and boundary cases.
- No runtime changes were made in this research pass.

### Implementation follow-up

Quick Offset previously calculated a fit warning but omitted the notice from its results. The notice now appears in both modes. Adjacent-curve checks use developed center spacing and selected CLR for Quick/Full/rolling offsets, Rack offsets, and both saddle types. Three-point saddles use the actual double-angle center bend; angle alternatives without a published limit remain amber. Added the 1818 printed special-chart limits and use the 1818/881 special-chart minimum H for three-point saddles, where the manuals use the same chart and outside-angle column. The anomalous 1818 half-inch rigid 15-degree entry and 2-inch rigid material ambiguity are left unverified. The 555 basic-table warning identifies its method and the existence of tighter additional-chart layouts. IDEAL's small-box-offset guidance is advisory only. No general minimum is inferred for other hand benders. Existing A/B/C marks, shrink and cut-length formulas are retained.
