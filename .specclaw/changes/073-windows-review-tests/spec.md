# Spec: specclaw-review works and tests pass on Windows (Git Bash)

**Change:** 073-windows-review-tests
**Created:** 2026-11-23
**Status:** 🟡 Draft

## Overview

`plugins/specclaw-review/tests/run-review-tests.sh` fails 10 checks on Windows Git Bash, on an unmodified
`main`. Four causes, each reproduced:

1. `specclaw-review rules` raises `UnicodeEncodeError` printing the rulebook (it contains `→`): Windows pipes
   default to cp1252. Clears AC-1 (rulebook order), AC-21, AC-8. **Product bug.**
2. The recall-hook tests send `$TMP` (`/tmp/tmp.x`) as JSON `cwd`; Windows Python reads it as `C:\tmp\...`.
   Clears AC-1 plan, AC-1 Skill call, AC-1 lean change, AC-2 no lessons.
3. The stub backend is written into `config.yaml` as `python3 /tmp/tmp.x/stub.py`; Windows Python cannot
   open it. Clears AC-19 and AC-22.
4. `verdict --head` exits 0 but prints its round-file path with backslashes; the test expects `/`.
   Clears 064 AC-1. (CI runs the command on Linux only, so test-side is enough.)

## Requirements

### Functional Requirements

- **FR-1** `specclaw-review` (CLI), the recall hook and the MCP server use UTF-8 for stdin, stdout and stderr on every OS, through one helper in `review_core` that each entry point calls.
- **FR-2** The test hands a Windows-form path (`cygpath -m`, else unchanged) to Windows programs wherever the
  path is text: the recall hook's JSON `cwd` and the stub backend command in `config.yaml`.
- **FR-3** The test compares `verdict --head` output after normalising `\` to `/`.

### Non-Functional Requirements

- **NFR-1** No behaviour change on Linux/macOS (`cygpath` guarded; stdout already UTF-8 there).
- **NFR-2** No new dependency.

## Acceptance Criteria

- **AC-1** On Git Bash, `bash plugins/specclaw-review/tests/run-review-tests.sh` reports 0 failures
  (10 → 0), with no `PYTHONUTF8` set.
- **AC-2** `specclaw-review rules` exits 0 when stdout is forced to an ASCII-only codec
  (`PYTHONIOENCODING=cp1252`, `PYTHONUTF8=0`); a new check in the suite asserts it and fails on the old code.
- **AC-3** On Linux/macOS the suite's pass count is unchanged. **Not verifiable locally**; CI is the check.
- **AC-4** Plugin versions are bumped (R1).
- **AC-5** The recall hook finds a project under a non-ASCII path, and the MCP server survives a non-ASCII request, when stdin is forced to cp1252; new checks assert both and fail on the old code. (Added after the final review pass found it: a Windows user with `é` in the path got "recall unavailable".)

## Approach

One product decision: set the encoding once per entry point, through one helper (`utf8_streams`), so every
subcommand is covered (not per `print`). The recall hook sets stdin inline: it imports `review_core` only when a
prompt matches, and must stay light for every other prompt. Everything else is test-side path handling.

File map:
- `plugins/specclaw-review/lib/review_core.py` — `utf8_streams()` helper; called by `bin/specclaw-review`, `hooks/recall` and `mcp/server.py` (FR-1).
- `plugins/specclaw-review/tests/run-review-tests.sh` — `TMPW`, the recall `cwd` and stub backend, the
  `verdict --head` compare, and the AC-2 check (FR-2, FR-3).
- `plugins/*/.claude-plugin/plugin.json`, `plugins/*/.codex-plugin/plugin.json`, `.claude-plugin/marketplace.json`
  — version bump.

## Edge Cases

- `cygpath` absent (Linux/macOS): `TMPW` falls back to `$TMP`, so nothing changes there.
- A stdout that is not a text stream (some embedders) would lack `reconfigure`; the CLI always runs as a script,
  so `sys.stdout` is a real text stream.
- PR #144 bumps the same version fields: after it merges, this branch needs a rebase and one fresh bump.
