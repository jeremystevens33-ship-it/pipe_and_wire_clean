# Box Layout — interactive upgrade plan

## November 29 phone fit and PW closeout

- Removed the main screen's vertical page scroll and duplicate Open Layout File
  button. The calculator scales to available space; the conduit strip retains
  sideways scrolling. One expandable tips bar stays seated at the bottom.
- Restored the original successful-layout legend on Jeremy's November 29 review:
  Top row = Box edge ➜ pipe center; Bot row = Box back with the original upward
  arrow to pipe center, plus the original Space hint. Removed the replacement
  "Layout ready" message. Expanded tips remain bounded.
- Box Layout can receive an external-file payload and reuses the existing import
  preview/confirmation. PW remains the main screen's file menu.
- iOS PW document registration, badge resource and cold/warm file handoff are
  prepared. Receiving routes also cover Rack, Pipe/Box Fill and Job Board using
  their existing confirmation flows. Native Xcode/device checks remain open.
- 35 focused Flutter tests passed, including existing strut/row/file workflows,
  small-phone/larger-text fit and external-file confirmation/cancellation.
  Scoped Dart analysis has no errors (existing warnings/style notices remain).
  Logs: `.dart_tool/pw_documents_box_layout_tests.log`,
  `.dart_tool/pw_external_open_analyze.log`; preview: `build/box_fit_qa/main.png`.

Current work lists: [Pending](CURRENT_FINISH_LIST.md) · [Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md). Tool notes below are detail/history; use those three lists for current decisions.

## November 26 evening reconciliation

- [x] Current feature pass accepted; Android physical printing confirmed.
- [x] Rack strut transfer, imported-width guidance and toolbar changes were
  phone-confirmed November 21; November 24 compact/larger-text tests passed.
- [x] Shared PW app-bar menu and common PDF preview/share/print implemented.
- [ ] Current iPhone safe-area/larger-text review, local recall, actual file
  exchange and native print/share acceptance remain unclaimed.
- [ ] Catalog box presets and renderer consolidation stay deferred.

Follow CURRENT_FINISH_LIST.md's November 26 evening release order. Keep the older
implementation proposals below as history; do not reopen the accepted editor.

November 24 short-list review: existing expanded toolbar/row-menu tests pass at
320x568 and at 360x640 with 1.3x text. No production Box Layout changes needed
for this pass. Actual smaller-phone/larger-text acceptance remains separate.

## November 21 — imported width guidance and expanded controls

Jeremy confirmed the imported strut, width guidance with tips open, and improved
expanded toolbar on the phone.

- [x] Apply modest toolbar compaction at narrow landscape widths and shrink
  long toolbar labels to fit their buttons. Keep larger menu text separate
  from toolbar scaling. Preserve horizontal access to measurement controls
  and the pinned Scroll View / Undo / Done actions.
- [ ] Physical smaller-phone/larger-text review remains pending; automated
  checks include 320 × 568 and 360 × 640 with 30% larger text.
  All 85 focused Box Layout/rack checks passed after the responsive changes.

- [x] Use the same five-pixel gap between expanded toolbar controls; remove
  the extra spacer after Row.
- [x] Keep Scroll View visible beside Undo while the measurement, datum and
  print tools scroll horizontally. Fit Width precedes the datum/print controls.
- [x] Enlarge menu text to 18 and menu actions to at least 48 pixels high.
  Hide inapplicable single-row options and pin Cancel below the scrolling choices.
- [x] Open imported layouts at box width with tips expanded. Lead with
  "Enter the box width, then confirm." Missing width is an input step rather
  than a warning; actual fit and spacing warnings remain. Collapse the tips
  after confirming width so completed results retain room for their controls.
- [x] Phone-check these four changes: November 21 confirmation above covers the
  imported strut, width guidance and improved toolbar. Compact/iPhone checks
  remain separate. All 82 focused Box Layout/rack handoff
  checks passed; pipe-size appearance and spacing previews are unchanged.

## November 19 — Rack Builder handoff and expanded toolbar

Strut export and expanded controls implemented November 19. Phone verification
remains pending alongside the broader box-size prompt walkthrough.

- [ ] Walk through Export to Box Layout from Rack Builder and other entry
  points. Confirm that the box-size step clearly prompts the user to enter
  the box dimensions after the transferred conduit layout is loaded.
- [x] Carry Rack Builder support depth into one Box Layout strut. Back-of-box
  centers include this projection plus half the actual conduit OD; the same
  support appears in expanded view and remains editable.
- [x] Change the expanded toolbar's Strut control to offer Strut View, Box View,
  and Strut Setup. Keep the existing Row 1 strut setup available as well.
- [x] Reuse the complete existing strut setup controls and settings from Row 1
  and other Box Layout entry points in the expanded Strut Setup action.
- [x] Reorder the expanded toolbar around measurement entry. Start with Strut,
  box width, depth, spacing, and row controls. Move Fit Width and Scroll View
  toward the right end.

## Next session — after work, November 6

November 6 walkthrough clarification: prefer a preset dropdown at the existing
box-size entry, with **Enter custom** at the bottom, instead of introducing an
extra screen. Keep actual depth selectable and retain the optional pre-print
confirmation idea. Physical printing has been confirmed by Jeremy. This is a
planned follow-up; no selector has been implemented yet.

- [ ] Plan optional manufacturer-based box-size presets near the final results /
  before printing. Keep custom dimensions available; face dimensions and depth
  are independent choices. Discuss the placement before adding a new input step.
- [ ] Consider a short pre-print prompt to confirm actual box dimensions when
  AUTO preview depth is still selected. A drawing preview is not an actual box
  selection, a stock-availability guarantee or an electrical sizing approval.
- [ ] Reference HOFFMAN Spec-00258 and Wiegmann catalog examples researched Nov 5;
  verify the selected product series rather than assuming every size combination.


## November 5 — example sentence on printed sheets

- [x] Replace pipe-count caption with a sentence identifying the conduit marked
  by the measuring guide, its actual left-edge and back-of-box center marks, and
  whether the measurement includes strut/offset. The sentence and guide share
  the same largest-pipe selection, including on enlarged section sheets.
- [x] Keep inch signs off sizes inside circles. Strengthen box/strut contrast.

## November 5 — successful physical print and final visual polish

- [x] Jeremy confirmed a physical print worked.
- [x] Slightly stronger box fill/outline, tighter width-caption gap, and longer
  visible ruler segments between shorter center labels.
- [x] Largest-pipe measuring guide ends as a clean right angle without a cross
  overshoot. Separate right-side STRUT dimension uses support projection;
  left-side dimension continues to show back-of-box to pipe center.
- [x] Rendered the 36-inch / 8-inch-depth example for visual verification;
  seven focused PDF/navigation/rounding checks passed.

## November 5 — printed dimensions and proportions

- [x] Use the actual box width caption, remove Detail X and Row start from print copy.
  Enlarged partial sheets explicitly identify sections; their caption says full box width.
- [x] Preserve equal horizontal/vertical geometry scale in PDF: box depth, pipe OD
  and strut projection share a scale. Largest pipe has crosshair and a left-side
  back-of-box dimension. All lower marks reach the actual back datum.
- [x] Keep pipe sizes readable, without repeated inch signs inside circles.
- [x] Shared auto-preview depth rounds up to even inches (minimum 4, plus 1/2 inch
  past the outermost pipe); user-selected depths remain exact. Preview only,
  not a code minimum or catalog/product selection.
- [ ] Phone/print acceptance of the revised 24-inch example and multi-row sheets.

## November 5 — print/navigation walkthrough fixes

- [x] Explicit X and Done on PDF preview return to expanded layout. Exit controls
  covered by a widget navigation check.
- [x] Open Layout File only on the initial input step; cancel leaves memory/layout
  untouched. Expose Android system navigation before opening the native picker.
- [x] Replace overview-plus-tables with dimensioned row drawings: trade sizes,
  left-edge center marks and back-of-box center marks on the drawing itself.
  Enlarge/split dense rows across Letter landscape sheets. No measurement tables.
- [ ] Phone walkthrough: cancel native Recent files, cancel native print/share,
  Done/X from preview, and review dimensioned PDF on a printer. iPhone still pending.

## November 3 — print and editable sharing follow-up

- [x] Add Print / Share in the expanded toolbar. Preview a landscape Letter PDF,
  then print or share it with the phone's native controls.
- [x] Export the whole measured layout, including off-screen rows. White-page
  overview honors strut visibility; paginated row sheets list trade sizes,
  left-edge centers, back-of-box centers and adjacent C-C marks. Label not to scale.
- [x] Verify PDF generation/invalid geometry and existing Box regression checks.
- [ ] Phone acceptance: preview, physical printer, PDF sent through a messaging app;
  Mac/iPhone build and AirPrint/share checks remain required.
- [x] Versioned box-layout .pw export/import with preview and Open as new layout.
  Print / Share offers PDF or editable .pw; Open Layout File is on the main Box
  Layout screen, including a fresh session. Preserve Job Board packet behavior;
  validate received geometry before importing. Save the current completed layout
  to MR before switching; cancel/bad files leave it unchanged.
- [x] 22 focused sharing, Job Board packet and Box regression checks passed.
- [ ] Real two-phone exchange through a messaging/file app, and iPhone acceptance.
- [ ] Then: Android/iOS file-open routing for .pw attachments (cold/warm app).
- [ ] Later: accompanying website/app-store link for recipients without the app.
  A .pw attachment alone cannot redirect to a download page. No store links yet.

The accepted editor remains complete; these are newly requested sharing features.

## November 2 — current feature pass closed

- [x] Jeremy accepted the current Box Layout scope and asked to move on toward beta.
- [x] Completed feature work and accepted walkthrough refinements are consolidated
  in CURRENT_FINISH_LIST.md. Fourteen focused checks passed, plus final warning-copy check.
- [x] Final fitting policy: sourced Myers reference with Increase spacing; optional
  one-inch clear-gap action; grounding bushings may need more space. No extra fitting
  selector or lug calculation required for this pass.
- [ ] Cross-platform/release smoke testing is part of beta preparation, not more
  Box Layout feature development. Fix new concrete feedback if it arises.

Older dated unchecked phone checks/proposals below are history superseded by the
accepted closeout where applicable. They are not a fresh Box Layout implementation queue.


## November 2 — accepted final fitting-warning scope

- [x] Keep the Eaton Myers reference and existing Increase spacing action. Add the short warning: Grounding bushings may need more space.
- [x] Expanded help mentions that the lug affects grounding-bushing clearance. No new fitting selector, lug inputs, or grounding-bushing calculation in this pass.
- [x] This supersedes the proposed extra fitting-selector/grounding-bushing implementation work below. Keep research as reference only; do not treat it as required work to finish Box Layout.
- [ ] Final phone wording check; current feature pass is complete.

## Earlier November 2 — grounding-bushing comparison research (no calculation change)

- [x] Existing legacy _bushingOD is one diameter per trade size (2:2.97, 3:4.38, 4:5.47 inches), without manufacturer/model or lug turning radius. It cannot validate a grounding lug envelope.
- [x] Appleton/O-Z Gedney manufacturer catalog June 2017, printed pp.349–350, threaded GIB-L / IBC-L families: https://media.eecoonline.com/asset/documents/IDW_DOCUMENT_74f3c403c8e6195bf4280f8623e8abe0e9c5b0e34d0474616fa49c0b80f6fc50 . Columns separately identify A body diameter and C turning radius including lug.
- [x] Example body OD / lug turning radius by wire capacity: 2-inch body 2.81, C=2.00 (#4 lug) or 2.25 (2/0 lug); 3-inch body 4.06, C=2.63/2.81/3.31 (#4/2/0/250 kcmil); 4-inch body 5.19, C=3.13/3.38/3.81 respectively. Dimensions in inches. Product families/lug capacities must remain explicit if used.
- [x] A conservative full rotational envelope has diameter 2C; e.g. 4-inch GIB-400L-4AC => 6.26-inch swept diameter, exceeding Myers pair-spacing reference 5.75. This is an orientation-independent planning envelope, NOT a manufacturer-specified installed center-spacing minimum. Fixed lugs directed away from adjacent fittings may need less space; wire/tool access is separate.
- [ ] Grounding-bushing allowance should use a named family + lug capacity/orientation assumption, not silently inherit the Myers chart or legacy body OD. No app calculation or selection UI changed during research.

## Earlier November 2 — final warning action and back-of-box marker

- [x] Replace ambiguous “under one inch (layout preference)” wording with a suggested-gap message that explicitly allows keeping the layout. Add Increase gap to 1 inch for the affected row/pair, independently of the Myers reference action. Undo restores the previous layout; width/depth checks still apply.
- [x] Exact one-inch correction avoids floating-point round-up to 1 1/16 inch. Same-row action applies equal gaps; cross-row action adjusts the later row start without moving horizontal centers.
- [x] BACK OF BOX caption is larger (14 px vs 11) and uses a separate thicker, drawn white arrow instead of a small text glyph.
- [ ] Final phone acceptance of the marker and both distinct warning actions. No further feature expansion planned in this pass.

## Earlier November 2 — sourced Myers chart through 4 inches

- [x] Add all 55 size-pair center spacings for 1/2 through 4-inch trade sizes, in exact 32nds, from Eaton Commercial Products Catalog p.56 (PDF page 7). Source URL lives beside table in the main Dart file.
- [x] Replace unsourced max-hub/bushing-envelope screening with named Myers reference warnings for RMC rows. EMT is not treated as a Myers installation. Ordinary lockrings/grounding bushings are not claimed to require or be validated by this chart. Chart already includes approximately 1/8-inch locknut clearance; do not add it twice.
- [x] Increase spacing applies the reference: same-row gaps use actual pipe OD and round up to 1/16; cross-row conflicts move the later row outward while retaining X centers. Undo restores geometry. Other width/depth/overlap warnings remain active after changes.
- [x] Manufacturer examples: 4/4 = 5 3/4-inch centers, actual rigid OD 4 1/2 gives 1 1/4-inch pipe gap; 3/3 = 4 1/2-inch centers; 2 and 3/4 = 2 19/32-inch centers. A 1-inch gap between 1/2-inch rigid exceeds the chart allowance.
- [x] Thirteen checks pass for chart symmetry/known examples, same-row adjustment and Undo, cross-row movement preserving centers, and the existing editor. Analyzer has no errors; existing style/unused findings remain.
- [ ] Phone acceptance: tight 4-inch RMC pair > Myers reference > Increase spacing > Undo. Check cross-row action and any resulting physical box-depth warnings.

## Earlier November 2 — strut-hidden surface and fitting-reference audit

- [x] Struts-hidden drawing uses a lighter metallic-gray diagonal gradient; pipe circles and measurement text retain dark backing for contrast. Geometry is unchanged.
- [x] Audit: current _fittingAdvisory takes max(_hubOD, _bushingOD) plus 1/8-inch between circular envelopes, checking same- and cross-row pairs. Existing maps have no product-specific source attribution; they are not NEC clearance requirements.
- [x] Found authoritative Eaton Myers catalog, printed page 56 / PDF page 7: https://www.eaton.com/content/dam/eaton/products/conduit-cable-and-wire-management/crouse-hinds/catalog-pages/crouse-hinds-myers-hubs-catalog-page.pdf . Includes size-pair C-C chart allowing approximately 1/8-inch locking-nut clearance. Example 3-inch / 3-inch = 4 1/2-inch centers. Existing hub OD table's 5-inch entry plus margin is not equivalent to this reference.
- [ ] Proposed next clearance pass: replace unsourced generic envelopes with a named, verified fitting family/size-pair reference; show a specific required C-C value and Increase spacing action. Keep reference allowance distinct from a guarantee for unknown installed fittings, grounding lugs and tool access. Do not silently label Myers checks as applying to every fitting.
- [ ] Existing fitting warning/rules remain unchanged in this visual pass; one-inch layout preference remains separate.

## Earlier November 2 — guide polish, live row drag and Strut view toggle

- [x] Shorten expanded help into practical Measure/Edit/Rows/View/Save/Warnings sections. Hold-and-drag follows pipe-size selection; remove manual center formula and repeated explanations.
- [x] Match centers to previous row appears before row navigation/removal. Move individual Row 1/2 choices under Switch row; direct strut taps still select rows. Matching needs equal pipe counts and supports different conduit sizes.
- [x] Hold a visible strut and drag vertically: Row start and pipe depths update live at 1/16 inch, clamped at zero. Horizontal centers and other rows stay fixed; drag geometry stays stable; one Undo restores the complete move.
- [x] Pin Strut toggle beside Scroll view in the view controls. It hides all support drawing/face lines only; pipe positions, thickness settings and all measurements stay unchanged. Hidden support bands cannot capture taps/drags; Switch row remains available. View choice is stored with memory.
- [x] Twelve focused checks include live row-drag updates before release, unchanged other rows/centers, single Undo, visibility toggle preserving layout/depths, fixed toggle position and small-phone toolbar clearance.
- [ ] Phone acceptance: drag each strut vertically, Undo, then toggle Strut off/on beside Scroll view. Review shorter help and previous-row matching.

## Earlier November 2 — explicit spacing menu

- [x] Toolbar order ends Undo, Done, Info; Info is far right with existing edge clearance.
- [x] One Spacing dropdown: Change gap (shows stored value), Show measurements from left edge, Show center-to-center. Checked display choice; switching display preserves positions. Long-press gap shortcut retained.
- [x] Gap editor re-spaces only the active row, clearing custom/matched center positions; Undo restores those positions. Normal gap-mode size changes preserve actual edge-to-edge gap, including 4-inch to 2-inch changes. Custom/matched centers intentionally stay fixed until a new gap is applied.
- [ ] Phone acceptance: spacing menu > Change gap after resizing, C-C/left-edge display and Done/Info order.

## Earlier November 2 — deep-box scroll bounds and edge clearance

- [x] Pannable canvas includes max(actual box depth, conduit assembly front), plus room for dimensions. Previously the box top could be outside the canvas and unreachable.
- [x] Preserve horizontal scale while allowing vertical pan to the top of 12-inch and 48-inch boxes.
- [x] Inset toolbar ends 12 px, keeping Undo / Info / Done away from the phone edge. Verify controls remain hittable inside bounds on a 320 x 568 logical phone.
- [ ] Phone acceptance: change depth to 12 inches or more, pan to actual box top, then check Done edge clearance in full screen.

## Earlier November 2 — fullscreen and final walkthrough refinements

- [x] Memory confirmation: 18-point white text, green background, larger padding and 10 seconds on screen for turning the phone back.
- [x] Undo pinned immediately before Info, always visible/enabled; empty Undo leaves the layout unchanged. Uniform 5 px toolbar gaps, including Info/Done.
- [x] Row menu order: Add row, Focus selected/show all, Strut/Offset setup, Row start, row selections, Match centers and Remove row. Wall offset removed from menu; saved wall geometry and datum remain compatible.
- [x] Adding rows preserves the current horizontal scale/view rather than auto-shrinking into compact overview. Vertical panning reaches the new row; depth warnings remain.
- [x] Expanded editor requests native Android immersive bars via WindowInsetsControllerCompat and restores prior bar visibility on exit. Done remains the exit; OS edge swipes can temporarily reveal bars. Other platforms fall back to Flutter system UI handling.
- [x] Android debug APK compiled; 12 checks pass for geometry, channels, memory notice size/duration and row scaling. Analyzer has no errors; pre-existing unused/style findings remain.
- [ ] Phone acceptance: fullscreen bars/cutouts, Done restores normal bars, longer MR confirmation, row scale and toolbar spacing.

## Earlier November 2 — preview depth readout

- [x] AUTO PREVIEW and Depth AUTO include the current displayed depth in parentheses, updating with the drawing. This is preview depth, including its visual headroom, not a separate minimum-box-depth recommendation.

## November 2 — consolidated controls and explicit finish

- [x] Strut/Offset prompts describe what to enter, not math the user must perform. Offset: enter offset height, measured from box back; app calculates centers.
- [x] One Spacing button: tap changes upper drawing labels between left-edge marks and adjacent C-C distances (first pipe shows --); hold edits the row clear gap. Readout switching preserves geometry. Removed C-C varies and the separate distance list.
- [x] Row menu groups Strut/Offset, Row start, Wall offset, Focus/show all, matching and row management. Removed separate Strut, Row start, Settings and Focus toolbar controls. Painted row-start caption remains editable.
- [x] Pin Undo next to Fit width / Scroll view. Make selected-pipe Remove a named, red-highlighted button.
- [x] Expanded Done saves the full layout and confirms MR 1. Start New Box waits for memory storage, then clears and confirms how to recall. Save errors leave the current layout intact.
- [x] Twelve checks pass, including upper C-C labels on both rows, unchanged positions on toggle, pinned Undo, and Done > Start New Box > MR retaining complete rows. Analysis has no errors (existing style/unused warnings remain).
- [ ] Phone acceptance: spacing display toggle/hold, Row menu, Remove, Done > Start New Box > MR including multiple rows.
- [x] User accepts 7/8-inch support-label spacing for now; no further painter expansion needed for that item.

## Earlier November 2 — walkthrough cleanup

- [x] Simplify Offset wording: measure from box back; center = row start + offset height + half pipe OD.
- [x] Collapse main/results tips after input confirmation; align their outer border with the results border.
- [x] Selected-pipe trash icon removes that pipe from its row while preserving remaining centers. Undo restores it. Keep at least one pipe per row.
- [x] C-C distances reads actual neighboring center distances for the selected row without changing positions. Separate from equal-center-spacing edits and matching rows.
- [x] Twelve checks pass, including second-row removal, unchanged first row/remaining centers, Undo and a known 5-inch center-distance readout.
- [ ] Phone acceptance: Offset wording, tips width/collapse, selected-pipe removal and C-C distances. Review shallow-strut label crowding during this pass; no dimension-painter changes made here.

## November 1 — discoverable row-start editing

- [x] Add a named Row start value/button beside the expanded Row selector.
  The existing Settings editor remains an alternate path.
- [x] Replace cramped R2 START text with a padded red-outlined Row 2 start caption,
  with deliberate spacing before the fractional value. Give it a separate right-side
  lane from overall depth, and keep its label inside the visible vertical area.
- [x] Tap the painted caption to open the same inches/fractions editor. Paint and
  hit-testing share its label geometry, including after pan/zoom.
- [x] Row start measures from box back to the start/back of the selected support.
  Editing moves that row support and pipes together without changing horizontal
  centers or other rows. Undo restores the previous position.
- [x] Twelve focused checks pass. Extended walkthrough verifies both entry points,
  selected-row-only changes, unchanged horizontal marks, Undo, and outside label
  bounds. Capture row_start_editable.png reviewed; analysis has no errors.
- [ ] Phone check: Row 2 > use Row start button or tap its outlined drawing caption.
  Matching remains in Row menu > Match centers to Row 1; spacing UI options remain
  a separate proposed follow-up.

## Earlier November 1 — dimension endpoints and toolbar access

- [x] Pin Fit width and Scroll view to the left of the expanded toolbar. Settings,
  Undo and the other secondary controls remain available in the scrollable section.
- [x] Pronounced full origin tick, matching the selected datum tick's 22 px span
  and 3 px white stroke, instead of a small lower-half green tick.
- [x] Horizontal rulers are segmented around label bounds and end before the final
  visible number; no unlabeled trailing span toward a hidden later conduit.
- [x] Vertical guides start below the number's backing with a clear gap. Selected
  dimension lines meet exactly at pipe center without extra cross arms; the lower
  segment also leaves a gap around its depth caption.
- [x] Hide the selected circle's trade-size label while measuring it. It returns
  automatically when another pipe is selected.
- [x] Center depth captions in the actual support/offset region. Give AUTO previews
  10% extra physical headroom; keep entered depths and all pipe proportions accurate.
- [x] Twelve focused checks and captures verified. Extra checks cover fixed view
  controls remaining hittable after scrolling secondary controls, label/guide gaps
  and the centered support caption. Existing memory, dragging and row checks remain.
- [ ] Phone check: select a middle 3-inch pipe in a mixed row, compare Fit width
  and Scroll view, inspect the origin bar, endpoint and gaps around both numbers.

## Earlier November 1 — simpler inputs and cleaner measurement guides

- [x] One main Strut button, opening the existing Strut / Offset sheet without
  changing the chosen mode. Pipe is centered with no index/dashes underneath.
- [x] Live input uses a green border/background and larger green figures for
  count, spacing and box width. Box tips explicitly say Expand Box View is on
  the results screen after confirmation.
- [x] Open the width-fitted assembly near the bottom, leaving more space above
  the measurement rail when zooming. Box back label is outside the back edge,
  separate from per-pipe depth figures.
- [x] Remove little upper ticks and redundant zero labels. Guides use consistent
  solid green width; selected vertical guide is white from ruler to datum.
- [x] Only the active row draws measurement rulers/depth labels. Other rows remain
  visible. Put the active ruler above the assembly and keep it reachable while
  panning, instead of drawing inactive rulers through another row's support.
- [x] Adding a row automatically opens a compact Scroll-view overview of actual
  row geometry, excluding unused box depth. Scroll view again returns to working
  scale; Fit width returns to width-only fit. This supersedes preserving width
  mode immediately after Add Row.
- [x] Twelve focused checks pass, including simple labels, green live input,
  outside Box back label, consistent guide colors, active-only measurement indices,
  full circle bounds after row addition, and existing Undo/MR/spacing checks.
  Analyzer has no errors; the same three unused-code warnings remain.
- [ ] Phone walkthrough: eight mixed pipe sizes, enter count/gap/width, confirm
  and expand, pinch, add a second row and switch rows/Scroll view/Fit width.
- [ ] Later: review the rest of the information bars together, as requested.

## Earlier October 31 evening — width fit and active row

- [x] Open expanded view in Fit width, with the active row's first pipe selected
  and its crosshair visible. The pipe-size strip stays closed until a pipe is tapped.
- [x] Fit width sets scale from horizontal box/pipe extents only. Physical depth
  remains accurate but unused box depth no longer shrinks the working layout.
  Additional rows scroll vertically at the same horizontal fit; row selection,
  Add Row and Focus Row preserve the chosen view mode.
- [x] Scroll view keeps a larger working scale. Normal one-row layouts lock vertical
  position during horizontal panning. Multi-row working view locks each gesture to
  its dominant axis, avoiding diagonal drift. Start a wide working view with the
  first active-row pipe visible, rather than opening over empty box width. Pinch
  zoom permits both-axis access on multi-row layouts without changing physical scale.
  Very tall assemblies remain vertically
  reachable instead of being clipped behind a permanent vertical lock.
- [x] Reserve the pipe-size strip's space so opening/closing editing controls does
  not move the drawing. Single-row assemblies are positioned around the view center.
- [x] Tap a strut to choose its row without opening pipe-size editing. The active
  support is lighter silver with a stronger face line; the toolbar shows its row.
  Offset-only rows can be selected in their support region too.
- [x] Raise horizontal rulers clear of the pipes (above the box top when visible).
  Lines run through label centers, behind dark text backing. Larger ticks and
  extension lines point toward pipe tops. Keep cumulative left-edge measurements.
  Deep boxes retain a visible ruler above the working pipe group.
- [x] Box Layout tips start collapsed on a new screen/reset/MR entry. Opening the
  expanded guide remains an explicit top-info action; there is no bottom tips bar.
- [x] Complete MR geometry, support/offset data, active row and datum still restore.
  The expanded editor deliberately reopens in clean Fit width rather than restoring
  old pan/zoom or an open size strip. This supersedes the earlier view-resume policy.
- [x] Twelve focused tests pass, including deep-box scale independence, initial
  selection without controls, no movement when controls open, real horizontal pan
  with vertical lock, strut row selection, and retained MR/Undo/mixed-size coverage.
- [ ] Phone acceptance: hot restart, open a 36-inch-deep layout, inspect the initial
  selected pipe, tap struts between rows, try Fit width / Scroll view and edit sizes.
  Check raised measurement ticks and that horizontal swipes do not drift vertically.

## Earlier October 31 — support choice, spacing and complete memory

- [x] Main page's second control has direct Strut / Offset choices. Tapping either
  opens its settings; choosing strut size still does not add a piece until +.
- [x] Expanded editor uses the swirling top info button and full guide. Remove
  the redundant bottom tips bar; keep contextual collapsible tips on the main page.
- [x] Expanded Spacing: gap / C-C switches the spacing readout without moving pipes.
  Entering a value resets only the selected row to equal clear gaps or equal center
  intervals. Mixed conduit diameters use actual OD. Free/custom centers show varies.
- [x] Tap a pipe, then X beside its number for exact center-from-left-edge entry.
  Other centers stay fixed; sizes/centers reorder together if the pipe passes another.
- [x] Undo reverses geometry edits, including insertion, size, spacing, support/offset,
  row and box-size edits. A full live drag is one Undo. Keep 30 steps while editing;
  reopening through MR starts a fresh Undo stack.
- [x] MR saves up to five complete recent snapshots in on-device SharedPreferences,
  not only session memory. Restore results, rows, mixed struts, offsets, widths/depths,
  custom marks, center-pitch spacing, active row, measurement datum and last view.
  Resume pan/zoom only for the same viewport dimensions; otherwise refit safely.
  Main result measurement mode and collapsed-tip preference also travel with MR.
- [x] Fitting advisory screens the existing approximate hub/bushing envelope table,
  including across rows. This is not manufacturer-specific approval or an NEC minimum;
  check actual fittings and tool access. Do not restore the old fitting selector.
- [x] Eleven focused tests pass: includes display-only spacing switch, mixed-OD gap
  versus C-C geometry, exact center + Undo, a full drag undone in one step, fitting
  advisory beyond a one-inch clear gap, and recovery from serialized storage in a
  fresh screen/cache. Existing dense Fit all/Scroll/Focus and Offset coverage remains.
- [ ] Phone acceptance: use both main support choices; try Gap/C-C with mixed sizes,
  enter a center and Undo, close/relaunch and MR, then inspect the full saved layout.
- [ ] Verify model-specific fitting envelopes before treating fitting clearance as
  a guaranteed product fit. Current warning is deliberately advisory.
- [ ] Deferred by request: moving pipes between rows and a separate export workflow.

## Earlier October 31 — Offset, first-time guidance and view fixes

- [x] Strut / Offset selector in the initial support sheet and expanded editor.
  Offset is the clearance from the row start to the pipe's near outside surface,
  not its center: center from box back = row start + offset height + OD/2.
  First row normally starts at zero. Wall mode adds the separate wall-to-box offset.
- [x] Offset and mixed-strut data are retained independently per row, copied by
  Add Row and restored by complete persistent MR. Switching modes preserves the other values.
- [x] Initial input buttons update a collapsible Show Tips panel with instructions
  for type, support/offset, count, size, gap and box width. Collapsed state persists
  while working. Expanded view now uses only its top info button/full guide
  (the earlier bottom tips strip was removed in the latest pass).
- [x] Remove all decorative strut holes: the drawing shows channel depth profiles
  from above, not the perforated back face. Earlier slot-pattern work is superseded.
- [x] Focus row hides other row drawings/annotations without moving or deleting
  them. Switching Rows selects the row to focus. Fit all shows all rows again.
- [x] Fit all is a repeatable action with a separate Scroll view button. Reset pan
  and zoom to include all pipe extents in the current viewport, even after editing
  or opening/closing controls. Discard outdated queued transform adjustments.
- [x] Scroll view maintains a stable readable work scale. Pan to reach distant
  pipes; editing a tight gap no longer triggers a sudden scale jump. New rows are
  brought into view. Fit all is an overview: dense numeric labels are omitted
  rather than overlapped; select a pipe or use Scroll view / Focus row for marks.
- [x] Nine focused tests pass, including Offset math/mode switching/MR, first-time
  help, focused-row coordinate retention, and complete bounds for a dense 36-inch
  box before/after simulated pan and zoom. Visual captures reviewed. Analysis
  found no errors; unused-code warnings and style notes remain. Phone acceptance
  remains separate.

### Next phone check

- [ ] First-time flow: Show Tips changes with each input button and can be hidden.
- [ ] Offset: try 2 1/2 inches, compare two pipe diameters, and check Strut values
  return when switching back. Verify a nonzero second-row start is added once.
- [ ] Dense box: try 36 x 36 with two rows and different conduit sizes. Fit all
  must show both end pipes immediately; use Scroll view / Focus row for marks.
- [ ] Pan/zoom, then press Fit all repeatedly. Open/close pipe editing and tips
  and refit; no sideways shift or clipped ends should remain.

## Next review — Friday, October 30, 2026

Use the ordered phone walkthrough at the top of CURRENT_FINISH_LIST.md. Current
implementation has six passing focused regressions; physical-device acceptance
is still pending. Prioritize matching row centers, live dragging, blank-space
insertion, mixed strut +/- behavior, support-start explanation and large-box pan.
Also check label/font readability, slot appearance and the white origin tick.
Record actual phone findings, then address those before adding more features.

Still optional: exact individual-center keypad, cross-row pipe movement,
persistent save/export, custom clamp stand-off and advisory-threshold editing.

## October 29, 2026 — proposal from the user's three note images

## Fourth pass — approved expanded-workspace game plan

The initial screen establishes the horizontal grid and first support. The expanded
workspace extends it; bottom is box back/wall side, depth increases upward and
horizontal marks always increase from left to right.

1. [x] Flip drawing depth only. Keep horizontal coordinates and measurements intact.
2. [x] One top control row with Close; remove title, orientation prompt, separate
   row strip and persistent bottom readout. Put row management/settings in compact
   sideways menus. Match red-bordered app controls; retain green measurements/blue faces.
3. [x] Store individual strut pieces per row, including mixed 1 5/8 + 7/8 stacks.
   Both editors select a highlighted size without changing the stack. Plus adds
   that size; minus removes its last matching piece only, preserving other sizes.
   The count shows the highlighted size quantity; total shows combined projection.
   Minus is disabled when the selected size is absent. Session MR copies the stack.
4. [x] Show all conduit trade sizes as fractions inside circles, with every
   left-edge center mark visible in overview. Individual crosshair is optional.
5. [x] Tap a pipe to reveal the trade-size strip. Changes recenter the selected row
   at its entered clear gap and immediately update measurements/warnings. Tap blank
   space or close the strip to return to overview. Long-press reorder still works.
6. [x] Rows > Add row copies the selected pipes and its independent strut stack.
   Default support start is beyond the frontmost existing row plus 1 inch; adjust
   that absolute box-back distance under Settings. Keep physical box depth fixed
   and warn on overflow. Edit the second row's Strut control independently.
7. [x] Start at roughly two-row scale, with every row retained on a continuous
   canvas. Drag through rows; arrows jump between groups. Fit all toggles the
   full layout overview. Zoom/pan remains available.
8. [x] Focused regression tests and visual review: bottom-up geometry, both mixed
   stack editors, optional selection, pipe-size edits, width/depth/overlap warnings,
   row paging, reorder and complete MR restoration. No extra feature Dart files.
9. [ ] Phone walkthrough: check legibility of both rows and all center marks,
   mixed stack entry/removal, changing copied sizes, actual box depth warning,
   row arrows/Fit all, pinch/pan, close/reopen and session MR.

## Live editing, matching centers and channel appearance

- [x] Representative Unistrut T-slot drawing uses 1 1/8-inch long by 9/16-inch
  wide slots, 2 inches on center (five pitches per 10 inches), scaled in actual
  drawing units. Cut-end phase is illustrative; not every channel uses T slots.
  Source: https://unistrut.biz/content/Resources/Literature/Unistrut-Seismic-Bracing-Components.pdf
- [x] Remove FACE-arrow/R1 margin callouts; retain useful START dimensions in
  neutral colors. Enlarge horizontal/depth labels and use white crosshair/origin
  tick against green selected conduit outlines. Strut face line is neutral.
- [x] Long-press movement updates the conduit and center readout during the drag,
  with a frozen drawing transform to prevent scale jumps. Keep other centers
  fixed, snap to 1/16 inch, check clearances live, sort and save once on release.
- [x] Tap empty space in a row's pipe band to preview a new pipe. Choose its size
  from the bottom strip to insert at that measured center; cancellation adds none.
  Taps outside row bands return to overview.
- [x] Rows > Match centers to previous row copies corresponding center positions
  when pipe counts match, regardless of trade sizes. Later size changes retain
  those custom centers and warnings reflect actual clearances. Matching is an
  explicit copy, not an automatic link to later edits of the source row.
- [x] Six focused regressions cover live updates before pointer release,
  cross-row matching with different sizes, size-change retention and inserting
  a new pipe without moving existing row centers. Visual captures inspected.
- [ ] Phone acceptance: live drag responsiveness, insertion targets, readable
  measurements, white origin tick and matching-center workflow.

## Readability and individual placement pass

- [x] Main result help is short: scroll pipes, expand, left-edge center marks,
  edge-to-edge/MR status and selected-row Rack transfer. Larger 15px help text
  and larger green total/legend text; detailed drawing help stays in expanded view.
- [x] Expanded Show Tips can use full screen height, with larger scrollable text.
  Fraction keypad is taller/wider with larger whole-inch and fraction targets.
- [x] Draw measurement labels with opaque backing over box/support outlines.
  Paint a thicker, wider origin cross tick last so strut-face zero is visible.
- [x] Scroll view maintains useful drawing scale for very wide/deep boxes and
  grows horizontally as well as vertically. Fit all still fits physical extents.
- [x] Add Row asks for the new strut start measured from box back. Suggestion is
  farthest existing pipe edge + 1 inch; confirm/edit with the fraction keypad.
  Strut editor also exposes the selected row's start-distance edit.
- [x] Long press and drag horizontally to set a pipe center, snapped to 1/16 inch.
  Other centers stay fixed. Re-sort display order by actual center, retain custom
  marks in row snapshots/MR, and check actual within-row overlap/gaps/box bounds.
- [x] Gap CUSTOM indicates individual positioning. Size edits preserve custom
  centers. Entering Gap deliberately restores equal gaps and recenters that row.
- [ ] Phone acceptance: readable main green bars, full-height tips, larger keypad,
  origin tick, wide-box pan/zoom, row start confirmation and custom offsets.
- [ ] Later: exact individual-center keypad and moving pipes between rows.
  Live drag feedback is implemented in the latest pass above.

## Continuous scrolling correction

- [x] Keep every row on one real canvas. Its height grows with the complete box
  and conduit extent; the viewport no longer hides rows outside a selected pair.
- [x] Larger scroll view starts near the selected row group. Drag up/down through
  all rows, with pinch zoom retained. Arrows are jump shortcuts, not page filters.
- [x] Fit all shows the complete layout; Scroll view restores the larger canvas.
  Keep the view anchored while canvas dimensions change during editing.
- [x] Regression test drags both ways and verifies the third-row center enters
  the viewport. Visual captures include three-row scroll and Fit all views.
- [ ] Phone check: smooth dragging through three/four rows, changing depth,
  selecting pipes after panning and moving between Fit all and Scroll view.

## Expanded workspace help

- [x] Info icon beside Close opens a compact sideways Show Tips panel, with
  scrollable instructions and Hide tips. No permanent drawing-space cost.
- [x] Covers horizontal/depth references and origin tick, pipe-size edits and
  current spacing behavior, strut +/- selection, row copying/support start,
  row paging/Fit all, zoom/pan, AUTO/physical depth and advisory warnings.

## Reference-toggle correction

- [x] Selected pipe's vertical center guide starts at the active reference,
  including its own row's strut face, and has a short cross tick at that origin.
  The horizontal guide continues to reference the left box edge.


- [x] Always show each conduit depth in overview, below its circle, with BACK /
  FACE / WALL datum labels. Previously only the selected-pipe bracket changed,
  making the reference control appear inactive in overview.
- [x] Strut-face depths use each pipe's own row support face. Horizontal center
  marks and physical positions remain unchanged. Wall depth adds wall-to-box offset.
- [x] Regression checks cover both rows through all references, with no selected
  pipe, plus visual captures of BACK and FACE views.

## Fractional input and measurement polish

- [x] Expanded numeric edits use a compact sideways keypad: inches on the left,
  sixteenth-inch fractions on the right, green readout and Done/Cancel/Clear.
  First entry replaces the previous value; adding a fraction forms mixed inches.
- [x] Selected-pipe size strip is at the bottom and ends at 4 inches. Existing
  larger imported pipes are not discarded; the new size choices stop at 4.
- [x] Horizontal ruler shows a left-edge zero tick and ends at the last conduit
  center instead of running on to the right box edge.
- [x] Rows with a nonzero support start get a blue vertical START measurement
  from box back. Settings labels that datum explicitly. Add-row help explains
  the default 1-inch gap before the next support.
- [ ] Decide/add spacing mode: keep clear gaps and recenter (current), or preserve
  existing center marks as pipe sizes change and warn about changed clear gaps.
  Do not silently change modes. This is separate from custom free-position drag.
- [ ] Phone acceptance: keypad legibility, fraction entry, row START dimension,
  selected pipe-size strip and zoom after physical-depth edits.

## Requested follow-up — individual conduit positioning

- [x] Extend long-press drag beyond the previous reorder-and-snap behavior: move
  an individual conduit to an exact offset, retaining the other conduit positions.
- [x] Allow unequal gaps within one row, such as two 3/4-inch conduits closer
  together at the end. Preserve these custom center positions through row
  switching, close/reopen and session Memory Recall.
- [ ] Update all left-edge center marks and actual adjacent clear gaps live.
  Warn for overlaps, box overflow and the user-preference close-gap threshold;
  a close-gap advisory should not automatically force equal spacing again.
- [ ] Provide exact numeric adjustment and a deliberate Reset to equal spacing
  action. Decide whether depth movement stays constrained to the support face
  or requires an explicit independent-offset mode before allowing vertical drag.

Later additions remain cross-row pipe dragging, persistent layout save/export,
custom stand-off and an adjustable advisory gap. The 1-inch warning remains a
layout preference, not a universal installation clearance rule.

## Third implementation — rows and wall reference

- [x] Expanded drawing shows every row with actual OD-scaled conduits and its
  own support bands. Tap a pipe to select its row; normal view also has row chips.
- [x] Copy row duplicates the selected conduits/type/gap/strut settings. Its
  support starts 1 inch beyond the frontmost existing conduit by default.
  Support start is an editable absolute distance from the box back; rows do
  not silently move when a previous row changes. Remove row retains at least one.
- [x] Per-row settings remain independent. Select a row, close the expanded
  view, and use the normal pipe/type/count controls to change its conduits.
  Hold-and-drag reorder stays within a row; moving pipes between rows is later.
- [x] Separate wall-to-box-back offset, default zero. Reference cycles Box back /
  Strut face / Wall without changing the physical layout. The drawing includes
  a wall datum when offset is nonzero. No clamp stand-off is inferred.
- [x] Explicit physical box depth remains fixed across all rows; AUTO is only
  a drawing preview. Check all rows for width/depth overflow, cross-row circle
  overlaps, support intrusion and gaps below the 1-inch layout preference.
- [x] Memory Recall snapshots retain all rows, support positions, selected row,
  wall offset and physical depth. This is the existing session memory, not a
  new persistent saved-layout feature. Rack Builder transfer uses selected row only.
- [x] Five focused tests cover independent rows, exact OD-based depth, wall
  reference changes, cross-row selection, overlap/depth warnings, deletion,
  memory recall, existing drag/reorder and single-row behavior. Single/multi-row
  visual captures inspected. Analysis has no errors; existing warnings/style remain.
- [ ] Phone acceptance: copy/edit several rows, enter actual box depth and wall
  offset, inspect all three reference choices and verify real field dimensions.
- [ ] Later: transfer pipes between rows, adjustable advisory threshold,
  persistent saved layouts/export and custom clamp stand-off if needed.

## Second implementation — expanded single-row drawing

- [x] Results now include EXPAND BOX VIEW. The full-screen workspace rotates
  inside the portrait-locked app; no system-orientation setting is changed.
- [x] Draw the actual-width box, optional entered front-to-back depth, stacked
  support bands and OD-scaled conduit circles tangent to the support face.
- [x] Tap selects a pipe and shows its center crosshair, left-edge X dimension
  and Box back / Strut face depth. The reference toggle changes the displayed
  origin without moving any conduit.
- [x] Width, gap, physical box depth and strut depth/count edit the same state
  used by the normal results. Depth is included in Memory Recall; close/reopen
  retains changes. Exact numeric entry uses the app keypad in the sideways view.
- [x] AUTO depth is explicitly a preview extent, not a physical box size. Enter
  an actual depth to check overflow; enter zero to return to automatic preview.
  Out-of-bounds circles and the footer warn when the row exceeds that depth.
- [x] Pinch/pan, Fit control, hold-and-drag reorder, and accessible left/right
  reorder controls. Reorder snaps to the entered clear gap and clears imported
  exact marks deliberately; it does not invent freehand hole positions.
- [x] Four focused tests pass, covering the new rotated drawing, tap/drag,
  dimension and reference edits, overflow warning, return-to-results retention,
  existing strut controls and memory. Visual capture inspected. Analysis has no
  errors; existing unused fields and style findings remain.
- [x] New implementation stays inside box_layout_mode.dart, with private drawing
  geometry/painter sections. No additional feature Dart file for this pass.
- [x] Multiple rows, per-row support positions, wall offset and session history
  are covered in the third pass above. Phone acceptance remains pending.

This pass treats each selected strut depth as projection from the box-back
datum. It does not infer the wall-to-box mounting offset or clamp stand-off.
The third pass adds independent rows and an explicit wall-to-box offset.

## First implementation — Strut control

- [x] Replace fitting selector with Strut. Open a compact bottom panel with
  7/8-inch / 1 5/8-inch depth presets, +/minus stack count, total projection and
  Done. Choosing a preset starts one piece if count was zero; zero is allowed.
- [x] Keep the small preview free of strut graphics. Store depth/count through
  the workflow, reset correctly and include them in Memory Recall comparisons.
- [x] Result depth is now explicitly Box back: selected strut projection plus
  half the actual conduit OD. No wall offset or extra clamp offset is assumed.
- [x] Remove active hidden fitting-interference warnings; use an under-1-inch
  clear-gap advisory without treating that threshold as a universal code minimum.
- [x] Three focused model/workflow tests pass: shallow/deep stacks, zero/reset
  count, reopening the control, completed depth results and Memory Recall.
- [x] Expanded result drawing shows the stored strut/support geometry.
  Wall datum/box offset, independent row supports and multiple rows remain later
  work. Do not draw strut into the initial small preview in this first pass.

Profile-depth reference: Unistrut channel selection catalog, P3300 (7/8-inch
height) and P1000 (1 5/8-inch height). Choose the actual profile in use; these
presets do not imply every shallow channel is 7/8 inch.
https://unistrut.biz/content/CatalogPDFs/1-5-8-Channel.pdf

This is a staged design/implementation checklist; the three dated implementation
sections above record current completion. The original proposal below is retained
for context and is not the current completion checklist. Source
review: lib/box_layout_mode.dart. Preserve working Rack Builder transfer and
history behavior while replacing the fitting-driven single-row workflow.

## Direction

An interactive, measured box-top drawing is the main workspace. Conduits have
scaled outside diameters and visibly touch their supporting strut face. Select
a conduit to see its center crosshair and X/Y dimensions. Controls change the
drawing immediately; exact entry remains available through the app keypad.

## Reference points and geometry — first implementation priority

- [ ] Show physical box-top width and front-to-back depth, with a permanent
  labeled back/wall-side edge. Do not confuse drawing-bottom with box-back.
- [ ] Default horizontal dimension: box-left edge to conduit center.
- [ ] Default depth dimension: box-back edge to conduit center. Add a result
  reference choice for Wall / Box back / Strut face without moving the geometry.
- [ ] Store wall-to-box-back offset separately from wall-to-support-face distance.
  They may coincide in some installations, but must not be assumed identical.
- [ ] For a conduit touching the outward support face, with no extra clamp offset:
  wall-to-center = wall-to-support-face + conduit outside diameter / 2.
  Box-back-to-center = wall-to-center - wall-to-box-back offset.
  If a fitting/clamp actually adds stand-off, support an explicit custom offset.
- [ ] Store each row's support-face position. Stacked struts add actual projection;
  independently mounted rows have their own position. Adding a row must not
  silently assume a stack or count only half of the previous conduit.
- [ ] For two same-row pipes: center distance = radius 1 + clear gap + radius 2.
  Keep clear edge gap and center-to-center distance explicitly distinguished.
- [ ] Use one inch-based geometry model and actual conduit OD tables for all
  drawing, center marks, warnings, row transfer and alternate result references.

## Main controls and drawing

- [ ] Replace Hub / Bush / Locknut selector with Strut / Stand-off.
- [ ] Strut control opens Shallow / Deep / Custom actual projection choices.
  Verify profile dimensions against the actual product before committing presets;
  rough fractions in the notes are ideas, not verified catalog dimensions.
- [ ] Put + / minus beside the strut in the drawing or its control. Keep Memory
  Recall / Clear Memory intact; do not overload memory actions with strut actions.
- [ ] Add Row duplicates the current row's setup, then lets the user set the new
  support position. Give rows stable labels and an easy row selector / scroller.
- [ ] Scale conduit circles by OD; keep a larger invisible hit area for small
  pipes. Show contact with the strut accurately, including mixed diameters.
- [ ] Selected conduit gets a bright center crosshair and live dimensions.
  Optional center grid; avoid showing every dimension label at once.
- [ ] Drag to reorder within a row, snapping back to measured positions. Then
  support moving a conduit between rows, preserving size/type and recomputing.
- [ ] Make the clear-gap input larger and show its active value in green, with
  the normal fractional-inch keypad and optional center-to-center readout.
- [ ] A fixed physical box stays fixed as rows are added: enlarge the drawing
  canvas/scroll extent and warn for overflow. Offer explicit Auto-size separately,
  rather than silently making the real box larger to hide an out-of-bounds row.

## Expanded view

- [ ] Expand opens a full-screen drawing rotated 90 degrees inside the portrait-
  locked app, so the user can turn the phone sideways. Rotate drawing and its
  relevant controls together; support correct drag/tap coordinates.
- [ ] Normal and expanded views share the same state, selected conduit and
  datum. Changes persist when returning; do not create a separate layout copy.
- [ ] Provide zoom/pan and fit-to-box, width/depth rulers and a clear Close action.
- [ ] For several rows: overview of the whole box plus focus/scroll to selected
  row. Scrolling the display never changes the physical reference or distances.

## Warnings and results

- [ ] User-requested default warning when actual clear pipe-to-pipe gap is less
  than 1 inch. Label this a layout preference, not an NEC universal minimum or
  a guarantee that fittings/tool access are sufficient. Allow threshold editing.
- [ ] Amber for close spacing; stronger warning for actual overlap or box overflow.
  Offer Increase gap / Move pipe / Adjust box as appropriate.
- [ ] Check actual circle-to-circle clearances across rows as well as within rows.
  Fitting data may be retained internally, but remove the confusing fitting picker
  and claims that removing it makes installation/fitting clearance verified.
- [ ] Selected-pipe result: Row / Pipe, trade size, left-edge center mark, selected
  depth-reference center mark, support/strut total and adjacent clear gap.
- [ ] Keep a complete center-mark list available for layout work; show fractions
  consistently. Update info menu and collapsible Show Tips for the active task.

## Suggested implementation passes

1. [ ] Reference geometry + one visible strut + fitting-selector replacement +
   simple gap warnings, with an accurate scaled single-row drawing.
2. [ ] Full-screen sideways workspace + width/depth marks + direct selection and
   snap/reorder interactions. Compare results in both views.
3. [ ] Multiple rows + per-row support positions + cross-row warnings + transfer/
   history migration. Define single-row Rack Builder transfer behavior explicitly.
4. [ ] Final phone / small-screen / iPhone checks, saved-layout and fraction tests.
5. [ ] Consider reusing the drawing interactions for Lighting Layout later.

## Current implementation findings

- Horizontal layout already uses adjacent OD radii plus user clear gap and centers
  the group inside the entered width.
- Existing depth values are OD / 2 only: no strut projection or wall offset yet.
- Existing warning messages mix fitting interference, <1/4-inch spacing,
  <1/2-inch remaining box clearance and a success requirement of 1 inch total
  remaining clearance. Replace these inconsistent labels/criteria deliberately.
- Existing history stores pipe list, spacing, width, conduit type and fitting;
  extend/migrate it for box depth, rows, support geometry and selected datum.
- Application orientation is portrait-locked; expanded drawing should respect
  that request rather than changing the whole app orientation.

Geometry to settle with the first drawing walkthrough: exact box-back reference,
wall-to-box offset, and whether a new row's strut is stacked or independently
mounted. The drawing should make each choice visible, not hide assumptions.
