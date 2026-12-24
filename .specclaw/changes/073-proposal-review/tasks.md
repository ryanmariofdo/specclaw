# Tasks: Proposal review by interview

**Change:** 073-proposal-review
**Created:** 2026-12-17
**Total Tasks:** 7

## Summary

Seven tasks in five waves. Everything that tests this change goes into one new suite, `run-interview-tests.sh`, so the waves that edit it run one after the other. Wave 1 builds the script and the reviewer charter. Wave 2 adds the Draft move to `specclaw-set-phase`. Wave 3 writes the skill. Wave 4 wires `propose` and the docs. Wave 5 bumps the version in its own commit.

## Tasks

### Wave 1 — the script and the reviewer charter

- [x] `T1` — `specclaw-interview` script, the new test suite and its CI line (AC-5, AC-6, AC-11)
  - Files: plugins/specclaw/bin/specclaw-interview, plugins/specclaw/tests/run-interview-tests.sh, .github/workflows/ci.yml
  - Estimate: small
  - Kind: backend
  - Context: 44000
  - Notes: `round <change>` and `check <file>` as in design.md. Exit 0, 1 for a failed check, 2 for usage. Shellcheck-clean. The suite starts here with the AC-5 and AC-6 cases (round on a missing folder, none, `1`+`3`; check with both headings, one missing, empty body, no argument, missing file) and ends with the usual `All ... passed` line.

- [x] `T3` — `cold-reader` agent charter (AC-4)
  - Files: plugins/specclaw/agents/cold-reader.md
  - Estimate: small
  - Kind: docs
  - Context: 29000
  - Notes: Frontmatter `name`, `description`, `tools: [Read]`, `model: sonnet`. Body: you know nothing; read only the one file you are given; never open any other file; write plain language; reply with `## What I understood` then `## My doubts` (write "none" if none).

### Wave 2 — the Draft move

- [x] `T2` — `specclaw-set-phase`: `proposal draft` flips the header to Draft (AC-9)
  - Files: plugins/specclaw/bin/specclaw-set-phase, plugins/specclaw/tests/run-interview-tests.sh
  - Depends: T1
  - Estimate: small
  - Kind: backend
  - Context: 40000
  - Notes: Generalize `flip_proposal_header` to take the target label; `draft` gets the 🟡 icon. Add the cases to the new suite (not to `run-phase-state-tests.sh`, which is too large to read inside one task): header flips both ways, status.md row, accepted without `--force` at phase `proposal`, refused past it, a proposal.md without a Status line untouched. Keep the existing "approved" behaviour byte for byte, and run `run-phase-state-tests.sh` to prove it.

### Wave 3 — the skill

- [x] `T4` — `/specclaw:interview-me` skill and its text checks (AC-1, AC-2, AC-3, AC-7, AC-10)
  - Files: plugins/specclaw/skills/interview-me/SKILL.md, plugins/specclaw/tests/run-interview-tests.sh
  - Depends: T1, T2, T3
  - Estimate: medium
  - Kind: impl
  - Context: 47000
  - Notes: The rules from spec.md FR-2 to FR-14 and the edge cases, with the D-numbers left out of the skill text. `disable-model-invocation: true`; description under 300 characters, passes the lint with no baseline entry. Add the text checks to the suite: the frontmatter flag, `AskUserQuestion` named as forbidden, "recommended", "no assumptions", the two cold-reader headings, `specclaw-interview check`, the retry-once-then-unheard rule, the standalone-writes-nothing rule, and the stop-and-ask rule past `proposal`. Also check cold-reader's `model: sonnet` and `tools: [Read]` (AC-4).

### Wave 4 — wiring and docs

- [x] `T5` — `propose` asks "brainstorm?" in both flows (AC-8)
  - Files: plugins/specclaw/skills/propose/SKILL.md, plugins/specclaw/references/full/propose.md, plugins/specclaw/tests/run-interview-tests.sh
  - Depends: T4
  - Estimate: small
  - Kind: impl
  - Context: 44000
  - Notes: Full flow: a new step 2b between step 2 and step 3, plus a Brainstorm section (carry-over rules, which file is "the proposal" per flow, lean rewrite rules). Lean: one line of about 25 words pointing at that section; the lean skill must stay at or under 300 words. Suite cases: the question and the pointer exist in both files, the lean word count, and the Brainstorm section exists. Run `run-lean-flow-tests.sh`.

- [x] `T6` — document the feature in the plugin `CLAUDE.md` (AC-12)
  - Files: plugins/specclaw/CLAUDE.md
  - Depends: T4
  - Estimate: small
  - Kind: docs
  - Context: 48000
  - Notes: A short section after Lifecycle, a Scripts row for `specclaw-interview`, a Tests row for `run-interview-tests.sh`, and a line that `proposal draft` is a valid `specclaw-set-phase` move.

### Wave 5 — version

- [x] `T7` — bump every plugin version to 0.9.22, in its own commit (AC-13)
  - Files: plugins/specclaw/.claude-plugin/plugin.json, plugins/specclaw-bf/.claude-plugin/plugin.json, plugins/specclaw-dash/.claude-plugin/plugin.json, plugins/specclaw-extras/.claude-plugin/plugin.json, plugins/specclaw-fleet/.claude-plugin/plugin.json, plugins/specclaw-review/.claude-plugin/plugin.json, plugins/specclaw-sync/.claude-plugin/plugin.json, .claude-plugin/marketplace.json, plugins/specclaw/.codex-plugin/plugin.json, plugins/specclaw-bf/.codex-plugin/plugin.json, plugins/specclaw-dash/.codex-plugin/plugin.json, plugins/specclaw-extras/.codex-plugin/plugin.json, plugins/specclaw-fleet/.codex-plugin/plugin.json, plugins/specclaw-review/.codex-plugin/plugin.json, plugins/specclaw-sync/.codex-plugin/plugin.json
  - Depends: T1, T2, T3, T4, T5, T6
  - Estimate: small
  - Kind: config
  - Context: 33000
  - Notes: Commit message `chore: bump version to 0.9.22`. Before the PR, rebase onto the latest `main` and re-check the version, since another branch may have bumped it already.

---

## Legend

- `[ ]` Pending
- `[~]` In Progress
- `[x]` Complete
- `[!]` Failed
- `[>]` Deferred

**Task format:** a checkbox, the backticked id, an em dash and the title, then indented `Files:`, `Estimate:`, `Kind:`, `Context:` (from `specclaw-budget estimate`; over 60000 means split), `Depends:` and `Notes:` lines.
