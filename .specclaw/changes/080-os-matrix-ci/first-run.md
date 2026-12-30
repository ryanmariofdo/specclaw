# First run: Windows and macOS failures (AC-8)

Run `52241907121`, commit `1c9609f`, 2026-12-28.

| Job | Result | Failed suites | Never ran |
|-----|--------|---------------|-----------|
| ubuntu-latest | pass, 12 min | 0 | none |
| windows-latest (rerun) | fail, 66 min | 21 | none |
| macos-latest | cancelled at the 90 min limit | 3, plus fleet cut off | the 43 test steps after fleet |

ShellCheck and manifest validation passed. The new command coverage check ran only on Linux.

**Windows rerun** (attempt 2 of the same run and commit): every step ran; 60 passed, 4 skipped,
21 failed. Same 308 failing check lines as the first attempt, apart from temporary folder names.
Timing-ledger and the command coverage check passed. The first attempt was cancelled at 90 min.

**Second run** `52444540449` (commit `af3dc7c`, 2026-12-29):

- Linux passed under its required name, `Parser regression suite`.
- Windows ran every step in 89m45s: the same 21 failed steps and 308 failing check lines.
- macOS never started: GitHub could not provide a runner.

The job limit was then raised from 90 to 120 min.

**Third run** `52676270309` (commit `b24963d`, 2026-12-30), 120 min limit. All jobs finished.

| Job | Time | Failed steps | Never ran |
|-----|------|--------------|-----------|
| ubuntu-latest | 11 min | 1 (fleet) | none |
| macos-latest | 46 min | 12 | none, but fleet was cut off at its 30 min limit |
| windows-latest | 90 min | 21 (same steps as before) | none |

- **Linux fleet:** two "concurrent dispatch" claim checks (AC6) failed. They passed on the two earlier
  runs, so likely flaky; the main repo has since merged a fix for claim races.
- **macOS suites that now report for the first time:** preset-check (2 checks), party-mode (1),
  prototype stack-resolver (1), status-machine (4), readiness-scope (6), gates (4), infosec eval
  cases (4), teach mode (1: temp path differs). Causes not looked into.

The tables below describe the first run.

In the first run the macOS list was incomplete: suites after the cut-off did not run.
Causes are read from log lines and are **likely**, not reproduced, unless marked "seen in log".

## macOS

| Suite | Failed checks | What the log shows |
|-------|---------------|--------------------|
| bf replay-classification | 4 | Not looked into |
| bf blueprint + options-pack | 14 | Open-question (PQ) checks fail; cause unknown |
| bf code-quality collector | 9 | Duplication-clone metric comes back empty |
| fleet (cancelled after 77 min) | 31 before cancel | Push retry, timeout and bundle checks fail; leftover `sleep` processes. Likely a hang |

## Windows

| Suite | Failed checks | What the log shows |
|-------|---------------|--------------------|
| long-running-orchestration | 7 | Exit 127 under a restricted PATH |
| synthesized-agent | 1 | Invalid JSON, no stderr |
| shellcheck-gate | 2 | Cannot build the no-shellcheck PATH with `ln -s`; exit 127 |
| phase-state | 81 | Exit 127: copied `bash` cannot load shared libraries (seen in log) |
| azdo-issue claim | 4 | Work item "kept changing" after 3 attempts; cause unknown |
| azdo-issue optin/whoami/records | 2 | Cause unknown |
| review status (GitHub) | 2 | `specclaw-review verdict failed` |
| review status (AzDO) | 2 | `specclaw-review verdict failed` |
| fleet | 67 (23 case files) | `shasum: command not found` (seen in log); may not explain all |
| specclaw mod | 55 | `base_branch` parity differs; 2 steps failed |
| fleet mod | 4 | Pane and band assertions fail |
| dash mod | 17 | Pane assertions fail, button not drawn |
| azdo PR description | 1 | Differs from golden file; likely line endings |
| done-guard | 20 | `python3: command not found` (seen in log) |
| size-cap | 11 | `base_branch` differs only in line ending; likely CRLF |
| context-gate | 5 | Output diff; likely line endings |
| plugin-split | 1 | Python traceback in the shared-version check |
| quality-scan | 7 | `ln -s` cannot replace `bash`; symlink support |
| party-mode | 2 | Case and quoting not preserved |
| change-size | 1 | Unsized change was glyphed |
| plugin-suggestion | 9 | Symlink and read-only directory checks |

## Next

Fixing the failures is not part of this change. The fleet step now has a 30 min limit, so the
next macOS run should reach the later suites (not yet run in CI).

## Full detail

Copied from the job logs: every failing check line per suite, then distinct error lines (with repeat counts).
Raw logs expire on GitHub, so this is the lasting record.


### macOS


#### `bash plugins/specclaw-bf/tests/run-replay-classification-tests.sh`

```text
FAIL — the same fixture is legal once the scenario is marked PROVISIONAL
FAIL — a missing seam layer fails the record rather than defaulting
FAIL — a module tag absent from module-map.md fails the record
FAIL — that error names the missing module heading
--- errors ---
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-bf/tests/run-blueprint-tests.sh`

```text
FAIL — the genuinely open PQ is reported, alone
FAIL — an open PQ makes the blueprint PROVISIONAL, not COMPLETE
FAIL — the status line names the open PQ
FAIL — the open PQ is listed in the Open Questions section
FAIL — header carries exactly one open-pending-questions line
FAIL — Open Questions does not simultaneously claim None
FAIL — a PQ id with no registry entry fails the run
FAIL — the refusal names the untracked PQ id
FAIL — a malformed System Context diagram fails the run
FAIL — the refusal names which top-level diagram
FAIL — a diagram with an unrecognised opening type fails the run
FAIL — the refusal lists the accepted diagram types
FAIL — a declared source that does not exist fails the run
FAIL — the refusal names the phantom source
--- errors ---
── Diagram validation: malformed Mermaid cannot render as success ───────
blueprint + options-pack suite: 125 passed, 14 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-bf/tests/run-quality-tests.sh`

```text
FAIL: 15a all three tools measured exactly the 3 files the filter kept (want '3/3/3/3', got '3/3/3/0')
FAIL: 23h the clone carries a fragment hash as its identity (got '')
FAIL: 25c a 30-line clone registers a QI
FAIL: 25d registered under the duplication-clone metric (one side empty — want 'duplication-clone', got '')
FAIL: 25e with the duplicated line count as its measured value (want '30', got 'null')
FAIL: 25f an unchanged re-run keeps the same QI id (one side empty — want '', got '')
FAIL: 25g a clone that disappears is marked resolved (one side empty — want 'resolved', got '')
FAIL: 25h and is never deleted — the id is still in the registry (want '1', got '0')
FAIL: 28e one clone stored, but every qualifying clone still registered (want '1/3', got '1/0')
--- errors ---
passed: 327
failed: 9
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-fleet/tests/run-fleet-tests.sh`

```text
FAIL: R11 a deadline pushes the change branch and opens the (draft) PR for claude and codex; nothing is pushed before the workspace exists
FAIL: R050 AC-5 a pod dispatched from feature/<m> opens its PR (real or draft) into feature/<m>; FLEET_PR_TARGET overrides; an ordinary run resolves git.base_branch, else the dispatched ref
FAIL: R050 AC-5 integrate mode reads the feature's approval, works on specclaw/integrate-<m>, and opens a PR into the target (ready for review only when the agent wrote integration-result=pass; a stale pass, committed or brought in by the merge, a missing or fail result, or a failing agent stays dra
FAIL: R054 AC-1 final pod record carries agent times, review rounds and agent commits; cost, turns and model only from a readable result object (claude json, text, mixed lines, truncated, injected newlines, bad model, earlier rounds, codex); review rounds count only this run's new round files; only 
FAIL: AC1 a push that fails once is retried and opens the PR, with no push_error
FAIL: AC2 a push that always fails: FLEET_PUSH_ATTEMPTS tries, repack before the last, exit=push-failed, exit code 4, no PR call
FAIL: AC3 push_error keeps git's last error line with tokens redacted (and one attempt means no repack)
FAIL: FR-1 a push that hangs is cut off after FLEET_PUSH_TIMEOUT, recorded as timed out, and retried
FAIL: FR-1 a pause that would pass the delivery budget skips the later tries; exit=push-failed is recorded and the bundle saved (also on the deadline path)
FAIL: FR-1 FLEET_PUSH_TIMEOUT other than 1-9999 whole seconds warns and uses the default
FAIL: FR-12 a pod that started late: on time the agent finishes; a little late the agent is stopped early; too late the agent never starts
FAIL: AC7 a fully failed push writes work.bundle (base..branch) and work.base, replacing the old pair, and records bundle=saved, exit 4
FAIL: AC8 no remote branch and a valid bundle: verify, fetch into the change branch, print resuming from saved bundle
FAIL: AC8 a corrupt bundle or a base that is not an ancestor is ignored with a warning and the run starts fresh
FAIL: AC8 remote branch plus bundle: ahead fast-forwards, behind is already pushed, diverged warns and keeps the bundle
FAIL: AC9 a good push removes the pair when it holds the bundle tip or the bundle is unreadable, and keeps it with a warning otherwise
FAIL: real git: a failed push saves a bundle that verifies, with the clone's base
FAIL: real git: remote branch behind the bundle fast-forwards to it, and the good push deletes the bundle
FAIL: real git: a bundle that diverged from the remote branch is warned about and kept after the push
FAIL: real git: a failed push never overwrites a bundle holding commits the branch lacks; it is set aside
FAIL: real git: older bundle table: contained or unreadable is replaced; diverged or several heads is set aside under the recorded name; a taken kept name (bundle or base) is never replaced; a failed create records none,kept; a base that cannot move is reported
FAIL: real git: a set-aside that cannot move the bundle saves nothing and leaves it
FAIL: real git: a bundle already in the remote branch resumes nothing and is deleted after the push
FAIL: real git: a spent delivery budget makes no push attempt and records why
FAIL: real git: a base outside this history is ignored; a file that is not a bundle is deleted after a good push
FAIL: AC7 a PR opened by the agent is kept; no draft is created
FAIL: AC7 no PR from the agent: the pod opens a draft PR, branch to base, work item linked
FAIL: AC7 an active PR for the branch is reused, never duplicated
FAIL: AC7 a failed PR call is recorded and does not crash the pod
FAIL: AC7 egress gate open (proxy up, direct blocked): run proceeds
FAIL: AC7 a failed run still pushes the change branch (never the base branch)
--- errors ---
cat: /var/folders/td/609dj45d7gl546wl1mn7dsbh0000gn/T/tmp.vrFm8HDx3C/bundles/work.base: No such file or directory
cat: /var/folders/td/609dj45d7gl546wl1mn7dsbh0000gn/T/tmp.vrFm8HDx3C/status/push-error: No such file or directory
##[error]The operation was canceled.
```

### Windows


#### `bash plugins/specclaw/tests/run-long-orchestration-tests.sh`

```text
FAIL: edge16 child was spawned before the signal (expected '1', got '0')
FAIL: NFR2 no gh and no az still exits 0 (expected '0', got '127')
FAIL: NFR2 az fallback exits 0 (expected '0', got '127')
FAIL: NFR2 az fallback renders the PR with its ADO state (missing 'PR #77 active' in: )
FAIL: edge11 systemd-run missing from PATH also exits 10 (expected '10', got '127')
FAIL: edge11 missing systemd-run emits the plain command too (expected 'npx playwright test --workers=1', got '')
FAIL: edge11 the missing-binary path warns identically (missing 'systemd-run unusable' in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.YIEzFhcrvm/shim-nosystemd/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory)
--- errors ---
- ✅ **beta** — 2/2 tasks (100%) | 0 failed
cp: cannot stat '/tmp/tmp.YIEzFhcrvm/st-az/.specclaw/STATUS.md': No such file or directory
grep: /tmp/tmp.YIEzFhcrvm/st-az/baseline.md: No such file or directory
grep: /tmp/tmp.YIEzFhcrvm/st-az/.specclaw/STATUS.md: No such file or directory
cat: /tmp/tmp.YIEzFhcrvm/st-az/.specclaw/STATUS.md: No such file or directory
"tests_passed": true,
"lint_passed": true,
"build_passed": true
265 passed, 7 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-synth-agent-tests.sh`

```text
FAIL: T2 synth-agent emits valid JSON (stderr: )
--- errors ---
9 passed, 1 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-shellcheck-gate-tests.sh`

```text
FAIL: no shellcheck on PATH exits 0 (expected '0', got '127')
FAIL: the skip is explained (missing 'shellcheck not installed' in: )
--- errors ---
ln: failed to create symbolic link '/tmp/tmp.Kzxij5LYU0/no-shellcheck/cd': No such file or directory
20 passed, 2 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-phase-state-tests.sh`

```text
FAIL: FBc jq-less write exits 0 — expected '0', got '127'
FAIL: FBd jq-less write produced invalid JSON:
FAIL: FBe phase recorded via the python3 path — expected 'build', got ''
FAIL: FBf forward move exits 0 — expected '0', got '127'
FAIL: FBg the earlier build record was carried forward by the fallback reader — expected '{"done":5,"total":5,"failed":0}', got ''
FAIL: FBi repeat under the jq-less PATH exits 0 — expected '0', got '127'
FAIL: FBj idempotent under the fallback reader (state.json) — files differ:
FAIL: R1a an agreeing change exits 0 — expected '0', got '127'
FAIL: R1b it reports no drift — 'no drift' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R1d the report mode wrote nothing — files differ:
FAIL: R2a fixture recorded phase is build — expected 'build', got ''
FAIL: AC9b the phase drift is named — 'state.json says 'build'; observation supports 'verify'' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: AC9c the stale task counts are named — 'state.json records 2/4' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: AC9d the observed counts are named — 'tasks.md shows 4/4' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: AC9e reporting drift changed nothing — files differ:
FAIL: AC9f --fix exits 0 — expected '0', got '127'
FAIL: AC9g the phase advanced to verify — expected 'verify', got ''
FAIL: AC9h the verdict was adopted from verify-report.md — expected 'PASS', got ''
FAIL: AC9i the build record was refreshed from tasks.md — expected '{"done":4,"total":4,"failed":0}', got ''
FAIL: AC9j --fix routed through set-phase: the Verify row was rewritten — expected '| Verify | ✅ Passed | PASS |', got '| Verify | ✅ Passed | All 12 ACs |'
FAIL: AC9k --fix routed through set-phase: the Build row too — expected '| Build | ✅ Done | 4/4 tasks |', got '| Build | ✅ Done | 7/7 tasks |'
FAIL: AC9l the audit is idempotent: no drift after --fix — expected '0', got '127'
FAIL: AC10a an unobservable dimension is not drift — expected '0', got '127'
FAIL: AC10b the pr dimension reads unknown — 'pr       unknown' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: AC10c and says why — 'gh is not installed' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: AC10f --fix exits 0 — expected '0', got '127'
FAIL: AC10g --fix says it skipped the pr dimension — 'SKIP     pr' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: AC10h and that the reason was 'unknown' — 'observation is 'unknown'' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: AC10i and states the rule it is following — 'never clears a recorded PR' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: AC10j state.json is byte-identical after --fix — files differ:
FAIL: AC10l the recorded pr phase survived untouched — expected 'pr', got ''
FAIL: AC10m the recorded PR url was not cleared — expected 'https://github.com/chan4lk/specclaw/pull/417', got ''
FAIL: AC10o --fix exits 0 — expected '0', got '127'
FAIL: AC10p the observable dimensions were adopted — expected 'verify', got ''
FAIL: AC10q including the FAIL verdict — expected 'FAIL', got ''
FAIL: AC10r the unknown pr dimension was still skipped out loud — 'SKIP     pr' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R5a a failing gh is not drift — expected '0', got '127'
FAIL: R5b the pr dimension reads unknown — 'pr       unknown' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-ghfail/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R5c the exit status is reported — 'gh exited 4' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-ghfail/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R5e --fix exits 0 — expected '0', got '127'
FAIL: R5f --fix left the recorded PR alone — files differ:
FAIL: R6b the pr dimension reads none, not unknown — 'none — gh finds no PR' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-ghok/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R6c the finding names the recorded url — 'state.json records a PR (https://github.com/chan4lk/specclaw/pull/417)' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-ghok/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or director
FAIL: R6d --fix exits 0 — expected '0', got '127'
FAIL: R6e --fix refuses to clear the PR — 'clearing a recorded PR is a downgrade' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-ghok/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R6e2 a --fix that applied nothing says so, so exit 0 cannot read as clean — 'finding(s) found, none applied' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-ghok/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R6f the recorded PR is still there — files differ:
FAIL: R6g the phase is still pr — expected 'pr', got ''
FAIL: R7b the PR is reported with its number and state — '#417 open' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-ghok/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R7c the finding names the recorded branch, not a prefix guess — 'on 'feature/odd-name'; state.json records no PR' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-ghok/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or director
FAIL: R7d --fix exits 0 — expected '0', got '127'
FAIL: R7e the phase advanced to pr — expected 'pr', got ''
FAIL: R7f the observed url was recorded — expected 'https://github.com/chan4lk/specclaw/pull/417', got ''
FAIL: R7g --fix routed through set-phase: one PR row in status.md — expected '1', got '0'
FAIL: R7h the PR row carries the url — expected '| PR | ✅ Raised | https://github.com/chan4lk/specclaw/pull/417 |', got ''
FAIL: R8a an unmanaged change exits 0 — expected '0', got '127'
FAIL: R8b it is reported as unmanaged — 'unmanaged — no state.json' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R8c and explicitly not as drift — 'no drift (unmanaged)' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R8e --fix on an unmanaged change exits 0 — expected '0', got '127'
FAIL: R9b it is named as unreadable, not treated as unmanaged — 'state.json does not parse' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R9c --fix exits 0 — expected '0', got '127'
FAIL: R9d state.json still unparseable: {"change":"broken","phase":"bui
FAIL: R9e with the observed phase — expected 'build', got ''
FAIL: R10c the sweep covers every active change — 'examined: 9' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R10d and counts the unmanaged one separately — 'unmanaged: 1' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: R10e naming an archived change is a usage error — expected '2', got '127'
FAIL: R10f naming an unknown change is a usage error — expected '2', got '127'
FAIL: R10g with a message naming it — 'no such change: no-such-change' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: S1a rendering a recorded phase exits 0 — expected '0', got '127'
FAIL: S1b the pr phase leads the line, counts follow — expected '- 🔀 **recorded** — pr raised | 2/2 tasks (100%) | 0 failed', got ''
FAIL: S1d a recorded phase needs no gh at all — expected '', got 'C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory'
FAIL: S1e the qualifier is the recorded status, not an unwritten field — expected 'raised', got ''
FAIL: S2a a change with no state.json still renders — expected '0', got '127'
FAIL: S2b via checkbox inference, exactly as before the change — expected '- 🔨 **unmanaged** — 1/2 tasks (50%) | 0 failed', got ''
FAIL: S2c and silently — an absent state.json is not a fault — expected '', got 'C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory'
FAIL: S3a a corrupt state.json still exits 0 — expected '0', got '127'
FAIL: S3b with a warning naming the change — 'unreadable state.json for corrupt' not found in: C:/Users/RUNNER~1/AppData/Local/Temp/tmp.Wlw0SYLXbu/recon-nogh/bash: error while loading shared libraries: ?: cannot open shared object file: No such file or directory
FAIL: S3c and renders via inference, not the phase it half-claims — expected '- 🔨 **corrupt** — 1/2 tasks (50%) | 0 failed', got ''
FAIL: S3e non-JSON content is handled identically — expected '0', got '127'
FAIL: S3f and renders identically — expected '- 🔨 **corrupt** — 1/2 tasks (50%) | 0 failed', got ''
FAIL: S4a an archived change's state.json is never read — expected '0', got '127'
--- errors ---
cat: /tmp/tmp.Wlw0SYLXbu/.specclaw/changes/fallback/state.json: No such file or directory
cp: cannot stat '/tmp/tmp.Wlw0SYLXbu/.specclaw/changes/fallback/state.json': No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/fb.state.snap: No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/.specclaw/changes/fallback/state.json: No such file or directory
cp: cannot stat '/tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/clean/state.json': No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/r1.state.snap: No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/clean/state.json: No such file or directory
cp: cannot stat '/tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/ac9/state.json': No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/r2.state.snap: No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/ac9/state.json: No such file or directory
cp: cannot stat '/tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/ac10/state.json': No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/r3.state.snap: No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/ac10/state.json: No such file or directory
cp: cannot stat '/tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/ghfail/state.json': No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/r5.state.snap: No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/ghfail/state.json: No such file or directory
cp: cannot stat '/tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/ghnone/state.json': No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/r6.state.snap: No such file or directory
diff: /tmp/tmp.Wlw0SYLXbu/.specclaw-recon/changes/ghnone/state.json: No such file or directory
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-sync/tests/run-azdo-issue-claim-tests.sh`

```text
FAIL: claim adds the tag under a rev precondition
FAIL: an unrelated concurrent edit is retried, not reported as taken
FAIL: a 4xx rejection with no concurrent edit is an error, never exit 3
FAIL: untag removes the tag case-insensitively and keeps the rest
--- errors ---
ERROR: Work Item #42 kept changing; gave up updating fleet:dispatched after 3 attempts
4 failed.
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-sync/tests/run-azdo-issue-optin-tests.sh`

```text
FAIL: optin assigns and tags in one rev-guarded PATCH; an existing tag is removed then re-added by the caller; someone else's item exits 4 with no write; a race retries
FAIL: an item reassigned between optin's remove and re-add stays untagged (no fleet:auto restored on someone else's item)
--- errors ---
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-review-status-tests.sh`

```text
FAIL: AC-2 head matches: exactly one status POST on that SHA, success, specclaw/review-loop
FAIL: AC-2 .specclaw-only commits after the final pass: one status POST on the PR head
--- errors ---
specclaw/review-loop status not posted: specclaw-review verdict failed  (x2)
2 failed.
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-sync/tests/run-azdo-review-status-tests.sh`

```text
FAIL: AC-3 latest iteration's commit matches: one PR status POST, succeeded, review-loop, iteration 2
FAIL: AC-3 .specclaw-only commits after the final pass: one PR status POST
--- errors ---
specclaw/review-loop status not posted: specclaw-review verdict failed  (x2)
2 failed.
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-fleet/tests/run-fleet-tests.sh`

```text
FAIL: AC11 empty FLEET_DEADLINE_MINUTES falls back to 120
FAIL: AC11 fleet settings come from the environment
FAIL: AC11 missing config.yaml stops dispatch
FAIL: AC11 only the azdo block reaches the Job
FAIL: AC12 a claim that errors exits 1 (never 3, never a silent skip)
FAIL: AC12 Job create fails (Error from server (Forbidden):…): claim released, exit 1
FAIL: AC12 Job create fails (Unable to connect to the serve…): claim released, exit 1
FAIL: AC12 Job create fails (Error from server: i/o timeout…): claim released, exit 1
FAIL: AC12 Secret create fails (Error from server (Forbidden):…): claim released, exit 1
FAIL: AC12 Secret create fails (Unable to connect to the serve…): claim released, exit 1
FAIL: AC12 Secret create fails (Error from server: i/o timeout…): claim released, exit 1
FAIL: AC12 a failed release warns and still exits with the creation error
FAIL: AC2 verified release installs the pinned binary and times the fetch
FAIL: AC4 the Job carries the pinned claude version
FAIL: AC4 pull secret, nodeSelector and toleration appear when set; Job is valid YAML
FAIL: AC5 claim volume, agent-only mount with host/url path/change subPath, fsGroup and push attempts when set
FAIL: AC4 codex jobs need no claude version, but a set one is still validated
FAIL: AC8 approval is read from the pushed ref, not the local tree
FAIL: AC8 junk Job JSON makes trigger's busy check not-run for every payload
FAIL: AC8 --direct dispatches the pushed commit, not an unpushed local one; the work item id comes from the pushed tree
FAIL: AC8 an unreadable cluster makes the busy check not-run, never clear
FAIL: AC8 default path queues the pipeline for exactly this change and agent
FAIL: AC8 --retry clears fleet:dispatched and fleet:refused
FAIL: AC8 --direct dispatches a Job instead of queueing
FAIL: R10 --direct clones from FLEET_REMOTE's URL (the remote that was fetched), not origin
FAIL: AC8 trigger's busy check reads the same namespace and Job name dispatch uses
FAIL: R10 every dispatch kubectl call (create, get, delete, list) honours FLEET_KUBE_CONTEXT; the record names it
FAIL: R053 AC-6 the run record's cluster= is FLEET_CLUSTER_NAME, then FLEET_KUBE_CONTEXT, then the current context
FAIL: R053 the run record pins the trusted-branch commit its security settings came from
FAIL: R053 trigger --direct keeps this machine's cluster pointer (.env context, kubeconfig, both) when it reloads the pushed fleet: settings
FAIL: AC2 user scoped to their two secrets, writer to their codex secret only, no duplicates
FAIL: AC2 placeholder written only on NotFound: existing kept, vault error refuses
FAIL: R050 AC-4 advance dispatches only ready members on feature/<m>; a failed member blocks only its dependents; a conflict is retried once with the merge ref, then marked failed
FAIL: R050 AC-4 a dispatch error makes advance fail and counts it
FAIL: R050 a stalled or unknown (?) member is an error; the conflict retry is tagged only after the retry launched (a busy slot leaves it untagged)
FAIL: R050 an unreadable work item in conflict (html, non-zero exit, non-object JSON) is an error: no retry tag, no dispatch
FAIL: R050 AC-5 the Job carries FLEET_MODE, FLEET_MERGE_REF and FLEET_PR_TARGET only when set, and refuses invalid values
FAIL: R058 AC-3 without postgres the Job is byte-identical to the pre-058 render
FAIL: R058 AC-3 postgres runs as a native sidecar before the agent, gated by pg_isready; the agent gets PG* env; valid YAML
FAIL: R054 AC-1 final pod record carries agent times, review rounds and agent commits; cost, turns and model only from a readable result object (claude json, text, mixed lines, truncated, injected newlines, bad model, earlier rounds, codex); review rounds count only this run's new round files; only 
FAIL: R057 AC-2 the hosted pipeline refreshes STATUS.md only on main/feature branches, commits it with [skip ci] and pushes; change branches are left alone; a refused push warns and exits 0
FAIL: AC3 tokens stored under the caller's own hash
FAIL: FR-1 a pause that would pass the delivery budget skips the later tries; exit=push-failed is recorded and the bundle saved (also on the deadline path)
FAIL: AC7 bundles not configured records bundle=off (folder or not); a configured claim with a missing or read-only folder records bundle=none; all exit 4
FAIL: real git: a set-aside that cannot move the bundle saves nothing and leaves it
FAIL: real git: a bundle already in the remote branch resumes nothing and is deleted after the push
FAIL: real git: a base outside this history is ignored; a file that is not a bundle is deleted after a good push
FAIL: AC4d tag 'Fleet:Auto' added by the assignee is consent (case-insensitive)
FAIL: AC4d tag 'FLEET:AUTO' added by the assignee is consent (case-insensitive)
FAIL: AC4d tag ' fleet:auto ' added by the assignee is consent (case-insensitive)
FAIL: AC4f busy codex assignee: exit 5, not Failed, claim released for a retry
FAIL: AC4g --force dispatches a change already handled
FAIL: AC5 exactly one Secret and one Job applied
FAIL: AC5 Secret holds only the credential and is owned by the Job
FAIL: AC5 Job carries the three labels and the deadline
FAIL: AC10 rendered Job is hardened
FAIL: AC5 work item gets Dispatched and run fields; JSON line printed
FAIL: AC5 work item tagged fleet:dispatched so reruns skip it
FAIL: AC5 --dry-run redacts and applies nothing
FAIL: AC6 two concurrent dispatches of one change: the work-item claim lets exactly one through
FAIL: AC6 codex refused while active; replaced once finished (succeeded, failed, Failed condition)
FAIL: AC6 a newer run created between read and delete is never deleted (UID precondition)
FAIL: AC6 one assignee, two changes, concurrent codex: exactly one wins (from empty and from a finished Job)
FAIL: AC6 a delete error other than a UID conflict surfaces the real error
FAIL: AC6 claude never refused for concurrency
FAIL: AC7 a nested claude with no token env picks up the pod token (0600 file); an explicit token wins
FAIL: AC8 truncated, empty, non-object, token-less or symlinked auth.json never overwrites the vault
--- errors ---
/d/a/specclaw/specclaw/plugins/specclaw-fleet/tests/cases/../lib/harness.sh: line 25: shasum: command not found  (x14)
cat: '/tmp/tmp.S9wxk0iWTo/applied/*.yaml': No such file or directory
claude [fleet-ctx]: ERROR: 049-x: assignee has no registered claude credential (run specclaw-fleet login --agent claude) (remove the fleet:refused tag to retry)
claude []: ERROR: 049-x: assignee has no registered claude credential (run specclaw-fleet login --agent claude) (remove the fleet:refused tag to retry)
codex [fleet-ctx]: ERROR: 049-x: assignee has no registered codex credential (run specclaw-fleet login --agent codex) (remove the fleet:refused tag to retry)
codex []: ERROR: 049-x: assignee has no registered codex credential (run specclaw-fleet login --agent codex) (remove the fleet:refused tag to retry)
ERROR: 049-x: assignee has no registered claude credential (run specclaw-fleet login --agent claude) (remove the fleet:refused tag to retry)  (x3)
[FLEET_KUBE_CONTEXT=local-ctx]: ctx= cfg= ERROR: 049-x: assignee has no registered claude credential (run specclaw-fleet login --agent claude)
[KUBECONFIG=./k/local]: ctx= cfg= ERROR: 049-x: assignee has no registered claude credential (run specclaw-fleet login --agent claude)
[FLEET_KUBE_CONTEXT=local-ctx KUBECONFIG=/abs/k]: ctx= cfg= ERROR: 049-x: assignee has no registered claude credential (run specclaw-fleet login --agent claude)
cat: /tmp/tmp.SxiIML6a6g/kv/codex-auth-: No such file or directory
cat: /tmp/tmp.kWuQ8cx7CO/kv/claude-token-: No such file or directory
grep: /tmp/tmp.WhsQHZy0zi/applied/*.yaml: No such file or directory  (x2)
grep: : No such file or directory  (x5)
23 case file(s) failed.
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-mod-tests.sh`

```text
(fail) base_branch parity: plain [2.12ms]
(fail) base_branch parity: double-quoted with a trailing comment [0.20ms]
(fail) base_branch parity: single-quoted after a column-0 comment [0.13ms]
(fail) base_branch parity: four-space indent [0.13ms]
(fail) base_branch parity: blank line inside the block [0.13ms]
(fail) base_branch parity: a # with no space before it is part of the value [0.13ms]
(fail) base_branch parity: only a comment after the key [0.12ms]
(fail) base_branch parity: an empty quoted value [0.12ms]
(fail) base_branch parity: base_branch in another block is ignored [0.13ms]
(fail) base_branch parity: a column-0 --- ends the git block [0.11ms]
(fail) AC2 a block-mode Write is denied on main with an approved change [190.02ms]
(fail) AC2 a block-mode Write is denied on main with no origin/HEAD (symbolic-ref exits 1), falling back to main [122.86ms]
(fail) AC2 a block-mode Write runs when git refuses a dubious-ownership repo, with a toast [139.14ms]
(fail) AC2 a block-mode Write runs when branch --show-current fails inside a repo, with a toast [154.77ms]
(fail) AC2 a block-mode Write runs when symbolic-ref fails hard, with a toast [151.42ms]
(fail) AC2 a block-mode Write runs when git cannot run, with a toast [154.32ms]
(fail) AC2 on develop: git.base_branch names the base [140.40ms]
(fail) AC2 on develop: a single-quoted base after a column-0 comment [190.61ms]
(fail) FR8 a gate read failure lets the Write run with a toast: fs.read rejects on an approved state.json [181.86ms]
(fail) FR8 a gate read failure lets the Write run with a toast: fs.read answers a non-string [125.79ms]
(fail) FR8 a gate read failure lets the Write run with a toast: fs.stat rejects on an approved state.json [155.39ms]
(fail) FR8 a gate read failure lets the Write run with a toast: fs.stat refuses a link into the project [126.59ms]
(fail) FR8 a gate read failure lets the Write run with a toast: fs.stat refuses a new file under a link [111.59ms]
(fail) AC6 with .specclaw linked out, a Write to .specclaw/changes/x/state.json is held [223.37ms]
(fail) AC6 with .specclaw linked out, a Write to .specclaw/changes/x/State.json is held [152.11ms]
(fail) AC6 with .specclaw linked out, a Write to .specclaw/changes/new/state.json is held [159.46ms]
(fail) AC6 with changes linked out, a Write to .specclaw/changes/x/state.json is held [169.05ms]
(fail) AC6 with changes linked out, a Write to .specclaw/changes/x/State.json is held [206.75ms]
(fail) AC6 with changes linked out, a Write to .specclaw/changes/new/state.json is held [149.47ms]
(fail) AC6 with one change linked out, a Write to .specclaw/changes/x/state.json is held [117.13ms]
(fail) AC6 with one change linked out, a Write to .specclaw/changes/x/State.json is held [207.26ms]
(fail) AC6 with one change linked out, a Write to .specclaw/changes/new/state.json is held [158.27ms]
(fail) AC7 gate " Block " stops an unapproved Write [156.44ms]
(fail) AC6 the gate holds a Write to /repo/src/a.ts [222.74ms]
(fail) AC6 the gate holds a Write to src/new.ts [83.54ms]
(fail) AC6 the gate holds a Write to /link/src/a.ts [101.49ms]
(fail) AC6 the gate holds a Write to /repo/new/dir/a.ts [70.53ms]
(fail) AC6 the gate holds a Write to \\?\C:\repo\a.ts [65.44ms]
(fail) AC6 the gate holds a Write to //server/share/a.ts [53.34ms]
(fail) AC6 the gate holds a Write to C:a.ts [52.35ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes/x/state.json::$DATA [60.93ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes/x/state.json. [54.44ms]
(fail) AC6 the gate holds a Write to /repo/missing/../a.ts [56.05ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes/new/state.json [62.67ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes/x/State.json [57.08ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes/x/STATE.JSON [49.55ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes/x/state.json/foo [59.01ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes/x/Tasks.md/foo [60.42ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes/x/change.md/foo [48.69ms]
(fail) AC6 the gate holds a Write to /repo/.specclaw/changes [50.55ms]
(fail) AC6 the gate holds a Write to /REPO/src/a.ts [61.93ms]
(fail) AC6 the gate holds a Write to /repo/SRC/new.ts [43.31ms]
(fail) AC6 the gate holds a Write to /REPO/.specclaw/changes/x/state.json [75.02ms]
(fail) AC6 the gate holds a Write to /repo/.SpecClaw [57.66ms]
(fail) AC6 with no gate option set, the default is warn: the Write runs and a toast names the gate [68.30ms]
--- errors ---
- Expected  - 2  (x10)
+ Received  + 1  (x10)
##[error]- "develop  (x5)
Expected  - 2  (x10)
Received  + 1  (x10)
##[error]- "dev#1
##[error]- "-  (x4)
✔ Validation passed with warnings
AssertionError: expect(received).toBe()  (x8)
Expected: false  (x4)
Received: true  (x4)
Expected: true  (x4)
Received: false  (x4)
AssertionError: expect(received).toEqual()  (x37)
Expected: [true, true]  (x6)
Received: [true, false]  (x7)
Expected: [  (x9)
Received: [  (x9)
[specclaw] $.ui.status dropped: HooksError: no implementation for ui.status  (x50)
Expected: [false, false]
Expected: ["/repo/src/a.ts", false]
Received: ["/repo/src/a.ts", true]
Expected: ["src/new.ts", false]
Received: ["src/new.ts", true]
Expected: ["/link/src/a.ts", false]
Received: ["/link/src/a.ts", true]
Expected: ["/repo/new/dir/a.ts", false]
Received: ["/repo/new/dir/a.ts", true]
Expected: ["\\\\?\\C:\\repo\\a.ts", false]
Received: ["\\\\?\\C:\\repo\\a.ts", true]
Expected: ["//server/share/a.ts", false]
Received: ["//server/share/a.ts", true]
Expected: ["C:a.ts", false]
Received: ["C:a.ts", true]
Expected: ["/repo/.specclaw/changes/x/state.json::$DATA", false]
Received: ["/repo/.specclaw/changes/x/state.json::$DATA", true]
Expected: ["/repo/.specclaw/changes/x/state.json.", false]
Received: ["/repo/.specclaw/changes/x/state.json.", true]
Expected: ["/repo/missing/../a.ts", false]
Received: ["/repo/missing/../a.ts", true]
Expected: ["/repo/.specclaw/changes/new/state.json", false]
Received: ["/repo/.specclaw/changes/new/state.json", true]
Expected: ["/repo/.specclaw/changes/x/State.json", false]
Received: ["/repo/.specclaw/changes/x/State.json", true]
Expected: ["/repo/.specclaw/changes/x/STATE.JSON", false]
Received: ["/repo/.specclaw/changes/x/STATE.JSON", true]
Expected: ["/repo/.specclaw/changes/x/state.json/foo", false]
Received: ["/repo/.specclaw/changes/x/state.json/foo", true]
Expected: ["/repo/.specclaw/changes/x/Tasks.md/foo", false]
Received: ["/repo/.specclaw/changes/x/Tasks.md/foo", true]
Expected: ["/repo/.specclaw/changes/x/change.md/foo", false]
Received: ["/repo/.specclaw/changes/x/change.md/foo", true]
Expected: ["/repo/.specclaw/changes", false]
Received: ["/repo/.specclaw/changes", true]
Expected: ["/REPO/src/a.ts", false]
Received: ["/REPO/src/a.ts", true]
Expected: ["/repo/SRC/new.ts", false]
Received: ["/repo/SRC/new.ts", true]
Expected: ["/REPO/.specclaw/changes/x/state.json", false]
Received: ["/REPO/.specclaw/changes/x/state.json", true]
... 4 more distinct lines not copied
```

#### `bash plugins/specclaw-fleet/tests/run-mod-tests.sh`

```text
(fail) R054 AC-5 /fleet-pane opens and renders the seeded snapshot [102.53ms]
(fail) R054 AC-5 Bash report --save refreshes the band [61.30ms]
(fail) R054 AC-5 Bash status refreshes the band [54.29ms]
(fail) R054 AC-5 Bash trigger refreshes the band [49.86ms]
--- errors ---
✔ Validation passed
AssertionError: expect(received).toMatch()
Expected: /snapshot/
Received: undefined
AssertionError: expect(received).toEqual()  (x3)
Expected: [  (x3)
Received: [undefined, undefined]  (x3)
1 step(s) failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-dash/tests/run-mod-tests.sh`

```text
(fail) R062 AC-6 /dash opens the pane and draws every part from the files [177.37ms]
(fail) R062 AC-3 a second refresh with unchanged transcripts reads none of them again [90.80ms]
(fail) R062 AC-5 no rounds and specclaw-review not installed: only "not installed" is an install card [88.63ms]
(fail) R062 AC-5 no rounds and specclaw-review failed to connect: only "not installed" is an install card [123.18ms]
(fail) R062 AC-5 no rounds and specclaw-review call throws (timeout): only "not installed" is an install card [104.23ms]
(fail) R062 AC-5 no rounds and specclaw-review tool error: only "not installed" is an install card [81.70ms]
(fail) R062 AC-5 a failed read shows an error line, never numbers [83.19ms]
(fail) R062 AC-2 a subagent meta that is absent is read again, never cached as "subagent" [85.58ms]
(fail) R062 AC-2 a subagent meta that is a read that throws is read again, never cached as "subagent" [67.81ms]
(fail) R062 AC-2 a subagent meta that is malformed JSON is read again, never cached as "subagent" [72.24ms]
(fail) R062 AC-2 a subagent meta that is JSON without agentType is read again, never cached as "subagent" [80.82ms]
(fail) R062 AC-2 a parsed role is not read again; a transcript that leaves and returns is asked again [68.89ms]
(fail) R063 AC-3 Confirm launch appears only after a dry run of the selection, and launches only what it did not refuse [80.27ms]
(fail) R063 AC-3 two presses of Confirm at once launch once [71.15ms]
(fail) R063 AC-3 fleet not installed or not set up: setup steps, no Confirm [74.53ms]
(fail) R063 AC-4 a Bash call the permission rules refuse puts the exact command into the prompt [60.35ms]
(fail) R063 AC-5 approve, reject, caps and undo each run their command; the pane never writes a file [80.78ms]
--- errors ---
✔ Validation passed
AssertionError: expect(received).toMatch()
Expected: /build +1\/2 +wave 1/
Received: undefined  (x10)
AssertionError: expect(received).toEqual()
Expected: [2, 2]
Received: [0, 0]
AssertionError: expect(received).toBeDefined()  (x5)
Expected: defined  (x5)
AssertionError: expect(received).toBe()  (x5)
Expected: "  by role: main $0.02 · subagent $0.01"  (x4)
Expected: 1
Received: 0
HooksError: press: no Button of specclaw-dash keyed "pick-063-y" is drawn in this Pane on the terminal surface  (x3)
HooksError: press: no Button of specclaw-dash keyed "approve-0a1b2c3d4e5f" is drawn in this Pane on the terminal surface  (x2)
1 step(s) failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-sync/tests/run-azdo-pr-description-tests.sh`

```text
FAIL: AC3 small description differs from golden
--- errors ---
< ## Summary
<  (x6)
< The widget is slow.
< Cache the widget.
< ## Acceptance Criteria
< - AC1 — widget is cached
< - AC2 — cache invalidates on write
< ## Verification
< **Verdict:** PASS  (x2)
< # Verify Report
< All 2 acceptance criteria met. unit tests passed.
< ## Tests
< **Policy:** unit
=== 27 passed, 1 failed ===
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-done-guard-tests.sh`

```text
FAIL: a committed all-done change with no verify exits 2 (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: an untracked all-done change with no verify exits 2 (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a FAIL verify exits 2 (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a PASS verify newer than the last code commit exits 0 (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: code committed after the verify exits 2 (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a later commit only under .specclaw/ keeps the verify for HEAD (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a lean verify (status done, no verdict) counts as PASS (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a non-clean review verdict exits 2 when specclaw-review is installed (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a clean review verdict and a PASS verify exit 0 (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: without a base every active change is checked (exit 2): specclaw: 001-old has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: no python3 is named, never read as a verdict (exit 127):
FAIL: a project in a subfolder, cwd at the subfolder, is checked (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a project in a subfolder, event cwd at the subfolder, is checked (exit 0):
FAIL: an unreadable tasks file is skipped by name, and the user is told (exit 2):
FAIL: a skip rides along on stderr when another change is held (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a PASS with no time cannot be tied to HEAD and is held (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a modified file outside .specclaw/ after verify is held (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a untracked file outside .specclaw/ after verify is held (exit 2): specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
FAIL: a git failure at the freshness check skips the change by name (exit 2):
FAIL: no merge-base checks every active change (exit 2): specclaw: 001-old has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
--- errors ---
specclaw: 002-x has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
specclaw: 003-y has every task done, but its state.json could not be read (/d/a/specclaw/specclaw/plugins/specclaw/hooks/done-guard: line 73: python3: command not found). Fix it, then run /specclaw:verify.
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-size-cap-tests.sh`

```text
FAIL: base_branch parity: plain (got 'develop', want 'develop
FAIL: base_branch parity: double-quoted with a trailing comment (got 'develop', want 'develop
FAIL: base_branch parity: single-quoted after a column-0 comment (got 'develop', want 'develop
FAIL: base_branch parity: four-space indent (got 'develop', want 'develop
FAIL: base_branch parity: blank line inside the block (got 'develop', want 'develop
FAIL: base_branch parity: a # with no space before it is part of the value (got 'dev#1', want 'dev#1
FAIL: base_branch parity: only a comment after the key (got '', want '-
FAIL: base_branch parity: an empty quoted value (got '', want '-
FAIL: base_branch parity: base_branch in another block is ignored (got '', want '-
FAIL: base_branch parity: a column-0 --- ends the git block (got '', want '-
FAIL: base_branch parity: CRLF line endings, with a blank line inside the block (got 'develop', want 'develop
--- errors ---
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-context-gate-tests.sh`

```text
FAIL: set diff: 1,10c1,12
FAIL: four-space set: budget:
FAIL: set without a block: models:
FAIL: estimate (1): T1 read=36000 context=36000
FAIL: brief: subagent_type: specclaw:builder-frontend
--- errors ---
< models:
<   builder-backend:
<     context: 123456
< budget:
<   gate: warn
<   roles:
<     code-reviewer:
<       context: 100000   # a comment survives set
< review:
<   timeout_seconds: 10
> models:
>   builder-backend:
>     context: 123456
> budget:
>   gate: warn
>   roles:
>     code-reviewer:
>       context: 90000   # a comment survives set
>     builder-frontend:
>       context: 300000
> review:
>   timeout_seconds: 10
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-plugin-split-tests.sh`

```text
FAIL: AC-7 every plugin has its manifests and one shared version
--- errors ---
Traceback (most recent call last):
File "<stdin>", line 8, in <module>
AssertionError
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-quality-scan-tests.sh`

```text
FAIL: AC-12 duplicate listed with both locations
FAIL: AC-12 --gate exits 1 above the high threshold
FAIL: 046 zero clones → jscpd ran, 0 duplicated lines, gate pass
FAIL: 068 AC-1 oversized funcs table (3422502 bytes > 2 MiB) → report written, gate exit, not 126
FAIL: 068 AC-1 oversized dup table (356 bytes > 2 MiB) → report written, gate exit, not 126
FAIL: 068 AC-1 oversized clones table (356 bytes > 2 MiB) → report written, gate exit, not 126
FAIL: edge: tools absent → not_run and --gate exits 2
--- errors ---
ln: failed to create symbolic link '/tmp/tmp.iFF3g7fm3k/bare/bash': File exists
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-extras/tests/run-party-tests.sh`

```text
FAIL: AC3 the domain is recorded as written, not normalised — expected 'SeCurItY', got 'Security'
FAIL: EC10 rationale round-trips verbatim — expected 'It says "trivial" but it is not.
--- errors ---
279 passed, 2 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-change-size-tests.sh`

```text
FAIL: T16 an unsized change was glyphed — that is a declaration nobody made
--- errors ---
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-suggest-tests.sh`

```text
FAIL: AC-3 --dismiss write failure (rodir) says so, exit 0, config unchanged
FAIL: AC-3 --dismiss (rel symlink) renames onto the real file, keeps the link and mode
FAIL: AC-3 --dismiss (abs symlink) renames onto the real file, keeps the link and mode
FAIL: AC-3 --dismiss (chain symlink) renames onto the real file, keeps the link and mode
FAIL: AC-3 --dismiss (up symlink) renames onto the real file, keeps the link and mode
FAIL: AC-3 --dismiss (dirlink symlink) renames onto the real file, keeps the link and mode
FAIL: 063 AC-7 --dismissed of an unreadable config or without its lib exits 1, never an empty list
FAIL: 063 AC-7 --dismiss without its lib says the dismissal was not recorded (exit 0, the 059 contract)
FAIL: 063 AC-7 --undismiss failure (rodir) says so, exit 1, config unchanged
--- errors ---
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-timing-tests.sh`

```text
--- errors ---
##[error]The operation was canceled.
```

## macOS full detail, third run

#### `bash plugins/specclaw-bf/tests/run-replay-classification-tests.sh`

```text
FAIL — the same fixture is legal once the scenario is marked PROVISIONAL
FAIL — a missing seam layer fails the record rather than defaulting
FAIL — a module tag absent from module-map.md fails the record
FAIL — that error names the missing module heading
--- errors ---
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-bf/tests/run-blueprint-tests.sh`

```text
FAIL — the genuinely open PQ is reported, alone
FAIL — an open PQ makes the blueprint PROVISIONAL, not COMPLETE
FAIL — the status line names the open PQ
FAIL — the open PQ is listed in the Open Questions section
FAIL — header carries exactly one open-pending-questions line
FAIL — Open Questions does not simultaneously claim None
FAIL — a PQ id with no registry entry fails the run
FAIL — the refusal names the untracked PQ id
FAIL — a malformed System Context diagram fails the run
FAIL — the refusal names which top-level diagram
FAIL — a diagram with an unrecognised opening type fails the run
FAIL — the refusal lists the accepted diagram types
FAIL — a declared source that does not exist fails the run
FAIL — the refusal names the phantom source
--- errors ---
blueprint + options-pack suite: 125 passed, 14 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-bf/tests/run-quality-tests.sh`

```text
FAIL: 15a all three tools measured exactly the 3 files the filter kept (want '3/3/3/3', got '3/3/3/0')
FAIL: 23h the clone carries a fragment hash as its identity (got '')
FAIL: 25c a 30-line clone registers a QI
FAIL: 25d registered under the duplication-clone metric (one side empty — want 'duplication-clone', got '')
FAIL: 25e with the duplicated line count as its measured value (want '30', got 'null')
FAIL: 25f an unchanged re-run keeps the same QI id (one side empty — want '', got '')
FAIL: 25g a clone that disappears is marked resolved (one side empty — want 'resolved', got '')
FAIL: 25h and is never deleted — the id is still in the registry (want '1', got '0')
FAIL: 28e one clone stored, but every qualifying clone still registered (want '1/3', got '1/0')
--- errors ---
passed: 327
failed: 9
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-fleet/tests/run-fleet-tests.sh`

```text
FAIL: R11 a deadline pushes the change branch and opens the (draft) PR for claude and codex; nothing is pushed before the workspace exists
FAIL: R050 AC-5 a pod dispatched from feature/<m> opens its PR (real or draft) into feature/<m>; FLEET_PR_TARGET overrides; an ordinary run resolves git.base_branch, else the dispatched ref
--- errors ---
##[error]The action 'Run specclaw-fleet tests' has timed out after 30 minutes.
```

#### `bash plugins/specclaw/tests/run-preset-check-tests.sh`

```text
FAIL: Security AC-3 two deleted rules is reported
FAIL: Security AC-3 rule moved under ## Tests is reported
--- errors ---
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-extras/tests/run-party-tests.sh`

```text
FAIL: AC3 the domain is recorded as written, not normalised — expected 'SeCurItY', got 'Security'
--- errors ---
280 passed, 1 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-bf/tests/run-prototype-stack-resolver-tests.sh`

```text
FAIL — FAITHFUL repo: stops on the policy, before the stack
--- errors ---
missing [not REINTERPRET] in: ERROR: the frontend stack is not fully decided.
prototype stack-resolver suite: 41 passed, 1 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-bf/tests/run-prototype-status-machine-tests.sh`

```text
FAIL — …and once promoted to a DECIDED CQ the marker clears itself
FAIL — …and the prototype is ready again
FAIL — a stack decision changed after approval: NOT-READY
FAIL — …and the reason names the stack, not the screens
--- errors ---
prototype status-machine suite: 25 passed, 4 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-bf/tests/run-prototype-readiness-scope-tests.sh`

```text
FAIL — an in-scope screen with no approved prototype blocks
FAIL — …and the raw line names the exact screen
FAIL — …and the manifest lists it as uncovered
FAIL — …and the reason is recorded, not just printed
FAIL — a briefed but unapproved screen still blocks
FAIL — …and the screen it fails to cover is named
--- errors ---
prototype readiness-scope suite: 16 passed, 6 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw-bf/tests/run-prototype-gates-tests.sh`

```text
FAIL — framework changed after approval: refused
FAIL — language changed after approval: refused
FAIL — a FAITHFUL rebuild is not applicable, even with a manifest sitting there
FAIL — …and bootstrap says nothing about a prototype
--- errors ---
prototype gates suite: 25 passed, 4 failed
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-infosec-eval-cases-tests.sh`

```text
FAIL: AC-12 runner prints catch rate, false-alarm rate and model
FAIL: AC-12 a fixed sample that draws a BLOCK counts as a false alarm
FAIL: AC-12 an emoji, list-number, ## Block heading is read as the gate reads it (catch and false alarm)
FAIL: AC-12 a keyword in prose or code, not in a finding, is not a catch
--- errors ---
##[error]Process completed with exit code 1.
```

#### `bash plugins/specclaw/tests/run-teach-tests.sh`

```text
FAIL: T5 custom relative dir — expected '/var/folders/td/609dj45d7gl546wl1mn7dsbh0000gn/T/tmp.yKsvNHlId5/proj/site/learn', got '/var/folders/td/609dj45d7gl546wl1mn7dsbh0000gn/T/tmp.yKsvNHlId5/proj/docs/syllabus'
--- errors ---
17 passed, 1 failed
##[error]Process completed with exit code 1.
```
