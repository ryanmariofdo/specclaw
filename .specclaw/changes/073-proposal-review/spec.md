# Spec: Proposal review by interview

**Change:** 073-proposal-review
**Created:** 2026-12-17
**Status:** 🟡 Draft

## Overview

An optional interview in front of the proposal. `propose` asks once whether to brainstorm. A user who says yes types `/specclaw:interview-me`, answers numbered questions in plain chat, and the answers are saved as `interview/brain_dump.md`. A no-context reviewer (`cold-reader`) reads only that file and says back what it understood, plus its doubts. The user judges "did it understand?". Then the proposal file is rewritten from the interview. The decisions behind every line here are D1–D32 in `interview/decisions.md`.

"The proposal file" is `proposal.md` in the full flow and `change.md` in the lean flow (D26).

## Requirements

### Functional Requirements

- **FR-1 (D2, D24).** `propose`, in both flows, asks once whether to brainstorm, after it creates the change folder and before it writes the proposal file. "No" writes the proposal file exactly as today. "Yes" tells the user to type `/specclaw:interview-me`; `propose` does not start the interview itself.
- **FR-2 (D3).** `/specclaw:interview-me` never starts on its own. Only the user typing it starts it. The one exception is the restart after a reviewer "No" (FR-10).
- **FR-3 (D5).** The interview asks in numbered rounds (Q1, Q2, ...) in a normal chat message, in plain language. Each question has a recommended answer and alternatives. "yes" takes the recommended one; the user may pick an alternative or type their own. It never uses the popup question picker.
- **FR-4 (D4, D20).** It makes no assumptions. It has no round limit. It stops when the user chooses to skip and proceed, or when it has no questions left and is fully sure of the requirement.
- **FR-5 (D22).** One interview, with opening questions by request type. A bug opens with expected result, actual result, how to reproduce and how often. A feature or idea opens with who uses it, what changes for them and what is out of scope.
- **FR-6 (D7, D8, D9).** Inside a change, the interview files live in `.specclaw/changes/<change>/interview/`. The top level of the change folder keeps only finalized documents. `interview-me` creates `interview/` itself.
- **FR-7 (D30).** `interview/brain_dump.md` is written after every round. It is self-contained: it starts with the original request and explains every term, because the reviewer reads nothing else.
- **FR-8 (D6, D19, D23, D32).** After the interview stops, the main session starts the `specclaw:cold-reader` subagent on Sonnet. Its prompt holds only the path to `brain_dump.md`. It reads only that file. It returns what it understood and its doubts, in plain language. The main session saves the reply as `interview/understanding-<n>.md`, one file per round, never overwriting an earlier one (D27).
- **FR-9 (D6).** The user decides "did it understand?" after reading the saved understanding.
- **FR-10 (D29).** On "No", the interview restarts by itself in the same chat, carrying the reviewer's doubts. It first clears each doubt from what the user already said, and asks the user only what it cannot answer. It never guesses.
- **FR-11 (D18, D21, D26).** On "Yes", the proposal file is rewritten whole from the interview, in the normal format. Answered open questions are removed. Questions skipped by the user go under Open Questions with a note that `/specclaw:interview-me` can cover them. In the lean flow, `change.md` and this change's own mock section are regenerated.
- **FR-12 (D13, D28).** If the proposal was approved when it is rewritten, it goes back to Draft and must be approved again before `plan`. `specclaw-set-phase <change> proposal draft` records it and flips the `**Status:**` header to `🟡 Draft`.
- **FR-13 (D11).** The user can run `/specclaw:interview-me` after the proposal file already exists. It updates that file by FR-11.
- **FR-14 (D12, D14, D31).** `interview-me` also works with no change. When active changes exist it asks once, "standalone, or for change `<name>`?", and lists them. With none, it is standalone without asking. Standalone is chat only: no files, no reviewer.
- **FR-15 (D15, D16, D17).** If `propose` runs in the same chat session after a standalone interview, it writes the discussion into `interview/brain_dump.md` from the conversation and runs the reviewer check (FR-8 to FR-11). A new session loses the discussion.

### Non-Functional Requirements

- All user-facing text in the skill and the reviewer's output is plain language, no jargon.
- No new runtime dependency. The one new script is bash and coreutils only, and shellcheck-clean.
- The lean `propose` skill stays at or under 300 words (the existing lean-flow test).
- The new skill's description passes the description lint outright, with no baseline entry.
- A new test suite covers every checkable item below and is registered in `.github/workflows/ci.yml`.

## Acceptance Criteria

- **AC-1.** `plugins/specclaw/skills/interview-me/SKILL.md` exists with `disable-model-invocation: true`, and its description passes `run-description-lint-tests.sh` with no new baseline entry. [FR-2]
- **AC-2.** The skill text requires numbered rounds, a recommended answer plus alternatives for every question, "yes" for the recommended answer, plain language, and no assumptions. It names `AskUserQuestion` as forbidden. [FR-3, FR-4]
- **AC-3.** The skill text states the stop rules (user skip, or no questions left and fully sure), the bug-versus-feature opening questions, the standalone-or-for-a-change question, and that standalone writes no files and starts no reviewer. [FR-4, FR-5, FR-14]
- **AC-4.** `plugins/specclaw/agents/cold-reader.md` exists with `model: sonnet` and `tools: [Read]` and no other tool, and its text says to read only the file it is given and to answer with a `## What I understood` heading and a `## My doubts` heading. [FR-8]
- **AC-5.** `specclaw-interview round <change>` prints `1` when `interview/` is missing or has no `understanding-*.md`, and prints one more than the highest existing number otherwise (a gap such as `1` and `3` gives `4`). [FR-8]
- **AC-6.** `specclaw-interview check <file>` exits 0 when the file has both headings with text under each, exits 1 and names the missing part otherwise, and exits 2 on a usage error (no argument, missing file). [FR-8]
- **AC-7.** The skill text tells the main session to start `specclaw:cold-reader` with only the absolute path to `brain_dump.md`, to run `specclaw-interview check` on the reply, to retry once on failure, and then to report the reviewer as unheard rather than write the understanding itself. [FR-8]
- **AC-8.** `references/full/propose.md` asks "brainstorm?" between step 2 and step 3 and holds a Brainstorm section with the carry-over rules. `skills/propose/SKILL.md` asks the same question in one added line, points to that section, and stays at or under 300 words. `run-lean-flow-tests.sh` passes. [FR-1, FR-15]
- **AC-9.** `specclaw-set-phase .specclaw <change> proposal draft` rewrites the `**Status:**` header of `proposal.md` to `🟡 Draft`, writes `🟡 Draft` in the Proposal row of `status.md`, and is accepted without `--force` while the recorded phase is `proposal`. When the recorded phase is later than `proposal` it is refused without `--force`, as today. Approving flips the header back to `✅ Approved`. [FR-12]
- **AC-10.** The skill text says that when the recorded phase is later than `proposal` it stops and asks the user before rewriting, because `plan` has to be run again, and uses `--force` only after a yes. [FR-12, FR-13]
- **AC-11.** `plugins/specclaw/tests/run-interview-tests.sh` passes and is registered in `.github/workflows/ci.yml`. `run-phase-state-tests.sh`, `run-lean-flow-tests.sh`, `run-description-lint-tests.sh` and `run-bootstrap-hook-tests.sh` still pass.
- **AC-12.** `plugins/specclaw/CLAUDE.md` describes the skill, the `cold-reader` agent, the `specclaw-interview` script and the new test suite, with the same facts as this spec.
- **AC-13.** In a separate commit, every `plugins/*/.claude-plugin/plugin.json`, every entry in `.claude-plugin/marketplace.json` and every `plugins/*/.codex-plugin/plugin.json` carries the same new version, `0.9.22`.

## Edge Cases

- **Interrupted interview.** `brain_dump.md` already exists when `interview-me` starts for the change: the skill reads it and continues from it instead of starting over (D30 makes this possible).
- **No active change, no folder.** Standalone, no question asked.
- **Reviewer output malformed or empty.** One retry, then "unheard". The main session never writes an understanding itself.
- **Reviewer says it understood and has no doubts.** The `## My doubts` heading still holds text, such as "none"; `check` accepts that.
- **Skip with unanswered questions.** They become Open Questions with the `/specclaw:interview-me` note; nothing is guessed.
- **Approved change already past `proposal`.** See AC-10; the user decides.
- **Lean flow rewrite.** Only this change's own mock section is touched; no other change's section is edited.
- **Gaps in `understanding-<n>.md` numbers.** The next number is the highest plus one, never a reused one.

## Dependencies

- Existing: `specclaw-set-phase`, `specclaw-update-status`, `specclaw-validate-change`, the `Agent` tool and the plugin agent loader.
- No new package.

## Notes

- Nothing in this change touches `plan`, `build`, `verify`, `pr` or `archive`, and the router in `using-specclaw` is not edited (nothing routes to a manual-only skill; editing the router would also require the trigger matrix in the PR).
- The "no popup picker" rule rests on the skill text and a test that the text says it (AC-2). A hook that blocks the picker was left out; it is the upgrade if a model is seen using the picker anyway.
