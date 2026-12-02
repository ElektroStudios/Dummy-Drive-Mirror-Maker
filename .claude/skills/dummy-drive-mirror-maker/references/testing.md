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

The user wants **zero warnings** in the test run, skipped tests included. Prefer a valid test that adapts to the environment over `Assert.Inconclusive`. Never weaken assertions, simulate a pass or remove a test just to hide a missing prerequisite. Report inconclusive/skipped tests separately.

> Known debt: `LinkFactory.CreateSymbolicLinkOrInconclusive` still calls `Assert.Inconclusive`
> when the user cannot create symbolic links (no elevation and no Developer Mode). If you touch
> symbolic link tests, discuss with the user how to make them always run (e.g. requiring
> Developer Mode on the test machine).

## Running

Run the following from the repository root using Windows PowerShell or PowerShell 7 on Windows. These paths refer to the `.claude` copy, the one Claude loads; the `.agents` copy (Codex) holds identical scripts.

```powershell
& '.\.claude\skills\dummy-drive-mirror-maker\scripts\Test-VbprojRegistration.ps1' -NoPause
& '.\.claude\skills\dummy-drive-mirror-maker\scripts\Invoke-Verification.ps1' -NoPause
```

- The first command is a static registration check. It can also run under PowerShell 7 on non-Windows systems; it does not compile or run project code. Inspect XML manually if PowerShell is unavailable.
- The second command requires Windows, Visual Studio MSBuild (on PATH or discovered via vswhere), the .NET SDK, .NET Framework 4.8 reference assemblies and restored/restorable dependencies. It verifies source registration, builds the actual solution and runs the MSTest project. Use `-Configuration Release` when appropriate. It fails when any test fails, when no test runs, and also when a test ends inconclusive or not executed: an inconclusive symbolic-link test (no Developer Mode or elevation) is reported with its own counter, never counted as a pass.
- Run build/restore/tests only when allowed by the user's task and environment. Do not bypass execution policy or request elevation solely to perform verification; use the permitted execution method or report the restriction.
- Linux/macOS: WinForms, junctions, ACLs and DWM runtime tests require Windows. A scratch build is optional only if compatible tooling and reference assemblies are actually available; it cannot substitute for the real solution build or prove runtime behaviour. Report checks performed, exit codes, test counts and anything not run. Do not install dependencies or SDKs unless authorized or clearly within the permitted task.
- Use isolated temporary directories and safely remove links themselves rather than traversing link targets. Never use a user's real source/destination drive as a test fixture.
