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
bash "$INTERVIEW" check "$crlf" 2>/dev/null; check "AC-6 check: CRLF reply exits 0" 0 $?
err="$(bash "$INTERVIEW" check "$nodoubt" 2>&1 >/dev/null)"; rc=$?
check "AC-6 check: missing heading exits 1" 1 "$rc"
[[ "$err" == *"My doubts"* ]] && ok "AC-6 check: names the missing part" || bad "AC-6 check: names the missing part — got '$err'"
bash "$INTERVIEW" check "$empty" 2>/dev/null; check "AC-6 check: empty body exits 1" 1 $?
bash "$INTERVIEW" check 2>/dev/null; check "AC-6 check: no argument exits 2" 2 $?
bash "$INTERVIEW" check "$TMP/nope.md" 2>/dev/null; check "AC-6 check: missing file exits 2" 2 $?
bash "$INTERVIEW" bogus x 2>/dev/null; check "usage: unknown verb exits 2" 2 $?

printf '\nAll interview tests: %d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]]
