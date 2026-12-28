# specclaw propose

**Optional plugins:** `specclaw-gh-sync`, `specclaw-azdo-*` and `specclaw-jira-issue` come from specclaw-sync. Skip any step whose command is not on PATH (`command -v`).

**First, run** `specclaw-ensure-init .specclaw` — idempotently creates `.specclaw/` if it doesn't exist (silent if already initialized; auto-inits using the current directory's basename as the project name).

**Timing (change 028).** Open a phase span when you start and close it when the artifact is written — `specclaw-timer start .specclaw <change> propose --kind phase --label propose || true`, then `specclaw-timer stop .specclaw <change> propose || true`. Cheap, and it finally answers how long this phase costs us. Both calls end in `|| true`: a stopwatch is never a reason to stop.

Create a new proposal for a change.

**If the user hasn't yet provided enough detail to draft the proposal (e.g. they just said "i have a proposal" with no specifics), ask once for the essentials inside this skill — what's the idea, what problem does it solve — then proceed to the steps below. Do not wait for a separate turn to invoke this skill.**

1. Name the change `<NNN>-<slug>` — e.g. `001-init-repo`:
   - **Backfill offer — do this first, because a backfill changes the next number.** Run `specclaw-renumber-changes .specclaw` with no `--apply`: it is dry-run by default and renames nothing. If it prints a plan, unnumbered folders exist — show the user the full `old → new` list and ask **once** whether to apply it. On a yes, re-run with `--apply`; on a no, proceed with creating the new numbered change alone. No "already asked" flag is needed: the offer is conditioned on unnumbered folders existing, so it self-clears the moment a backfill runs.
   - Run `specclaw-next-change-number .specclaw` for `<NNN>`, and slugify the user's idea (lowercase, hyphens, no spaces) for `<slug>`. Join them with a hyphen. Never format the number by hand — `specclaw-next-change-number` owns that rule and is the only place it lives.

   From here on `<change-name>` means the full numbered name, prefix included.
2. Create `.specclaw/changes/<change-name>/`. If the idea names an issue, work item or PR, run `specclaw-suggest .specclaw sync` and show any line it prints, at most once per session; if the user says no, run `specclaw-suggest .specclaw --dismiss sync`.

2b. **Ask once: "Brainstorm first?"** Do it after the folder exists and before any proposal file is written. **No:** go on to step 3 as usual. **Yes:** create `status.md` as step 3 describes, tell the user to type `/specclaw:interview-me` and stop; that skill writes `proposal.md` itself. Skip this question when the carry-over below applies. See **Brainstorm**.

3. Generate `proposal.md` from `$CLAUDE_PLUGIN_ROOT/templates/proposal.md`. Fill in: problem statement, proposed solution, scope (in / out), impact (files, complexity, risk), open questions.
   - Also generate `.specclaw/changes/<change-name>/status.md` from `$CLAUDE_PLUGIN_ROOT/templates/status.md`. Fill in: `{{title}}` and `{{change_name}}`, `{{date}}` / `{{updated}}` with today's date, and the phase rows — set Proposal status to `🟡 Draft` and the remaining phases (Spec, Design, Tasks, Build, Verify) to pending. Leave task/agent/issue sections empty for now.
4. **Size the change** (spike / bounded / architectural) and write it into the proposal's
   `**Size:**` line under Impact.

   | Size | It is this when… | Artifacts `plan` writes |
   |---|---|---|
   | **spike** | the output is an *answer*, and anything built is throwaway | `findings.md` only — `build`, `verify` and `pr` are refused |
   | **bounded** | an existing flow in this repo is being altered — a flag, an endpoint, a one-file fix | `spec.md` (with an `## Approach` section carrying the file map) + `tasks.md`, **no `design.md`** |
   | **architectural** | a new subsystem, or an interface others will depend on | `spec.md` + `design.md` + `tasks.md` |

   **Announce the classification with its one-sentence reason** before presenting the proposal —
   *"this alters `specclaw-verify collect`, which already exists → bounded"* — so the operator can
   override it in the approval reply in one message rather than discovering the ceremony later.

   **The approval gate does not scale with the size.** A five-line proposal for a bounded change
   still needs approval before `plan`. Ceremony scales; the gate never does.

5. Present the proposal to the user for review.
6. Update `.specclaw/STATUS.md` via `specclaw-update-status .specclaw`.
7. **GitHub sync** (if `github.sync: true` in `config.yaml`): run `specclaw-gh-sync create .specclaw <change-name>` to create a GitHub Issue for the proposal. Validation (proposal.md must exist) is enforced by `specclaw-validate-change`.
8. **Azure Boards sync** (if `azdo.boards.sync: true` in `config.yaml`): run `specclaw-azdo-issue create .specclaw <change-name>` to create a Work Item. Idempotent — safe to re-run.
9. **Jira sync** (if `jira.enabled: true` in `config.yaml`): run `specclaw-jira-issue create .specclaw <change-name>` to create a Jira issue. Idempotent — safe to re-run.
10. **Once the user approves the proposal**, record the phase *and the size*: `specclaw-set-phase .specclaw <change-name> proposal approved --size <spike|bounded|architectural>`. If the operator overrode the classification in their approval reply, that is the size that gets recorded. A change recorded with no size reads as `architectural` everywhere — today's behaviour — so omitting the flag costs ceremony, never correctness. `specclaw-set-phase` is the only writer of phase state — it records `state.json`, upserts the Proposal row in `status.md`, and flips the `**Status:**` header of `proposal.md` to `✅ Approved`. Never hand-edit those rows or that header. Until approval the template's `🟡 Draft` row and header stand. Then run `specclaw-update-status .specclaw`, so the dashboard stops saying Draft.

Do not proceed to `/specclaw:plan` until the user has approved the proposal.

## Brainstorm

"The proposal file" is `proposal.md` in the full flow and `change.md` in the lean flow. `/specclaw:interview-me` rewrites it whole after the user says the reader understood (`skills/interview-me/SKILL.md`).

**Carry-over.** If a standalone `/specclaw:interview-me` ran earlier **in this same chat**, do not ask "brainstorm?". Write the discussion into `.specclaw/changes/<change-name>/interview/brain_dump.md` from the conversation (self-contained, as the skill describes), then run the skill's reviewer steps (cold-reader, `specclaw-interview check`, `understanding-<n>.md`, "did it understand?"). Write the proposal file only after "Yes". A new chat has lost the discussion; ask "brainstorm?" as usual.

**Lean flow.** After "Yes", regenerate `change.md` and this change's own mock section. Never edit another change's section.

## Teaching mode (if `teach.enabled: true`)

Check with `specclaw-teach .specclaw status`. When enabled, after presenting the proposal:

1. Show a **stack table** of every technology this change touches — libraries included, not just categories (`kafka` and `kafkajs` are different things to know) — with what each is for *in this project* and where it appears. Mark which parts are learning surface versus plumbing.
2. Ask for the user's level on **every row**: **(a)** never used it, **(b)** theory only, **(c)** shipped with it, **(d)** deep — via `AskUserQuestion`, batched 4 at a time in first-needed order. Record each: `specclaw-teach .specclaw level <tech> <a|b|c|d> self`. Being asked is not overhead — it's how the user sees the surface area of the work.
3. Spot-check every (c)/(d) claim with one specific question and correct it silently if it doesn't hold.

Never assume a level in either direction. Protocol: `references/teaching-mode.md`.
