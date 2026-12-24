# Proposal: Proposal review by interview

**Created:** 2026-12-17
**Status:** ✅ Approved

Size waiver: about 1800 of the counted lines are deletions from the party-panel removal commit 44d5648, done at the developer's request before this change. This change itself adds about 266 production lines.

## Problem

AI-written proposals rest on assumptions the user never sees. Today `propose` writes `proposal.md` straight from the request and lists whatever it could not settle under Open Questions. The old party panel (removed in commit 44d5648) did not help: its reviewers read only `proposal.md`, never said back what they understood, and so a misreading of the requirement stayed invisible.

The user wants a way to be interviewed first, so the proposal ends with no assumptions and no open questions, and a reader with no context proves it is understandable.

## Proposed Solution

Add an optional interview step in front of the proposal, built from the user's design in `interview/` (decisions D1–D32, `idea.md` and the flow diagram).

1. **`propose` asks once: "do you want to brainstorm?"** It asks after it creates the change folder and before it writes the proposal, in both the full and the lean flow. "No" writes the proposal exactly as today.
2. **`/specclaw:interview-me` is a new skill.** It only runs when the user types it. It asks numbered rounds in a normal chat message, in plain language, each question with a recommended answer and alternatives ("yes" takes the recommended one; the user can type their own). It never uses the popup question picker and never assumes. It keeps going until it has no questions and is 100% sure, or until the user chooses to skip.
3. **Files, only inside a real change:** `interview/brain_dump.md` (written after every round) and `interview/understanding-<n>.md` (one per round).
4. **A no-context reviewer, `cold-reader`.** A Sonnet subagent (`specclaw:cold-reader`) that knows nothing about the conversation reads only `brain_dump.md` and returns what it understood plus its doubts, in plain language. The main session saves that as `understanding-<n>.md`.
5. **"Did it understand?"** The user decides. Yes: the proposal file is rewritten whole from the interview (`proposal.md` in full flow, `change.md` in lean), with the answered open questions gone, and an already-approved proposal goes back to Draft for re-approval. No: the interview restarts by itself, carrying the reviewer's doubts, and clears them from what the user already said, asking only what it cannot answer.
6. **Skipping** at any point proceeds with the answers so far. Unanswered questions go under Open Questions with a note that `/specclaw:interview-me` can cover them.
7. **Standalone use.** `interview-me` also works outside a change. It asks "standalone, or for change `<name>`?" when active changes exist. Standalone is chat only: no files, no reviewer. If the user then runs `propose` in the same session, the discussion is written into `interview/brain_dump.md` and the reviewer still runs.
8. **Bug versus feature.** One interview; a bug opens with expected, actual, how to reproduce and how often, a feature or idea with who uses it, what changes and what is out of scope.

## Scope

### In Scope
- New skill `/specclaw:interview-me` in the core plugin (`plugins/specclaw/skills/interview-me/SKILL.md`), manual-only.
- New `cold-reader` agent (`plugins/specclaw/agents/cold-reader.md`), model Sonnet, read-only tools, reads only `brain_dump.md`.
- The "brainstorm?" question in `skills/propose/SKILL.md` (lean, one line, within its word limit) and `references/full/propose.md` (full).
- The `interview/` folder, per-round `understanding-<n>.md`, and the whole-file rewrite with re-approval.
- A router line in `using-specclaw`, tests registered in CI, a line in the plugin `CLAUDE.md`.
- The version bump in its own commit, per the repo rule.

### Out of Scope
- The reviewer reading the codebase (decision D19).
- Saving standalone interviews or carrying a discussion across sessions (D14, D16).
- Any change to `plan`, `build`, `verify`, `pr` or `archive`.
- A panel of role seats, a classifier or a tally; the old panel is gone and nothing replaces it.
- Reviewing spec, design or tasks with fresh eyes.
- Starting the interview automatically, except the restart after a "No" (D29).

## Impact

- **Size:** architectural (a new skill and a new agent, and the entry point `propose` changes in both flows)
- **Files affected:** about 12 new or edited, plus the version files (estimated)
- **Complexity:** medium
- **Risk:** medium (the skill is text that a model must obey: the no-assumptions rule and the no-picker rule rest on instructions alone)

## Open Questions

No open question remains from the interview. Three technical points are settled at `plan`, not by the user:

- (D28) Moving an approved proposal back to Draft: `specclaw-set-phase` refuses backward moves without `--force`, so the mechanism is chosen at plan.
- The "no popup picker" rule can only be written into the skill text; whether the skill can also forbid the picker tool is checked at plan.
- How the `cold-reader` output is checked (D32 fixes the spawn: Agent tool, only the path to `brain_dump.md`, read-only tools) is designed at plan.

## Dependency Bypass

<!-- Not applicable: no backlog item is built ahead of a dependency. -->

## Item Split

<!-- Not applicable: this proposal records no item split. -->

## Resumes Split

<!-- Not applicable: this proposal resumes no earlier split. -->

---

**To proceed:** Review this proposal and approve to begin planning.
