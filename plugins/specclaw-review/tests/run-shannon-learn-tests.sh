#!/usr/bin/env bash
# run-shannon-learn-tests.sh — `specclaw-review learn --shannon` / `--leak-check` (change 074).
#
# Offline, synthetic fixtures only (no client data, no Shannon text). One check per acceptance criterion
# AC-1..AC-8, plus edge cases.
# shellcheck disable=SC2016  # check() evals its single-quoted condition later
set -uo pipefail

PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SR="$PLUGIN_DIR/bin/specclaw-review"
FX="$PLUGIN_DIR/tests/fixtures/shannon"
FAILS=0
ok() { echo "PASS: $1"; }
ko() { echo "FAIL: $1"; FAILS=$((FAILS + 1)); }
check() { if eval "$2"; then ok "$1"; else ko "$1"; fi; }

TMP="$(mktemp -d)"
if [ -n "${KEEP:-}" ]; then echo "TMP=$TMP"; else trap 'rm -rf "$TMP"' EXIT; fi
export PYTHONDONTWRITEBYTECODE=1 PYTHONUTF8=1 PYTHONIOENCODING=utf-8

# parsed <file>: one line per finding — class cwe severity method route kind fp
parsed() {
  python3 - "$PLUGIN_DIR/lib" "$1" <<'PY'
import sys
sys.path.insert(0, sys.argv[1])
import shannon
for f in shannon.parse(sys.argv[2]):
    print(" ".join(f[k] or "-" for k in ("class", "cwe", "severity", "method", "route", "kind", "fp")))
PY
}

# ── T1: parse + fingerprint ──────────────────────────────────────────────────
J="$(parsed "$FX/report.json")"
check "AC-1 JSON: class, CWE, severity, method, route per finding" '
  echo "$J" | grep -q "^auth CWE-307 high POST /api/auth/login " &&
  echo "$J" | grep -q "^authz CWE-639 critical GET /api/orders/\* " &&
  echo "$J" | grep -q "^injection CWE-89 medium GET /api/search "'
check "AC-1 JSON: no host in parsed fields" '! echo "$J" | grep -q "example.test"'

S="$(parsed "$FX/report.sarif")"
check "AC-2 SARIF: same fields, CWE from rule tags, level as severity" '
  echo "$S" | grep -q "^auth CWE-307 high POST /api/auth/login " &&
  echo "$S" | grep -q "^ssrf CWE-918 medium POST /api/preview "'

M="$(parsed "$FX/report.md")"
check "AC-3 markdown: one finding per VULN heading, code-block lines ignored" '
  [ "$(echo "$M" | wc -l)" -eq 2 ] &&
  echo "$M" | grep -q "^auth CWE-307 high POST /api/auth/login " &&
  echo "$M" | grep -q "^authz - critical GET /api/orders/\* "'

printf '' > "$TMP/empty.md"
printf '{"findings": [' > "$TMP/broken.json"
printf '# Notes\n\nNothing structured here.\n' > "$TMP/plain.md"
printf '{"meta": {}}' > "$TMP/nolist.json"
for bad in empty.md broken.json plain.md nolist.json; do
  out="$(parsed "$TMP/$bad" 2>&1)"
  check "AC-4 $bad fails with a reason, never '0 findings'" '
    echo "$out" | grep -q "ReviewError" && ! echo "$out" | grep -q "0 findings"'
done

sed -e 's/app\.example\.test/shop.other.test/g' -e 's/F-1/X-77/' -e 's#/orders/12345#/orders/9f8e7d6c5b4a39281706#' \
  "$FX/report.json" > "$TMP/other.json"
O="$(parsed "$TMP/other.json")"
check "AC-5 same flaw, other host/ids/numbers: same kind and fp" '[ "$(echo "$J" | cut -d" " -f6,7)" = "$(echo "$O" | cut -d" " -f6,7)" ]'
check "AC-5 same flaw across JSON, SARIF and markdown: same fp" '
  [ "$(echo "$J" | head -1 | cut -d" " -f7)" = "$(echo "$S" | head -1 | cut -d" " -f7)" ] &&
  [ "$(echo "$J" | head -1 | cut -d" " -f7)" = "$(echo "$M" | head -1 | cut -d" " -f7)" ]'
check "AC-5 a different CWE gives a different kind" '[ "$(echo "$J" | sed -n 2p | cut -d" " -f6)" != "$(echo "$M" | sed -n 2p | cut -d" " -f6)" ]'

# ── T2: private log, trend, CLI ──────────────────────────────────────────────
mkdir -p "$TMP/repo" && git -C "$TMP/repo" init -q && cd "$TMP/repo" || exit 1
export SPECCLAW_SECURITY_LOG_DIR="$TMP/seclog"
LOG="$SPECCLAW_SECURITY_LOG_DIR/findings.jsonl"
out1="$("$SR" learn --shannon "$FX/report.json" --project alpha)"; rc1=$?
check "AC-6 log written under SPECCLAW_SECURITY_LOG_DIR, one line per finding" '[ $rc1 -eq 0 ] && [ "$(wc -l < "$LOG")" -eq 3 ]'
check "AC-1 no host in the CLI output or the log" '! grep -q "example.test" "$LOG" && ! echo "$out1" | grep -q "example.test"'
"$SR" learn --shannon "$FX/report.json" --project alpha >/dev/null
check "AC-6 the same report fed twice adds nothing" '[ "$(wc -l < "$LOG")" -eq 3 ]'
out2="$("$SR" learn --shannon "$TMP/other.json" --project beta)"
check "AC-7 another project shows the earlier project count for a shared kind" 'echo "$out2" | grep -q "POST /api/auth/login  \[same kind in 1 other project(s)\]"'
sed 's/Sign-in/Login/' "$FX/report.json" > "$TMP/rerun.json"
out3="$("$SR" learn --shannon "$TMP/rerun.json" --project alpha)"
check "AC-7 a repeat flaw in the same project is marked seen before" 'echo "$out3" | grep -q "POST /api/auth/login  \[seen before in this project"'
json="$("$SR" learn --shannon "$FX/report.sarif" --project gamma --json)"
check "AC-7 --json carries kind, fp and trend fields" 'echo "$json" | python3 -c "import json,sys; f=json.load(sys.stdin)[\"findings\"][0]; assert {\"kind\",\"fp\",\"seen_here\",\"other_projects\"} <= set(f)"'
SPECCLAW_SECURITY_LOG_DIR="$TMP/repo/.seclog" "$SR" learn --shannon "$FX/report.json" --project zz-test >/dev/null 2>&1; rc=$?
check "AC-6 a log dir inside the repo exits 2" '[ $rc -eq 2 ] && [ ! -e "$TMP/repo/.seclog" ]'
d="$(SPECCLAW_SECURITY_LOG_DIR= HOME="$TMP/home" USERPROFILE="$TMP/home" python3 -c "import sys; sys.path.insert(0, sys.argv[1]); import shannon_log; print(shannon_log.log_dir())" "$PLUGIN_DIR/lib")"
check "AC-6 default log dir is ~/.claude/specclaw/security" 'case "$d" in *home?.claude?specclaw?security) true ;; *) false ;; esac'
"$SR" learn --shannon "$TMP/broken.json" --project zz-test >"$TMP/o" 2>&1; rc=$?
check "AC-4 CLI: unreadable report exits 3, never '0 findings'" '[ $rc -eq 3 ] && ! grep -q "0 findings" "$TMP/o"'
printf '{"findings": []}' > "$TMP/none.json"
check "FR-5 a valid report with no findings exits 0 and says so" '"$SR" learn --shannon "$TMP/none.json" --project zz-test | grep -q "0 findings"'

# ── T3: leak check ───────────────────────────────────────────────────────────
printf '%s\n' '- **B99** Limit sign-in attempts per account and per client.' 'See app.example.test for the case.' \
  'Report it to owner@example.test.' 'It came from 10.1.2.3.' 'Code lived in /srv/app/orders.js.' > "$TMP/draft.md"
printf '%s\n' '- **B99** Limit sign-in attempts per account and per client.' 'Test against http://localhost:3000.' > "$TMP/clean.md"
leak="$("$SR" learn --leak-check "$FX/report.md" "$TMP/draft.md" "$TMP/clean.md" --project zz-test)"; rc=$?
check "AC-8 leak check exits 1 naming file:line per host, email, IP and path" '[ $rc -eq 1 ] &&
  echo "$leak" | grep -q "draft.md:2: host" && echo "$leak" | grep -q "draft.md:3: email" &&
  echo "$leak" | grep -q "draft.md:4: ip" && echo "$leak" | grep -q "draft.md:5: path" && ! echo "$leak" | grep -q clean.md'
check "AC-8 values are masked in the output" '! echo "$leak" | grep -qE "example\.test|10\.1\.2\.3|/srv/app"'
check "AC-8 a clean file exits 0" '"$SR" learn --leak-check "$FX/report.md" "$TMP/clean.md" --project zz-test >/dev/null'
pleak="$("$SR" learn --leak-check "$FX/report.md" "$TMP/clean.md" --project "per client")"
check "AC-8 the project name counts as a leak" 'echo "$pleak" | grep -q "clean.md:1: project"'

# ── Review fixes: one table per class of defect, each row must hold ───────────
mkdir -p "$TMP/other-repo/logs" && git -C "$TMP/other-repo" init -q
SPECCLAW_SECURITY_LOG_DIR="$TMP/other-repo/logs" "$SR" learn --shannon "$FX/report.json" --project zz-test >/dev/null 2>&1; rc=$?
check "log dir inside ANY git repo (not just this one) exits 2" '[ $rc -eq 2 ]'
for err in "fatal: detected dubious ownership in repository" "fatal: unknown error" "" "fatal: not a git repository: /old/path/.git/worktrees/x" "fatal: not a git repository: /old/.git (or so)"; do
  out="$(SPECCLAW_SECURITY_LOG_DIR="$TMP/seclog" python3 - "$PLUGIN_DIR/lib" "$err" <<'PY' 2>&1
import subprocess, sys
sys.path.insert(0, sys.argv[1])
import shannon_log
from review_core import ReviewError
shannon_log.subprocess.run = lambda *a, **k: subprocess.CompletedProcess(a, 128, "", sys.argv[2])
try:
    shannon_log.log_dir()
    print("ACCEPTED")
except ReviewError as e:
    print("REFUSED", e)
PY
)"
  check "git failing for another reason refuses the log dir: '${err:-no stderr}'" 'echo "$out" | grep -q "^REFUSED cannot check"'
done
for err in "fatal: not a git repository (or any of the parent directories): .git" "fatal: not a git repository (or any parent up to mount point /mnt)"; do
  out="$(SPECCLAW_SECURITY_LOG_DIR="$TMP/seclog" python3 - "$PLUGIN_DIR/lib" "$err" <<'PY' 2>&1
import subprocess, sys
sys.path.insert(0, sys.argv[1])
import shannon_log
shannon_log.subprocess.run = lambda *a, **k: subprocess.CompletedProcess(a, 128, "", sys.argv[2])
print("ACCEPTED", shannon_log.log_dir())
PY
)"
  check "git's no-repo answer accepts the log dir: '$err'" 'echo "$out" | grep -q "^ACCEPTED"'
done
d="$(SPECCLAW_SECURITY_LOG_DIR="~/seclog" HOME="$TMP/home" USERPROFILE="$TMP/home" python3 -c "import sys; sys.path.insert(0, sys.argv[1]); import shannon_log; print(shannon_log.log_dir())" "$PLUGIN_DIR/lib")"
check "~ in SPECCLAW_SECURITY_LOG_DIR is expanded" 'case "$d" in *home?seclog) true ;; *) false ;; esac'

route_of() {
  printf '%s' "$1" > "$TMP/one.json"
  python3 - "$PLUGIN_DIR/lib" "$TMP/one.json" <<'PY'
import sys
sys.path.insert(0, sys.argv[1])
import shannon
f = shannon.parse(sys.argv[2])[0]
print(f["method"], f["route"])
PY
}
while IFS='|' read -r want json; do
  got="$(route_of "$json" 2>&1)"
  check "route: $json -> $want" '[ "$got" = "$want" ]'
done <<'ROWS'
GET /api/users/*|{"findings":[{"category":"authz","location":"GET app.example.test/api/users/7","url":"https://app.example.test/"}]}
GET /api/users/*|{"findings":[{"category":"authz","location":"GET app.example.test/api/users/7"},{"category":"x","url":"https://app.example.test/"}]}
GET /acme.sh/x|{"findings":[{"category":"authz","location":"GET acme.sh/x"}]}
GET /api/x|{"findings":[{"category":"authz","location":"GET app.example.test/api/x","url":"https://u:p@app.example.test./"}]}
GET /api/users/*|{"findings":[{"category":"authz","location":"GET app.example.test:8443/api/users/7"}]}
POST /api/login|{"findings":[{"category":"auth","method":"post","path":"/api/login"}]}
POST /api/login|{"findings":[{"category":"auth","location":{"method":"POST","path":"/api/login"}}]}
GET /api/orders/*|{"findings":[{"category":"authz","location":{"endpoint":"GET /api/orders/12345"}}]}
POST /api/login|{"findings":[{"category":"auth","location":"POST https://app.example.test/api/login,"}]}
ROWS

for bad in '{"findings":["a"]}' '{"findings":[{"category":"x"},3]}' '{"runs":["x"]}' '{"runs":[{"results":["x"]}]}' \
           '{"findings":{"a":1}}'; do
  printf '%s' "$bad" > "$TMP/bad.json"
  "$SR" learn --shannon "$TMP/bad.json" --project zz-test >"$TMP/o" 2>&1; rc=$?
  check "bad shape exits 3, no traceback, no '0 findings': $bad" '[ $rc -eq 3 ] && ! grep -q "Traceback\|0 findings" "$TMP/o"'
done
printf '{"findings":[{"category":"ssrf","location":"POST http://[bad/x"}]}' > "$TMP/badurl.json"
check "a malformed URL does not crash" '"$SR" learn --shannon "$TMP/badurl.json" --project zeta >/dev/null 2>&1'

printf '[TOC](#x)\n\n### AUTH-VULN-01: t\n- **Severity:** High\n' > "$TMP/toc.md"
check "markdown that starts with [ is read as markdown" '"$SR" learn --shannon "$TMP/toc.md" --project eta | grep -q "1 finding"'
printf '### AUTH-VULN-01: t\n````\n```\n### AUTH-VULN-02: inside a 4-backtick fence\n````\n### AUTH-VULN-03: after\n' > "$TMP/fence4.md"
check "a 4-backtick fence closes only on 4 backticks" '[ "$(parsed "$TMP/fence4.md" | wc -l)" -eq 2 ]'
printf '### AUTH-VULN-01: t\n```\n### AUTH-VULN-02: swallowed\n' > "$TMP/open.md"
"$SR" learn --shannon "$TMP/open.md" --project zz-test >"$TMP/o" 2>&1; rc=$?
check "an unclosed fence exits 3 instead of swallowing findings" '[ $rc -eq 3 ] && grep -q "never closed" "$TMP/o"'

cat > "$TMP/leaky.md" <<'MD'
### AUTH-VULN-01: Sign-in on shop.acme.test has no limit
- **Vulnerable location:** `POST /api/v2/acme-orders/export` in src/acme/orders.js:12 and **/srv/acme/app.js**
- **Severity:** High
Seen at https://portal.acme.test, and [/srv/acme/x.js] with key tkn-Qx7vT2kLm9Rw4Zp8Hn3Jd6Bc
Contact ops@shop.acme.test about req.headers and user.id.

### AUTHZ-VULN-01: Items readable by anyone
- **Vulnerable location:** GET /api/v3/acme-items/{id}
MD
while IFS='|' read -r kind line; do
  printf '%s\n' "$line" > "$TMP/d.md"
  out="$("$SR" learn --leak-check "$TMP/leaky.md" "$TMP/d.md" --project acme-shop)"; rc=$?
  check "leak caught ($kind): $line" '[ $rc -eq 1 ] && echo "$out" | grep -q ": $kind "'
done <<'ROWS'
host|Rate-limit shop.acme.test sign-in.
host|Seen on portal.acme.test.
path|Read /srv/acme/app.js first.
path|Read /srv/acme/x.js first.
path|The bug is in src/acme/orders.js.
route|Guard /api/v2/acme-orders/export.
route|Fetch /api/v3/acme-items/123 first.
route|Fetch /api/v3/acme-items/:id first.
route|Fetch /api/v3/acme-items/{id} first.
secret|Use tkn-Qx7vT2kLm9Rw4Zp8Hn3Jd6Bc.
project|Seen in acme-shop.
ROWS
while IFS= read -r line; do
  printf '%s\n' "$line" > "$TMP/d.md"
  out="$("$SR" learn --leak-check "$TMP/leaky.md" "$TMP/d.md" --project acme-shop)"; rc=$?
  check "generic value is not a leak: $line" '[ $rc -eq 0 ]'
done <<'ROWS'
Block requests to 169.254.169.254 and reading /etc/passwd.
Use Node.js or ASP.NET with http://localhost:3000.
Keep files in login.js and package.json small.
Check req.headers and user.id before use.
Read req.body.token and req.user safely.
ROWS
printf 'hello\n' > "$TMP/d.md"
printf '### AUTH-VULN-01: t\n' > "$TMP/bare.md"
SR_OUT="$("$SR" learn --leak-check "$TMP/bare.md" "$TMP/d.md" --project acme 2>&1)"; rc=$?
check "leak check with only the project to compare is NOT RUN (exit 3), never 'clean'" '[ $rc -eq 3 ] && echo "$SR_OUT" | grep -q "NOT RUN" && ! echo "$SR_OUT" | grep -q clean'
"$SR" learn --shannon "$FX/report.json" --leak-check "$FX/report.md" "$TMP/d.md" --project zz-test >"$TMP/o" 2>&1; rc=$?
check "--shannon and --leak-check together is a usage error (exit 2)" '[ $rc -eq 2 ] && grep -q "not both" "$TMP/o"'
printf '### AUTH-VULN-01: t
The portal at billing.acme.co.uk (seen via req.ip and ctx.ip) logs in via auth.acme.io; mirrors shop.acme.co.za, acme.com.br, acme.pk.
Hosts 2001:4860:4860::8888 and [fd12:3456:789a:1::1], not ::1, fe80::1 or 2001:db8::5.
' > "$TMP/barehost.md"
while IFS='|' read -r want line; do
  printf '%s
' "$line" > "$TMP/d.md"
  "$SR" learn --leak-check "$TMP/barehost.md" "$TMP/d.md" --project zz-test >/dev/null; rc=$?
  check "bare host named only in prose -> exit $want: $line" '[ $rc -eq "$want" ]'
done <<'ROWS'
1|Mirror billing.acme.co.uk carefully.
1|Use auth.acme.io for sign-in.
0|Check req.headers, user.id and res.body.
0|Key on req.ip, ctx.ip, el.on, obj.to and x.is.
1|Mirror shop.acme.co.za too.
1|Mirror acme.com.br too.
1|Mirror acme.pk too.
1|Block 2001:4860:4860::8888.
1|Block fd12:3456:789a:1::1 here.
0|Never trust ::1, fe80::1 or 2001:db8::5 alone.
ROWS
while IFS='|' read -r project want line; do
  printf '%s
' "$line" > "$TMP/d.md"
  "$SR" learn --leak-check "$TMP/barehost.md" "$TMP/d.md" --project "$project" >/dev/null; rc=$?
  check "project '$project' -> exit $want: $line" '[ $rc -eq "$want" ]'
done <<'ROWS'
acme-shop|1|Seen in acme shop last week.
acme-shop|1|Seen in ACME_SHOP last week.
acme-shop|1|Seen in acme-shop last week.
acme-shop|0|Seen in acmeshopping last week.
POS|1|The POS terminal leaks.
POS|0|Use a position check.
ROWS

# ── Review round 1 fixes ─────────────────────────────────────────────────────
shape() { printf '%s' "$1" | python3 -c "import sys; sys.path.insert(0, sys.argv[1]); import shannon; print(shannon.route_shape(sys.stdin.read()))" "$PLUGIN_DIR/lib"; }
while IFS='|' read -r in want; do
  check "route_shape (no report hosts): $in -> $want" '[ "$(shape "$in")" = "$want" ]'
done <<'ROWS'
login.php|/login.php
login.php?x=1|/login.php
index.php/api/users|/index.php/api/users
acme.sh/x|/acme.sh/x
app.example.test/api/x|/api/x
shop.acme.co.za/api/x|/api/x
index.php/api/users|/index.php/api/users
app.example.test:8443/api/x|/api/x
app.example.test:8443|/
/api/users/42|/api/users/*
ROWS
printf '### AUTH-VULN-01: t\nSeen on https://user:pw@login.acme.test./z and https://acme.sh/a and https://docs.acme.md/b and https://tool.acme.py/c\n' > "$TMP/tld.md"
for h in acme.sh docs.acme.md tool.acme.py login.acme.test; do
  printf 'see %s\n' "$h" > "$TMP/d.md"
  "$SR" learn --leak-check "$TMP/tld.md" "$TMP/d.md" --project zz-test >/dev/null; rc=$?
  check "a URL host with a file-like TLD is still a leak: $h" '[ $rc -eq 1 ]'
done
printf 'Visit https://shop.acme.test today.\n' > "$TMP/nofind.md"
"$SR" learn --leak-check "$TMP/nofind.md" "$TMP/d.md" --project zz-test >"$TMP/o" 2>&1; rc=$?
check "leak check on an unparseable report exits 3, never clean" '[ $rc -eq 3 ] && ! grep -q clean "$TMP/o"'
"$SR" learn --shannon "$FX/report.json" >"$TMP/o" 2>&1; rc=$?
check "missing --project exits 2: learn --shannon" '[ $rc -eq 2 ] && grep -q "project" "$TMP/o"'
"$SR" learn --leak-check "$FX/report.md" "$TMP/d.md" >"$TMP/o" 2>&1; rc=$?
check "missing --project exits 2: learn --leak-check" '[ $rc -eq 2 ] && grep -q "project" "$TMP/o"'

# ── Final-pass fixes ─────────────────────────────────────────────────────────
while IFS='|' read -r want sarif; do
  printf '%s' "$sarif" > "$TMP/s.sarif"
  "$SR" learn --shannon "$TMP/s.sarif" --project zz-test >"$TMP/o" 2>&1; rc=$?
  check "SARIF $sarif exits $want" '[ $rc -eq "$want" ]'
done <<'ROWS'
3|{"runs":[]}
3|{"runs":[{"tool":{}}]}
3|{"runs":[{"results":null}]}
0|{"runs":[{"results":[]}]}
ROWS
check "SARIF explicit results [] says 0 findings" '"$SR" learn --shannon "$TMP/s.sarif" --project zz-test | grep -q "0 findings"'
mkdir -p "$TMP/badlog/findings.jsonl"
SPECCLAW_SECURITY_LOG_DIR="$TMP/badlog" "$SR" learn --shannon "$FX/report.json" --project zz-test >"$TMP/o" 2>&1; rc=$?
check "an unreadable private log stops (exit 2), never reads as empty" '[ $rc -eq 2 ] && grep -q "cannot read the private log" "$TMP/o"'
cd "$PLUGIN_DIR" || exit 1

echo
if [ "$FAILS" -eq 0 ]; then echo "All shannon-learn tests passed."; else echo "$FAILS shannon-learn test(s) failed."; exit 1; fi
