# Architecture

Paths are relative to `Source/`.

## Solution

| Project | Kind | Notes |
|---|---|---|
| `Dummy Drive Mirror Maker/Dummy Drive Mirror Maker.vbproj` | WinForms, .NET Framework 4.8, **old-style** project | Every `.vb` must be listed as `<Compile Include>`. Forms: `<SubType>Form</SubType>`. |
| `Dummy Drive Mirror Maker.Tests/Dummy Drive Mirror Maker.Tests.vbproj` | SDK-style, `net48`, MSTest 4.x | Globs its files. RootNamespace `DummyDriveMirrorMaker.Tests`. |

`My Project/AssemblyInfo.vb` holds `AssemblyVersion`, `AssemblyFileVersion` and
`InternalsVisibleTo("Dummy Drive Mirror Maker.Tests")`. The `Friend` members are tested directly.

## Main project map

| Folder / file | Responsibility |
|---|---|
| `Forms/Main.vb`, `Forms/Main.Designer.vb` | Main window: options, start/abort, background mirror (`ElektroBackgroundWorker1_DoWork`), result display (`ShowMirrorResult`), progress timer. |
| `Forms/MirrorReportForm.vb` | Code-only themed dialog: report text, *Copy to clipboard*, *Save as...*, *Close*. |
| `Program/MirrorRules.vb` | Pure rules: long path prefix, path comparison, destination validation, excluded system directories, progress percent, `DecideLinkAction`/`LinkAction`. |
| `Program/MirrorDirectoryScanner.vb` | Iterative directory listing that never enters reparse points; `GetExclusionReason`; `SelectDirectoriesToMirror`. |
| `Program/MirrorReport.vb` | Thread-safe in-memory report: ignored entries with reason and category, mirrored entries, statistics, outcome, text rendering, en-US number format. |
| `Program/Options.vb` | Options of the current operation (read by the worker). |
| `Program/UIMessages.vb` | Every message box text. A test pins the exact number of messages. |
| `Program/Theming/*` | `AppTheme`, immutable `ThemePalette` (Light/Dark), `ThemeManager` (iterative apply, title bar, progress bar colors), `IThemedControl`. |
| `Controls/*` | Owner-drawn controls: `ActionButton` (`Primary`/`Danger`/`Secondary`, glyphs `Play`/`Stop`/`Report`), `IconButton`, `ToggleSwitch`, `ThemedCheckBox`, `SectionHeaderLabel`, `FlatToolStripRenderer`, `GraphicsHelper` (rounded rectangles, `CompactPath`, `FitsInWidth`). |
| `DevCase/...` | Bundled parts of Amo's DevCase library: junctions, symbolic links, hard links, `Files.SetTimestampsUtc`, P/Invoke (`NativeMethods_*`), `ElektroProgressBar`, `ElektroBackgroundWorker`, `CenteredMessageBox`. |

## Mirror pipeline (`ElektroBackgroundWorker1_DoWork`)

1. **List**: `MirrorDirectoryScanner.ListDirectories(source, ShouldDescendInto, onListingError)`.
   - The root comes first; the rest are sorted with `OrdinalIgnoreCase`.
   - Listing errors become `ListingFailed` entries.
2. **Statistics**: `report.SetSourceStatistics(subdirectories)` (all listed subdirectories, the root excluded).
3. **Select**: `MirrorDirectoryScanner.SelectDirectoriesToMirror(...)`.
   - Directories excluded by the options or by design are **not processed and not counted**.
   - They are registered in the report with their reason.
4. **Progress maximum** = selected count − 1 (the source root is processed but never counted).
5. **Per directory**:
   - Increment the progress (except for the root).
   - Junctions and symbolic links go through `MirrorLink` + `RegisterLinkResult`.
   - Real directories: create, set the attributes, call `report.AddMirrored`, and queue the timestamps.
6. **Per file**:
   - Hidden files are skipped (Excluded) when the option is disabled.
   - File symbolic links and hard links are mirrored as links.
   - Every other file becomes a dummy file: replaced or kept according to *Overwrite*; attributes; timestamps through `Files.SetTimestampsUtc`; `report.AddMirrored`.
7. **After the loop** (also when aborted): `Main.ApplyDirectoryTimestamps`, in reverse order (deepest first).
8. **UI thread**: `RunWorkerCompleted`.
   - Enables *Details...* first, then calls `ShowMirrorResult`: `report.Complete`, short text, color state.
   - Then the message box: aborted / failed / question with summary (only when the report has problems) / success.

Progress values are shared with the UI thread through `Interlocked`/`Volatile`. A 100 ms timer (`TimerProgress`) refreshes the UI. Never report progress per file.
