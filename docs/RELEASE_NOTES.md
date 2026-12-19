# PhotoBooth Assistant v1.2.0

Published 2026-12-18, build 19, from `719f4ed`.
[Release and download](https://github.com/ldinino/PhotoBoothAttract/releases/tag/v1.2.0).

## What's New

- **Shared full-screen preview:** Click any thumbnail to show that photo full screen on both
  the assistant display and the Guest TV. Navigate with arrow keys or hover controls on the
  assistant display; the Guest TV stays free of controls and assistant text.
- **Grid paging:** Browse earlier groups of four with **Older 4**, **Newer 4**, and
  **Latest**. Assistant badges stay matched to the displayed Guest TV group, and new
  arrivals do not shift earlier pages or open previews.
- **Multi-photo digital drafts:** Select multiple photos to open one editable Messages draft
  with all selected attachments, keeping existing text, orientation, metadata, and
  GPS-removal settings.
- **Recent Recipients:** Recall up to 20 locally stored phone numbers from the **Recent
  Recipients** menu in the draft sheet, with clear controls in both the sheet and Settings.
- **Interface and copy polish:** Cleaner Assistant workspace and photo rows across narrow
  and wide windows, SF Symbols instead of emoji, separated **Delete All Photos…** action,
  clearer Settings layout and labels, **Export to Desktop** in the Error Log, and
  plain-English update alerts.

## Distribution

The universal macOS 15.7+ app and all five required SDK libraries contain `arm64` and
`x86_64` slices. The app is Developer ID signed, Apple-notarized, and stapled. Signature,
ticket, and Gatekeeper assessment checks pass after ZIP extraction; a fresh GitHub download
matches the verified package checksum.

## Verification Limits

Automated checks, local Release preflight, and maintainer multi-photo/Recent Recipients
checks on macOS 26 and 27 pass. Physical event-hardware checks remain open on the older
Intel MacBook Pro, Guest TV hot-unplug/replug, physical 4×6 printing, Cooperative Imaging
Edge Desktop reconnect, single-display `N10`, and first launch from a quarantined download
on both architectures. Cooperative hot-folder operation remains the production workflow.

---

# PhotoBooth Assistant v1.1.1

Published 2026-10-30, build 18, from `2cf5382`.
[Release and download](https://github.com/ldinino/PhotoBoothAttract/releases/tag/v1.1.1).

## What's New

- PhotoBooth Attract is now PhotoBooth Assistant. Bundle identity, saved settings and the
	update feed are unchanged; in-place updates may retain the older installed filename.
- More reliable hot-folder ingestion, stable action selection, nonblocking initial scans,
	accurate clear-folder results and fixed numbered guest-grid quadrants.
- Separate attachment files per Messages request, normalized photo orientation and
	Print & Digital failure handling that retains the request instead of opening a draft.
- Customizable Messages draft text and standard EXIF/TIFF, IPTC and XMP attribution in
	compressed attachments. GPS removal defaults to on; originals remain untouched. The
	1 MiB sizing goal is a target, not a guaranteed maximum.
- Cooperative camera mode defaults to leaving camera control to Imaging Edge Desktop or
	another tethering app. Native capture and transfer remain experimental and unqualified.
- Assistant placement targets the primary display at launch and every display refresh.

## Distribution

The universal macOS 15.7+ app and all five required SDK libraries contain arm64 and x86_64
slices. The app is Developer ID signed, Apple-notarized and stapled. Signature, ticket and
Gatekeeper assessment checks pass after ZIP extraction; a fresh GitHub download matches
the verified package checksum.

## Verification Limits

The maintainer approved release with remaining device checks deferred, not passed:
single-display placement, the fixed-build Intel placement recheck, camera reconnect,
unavailable-printer behavior, the remaining Messages text/GPS route matrix and first launch
from a quarantined download on both architectures. Received-copy metadata retention across
Messages/carriers is not guaranteed. Cooperative hot-folder operation remains the production workflow.

---

# PhotoBoothAttract v1.0.14

## What's New

### Auto-Updater
- Added **Check for Updates** under the Help menu
- Checks GitHub Releases for the latest version and offers one-click download & install
- Logs update events to the Error Log for diagnostics

### Message Drafts
- iMessage drafts now include a pre-filled thank-you note with the SD Photography website link alongside the guest's photo

### Error Log (hotfix)
- **Persistent log** — Log is now written to `~/Library/Application Support/PhotoBoothAttract/PhotoBoothAttract.log` and survives app restarts
- **1 MB circular buffer** — Log file is automatically trimmed so it never exceeds 1 MB; oldest entries are dropped when full
- **Export** — Replaced "Save to File…" with **Export**: copies the current log to the Desktop with a timestamped filename (e.g. `PhotoBoothAttract_ErrorLog_2025-03-01_14-30-00.txt`)
- **Less noise** — Removed routine success logs (e.g. "Print job sent", "Message shared successfully"); shortened update-check and printer-not-found messages so the log stays useful without verbosity
