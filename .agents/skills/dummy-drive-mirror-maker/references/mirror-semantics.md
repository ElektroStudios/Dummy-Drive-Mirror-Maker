# Mirror semantics

## Options

| Option | Enabled | Disabled |
|---|---|---|
| Preserve file attributes | Attributes copied (not for a volume root). | Default attributes. |
| Preserve date stamps | Creation/access/write times copied. | Current times. |
| Mirror hidden files and folders | Hidden items mirrored. | Hidden items **excluded** (informational), with all their contents. The source root is always mirrored, even if hidden (drive roots are hidden). |
| Mirror symbolic links | Mirrored as a new symbolic link with the **same name** and the **same original target**. | Excluded (informational). |
| Mirror directory junctions | Mirrored as a new junction to the same target. | Excluded (informational). |
| Mirror hard links | All names of one source file become hard links of a single dummy file. | Nothing is ignored: every name becomes an independent dummy file. |
| Ignore security access exceptions | Access-denied items are skipped without asking (`AccessDenied`, an error in the report). | The user is asked. |
| Overwrite destination files | Existing destination files are replaced **without asking**; no question about existing directories. | Existing destination items are **kept fully untouched** (content, attributes, timestamps); no question either (`DestinationItemKept`, informational). |

Volume mount points are never mirrored (warning). The recycle bin and `System Volume Information`
are always excluded (informational), and only at the root of a volume. A user folder named
`D:\Recycled Photos` must not be excluded.

## Report categories (`MirrorReport.GetReasonCategory`)

| Category | Reasons | Effect |
|---|---|---|
| Excluded | `HiddenItem`, `SymbolicLinkNotMirrored`, `JunctionNotMirrored`, `DestinationItemKept`, `SystemDirectory` | Informational only: green bar, no question, listed in *Details*. **The user decided it.** |
| Warning | `VolumeMountPoint` | Yellow bar, question at the end. |
| Error | `Error`, `AccessDenied`, `ListingFailed`, `TimestampsNotApplied` | Red bar, question at the end. |

Every new `MirrorSkipReason` needs:
- a category in `GetReasonCategory`;
- a description in `GetReasonDescription` that names the option involved;
- a test row for both.

The report also keeps every successfully **mirrored** directory and file, links with their target.
Never drop this list.

`GetSummary()` counts only warnings and errors, omits the zero parts, and uses singular and plural
forms (`"1 directory and 3 files could not be mirrored"`).

## Counting

- Explorer's "Contains: N folders" does not count the folder itself, so the progress never counts the source root.
- The progress counts **every processed** subdirectory, mirrored or failed. Each one is incremented at the start of its iteration, before any `Continue For`; otherwise the bar never reaches its end.
- Excluded directories are removed **before** counting.
- `ElektroProgressBar.Maximum` must be ≥ 1 (a source without subdirectories). When the operation completes, set `Value = Maximum`.

## Links

`MirrorRules.DecideLinkAction(exists, isLink, isDirectory, isIdentical, overwrite)`:

| Destination | Result |
|---|---|
| Does not exist | `Create` |
| Identical link (same kind, same target) | `Skip` (re-running a mirror must not fail) |
| Different link or a regular file | `Replace` if overwrite, else `Keep` |
| Regular directory | `Conflict` (throw `IOException` with the unprefixed path) |

`Main.RegisterLinkResult` maps `Create`/`Replace`/`Skip` to `AddMirrored`, and `Keep` to `DestinationItemKept`.

Junction targets are read with a **zero-access** handle (`desiredAccess:=0`). The legacy junctions
(`Documents\My Music`, ...) deny `FILE_READ_DATA`.

The scanner never descends into reparse points. Otherwise the contents of link targets are listed
as part of the source, a mirror of a mirror reports phantom ignored directories, and loops are possible.

## Timestamps

- Never use `File/Directory.SetCreationTime`, `SetLastWriteTime` or the `FileSystemInfo` setters. In .NET Framework they open directories with write access **without sharing read access**, and fail with a sharing violation when Windows Explorer shows that folder (or a child: the navigation pane watches the parents).
- Use `DevCase.Core.IO.Tools.Files.SetTimestampsUtc(path, creationUtc, accessUtc, writeUtc)`. It opens once with `FILE_WRITE_ATTRIBUTES`, share read/write/delete and `FILE_FLAG_BACKUP_SEMANTICS`, then calls `SetFileTime`. Pass the `*Utc` values.
- Directory timestamps are applied **after** the loop, deepest first, because creating children updates the parent's last write time. Failures become `TimestampsNotApplied`.

## Long paths

- Add the `\\?\` prefix (or `\\?\UNC\`) only when the length is ≥ `MirrorRules.LongPathThreshold` (248). Normalise `/` to `\`.
- Paths in message boxes, the report, the status bar and tooltips **never** show the prefix: use `MirrorRules.RemoveLongPathPrefix`. `Exception.Message` is shown as is, without editing.
- Path comparisons are case-insensitive (`ArePathsEqual`, `IsDescendantOf`), and `C:\Data2` is not inside `C:\Data`.
