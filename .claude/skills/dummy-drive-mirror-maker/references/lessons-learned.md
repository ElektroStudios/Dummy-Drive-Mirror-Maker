# Lessons learned (regression list)

Every row was a real bug or a correction from the user. Do not reintroduce any of them.

## Mirror engine

| Symptom | Root cause | Rule now |
|---|---|---|
| `C:\Data2` rejected as a subfolder of `C:\Data` | Prefix comparison of strings | `MirrorRules.IsDescendantOf` compares whole path segments, case-insensitively. |
| `D:\Recycled Photos` silently skipped | Name-prefix match against system folders | Exact names, only at a volume root. |
| Contents of ignored links/hidden directories still mirrored | The listing included their descendants | The scanner does not descend into them. |
| Mirror of a mirror: "8 directories ignored" | `AllDirectories` search entered junctions; legacy junctions deny listing, mirrored ones do not | `MirrorDirectoryScanner` never enters reparse points. |
| UNC paths broken | Wrong long path prefix | `\\?\UNC\` for UNC paths, and only when ≥ 248 chars. |
| `\\?\` shown in messages | Prefix added to every path | Prefix only when needed; always removed for display (not inside `Exception.Message`). |
| Re-running a mirror failed on existing junctions/symlinks | No idempotency | `DecideLinkAction` → `Skip` for an identical link. Hard links were checked too. |
| Overwrite unchecked still asked questions and modified files | The option only chose keep/replace inside a question | Overwrite on = replace silently; off = keep untouched silently. |
| Read-only destination files could not be overwritten | Attribute not cleared | Clear read-only before replacing. |
| "Sharing violation" with Explorer open on the destination | .NET Framework timestamp setters do not share read access | `Files.SetTimestampsUtc`. |
| Directory timestamps lost | Set before creating the children | Applied at the end, deepest first. |
| Crash at the end with > 100 directories and no files / freeze when aborting at the end | Worker completion and synchronisation bugs in `ElektroBackgroundWorker` | `OnDoWork` always signals in `Finally`; `Pause` accepts the Paused state. |

## Progress and report

| Symptom | Root cause | Rule now |
|---|---|---|
| Bar half full, text "(100%)" | Progress incremented only for processed directories; "100%" hard-coded | Increment every processed directory; real `#%`. |
| Ignored files not reported | Only directories were counted | `MirrorReport` registers files and directories. |
| 3,294 directories vs 3,285 in Explorer | Root counted, and excluded items counted | Root not counted; excluded items removed before counting. The report shows the source statistics (links, hidden). |
| Unchecked junctions/symlinks turned the bar yellow and showed a warning | Exclusions chosen by the user treated as warnings | Category **Excluded** is informational only. |
| "1 directory and 0 files were ignored" | Zero parts printed | `GetSummary` omits zeros, singular/plural. |
| Summary text overflowed the progress bar | Long summary appended | Short suffixes only; a test checks the text fits. |
| Bar kept the old value/color after clicking *Build Mirror* | Native bar ignores value changes in Paused/Error | Reset the state, then the value, then `Update()`. |
| *Details...* disabled after a clean success or an abort | Enabled only when the report had entries | Enabled first thing in `RunWorkerCompleted`, always. |
| Yellow bar unreadable | Saturated yellow with white text | Mustard color + 1 px text outline in dark. |
| Report without the copied items | Never implemented, user expected it | The report lists every mirrored item. |
| Fresh report test failed after adding the outcome | Test not updated after a model change | Update every affected test in the same change. |

## UI

| Symptom | Rule now |
|---|---|
| Huge "ABORT" button | Regular `ActionButton` in the bottom row. |
| Window freezes 5–10 s while mirroring | A `ReportProgress` call per file flooded the UI thread; refresh with a 100 ms timer instead. |
| New option checkboxes stayed enabled during the mirror | Disable all `ThemedCheckBox` generically. |
| Toggle always said "Dark theme" | Separate `CheckedText`/`UncheckedText`. |
| Dark contrast 4.26 < 4.5 | Darkened accent color; contrast tests. |
| Status bar icon disappeared with long paths | `CompactPath` + tooltip. |
| Plain *Details* button | `ActionButton` Secondary with its own glyph. |
| Numbers like `3294` | en-US `N0`: `3,294`. |

## Process

- Removing a field or feature: also remove its resets and usages (e.g. the unused `progressPercent`).
- If a user report contradicts the inspected code, an outdated executable is one possible explanation, not a proven cause. Check configuration, version, call paths and timing; use a form-level test when feasible.
- Never state as done something you did not do; never blame the user for a feature that never existed.
- Unverified theories (e.g. why Explorer counts differently) are labelled as hypotheses, with the way to confirm them.
