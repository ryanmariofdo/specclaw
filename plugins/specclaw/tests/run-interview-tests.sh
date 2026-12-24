#!/usr/bin/env bash
# run-interview-tests.sh — regression suite for change 073 (proposal review by interview).
#
#   AC-5  specclaw-interview round picks the next understanding-<n> number
#   AC-6  specclaw-interview check needs both cold-reader headings with text
#
# Plain bash + coreutils only. Run from anywhere:
#   bash plugins/specclaw/tests/run-interview-tests.sh
# Exits non-zero if any case fails.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$(cd "$SCRIPT_DIR/../bin" && pwd)"
INTERVIEW="$BIN/specclaw-interview"

pass=0; fail=0
ok()  { pass=$((pass + 1)); printf 'PASS: %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL: %s\n' "$1"; }
check() { # name expected actual
  if [[ "$2" == "$3" ]]; then ok "$1"; else bad "$1 — expected '$2', got '$3'"; fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# --- AC-5: round -------------------------------------------------------------
C="$TMP/change"
mkdir -p "$C"
check "AC-5 round: no interview folder gives 1" "1" "$(bash "$INTERVIEW" round "$C")"
mkdir -p "$C/interview"
check "AC-5 round: empty folder gives 1" "1" "$(bash "$INTERVIEW" round "$C")"
: > "$C/interview/understanding-1.md"
: > "$C/interview/understanding-3.md"
check "AC-5 round: gap 1 and 3 gives 4" "4" "$(bash "$INTERVIEW" round "$C")"
: > "$C/interview/understanding-08.md"
check "AC-5 round: 08 is base ten, gives 9" "9" "$(bash "$INTERVIEW" round "$C")"

# --- AC-6: check -------------------------------------------------------------
good="$TMP/good.md";   printf '## What I understood\nA thing.\n\n## My doubts\nnone\n' > "$good"
nodoubt="$TMP/nd.md";  printf '## What I understood\nA thing.\n' > "$nodoubt"
empty="$TMP/empty.md"; printf '## What I understood\n\n## My doubts\nnone\n' > "$empty"
crlf="$TMP/crlf.md";   printf '## What I understood\r\nA thing.\r\n## My doubts\r\nnone\r\n' > "$crlf"

bash "$INTERVIEW" check "$good" 2>/dev/null; check "AC-6 check: both parts exits 0" 0 $?
trail="$TMP/trail.md"; printf '## What I understood \nA.\n## My doubts\t\nnone\n' > "$trail"
bash "$INTERVIEW" check "$trail" 2>/dev/null; check "AC-6 check: trailing space on a heading exits 0" 0 $?
[[ -x "$INTERVIEW" ]] && ok "specclaw-interview is executable" || bad "specclaw-interview is not executable"
bash "$INTERVIEW" check "$crlf" 2>/dev/null; check "AC-6 check: CRLF reply exits 0" 0 $?
err="$(bash "$INTERVIEW" check "$nodoubt" 2>&1 >/dev/null)"; rc=$?
check "AC-6 check: missing heading exits 1" 1 "$rc"
[[ "$err" == *"My doubts"* ]] && ok "AC-6 check: names the missing part" || bad "AC-6 check: names the missing part — got '$err'"
bash "$INTERVIEW" check "$empty" 2>/dev/null; check "AC-6 check: empty body exits 1" 1 $?
bash "$INTERVIEW" check 2>/dev/null; check "AC-6 check: no argument exits 2" 2 $?
bash "$INTERVIEW" check "$TMP/nope.md" 2>/dev/null; check "AC-6 check: missing file exits 2" 2 $?
bash "$INTERVIEW" bogus x 2>/dev/null; check "usage: unknown verb exits 2" 2 $?

# --- AC-9: set-phase proposal draft --------------------------------------------
SETPHASE="$BIN/specclaw-set-phase"
SC="$TMP/proj/.specclaw"; D="$SC/changes/001-x"
mkdir -p "$D"
printf '# P\n\n**Status:** ✅ Approved\n\nbody\n**Status:** body line\n' > "$D/proposal.md"
bash "$SETPHASE" "$SC" 001-x proposal draft >/dev/null 2>&1; check "AC-9 draft at proposal phase needs no --force" 0 $?
check "AC-9 header flips to Draft" "**Status:** 🟡 Draft" "$(sed -n 3p "$D/proposal.md")"
check "AC-9 a later Status line is untouched" "**Status:** body line" "$(tail -1 "$D/proposal.md")"
check "AC-9 status.md row says Draft" "1" "$(grep -c '🟡 Draft' "$D/status.md")"
bash "$SETPHASE" "$SC" 001-x proposal approved >/dev/null 2>&1
check "AC-9 approve flips it back" "**Status:** ✅ Approved" "$(sed -n 3p "$D/proposal.md")"
bash "$SETPHASE" "$SC" 001-x tasks done >/dev/null 2>&1
bash "$SETPHASE" "$SC" 001-x proposal draft >/dev/null 2>&1; check "AC-9 draft past proposal is refused" 3 $?
bash "$SETPHASE" "$SC" 001-x proposal draft --force >/dev/null 2>&1; check "AC-9 draft past proposal works with --force" 0 $?
D2="$SC/changes/002-y"; mkdir -p "$D2"; printf '# P\nno status line\n' > "$D2/proposal.md"; cp "$D2/proposal.md" "$TMP/before"
bash "$SETPHASE" "$SC" 002-y proposal draft >/dev/null 2>&1
check "AC-9 proposal without a Status line is untouched" "" "$(diff "$TMP/before" "$D2/proposal.md")"

# --- AC-1..4, 7, 10: text checks on the skill and the reviewer charter ---------
SKILL="$SCRIPT_DIR/../skills/interview-me/SKILL.md"
AGENT="$SCRIPT_DIR/../agents/cold-reader.md"
skill="$(cat "$SKILL")"; agent="$(cat "$AGENT")"
has() { [[ "$3" == *"$2"* ]] && ok "$1" || bad "$1 — '$2' not found"; }
has "AC-1 skill is manual-only" "disable-model-invocation: true" "$skill"
has "AC-2 numbered rounds" "numbered rounds" "$skill"
has "AC-2 recommended answer" "**recommended** answer" "$skill"
has "AC-2 yes takes the recommended one" '"yes" takes the recommended' "$skill"
has "AC-2 no assumptions" "**no assumptions**" "$skill"
has "AC-2 picker is forbidden" "Never use \`AskUserQuestion\`" "$skill"
has "AC-3 stop rule: user skip" "says to skip and proceed" "$skill"
has "AC-3 stop rule: fully sure" "fully sure" "$skill"
has "AC-3 bug opening questions" "how to reproduce" "$skill"
has "AC-3 feature opening questions" "out of scope" "$skill"
has "AC-3 standalone or for a change" "standalone, or for change" "$skill"
has "AC-3 standalone writes nothing" "Write no files and start no reviewer" "$skill"
has "AC-7 reviewer gets only the path" "**only the absolute path**" "$skill"
has "AC-7 runs the check" "specclaw-interview check" "$skill"
has "AC-7 retries once" "ask the agent once more" "$skill"
has "AC-7 never writes the understanding itself" "never write the understanding yourself" "$skill"
has "AC-10 stops past proposal" "Later than \`proposal\`:** stop and ask" "$skill"
has "AC-10 force only after a yes" "only after a yes" "$skill"
has "AC-4 reviewer model" "model: sonnet" "$agent"
has "AC-4 reviewer tools" "tools: [Read]" "$agent"
has "AC-4 reads only the given file" "Read only the one file" "$agent"
has "AC-4 understood heading" "## What I understood" "$agent"
has "AC-4 doubts heading" "## My doubts" "$agent"

# --- AC-8: propose asks "brainstorm?" in both flows ------------------------------
FULLP="$(cat "$SCRIPT_DIR/../references/full/propose.md")"; LEANP="$(cat "$SCRIPT_DIR/../skills/propose/SKILL.md")"
has "AC-8 full flow asks brainstorm" 'Brainstorm first?' "$FULLP"
has "AC-8 full flow step 2b sits before step 3" "2b. **Ask once" "${FULLP%%3. Generate*}"
has "AC-8 full flow has a Brainstorm section" "## Brainstorm" "$FULLP"
has "AC-8 carry-over rule is stated" "in this same chat" "$FULLP"
has "AC-8 lean flow asks brainstorm" 'Brainstorm first?' "$LEANP"
has "AC-8 lean flow points at the section" "references/full/propose.md" "$LEANP"
words="$(wc -w < "$SCRIPT_DIR/../skills/propose/SKILL.md")"
(( words <= 300 )) && ok "AC-8 lean propose stays at or under 300 words ($words)" || bad "AC-8 lean propose is $words words"

printf '\nAll interview tests: %d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]]
