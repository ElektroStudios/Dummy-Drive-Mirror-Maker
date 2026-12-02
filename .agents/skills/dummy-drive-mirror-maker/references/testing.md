# Testing (MSTest 4.x, net48)

## Layout

One file per area:
- `MirrorRules*Tests`, `MirrorLinkTests`, `MirrorDirectoryScannerTests`, `MirrorReportTests`, `TimestampTests`;
- `JunctionAndHardLinkTests`, `ReparsePointTests`, `FileDirSearcherTests`;
- `ElektroBackgroundWorkerTests`, `ElektroProgressBarTests`;
- `ThemeManagerTests`, `CustomControlsTests`, `GraphicsHelperCompactPathTests`;
- `MainFormTests`, `UIMessagesTests`.

Helpers are in `Infrastructure/`:
- `TemporaryDirectory`: `CreateDirectory`, `CreateFile`, `Combine`, `FullPath`, deleted on dispose;
- `LinkFactory`: `CreateJunction`, `CreateSymbolicLinkOrInconclusive`.

Tests use real temporary directories and real links. The file system is the system under test.

## What every change needs

- **Bug fix:** a regression test whose name or comment says what used to fail.
- **Option-dependent behaviour:** a `DataRow(True)`/`DataRow(False)` pair. Example: *with "Mirror directory junctions" disabled, the selected directories do not include junctions, and the junction is reported as `JunctionNotMirrored`*.
- **UI behaviour:** test it on a real `New Main()` (inside `Using`), calling `Friend` methods such as `ShowMirrorResult`, `SetPreMirrorValues` or `SetInputControlsEnabled`. Example checks: the button is enabled, `State` is Normal, the text fits.
- **New message in `UIMessages`:** update the exact `ExpectedMessageCount` and the `NameOf` list.
- **New palette color:** add a contrast test (≥ 4.5:1, or the outline color when the palette draws an outline).
- **New `MirrorSkipReason`:** add category and description rows, plus the "all reasons have a category/description" loop.

## MSTest 4 / VB.NET pitfalls

- Use `Assert.ThrowsExactly(Of T)(...)`. The lambda must be an expression:
  - `Sub() obj.Method()` or `Function() New Foo(...)`;
  - **not** `Sub() Dim x As New Foo(...)`, which does not compile.
- `DataRow` cannot pass `Nothing` for a value parameter. Write separate tests for null arguments.
- Public test methods cannot take `Friend` enum parameters. Pass `Integer` with `CInt(...)` in the `DataRow` and `CType` back inside the test.
- Name clashes:
  - `EventArgs` → `System.EventArgs`;
  - `ProgressBarState` → qualify `DevCase.UserControls.Enums.ProgressBarState` (it can be ambiguous with other imported namespaces, or not imported at all);
  - `ComponentModel.X` → `System.ComponentModel.X`.
- On a class that has a `Count` property in scope, `list.Count(predicate)` fails (BC32016). Use `Enumerable.Count(list, predicate)`.
- `Form.ActiveForm` is shadowed by a parameter named `form`. Name such parameters `targetForm`.
- Culture-dependent assertions: use numbers with at least 5 digits (`12,345`), because ICU and NLS grouping differ for 4 digits. Set and restore `Thread.CurrentThread.CurrentCulture` in `Try/Finally`.
- The DateTime custom format `HH.mm.ss` is culture-safe; `:` and `/` are not.

## Warnings policy

The user wants **zero warnings** in the test run, skipped tests included. Prefer a test that adapts
to the environment over `Assert.Inconclusive`.

> Known debt: `LinkFactory.CreateSymbolicLinkOrInconclusive` still calls `Assert.Inconclusive`
> when the user cannot create symbolic links (no elevation and no Developer Mode). If you touch
> symbolic link tests, discuss with the user how to make them always run (e.g. requiring
> Developer Mode on the test machine).

## Running

- Windows: `scripts/Invoke-Verification.ps1 -NoPause` from the repository root (MSBuild via vswhere + `dotnet test --no-build`).
- Linux sandboxes can compile both projects with the .NET SDK, using scratch projects that glob the sources, but **cannot run** the tests: WinForms, junctions, ACLs and DWM are Windows-only. Say so in the reply.
