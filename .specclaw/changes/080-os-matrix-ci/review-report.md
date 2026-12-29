# Code Review Report: 080-os-matrix-ci

**Reviewed:** 2026-12-28
**Model:** claude-sonnet-5-6
**Verdict:** CHANGES_REQUESTED

## Summary

4 findings: 1 BLOCK, 2 WARN, 1 NOTE

## Findings

### [BLOCK] .github/workflows/ci.yml:12 — Correctness
**Code:** `name: Parser regression suite` (with `matrix: os: [ubuntu-latest, windows-latest, macos-latest]` at line 43)
**Problem:** A matrix renames the checks to `Parser regression suite (ubuntu-latest)` and so on; run 52241907121 shows these names. `chan4lk/specclaw` `main` requires a check named exactly `Parser regression suite`, enforced for everyone (read through `gh api repos/chan4lk/specclaw/branches/main`). That check would never report, so a PR to upstream could not merge. AC-5 forbids changing the repository setting.
**Fix:** Keep the Linux name and suffix only the others:
`name: Parser regression suite${{ matrix.os != 'ubuntu-latest' && format(' ({0})', matrix.os) || '' }}`
Confirm the three check names on the next run.

### [WARN] .github/workflows/ci.yml:56 — Design adherence
**Code:** `- uses: actions/setup-python@v5` / `if: runner.os == 'Windows'`
**Problem:** `design.md` lists the per-OS setup as `apt-get` on Linux and `brew install bash` on macOS only. This extra Windows step has no comment saying why it is there.
**Fix:** Add a one-line reason in `ci.yml` and in `design.md`, or remove the step.

### [WARN] .specclaw/changes/080-os-matrix-ci/first-run.md:1 — Correctness (delivery of AC-8)
**Code:** `# First run: Windows and macOS failures (AC-8)`
**Problem:** The file is untracked, and the T3 tick in `tasks.md` is uncommitted. Neither is in `main...HEAD`, so a PR from the current HEAD has no AC-8 evidence.
**Fix:** Commit both with the change.

### [NOTE] plugins/specclaw/tests/run-command-coverage-tests.sh:47 — Design adherence
**Code:** `commands=$(git ls-files --cached --others --exclude-standard 'plugins/*/bin/*' \`
**Problem:** FR-3 says "tracked" commands, and the spec says untracked files are ignored. `--others` also checks untracked, non-ignored files. This is useful before a commit, but differs from the spec.
**Suggestion:** Keep it and correct the spec wording.

## Acceptance criteria

| AC | Result | Evidence |
|----|--------|----------|
| AC-1 | Met | Run 52241907121 shows one test job per OS |
| AC-2 | Met | `fail-fast: false`; Linux passed while the others ran to the time limit |
| AC-3 | Met by the config | Every suite step has `!cancelled()`. Windows and macOS hit the 90 min limit, so they ended cancelled and later suites did not run |
| AC-4 | Met | Linux, ShellCheck and manifest jobs passed |
| AC-5 | Met | No `continue-on-error` added; see the BLOCK for the effect on required checks |
| AC-6 | Met | The script's self-check on `specclaw-no-such-command` passed locally |
| AC-7 | Met | Script exits 0 locally; the four allow-listed commands appear in no other test file |
| AC-8 | Met in the working tree only | `first-run.md` lists the failed suites and states the lists are incomplete |

## Verdict Rationale

The command check and the run-every-suite changes work. The matrix renames the Linux check that upstream `main` requires, which would block the merge; the fix is one line. The warnings are an unexplained setup step and uncommitted AC-8 evidence.
