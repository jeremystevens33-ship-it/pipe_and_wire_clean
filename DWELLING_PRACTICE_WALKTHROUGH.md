# Practice house: 3,000 ft², two bedrooms

These are invented test inputs, not typical equipment specifications or an HVAC
capacity/branch-circuit design. Use 2023 single-family STANDARD method, 120/240 V.
Practice/assumed values should stay identified as such. Quantity is ONE for each
equipment row. Do not add automatic practice examples on top of this checklist.
Use a fresh worksheet (save any existing work you want first).

## 1. General load

- [ ] Floor area: **3000 ft²**.
- [ ] Small-appliance circuits: **2**.
- [ ] Laundry circuits: **1**.

Checkpoint: lighting 9,000 VA + small appliance 3,000 VA + laundry 1,500 VA =
13,500 VA connected. Demand: 3,000 + 10,500 × 35% = **6,675 VA**.

## 2. Fixed appliances

Use VA input for each. Treat all four as fastened-in-place appliances eligible
for this practice case's 220.53 group; confirm the eligibility option in the form.
The microwave is built in, not a portable countertop appliance.

| Check | Appliance | Input basis | Value |
|---|---|---|---:|
| [ ] | Water heater | VA | 4500 |
| [ ] | Dishwasher | VA | 1200 |
| [ ] | Disposer | VA | 600 |
| [ ] | Built-in microwave | VA | 1500 |

Checkpoint: 7,800 VA connected; four qualifying appliances × 75% = **5,850 VA**.
These appliance VA values already include their motor components.

## 3. Dryer and cooking

- [ ] Electric clothes dryer: **5000 VA**, quantity 1. Demand **5,000 VA**.
- [ ] Electric range: **12000 VA**, quantity 1. Demand **8,000 VA**.
- [ ] No separate wall oven or cooktop; no duplicate cooking entry.

## 4. Heating and air conditioning

For this invented system, resistance heat and outdoor cooling cannot run together.
The separately rated indoor blower operates in either mode. It is not included
in the other two entries. This is an A/C plus resistance-heat example, NOT a heat
pump with simultaneous auxiliary heat.

| Check | Equipment selection | Input | Operation |
|---|---|---:|---|
| [ ] | Electric space heat | 5000 VA | Heating |
| [ ] | Air conditioner (outdoor unit) | 6000 VA | Cooling |
| [ ] | Indoor blower / air handler (fan only) | 600 VA | Both modes |

- [ ] Confirm **Compare heating versus cooling** / noncoincident operation.
- [ ] Do not add Heat Pump or Backup Heat as extra equipment for this example.

Base comparison before motor allowances: heating **5,600 VA**, cooling **6,600 VA**.
These electrical practice inputs do not establish sufficient heating or cooling
capacity for a real 3,000 ft² house.

## 5. Largest motor check

Open the actual/manual motor entry. Choose the existing equipment listed in the
second column before entering each motor. Select the practice-estimate current
basis and mark assumed/practice; confirm it is a motor component already included
in the selected equipment. Save each row. Do NOT add these as new appliances or
new panel circuits. Do NOT also tap Add Practice Motor Examples.

| Check | Existing equipment to select | Motor description | Amps | Volts | Motor VA |
|---|---|---|---:|---:|---:|
| [ ] | Air conditioner | Compressor | 20 | 240 | 4800 |
| [ ] | Air conditioner | Outdoor fan | 5 | 240 | 1200 |
| [ ] | Indoor blower / air handler | Indoor blower motor | 5 | 120 | 600 |
| [ ] | Disposer | Disposer motor | 5 | 120 | 600 |
| [ ] | Dishwasher | Dishwasher motor | 1.1 | 120 | 132 |
| [ ] | Dryer | Dryer motor | 3 | 120 | 360 |
| [ ] | Built-in microwave | Microwave fan motor | 1 | 120 | 120 |

The outdoor unit's two motors total its 6,000 VA input. The other appliance motor
components fit within their already-entered ratings. The range and water heater
are assumed to have no additional motors in this example.

Checkpoint: cooling gets **1,200 VA** extra (25% of the 4,800 VA compressor).
Heating gets **150 VA** extra (25% of the largest 600 VA motor in that mode).
Cooling governs: **6,600 + 1,200 = 7,800 VA**; heating is **5,750 VA**.
Clear any unsaved motor fields if the screen says a motor entry is unfinished.

## 6. Worksheet and results

- [ ] Other calculated demand: **0**; no EV, pool, spa, solar/storage or other loads.
- [ ] Review the completed practice loads and motor entries, then check the
  load/motor review confirmation.

| Category | Expected calculated demand |
|---|---:|
| General lighting + small appliance + laundry | 6675 VA |
| Fixed appliances | 5850 VA |
| Dryer | 5000 VA |
| Cooking | 8000 VA |
| Governing HVAC mode INCLUDING largest-motor allowance | 7800 VA |
| **Total** | **33325 VA** |
| **Current at 240 V** | **138.85 A** |
| **Load-based service rating** | **150 A** |

If HVAC and motor adjustment appear on separate worksheet rows, expect 6,600 VA
HVAC base and 1,200 VA motor adjustment, totaling the same 7,800 VA.
This is the app's load-based rating checkpoint, not completed installation approval.
Service conductor/neutral choices are separate; do not randomly assign line
connections to force a smaller neutral for this test.

## 7. Your panel schedule (not the separate balancing demo)

- [ ] Tap **Start Panel Schedule** at the end of Results.
- [ ] Stay in **My Schedule**. If a previous draft reopens with different loads,
  use Rebuild from Current Loads only if you want to replace that draft.
- [ ] Select **24 spaces** (the list does not currently offer 32 spaces).
- [ ] Edit **General lighting / receptacles group**, total 9,000 VA: select 120 V,
  open Position & Split Options, set Number of Circuits to **6**, then save.
  This makes six invented 1,500 VA general circuits. It is only a test allocation,
  not a complete room-by-room dwelling branch-circuit plan.
- [ ] Keep two small-appliance entries at 1,500 VA each and laundry at 1,500 VA.
- [ ] Set voltages for each equipment circuit using the table below. VA-only
  worksheet inputs intentionally do not guess voltages on import.
- [ ] Leave positions unassigned and locks off, then tap **Auto-Balance**.
- [ ] Breaker ratings may remain unset for this balancing test. Auto-Balance
  does not select branch breakers from load VA; actual equipment protection rules
  and nameplates must determine them separately.

| Circuit(s) | Count | VA per circuit | Voltage |
|---|---:|---:|---:|
| General lighting / receptacles | 6 | 1500 | 120 |
| Small-appliance circuits | 2 | 1500 | 120 |
| Laundry receptacle circuit | 1 | 1500 | 120 |
| Water heater | 1 | 4500 | 240 |
| Dishwasher | 1 | 1200 | 120 |
| Disposer | 1 | 600 | 120 |
| Built-in microwave | 1 | 1500 | 120 |
| Electric dryer | 1 | 5000 | 240 |
| Range | 1 | 12000 | 240 |
| Electric heat | 1 | 5000 | 240 |
| Outdoor air conditioner | 1 | 6000 | 240 |
| Indoor blower | 1 | 600 | 120 |

Expected: **18 circuits**, **23 occupied full-size spaces**, **0 unassigned**,
**49,900 VA connected**, **24,950 VA on each line**, **207.92 A per line**,
and **0 A difference**, with unlocked positions. Slot order can change when edited.

The range and dryer are treated as equal-allocation two-pole loads by this draft;
it does not resolve their internal 120 V components or compute neutral demand.
Both columns alternate L1/L2 by row. The two-pole circuits span two vertical
positions on one side. No motor component or 25% allowance gets a separate slot.

The panel's 49,900 VA is an all-connected-load scenario including BOTH heating
and cooling. The service worksheet's 33,325 VA applies its category demand factors
and governing HVAC scenario. They should NOT match. These panel line currents
are not actual demand currents or a separate main-breaker sizing result.
Since these test inputs use VA, the panel does not invent corresponding watts.

## Verification

The exact inputs above are exercised in `test/dwelling_practice_house_test.dart`:
worksheet subtotal checks, governing mode, service result, full panel placement,
connected total and exact balance. The test passed October 19, 2026.

HVAC background: [Carrier's air-handler overview](https://www.carrier.com/us/en/residential/air-handlers/)
describes indoor airflow and optional electric heat strips. The numerical ratings
in this guide are invented; they are not Carrier equipment specifications.
