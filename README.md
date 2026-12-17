# PhotoBooth Assistant

A macOS app for event photo-booth workflows: show the latest photos on a guest-facing TV, and let an assistant print and send images via iMessage from a second screen.

## Features

- **Dual-display setup** — Guest TV view (2×2 grid) on the secondary display; Assistant view (scrollable photo stream) on the primary display
- **Hot-folder watching** — Monitors a folder (e.g. Sony Image Desktop output) for new images with FSEvents; no SD cards needed
- **Numbered grid** — Guest sees the latest four photos labeled 1–4 by default. Browse earlier groups of four; assistant badges always match the displayed group
- **Shared preview** — Click any thumbnail to show that photo full screen on the laptop and guest display, with keyboard and hover navigation
- **Print** — Silent 4×6 photo printing to a configurable printer (default: Canon Selphy CP1500)
- **Send via iMessage** — Compose a message with the image and optional phone number; works with iCloud Messages and SMS/RCS forwarding
- **Print + Digital or Digital only** — Per-photo actions: Print & Send, Print only, or Digital only (iMessage draft)
- **Multi-photo digital drafts** — Select several photos and open one editable Messages draft with all of them
- **Recent recipients** — Reuse up to 20 locally stored phone numbers; clear the history from Settings or the recipient sheet

## Requirements

- **macOS** (e.g. 15 Sequoia or later; tested on older hardware with OpenCore Legacy Patcher)
- **Two displays** — One for the assistant, one for the guest TV (app runs with one display but Guest TV view won’t open)
- **Camera workflow** — Camera tethered so new photos land in a single folder (e.g. Sony Image Desktop)
- **Printer** — 4×6-capable printer (e.g. Canon Selphy CP1500), configured in System Settings and in the app’s Settings
- **Messages** — Mac signed into iMessage (and optionally linked to iPhone for SMS/RCS) for sending digital copies

## Build and run

1. Open `PhotoBoothAttract.xcodeproj` in Xcode.
2. Select the **PhotoBoothAttract** scheme and a run destination (e.g. My Mac).
3. Build and run (⌘R).

The app is a **non-sandboxed** utility so it can access arbitrary folders and printers. Debug and Release builds use the maintainer's **Developer ID Application** certificate (team `TW9Z5U2FJ9`), including the bundled Sony SDK libraries, with hardened runtime enabled. The certificate and its private key must be installed locally; neither belongs in the repository. The built app is named **PhotoBooth Assistant.app**. The project and scheme remain `PhotoBoothAttract`; the bundle identifier `ldinino.PhotoBoothAttract`, saved settings, persistent log location and GitHub update feed are unchanged. Existing updates replace the installed app in place and may retain its older filename.

### Signed release builds

Developer ID signing alone does not remove Gatekeeper warnings on downloaded copies. Release packaging also requires Apple notarization. Store notarization credentials directly in Terminal, never in chat or source control:

```bash
xcrun notarytool store-credentials PhotoBoothAttract
NOTARY_KEYCHAIN_PROFILE=PhotoBoothAttract bash scripts/build-release.sh
```

The script checks credentials before replacing build outputs, builds for Apple Silicon and Intel, submits the app to Apple, staples and validates the ticket, and checks Gatekeeper before creating the final `dist/PhotoBoothAssistant-v<version>.zip`. It does not publish a release or install the app. The existing offline UI runner still uses intentionally ad-hoc-signed test copies; that test-only workflow is separate from notarized app distribution.

## Usage

1. **Select folder** — In the Assistant window, click **Select Folder** and choose the directory where your camera/tethering app writes photos (e.g. Sony Image Desktop). The choice is saved for next launch.
2. **Guest TV** — If a second display is connected, the Guest TV window opens there full screen with a 2×2 grid. **Previous 4** shows the preceding group, **Next 4** moves toward newer photos, and **Latest** resumes automatic arrivals. Earlier groups stay fixed as new photos arrive.
3. **Assistant view** — Photos remain newest-first. Badges **1–4** identify the photos currently on the TV, including earlier groups.
4. **Preview** — Click any thumbnail, including older photos, to show it full screen on both displays (or just the laptop with one display). Click the photo or press **Escape** to dismiss. Hover for **X** and arrow buttons. **Left Arrow** goes newer; **Right Arrow** goes older. New arrivals do not change the chosen photo or the preview's navigation list. Closing returns to the same grid; the watermark remains on previews.
5. **Multiple digital copies** — Use the circle beside each thumbnail to select photos, then **Digital Selected**. One draft contains the captured selection, newest-first, without printing. If any selected file has changed or disappeared, no draft opens. **Clear Selection** resets the circles.
6. **Actions per photo:**
   - **🖨️+✉️ Print & Digital** — Queue print, then open iMessage draft with the image (enter phone number and send).
     If draft preparation fails after printing was queued, retry opens only the digital draft; it does not queue another print.
   - **🖨️ Print only** — Send to the configured printer only.
   - **✉️ Digital only** — Open iMessage draft with the image (no print).
7. **Phone number sheet** — Enter a phone number, choose **Recent recipients**, or use **Send without number** and address the draft in Messages. The assistant still controls sending. Recents are recorded only when Messages reports completed sharing, not when selecting a number or preparing attachments; this is not proof of delivery. The newest 20 distinct numbers persist only on this Mac. **Clear Recent Numbers** removes this cache, not Messages conversations.
8. **Error Log** — **Help → Error Log** (or ⌘⌥L) to view, clear, or export the app’s log to the Desktop for troubleshooting.

## Settings

**PhotoBooth Assistant → Settings…**

- **Printer** — Pick the 4×6 photo printer from the list (or type the exact name). Default is Canon Selphy CP1500. Save to apply.
- **Messages** — Customize draft text and GPS removal. **Clear Recent Numbers** immediately removes the local recipient cache.
- **Camera** — Cooperative hot-folder mode remains the production workflow. Native-camera development is paused; no new capture or transfer backend is included.

## Project layout

| File | Role |
|------|------|
| `PhotoBoothAttractApp.swift` | App entry, Settings and Error Log windows |
| `AppDelegate.swift` | Window lifecycle; Assistant + Guest windows on correct screens |
| `PhotoManager.swift` | FSEvents watcher, folder selection, photo array |
| `PhotoModel.swift` | Single photo (URL, timestamp, thumbnail) |
| `PhotoPresentation.swift` | Stable grid pages, preview selection and shared preview controls |
| `GuestView.swift` | 2×2 guest grid (secondary display) |
| `AssistantView.swift` | Assistant list, row actions, phone-number sheet |
| `PrintManager.swift` | Silent 4×6 print to configured printer |
| `MessageManager.swift` | iMessage draft via NSSharingService |
| `SettingsView.swift` | Printer configuration |
| `ErrorLog.swift` | Persistent circular log and Error Log window |

## Documentation

- [docs/BUGS.md](docs/BUGS.md) - Core bug punchlist, with links to evidence and acceptance checks.
- [docs/ENGINEERING_NOTES.md](docs/ENGINEERING_NOTES.md) - Engineering evidence, verification limits and fix acceptance checks.
- [docs/ROADMAP.md](docs/ROADMAP.md) - Core cleanup first; SDK reassessment and its punchlist afterward.
- [docs/IMPLEMENTATION_SPEC.md](docs/IMPLEMENTATION_SPEC.md) - Original requirements, phased implementation history and prompt directives.
- [docs/RELEASE_NOTES.md](docs/RELEASE_NOTES.md) - Recorded release history, not planned work.
- [docs/usb_cam_sonySDK.md](docs/usb_cam_sonySDK.md) - Historical SDK investigation; milestone labels are not verification.

## License

See repository license file if present.
