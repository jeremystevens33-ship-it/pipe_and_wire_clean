# Pipe & Wire — Release Work

Updated November 26, 2026.

[Pending by tool](CURRENT_FINISH_LIST.md) · [Completed](COMPLETED_WORK.md)

This list is logistics and cross-device acceptance. It does not replace the
pending improvements you may still choose before release. No transfer or
publishing action is authorized just by appearing here.

November 26 stopping point: review Pending once more and choose any wanted
pre-transfer changes before scheduling the Git/Mac/iPhone handoff. iPhone checks
are postponed to a later session. Android PW screen-close/file-reopen was
phone-confirmed; cross-phone exchange and actual PDF printing remain separate.

## 1. Git → Mac → iPhone

- [ ] Review the complete working tree and prepare a Git checkpoint. Include
  required untracked source/tests/assets, native files and dependency locks;
  separate generated output/recordings. Preserve unrelated local work.


- [ ] Transfer the reviewed checkpoint to the Mac. Preserve its working
  CocoaPods setup; use BUILD_COMPATIBILITY.md's October 15 migration baseline.


- [ ] Perform a full current iPhone build and install. Hot reload does not
  validate native sharing, sensors or permission changes.

## 2. Current-build device checks

- [ ] Short Android/iPhone walkthrough: key screens, normal/larger text,
  keyboard/safe areas, app name and home links. Record any specific failures.


- [ ] Verify iPhone microphone/speech and Angle Finder/Level permissions/readings.


- [ ] Cold-restart/reopen saved Pipe/Box Fill work, a Rack project, a Load
  Calculator panel and Box Layout memory on current builds.

## 3. PW files, PDF and printing

- [ ] Exchange editable .pw files Android ↔ iPhone for Pipe/Box Fill, Rack
  Builder and Box Layout. Check circuits, splices, shared neutrals and geometry.


- [ ] Exchange Job Board/update/report files on two phones. Check repeat import,
  restore and preservation of worker/material information.


- [ ] Finish external .pw attachment opening and test cold/warm launches.
  In-app Open File exists; Android VIEW routing and iOS document declarations
  are still absent from this checkout.


- [ ] Check actual phone PDF share sheets, preview and printing, especially
  iPhone. Existing Android Box Layout physical printing was already confirmed.

## 4. Website, identity and feedback

- [ ] Bring the existing website/WEB destination and beta feedback route into
  working order; verify YouTube return-to-app. Give UPLOAD a destination or hide it.


- [ ] Decide whether final launcher artwork belongs in this release after the
  logo choice; verify the chosen icon on both phones.

## 5. Invited beta → public release

- [ ] Review outstanding tool decisions and calculation/reference checks;
  identify actual beta blockers and record anything deliberately postponed.


- [ ] Make the final test/build checkpoint; verify app IDs, version/build
  numbers, signing and privacy/store information. pubspec is currently 1.0.0+1.


- [ ] Prepare invited Android/iPhone testing and concise tester instructions.
  Verify current store/account requirements when performing distribution setup.


- [ ] After beta feedback, decide public-release readiness and prepare release
  notes. No store submission, commit or push has been performed by this list edit.
