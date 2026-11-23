# Proposal: specclaw-review works and tests pass on Windows (Git Bash)

**Created:** 2026-11-23
**Status:** 🟡 Draft

## Problem

On Windows with Git Bash, `plugins/specclaw-review/tests/run-review-tests.sh` fails 10 checks on an
unmodified `main`. CI is Linux-only, so nobody sees it. One cause is a real bug that reaches users:
`specclaw-review rules` crashes on Windows when it prints the rulebook.

Each cause was reproduced on its own:

| # | Checks | Cause | Where it lives |
|---|---|---|---|
| 1 | AC-1 (rulebook order), AC-21, AC-8 — 3 | `specclaw-review rules` ends in `UnicodeEncodeError`: Windows pipes default to cp1252 and the rulebook contains `→`. The same crash hits any other command that prints non-ASCII. | **product** (`bin/specclaw-review`) |
| 2 | AC-1 plan, AC-1 Skill call, AC-1 lean change, AC-2 no lessons — 4 | The test puts `$TMP` (`/tmp/tmp.x`) inside a JSON `cwd` sent to the recall hook. Windows Python reads that as `C:\tmp\...`, so the hook says "recall unavailable". With `C:/...` the hook works. | test |
| 3 | AC-19, AC-22 — 2 | The test writes `python3 /tmp/tmp.x/stub.py` into `config.yaml`. The tool runs it with Windows Python, which cannot open `/tmp/...`, so the stub backend never runs. | test |
| 4 | 064 AC-1 — 1 | `verdict --head` works (exit 0) but prints the round file path with backslashes; the test expects `/`. | test (or product output) |

Cause 1 was confirmed by forcing UTF-8, which cleared exactly those 3. Causes 2 and 3 were
confirmed by hand (hook and subprocess run with `/tmp/...` vs `C:/...`). Cause 4 was reproduced in
isolation. A full run with all fixes applied has **not** been completed yet — plan must prove 10 → 0.

## Proposed Solution

1. `bin/specclaw-review`: reconfigure stdout and stderr to UTF-8 at startup (one place, covers every
   subcommand).
2. `run-review-tests.sh`: define a Windows-form path (`cygpath -m "$TMP"`, same as `$TMP` elsewhere)
   and use it where a path is handed to a Windows program as text: the recall hook's JSON `cwd` and the
   stub backend in `config.yaml`.
3. `run-review-tests.sh`: normalise path separators before comparing the `verdict --head` output.
4. Bump plugin versions.

## Scope

### In Scope
- `plugins/specclaw-review/bin/specclaw-review`, `plugins/specclaw-review/tests/run-review-tests.sh`.
- The suite reports 0 failures on Git Bash, and is unchanged on Linux/macOS.

### Out of Scope
- Change 071 (open PR #144: preset tests, UTF-8 decode in `review_core.py`).
- `specclaw-verify collect` garbling non-ASCII on Windows (separate bug).
- Linux/macOS runs (not available here; CI covers Linux).

## Scope change (2026-11-23)

The final review pass found that the recall hook and the MCP server also read stdin with Windows' default encoding: a project path with `é` became `cafÃ©` and recall reported "unavailable" (reproduced). Added to this change as T4; the CLI's UTF-8 setting moves into one shared helper.

## Impact

- **Size:** bounded (alters one script and one test file)
- **Files affected:** 2–3 plus version files (estimated)
- **Complexity:** small
- **Risk:** low (stdout reconfigure is a no-op where already UTF-8; the test edits are guarded for non-Windows)

## Open Questions

- Cause 4: normalise the path in the test, or make `verdict --head` print `/` paths itself? Test-side is
  smaller; the CI templates read the line, so it is worth checking what they do with it.
- Change 071's `run-review-tests.sh` edits touch other lines; expect an easy merge, but this PR is based on
  `main`, not on 071.

---

**To proceed:** Review this proposal and approve to begin planning.
