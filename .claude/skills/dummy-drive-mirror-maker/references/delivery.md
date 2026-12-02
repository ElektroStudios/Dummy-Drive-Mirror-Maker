# Delivery: changelog, version, packaging, commit

## Changelog (`Docs/CHANGELOG.md`)

- Update it **only** for behavioural changes, visual/UI changes or bug fixes. Test-only and refactor-only changes do not need it, except the line "Added a unit test project".
- Format:
  - `## vX.Y *(current)* 🆕` with `#### 🛠️ Fixes:` and `#### 🌟 Improvements:` sections;
  - one line per item, starting with ` - `;
  - each line explains the user-visible effect, not the code.
- **While the current release changes remain uncommitted**, update the same version entry rather than stacking contradictory entries. Confirm the baseline using read-only Git inspection when available. Do not create or amend a commit unless explicitly authorized; if the baseline is unavailable, state that limitation and do not guess.
- When a **new** version is added, bump `AssemblyVersion` and `AssemblyFileVersion` in `My Project/AssemblyInfo.vb` too. Check and update genuinely affected release metadata within the task scope. Do not change unrelated CI or packaging settings.

## Files

- Line endings CRLF.
- `.vb` and `.vbproj` files in UTF-8 **with BOM**. Keep the encoding of any other file you edit.
- Binary resources (images) are copied as they are.
- New main-project files are registered in the `.vbproj` (`scripts/Test-VbprojRegistration.ps1`).

## Packaging (when the user asks for a ZIP)

- By default a requested cumulative release ZIP contains the relevant modified and new files since the agreed baseline, in their repository paths. Explicit requests for only the current changes or another scope take precedence. Do not silently include unrelated user changes. If no reliable baseline is available, package only verified changes and state the limitation. List any deletions/renames separately.
- No `bin/`, `obj/` or test output.
- Name: `Dummy-Drive-Mirror-Maker_vX.Y.zip`.

## Commit message (included when delivering code unless the user requests otherwise)

- Title in English, imperative, with the version: `vX.Y: <summary>`. For example: `v1.4: Redesign UI with light/dark themes, add unit tests and fix mirror bugs`.
- The body is in English, grouped as `UI`, `Mirror` and `Tests`, with one line per change, wrapped at about 72 columns. When the commit is cumulative, rewrite the body so it describes the final state.
- Never commit or push unless the user explicitly authorizes it.

## Final reply checklist (in Spanish)

1. One sentence on what was done.
2. Root cause of each reported problem, and the decision taken (with alternatives when they matter).
3. What was **not** verified (e.g. tests not executed in this environment), and how the user can verify it.
4. Commit title and body.
5. One concrete way to test the change manually, if useful.
