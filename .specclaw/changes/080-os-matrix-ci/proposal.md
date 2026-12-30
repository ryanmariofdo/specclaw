# Proposal: Windows, macOS and Linux checks in CI

**Created:** 2026-12-28
**Status:** ✅ Approved

## Problem

CI (`.github/workflows/ci.yml`) runs on Linux only. specclaw was mostly developed on macOS, so
Windows contributors find portability errors (line endings, path separators, text encoding) one
at a time, by hand. Nothing checks that a new command works on every OS, or has a test at all.

## Proposed Solution

1. Run the existing test job on `ubuntu-latest`, `windows-latest` and `macos-latest`
   (GitHub-hosted runners). Windows uses Git Bash.
2. One OS failing must not cancel the others, so each run shows every failure.
3. **Warn first:** Windows and macOS show red when they fail, but are not required checks.
4. Add one small check that fails when a new `bin/` command has no test mentioning it.
   Commands already untested today go on an allow-list.

## Scope

### In Scope
- The OS matrix for the test job in `ci.yml`.
- Runner setup needed per OS (jq, bash 4+ on macOS, Python packages).
- The new-command test check.
- A list of what fails on Windows and macOS in the first run.

### Out of Scope
- Fixing the failures that list shows (follow-up changes).
- Making the checks block merging (a repository setting for maintainers).
- Plain PowerShell or `cmd` support.
- The ShellCheck and manifest jobs (Linux is enough).

## Impact

- **Size:** architectural (spike / bounded / architectural). It adds a rule every new command must meet.
- **Files affected:** 3–5 (estimated)
- **Complexity:** medium (small / medium / large)
- **Risk:** low (low / medium / high). CI only; no product code changes. Windows runs may be slow.

## Open Questions

- Do the maintainers accept "warn first"? When should Windows and macOS become required?
- macOS: install bash 4+ (proposed), or also support the stock bash 3.2?
- Merge `specclaw/windows-review-test-fixes` first? It may remove some known Windows failures.
- Is "a test mentions the command" enough for step 4?

---

**To proceed:** Review this proposal and approve to begin planning.
