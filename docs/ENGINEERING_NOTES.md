# Engineering Notes

Technical evidence and acceptance checks for [BUGS.md](BUGS.md).
Priorities and sequencing live in [ROADMAP.md](ROADMAP.md), not in release history.

## Release 1.2.0 (2026-12-18)

**Published:** [PhotoBooth Assistant v1.2.0](https://github.com/ldinino/PhotoBoothAttract/releases/tag/v1.2.0),
build 19, source/tag commit `719f4ed` (PR #23).

- **Release verification:** `NOTARY_KEYCHAIN_PROFILE=PhotoBoothAttract bash scripts/build-release.sh`
  built universal `arm64` + `x86_64`, signed the app and all five embedded Sony SDK
  libraries with Developer ID Application (`TW9Z5U2FJ9`) + hardened runtime, received Apple
  notarization acceptance, stapled and validated the ticket, and passed Gatekeeper
  (`source=Notarized Developer ID`). Extracting `PhotoBoothAssistant-v1.2.0.zip` verified
  `codesign --verify --deep --strict`, `stapler validate`, `spctl --assess`, `x86_64 arm64`
  slices on the executable and all five SDK libraries, and bundle metadata (`1.2.0`, build
  `19`, `ldinino.PhotoBoothAttract`, `PhotoBooth Assistant`).
- **Published artifact:** `PhotoBoothAssistant-v1.2.0.zip`, `12,492,671` bytes.
  SHA-256: `b464acc6032757dfa26ccc8f0568928face164355a0dd6e5d2fbde888cd0c5b9`.
  GitHub's latest-release API returns `v1.2.0` and a fresh download matches the verified
  SHA-256. No app installation or updater replacement was performed as a release check.
- **Deferred evidence:** single-display `N10`, physical event-Mac (older Intel) + Guest TV
  hot-unplug/replug, physical 4×6 printing, Cooperative Imaging Edge Desktop reconnect, and
  quarantined-download first launch on Intel and Apple Silicon.

## Recent Recipients Handoff Fix (2026-12-18)

Merged in PR #22 (`3bf1437`); not released. Implemented maintainer-approved Option A after
live macOS 26/27 testing showed `NSSharingService(named: .composeMessage)` does not reliably
invoke `sharingService(_:didShareItems:)`.

- **Key changes:** [MessageManager.swift](../PhotoBoothAttract/MessageManager.swift) now
  records normalized recipients in `openDraft` immediately after source verification,
  attachment/GPS preparation, and `canPerform(withItems:)` succeed and `perform(withItems:)`
  runs (still never on sheet Cancel, invalid number, print/prep failure, unavailable service,
  or **Open Without Number**); removed dead `DraftRequest`/`activeRequests` tracking and its
  obsolete runner `sed` wiring; polished `PhoneNumberSheet` in
  [AssistantView.swift](../PhotoBoothAttract/AssistantView.swift) with a bordered
  `Recent Recipients (N)` menu directly beneath the phone field; updated `N14` in
  [MoreCases.swift](../scripts/core-ui-runner/MoreCases.swift) to exercise `prepareDraft`
  through an injected `DraftService`.
- **Verified independently:** `check-folder-lifecycle.sh`, `check-camera-mode.sh`, Debug
  `xcodebuild`, universal `CoreUIRunner` build + CLI check, isolated runner **19 PASS, 0 FAIL,
  1 SKIP** (`N10` skipped on 3-display Mac13,2, macOS 27.2.1), and disposable-copy
  `RUNNER_MUTANT` negative controls (`recentlimit`, `dismiss`, `cancel`). Post-merge checks
  on `main` (`3bf1437`) passed.
- **Maintainer confirmation (2026-12-18):** Maintainer reported confirming the fix on their
  end.

## UI and Writing Polish — Slice 2 (2026-12-18)

Merged in PR #21 (`d960a7e`); not released. Completed the [WRITING_GUIDE.md](WRITING_GUIDE.md)
polish pass across Settings, Help menu, quit confirmation, Error Log window chrome, and
`UpdateManager` alerts.

- **Key changes:** renamed Settings sections (`Printer`, `Guest TV`), added explicit
  `Manual Printer Name` and `Default Draft Text` labels with bordered `TextEditor`, paired
  controls and captions in `VStack`s to remove extra grouped-Form dividers and sized
  `SettingsView` to `idealHeight: 680` for 13" (`1280×800`) laptops, dropped `"PBA"` and
  `"Sony SDK"` jargon from Settings help/relaunch copy, updated `Check for Updates…` ellipsis
  and `Quit PhotoBooth Assistant?` alert, removed duplicate `Error Log` heading and renamed
  `Export to Desktop`, and separated `Update Check Failed` vs. `Update Failed` alerts with
  plain-English recovery while routing `ditto`/path/exit-code details to `ErrorLog`.
- **Verified independently:** `check-folder-lifecycle.sh`, `CAMERA_MUTANT=gate` negative
  control (2 expected failures) + clean `check-camera-mode.sh`, Debug `xcodebuild`,
  universal `CoreUIRunner` build + CLI check, isolated runner **19 PASS, 0 FAIL, 1 SKIP**
  (`N10` skipped on 3-display Mac13,2, macOS 27.2.1), and visual checks of `SettingsView` and
  `ErrorLogView`. Post-merge checks on `main` (`d960a7e`) passed.
- **Still open:** deferred physical event-Mac / TV / multi-photo Messages qualification pass
  (and older pre-PR #19 hardware checks in [BUGS.md](BUGS.md)).

## UI and Writing Polish — Slice 1 (2026-12-17)

Merged in PR #20 (`09aa6f1`); not released. Aligned the main Assistant workspace, photo
rows, Messages recipient sheet, action/delete alerts, folder picker prompt, Guest TV idle
state, and shared full-screen preview with [WRITING_GUIDE.md](WRITING_GUIDE.md), plus
updated CORE UI runner selectors and added `N15` coverage.

- **Key changes:** removed duplicate in-content window title; hid Cooperative camera status
  chip; separated destructive `Delete All Photos…` from `Select Folder…`/Refresh; stacked
  narrow (`< 580 pt`) header cleanly; renamed `Older 4`/`Newer 4`/`Latest` and
  `Guest TV: Latest`/`Earlier`; made the multi-selection bar conditional (`Open Draft (N)`);
  replaced row emoji, rainbow tints, and `.infinity` stretching with SF Symbols (`printer`,
  `message`), restrained hierarchy, inset `1–4` badges, hairline borders, and a `760 pt`
  row breakpoint keeping filenames readable; updated sheet/alert copy (`Print & Open
  Messages Draft`, `Open Messages Draft`, `Open Draft`, `Open Without Number`, `Recent
  Recipients`, specific failure titles); suppressed hover controls and assistant error prose
  when `PhotoPreviewView` renders on `GuestView` (`isGuestDisplay: true`).
- **Verified independently:** `check-folder-lifecycle.sh`, `check-camera-mode.sh`, Debug
  `xcodebuild`, universal runner build (`arm64` + `x86_64`) + `check-core-ui-runner.sh`,
  isolated runner **19 PASS, 0 FAIL, 1 SKIP** (`N01`–`N09`, `N11`–`N15`, `A01`–`A05`; `N10`
  skipped on 3-display Mac13,2, macOS 27.2.1), all five disposable-copy `RUNNER_MUTANT`
  negative controls (`layout`, `dismiss`, `cancel`, `gridpage`, `preview`), and visual
  inspection of isolated screenshots at `480 pt`, `680 pt`, `780 pt`, and `1024 pt`.
  Post-merge checks on `main` (`09aa6f1`) passed.
- **Still open:** Slice 2 polish (`SettingsView`, menus, `ErrorLog` chrome, `UpdateManager`
  alerts) and the deferred physical event-Mac / TV / multi-photo Messages qualification pass.

## Guest Workflow Feedback (2026-12-17)

Merged in PR #19 (`6122a17`), originally based on `c276a41`; not released.
The [feedback requirements](IMPLEMENTATION_SPEC.md#guest-browsing-and-digital-selection)
extend the default latest-four workflow. Native-camera development is paused.
Local untracked camera probes were preserved.

- [PhotoPresentation.swift](../PhotoBoothAttract/PhotoPresentation.swift) owns historical
  four-photo groups and a fixed preview navigation snapshot. Assistant badges follow the
  displayed group. Arrivals cannot retarget historical pages or previews; disappearing or
  replaced identities are removed.
- The actual app opens a borderless, display-sized laptop preview and shares the same
  selection/image with the guest view. Hover arrows/X, click dismissal and keyboard
  navigation are supported. Verified ImageIO copies are capped at 2560 pixels, decoded
  off main and watermarked. Originals are untouched.
- Multi-selection captures models, newest-first, for one digital-only draft. All source
  digests and attachment copies must succeed before handoff. Existing text, orientation,
  metadata and GPS policies apply to each image. Share preparation is off main.
  A failed draft after a queued Print & Digital action retries without printing again.
  Sheet state and late completions remain request-scoped.
- Recents persist up to 20 normalized, distinct phone numbers locally. Only a tracked
  sharing-service completion records its recipient; cancellation/failure and recipient-free
  drafts do not. Clearing is available in the sheet and Settings. This is not delivery evidence.

**Verified locally:** the real Debug `xcodebuild` passed with the existing project, scheme,
deployment target, signing and SDK embedding. The runner compiled arm64 and x86_64; execution
was native Apple Silicon on Mac13,2, macOS 27.2.1, with three connected displays.
The existing `check-folder-lifecycle.sh` passed all 313 assertions. A final targeted runner
pass returned **15 PASS, 0 FAIL, 0 SKIP**: N03, N04, N06-N09, N11-N14 and A01-A05.
It used synthetic photos, stub print/share sinks for native action tests, and isolated copies
of the built app for real-window tests. Event preferences and the event log were unchanged.

N12 verifies historical/partial groups, arrivals/removals, preview identity and the 2560-pixel
cap; N08 checks preview EXIF orientations 1-8. N13 drives thumbnail, keyboard, click-dismissal
and batch-selection handlers. N14 checks one-draft item shape, stale/missing members, failed
copies, same-name attachments, source preservation, cache capacity/persistence/clearing and
request-specific completion/cancellation callbacks. A05 exercises the actual display-sized
laptop/guest preview, hover arrows/X, batch sheet, recent-number selection and clear control;
it cancels without opening Messages or printing. N04 verifies digital-only retry after a
queued print and a failed draft.

Negative controls were built only from disposable source copies: `gridpage` and `preview`
failed N12; `batchverify` and `recentlimit` failed N14. Production source was never mutated.
The restored final positive pass succeeded. The 40-large-JPEG check measured a 0.035-second
worst main-thread scan stall (0.75-second limit) and 585 MB peak memory; this is not an Intel
event-Mac performance result.

### Feedback Device Checks Still Needed

**Maintainer partial check (2026-12-17):** Maintainer reported manually checking the
feedback items on merged `main`, except multi-item/multiple digital checks which are
deferred until after the upcoming [WRITING_GUIDE.md](WRITING_GUIDE.md) UI/copy polish pass.
Mac model, macOS version, display arrangement, and live Messages send-callback/Intel
details were not specified, so full device qualification remains open until the post-polish
pass.

**Maintainer OS comparison & live Messages test (2026-12-18):** Running a Debug build on
a production machine running macOS 26 vs. the development Mac on macOS 27 confirmed:
- `NSSharingService(named: .composeMessage)` still shows the inline share-sheet compose
  modal on macOS 26, whereas macOS 27 hands attachments directly into Messages.app (Apple
  OS change, not an app change).
- Multi-photo Messages drafts **passed** on both macOS 26 and macOS 27.
- Recent Recipients **failed** on live macOS: numbers were never saved and no recall UI
  appeared because `NSSharingService(named: .composeMessage)` does not reliably invoke
  `sharingService(_:didShareItems:)` back to the app (and `PhoneNumberSheet` hid the menu
  when empty). Maintainer approved Option A: record normalized numbers on successful
  addressed handoff in `openDraft` (never on sheet Cancel, invalid number, print/prep
  failure, or Open Without Number) and make Recent Recipients clear in the recipient sheet.

The local machine is not the older event laptop or event TV. Real Messages handoff/sending
was not authorized or performed; synthetic callbacks do not establish actual service behavior.

1. **Event laptop and TV:** use a disposable folder with at least 12 synthetic photos.
   Browse Older 4/Newer 4/Latest, open an older preview, navigate with keys and hover arrows,
   dismiss by click/X/Escape, and add photos while browsing. Good: both screens show the same
   photo, badges match the TV group, arrivals do not shift earlier selections, and Latest
   resumes live arrivals. Bad: mismatched images/numbers, shifted selection or UI stalls.
   Disconnect/reconnect the TV during preview; the laptop must stay usable and the reconnected
   guest view must show the current selection.
2. **Authorized Messages check:** open addressed and recipient-free drafts with several
   synthetic images. Good: one editable draft, every selected attachment, correct text and
   GPS policy, and no automatic sending. Cancel a request and check that it adds no recent
   number. Separately authorize sending to a test recipient if needed to qualify the actual
   completion callback; check deduplication and clearing afterward. A draft or callback is
   not proof of delivery.
3. **Send back:** Mac model/OS, display arrangement, which numbered checks passed/failed,
   and sanitized screenshots of failures or a runner report. Do not include guest photos,
   real phone numbers, folder paths or raw diagnostic exports.

## Review Baseline

- Date: 2026-10-27. Source: `main` at `1a7089b511994816e5d7011851ef8796887e05d8`.
- Scope: folder ingestion, photo identity, assistant actions, guest grid, printing and Messages handoffs. SDK internals and updater behavior were excluded.
- No application code was changed. A temporary harness compiled the real core Swift sources with a logging stub and synthetic images. Private access was enabled only for the harness.
- Basic newest-first ordering and duplicate-event suppression passed. Seven defect reproductions cover six punchlist entries; CORE-001 has two reproductions.
- The normal Debug build passed. Xcode emitted local CoreDevice/CoreSimulator version warnings, not application-source errors.
- Live FSEvents checks were blocked because the standalone harness did not receive events. This is not evidence that the app's watcher cannot receive events.
- The one-photo guest grid was rendered offscreen. The complete app was not launched for this review.
- Physical printing, Messages attachment consumption or delivery, dual-display placement, SDK transfer and older Intel hardware were not verified.
- Temporary harness source, executable, images and share copies were removed. There is no committed test target or harness from this review.

Source links below refer to the reviewed baseline. Recheck the owning code before implementing a fix.

## CORE-001: Folder Lifecycle

**Owner:** [PhotoManager.swift](../PhotoBoothAttract/PhotoManager.swift#L89),
including the retry path in [processNewFile](../PhotoBoothAttract/PhotoManager.swift#L214).

**Evidence:** The real `setWatchedFolder` path was exercised with two disposable folders.
Photos from the first remained after selecting the second. Separately, a missing image
was scheduled for retry, the folder was switched, and the old image was then completed;
its retry published into the new folder's photo list.

**Acceptance:** Selecting a folder shows only that folder's photos. Pending reads,
retries and publications from an earlier folder lifecycle cannot repopulate the list.
Cover switch, refresh and clear interactions, including completion after a switch.
New arrivals must not retarget an action already in progress.

**Status: closed.** Fixed in PR #1 (`3b315b2`); automated, build and maintainer-reported
live-app checks pass. Older Intel verification remains outstanding at the overall core acceptance gate.

**Fix** (PR #1, merged as `3b315b2`): `FolderLifecycle` in
PhotoManager.swift holds a generation counter and per-URL claims tagged with their generation.
Selection and refresh call `beginLifecycle()`, which stops the watcher, clears photos, resets
busy flags and bumps the generation. Scans, retries, FSEvents callbacks (generation stored per
stream), publications, claim release and refresh/clear completions all check their generation,
so A-B-A and same-folder refresh are covered. A clear also starts a new generation (and restarts
the watcher under it), so reads and retries begun before the clear cannot republish deleted photos.

**Baseline reproduction** (real `PhotoManager` at 48128dd, scratch harness): A->B kept A's photo;
a retry from A published into B; the old cleanup released the claim a refresh had just taken;
clear completion after a switch emptied B (400-file fixture to widen the race).

**Automated:** `bash scripts/check-folder-lifecycle.sh` compiles the real `PhotoManager` and
`PhotoModel` with a logging stub and synthetic images (never the app log or a live folder);
all checks pass (31). Mutants: `release` (URL-only release) fails 2 checks; `current` (staleness
never detected) fails 11; `clear` (clear keeps the old generation) fails 4. The first review pass
missed the clear race; the added checks replay a pre-clear read and a pre-clear pending retry
after the clear completes, using files outside the cleared folder so they survive the delete.

**Build:** the Debug `xcodebuild` command from the brief succeeded. A standalone launch with the
saved folder suppressed stayed up for 6 seconds without stderr output.

**Maintainer manual verification (2026-10-27):** all five requested smoke checks reported passing;
the repository was on merged `main` at `3b315b2`. These are maintainer-reported results, not
automated UI inspection.

1. Folder A-B-A and empty-folder selection show only the selected folder's photos.
2. Live hot-folder arrivals appear without Refresh, newest first, with matching assistant/guest numbers.
3. Switching to B while a photo is being copied into A does not publish A's photo into B.
4. Refresh finishes without duplicates; confirmed clear removes disposable photos without reappearance;
  a subsequent arrival appears normally.
5. Guest-TV display and disconnect/reconnect pass; the assistant remains usable, with no recipient
  entry or settings on the guest display.

**Remaining verification:** Mac model and macOS version were not supplied, so older Intel
performance/compatibility is not established by this report. Printing and Messages were not part
of these checks. The overall core acceptance gate remains open.

**Remaining gap:** closed by CORE-005 below.

## CORE-002: Preview and Action Identity

**Owner:** [PhotoManager.swift](../PhotoBoothAttract/PhotoManager.swift#L244).

**Evidence:** Ingesting a synthetic image, replacing its bytes with a different image,
and processing its URL again retained the original thumbnail. The actions still use
that URL, which now contains different image data. URL-only deduplication hides the change.

**Acceptance:** A replacement cannot leave a selectable stale preview pointing at
different content. Duplicate notifications for unchanged files still produce one row.
Cover same-path replacement and actions opened before replacement or a new arrival.
Do not modify original images to achieve this.

**Status: closed.** Fixed in PR #2 (`f07a25c`); automated, Debug build and current-build
maintainer stale-selection UI checks pass. Output and hardware qualification below remain open
at the overall core acceptance gate.

**Baseline reproduction** (real `PhotoManager`/`PhotoModel` at daf701f, scratch harness): a red
synthetic PNG was ingested, overwritten with a blue one and re-notified. Result: one row, thumbnail
still red, file now blue.

**Design:** `PhotoModel` reads the file once and derives both the thumbnail and a SHA-256 digest
from those bytes, plus a per-manager `sequence`. `PhotoManager.publish` keeps one row per URL:
an older sequence is ignored, a newer read of the same digest only advances the row's sequence (identity kept), and a newer different revision replaces the row. An event
that arrives while its URL is claimed is remembered and the URL is re-read on release (previously
dropped). A replacement that never becomes a complete image removes that URL's row. Actions carry
the selected `PhotoModel`; `perform` reads the source once, checks the digest and hands the same
`Data` to print and share (`PrintManager`/`MessageManager` no longer reopen the URL). The read and
hash run on a background queue; the sinks then run on the main thread with those bytes. A changed or
missing file is rejected with an alert and nothing is printed or sent; the assistant reselects.
The selection is rejected rather than preserved, so no copy of the original needs ownership.

**Automated:** `bash scripts/check-folder-lifecycle.sh` now compiles the real `PhotoManager`,
`PhotoModel`, `PrintManager` and `MessageManager`, with stub print/share sinks. 54 checks pass,
including unchanged duplicates, in-place and atomic replacement, incomplete and never-completing
replacement, a disappearing file, out-of-order publication, red 10 / red 30 / delayed blue 20
(unchanged newer content keeps the watermark), a slow read that leaves the main run loop ticking
and outputs the selected snapshot on the main thread, replacement before the click, after opening
the sheet and during printing, a new arrival and a folder switch during the sheet, with decoded
image colour asserted. Mutants: `url` (URL-only identity) fails 7 checks; `stale` 4; `watermark` 2;
`mainread` (verify on main) 1; `release` 2, `current` 11, `clear` 4.

Independent review repeated the positive suite and the `url`, `stale`, `watermark` and `mainread`
negative controls. All 54 assertions also pass on merged `main` at `f07a25c`, whose tree matches
reviewed head `caf7619`.

**Build:** the actual Debug `xcodebuild` command from the brief succeeded independently on
reviewed head `caf7619`.

**UI (2026-10-27, reviewed head `caf7619`):** the reviewer launched a temporary copy of the
actual Debug app with a unique preferences domain, isolated home and synthetic fixture. The red
preview and three row controls rendered. After opening Digital Only and replacing the source
with blue, Send without number displayed the expected "Photo not sent" stale-selection alert.
AXPress could not dismiss it, so dismissal was not inferred from automation. The maintainer then
clicked OK manually and reported the requested usability check passing. Supplied before/after
screenshots were inspected: the alert closes and exactly one blue-thumbnail row remains.
Only the owned test instance was closed; its isolated defaults, app, home, fixtures and helper
were removed. Original photos and saved event-folder settings were not changed.

**Not verified:** Print only and numbered Send in the UI, the unchanged-success draft, physical
printing, older Intel Macs (including the cost of reading and hashing originals there). The
overall core acceptance gate stays open. Tunable: retries unchanged (5 x 0.5 s) before a
never-completing replacement drops the row.

## CORE-003: Attachment File Collisions

**Owner:** [MessageManager.swift](../PhotoBoothAttract/MessageManager.swift#L60).

**Evidence:** Compressing two different images from separate folders with the same
basename returned the same temporary URL. The second compression changed the bytes at
the first URL. Actual Messages attachment timing was not tested.

**Acceptance:** Each share request owns a distinct attachment file, including requests
for repeated source filenames. Preparing a later draft cannot change an earlier
attachment. Clean up copies only after consumers no longer need them; never delete originals.

**Status: code fix merged in PR #7 (`6e2a68a`); final CORE hardware validation pending.** Each share request
writes into its own `PhotoBoothAttract-messages/<UUID>/` temp directory, used by both the
compressed copy and the unchanged-bytes fallback. Only a directory whose attachment was never
handed off (write failure, Messages service unavailable) is removed. Handed-off files are not
deleted; retention relies on system temp cleanup (retention lifetime unverified).
`scripts/check-folder-lifecycle.sh` covers distinct URLs, unchanged earlier bytes, fallback
isolation, originals untouched and scoped cleanup.

**Independent review (2026-10-28, head `f20bf67`):** shell syntax and diff checks pass;
normal and restored suites each pass 108 checks. `LIFECYCLE_MUTANT=attachment` uses the explicitly
injected `$WORK/attach/tmp` root and fails the expected 6 checks. The Debug build succeeds;
updated main at `6e2a68a` also passes all 108 checks. No app UI, printing or Messages was invoked.

**Safety follow-up:** the original mutant could recursively delete unrelated temp files. The
review blocked merge until its disposable Swift source used the owned attachment root before
mutation. Foundation ignored the initial `TMPDIR` override; effects of earlier unisolated runs
remain unknown. Directory entry counts do not establish that earlier files were unaffected.

**Pending (final CORE hardware pass):** Messages drafts A then B with the same filename keep
their own images on Intel and Apple Silicon, with and without recipient.

## CORE-004: Filesystem Event Coverage

**Owner:** [PhotoManager.swift](../PhotoBoothAttract/PhotoManager.swift#L293).

**Evidence:** The callback filters for creation or modification flags only. There is
no deletion reconciliation, and a rename-only arrival does not trigger ingestion.
Live removal and rename tests were attempted but blocked by standalone event delivery.

**Acceptance:** A completed image moved into the watched folder becomes visible.
Deleted or moved-out files stop being actionable. Repeated events remain idempotent.
Verify actual FSEvents with synthetic files; preserve incomplete-write handling.

**Status: closed.** Fixed in PR #3 (`6fe6bde`); automated, live-watcher, Debug build and
single-display real-window checks pass. Guest-display and older Intel qualification remain open
at the overall core acceptance gate.

**Implementation (PR #3, merged as `6fe6bde`):** the callback now reconciles on
create, modify, rename and remove flags (directories ignored) and decides arrival or departure
from the file's current state. The observation sequence is taken before the filesystem check, so a
late absence result cannot outrank a newer arrival. Removal records a per-path tombstone in `FolderLifecycle`;
reads, retries and queued publications that started before it are rejected, and a removal only
drops rows older than itself, so recreation and replacements survive.

**Automated:** `bash scripts/check-folder-lifecycle.sh` passes 77 assertions (the previous 54 plus
23: flags, delete, rename in/out/within, repeated removal, incomplete arrival, removal during a
pending read, deletion before queued publication, same-path recreation, delayed stale removal,
old-folder callbacks, late absence observation after recreation, action rejection on stub sinks).
Negative controls: `LIFECYCLE_MUTANT=events` (3 FAILED), `tombstone` (3), `wrongremove` (3),
`lateabsence` (2); correct code restored and rerun.

Independent review also replayed the original paused-worker race against the production
reconciliation path: recreate and ingest blue while an absence result is paused, then resume it.
The new row survives; restoring late sequence allocation in a temporary copy reproduces the
failure. Reviewer mutant results were `lateabsence` 2, `tombstone` 3 and `wrongremove` 2;
exact totals around live-watcher cases can vary with timing. All 77 correct-code assertions pass
again on the asset-free reviewed head `9df5df1` and on merged `main` at `6fe6bde`.

**Live FSEvents:** the same harness uses the real watcher on synthetic folders with no manual
ingestion: create, delete, recreate, rename into, out of and within the folder were all observed
automatically.

**Build:** the actual Debug `xcodebuild` command from the brief succeeded independently in a
clean worktree at `9df5df1`, using the existing local SDK. Unrelated icon sources were absent
from both the source tree and built app resources.

**UI:** an isolated copy of the real Debug app used a unique preferences domain and temporary
home with synthetic files. The Assistant window followed create, delete, same-path recreation,
move out, move into and rename within the folder automatically, without Refresh or manual
ingestion. Accessibility checked each row/empty-state transition; screenshots were inspected
for the red source row, deletion empty state and renamed blue row. Application code was unchanged
between this UI check at `c6af1fe` and asset-only scope cleanup at `9df5df1`.

**Not verified:** no guest window was present for this check; guest-display and older Intel
behavior remain unverified. Physical printing and Messages were not exercised. The overall core
acceptance gate stays open.

**Cleanup and scope:** only reviewer-owned app instances were closed; temporary homes, fixtures,
screenshots, helpers, SDK link, worktree and build output were removed. The original SDK and saved
event settings were preserved. The unintended asset commit `527eeb0` was excluded from PR #3's
final tree by follow-up commit `9df5df1`, without rewriting history. The latest replacement PNG
is preserved in separate asset PR #4, merged as `f827989`; the local copy is unchanged and now
tracked on `main`. The obsolete ICNS remains absent. App-icon configuration was not changed.

## CORE-005: Clear-Folder Failure Reporting

**Owner:** [PhotoManager.swift](../PhotoBoothAttract/PhotoManager.swift#L142).

**Evidence:** A disposable folder was made readable but not writable before clearing.
Deletion failed, yet completion returned success with zero deletions and emptied the
photo array while the image remained on disk.

**Acceptance:** Report failed or partial clears accurately and reconcile surviving
files instead of hiding them. Cover empty folders, denied deletions and folder changes
during a clear. Destructive checks must use disposable fixtures, never an event folder.

**Status: fixed in PR #6 (`93e1746`).** Independently reviewed at `00fce93`; automated checks,
Debug build and local real-window alert checks pass. Intel/TV clear qualification remains open.

**Behavior:** `clearWatchedFolder` returns `.failure(.deleteFailed(deleted:failed:first:))` for failed
deletions, with accurate partial/total failure counts. Only deleted or confirmed-absent files lose rows.
Existing survivor rows are retained; missing survivor rows are re-read through `reconcile`. Arrivals
outside the captured list are untouched, and busy state is reset only for the current generation.
Only a confirmed ENOENT counts as gone; access errors stay failures. Empty clears do not reset the list.

**Independent verification (2026-10-28):** `check-folder-lifecycle.sh` passes all 101 assertions at the
reviewed head and again on merged `main`. The Debug build succeeds. Mutants `clearsuccess`, `clearaccess`,
`clearempty` and `clearhide` fail 5, 7, 1 and 1 checks. Separate deterministic probes confirm that access
lost after enumeration reports failure without hiding the survivor, and an arrival queued before
empty-clear completion stays visible. An adjacent queued-removal check also passes with the live watcher.

**Real-window verification:** launched the actual Debug app with a disposable synthetic folder and
temporary home. Native Accessibility drove the confirmation and result alerts for partial failure
(3 deleted, 1 failed), total failure (0 deleted, 1 failed), restored-permission success (1 deleted)
and empty success (0 deleted). The locked photo remained visible and a text file was untouched.
Screenshots of the partial, denied and empty results were inspected. Host preferences were backed up
and restored; only the reviewer-launched app was closed. Temporary probes, fixtures, screenshots and
build output were removed. No printing or Messages action was triggered.

**Limits:** Intel/TV event Mac clear behavior still needs fresh device evidence; the earlier 1.0.16
test ZIP predates PR #6. The harness lost-access check remains timing-based, although the independent
review probe fixes the ordering. Stale-completion busy state has no dedicated mutant. The overall
core acceptance gate remains open.

## CORE-006: Initial Scan Blocks the UI

**Owner:** [PhotoManager.swift](../PhotoBoothAttract/PhotoManager.swift#L262),
called during folder selection and saved-folder restoration.

**Baseline evidence (2026-10-27):** Source inspection showed synchronous enumeration followed by per-file
image-source validation and thumbnail generation on the caller's UI thread. Performance
on the older event Mac was not measured at that review.

**Acceptance:** Folder enumeration and decoding do not block UI interaction. Observable
state updates remain on the main actor. Check a populated synthetic folder, cancellation
or folder switching during load, and responsiveness on the older event Mac.

**Status: closed.** Fixed in PR #5 (`6960a86`); automated checks, Debug and universal Release
builds, and maintainer-reported Intel/guest-display checks pass (2026-10-28).

**Fix (PR #5, merged as `6960a86`):** startup restoration, folder selection and refresh share one
background scan in `PhotoManager`. It prepares one file at a time, stops once its lifecycle is
stale, and ends the busy flag on main only if still current. Clear resets busy because it abandons
a scan. Retries for incomplete files are not awaited by the busy flag.

**Evidence:** `bash scripts/check-folder-lifecycle.sh` passed 90 assertions twice (77 existing, 13
new; one reworded because selection is now busy for its own scan). Delayed enumeration/preparation
proved the main run loop ticks, nothing is prepared on main, and publications occur on main, for
startup, populated selection, empty and unreadable folders, switch, refresh and clear during load.
Mutants `mainscan` (7 failures), `nostop` (3) and `stalebusy` (3) were rejected. The brief's
Debug `xcodebuild` succeeded. A launch with 40 synthetic 5000x3500 JPEGs showed via `sample` the
main thread idle in the run loop while `PhotoModel.init` ran on a worker.

**Maintainer manual verification (2026-10-28):** all six requested checks reported passing on the
event Mac using the local universal Release 1.0.16 (build 16), including the new icon (`c888d6f`).
These are maintainer-reported results, not automated UI inspection or independently observed
device behavior.

**Sanitized hardware:** MacBookPro9,2; 2.5 GHz dual-core Intel Core i5; 16 GB RAM. The macOS 15.7+
minimum was reported passing in check 1; the exact running OS version and build are not yet recorded.

1. Minimum OS check and transfer/unzip into a separate test folder pass.
2. Extended-display launch shows the new icon, assistant window on the Mac and guest grid on the TV.
3. Selecting 40 large synthetic JPEGs (about 5000x3500) stays responsive while resizing and scrolling,
   without freezing or beachballing.
4. Switching from loading folder A to folder B leaves only B's two images and ends the busy state.
5. Refresh plus a fresh JPEG arrival lists it once; guest numbers 1-4 match the assistant.
6. Quit/reopen restores the saved folder responsively and lists all 41 photos without duplicates.

**Limits:** These six checks qualify CORE-006 on this Mac only. Printing, Messages, SDK transfer,
display disconnect/reconnect and separate clear/action edge cases were not tested. The overall
core acceptance gate remains open. Raw hardware/system reports and device identifiers are not committed.

## CORE-007: Print and Digital Failure Handling

**Owner:** [PhotoModel.swift](../PhotoBoothAttract/PhotoModel.swift),
[AssistantView.swift](../PhotoBoothAttract/AssistantView.swift) and
[PrintManager.swift](../PhotoBoothAttract/PrintManager.swift).

**Baseline evidence:** Source inspection showed callers discarding the print result, opening a Messages
draft and closing the sheet regardless of print failure. No printer operation was run.

**Acceptance:** Surface a failed print instead of implying the combined action succeeded.
Preserve Print & Digital, Print only and Digital only as distinct actions. Use simulated
failure for automated checks; a queued job does not establish a physical print.

**Status: code fix merged in PR #9 (`0f8b0b3`); final CORE hardware validation pending.**
`ActionSinks.print` now returns the print result and `PhotoModel.perform` completes with
`PhotoSourceError.printFailed` before any share when it is false. In `PhoneNumberSheet`, both
submit routes ignore repeat submission while pending, dismiss only on success or a source error,
and on print failure keep the sheet, photo and recipient with an assistant-only message for
explicit retry or cancel. Cancel, Escape and interactive dismissal are disabled while pending;
completion dismisses only its own current request. Print only shows an alert and is disabled while pending.

**Staff checks:** `scripts/check-folder-lifecycle.sh` passes 170 checks (162 existing, 8 new):
success ordering, failure with and without recipient, retry with identical bytes, Print only
success/failure, Digital only never printing, and source rejection running no sink. Ignoring the
print result fails 4 of the new checks; restored code passes all. The brief's Debug `xcodebuild`
succeeds. Stub sinks only; no printer, Messages or app window was exercised in that pass.

**Independent review (2026-10-28, head `e61894a`):** shell syntax and diff checks pass;
all 170 regression checks and the actual Debug build pass. A disposable native-sheet harness
compiled the unchanged `AssistantView.swift` with non-I/O test doubles. All 26 checks pass,
including pending Cancel/Escape, duplicate submission, failure retention, retry, source errors,
Digital only and a new request surviving an older success/error completion. Removing only the
request-identity guard in a temporary copy fails 6 checks; the correct source passes all 26 again.
The event app, printer and Messages were not invoked. Permanent native lifecycle automation
remains part of the final CORE UI runner, not a pure UUID-comparison helper.

**Pending (final CORE hardware pass):** with an unavailable printer on Intel/TV and Apple
Silicon, confirm an assistant-only error, no draft and a retained request. After explicit
authorization, check configured-printer 4x6 output and matching addressed/unaddressed drafts;
never press Send. Record per-case PASS/FAIL/SKIP, sanitized model and exact OS.

## CORE-008: Share Image Orientation

**Owner:** [MessageManager.swift](../PhotoBoothAttract/MessageManager.swift#L113).

**Evidence:** A small synthetic JPEG with EXIF orientation 6 was compressed. The output
kept the unrotated pixel dimensions instead of the transformed dimensions. Orientation
was applied only when generating a downscaled thumbnail above 3000 pixels.

**Acceptance:** Shared copies preserve visible orientation below, at and above the
downscaling threshold. Cover rotated and mirrored EXIF orientations. Originals stay unchanged.

**Status: code fix merged in PR #8 (`e602762`); final CORE hardware validation pending.** Every encoded copy comes from
an ImageIO thumbnail with transform, capped at 3000 px and never upscaled; a failed
thumbnail uses the unchanged-bytes fallback. `scripts/check-folder-lifecycle.sh` covers
orientations 1-8 and none at 2400, 3000 and 4000 px longest edge (asymmetric corner-colour
JPEGs, independent expected table, pixel sampling). Staff reported 14 pre-fix failures
(orientations 2-8 at 2400 and 3000).

**Independent review (2026-10-28, head `fba2c26`):** shell syntax and diff checks pass;
normal and restored suites each pass 162 checks, including 54 new share checks.
`LIFECYCLE_MUTANT=orientation` fails exactly 21 behavioral checks. The Debug build succeeds;
updated main at `e602762` also passes all 162 checks. No app UI, printing or Messages was
invoked, and release packaging was not run.

**Pending (final CORE hardware pass):** separately authorized rotated and mirrored Messages
draft checks on Intel and Apple Silicon, through recipient and recipient-free routes.
Decoded-file checks do not establish Messages display behavior; never press Send during validation.

## CORE-009: Partially Filled Guest Grid

**Owner:** [GuestView.swift](../PhotoBoothAttract/GuestView.swift#L62).

**Evidence:** Rendering the real guest view with one synthetic photo into an 800x600
image showed the tile centered, leaving the intended top-left cell location empty.

**Acceptance:** Reserve a stable 2x2 layout for zero through four photos. Photo 1 occupies
the top-left cell, followed by 2 top-right, 3 bottom-left and 4 bottom-right. Verify partial
grids and arrival of a fifth photo; assistant badges must identify the same images.

**Status: code fix merged in PR #10 (`d635b21`); final CORE hardware validation pending.**
`GuestView` now places each of the first four `photoManager.photos` in a fixed
quadrant-sized slot (1 top-left, 2 top-right, 3 bottom-left, 4 bottom-right). Unused slots stay
black; the empty waiting message is unchanged. Ordering is untouched, and the assistant list
numbers the same array by index.

**Staff checks:** A disposable native harness compiled the real `GuestView.swift` and
`PhotoModel.swift` with a stub `PhotoManager`, rendered synthetic solid-colour photos in a hosting
view and sampled each quadrant. 128 checks pass at 800x600 and 1280x720: counts 0-5, arrivals
(a fifth arrival becomes 1 and the oldest drops), removal of newest and middle, and live window
resize to 800x600, 1280x720 and 640x480. The pre-fix view fails the same harness (for example 1
and 3 photos leave quadrant 1 and 3 black); the fixed view passes all 128. Shell syntax checks,
all 170 regression checks and the actual Debug `xcodebuild` pass (macOS 26.7.1 host). The
assistant badge UI was not rendered; its identity relies on the shared array order. The harness
is an isolated view, not a full app launch.

**Independent review (2026-10-28, head `f107f45`):** every shell script passes syntax checking;
diff and local-link checks, all 170 regression checks and the actual Debug build pass. A disposable
native-window harness compiled unchanged `GuestView`, `AssistantView` and `PhotoModel` source with
a stub `PhotoManager`. All 193 checks pass for counts 0-5 at 800x600 and 1280x720, arrivals,
newest/middle removal and live resize through 640x480. Guest pixels are sampled near both sides of
each quadrant against decoded fixture colours; actual assistant badge labels are associated with
filenames by native Accessibility positions. Synthetic guest and assistant screenshots were inspected.
The pre-fix view fails 20 quadrant checks; the correct view and merged main each pass all 193.
No full app launch, printer or Messages was invoked. Permanent native coverage remains part of
the final CORE UI runner; these checks do not qualify physical display placement or older hardware.

**Pending hardware (final CORE batch), record PASS/FAIL/SKIP with sanitized model and exact OS:**
1. On Intel/TV and Apple Silicon, show 0-5 synthetic photos; confirm fixed quadrants, newest-first
   numbering and matching assistant badges.
2. Resize and reconnect the guest display; confirm framing and unchanged single-display fallback.

**2026-10-30 update:** The Intel runner covers both display configurations; the maintainer also
reports repeated live TV plug/unplug working throughout testing and accepts that check as closed
on the tested setup. This does not close unreported resolution-change checks or the Apple Silicon
placement failure. See the [current device evidence](#native-core-ui-runner).

## Verification Conventions

Use the actual Xcode project and [build workflow](../scripts/build-run.sh).
For a build without launching, run from the repository root:

```bash
xcodebuild \
  -project PhotoBoothAttract.xcodeproj \
  -scheme PhotoBoothAttract \
  -configuration Debug \
  -derivedDataPath /tmp/PhotoBoothAttract-build-debug \
  ONLY_ACTIVE_ARCH=YES build
```

Use existing test facilities or lightweight isolated checks; do not assume a test target
exists. For changed high-risk ordering, selection or readiness logic, demonstrate that
regression coverage rejects a deliberately wrong pure implementation, then restore and rerun.
Do not perform negative checks against live printing, Messages or guest files.

Use synthetic images and placeholder recipients. Never commit photos, phone numbers,
bookmarks, personal folder data, diagnostic exports or SDK binaries. Ask before real
printing or sending. Record hardware gaps as unverified, not passing results.

## Native CORE UI Runner

**Status: runner implementation complete; native Intel target runs pass with and without the TV.**
The Apple Silicon N11 placement failure is fixed in PR #18 (`f10ac57`); its single-display pass
is outstanding. The overall device acceptance gate remains open.

**Build (development Mac only):** `bash scripts/build-core-ui-runner.sh` writes `dist/CoreUIRunner/`
(git-ignored): a universal arm64 + x86_64 `CoreUIRunner` linked only against `/System` and `/usr/lib`
(minos 15.7), `run-core-ui.command` and `INSTRUCTIONS.txt`. The runner compiles the unmodified production
`GuestView`, `AssistantView`, `PhotoModel`, `PhotoManager`, `PrintManager`, `MessageManager` and
`AppDelegate` sources into itself. Two test-only edits are applied to the build copy by `sed` (repository
sources are untouched): `ActionSinks.live` becomes a replaceable variable so printing and Messages are
stubbed (a probe aborts the run if the swap fails), and `MessageManager.attachmentURL` is made reachable so
attachments can be inspected without opening a draft. `ErrorLog` is a no-op stub.

**Target use:** copy the folder, put a Release `PhotoBoothAttract.app` in `App/`, run
`run-core-ui.command`, grant Accessibility to Terminal, and repeat with the TV attached and (for the
single-display case) with one display. Nothing is compiled or installed. Return `reports/core-ui-*.txt`.
Exit codes: 0 all automated cases passed, 1 any FAIL, 2 incomplete (any SKIP), 3 could not start.
`--only N03,A02` selects cases, `--dump-ax` prints the accessibility tree, `--self-test` checks the
runner's own failure/timeout/skip reporting and locked-fixture cleanup, `--simulate-no-accessibility`
exercises the missing-permission path.

**Tiers.** NATIVE cases (N01-N11) host the real SwiftUI views in the runner process, read and press the
real controls through the Accessibility API, sample rendered pixels, and use the real filesystem and
FSEvents; they are not a full app launch. APP cases (A01-A04) launch a throwaway copy of the supplied app
(own bundle identifier, ad-hoc re-signed with the system `codesign`, own `HOME` for the log) and observe it
through Accessibility. The supplied bundle is never modified, no print or Messages action is triggered, and
only the launched copy is stopped. A04 compares fingerprints of the operator's real preferences plist and log
before and after. Redirecting `HOME` alone did not redirect preferences (cfprefsd); only the unique bundle
identifier did, while `HOME` redirected the log.

**Cases.** N01 empty state and saved-folder restoration; N02 switch, refresh, arrival, incomplete write,
replacement, disappearance; N03 distinct Print only / Digital only / Print & Digital, stable target while
photos arrive, stale-source refusal, originals hashed; N04 print failure retained/retried/cancelled,
pending Cancel and Escape protection, late completion of request A not dismissing request B; N05 clear
cancel, confirm, empty clear and partial failure (immutable files; flags restored); N06 guest grid counts
0-5 at 800x600 and 1280x720, arrivals, removals, resize, black unused quadrants (pixels); N07 assistant
badge 1-4 to thumbnail pixels versus guest position; N08 attachment isolation and EXIF 1-8 orientation
for attachments and thumbnails; N09 40 generated ~5000x3500 JPEGs, main-thread stall bound (0.75 s) and
peak memory; N10 single-display fallback and N11 dual-display placement using the real `AppDelegate`;
A01 launch/empty/display placement, A02 restoration/arrivals/incomplete write/replacement/disappearance/
refresh, A03 folder switch by relaunch, A04 operator files untouched. Unavailable equipment (one display,
no Accessibility, no app) reports SKIP, never PASS.

**Development-Mac evidence (revision `76d0451` plus this branch):** shell syntax checks and all 170
`check-folder-lifecycle.sh` checks pass; the actual Debug `xcodebuild` succeeds; the runner self-test
passes; with the Debug app all 14 applicable cases pass and N10 skips (three displays attached), exit
code 2. Deliberately wrong builds are rejected: `RUNNER_MUTANT=layout` fails N06, `dismiss` (unconditional
dismissal on late completion) fails N04, `cancel` (Cancel not disabled while pending) fails N04.
`--simulate-no-accessibility` yields SKIP with permission instructions. An interrupted run removed its
fixtures. The artifact ran from a copy with an empty `PATH` (no compiler or package manager). The x86_64
slice ran only under Rosetta here and is not Intel evidence.

**Target-Mac evidence (2026-10-30):** The maintainer supplied reports from MacBookPro9,2,
macOS 15.8.2 (24H232), native x86_64, runner `a1bbb52`, app 1.1 (build 17). With the TV:
14 PASS, 0 FAIL, N10 SKIP (two displays). Without the TV: 14 PASS, 0 FAIL, N11 SKIP (one display).
Independent report inspection confirmed all 15 case IDs passed across the complementary runs;
neither skipped case is counted as a pass in its original run. Worst scan stalls were 0.126 s
and 0.125 s against the 0.75 s bound; peak resident memory was 376 MB in both runs.

**Maintainer live-I/O evidence (2026-10-30):** The maintainer reports good physical prints and
digital copies from real camera photos, both before and after the compressor change, including
the current kit app. This qualifies the target-Mac print/send happy path, not every failure or
Messages edge case. Repeated live TV plug/unplug was reported stable throughout testing; the
maintainer accepts that check as closed on the tested setup. No guest photos or raw reports
are committed with this evidence.

**Current development-Mac result (2026-10-30):** On Apple Silicon Mac13,2, macOS 26.7.1,
runner `a1bbb52` with the current universal Release app: 13 PASS, 1 FAIL, 1 SKIP. N11 reports
the assistant window is not on the primary display and fails again in an isolated N11/A01 run;
A01 actual-app launch/guest placement passes. N10 skips because three displays are attached.
This result does not qualify Apple Silicon placement or single-display fallback.

**Assistant placement fix (2026-10-30, Mac13,2, macOS 26.7.1, three displays incl. portrait and
negative-origin):** Cause: `center()` centers on the window's current screen, and the frame
autosave restored the saved frame after it, so the assistant could land on a non-primary display
(N11 against the original code: assistant at x=-1792 vs primary visible frame 0,67,2560x1343;
refresh did not return it). Fix: `AppDelegate` centers the assistant in `screens[0].visibleFrame`
on setup and every refresh; guest placement and reuse are unchanged. N10/N11 now require the
assistant inside the primary visible frame, N11 also moves it to the secondary and checks that a
refresh returns it, and A01 checks the actual app's assistant frame in Accessibility coordinates.
Result with the fix on the Debug app: N11, A01, A04 PASS, N10 SKIP (three displays); the same
runner against the original code FAILS N11 (A01 still passed there, because an isolated launch
does not by itself reproduce the focus/autosave case). Single-display and Intel placement remain
unverified.

**Pending:** Single-display placement pass (N10) and Intel placement recheck;
the Select Folder open panel; unavailable-printer and remaining real Messages cases in the
linked CORE notes; camera/IED restart and reconnect checks in [BUGS.md](BUGS.md); and
[notarized-download qualification](IMPLEMENTATION_SPEC.md#notarized-distribution).
Live TV plug/unplug on the tested target setup is no longer pending.

## Messages Draft Text

**Status:** Code merged in PR #16 (`b19ce59`); real Messages drafts on Intel and Apple Silicon
remain untested. CORE acceptance remains open. See the
[requirements](IMPLEMENTATION_SPEC.md#messages-draft-text).

**Independent review:** All 182 regression assertions pass. The blank-default mutant was
rejected with three expected failures, and the correct suite passed again, including on merged
main. The arm64 Debug build and eight isolated real-app Settings checks pass; Settings-only
screenshots were inspected. Save, unsaved dismissal, multiline text, blank text and relaunch
persistence were verified. These checks do not establish actual Messages draft behavior or delivery.

**Pending:** On Intel and Apple Silicon, verify editable addressed and recipient-free drafts
contain the configured text and synthetic photo, or photo only when text is blank. Separately
authorize draft checks; never press Send during routine validation.

## Messages Attachment Metadata

**Status:** Code merged in PR #17 (`e502847`); software checks and the inspected real sample's
attribution check pass. Remaining draft-path/GPS qualification on Intel and Apple Silicon,
and recipient-copy retention across the required routes, remain pending. CORE acceptance stays
open. See the [requirements and GPS policy](IMPLEMENTATION_SPEC.md#messages-attachment-metadata).

**Implementation:** In [MessageManager.swift](../PhotoBoothAttract/MessageManager.swift),
`compressedCopy` bakes orientation into downsampled pixels and writes the source's ImageIO
metadata (`CGImageMetadata`) with each encode, so the whole file counts against the 1 MB target.
`outputMetadata` sets stored orientation to 1 and stored dimensions to the output size; the
embedded preview is not carried over. Both draft paths share `attachmentURL`, and `openDraft`
reads the GPS policy once per request.

**Software evidence:** `bash scripts/check-folder-lifecycle.sh` reads production-generated
attachments back with `CGImageSourceCopyPropertiesAtIndex` and `CGImageSourceCopyMetadataAtIndex`:
attribution in TIFF, IPTC and XMP; orientations 1-8 and none at 2000 and 4000 px; resize; preview
removal; missing metadata; a metadata-heavy file; both GPS policies; preference defaults; forced
encode failure and undecodable-source fallbacks; and unchanged source bytes. Mutants that bypass
stripping, let stripping requests fall back to raw bytes, or leave stored orientation/dimension
tags stale are rejected.

Staff reported Settings save, unsaved dismissal and relaunch persistence in the real Debug app.
Independent review did not repeat those UI checks or access event preferences. Messages itself
was not opened.

**Independent review:** At `627a881`, all 313 regression assertions pass, including on merged
main. Eight isolated preference checks pass; the exact old helper fails the integer-zero and
floating-zero cases. GPS, raw-fallback and normalization mutants exit 1 with complete summaries
of 19, 3 and 49 failures respectively; the correct suite passes again. The updated arm64 Debug
build, universal arm64/x86_64 runner build, eight runner selector/reporting checks and synthetic
N08 attachment case pass. No live printing or Messages action was performed.

**Real sample evidence (2026-10-30):** Read-only ImageIO inspection of the maintainer's corrected
compressed sample found Artist/creator and Copyright/rights in TIFF, IPTC and XMP. The JPEG
was 673,354 bytes, 3000x2000, orientation 1, with matching EXIF dimensions and no GPS dictionary
or GPS tags. The first sample's camera had no copyright information configured, per the
maintainer; it was not evidence of attribution loss. The maintainer accepts attribution for
the corrected sample as verified. No sample image, personal attribution values or export is
committed. GPS absence alone does not demonstrate removal from a GPS-bearing original.

**Limits and pending device evidence:** Vendor MakerNotes are not guaranteed to round-trip.
Standard XMP larger than one APP1 segment (about 64 KB) was not exercised. Recipient-side
retention has not been verified. On Intel and Apple Silicon, inspect addressed and recipient-free
drafts with synthetic photos under both GPS settings and compare sanitized exported fields
(Artist, Copyright, orientation, dimensions and GPS) with the source. The
[runner's manual checks](../scripts/core-ui-runner/main.swift) describe this separate pass.
Recipient copies need separately authorized delivery evidence; export checks alone do not prove
Messages or carrier retention. Print/save metadata behavior was not reviewed and is out of scope.

## Release 1.1.1 and Sequencing Decision

**Maintainer decision (2026-10-30):** Publish the current app, then begin SDK work. Remaining
device checks are accepted as deferred for this release and SDK reassessment, not reported as
passes. Existing CORE, CAM-001 and Messages acceptance requirements remain available; their
unfinished checks are not silently closed.

**Published:** [PhotoBooth Assistant v1.1.1](https://github.com/ldinino/PhotoBoothAttract/releases/tag/v1.1.1),
build 18, source/tag commit `2cf538288ecc7beea0c2b40d30de6b344dd73c61`.
Version 1.1.1 is newer than both the last public version 1.0.16 and the 1.1 test builds under
the production updater's version comparator. The old updater's asset selection and replacement
logic are unchanged; only its displayed product name differs.

**Release verification:** The actual release workflow built arm64 and x86_64, signed the app
and required nested code with Developer ID, received Apple notarization acceptance, stapled
and validated the ticket, and passed Gatekeeper assessment as Notarized Developer ID. The
final ZIP was extracted and compared with the built app. All five required SDK libraries and
the executable have both slices, with minimum OS requirements no higher than the app's 15.7.
Extracted metadata reports version 1.1.1 (18), the existing bundle identifier and the new
public app name. Extracted signatures, staple and Gatekeeper assessment pass.

**Published artifact:** `PhotoBoothAssistant-v1.1.1.zip`, 12,260,870 bytes.
SHA-256: `137fca2d842ae804cb87539226b589fe67679aec9b5dec47cbefb7d730c65e31`.
GitHub's latest-release API selects v1.1.1 and the intended single ZIP asset. Its reported digest
and a fresh GitHub download match the verified local package. No app installation or updater
replacement was performed as a release check.

**Deferred evidence:** Single-display placement, the fixed-build Intel placement recheck,
camera/IED restart and reconnect, unavailable-printer handling, remaining Messages route/text/GPS
and recipient-retention checks, and quarantined-download first launch on Intel and Apple Silicon.
Local Gatekeeper assessment and matching download bytes are not target-device launch evidence.

## SDK Reassessment

**Source audit (2026-10-30):** In [AppDelegate.swift](../PhotoBoothAttract/AppDelegate.swift),
`SonyCameraManager.liveBackend` constructs `SonySDKLoader` and an `ICDeviceBrowser`.
The loader uses `dlopen`; the browser supplies the connected badge through name/USB filtering.
This path does not call SDK initialization, create an SDK camera session, set a download
destination or receive SDK download callbacks. It does not implement native image transfer.

**Local dependency evidence:** The configured SDK tree contains the five runtime libraries,
already checked for Intel and Apple Silicon slices in the release. Its SimpleCli directory
contains only external runtime files, not the headers and sample sources claimed by the
historical investigation. Read-only symbol inspection found version, enumeration and
save-location exports in the core library. Exports alone establish neither the required ABI
declarations nor the SDK version, camera support, session lifecycle or working transfer.
No SDK library was loaded and no camera operation was attempted during this audit.

**Developer package recovered (2026-10-30):** The maintainer's local Sony Camera Remote SDK
2.02.00 package contains SimpleCli/RemoteCli headers and samples plus the API reference. All
five archived runtime libraries match the configured project copies byte-for-byte. The actual
headers provide initialization, enumeration, connection, release and download callback APIs.
The vendor compatibility table and USB model enum do not include ILCE-6600 or DSC-RX100M7;
ILCE-6700 and the relevant A7 IV/A7R IV variants are listed. Do not infer broader family support.

## Older Sony Camera Backend Probe

**Native SDK result (2026-10-30):** The opt-in SDK 2.02 probe initializes and releases correctly,
but the attached A6600 reports zero SDK camera objects, before model/transport filtering.
No SDK Connect call was made. macOS's passive USB registry identifies ILCE-6600 with the
Sony vendor/product IDs; this establishes USB visibility, not a usable SDK session. A bounded
ImageCaptureCore probe with an explicit local-camera mask also completes enumeration with
zero devices in this PC Remote setup, so it makes no open-session request.

**Open-source hardware result (2026-11-01):** On Mac13,2, native arm64, macOS 26.7.1 (25G241),
standalone gphoto2 2.5.32 with libgphoto2 2.5.34 auto-detects Sony Alpha-A6600 (PC Control).
After maintainer approval for its Sony application-control-priority initialization, one exact
model/USB-port summary request completed within a 35-second deadline and exited 0. The
camera supplied Sony Corporation, model ILCE-6600 and device version 1.0. Its capability
summary reports file download, no file deletion and no file upload. These capability reports
are not a completed transfer test. No capture, download, deletion or exposure-setting command
was requested. Raw serials, owner fields, storage labels and property values were suppressed;
temporary host state was removed, and the command process exited.

**Physical-shutter transfer (2026-11-01):** With maintainer authorization, gphoto2 waited for
one manually taken test photo using `--wait-event-and-download=1f --keep`, with an exact
A6600 model/USB-port selection and a two-minute process deadline. The receiver saved one
JPEG into an owned test folder and exited 0 without exceeding the deadline. No automatic
shutter, configuration-write or deletion option was used. A prior empty window expired while
the maintainer was away and took no shot; it was not evidence of a transfer failure.

**Image and ingestion checks:** The received JPEG is 10,191,527 bytes, 6000x4000, orientation 1,
and identifies SONY / ILCE-6600. ImageIO reports a complete source and decodes the full image;
its downsampled display thumbnail is 800x533. A temporary harness compiled the unchanged
production PhotoManager/PhotoModel with an isolated helper preferences identity and a logging
stub. Copying the actual transferred fixture into its watched folder generated a real FSEvents
arrival: exactly one photo, the expected byte digest, a display thumbnail no larger than 800 px
and successful source verification returning identical bytes. No duplicate row appeared, and
the original downloaded file remained byte-for-byte unchanged. No print or Messages action
was invoked. Scratch code, executable and copied validation fixtures were removed; no camera
photo, original filename or personal metadata is committed.

**Storage and camera control:** Before arming, read-only checks reported Extra Fine JPEG,
capture target `card+sdram` and zero queued RAM images. Those settings were not changed.
This proves physical-shutter-to-host copying in that setup, not cardless capture or SD bypass.
Camera focus, color and exposure remain camera-owned. The Sony session's application-control
priority initialization was already authorized.

**Scope and next checks:** gphoto2 is a standalone diagnostic only; no app dependency, bundle,
signing or backend changed. This is one successful A6600 transfer plus production ingestion
logic exercised in a helper, not a full integrated app workflow. RX100, Intel, repeated/burst
arrivals, reconnect recovery, cardless operation and live preview remain unverified. Any app
integration still needs a dependency/licensing and universal-packaging decision. Do not assume
event waiting is read-only: the driver's event path may fetch image data. Keep Cooperative
hot-folder mode as the production default; see the
[native copy requirements](IMPLEMENTATION_SPEC.md#native-camera-copy-workflow).
