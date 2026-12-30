# Spec: Windows, macOS and Linux checks in CI

**Change:** 080-os-matrix-ci
**Created:** 2026-12-28
**Status:** 🟡 Draft

## Overview

Run the existing test suites on Linux, Windows and macOS, warn-only for now, and fail CI when a
new command has no test.

## Requirements

### Functional Requirements

- FR-1 The test job runs on `ubuntu-latest`, `windows-latest` and `macos-latest`.
- FR-2 Every suite runs on every OS, even after an earlier one fails.
- FR-3 A check fails when a tracked `plugins/*/bin/` command is mentioned by no test.

### Non-Functional Requirements

- No product code changes. No new dependencies in the plugins.

## Acceptance Criteria

1. **AC-1** A CI run shows one test job each for Linux, Windows and macOS.
2. **AC-2** One OS failing does not cancel the other two.
3. **AC-3** A failing suite does not skip later suites, and its job still ends red.
4. **AC-4** All jobs on Linux stay green.
5. **AC-5** No job uses `continue-on-error`, and no repository setting changes.
6. **AC-6** The command check fails, naming the command, when a command has no test.
7. **AC-7** The command check passes today, with only the four known commands allow-listed.
8. **AC-8** `first-run.md` in this change lists each suite that failed on Windows and macOS.

## Edge Cases

- `.cmd` shims share their command's name and are not counted twice.
- Untracked files such as `__pycache__` are ignored.
- The two paid eval runners stay out of this job.

## Dependencies

- GitHub-hosted runners. Actions must be enabled on the fork to get the first run.

## Notes

The four untested commands: `specclaw-auth-azdo`, `specclaw-auth-jira`,
`specclaw-update-context`, `specclaw-update-task-status`.
