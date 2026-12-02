# Dummy Drive Mirror Maker

VB.NET WinForms application (.NET Framework 4.8) that mirrors a directory tree
as zero-byte dummy files, with an MSTest unit test project.

## Mandatory Project Skill

Always use the `dummy-drive-mirror-maker` skill when
developing, reviewing, modifying, refactoring, testing,
documenting or releasing this application.

### Agent-specific skill resolution

Load the skill from the directory appropriate to the
current agent environment:

- OpenAI Codex:
  `.agents/skills/dummy-drive-mirror-maker/SKILL.md`

- Anthropic Claude:
  `.claude/skills/dummy-drive-mirror-maker/SKILL.md`

- Other agents:
  Prefer their native skill discovery mechanism.
  Otherwise, use the `.agents/skills/` version.

Load only one version of the skill.
Do not merge or simultaneously load provider-specific
versions of the same skill.

Resolve all reference documents and scripts relative
to the selected skill directory.

## General Requirements

- Preserve existing functionality and avoid regressions.
  The regression list is in the skill (`references/lessons-learned.md`).
- Repository-specific conventions take precedence over
  general-purpose coding skills.
- Explicit user instructions take precedence over skill defaults.
- Answer the user in Spanish. Code, comments, XML documentation,
  UI strings, commit messages and the changelog are in English.
- Register every new source file of the main project in its
  old-style `.vbproj` (the test project is SDK-style and globs its files).
- Never commit or push changes unless explicitly authorized.
- Report actual verification results and limitations.
- Never claim that unexecuted tests have passed. The tests need Windows
  (WinForms, junctions, ACLs, DWM); in other environments, say they were not run.
