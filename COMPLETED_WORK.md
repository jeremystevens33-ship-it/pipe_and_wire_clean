# Pipe & Wire — Completed

Updated December 7, 2026.

[Pending](CURRENT_FINISH_LIST.md) · [Release Work](RELEASE_WORK.md)

Checked items below describe implemented work or a specifically recorded phone
confirmation. They do not claim every iPhone or physical test is complete.

- [x] **December 7 requested rollback completed in source:** removed the new
  Message Crew/profile-phone additions and backed up their code/test under
  `.dart_tool/rollback_dec7/`. Android launch settings are back to the earlier
  singleTop/empty affinity. Existing PW sharing, filename/instruction refinements
  and accepted calculator/material work remain. Ten import checks pass. Jeremy
  wants no further new work or file-opening experiments now; the Messages
  download/chooser issue is unresolved, not claimed fixed by rollback.

- [x] **December 7 Job Board attachment filenames simplified:** new exports
  use `job-update.pw` / `crew-report.pw` without the visible random suffix.
  Packet IDs and duplicate checks remain intact; native unique cache folders
  continue isolating same-named exports. 10 focused checks pass. Existing
  attachments retain their names. Messages task-return candidate remains pending
  a rebuilt-phone check; Unsupported file preview text is not claimed changed.

- [x] **December 7 Job Board import flow audited:** Crew Reports save to Received
  Reports without mutating the board; nonempty structured changes need explicit
  Apply and confirmation, preserving inventory. Message-only reports have no
  Apply action. Job Updates replace board/inventory and roster after confirmation
  without a second Apply. Three new widget checks cover these paths; seven packet/
  change checks also pass. Import wording now tells users where Apply lives and
  says when no Apply is needed. Physical report-change application remains open;
  seeing existing tasks/roster after saving is not proof they were transferred.
  Two broader task/note UI tests failed finder lookups and are recorded separately.

- [x] **December 7 complete Android → iPhone PW Messages transfer confirmed:**
  Jeremy exported on Android, sent through Messages, tapped the received iPhone
  attachment, used the share arrow and selected Pipe & Wire. He confirmed the
  layout opens correctly and is editable. This accepted flow closes the prior
  Messages-to-app failure. No further opening-flow polish requested. The Mac's
  local native changes still need to be preserved/transferred before merging.

- [x] **December 7 stock estimate offcut reuse implemented:** replaced separate
  full-stick rounding per pipe/stage with best-fit decreasing cut packing by
  conduit size and material. Straight stages freeze that identity in optional
  backward-compatible project metadata; legacy stages infer it by path identity
  where available. Shared branch stages count once and all branch cuts use one
  pool. Cut footage is displayed separately from stock footage; physical joins
  and coupling counts remain independent of stock reuse. Five 12-inch cuts add
  five cut-feet and require no more than one new 10-foot stick. Existing matching
  offcuts may supply all five. This is an estimate, not an optimal cut schedule;
  no saw-kerf or threading allowance is added. 83 focused checks pass, including
  whole-cut fit, mixed size/type separation, frozen and legacy file round trips,
  branch deduplication, riser/panel cuts, edit flows and offset regressions.
  The custom straight keypad label now retains its inch mark. Physical check of
  the revised estimate remains pending.

- [x] **December 7 completed-90 Show/Hide Measurements confirmed:** Jeremy
  toggled measurements off and on; the drawing stayed intact and marks returned
  correctly. This phone check is closed.

- [x] **December 7 Hub edited input retention confirmed:** Jeremy reopened
  Edit Step on the original Kick 90, confirmed the previously saved measurement
  still looked as saved, then canceled out. Together with the earlier Cancel
  and downstream Review checks, this closes the phone Edit Step workflow.

- [x] **December 7 downstream Review resolution confirmed:** Jeremy edited
  the flagged rolling offset, reviewed it through results and saved. The Review
  notice cleared and both bends remained in the Hub. The downstream review
  creation/resolution flow is confirmed on the phone.

- [x] **December 7 downstream Review notice confirmed:** after editing the
  earlier Kick 90 and saving, Jeremy sees Review on the following rolling
  offset. Review resolution was subsequently confirmed above. Separately
  comparing the original Kick's saved edited input was subsequently confirmed
  above.

- [x] **December 7 Hub Edit Step → Cancel confirmed:** Jeremy changed a
  measurement on the first Kick 90, canceled, and confirmed the saved work was
  preserved, including the later rolling offset. Save/downstream-review and
  material-total checks remain separate.

- [x] **December 7 Jeremy's Rack Builder phone checks:** bender model labels
  work as intended. Kick 90 MAX STUB keeps the longest cut at 120 inches after
  changing angles, with the correct pipe order. Next Bend carries the rack
  into a rolling offset; both bends appear in order in the Hub and expanded
  view. Jeremy saved the rack, left Rack Builder, returned and reopened the
  saved file successfully. This confirms that save/reopen path; it does not
  claim a separate field-by-field comparison of the reopened measurements.

- [x] **December 7 rolling Left graduation and offset entry order:** both new
  offset forms highlight Distance to Obstruction first. Jeremy confirmed Left
  for the 70/58 reference case; rolling now subtracts graduation toward pipes
  left of P1 for Left and adds for Right. P1 remains rightmost/top. This
  supersedes the December 6 claim that rolling marks increase in both
  directions. Standard offset formulas and rolling pictures are unchanged.
  205 focused checks pass, including perpendicular spacing for unequal centers
  across angles, mark methods and obstruction layouts, the 70/58 → 69/57 →
  68/56 fixture, selection, card layout and keypad/input order. Jeremy reviewed
  the updated offset behavior on the phone and accepted it December 7.

- [x] **December 6 Motorola → iPhone delivery and Files opening confirmed:**
  Jeremy confirms the received file is `box-layout.pw`. Saving the attachment
  to Files allows almost instantaneous direct opening in Pipe & Wire. Thus
  transport and usable Box Layout import work; direct Messages attachment
  routing remains a separate unfinished convenience fix.

- [x] **December 6 Android Messages PW attachment confirmed by Jeremy:** after
  rebuilding, Messages appeared immediately as a share destination and accepted
  the named Box Layout PW attachment cleanly, with no unsupported-file message.
  This closes the missing Android Messages target/attachment handoff issue.
  Receipt and editable Box Layout opening on the receiving iPhone remain a
  separate check unless Jeremy explicitly confirms them.

- [x] **December 6 rolling-offset follow-up:** fixed an empty image path for
  older/default Up/Down rolling directions with a valid illustrative asset.
  New rolling input completion requires selecting Left/Right before advancing.
  Rolling strut selection now consistently places P1 on the right, matching
  the top/shortest photo pipe in both directions. No mark formulas changed.
  Offset/rolling confirmation advances only to missing required fields; a
  completed form dismisses the keypad and scrolls Continue into view. Full
  Stick selection does the same, and editing one completed field preserves
  other values. The accepted card height and 28px measuring pipe are retained.
  212 focused tests pass, including legacy rolling results, missing-direction
  recovery, normal/tall screens, completed-form edits, and Full Stick toggles.
  These are local fixes awaiting the updated physical-phone check.

- [x] **December 6 offset results spacing and shorter tips:** removed the
  Picture/Selected Pipe caption. Neighboring-pipe guidance stays in Show tips,
  with the obsolete label reference removed. Result actions are pinned directly
  above tips; marks-to-picture, picture-to-actions (at scroll end), and
  actions-to-tips border gaps are 8 pixels. Both offset and rolling-offset cards
  now fill remaining space above the buttons, with a minimum height for smaller
  phones. Photos fit their full aspect ratio inside the card instead of using
  clipping-prone fixed coordinates; the measuring-pipe region is 28 pixels high.
  Expand guidance ends after hold/drag a strut to move it; the brief H/Hub
  guidance remains, with detailed strut controls left to the expanded view.
  Right-end tape view places the shortest reference A/B marks on the top photo
  pipe for both directions; they increase toward the lower pipes. Tests also
  confirm that distances to those same points from the opposite end reverse
  the order (no new tape-end toggle introduced). 180 focused checks pass;
  normal/tall phone captures were reviewed. Awaiting physical-device review.

- [x] **December 6 picker model labels made consistent:** size/type-filtered
  hand-bender rows now display the catalog model for every brand, replacing
  the former Klein Aluminum-only special case. For 3/4 EMT this includes
  Ideal 74-032, Klein Iron 56209 and Klein Aluminum 56207. The selected summary
  keeps its model too. Generic/ambiguous brand lists do not guess a model;
  selection callbacks still use stable brand identities. Picker/custom setup
  and guidance regressions pass. Local change awaits next device rebuild.

- [x] **December 6 selected-bender model numbers restored:** hand-bender model
  numbers were still present in `bender_catalog.dart` (exported through
  `bending_data.dart`), but the shared Current Bender row printed only brand.
  It now shows brand/model plus conduit size/type in Rack Builder and the
  calculators. Catalog identities and calculation data are unchanged. Machine
  names already containing their model do not repeat it; explicit display names
  remain supported. Selected-label and remembered-setup tests pass, including
  Ideal, Greenlee hand, Gardner Big Ben, Milwaukee and both Klein families.

- [x] **December 6 standard parallel-offset shift direction verified:** positive
  graduation from Pipe 1 is correct for both Left and Right. The selector now
  uses Jeremy's forward-looking orientation: Left has P1 at the right/top of
  the photo; Right mirrors this. A "Looking forward" label identifies the view.
  Marks remain attached to the same physical pipe, independent of viewpoint.
  Added independent normal-projection checks
  that confirm unchanged perpendicular spacing through the sloping run at
  10/15/22.5/30/45/60 degrees, both obstruction layouts and all marking methods,
  using unequal pipe centers. Both A/B move together, cuts/reference ends stay
  unchanged, and straight Up/Down offsets have no lateral graduation. Widget
  checks also confirm the forward-view left/right order, first/last photo
  selections, and unchanged A/B/C values on selection. 120 focused checks pass;
  no shift formula change was needed. This is a standard-offset verification,
  not a new physical validation of rolling offsets or mixed-bender setups.

- [x] **December 6 Rack offset selection and keypad:** fixed the last partial
  photograph group (five pipes now show P3–P5 when selecting P4/P5), with
  neighboring-pipe guidance in Show tips. Existing direction reversal remains
  intact. Tests confirm displayed marks come from the selected conduit.
  Offset and rolling entry now follow visible field order and dismiss the
  keypad after Angle for full sticks, or after custom length. Reviewed captures
  at 393×852 with iPhone safe-area insets; 147 focused regressions and the
  Android debug build pass.
  Awaiting rebuilt-phone confirmation; no commit/push performed.

- [x] **December 5 evening iPhone review:** Angle Finder lower frame, AC Lab
  fit, wider Code cards, main-menu transition, equal-height Box result cards and
  expanded Box width recentering/preserved spacing were accepted. Rack kick
  warning/preview is usable with scrolling; Jeremy accepted that compromise.
  Do not reopen those broad visual passes. Reference Hub, Ohm's Law, Box entry
  sizing and standalone Kick caption gap are the specific refinements below.
- [x] **December 5 local follow-up:** Reference Hub border inset at both sides
  and bottom; Ohm diagram leaves more room for its full rounded border/labels
  while keeping the larger selector buttons and compact Show Work. Box entry
  no longer repeats saved spacing in Total, fractional input is fitted on one
  line, and box-width confirmation is explicitly on a second line. Kick's
  measuring-end gap is reduced four points from the previous revision. 65
  focused layout/workflow tests pass; these new refinements await device review.
- [x] **Rack MAX STUB angle changes are automatic:** five Ideal 3/4 EMT Same Plane
  pipes at 2-inch clear gaps, 3-inch kick, 50-inch leg: MAX STUB at 45 degrees,
  then applying 15 degrees, yields the exact reported cuts 95 3/4, 101 5/8,
  107 7/16, 113 5/16, 119 1/8 inches with the old fixed-stub behavior.
  MAX STUB now stays active in the results angle chooser: preview and Apply
  re-maximize the stub for each angle, keeping the longest cut at 120 inches
  and the entered leg unchanged. Manual stub entry switches back to a fixed
  stub. Cancel changes nothing; Apply replaces the current history stage.
  MAX STUB intent is stored with new saved results and restored for editing.
  Validation: 122 focused Rack tests pass; Android debug build succeeds.

- [x] **December 5 cross-phone saved-file transport confirmed:** PDF received on
  iPhone was saved and sent back through Files to Motorola successfully. A saved
  PW sent through iPhone Files also reached Motorola and opened Box Layout with
  one tap. Direct app-to-Messages handoff remains the separate unresolved failure;
  automatic Drive links are not established as necessary by these results.

- [x] **December 5 Box PW direct opening confirmed:** after the Mac Codex build
  succeeded, Jeremy tapped a saved PW file on iPhone and it launched Pipe & Wire
  and opened the new layout, including with the app closed. Android direct tapping
  from Downloads also succeeded. Message attachment delivery is a separate check:
  iPhone Messages-to-Motorola failed and iPhone-to-iPhone remains unconfirmed.

- [x] **Rack kick warnings simplified (December 5):** one problem/action per
  condition replaces repeated pipe-by-pipe sentences and the duplicate generic
  close-to-90 advisory. Short-leg warnings report the shortest remaining length
  once and distinguish the app's 12-inch planning margin from a kick extending
  beyond the cut piece. Stock-length and other known manufacturer failures stay
  visible. Active results and saved review use the concise presentation; detailed
  findings remain in saved data and every-pipe angle eligibility is unchanged.
  Tests reproduce Jeremy's five-pipe Ideal overlap, saved review and outside-pipe
  short-tail cases. Physical review of the new warning text remains pending.

- [x] **December 5 Android review:** Jeremy accepted standalone Kick 90 button,
  wording and graphic spacing changes. Rack Builder's angle chooser and remaining
  leg preview were also positively reviewed; its repeated warnings prompted the
  separate presentation fix above. This does not claim duplicate-history or
  Match Bend phone checks were explicitly confirmed.

- [x] **Kick angle chooser wording/buttons (December 5):** outlined Try another
  angle and green Use angle buttons replace text-only actions, including in Rack
  Builder. Preview labels identify end of 90 to start of kick and leg length
  after kick. The 12-inch note explicitly identifies an app planning margin,
  not a verified manufacturer grip requirement. The overlap warning presents
  input review and the in-place angle button as alternatives. Kick's straight
  result drawing has additional space above the measuring-end caption, with
  allowance for larger text. Angle calculations and eligibility are unchanged.
  Jeremy confirmed the A/Stub, B/Kick and C/Cut result labels on Android.

- [x] **Rack Builder kick angle chooser (December 4):** reuses the compact Kick 90
  chooser and eligibility rules, but calculates each candidate with the selected
  rack layout and checks every conduit. Preview/cancel leave the rack untouched;
  Apply changes the common angle and replaces the current saved bend stage without
  adding another bend. The preview shows the selected pipe's marks and the rack's
  smallest curve gap/remaining tail. Forward layouts can have a clear inside pipe
  but a short outside tail, so inside-only acceptance is insufficient. The two
  Match Bend layouts derive angles from distance and instead explain which input
  to review. Automated checks cover references, reversed direction, box starts,
  all four angle-driven layouts and the actual preview/cancel/apply flow.
  Physical phone review remains pending.

- [x] **Kick 90 clearance angle chooser (December 4):** compact dropdown within
  the fit warning highlights selectable angles and disables failing presets.
  Uses the existing bender/curve/stock checks plus the existing short-tail caution;
  known stub failures cannot be bypassed by angle changes. Preview/cancel do not
  modify results. Apply changes the angle and runs the normal calculation, keeping
  stub/kick height, leg length and bending reference. Candidate marks use the actual
  reference, not always centerline. Snapshot guards avoid stale result/input mixes.
  Ideal 3/4 EMT enables 10/15/22.5 and disables 30/45/60 for the reported example.
  Unknown shoe/grip cautions remain. Small-phone/larger-text and saved-bender checks
  pass; the Change Bender label can wrap at narrow widths instead of overflowing.
  Physical review awaits a device update.

- [x] **Kick 90 result/input guidance (December 4):** Mark A — Stub, Mark B — Kick,
  Mark C — Cut length. Leg length tips specify free end to back of the 90 before
  kicking. Warning guidance points back to Results and offers a direct Review
  measurements action that preserves entered values. An actual curve overlap
  gets a shallower-angle suggestion instead of the redundant generic close-to-90
  advisory. No formulas, bender specifications or automatic geometry changes.
  One-click suggested-angle design is recorded separately in Pending.

- [x] **Main-menu transition stability (December 4):** tool navigation no longer
  starts collapsing sections/resizing the logo while the outgoing menu is visible
  during the iPhone slide. Collapse waits for the incoming route's animation to
  complete; native slide/swipe-back behavior is retained. Menu scaffold backing
  is explicitly black. Tests cover an iOS transition at 390 width and Android
  profiles, holding section/logo geometry steady at transition start. Actual iPhone
  artifact acceptance awaits the next build.

- [x] **December 4 visual/help pass:** Angle Finder's frame now clears the bottom
  safe area, with internal scrolling and fitted display/buttons for short phones.
  Reference Hub's framed content also clears the home indicator. Code index/topic
  cards use 8-pixel side margins. Ohm's Law and AC Lab use a compact two-line Show
  Work action beside the answer instead of a full extra row; Ohm's Law circles
  grow modestly and AC tool buttons use less height. Medium-iPhone initial diagram
  clearance, small/larger-text flows, sensors/orientation and work controls pass.
  Physical iPhone acceptance still awaits the next build; Motor is unchanged.

- [x] **YouTube help actions (December 4):** red YouTube at the lower left,
  opposite OK, across existing bending/calculator/Rack/Reference/Power help menus
  and expanded Box help. Shared per-screen destination map allows future watch
  URLs. Until published videos exist, links open @pipeandwire and explicitly say
  Walkthrough coming soon. The main-menu link remains the overall channel.
  Browser fallback and independent OK dismissal are tested; no channel content
  was created or published.

- [x] **December 4 iPhone visual walkthrough — Jeremy confirmed:** main-menu
  dropdowns and large logo; Kick 90 initial screen/scroll fit; Triangle + Shrink;
  Box Layout and its tips; Feet - Inch - Fraction (display-first retained, expanded
  tips fit); Pipe + Box Fill; Load Calculator; Radius / Arc Finder; Job Board;
  Code's general appearance. Info/help on Triangle fits, and expanded Box help is
  easier to understand. Create / Edit Custom Bender is available in Change Bender.
  These are visual/access confirmations, not blanket calculations or file-transfer
  acceptance. Specific remaining clipping/Power Hub/Code-width work is in Pending.

- [x] **Box results card alignment (December 4):** measurement legend stretches
  to the Total card's height. The two arrow explanations stay on single fitted
  lines with a little more vertical separation. No wording or measurement change.
  Updated iPhone appearance awaits the next build.

- [x] **Portrait restore / expanded Box width (December 4):** Angle Finder no
  longer enables landscape for the whole app when leaving the screen. It restores
  the app's portrait-up/down policy; sensor calculations are unchanged. Expanded
  Box width changes now recenter manually positioned/imported rows by their actual
  outside-edge envelope, preserving spacing, sizes and custom positions relative
  to one another. Automatic rows retain their existing centered behavior. Undo
  restores prior width/positions and PW exports retain the resized layout.
  Angle Finder lifecycle and Box editing regressions pass; physical review awaits
  the next device update. No new commit/push is implied by this entry.

- [x] **Expanded Box add marker / help (December 3):** pending pipes show a filled
  dark circle with an uninterrupted white ring and centered stroke-drawn plus.
  Removed the text background that obscured the ring. Simplified the info menu's
  left-edge/center-spacing and back-of-box depth explanations, quoted button
  names, and clarified size changes/removal through the bottom strip.

- [x] **Box Layout selection/ruler refinement (December 3):** selected conduits
  drag immediately without another hold; empty-space drags still scroll the
  drawing. A visible **Done selecting** hides checkboxes without closing the
  expanded view. The ruler sits on the strut face with downward ticks and small
  numbers without inch marks; crowded numbers yield to pipe-depth labels.
  Group spacing, identities, PW export and one-step Undo remain covered.

- [x] **Simplified centerline (December 3 follow-up):** removed the expanded
  drawing's ruler baseline, ticks and numbers after phone review. Kept only the
  dotted box midpoint with a compact ℄ symbol and Centerline toggle. Reduced the
  selected-group drag threshold; a six-pixel movement is covered by the gesture
  test. Done selecting still keeps the drawing open.

- [x] **Main menu logo and Links (December 2):** moved YouTube, Website and Upload
  into the top-left globe menu. Removed the footer links, cropped empty logo
  padding and reserved a stable logo area while expanded sections scroll. Added
  a subtle dark gold glow behind the sign. Menu tests cover short/tall phones,
  enlarged text, landscape, link fallback and Home return on portrait profiles.
  Upload remains a placeholder; the updated appearance awaits iPhone review.


- [x] **Main menu card/popup polish (December 2):** Links now opens a silver-bordered
  panel with matching gradient buttons and a close X. Pipe and Calculator cards
  have equal heights; “Pipe + Box Fill / Derate + V Drop” stays on one line.
  Moderately sized cards fill the expanded window: Pipe / Calculators open with equal
  top/bottom border gaps and no neighboring heading peeking through. Tools frames
  Calculators above and Job Board below with equal outer gaps. Six profile tests
  cover these frames on 360×800, 390×844 and 430×932, plus short-screen scrolling,
  enlarged text, landscape and link dismissal. The closed border hugs the five
  headings; tall-phone expanded frames are trimmed by up to 28 logical pixels
  to give the logo more room while keeping the accepted alignment. Updated phone
  review pending.

## Pipe

- [x] **PW file-picker cancellation review (December 3):** confirmed Android
  Back / iOS Cancel return null through the shared native picker. Added a brief
  platform-specific exit hint beneath Open .pw file in every PW menu. Regression
  checks cancel before and after Box import, preserve memory/current Rack work,
  and allow retry/share afterward. This uses the phone's native dismissal control;
  it does not add another confirmation screen before browsing.


- [x] **Box Layout Distribute Between (December 3):** exactly two selected endpoint
  conduits open a preview of equal clear gaps or equal centers for the conduits
  physically between them. Endpoint centers, diameters, outside pipes and pipe
  identities stay fixed. Apply stores precise manual centers as one undoable
  action; Cancel and mode previews do not modify the layout. Overlapping or
  adjacent-endpoint arrangements explain why Apply is disabled. Mixed sizes,
  zero clear gap, mode-specific overlap, PW export, Undo and small-phone/larger-text
  previews are covered. All 53 combined checks pass; Android build succeeds.
  Physical phone review remains pending. No commit or push performed.


- [x] **Expanded Box ruler and group selection (December 3):** added a subtle
  support-side imperial ruler and true box-center guide, with adaptive zoom detail
  and a Ruler toggle. Center labels retain 1/32-inch midpoints of odd 1/16 widths.
  Long-press/release or Select reveals the active row's checkboxes. Group dragging
  snaps one anchor while retaining internal spacing and mixed conduit identities;
  existing single-pipe and whole-row dragging remain. One Undo restores the move,
  and manual centers survive PW export. Selection clears on row/count changes or
  Undo; Done selecting exits it. All 44 targeted checks pass, including small-screen toolbar
  fit. Physical phone review remains pending; no commit/push performed.


- [x] **Box / Space loop and shared-file header (December 2):** Box can confirm
  the displayed saved width without retyping. Initial spacing that outgrows an
  existing box advances to Box for correction instead of leaving no next step
  active. Reset highlights only conduit type. Shared PW Box Layout opens with the
  standard Home / Reset / step-back header, so Home uses the main-menu route.
  Regression tests cover saved/replacement widths, fit-warning recovery, first
  completion after revisiting Space, reset highlighting and imported results.


- [x] **Android PW Open with (December 2):** registered PW and generic binary
  file intents, added cold/warm incoming-file delivery to the existing validated
  importer, and tagged exported attachment URIs with the PW MIME type. Separate
  export folders prevent later shares overwriting an earlier mail attachment.
  Four native transport tests and 40 Flutter regression checks pass. Built and
  installed on Jeremy's connected Moto; Android lists Pipe & Wire for both MIME
  types. Cold VIEW and warm SEND fixtures both reached the two-conduit Box Layout
  confirmation without importing or replacing saved work. Jeremy then confirmed
  an actual older Gmail attachment opened the app and imported the Box Layout.
  Fresh email delivery and the updated iPhone build still need acceptance.


- [x] **Box Layout results / Rack handoff (December 2):** removed duplicate Space
  gestures from expanded results tips, clarified To the Rack, and added Done to
  save all rows to MR without clearing. Transferred Rack Builder sessions show
  the carried-over setup and a direct Back to Box Layout control. Spacing edits
  use an inline cancel X instead of an extra row; Expand Box View stays on results
  during spacing edits. Tests cover saving, returning with the layout intact,
  cancellation and unchanged populated-editor width. Both tools' PW exports use
  the same native sharing service and their file round trips pass. Fixed normal
  Box Layout PW/PDF actions incorrectly enabling immersive mode on return;
  expanded-view actions still restore their own full-screen mode. All 42 focused
  Box Layout, Rack sharing and incoming-file checks pass. Actual iPhone
  mail acceptance remains open; Jeremy confirmed that phone still uses Nov 29.


- [x] **Box Layout tips / support popup polish (December 2):** opening preview now
  directs EMT / RMC selection; pipe-size preview directs scrolling the size strip.
  Box-width guidance explains Total as the outside-to-outside conduit span,
  including gaps, and leaving end clearance when choosing the box width.
  Shortened spacing help and kept results gestures on the results page, including
  “Press and hold Space to edit” and Expand Box View. Strut / Offset popup now has
  a silver frame and neutral button borders; selected choices retain red accents.
  Original results legend wording/arrows stay on single fitted lines. All 26 fit,
  spacing and strut tests pass, including small-screen / enlarged-text legend checks.
  Physical iPhone review remains pending.


- [x] **Box Layout spacing workflow (December 2):** the Space editor can confirm
  its displayed saved value without retyping. Added Cancel edit and explicit Clear
  gap / Center-to-center choices during first entry and edits; tap Space again
  switches entry mode. Draft clearing/cancellation preserves saved center pitch.
  Invalid overlapping centers show a recoverable message. Six focused workflow
  tests pass, including fractional pitch, memory recall and zero clear gap; the
  broader Box Layout regression pass also passed. Updated phone check pending.


- [x] **Greenlee catalog recheck (December 2):** home-PC Classic and CX/DX catalog
  suites passed all 44 checks against the recorded manufacturer fixtures. The
  2-inch EMT Classic deduct differs from CX/DX (15 3/8 vs 16 3/8); nominal radius
  and computed gain can match. The 2-inch rigid entries match at 9-inch CLR and
  16 1/8 deduct. Gain is calculated from nominal CLR/OD, not a measured Greenlee
  gain table. No bender values changed in this follow-up.


- [x] **PW native handoff hardening implemented (December 1):** one named iOS
  attachment offers PW and generic-data file representations. Document registration
  uses data/content instead of JSON. Flutter retries concurrent incoming delivery
  and checks on resume. All 23 focused Flutter file/import/share regressions pass.
  Native XCTest coverage is added but has not run; Mac compilation, mail delivery
  and direct file-opening acceptance remain explicitly pending in Release Work.


- [x] **Box Layout help/depth polish (December 1):** added bottom safe-area
  clearance and side margins to the one expandable tips bar, with a short live
  preview. Moved the alternating Space hint there and removed its timer while
  preserving both original measurement legend rows/arrows and input readouts.
  Expanded Box View identifies the selected row, pipe, trade size and depth
  reference/value; the side dimension names its pipe and keeps its label visible
  when panned. Tips explain each bottom mark and mixed-size center depths.
  All 31 layout/editing/file/PDF checks passed, including simulated iPhone insets
  and larger text. Physical iPhone confirmation remains pending.


- [x] **Kick result highlights (December 1):** reused existing per-pipe fit
  findings to highlight Mark B and the added Straight after kick readout: orange
  for the existing under-one-foot caution, red for an off-piece kick curve. The
  photo's B value and saved View Results use the same color; cut length is red
  only if it exceeds stock. Jeremy confirmed increasing leg length cleared his
  warning and accepted keeping calculations and thresholds unchanged. Active and
  saved phone-sized UI checks plus geometry/stock regressions passed; physical
  iPhone confirmation remains pending.


- [x] **Kick warning wording (December 1):** retained the existing short-tail
  check and threshold. Replaced vague "shorten the layout" guidance with increasing
  leg length, shortening the adjoining straight piece to suit, or trying a steeper
  kick angle, followed by checking shoe/roller grip. No Max Stub calculation change.


- [x] **Custom bender access (December 1):** Change Bender now includes Create /
  Edit Custom Bender above the catalog in Rack Builder and all six bending
  screens. Offset uses the existing custom editor and now supports editing saved
  custom benders by long press. Last bender/size recall remains enabled. All 14
  focused recall/access tests passed; iPhone confirmation remains pending.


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
