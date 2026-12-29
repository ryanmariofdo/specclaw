**Verdict:** PARTIAL

# Verify report: 080-os-matrix-ci

All eight ACs pass, but FR-2 ("every suite runs on every OS") is not met: the 90 minute limit
stopped the macOS job before all suites ran (a Windows rerun ran them all). Code review also found
a merge blocker.

## Acceptance criteria

- AC-1: pass — run 52241907121 (commit 1c9609f) has one test job each for ubuntu, windows and macos.
- AC-2: pass — `fail-fast: false`; Ubuntu passed while the other two ran to their own timeouts. No job failed early, so this rests mainly on the config.
- AC-3: pass — Windows ran later suites after earlier failures and ended red. A hanging suite still skips later ones (macOS fleet).
- AC-4: pass — Linux tests (11m49s), ShellCheck and manifest validation passed.
- AC-5: pass — no `continue-on-error`; no repository setting files in the diff.
- AC-6: pass — an added fake command in a scratch clone failed the check by name, exit 1.
- AC-7: pass — passes today; with an empty allow-list it names exactly the four commands. In CI it has run only on Linux.
- AC-8: pass — `first-run.md` lists the suites that failed. It cannot cover suites that never ran. The file is not yet committed.

## Commands

- `run-command-coverage-tests.sh`: exit 0
- `specclaw-verify size`: exit 0, 142 production lines of 400
- `specclaw-verify collect`: exit 0 (no test, lint or build command configured)
- Informational, not part of the full-flow verdict: `specclaw-preset-check .` exit 1 and `specclaw-quality-scan . --gate` exit 1, both repo-wide findings.

**Code Review:** CHANGES_REQUESTED — 4 findings: 1 BLOCK, 2 WARN, 1 NOTE

- BLOCK: the matrix renames the required check. `chan4lk/specclaw` main requires `Parser regression suite` exactly (confirmed with `gh api`), so an upstream PR could not merge.

## To reach PASS

Fixed locally, not yet run in CI: the Linux job keeps the name `Parser regression suite`, and the
fleet step has a 30 min limit.

1. Commit and push.
2. Confirm in CI the check name, and that macOS runs every suite.
3. Re-run verify.
