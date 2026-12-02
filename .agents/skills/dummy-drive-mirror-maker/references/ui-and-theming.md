# UI and theming

The current layout was approved by the user ("PERFECTO"). Do not redesign it unless asked. Keep
the layout tests green when adding controls.

## Layout (ClientSize 680 × 421)

- **Banner:** `PictureBoxLogo` (0,0,680,91), `SizeMode` Zoom.
- **Below the banner:** `ButtonGitHub` (16,101,32,32), an `IconButton` with the Invertocat image matching the theme, then `ToggleSwitchTheme` (54,106).
- **Sections:** *Directories* (16,143) and *Options* (16,241) use `SectionHeaderLabel`.
  - Text boxes start at x=100, width 470.
  - *Browse* buttons are at (578,y,86×25).
- **Options:** eight `ThemedCheckBox` in three rows (y=267/292/317). The columns are justified at runtime by `Main.ComputeJustifiedColumnPositions`.
- **Bottom row, all 32 px high, with equal gaps (10 px):**
  - `ButtonMirror` (16,353,150): `ActionButton` Primary+Play "Build Mirror" ↔ Danger+Stop "Abort".
  - `ElektroProgressBar1` (176,353,392).
  - `ButtonReport` (578,353,86): `ActionButton` Secondary+Report "Details...".
- **Status strip:** `StatusStripFilepaths`, with `ShowItemToolTips = True` and a label with `Spring`, icon and `Overflow Never`.

## Window

- Title: `Main.BuildWindowTitle(My.Application.Info.Title, Version)` → `"Dummy Drive Mirror Maker 1.4"`.
- Dark title bar: `DwmSetWindowAttribute`, attribute 20 with fallback 19, applied in `OnHandleCreated`, **never** in `Load`. Refresh it with `WM_NCACTIVATE`. Every form (including `MirrorReportForm`) does the same.
- Theme: `My.Settings.Theme`, default `"System"`, which follows the Windows apps theme. The toggle text says **"Dark theme"** / **"Light theme"** according to its state. Changing the theme re-applies the palette and the title bar immediately.

## Controls

- Disabling input during a mirror: `SetInputControlsEnabled` disables the text boxes, the *Browse* buttons and **every** `ThemedCheckBox` through `Controls.OfType(Of ThemedCheckBox)()`. A new option checkbox must be covered automatically, and is checked by a test.
- New buttons use `ActionButton` (rounded corners, own glyph), never a plain `Button`.
  - `Secondary` is the neutral kind with a border.
  - A new glyph is drawn with vectors in `ActionButton`, and is added to the render test rows.
- Theme contrast: text over any background must reach **≥ 4.5:1**. Tests compute it.

## Progress bar (`ElektroProgressBar1`)

- **Light theme:** native visual styles (native green/yellow/red).
- **Dark theme:** visual styles disabled with `SetWindowTheme`, so `ForeColor` paints the bar.
  - Green `ProgressBarColor` (40,110,50), deliberately not garish.
  - Mustard `ProgressWarningColor` (176,140,40).
  - Red `ProgressErrorColor` (170,40,30).
  - Light text with a **1 px dark outline** (`TextOutlineColor`).
- `ThemeManager.GetProgressBarColor(palette, state)` chooses the color by `State`, so toggling the theme keeps the result color.
- **Color changes only at the end** of the operation: green when there are no warnings or errors, yellow for warnings or an abort, red for errors or a failure.
- `FormatStringPaused` and `FormatStringError` are empty in the designer. Set them to the same text as `FormatString` whenever the state changes, or the text disappears.
- **Reset order** when a new operation starts:
  1. set `State` to Normal;
  2. set `Value = 0`;
  3. call `Update()`.

  A native bar in Paused or Error state does not repaint value changes.
- **Final text** (`Main.BuildResultText`) is short, and a test checks that the longest one fits:
  - `"3,285 of 3,285 directories (100%)"`, plus one suffix: `" - Copied with warnings"`, `" - Copied with errors"`, `" - Aborted"` or `" - Failed"`;
  - `"Directories not listed - Aborted"` when the listing never finished.

  The details (counts of ignored items) go **only** to the report.
- **Numbers** use en-US with thousands separators (`N0`, `MirrorReport.NumberCulture`). Set the bar's `NumberFormat`/`FormatCulture` in the `Main` constructor. Use `MirrorReport.FormatNumber` everywhere else.

## Details button and report window

- `ButtonReport` is disabled while a mirror runs. It is enabled **first thing** in `RunWorkerCompleted`, always: success, success with excluded items only, abort or failure.
- The question message box ("Do you want to see the details?") appears only when `report.HasProblems`.
- `MirrorReportForm` uses a read-only Consolas text box with `MaxLength = 0`, because the report lists every mirrored item and can be very large. Saved files are UTF-8 with BOM and named `Mirror report yyyy-MM-dd HH.mm.ss.txt`.

## Status bar

Long paths make a `Spring` label push its icon out of view. Use `SetStatusText(text, isPath)`:
- it compacts the text with `GraphicsHelper.CompactPath`, keeping the root and as many trailing segments as fit (`C:\...\Folder\File.txt`);
- the full unprefixed path goes to the tooltip.

Compare against the tooltip text to avoid recomputing on every timer tick.
