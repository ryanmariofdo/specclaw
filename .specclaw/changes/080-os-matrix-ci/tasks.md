# Tasks: Windows, macOS and Linux checks in CI

**Change:** 080-os-matrix-ci
**Created:** 2026-12-28
**Total Tasks:** 3

## Summary

Add the command check, add the OS matrix, then record the first run.

## Tasks

### Wave 1 — Command check

- [x] `T1` — Add the command coverage check and its note (AC-6, AC-7)
  - Files: `plugins/specclaw/tests/run-command-coverage-tests.sh`, `plugins/specclaw/tests/command-coverage-allowlist.txt`, `plugins/specclaw/CLAUDE.md`
  - Estimate: small
  - Kind: test
  - Context: 58000

### Wave 2 — OS matrix

- [x] `T2` — Run the test job on three OSes and register the new check (AC-1 to AC-5)
  - Files: `.github/workflows/ci.yml`
  - Estimate: medium
  - Kind: config
  - Context: 35000
  - Depends: T1

### Wave 3 — First run

- [x] `T3` — Run CI on the fork and record what fails (AC-8)
  - Files: `.specclaw/changes/080-os-matrix-ci/first-run.md`
  - Estimate: small
  - Kind: docs
  - Context: 27000
  - Depends: T2
  - Notes: needs a push and a pull request inside the fork; ask before both.

---

## Legend

- `[ ]` Pending
- `[~]` In Progress
- `[x]` Complete
- `[!]` Failed
