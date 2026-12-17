# Writing and interface guide

Adapted 2026-12-17 from the reusable writing guide.

[README.md](../README.md) | [IMPLEMENTATION_SPEC.md](IMPLEMENTATION_SPEC.md) | [ROADMAP.md](ROADMAP.md) | [ENGINEERING_NOTES.md](ENGINEERING_NOTES.md) | [BUGS.md](BUGS.md) | [RELEASE_NOTES.md](RELEASE_NOTES.md)

The shared writing standards below are reusable. Replace the project appendix when adopting
this guide elsewhere. Examples illustrate writing and interface choices, not promises about
current screens.

## Scope

Apply this guide to words intended for users: interface labels, help, alerts, status
messages, tutorials, setup instructions, user-facing README sections, release notes,
and notices about bugs or security incidents. Explanations beside user-editable settings
are help text and belong in scope.

Code comments and engineering communication are out of scope. That includes design
records, developer diagnostics, API documentation, build instructions, code reviews,
and internal task reports. Apply the guide only to user-facing portions of mixed documents.
Do not change literal commands or input syntax for style.

## Voice

Be clear, courteous, and restrained. Friendliness comes from useful information and
respect for the reader's time. The reader does not need to notice the writer.

- Say what the product does, what happened, or what the person can do next.
- Use ordinary, natural English. Contractions are welcome when they sound natural.
- Keep enough detail to make the message useful. A short familiar term can be sufficient;
  a necessary explanation should not be cut merely to reduce the word count.
- Avoid conversational padding, rhetorical questions, exaggerated enthusiasm, and vague
  reassurance. Avoid "just" or "simply" when they make light of the effort involved.
- Prefer concrete descriptions to claims such as "seamless," "powerful," or "intuitive."
  Name the benefit rather than telling the reader how to feel about it.
- Judge the whole passage. Repeated sentence patterns, elaborate transitions, unnecessary
  asides, and repeated conclusions can make correct sentences feel stilted.

Product information, help, and release notes are straightforward by default. Humor is an
occasional exception for low-stakes places, such as loading text. It must not obscure a
problem, imply unconfirmed progress, or make fun of the reader. Avoid humor in failures,
recovery instructions, or security notices.

## Tasks and terminology

Organize documentation around what people want to accomplish. Explain how to complete
a task, not every capability or internal component in the product. Give prerequisites
before the step that needs them and mention consequences before an irreversible action.

Use the same names in the interface and documentation. Use familiar terminology without
explaining it repeatedly. Define a necessary, unfamiliar term on first use; add a glossary
when there are enough specialized terms to make one useful.

Documentation is part of the product, not a repair for a confusing interface. Flag an
unclear control for improvement rather than accepting more help text as the permanent fix.

## Write for the situation

### Product information

State what the product does, who it is for, and relevant requirements. Distinguish current
capabilities from plans and limitations. Avoid sales language in setup or usage instructions.

### Labels and instructions

Name commands with direct verbs, such as "Save" or "Print." Name settings and choices
consistently. Preserve established interface labels when documenting an existing product.

For instructions, usually give the goal and then the action: "To resize the window,
drag its corner." Prefer active voice when it makes the instruction clearer. Passive
voice is not forbidden; "The document could not be saved" puts the affected item first.

### Help and unavailable controls

Answer the question the person is likely to have at that point. Explain a control's
effect, necessary conditions, or a distinction that its label cannot convey. Do not
repeat the label in a longer sentence.

When an action is unavailable, explain the relevant current condition. "Select some
text before using Copy" is more useful than "This command is unavailable." If a label
or brief statement is sufficient, leave it brief.

Use examples for unfamiliar input and easily confused choices. Put an optional hint on
a separate line at the end. Include only useful hints, not obscure features or a list of tips.

### Errors and recovery

Explain what failed, the known cause when useful, and a practical next step. Include
the affected document, location, or operation when that helps identify the problem.
For example:

> "Notes" could not be saved because the disk "Work" is full. Try saving to another disk.

Use that shape when the facts support it, not as a mandatory template. Do not guess at
causes or promise that data is safe without evidence. Distinguish unsaved changes from
lost data and a failed action from a partially completed one.

Give a relevant, available next step, not an automatic recommendation to restart or retry.
State any risk of discarding settings or data before the instruction. Do not blame the
person. An apology may be appropriate, but it does not replace an explanation.

### Release notes and incident notices

Release notes describe what changed and what it means for the user. Make required action,
compatibility changes, and limitations easy to find. Avoid jokes, victory announcements,
and stories about the development process.

For serious bugs and security incidents, lead with the impact and required action. Identify
affected versions or users when known. Separate facts from ongoing investigation. State
what a fix addresses and any remaining risk. Provide dated updates for an ongoing incident.
Do not minimize the problem, speculate about causes, or offer unsupported assurances.

## Mechanics and layout

- Use American spelling. Use sentence case for prose headings and new labels unless the
  product's established conventions require otherwise. Match proper names and existing
  on-screen labels exactly.
- Start complete messages with a capital letter and end them with appropriate punctuation.
  Labels and short fragments usually do not need a final period. Keep similar lists parallel.
- Use a colon after a complete list introduction, such as `Choose a format:`. Omit it
  when the choices complete the sentence, such as `Draw each line with` followed by
  `A pencil` or `A brush`. The punctuation follows the grammar, not the layout.
- An em dash must earn its place. Use it for a meaningful interruption, an aside, or
  deliberate emphasis. Use a comma, colon, parentheses, or a separate sentence when that
  is the more natural construction. Do not use dashes to join unrelated thoughts or
  manufacture drama. Do not mechanically replace every dash with another punctuation mark;
  revise the sentence. Several dashes close together are a reason to reread, not a quota.
- Use a real em dash when the display supports it, not two hyphens as a substitute. If the
  display cannot render it reliably, recast the sentence. Preserve hyphens in literal input.
- Use "please" for a courteous request, not automatically in every instruction. Avoid
  unnecessary exclamation marks and all-capital emphasis.
- Review text as it appears together: a popup, a group of settings, or a whole section.
  Several good sentences can still make an unnecessary or overwhelming block.
- Break lines and paragraphs at meaningful boundaries. Keep compact help readable without
  stretching across the screen. Do not depend on the line wrapping of one window size.
- Use emphasis to make a small number of terms or actions easier to find, not to decorate
  sentences. Where formatting is unavailable, use structure and spacing. Never sacrifice
  a necessary warning to make text fit.

## Editing examples

These are alternatives, not phrases to paste into every situation.

| Less useful | Prefer | Reason |
| --- | --- | --- |
| The operation has completed successfully. | Changes saved. | Name the result. |
| Simply click the Save button in order to save your changes. | Click Save to save your changes. | Remove padding and the claim that the task is easy. |
| This feature provides the ability to export documents in PDF format. | You can export documents as PDFs. | Use a direct description. |
| Copy is currently unavailable. | Select some text before using Copy. | Explain the relevant condition and action. |
| Something went wrong. Don't worry! | The file could not be opened. | Give the known failure; add a useful cause or next step if one is known. |

## Review checklist

- Does this passage answer a useful question or help complete a task? Does it need to exist?
- Are the claims correct for the current product and the current state?
- Do names match the interface, and are unfamiliar terms explained where needed?
- Are the result, important consequence, and next step clear where relevant?
- Can padding be removed without losing meaning? Does the sentence sound natural aloud?
- Does each aside, joke, and em dash contribute enough to keep?
- Is the whole block readable in its intended setting, including longer names and messages?
- Would someone facing a failure or risk get useful information without having to find it
  underneath reassurance, humor, or an account of the team's effort?

## Reference

The primary reference is Apple's classic [Macintosh Human Interface Guidelines,
Chapter 11: Language](https://dev.os9.ca/techpubs/mac/HIGuidelines/HIGuidelines-226.html).
Use its task orientation, consistent terminology, and practical treatment of messages
as references, not its historical product details as instructions for another platform.
This guide is an adaptation of those principles and the agreed reference samples below,
not a reproduction of Apple's guidelines or a requirement to imitate an individual author.

## Project appendix: PhotoBooth Assistant

### Audience and scope

PhotoBooth Assistant serves two distinct people in two distinct physical settings:

1. **The assistant** at a MacBook Pro (including older Intel hardware such as a 2012
   MacBook Pro running macOS 15 via OpenCore Legacy Patcher, often alongside Messages in a
   narrow window) working quickly while event guests wait.
2. **Guests** standing several feet from a TV in bright or dim event lighting, calling out
   a photo number (`1–4`) or viewing a full-screen preview.

Scope boundaries for this repository:

- **In scope:** Assistant window controls and labels, sheets, alerts, Settings, Help menu
  items and update alerts, Guest TV text, Error Log window chrome (window title, button
  labels, empty state), user-facing sections of [README.md](../README.md), and
  [RELEASE_NOTES.md](RELEASE_NOTES.md).
- **Out of scope:** Error Log entry text (developer diagnostics), code comments,
  [IMPLEMENTATION_SPEC.md](IMPLEMENTATION_SPEC.md), [ROADMAP.md](ROADMAP.md),
  [ENGINEERING_NOTES.md](ENGINEERING_NOTES.md), [BUGS.md](BUGS.md),
  [usb_cam_sonySDK.md](usb_cam_sonySDK.md), and internal agent briefs or PR reports.

### Canonical terminology and macOS capitalization

Follow standard **macOS Human Interface Guidelines** capitalization:

- Use **Title Case** for window titles, menu items, toolbar items, push buttons, and
  Settings section headers (`Guest TV`, `Open Draft`, `Delete All Photos…`,
  `Clear Recent Numbers`, `Update Check Failed`).
- Use **sentence case** for alert messages, Settings captions, tooltips, empty states,
  status lines, and documentation prose headings.
- Use a real trailing ellipsis (`…`, not `...`) on controls and menu items that open a
  picker, sheet, or confirmation dialog before completing an action (`Select Folder…`,
  `Delete All Photos…`, `Settings…`, `Check for Updates…`).

Use these names consistently across the interface and user documentation:

- **PhotoBooth Assistant** for the app in all user-facing text. Never write **"PBA"** or
  **"PhotoBoothAttract"** in buttons, tooltips, popovers, alerts, or user docs. (Bundle ID,
  repository name, and log filenames remain technical identifiers.)
- **Imaging Edge Desktop** (never "Sony Image Desktop") when referring to Sony's tethering
  app.
- **Messages** (never "iMessage") for Apple's app and drafts, since drafts also handle
  SMS/RCS forwarding.
- **Guest TV** for the secondary display and its window. Use **2×2 grid** only when
  referring specifically to the four-photo layout.
- **Row actions:** **Print & Digital**, **Print Only**, and **Digital Only**. Keep labels
  honest and concise.
- **Messages draft actions:** **Open Draft** (or **Print & Open Draft** when printing is
  included) and **Open Without Number** — never **"Send"** or **"Send without number"**,
  because PhotoBooth Assistant opens an editable Messages draft and never sends
  automatically.
- **Destructive folder clearing:** **Delete All Photos…** — never **"Clear Photo Queue"**,
  which sounds like emptying an in-memory list rather than permanently deleting files from
  disk.
- **Grid paging:** **Older 4**, **Newer 4**, and **Latest** — matching **Older photo** and
  **Newer photo** in full-screen preview and avoiding the ambiguity of "Previous" vs.
  "Next" in a newest-first stream.
- **Multi-selection:** **Open Draft (N)** (or **Draft Selected**) and **Clear Selection**.
- **Settings persistence:** Keep the explicit **Save** button in Settings (per
  [IMPLEMENTATION_SPEC.md](IMPLEMENTATION_SPEC.md)).

### Keep prompts, specs, and plumbing out of the chrome

The interface is for an assistant running an event, not an engineer auditing a spec.

- **Do not leak implementation briefs or acceptance criteria into UI text.** Never paste
  architecture labels, paused-feature disclaimers, or test-gate caveats into the workspace.
  - Do not display `"Camera: Cooperative"` in the main window while cooperative hot-folder
    mode is the normal workflow. Surface camera status only when experimental Native mode
    is explicitly enabled or requires action.
  - Do not narrate test caveats in Settings captions (such as `"after Messages reports
    completed sharing. This does not confirm delivery."`). State only what the assistant
    needs to know (`"Stores up to 20 recent numbers on this Mac."`).
  - Do not explain why a feature exists (`"to discourage photo copying"` under Watermark
    text). Describe what the setting does, only if the label alone is not clear.
  - Do not expose shell tools, exit codes, temp directories, or bundle internals
    (`"ditto exit code"`, `".app bundle"`, `"temp directory"`) in user alerts. Log technical
    details to the Error Log and give the user a clear outcome and next step.
- **Never use prose to describe a button or rescue an unlabeled control.**
  - If a button needs an explanatory phrase instead of a direct verb, rename the button
    (`Open Without Number`, not `Send without number`; `Delete All Photos…`, not
    `Clear Photo Queue` with a tooltip explaining that it deletes files).
  - Give every input its own direct label (`Default Draft Text`, `Manual Printer Name` or a
    single combo/field) instead of leaving a box unlabeled and leaning on a caption below it.
  - Do not repeat what the window chrome already says (such as a large `"PhotoBooth
    Assistant"` heading inside the window content right beneath the macOS title bar).

### Selected voice samples

These are tone references for PhotoBooth Assistant, not claims that current screens already
match them.

- **Product summary:** "PhotoBooth Assistant shows the latest photos on a guest TV and lets
  an assistant print 4×6 copies or open Messages drafts from a second screen."
- **Empty state (no folder):** "Choose a folder to watch for new photos."
- **Empty state (folder selected):** "Waiting for new photos in Booth Output."
- **Empty state (Guest TV):** "Waiting for photos…"
- **Sheet title:** "Print & Open Messages Draft" / "Open Messages Draft"
- **Stale photo alert:** "\"IMG_0412.JPG\" changed after you selected it. Nothing was
  printed or opened in Messages. Select the photo again."
- **Partial delete alert:** "Deleted 18 photos, but 2 could not be deleted and remain in
  \"Booth Output.\""
- **Update check failure:** "Could not check for updates because GitHub could not be
  reached. Check your internet connection and try again."
- **Camera mode help (Settings):** "Use Cooperative mode with Imaging Edge Desktop or
  another tethering app. Native mode is experimental; quit Imaging Edge Desktop first.
  Changes apply after you relaunch PhotoBooth Assistant."

### Interface, layout, and usability standards

Apply these standards through **incremental polish**: keep the existing Assistant window
and Guest TV layout structure without a ground-up rewrite, while making every control look
deliberate, native to macOS, and effortless to hit at an event.

#### Layout, spacing, and visual hierarchy

- **Cut redundant chrome before adding controls.**
  - Remove the duplicate `"PhotoBooth Assistant"` heading inside the Assistant view; the
    window title bar already names the window.
  - Hide `"Camera: Cooperative"` in Cooperative mode.
  - Show the multi-selection bar only when at least one photo is selected, so single-photo
    workflows keep more vertical room for photos.
- **Separate destructive actions from routine ones.** Keep `Delete All Photos…` visually
  separated (spacing, menu, or subtle destructive styling) from `Select Folder…` and
  `Refresh` so an assistant working quickly never hits delete by mistake.
- **Design for real working widths, especially split-screen next to Messages
  (`480–600 pt`) as well as wide screens (`1024 pt+`).**
  - Check narrow, medium, and wide window widths before considering any layout change done.
  - Keep thumbnails, 1–4 badges, selection checkboxes, and action buttons clearly aligned
    with zero overlap (do not use negative offsets that let badges collide with the
    selection circle).
  - Preserve essential photo identification (badge, thumbnail, filename or timestamp) and
    recognizable action labels at normal narrow widths rather than dropping all text into
    mystery icons.

#### Button sizing, iconography, and color restraint

- **Use SF Symbols, not emoji.** Replace `🖨️+✉️`, `🖨️`, and `✉️` with standard SF Symbols
  (such as `printer`, `message`, `arrow.clockwise`, `folder`, `trash`, `chevron.left`,
  `chevron.right`, `xmark`). Emoji scale inconsistently and clash with native macOS chrome.
- **Size buttons deliberately.**
  - Never apply `.frame(maxWidth: .infinity)` to row action buttons so they stretch into
    oversized banners on wide windows. Give buttons intrinsic or consistent fixed widths and
    comfortable hit targets (at least 28–32 pt tall) with even spacing.
  - Size sheets and Settings windows around their content with comfortable padding so
    warning banners and localized/longer names never clip or force awkward scrolling.
- **Use restrained macOS color hierarchy.**
  - Do not paint every row with competing rainbow tints (`.blue`, `.orange`, `.green`). Use
    one clear visual hierarchy: accent tint (or `.borderedProminent`) for the single primary
    action, standard neutral `.bordered` buttons for secondary actions, red only for
    destructive actions and errors, and orange/yellow only for warnings (such as a required
    relaunch).
- **Respect older Intel hardware (2012 MacBook Pro GPU).**
  - Favor native semantic colors, crisp hairline dividers, clean padding, and system
    typography over per-row drop shadows, layered blur materials, and gratuitous animations.

#### Guest TV and shared preview rules

Keep the current black 2×2 grid layout. Govern it with two strict rules:

- **Distance readability:** Keep the `1–4` badges immediately legible from several feet
  away against both bright and dark photos, unobstructed by the diagonal watermark and
  cleanly inset from cell edges. Keep the idle state quiet and easy to read
  (`Waiting for photos…`).
- **Zero assistant chrome on the Guest TV:** Never show settings, phone numbers, filenames,
  error logs, hover controls (`X` / arrow buttons), or assistant-directed recovery text on
  the Guest TV. When full-screen preview renders on the Guest TV, suppress interactive hover
  overlays and assistant-only error instructions so guests only see photos (or a clean dark
  state).

#### UX review checklist (in addition to the writing checklist)

- Could any label, badge, or caption have been copied out of an engineering prompt or spec?
- Does every button name its action directly without needing nearby prose or a tooltip to
  explain what it really does?
- Is the button size intentional at both `480 pt` (split-screen) and `1024 pt+` (wide)?
- Are controls spaced cleanly with zero overlapping badges, clipped text, or rainbow tints?
- Are destructive actions separated from frequent safe actions and clearly labeled?
- Is the Guest TV completely free of assistant chrome, hover controls, and recovery prose?

### Copy and UI edits for current surfaces

These concrete edits align existing surfaces with this guide. They are a reference for
incremental cleanup, not a claim that current screens already match them.

| Current surface | Prefer | Reason |
| --- | --- | --- |
| In-content `"PhotoBooth Assistant"` title ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | *(omit)* | Duplicates the macOS window title bar. |
| `"Camera: Cooperative"` pill ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | *(omit in Cooperative mode)* | Internal architecture leak; show status only when Native mode is active. |
| `"Clear Photo Queue"` + `"Clear folder?"` ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | `Delete All Photos…` + `"Delete all photos in \"<Folder>\"?"` | Honest about permanent disk deletion; separate from `Select Folder…`. |
| `"Select Folder"` ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | `Select Folder…` | Trailing ellipsis for opening a folder picker. |
| `"Select the folder where Sony Image Desktop saves photos."` ([PhotoManager.swift](../PhotoBoothAttract/PhotoManager.swift)) | `Choose the folder where Imaging Edge Desktop saves photos.` | Correct Sony app name; direct verb. |
| `"Previous 4"` / `"Next 4"` / `"Latest"` + `"TV: Latest photos"` ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | `Older 4` / `Newer 4` / `Latest` (and `Guest TV: Latest` / `Guest TV: Earlier` if needed) | Removes reverse-chronological ambiguity; matches preview's Newer/Older wording. |
| Always-visible `"0 selected"` / `"Clear Selection"` / `"Digital Selected"` bar ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | Show bar only when at least one photo is selected (`Open Draft (N)`, `Clear Selection`) | Removes idle chrome; names the real action. |
| `🖨️+✉️ Print & Digital` / `🖨️ Print Only` / `✉️ Digital Only` with blue/orange/green `.infinity`-width buttons ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | SF Symbols (`printer`, `message`) on deliberately sized buttons with restrained accent/neutral hierarchy | Removes emoji, rainbow tints, and oversized wide-window stretching. |
| `"Print & Send via iMessage"` / `"Send via iMessage"` / `"Send"` / `"Send without number"` ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | `Print & Open Messages Draft` / `Open Messages Draft` / `Print & Open Draft` or `Open Draft` / `Open Without Number` | Uses **Messages** (includes SMS/RCS) and reflects that the app opens a draft rather than sending. |
| `"Photo not sent"` alert title for all action failures ([AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | Specific titles (`Photo Changed`, `Photo Unavailable`, `Could Not Print`, `Could Not Open Draft`) | `"Photo not sent"` is inaccurate when printing failed or no send was attempted. |
| `"PBA"` in camera help and restart banner ([SettingsView.swift](../PhotoBoothAttract/SettingsView.swift), [AssistantView.swift](../PhotoBoothAttract/AssistantView.swift)) | `PhotoBooth Assistant` | Drop internal abbreviation. |
| `"Printer Configuration"` / `"Guest grid"` ([SettingsView.swift](../PhotoBoothAttract/SettingsView.swift)) | `Printer` / `Guest TV` | Consistent macOS Title Case and canonical terminology. |
| Unlabeled `TextEditor` in Messages section ([SettingsView.swift](../PhotoBoothAttract/SettingsView.swift)) | Label `Default Draft Text` with short caption (`Leave blank to attach only the photo.`) | Give inputs explicit labels instead of explaining unlabeled boxes underneath. |
| `"Shown diagonally on the guest TV to discourage photo copying. Leave empty for default."` ([SettingsView.swift](../PhotoBoothAttract/SettingsView.swift)) | `Shown across photos on the Guest TV. Leave blank to use "SAMPLE."` | Drop rationale narration; keep practical effect. |
| `"Up to 20 recipients are stored only on this Mac after Messages reports completed sharing. This does not confirm delivery."` ([SettingsView.swift](../PhotoBoothAttract/SettingsView.swift)) | `Stores up to 20 recent numbers on this Mac.` | Remove spec/acceptance-criteria phrasing from Settings. |
| `"Checking for Updates..."` / `"Extraction failed (ditto exit code ...)"` / `"Could not find .app bundle..."` ([UpdateManager.swift](../PhotoBoothAttract/UpdateManager.swift)) | `Checking for Updates…` and plain-English recovery (log `ditto` exit codes and paths to Error Log) | Keep shell/bundle internals out of user alerts. |
| `"Check for Updates..."` ([PhotoBoothAttractApp.swift](../PhotoBoothAttract/PhotoBoothAttractApp.swift)), `"Waiting for photos..."` ([GuestView.swift](../PhotoBoothAttract/GuestView.swift)) | `Check for Updates…`, `Waiting for photos…` | Use real ellipsis character. |
| Shared hover chrome and error copy on Guest TV ([PhotoPresentation.swift](../PhotoBoothAttract/PhotoPresentation.swift)) | Show hover controls and recovery instructions only on the Assistant preview window | Keep the Guest TV strictly chrome-free. |

### Transition note

Apply this guide to all new user-facing copy, docs, and UI changes going forward. Align
existing surfaces incrementally as screens are touched or in a dedicated polish pass.

**Test coordination:** [scripts/core-ui-runner/main.swift](../scripts/core-ui-runner/main.swift)
and [scripts/core-ui-runner/MoreCases.swift](../scripts/core-ui-runner/MoreCases.swift)
locate several current controls by exact Accessibility label (`Print & Digital`,
`Print Only`, `Digital Only`, `Send without number`, `Clear Photo Queue`, `Previous 4`,
`Next 4`, `Latest`, `Digital Selected`, `Clear Selection`, `Clear Recent Numbers`). Any
change that renames a covered control must update the UI runner in the same PR.
