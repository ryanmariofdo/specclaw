# Verify Report: 073-windows-review-tests

**Verdict:** PARTIAL — AC-3 (Linux/macOS unchanged) could not be run here; every other AC is met
**Head:** 7ba6502 (5 task commits on top of PR #144's branch, c2fcae9)
**Code Review:** APPROVED_WITH_NOTES on the first four commits; findings resolved (see review-report.md)
**Review loop:** CLEAN — 7 rounds, final pass opus at 7ba6502, 0 blocker / 0 major / 3 minor
**Tested on:** Windows 11, Git Bash only. Linux/macOS not run.

## Acceptance criteria

- **AC-1** met — `bash plugins/specclaw-review/tests/run-review-tests.sh` in a clean checkout of the committed branch: "All specclaw-review tests passed." 113 PASS, 0 FAIL, no tracebacks, no `PYTHONUTF8` set. The 10 failures seen before the change are gone.
- **AC-2** met — check "073 AC-2 rules prints the rulebook when stdout is a cp1252 pipe": passes on the new code and fails on the old (`UnicodeEncodeError` on the arrow).
- **AC-3** NOT VERIFIED — Linux/macOS pass count. Reasoned: `cygpath` is guarded, and the stdin/stdout settings are no-ops where already UTF-8. CI is the check.
- **AC-4** met — all 21 version fields are 0.9.19. PR #144 holds 0.9.18, so this branch needs a rebase and a fresh bump once #144 merges.
- **AC-5** met — three checks ("073 AC-5": recall hook with a `café` path, MCP server with a non-ASCII request, MCP server with a bad byte then a valid request) pass on the new code; the old code reports "recall unavailable" and dies with `UnicodeDecodeError`.

## Notes

- This branch is based on `windows-test-portability` (PR #144) on purpose: the AC-19/AC-22 stub backend hangs without #144's UTF-8 write in `call_backend`. The PR cannot merge before #144.
- The final review pass needed four tries: the Opus model service refused the request intermittently (`reasoning_extraction`), not a finding about the code.

## Follow-ups (minor, not done)

- The recall hook sets stdin inline, a copy of `utf8_streams()`; it imports `review_core` lazily on purpose. Could share one helper.
- `verdict --head` still prints OS-native separators; the test normalises. `specclaw-presets` prints `/`.
- `git()` decodes with `errors="replace"` and `find_root()` with `surrogateescape` (#144 code): one policy for path-bearing output.
- `specclaw-presets` stderr still gets CRLF on Windows (#144 code).
- `mcp/server.py` hard-codes serverInfo version 0.8.2 (pre-existing).
