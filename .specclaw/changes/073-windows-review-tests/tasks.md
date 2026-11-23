# Tasks: specclaw-review works and tests pass on Windows (Git Bash)

**Change:** 073-windows-review-tests
**Created:** 2026-11-23
**Total Tasks:** 5

## Summary

Fix the CLI's output encoding, then the test's path handling, then the hook and MCP server input, then bump.

## Tasks

### Wave 1 — Fixes

- [x] `T1` — `specclaw-review` writes UTF-8 on every OS, plus a check that `rules` survives an ASCII-only codec (AC-1, AC-2)
  - Files: plugins/specclaw-review/bin/specclaw-review, plugins/specclaw-review/tests/run-review-tests.sh
  - Estimate: small
  - Kind: impl
- [x] `T2` — Test: Windows-form `$TMP` for the recall hook's `cwd` and the stub backend (AC-1)
  - Files: plugins/specclaw-review/tests/run-review-tests.sh
  - Estimate: small
  - Kind: test
- [x] `T3` — Test: normalise path separators in the `verdict --head` compare (AC-1)
  - Files: plugins/specclaw-review/tests/run-review-tests.sh
  - Estimate: small
  - Kind: test

- [x] `T4` — Recall hook and MCP server read stdin as UTF-8, via one shared helper in `review_core` (AC-5)
  - Files: plugins/specclaw-review/lib/review_core.py, plugins/specclaw-review/bin/specclaw-review, plugins/specclaw-review/hooks/recall, plugins/specclaw-review/mcp/server.py, plugins/specclaw-review/tests/run-review-tests.sh
  - Estimate: small
  - Kind: impl

### Wave 2 — Release

- [x] `T5` — Bump plugin versions (AC-4)
  - Files: plugins/*/.claude-plugin/plugin.json, plugins/*/.codex-plugin/plugin.json, .claude-plugin/marketplace.json
  - Estimate: small
  - Kind: config
  - Depends: T1, T2, T3, T4

---

## Legend

- `[ ]` Pending
- `[~]` In Progress
- `[x]` Complete
- `[!]` Failed
- `[>]` Deferred
