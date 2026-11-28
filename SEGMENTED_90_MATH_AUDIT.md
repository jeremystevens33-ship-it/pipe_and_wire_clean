# Segmented 90 math review — November 6, 2026

Status: implemented in `lib/bending_data.dart` and connected to the Segmented 90
screen. Production regression tests and independent point-hinge reconstruction
are in `test/segmented_90_math_audit_test.dart`. The phone-sized guidance test
checks the results warning and the all-marks toggle.

## Reference and measurement convention

Greenlee 884/885 hydraulic bender manual, pages 10–11:
https://cdn.greenlee.com/resources/media?key=7b356e19-00c8-41d3-8e38-0c2c4325930b&languageCode=en&type=document

The manual locates the bend midpoint as stub minus centerline radius minus half
pipe OD plus half developed length. It divides developed length by shots and
rounds repeat spacing to a usable fraction. Its published example uses a 60-inch
stub, 46-inch radius, 15 shots, 4-13/16-inch spacing and 48.92-inch midpoint.

Our worked example assumes outside finished stub/leg dimensions, 1-inch EMT
(OD 1.163), 16-inch outside surface to follow and 7/8-inch support projection.
The contacting pipe surface radius is 16.875; centerline radius is 17.4565.
The support compensation is necessary; surface radius must then be converted
to centerline radius before calculating developed length, midpoint and gain.

## Placement and rounding decisions

- Shots means actual bends. N shots have N-1 intervals between first and last.
- Degrees per shot = 90/N. Developed length = pi * CLR/2.
- First = midpoint - (N-1)*spacing/2. Generate exactly N marks.
- Odd N: middle shot lies at midpoint. Even N: midpoint lies between middle shots.
- Repeat layout: round pitch to 1/16, center the group, round first mark to 1/16,
  then generate all marks from that first mark and repeat pitch.
- Individual layout: generate using unrounded pitch, then round each cumulative
  mark to 1/16. Gaps can differ by 1/16. These are different rounding methods;
  do NOT present their marks as interchangeable with one fixed repeat pitch.
- Never promise a universal 1/16-inch finished accuracy from rounded repeat pitch.

## Independent reverse checks

Requested 36-inch stub, 60-inch leg. Cut rounds to 87-3/8 inches.
Vectors connect successive shot positions, rotating 90/N at each shot.
The model omits shoe geometry, bend spread, springback and installation tolerance.

| Shots / degrees | Repeat pitch | First / last | Predicted stub / leg |
|---|---|---|---|
| 15 / 6 | 1-13/16 | 19 / 44-3/8 | 35.968 / 59.968 |
| 18 / 5 | 1-1/2 | 18-15/16 / 44-7/16 | 35.947 / 59.947 |
| 30 / 3 | 15/16 | 18-1/16 / 45-1/4 | 36.076 / 60.139 |

Individually rounded cumulative marks instead predict 35.985/60.009,
35.990/60.018 and 35.997/60.026 respectively. The 30-shot repeat case exceeds
1/8-inch leg error in this model; previous broad "about a sixteenth" wording
applied only to the 18-shot example.

## Home for production formulas

Use the EXISTING `lib/bending_data.dart`, not another production Dart file.
Add a clearly headed Segmented Bends section with the above source, conventions,
reason for centering, rounding distinction and physical limitations BEFORE code.
Keep numeric results unformatted there; UI should format fractions and show tips.
Keep both arc-only and stubbed modes on shared radius conversions/developed-length
helpers. Audit From Length as the inverse of the same surface-to-centerline
conversion. Preserve user input meaning and existing unrelated bending formulas.

Implemented: shared centered stub layout, shared arc-only candidate math,
surface/centerline inverse for From Length, fractional repeat marks and the
Show all marks toggle. Both result views use rounded repeat spacing; individually
rounded marks remain a comparison in the audit, not another app mode. Optional
leg omission produces no invented cut length. Impossible stub/leg dimensions
show a visible warning. Seven math checks, the widget walkthrough and eleven
existing offset regression checks passed (19 total).

Hardware interpretation: Greenlee supports small rigid sizes with optional shoes.
Its suggested shot range for 10–20-inch radius is 3–5, not a universal clearance
limit. More shots may smooth the curve, but the geometric calculator does not
verify that a particular shoe can make the selected spacing. The manual's ram
travel constants are model-specific and are not applied to arbitrary benders.
