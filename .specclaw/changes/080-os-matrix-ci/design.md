# Design: Windows, macOS and Linux checks in CI

**Change:** 080-os-matrix-ci
**Created:** 2026-12-28

## Technical Approach

Turn the `test` job in `ci.yml` into a matrix with `fail-fast: false` and `shell: bash`. Add
`if: ${{ !cancelled() }}` to each suite step. Add one bash suite for command coverage.

## Architecture

One job definition, three runners. `shellcheck` and `json` jobs stay Linux-only.

## File Changes Map

| File | Action | Description |
|------|--------|-------------|
| `.github/workflows/ci.yml` | edit | Matrix, per-OS setup, run-all-steps, register new suite |
| `plugins/specclaw/tests/run-command-coverage-tests.sh` | add | Fails on an untested command; self-checks that it can fail |
| `plugins/specclaw/tests/command-coverage-allowlist.txt` | add | The four untested commands |
| `plugins/specclaw/CLAUDE.md` | edit | New commands need a test |

## Data Model Changes

None.

## API Changes

None.

## Key Decisions

- **Keep one step per suite**, not a run-all script: several suites check their own name is in `ci.yml`.
- **No `continue-on-error`:** it would show green. Red but not required is the warning.
- **Keep Git's default line endings on Windows:** CI then sees what a contributor sees.
- **macOS uses Homebrew bash:** some commands need bash 4+.
- **Per-OS setup:** `apt-get` only on Linux; `brew install bash` only on macOS.

## Risks & Mitigations

- Windows is slow (Linux takes 10–13 min): set `timeout-minutes: 120` (a Windows run took 89m45s).
- The fleet step has `timeout-minutes: 30`: it hung on macOS and hid every later suite.
- The Linux job keeps the name `Parser regression suite`, which the main repo requires.
- Windows uses `actions/setup-python` for Python.
- First run will likely be red: expected; recorded in `first-run.md`, fixed later.
- The coverage check only proves a test mentions a command, not that it is tested well.
