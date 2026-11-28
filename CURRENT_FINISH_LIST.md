# Pipe & Wire — Pending

Updated November 26, 2026. Organized like the main menu.

[Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md)

Only unfinished checks, improvements and undecided ideas belong here.
**Check** means verify existing work. **Consider** means decide whether to do it;
it is not automatically required for the first release. Completed work and
Git/Mac/file-transfer logistics live in the two separate lists above.

**Next item you specifically wanted to revisit:** Feet - Inch - Fraction's
display above the keypad, under Calculators below. Closing Box View does not
close this or the other pending decisions.

## Pipe

### Kick 90

- [ ] **Consider later:** combined offset + 90 on one physical stick, including
  bend order, cut length, marks and space for the selected bender.

### Back to Back 90

- [ ] **Check:** both Klein models at 1/2-inch EMT; compare model and Radius/CLR
  readouts, then confirm bottom keypad clearance on the phone.

### Offset and Saddles

- [ ] **Check:** remembered bender/setup and three-bend saddle A/B/C mark order
  on the phone. Preserve the accepted formulas and measurement references.

### Segmented 90 + Radius

- [ ] **Check:** 16-inch radius / 7/8-inch strut example, Show All Marks, repeat
  spacing and first/last shot boundaries. Confirm keypad/tips flow while doing it.


- [ ] **Consider later:** physical notch/centerline and Arc Only feed checks,
  including hook reference measurements. No new hook conversion without validation.

### Rack Builder

- [ ] **Confirm only if needed:** Same Plane / Change Plane rise and drop,
  selected-pipe ticks and the four parallel-arrow directions in expanded Top/Side
  views. Jeremy believes this was already checked; this is Rack Builder behavior,
  not a standalone Kick 90 task. Do not automatically repeat the walkthrough.


- [ ] **Check:** Hub Edit Step Cancel/Save behavior, downstream Review notices
  and material additions/subtractions; completed-90 Show/Hide Measurements.


- [ ] **Consider later:** further branch drawing refinements, multi-stick kicks,
  combined bends on one stick and pull-box sizing. Current accepted visuals stay closed.

### Shared bender questions

- [ ] **Consider:** RMC pre-cut/reference allowances for locknuts versus installed
  hubs, with a clear per-end measurement basis and notice before final cut lengths.


- [ ] **Consider later:** additional machine grip/feed data, hydraulic operation
  and two-shot workflow, plus reviewed bender submissions. Existing named 555/881
  limits are implemented; the broader research is not an unfinished UI task.

Details when needed: [Rack/bender record](RACK_BUILDER_TODO.md),
[segmented audit](SEGMENTED_90_MATH_AUDIT.md).

## Calculators

### Triangle + Shrink / Feet - Inch - Fraction

- [ ] **Consider next:** try the display ABOVE the keypad on Feet - Inch - Fraction
  first. Review the result before deciding whether to apply it to Triangle or
  other small calculators. Keep arithmetic and key behavior unchanged.

### Box Layout

- [ ] **Check:** smaller-phone/larger-text toolbar and row-menu usability.
  Current feature scope and Android physical printing are already accepted.


- [ ] **Consider:** catalog box-size presets with Enter custom and independent
  depth selection; optional confirmation before printing an AUTO-depth preview.

### Pipe + Box Fill — Derating + Voltage Drop

- [ ] **Check:** Length/Load wheel feel and concise readable hints on the phone.
  Wheel/cue implementation is complete; this is the remaining hands-on check.


- [ ] **Check once, then leave Box View alone:** correct endpoint/splice selection,
  retained work, live percentage decrease for a true pass-through, and the compact
  Options menu. Reopen only a concrete defect; no new Box View feature pass planned.


- [ ] **Consider later:** exact device/pigtail gauge entry for mixed-size yoke
  allowances. Current device sizing conservatively uses the largest box wire.


- [ ] **Consider later:** multi-box tracing, automatic new conduit/switch-leg
  creation and terminal-level three-way switch modeling.

### Load Calculator

- [ ] **Check:** saved equipment voltage, linked panel rebuild/reopen and physical
  practice walkthrough where not yet confirmed. Do not restart the completed UI.


- [ ] **Consider later:** optional dwelling/2026 methods, broader equipment-specific
  branch protection, multiple-supply HVAC and printable panel schedules.

### Radius / Arc Finder

No separate unresolved feature request is recorded. Shared phone layout/tips
checks belong in the release walkthrough; no new task is invented here.

Details when needed: [Box Layout](BOX_LAYOUT_PLAN.md),
[Load Calculator](LOAD_CALCULATOR_PLAN.md),
[practice walkthrough](DWELLING_PRACTICE_WALKTHROUGH.md).

## Tools & Reference

### Power Hub Solver

- [ ] **Check:** supported calculations and invalid-input behavior, AC Lab labels
  and units. Resolve the frequency tool's intended operation versus its X/(2πL)
  formula; keep unverified choices unavailable.


- [ ] **Check:** phone navigation/input swapping, Show Work and motor guidance.
  The main workbench UI is already implemented.


- [ ] **Consider later:** broader AC Lab tools and shared formula-engine refactoring.

### Angle Finder & Level / Digital Reference Hub

No separate unfinished feature pass is recorded. Current iPhone sensor,
permission and layout verification is in [Release Work](RELEASE_WORK.md).

Details when needed: [Power Hub](POWER_HUB_PLAN.md).

## Job Board

- [ ] **Check:** current worker assignments, dated-task reopen/calendar behavior,
  long text and dictation on the installed build. Earlier confirmed clipboard,
  scrolling and local recall do not need to be treated as new defects.


- [ ] **Consider later:** Needed/Order and inventory sharing, receive/use/return
  tracking, work packets, shared crews and hosted sync. Existing local/manual
  file exchange is separate; these are product decisions, not beta prerequisites.

Details when needed: [Job Board plan](JOB_BOARD_PLAN.md).
Two-phone exchange and native file opening are in Release Work.

## Code

- [ ] **Check:** phone readability/navigation of revised pages, especially the
  shared dwelling/service topics. Content edits are already implemented.


- [ ] **Check:** the remaining recorded direct 2023 source rechecks and Table C.9
  comparison. Use [Code review details](CODE_CONTENT_TODO.md) for exact references;
  do not repeat the whole content rewrite.

## Miscellaneous — decisions, not release blockers

- [ ] **Consider:** choose/refine the PW logo and check its small-size readability.
  Launcher asset integration, if selected for this release, is in Release Work.


- [ ] **Consider:** review one recording and plan short narrated tool videos;
  decide cursor/tap cues, microphone and editing approach before a full series.


- [ ] **Consider later:** Box Layout tips-renderer consolidation, desktop/web
  versions and the larger Lighting/Underground/Material ideas in [Future](FUTURE.md).

## How to use this list

Choose one tool or decision at a time. When something is finished, move its
summary to Completed. When it is deliberately postponed, keep it marked
Consider later or retain its detail in the linked plan. Do not interpret the
number of ideas here as the number of jobs required before an iPhone test.
