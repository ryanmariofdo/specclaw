# Code Review Report: 073-windows-review-tests

**Reviewed:** 2026-11-23
**Model:** claude-sonnet-5-5
**Verdict:** APPROVED_WITH_NOTES

## Summary

2 findings: 0 BLOCK, 0 WARN, 2 NOTE

Scope: commits a677171, d8370fc, 962ed11, c6656ec (`git diff c2fcae9..HEAD`). design.md absent, skipping D8. D9: all touched files are in the `Files:` lists of T1-T4.

## Findings

### [NOTE] plugins/specclaw-review/bin/specclaw-review:28-29 — Correctness (edge case)
**Problem:** `for _s in (sys.stdout, sys.stderr):` / `    _s.reconfigure(encoding="utf-8")`. If fd 1 or 2 is closed, or the interpreter is `pythonw`, `sys.stdout` is `None` and this raises `AttributeError` before `main()` runs. Reproduced with `python3 -c 'import sys;sys.stdout=None; sys.stdout.reconfigure(encoding="utf-8")'`. Before this change a command that prints nothing would still have worked in that case. No caller does this: the `specclaw-pr` and `done-guard` call sites use `2>/dev/null` and `2>&1`, never a closed fd, and the spec already notes that the CLI always runs as a script. The `mcp/server.py` server imports `review_core` and not the CLI, so it is unaffected and also unchanged.
**Suggestion:** Optional: `for _s in (sys.stdout, sys.stderr): _s and _s.reconfigure(encoding="utf-8")`. Skip it if a closed stdout is not a supported mode.

### [NOTE] plugins/specclaw-review/tests/run-review-tests.sh:475 — Test quality
**Problem:** The 073 AC-2 check only asserts exit 0 (`'PYTHONIOENCODING=cp1252 PYTHONUTF8=0 "$SR" rules >/dev/null 2>&1'`). It does not assert that the output is valid UTF-8 or contains `→`, so it would pass if `rules` stopped printing the arrow. It is also placed in the recall-hook block next to AC-8, not with the other CLI checks. Both are cosmetic; the check does its job (see below).
**Suggestion:** Optional: pipe through `grep -q →`.

## Focus-point results

1. **`.reconfigure` safety.** `sys.stdout` and `sys.stderr` are real `TextIOWrapper`s whenever the CLI runs as a script, including when piped or redirected to `/dev/null`. I tested pipe, `/dev/null` and a cp1252 env. The only failure is a closed fd or `pythonw`, covered by the NOTE above. Callers are `specclaw-pr`, `done-guard`, specclaw-dash `actions.ts` (via a shell) and the tests, all of which run it as a process. `mcp/server.py` and `hooks/recall` do not import `bin/specclaw-review`. `reconfigure(encoding=...)` keeps the existing `errors` handler (strict for stdout, backslashreplace for stderr). Output under `PYTHONIOENCODING=cp1252` was valid UTF-8 (5516 bytes, contains `→`).
2. **TMPW.** `cygpath -m "$TMP" 2>/dev/null || printf %s "$TMP"` falls back to `$TMP` when `cygpath` is absent (Linux/macOS/WSL), so values there are byte-identical to before. If `cygpath` exists and fails, it also falls back, so no new failure mode appears. It is used only for text read by Python (JSON `cwd`, `config.yaml` backend). `$TMP/rc` passed as argv in the Python heredoc calls still works because Git Bash converts argv paths. I found no remaining `cwd` built from `$TMP`. It does not mask a product failure; it only fixes how the test feeds Windows Python.
3. **073 AC-2 check.** Verified here. With the fix, `PYTHONIOENCODING=cp1252 PYTHONUTF8=0 specclaw-review rules` exits 0. The same command on c2fcae9's script (path patched) exits 1 with `UnicodeEncodeError: 'charmap' codec can't encode character '→'`. So it fails without the fix. On Linux, `PYTHONIOENCODING=cp1252` forces the same stdout codec, so the check is equally valid there. Not run on Linux.
4. **T3 quoting.** `tr "\\\\" /` inside the single-quoted check string is passed to `eval` as is. The double quotes reduce `\\\\` to `\\`, which `tr` reads as one literal backslash. Verified: `eval 'echo "$o" | tr "\\\\" /'` on `a\b\c` printed `a/b/c`. On Linux there are no backslashes, so it is a no-op.
5. **Version bump.** All 14 `plugin.json` files (7 `.claude-plugin` and 7 `.codex-plugin`) and all 7 marketplace entries are 0.9.19 (uniq count verified), so R1 holds. Every file that contained the old version was touched. `.agents/plugins/marketplace.json` has no version field. Pre-existing and out of scope: `mcp/server.py:87` hard-codes serverInfo version "0.8.2".

## Verification run

`bash plugins/specclaw-review/tests/run-review-tests.sh` on Windows Git Bash (Python 3.14, no PYTHONUTF8): "All specclaw-review tests passed." (about 3 minutes). Not checked: Linux/macOS runs (AC-3 pass-count parity, CI), and the full suite on the old code.

## Verdict Rationale

The four commits do what the spec says and nothing more. The product change is a two-line, entry-point-only encoding fix. I confirmed that the new test fails on the old code and passes on the new, and that it is valid on Linux. The test-side edits are guarded and are no-ops where `cygpath` is absent, and the version bump is complete and uniform. The only remarks are an unlikely closed-stdout edge case and a slightly weak assertion, neither blocking.

## Resolution (after the first code-review report)

That report covered the first four commits. Later changes, all folded into the T1/T4 commits:
- NOTE (stdout is None under pythonw or a closed fd): fixed. The helper skips streams without `reconfigure`.
- NOTE (new check only asserted exit 0): fixed. It now asserts the arrow is printed.
- Local review loop, round 2 major (the recall hook and MCP server still read stdin in cp1252; a path like `café` became `cafÃ©` and recall said "unavailable"): reproduced and fixed in T4, with checks that fail on the old code.
- Local review loop, round 5 major (strict UTF-8 let one bad byte kill the MCP server): fixed, `errors="replace"`, with a check that sends a bad byte then a valid request.
- Final pass at 7ba6502: CLEAN, 0 blocker / 0 major / 3 minor (see verify-report.md).
