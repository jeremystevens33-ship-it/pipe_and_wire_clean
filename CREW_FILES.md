# Pipe & Wire crew files — first version

Current work lists: [Pending](CURRENT_FINISH_LIST.md) · [Completed](COMPLETED_WORK.md) · [Release Work](RELEASE_WORK.md). Tool notes below are detail/history; use those three lists for current decisions.

November 26 reconciliation: local file creation, picker/open and manual sharing
are implemented. Current iPhone build and physical two-device exchange remain
pending. External attachment cold/warm launch routing is still unfinished; in-app
Open File is a separate capability. See CURRENT_FINISH_LIST.md's evening queue.

November 3: Box Layout now uses the same `.pw` extension with a separate
`box_layout` kind and versioned layout payload. Box Layout's Print / Share menu
exports an editable copy; Open Layout File previews/imports it. Crew decoders
continue to accept only report/job_update files, and cannot apply a box layout
as a board update. Opening an attachment directly from another app is still a
separate routing follow-up; for now save the received attachment and choose it
inside Box Layout. Delivery depends on the chosen messaging app's file support.

October 13, 2026. Manual sharing/import, no hosted backend or subscription added.

## Where to start

October 15 entry/navigation: open Choose Name & Role at the top of Job Board
(or your saved name / role button). Foremen have Task List and Workers shortcuts;
Task List contains the Add button. Choosing a foreman name stays on management
tools, while That's Me in Worker mode returns to the person's assignments.
Workers no longer houses the Profile entry. Send Report means changes/message;
Share Job Board means a complete board replacement package, not the same action.

Latest Profile layout: WORKER / FOREMAN choices appear first. Worker view shows
the name chooser and Create/Edit Profile; admin sharing, restore, roster and
received-report sections are hidden there. Foreman view starts with Manage Crew
Roster and includes the report/file tools. The chosen role stays selected when
choosing a name. That's Me returns to the board and opens the active person's
card, where the worker action shortcuts remain available. The green icon marks
the locally selected profile; it does not track attendance or other phones.

Job Board → 4. Workers → PROFILE.

1. If a roster is already present, open CHOOSE YOUR NAME and tap your name or
   THAT'S ME to activate it. Otherwise use CREATE / EDIT PROFILE (name and job).
   Choose Foreman/material manager or Worker as appropriate.
   Names already assigned to tasks automatically join this roster when Profile
   opens. Workers has one prominent full-width PROFILE button. Profile's
   CHOOSE YOUR NAME header has + / − for adding names in one comma-separated
   batch or removing a worker. Added names can exist without any task assignment.
   REMOVE selects one
   person and confirms removal from the roster and task assignments; tasks and
   historical notes/reports remain. Removing the active name clears its local
   profile selection so another name can be chosen.
   THAT'S ME returns to Workers. The active person's card contains SEND UPDATE,
   OPEN FILE, REQUEST MATERIAL and RESTORE shortcuts. File actions open their
   dialogs without displaying the full profile-management form. Request Material
   chooses an unfinished assigned task and uses the existing material picker.
   Restore confirms replacement with the local pre-import backup. Task rows open
   task cards; their checkbox marks complete/reopens, rather than editing a title.
2. The foreman can fill names and optional phone numbers under MANAGE CREW ROSTER.
   Imported Job Updates carry this roster for profile selection. Phone numbers are
   references in this first version, not automatic recipient selection.
3. SEND UPDATE previews queued task status changes, new tasks and material-list
   changes, then creates a named, dated report attachment. Changes made after
   this feature is installed are collected; older history is not reconstructed.
   You can edit the report text or send a manual message when there are no changes.
   After actually sending, choose Mark shared to clear those outgoing entries.
4. SHARE JOB UPDATE (foreman role) creates the consolidated Job Board attachment.
5. Share through a phone app that supports file attachments. Actual recipient
   choice and Send belong to that app. A chooser opening is not delivery.
6. Recipient saves the attachment to Files/Downloads, then chooses OPEN PIPE &
   WIRE FILE here. This first version does not register direct attachment launching.

## File meanings

One-phone first check: send a short Crew Report, save it through the share menu
to Files/Downloads, then import that file on the same phone. Verify the preview,
Received Reports entry, and duplicate-import message. No second person is needed
for that check. Do not use Job Update replacement just to test sharing; reserve
that for an intentional board/backup test. Import identifies the file contents,
so earlier .pipewire attachments remain readable; new exports use .pw.

- `.pw` is UTF-8 JSON with format `pipe-and-wire`, version 1, a unique ID,
  file kind, sender display name, job label, creation time, and payload.
- **Crew Report** saves a message and structured changes under Received Reports.
  APPLY CHANGES previews and applies task statuses, new tasks and material lists.
  The profile job name must match the report. If a task or material list changed
  since the worker's starting copy, the entire apply is refused for manual review.
  Material lists replace their prior lists; quantities are never added twice.
  Inventory takes/returns, existing-task assignment edits and deletions remain
  manual reports in this version. No stock count is changed by a worker report.
- **Job Update** includes tasks, notes, locations, material requests, inventory,
  saved material buttons/options/sizes, and crew roster. Preview identifies sender,
  job and counts. Accepting it REPLACES the current board/stock, never adds copied
  balances together. Pending local updates must be shared/marked shared before
  importing a replacement board; the app blocks replacement while they remain.
- Recipient profile/name and received reports are stored separately and preserved.
- Current board backup is saved before replacement. RESTORE PREVIOUS BOARD restores
  that one backup; this is not a general multi-version backup system.
- Imported file IDs are remembered to prevent ordinary duplicate imports. Files
  are not signed; sender names/foreman role are not authenticated accounts. Only
  import updates you recognize and intend to apply.
- Malformed/unsupported files and files above 1 MB are rejected. Model parsing and
  inventory checks happen before board mutation. Personal crew details accompany
  a Job Update; sharing is explicit and the preview explains its contents.

## Verification and platform work

- Four focused packet tests pass: report round-trip, future/non-format rejection,
  incomplete/oversized rejection, and saved option/size preservation.
- Final Android debug build passed after the import validation/lifecycle
  refinements. Nothing was installed on the phone.
- iOS native source uses the system share sheet/document picker. It needs a full
  Mac build and phone check; Windows cannot compile iOS.
- Full native rebuild is required on both platforms. Hot restart alone does not
  add shareFile/openFile native methods. No phone installation was performed.

## Next phase

Structured inventory takes/returns, stable job/worker membership, targeted individual/group
messaging, attachment launching, and automatic hosted sync remain future work.
Current roster is not an authenticated crew account system. Do not present this
manual file workflow as automatic sync.
