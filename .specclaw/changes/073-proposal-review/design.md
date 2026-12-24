# Design: Proposal review by interview

**Change:** 073-proposal-review
**Created:** 2026-12-17

## Technical Approach

Most of this change is instruction text that a model follows (a skill and an agent charter). The two things a script can decide are small and are done by scripts, in line with the repo's split ("bash owns every number and verdict, the model owns judgement"):

- `specclaw-interview round` picks the next `understanding-<n>.md` number, so an earlier round is never overwritten (D27).
- `specclaw-interview check` decides whether the reviewer's reply has the two required parts, so "did the reviewer answer" is not a model's opinion.
- `specclaw-set-phase` learns one new move, `proposal draft`, so a rewritten proposal goes back to Draft through the one place that writes phase state.

The `propose` change is one new step in each flow. The rules for carry-over live in one place, a Brainstorm section of `references/full/propose.md`, and the lean skill points at it with one line, which keeps the lean file inside its 300-word limit (it is at 270 words today).

## Architecture

```
/specclaw:propose <request>
   ├─ create .specclaw/changes/<change>/            (step 2, unchanged)
   ├─ ask once: "brainstorm first?"                 (new, both flows)
   │    ├─ no  → write proposal file as today
   │    └─ yes → tell the user to type /specclaw:interview-me
   │              (or, standalone interview earlier this session: carry over, see below)
   │
/specclaw:interview-me      (manual only)
   ├─ which target?  active changes exist → ask "standalone, or for <change>?"
   │    ├─ standalone → chat only, no files, no reviewer          (D14)
   │    └─ for <change> → mkdir interview/
   ├─ rounds: numbered Qs, recommended answer + alternatives, no picker
   │     after each round → append confirmed answers to interview/brain_dump.md
   ├─ stop: user skips, or no questions left and fully sure
   ├─ reviewer: Agent(specclaw:cold-reader, prompt = path to brain_dump.md)
   │     → specclaw-interview check <reply> (retry once, else "unheard")
   │     → save as interview/understanding-<n>.md   (n from specclaw-interview round)
   ├─ ask the user: "did it understand?"
   │    ├─ no  → restart the interview by itself with the doubts (D29), loop
   │    └─ yes → rewrite the proposal file whole (D18)
   │              approved before? → specclaw-set-phase … proposal draft
   └─ specclaw-update-status
```

Carry-over (D15–D17): when `propose` runs in a session that already held a standalone interview, it does not ask "brainstorm?". It writes `interview/brain_dump.md` from the conversation and then runs the same reviewer steps as above, then writes the proposal file only after "Yes".

## File Changes Map

| File | Action | Description |
|------|--------|-------------|
| `plugins/specclaw/skills/interview-me/SKILL.md` | create | The manual-only skill: modes, round format, stop rules, brain dump format, reviewer step, rewrite step, edge cases |
| `plugins/specclaw/agents/cold-reader.md` | create | The reviewer charter: `model: sonnet`, `tools: [Read]`, reads only the given file, two headings out |
| `plugins/specclaw/bin/specclaw-interview` | create | `round <change>` and `check <file>`; bash and coreutils; exit 0, 1 for a failed check, 2 for usage |
| `plugins/specclaw/bin/specclaw-set-phase` | edit | `proposal draft` flips the proposal header to `🟡 Draft`; `draft` gets the 🟡 status icon |
| `plugins/specclaw/skills/propose/SKILL.md` | edit | One line in the lean flow: ask "brainstorm?", point at the Brainstorm section |
| `plugins/specclaw/references/full/propose.md` | edit | New step 2b (ask) and a Brainstorm section: carry-over, which file is "the proposal", lean rewrite rules |
| `plugins/specclaw/tests/run-interview-tests.sh` | create | One check per acceptance criterion that text or a script can decide |
| `plugins/specclaw/tests/run-phase-state-tests.sh` | edit | Cases for `proposal draft` (header, status row, no `--force` at proposal phase, refusal past it) |
| `.github/workflows/ci.yml` | edit | Register `run-interview-tests.sh` |
| `plugins/specclaw/CLAUDE.md` | edit | A short section, a Scripts row, a Tests row |
| all `plugin.json` and `marketplace.json` version fields | edit | `0.9.21` to `0.9.22`, in its own commit |

## Data Model Changes

None. New files are plain markdown under `.specclaw/changes/<change>/interview/`:
`brain_dump.md` (self-contained, starts with the original request, one block per round: the questions, the answers, then a list of decisions so far and a list of questions not yet answered) and `understanding-<n>.md` (the reviewer's reply, saved as it came). `state.json` gains no field.

## API Changes

- New command `/specclaw:interview-me`.
- New script `specclaw-interview round <change>` (prints a number) and `specclaw-interview check <file>`.
- `specclaw-set-phase <change> proposal draft` is a new accepted status, same arguments as before.

## Key Decisions

1. **Reviewer reads a file path, not pasted text.** The main session passes only the absolute path; the agent has `tools: [Read]`, so it cannot run commands, write files, or read anything it is not pointed at. (It could still read other files if it chose to; the charter forbids it, and `Read` alone is the smallest tool set that works. A reviewer that cannot ignore its charter would need a sandbox, which this repo does not have.)
2. **The main session saves the reviewer's reply**, because the agent has no `Write`. This is the same shape the removed panel used for its classifier.
3. **`check` is a script, not a judgement.** The reviewer's reply passes when it has the two headings with text under each. Whether the understanding is *right* stays with the user.
4. **Draft goes through `specclaw-set-phase`.** The plugin rule is that it is the only phase writer. `draft` at the same `proposal` rank needs no `--force` (equal rank is allowed). Past `proposal`, the refusal stays, and the skill asks the user before using `--force`, because the plan and tasks are stale once the proposal changes. This is a choice the user can overturn (see the plan summary).
5. **Resume instead of restart.** If `brain_dump.md` exists when `interview-me` starts for a change, it reads it and continues. This follows from writing it after every round (D30); it is the default and can be dropped.
6. **No router edit.** Nothing routes to a manual-only skill, and a router edit would force the trigger matrix into the PR.
7. **The picker ban is text plus a test of the text.** A PreToolUse hook that denies the picker would make it hard, but it adds a hook for a failure nobody has seen. Upgrade if it happens.
8. **Lean rewrite touches only `change.md` and this change's own mock section.** The lean skill's existing rule, "never edit another change's section", still holds.

## Risks & Mitigations

- **The skill is text a model must follow.** The no-assumptions and no-picker rules can be broken. Mitigation: the rules are stated early and in short sentences, a test pins the wording, and `check` plus the user's "did it understand?" catch a weak interview.
- **`brain_dump.md` written badly makes the reviewer useless.** Mitigation: the skill requires it to start with the original request and to explain every term; the reviewer's doubts expose gaps, and D29 sends them back.
- **Lean skill word limit.** Mitigation: one line, about 25 words, headroom of 30; the existing lean-flow test fails the build if it is exceeded.
- **Version conflict at merge.** Other local branches also bump the version. Mitigation: the bump is the last task and its own commit; rebase onto the latest `main` and re-bump right before the PR (D25).
- **`--force` past `proposal` could hide stale plans.** Mitigation: only after the user's yes, and the skill tells them to re-run `/specclaw:plan`.

## Grounding sources

- `plugins/specclaw/CLAUDE.md`: "`specclaw-set-phase` is the only writer" and "equal rank is allowed (re-running verify, updating a PR URL)" and "A transition to a lower rank is refused unless `--force`". These fix decision 4.
- `plugins/specclaw/CLAUDE.md`: "**every one must be registered in `.github/workflows/ci.yml`** — an unregistered suite silently never runs". This is why the CI registration is part of the first task.
- `plugins/specclaw/CLAUDE.md`: "**A new skill gets no entries** and must pass outright from its first commit". This is AC-1's lint requirement.
- `plugins/specclaw/CLAUDE.md`: "Any PR that edits a `SKILL.md` description, or the router in `skills/using-specclaw/`, carries the trigger matrix in its body." This is why the router is not edited (decision 6) and why the `propose` edit changes the body only, not its description.
- `plugins/specclaw/tests/run-lean-flow-tests.sh` (AC-5): lean skills must be `≤300 words`. This is the limit on the lean line.
