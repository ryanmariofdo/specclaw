# Decisions: proposal-review (change 073)

Source: `idea.md`, `feat_ Proposal Review.png`, and the interview in chat. One line per decision, newest at the bottom. Nothing here is built yet.

## Decided

- **D1. Entry point is unchanged.** The user runs `/specclaw:propose <request>` (idea, feature or bug), as today.
- **D2. Propose asks once: "do you want to brainstorm?"** Asked before `proposal.md` is written.
  - **No:** `proposal.md` is written as it is today, open questions included.
  - **Yes:** propose does not start the interview. The user types `/specclaw:interview-me` themselves.
- **D3. `/specclaw:interview-me` never runs on its own.** Only a typed command starts it.
- **D4. The goal of the interview is a proposal with zero open questions.** The AI makes no assumptions. It avoids them by interviewing until it has everything the user needs, so there is nothing left to assume.
- **D5. How the interview asks.**
  - Numbered rounds (Q1, Q2, ...) in a normal chat message, in plain language, no jargon.
  - Each question has a recommended answer and some alternatives. The user replies "yes" for the recommended one, picks an alternative, or types their own.
  - It must not use Claude's popup question picker, because pickers push preset answers.
  - It can run more than one round, until nothing required is missing.
- **D6. The reviewer check.**
  - Everything learned in the interview goes into `brain_dump.md`.
  - A subagent with no context and no memory reads only `brain_dump.md` and writes `understanding.md` in its own words. It says what it understood and lists its doubts, in simple plain language.
  - The user judges "did it understand?". Yes: `proposal.md` is written. No: the doubts go back into another interview round.

- **D7. Interview files live in a subfolder of the change folder**, `.specclaw/changes/073-<slug>/<subfolder>/`. The top level of each change folder then holds only the finalized documents.

- **D8. The subfolder is called `interview/`.** So `brain_dump.md` and `understanding.md` live in `.specclaw/changes/073-<slug>/interview/`.

- **D9. `propose` still creates the change folder** (step 2), as today. `/specclaw:interview-me` creates the `interview/` subfolder inside it and runs the interview. The user may also step back and run it after choosing not to brainstorm.

- **D10 (replaced by D12). ~~`interview-me` needs an existing change folder.~~** Superseded: the user wants it usable on its own.
- **D11. The user can step back after `proposal.md` exists.** Flow: user chose "no brainstorm", got `proposal.md`, then wants the requirement brainstormed. They run `/specclaw:interview-me`, go through the interview and reviewer check, and `proposal.md` is then updated. The goal is a better-optimized proposal and plan.

- **D12. `/specclaw:interview-me` is a standalone skill too.** It works inside the specclaw pipeline and outside it, with no change folder and no `propose` first. It is useful on its own for brainstorming any requirement. If the interview goes well and the user then runs `propose`, what was discussed becomes the proposal, and the interview is not repeated.
- **D13. Re-approval.** If the proposal was already approved when `interview-me` updates it, the updated `proposal.md` goes back to Draft and must be approved again before `plan`.

- **D14. Standalone mode writes no files.** Without a proposed change, `/specclaw:interview-me` is chat only: no `brain_dump.md`, no `understanding.md`, no reviewer agent. It is for brainstorming and finding out what the user can build. The files and the reviewer check happen only for a real change.
- **D15. Carry-over.** When the user then makes it a proposal, what was discussed in the standalone interview is carried into that change's `interview/` folder as the `brain_dump.md` and the rest of the files.

- **D16. Carry-over works within the same chat session only.** When the user runs `propose` after a standalone interview, `propose` writes the discussion into `interview/brain_dump.md` from the conversation. In a new session the discussion is gone and the interview is run again.

- **D17. The reviewer still runs after a carry-over.** `propose` writes `brain_dump.md` from the chat, the no-context reviewer reads only that file and writes `understanding.md`, and the user confirms "did it understand?" before `proposal.md` is written.

- **D18. The update rewrites `proposal.md` whole** from the interview result, in the normal proposal format. Open questions the interview answered are removed. Git keeps the old version.

- **D19. The reviewer reads only `brain_dump.md`.** It is a new person with no idea what is going on and no idea what the requirement is about. It writes what it understood, and any questions or doubts, into the same `understanding.md`. It does not read the codebase.

- **D20. No round limit, and two ways to stop.** More questions means better understanding and fewer assumptions, so the interview keeps going. It stops when either (a) the user chooses to skip and proceed with the answers given so far, at any point, or (b) Claude has no questions left and is 100% sure of the requirement with no assumptions.

- **D21. Skipped questions become Open Questions.** If the user skips, the unanswered questions go under `## Open Questions` in `proposal.md`, as proposals work today. Nothing is guessed. A short note beside them says they can be covered by running `/specclaw:interview-me`.

- **D22. One interview, different opening questions by request type.** A bug starts with what was expected, what happened, how to reproduce it and how often. A feature or idea starts with who uses it, what changes for them and what is out of scope. All other rules (no assumptions, recommended answers, plain language) are the same.

- **D23. The reviewer runs on Sonnet.** One small job per round: read `brain_dump.md`, write `understanding.md`. One spawn per round.

- **D24. Both flows get the "brainstorm?" question.** The full flow (`references/full/propose.md`, between steps 2 and 3) and the lean flow (`skills/propose/SKILL.md`). The lean skill file keeps its 300-word limit, so its addition is one line that points to `/specclaw:interview-me`.
- **D25. Follow SpecClaw's guidelines for merging.** Bump every plugin version in a separate commit before the PR (all `.claude-plugin/plugin.json`, all marketplace entries, and the `.codex-plugin/plugin.json` files that carry the same version). Register any new test suite in `.github/workflows/ci.yml`. Start a new change `073-<slug>` through `/specclaw:propose` and the lifecycle. Rebase onto the latest `main` before the PR so it merges without conflict.

- **D26. "The proposal" means a different file per flow.** In the full flow it is `proposal.md`. In the lean flow it is `change.md`. Every rule above about updating or rewriting the proposal applies to whichever file the flow uses.
- **D27. `understanding.md` is kept per round**, not overwritten. Planned names: `understanding-1.md`, `understanding-2.md`, and so on, in `interview/`.
- **D28. Moving an approved proposal back to Draft (D13)** is a technical detail, settled in the proposal (the phase script refuses backward moves without `--force`).
- **D29. After the reviewer answers "No", the interview starts again by itself.** It is the one exception to D3. It carries the reviewer's doubts, because the chat session knows more than the no-context reviewer and can clear them up, asking the user only what it cannot answer itself from what the user already said. It never guesses.

- **D30. `brain_dump.md` is written after every round**, not only at the end. A skip, a crash or an early reviewer check then loses nothing.
- **D31. Standalone or for a change: it asks.** When active changes exist, `/specclaw:interview-me` asks once, "standalone, or for change `<name>`?", listing the active changes. It never guesses. With no active change it is standalone without asking.

- **D32. The reviewer subagent is called `cold-reader`.** It appears as `specclaw:cold-reader`, with its charter in `plugins/specclaw/agents/cold-reader.md`. It is a subagent started with the Agent tool, given only the path to `interview/brain_dump.md`, with read-only tools. The skill is `plugins/specclaw/skills/interview-me/SKILL.md` (core plugin, `/specclaw:interview-me`).

## Still open

- Nothing. The proposal for change 073 is written; it waits for approval.
