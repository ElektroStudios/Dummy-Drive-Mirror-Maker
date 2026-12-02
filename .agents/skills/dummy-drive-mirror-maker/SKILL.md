---
name: dummy-drive-mirror-maker
description: Mandatory project skill for Dummy Drive Mirror Maker (DDMM), a VB.NET WinForms app on .NET Framework 4.8 that mirrors a directory tree as zero-byte dummy files, with an MSTest test project. Use it for any work on this repository - developing, fixing, reviewing, refactoring, testing, theming the UI, updating the changelog, packaging or writing commit messages - and whenever the user reports a bug or a UI problem in this app.
---

# Dummy Drive Mirror Maker (DDMM)

The app mirrors a source directory (or a whole drive) into a destination directory: same tree,
same names, but every file is an empty (0 bytes) dummy file. Optional behaviours: attributes,
timestamps, hidden items, symbolic links, directory junctions, hard links, overwriting.

The repository owner (Amo) writes to you in **Spanish**: always answer in Spanish.
Code, comments, XML documentation, UI strings, commit messages and the changelog are in **English**.

## Mandatory reading

Read only what the task needs, but read it **before** changing code in that area:

| Task area | Reference |
|---|---|
| Where things are; the mirror pipeline | [references/architecture.md](references/architecture.md) |
| Options, exclusions, links, timestamps, long paths, the report | [references/mirror-semantics.md](references/mirror-semantics.md) |
| Layout, themes, progress bar, status bar, buttons | [references/ui-and-theming.md](references/ui-and-theming.md) |
| Unit tests (MSTest 4) and their pitfalls | [references/testing.md](references/testing.md) |
| Bugs already fixed and their root causes (regression list) | [references/lessons-learned.md](references/lessons-learned.md) |
| Changelog, version, packaging, commit message | [references/delivery.md](references/delivery.md) |

## Coding standard (non-negotiable)

- `Option Strict On`, `Option Explicit On`, `Option Infer Off`. Every variable explicitly typed, every conversion explicit.
- Full XML documentation (`'''`) in English on every member, and `#Region` blocks, following the style of the surrounding file.
  - Never an empty multi-line XML section: an empty section goes on one line.
  - `<exception>` tags grouped, without blank `'''` lines between them.
  - Blank `'''` lines have no trailing space.
- String interpolation (`$"..."`), never `&` concatenation, not even to split a long line.
- No recursion. Walk trees iteratively with `Stack`/`Queue`, as `MirrorDirectoryScanner.ListDirectories` does.
- Fail-fast. Never write a silent null check that hides a problem: throw `ArgumentNullException`, `ArgumentException`, `InvalidOperationException`, etc. A `Select Case` over an enum ends with `Case Else` → `Throw`.
- `Thread.CurrentThread.Join(0)` inside every loop over `GetFiles`/`GetDirectories`/`Enumerate*` results.
- `<Flags>` enums use bit-shift values (`1 << 0`, `1 << 1`, ...).
- `.ConfigureAwait(False)` on every `Await`.
- Analyzer warnings are fixed in the code, never suppressed or disabled.
- Prefer `Friend Shared` pure functions for any decision logic, so it can be unit-tested (`InternalsVisibleTo("Dummy Drive Mirror Maker.Tests")` is already in `AssemblyInfo.vb`).

## Workflow for every change

1. **Reproduce the reasoning before coding.** For a reported bug, find the root cause in the code and explain it. Do not patch the symptom.
   - When the user's observation contradicts the current code, first ask yourself whether they ran an outdated executable (Debug vs Release output, not rebuilt). Then add a test that proves the current behaviour on the real `Main` form.
2. **Check the regression list** in `references/lessons-learned.md`. Never reintroduce a fixed bug.
3. **Implement**:
   - Register every new `.vb` file of the main project in `Dummy Drive Mirror Maker.vbproj`. It is an old-style project with explicit `<Compile Include>` entries, and forms need `<SubType>Form</SubType>`. The test project is SDK-style and globs its files.
   - Run `scripts/Test-VbprojRegistration.ps1` to verify the registration.
4. **Clean up what you replaced.** Delete unused fields, methods, messages and their resets. Search for the old names before finishing.
5. **Tests.** Add or update tests for every behaviour change and every bug fix, including a regression test named after the bug. See `references/testing.md`.
6. **Verify.**
   - On Windows, run `scripts/Invoke-Verification.ps1 -NoPause` (build + tests).
   - Where tests cannot run (e.g. a Linux sandbox), build what you can and **say clearly which tests were not executed**. Never claim that unexecuted tests passed.
7. **Changelog and version.** Follow `references/delivery.md`: the same version while the user has not committed, and a version bump in `AssemblyInfo.vb` when a new version is added.
8. **Deliver** the cumulative changes with an English commit title and body. Never commit or push unless explicitly authorized.

## Communication rules learned the hard way

- Never claim something that is not true in the delivered code ("I removed X", "the text now says Y"). Re-read the final code before describing it.
- If the user believes you removed a feature that never existed, say so plainly and add it if it is wanted.
- Present a diagnosis you could not verify as a **hypothesis**, together with the way to confirm it (e.g. the source statistics of the report). Do not present it as a fact.
- When the user asks for one thing ("algo como ' - copied with errors'"), keep their intent but use your judgement on details, and say what you decided and why (e.g. warnings vs errors).
- Every reply that delivers code includes: root causes, decisions, what was not verified, and the commit title and body.
