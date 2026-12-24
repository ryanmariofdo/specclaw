# Code Review Report: 073-proposal-review

**Reviewed:** 2026-12-17
**Model:** claude-sonnet-5-5
**Verdict:** CHANGES_REQUESTED

## Summary

3 findings: 1 BLOCK, 1 WARN, 1 NOTE

AC-1 to AC-13 were checked against the code. All are met except as noted below. design.md and tasks.md were not diffed for D8/D9; the changed files all sit in the listed scope.
Tests run: run-interview-tests.sh 50/50, run-lean-flow-tests.sh pass, run-description-lint-tests.sh pass (0 baselined). run-bootstrap-hook-tests.sh was still running at report time. Versions: all 7 plugin.json, 7 codex plugin.json and 7 marketplace entries read 0.9.22 (AC-13), in its own commit e7275d3.

## Findings

### [BLOCK] plugins/specclaw/bin/specclaw-interview:1 — Correctness
**Problem:** The script is committed as mode `100644`. Every other file in `bin/` is `100755` (41 of 42). The skill runs it by bare name (`specclaw-interview check <reply file>`, `specclaw-interview round ...`). On Linux and macOS that fails with "Permission denied", so the reviewer step and the numbering break outside this Windows checkout. The tests pass only because they call `bash "$INTERVIEW"`.
**Fix:** `git update-index --chmod=+x plugins/specclaw/bin/specclaw-interview` and commit. Optionally make one test run it directly, e.g. `[[ -x "$INTERVIEW" ]]`.

### [WARN] plugins/specclaw/tests/run-interview-tests.sh:1 — Test quality
**Problem:** The suite is `100644`, as are other suites such as run-teach-tests.sh, so this is consistent. But AC-11 also needs shellcheck-clean (NFR), and no shellcheck run is evidenced. `shellcheck` is not on PATH here. In `specclaw-interview`, the `(( n > max )) && max=$n` line is fine, but the `check` loop variable `head` shadows the `head` command name; this is harmless yet shellcheck-noisy for readers.
**Suggestion:** Run shellcheck in CI or locally. Rename `head` to `title`.

### [NOTE] plugins/specclaw/bin/specclaw-interview:30 — Correctness
**Problem:** `$0 == h` needs the heading line to match exactly. A reader reply with trailing spaces (`## My doubts `) is reported as missing, and costs one retry.
**Suggestion:** `{ sub(/[ \t\r]+$/, "") }` in place of the `\r`-only strip.

## AC check

- AC-1 met (manual-only, lint clean, no baseline).
- AC-2, AC-3, AC-7, AC-10 met (skill text, quoted in tests).
- AC-4 met (`model: sonnet`, `tools: [Read]`, both headings).
- AC-5, AC-6 met (gap, base-ten and CRLF cases are tested).
- AC-8 met (step 2b between 2 and 3, Brainstorm section, lean skill 290 words).
- AC-9 met (header and status.md row flip, refused past proposal without `--force`, approve flips back). The test covers it.
- AC-11 met apart from the executable bit above and the pending bootstrap-hook run.
- AC-12 met (CLAUDE.md covers the skill, agent, script and suite).
- AC-13 met.

## Verdict Rationale

One BLOCK: the new script is not executable, so the skill's bare-name calls fail on Unix. Everything else matches the spec. Fix the file mode and the verdict becomes APPROVED_WITH_NOTES.
