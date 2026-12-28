---
description: Interview the user in numbered rounds to pin down a request before its proposal is written, and have a reader with no context say it back. Type it yourself, for a change or standalone.
disable-model-invocation: true
---

# specclaw interview-me

An interview in plain chat. It starts only because the user typed `/specclaw:interview-me`. The one exception is the restart in step 7.

## Rules for every question

- Ask in numbered rounds (Q1, Q2, ...) in a normal chat message. **Never use `AskUserQuestion` or any popup picker.**
- Each question has a **recommended** answer and two or three alternatives. "yes" takes the recommended one. The user may pick an alternative or type their own.
- Plain language, short sentences, no jargon.
- Make **no assumptions**. If you are not sure, ask. There is no round limit.
- Open by request type. A **bug**: expected result, actual result, how to reproduce, how often. A **feature or idea**: who uses it, what changes for them, what is out of scope.
- **Stop** only when the user says to skip and proceed, or when you have no questions left and are fully sure.

## Steps

1. **Mode.** List the folders in `.specclaw/changes/`, not `archive/`. With active changes, ask once: "standalone, or for change `<name>`?" and list them. With none, it is standalone; do not ask.
2. **Standalone** is chat only. Write no files and start no reviewer. Interview by the rules, then tell the user to run `/specclaw:propose` **in this same chat** to carry the discussion over. A new chat loses it.
3. **For a change**, create `.specclaw/changes/<change>/interview/`. If `interview/brain_dump.md` already exists, read it and continue from it. If the proposal file already exists (`proposal.md`, or `change.md` in the lean flow), read it too.
4. After **every round**, rewrite `interview/brain_dump.md`. It must stand alone, because the reader sees nothing else: start with the original request, explain every term, then list the questions and answers per round, the decisions so far, and the questions not yet answered.
5. When the interview stops, start the `specclaw:cold-reader` agent (Sonnet). Its prompt is **only the absolute path** to `brain_dump.md`, nothing else.
6. Run `specclaw-interview check <reply file>` on the reply. If it fails, ask the agent once more. If it fails again, tell the user the reader went unheard; **never write the understanding yourself.** On success, get the number from `specclaw-interview round .specclaw/changes/<change>` and save the reply as `interview/understanding-<n>.md`. Never overwrite an earlier one. Show it to the user and ask: "Did it understand?"
7. **No:** restart the interview in this chat, with the reader's doubts. Clear each doubt from what the user already said. Ask the user only what you cannot answer. Never guess. Then repeat from step 4.
8. **Yes:** rewrite the proposal file whole, in its normal format. Remove open questions that were answered. Put each question the user skipped under Open Questions, with a note that `/specclaw:interview-me` can cover it. In the lean flow, regenerate `change.md` and this change's own mock section only; never touch another change's section.
9. If the proposal was approved: read the recorded phase in `state.json`. At `proposal`, run `specclaw-set-phase .specclaw <change> proposal draft`. **Later than `proposal`:** stop and ask the user first, because `/specclaw:plan` must be run again. Use `--force` only after a yes. The proposal needs approving again.
10. Run `specclaw-update-status .specclaw`. Tell the user the next step: approve the proposal.
