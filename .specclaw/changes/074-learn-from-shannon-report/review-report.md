# Code Review Report: 074-learn-from-shannon-report

**Reviewed:** 2026-11-25
**Model:** claude-sonnet-5-5
**Verdict:** CHANGES_REQUESTED

## Summary

9 findings: 1 BLOCK, 5 WARN, 3 NOTE

Method: read the full diff, ran `run-shannon-learn-tests.sh` (all pass), and probed `shannon.py` directly with synthetic inputs (scratchpad only, no client data). Nothing under `../Shannon Reports/` was opened. design.md D8 and D13 hold at the level I could check: the fixtures are synthetic and no Shannon schema text is in code. D8 is not fully checked; see the NOTE on fixture headings. D9 passes: every changed file is in a task `Files:` list. Dimension 3 (YAGNI) and Dimension 10 (dead code) were also checked. No real findings beyond the NOTEs.

## Findings

### [BLOCK] plugins/specclaw-review/lib/shannon.py:167,215,217 — Security (leak check fails open)
**Problem:** The leak check is the only guard between report data and a public rule draft. Its token extraction keeps trailing punctuation, so a leaked value is missed whenever it is followed by one. I confirmed each case with `leak_tokens()`:
- `ABS_PATH` (line 167) is `[^\s\`'")]+`. The report text `see /srv/app/orders.js:12 here` gives the token `/srv/app/orders.js:12`. A draft containing `/srv/app/orders.js` is not flagged, because the token is longer than the draft text. The same happens with `**/srv/app/x.js**` (token ends `**`) and `[/srv/app/x.js]` (token ends `]`). Stack traces and `file:line` locations are the normal form of a "vulnerable location".
- Hosts (line 215: `urlsplit(u).hostname` over `URL.findall`). `go to https://shop.acme.com, then` gives the host `shop.acme.com,`. `visit https://shop.acme.com.` gives `shop.acme.com.`. A draft containing `shop.acme.com` passes with exit 0. `URL`'s character class only excludes `)"'<>` and backtick, so `,` `.` `;` `]` `*` stay in the netloc.
- Bare hostnames are never collected. `host shop.acme.com is bad` gives zero tokens, because only `http(s)://` URLs feed `hosts`. The `Vulnerable location:` line in a markdown report is often `POST shop.acme.com/api/x`.
- Relative source paths (`src/auth/login.js`) are not collected. The fixture itself carries one and SKILL.md step 3 says never to paste file names, but nothing checks it.

The test suite only exercises the clean case (a token followed by space or end of line), so AC-8 passes while real reports leak. Exit 0 here tells the user it is safe to commit.
**Fix:** Strip trailing punctuation from every token, not just paths: `.rstrip(".,;:*]}>")`. Also drop a trailing `:\d+` from paths and split the host on `[^\w.-]`. Add a bare-host pattern, for example `\b[\w-]+(?:\.[\w-]+)+\.(?:com|net|org|io|dev|test|local|internal)\b`, or at least collect the host from `METHOD host/path` locations. Add one test line per punctuation case above.

### [WARN] plugins/specclaw-review/lib/shannon.py:61 — Correctness (fingerprint not stable across JSON shapes)
**Problem:** `_method_route` joins the values of `LOC_KEYS` (`ROUTE_KEYS + ("location","method",...)`) and then searches for `METHOD path`. Two shapes break AC-5, and I reproduced both:
- A separate method field: `{"method":"POST","path":"/api/login"}` gives the joined text `/api/login POST`, so `METHOD_PATH` finds nothing. Result: `method=""`, route `/api/login`, so the `fp` differs from the same flaw written `"POST /api/login"` (probe: `c834f7a47cb7` vs `3bd9afae06a2`). The key order puts `method` after the route keys.
- A nested location dict as the last key, with no query string: `{"location":{"endpoint":"GET /api/orders/12345"}}` is `json.dumps`-ed, so `\S+` captures `/api/orders/12345"}`. `route_shape` strips `"),.;<>` but not `}`. Result: route `/api/orders/12345"}`, segment not turned into `*`, a wrong `fp`, and a junk `route` in the log. The fixture only passes because its dict value carries `?expand=items`, and the query cut hides it.

**Fix:** Take `method` from its own key when it is an HTTP verb and prefix it to the route. Walk nested dicts instead of `json.dumps`-ing them, or add `}` and `]` to the `strip(...)` set. Add one fixture for each.

### [WARN] plugins/specclaw-review/lib/shannon.py:53-57,67-69 — Correctness / Security (host leaks into route, noisy method match)
**Problem:** `route_shape` only removes a host when `"://"` is present. `POST shop.acme.com/api/login` gives the route `/shop.acme.com/api/login`, so the client host is in `fp`, the private log and the `--json` output. This breaks FR-2 and AC-1 ("no host in any output or log line"). Separately, `METHOD_PATH` runs on free text. A location such as `the POST body of /login` yields route `/body`.
**Fix:** When the first segment has a dot and is not a file-like last segment, drop it. Better, require the matched path to start with `/` or `http` and ignore other matches.

### [WARN] plugins/specclaw-review/lib/shannon.py:87-103,158 — Correctness (bad shapes crash or are silently dropped)
**Problem:** Probed outcomes:
- SARIF with non-dict members: `{"runs":["x"]}` and `rules:["x"]` raise `AttributeError`, and `properties:"x"` raises `ValueError`. `ValueError` and `AttributeError` are not `ReviewError`, so `main` does not catch them. The result is a traceback and exit 1, not "exit 3 unreadable" (FR-5).
- `http://[bad` inside any report raises `ValueError: Invalid IPv6 URL` from `urlsplit` (in `route_shape` and in `leak_tokens`). For `--leak-check` this gives a traceback with exit 1, which a caller reads as "hits found".
- Line 158 (`... for r in raws if isinstance(r, dict)`): `{"findings":["a","b"]}` or `[1,2]` gives `[]`, so the CLI prints "the report lists 0 findings, nothing to learn" and exits 0. That is the silent "no findings" for an unrecognised shape that AC-4/FR-5 forbid. The opposite also happens: `[{"foo":1}]` is accepted as one `other` finding and written to the log.
- A markdown report whose first character is `[` or `{` (for example a link) is parsed as JSON and exits 3 with a JSON error.

**Fix:** In `parse`, wrap the shape handling in `try/except (AttributeError, TypeError, ValueError)` and raise `ReviewError(..., 3)`. When `raws` is non-empty but no dict entry survives, raise exit 3. Only sniff JSON when `json.loads` succeeds, otherwise fall through to markdown.

### [WARN] plugins/specclaw-review/lib/shannon.py:109 — Correctness (markdown fence tracking)
**Problem:** The fence is a single boolean toggled by any line starting with a backtick or tilde fence. Probe: an unclosed fence, or a 4-backtick fence wrapping a 3-backtick line, makes the parser swallow every later finding. The input `### AUTH-VULN-01 ... ```` ... `### XSS-VULN-02` returned 1 finding with exit 0. The loss is silent unless nothing at all is found, so a partial parse looks complete.
**Fix:** Track the opening marker and its length and close only on a matching fence of at least the same length. As a floor, warn on stderr when the report ends inside a fence.

### [WARN] plugins/specclaw-review/lib/shannon.py:166-167,220 — Correctness (leak-check false positives block generic rules)
**Problem:** The tokens include `169.254.169.254` (reported for SSRF findings), `/etc/passwd` and any 4-octet number. These are exactly the values a legitimate generic SSRF or path-traversal rule names. The skill says to remove every hit and re-run until exit 0, so the author is forced to weaken a valid rule. `IPV4` also matches version strings such as `2.4.49.1`, and only `127.*` is excluded.
**Fix:** Exclude a small allow-list of well-known generic values (metadata IP, `0.0.0.0`, RFC 5737 and private example ranges, `/etc/passwd`, `/etc/shadow`, `/proc/`), or document that the author may waive a named hit.

### [WARN] plugins/specclaw-review/lib/shannon.py:170-177 — Security (log-dir guard scope)
**Problem:** The guard only compares against the current repo's top-level. The goal is that the log never lands inside any repo, and the home directory is a git repo for people who track dotfiles. `SPECCLAW_SECURITY_LOG_DIR` pointing into a sibling repo passes. Separately, line 172 rejects a literal `~` coming from the environment variable instead of expanding it. `SPECCLAW_SECURITY_LOG_DIR=~/sec` set from `cmd` or a quoted export reports "no home directory", which is misleading. The Windows handling (`normcase(realpath())` plus `os.sep`) looks right for the repo-root case. I did not test 8.3 short names or UNC paths.
**Fix:** Run `git -C <d-or-nearest-existing-parent> rev-parse --show-toplevel` and refuse if it succeeds. Apply `os.path.expanduser` to the env value before the `~` check.

### [NOTE] plugins/specclaw-review/lib/shannon.py:48-50,72,172,197 — Correctness (edge cases, none blocking)
**Problem:**
- `_severity` matches by substring in a fixed order. `Medium (not below...)` is fine, but `allow` or `below` contain `low`, and `informational` maps to `info`. A word-boundary match would be safer.
- `kind` for an unclassified finding with no CWE is the same hash for every project (`other|`), so "same kind in N other project(s)" reports noise for them.
- The CWE fallback `CWE.search(json.dumps(raw))` (line 72) takes the first CWE mention anywhere. In SARIF that includes the whole `_rule` blob and in markdown the whole body text, so a "related to CWE-20" note can win over the real one.
- `learn_shannon` (bin line ~45) passes `a.project or ""` to `--leak-check`, while `record` defaults the project to the repo folder name. Spec FR-3/FR-6 agree with this, but the default project name is the SpecClaw repo itself and not the tested app. Without `--project`, every report lands in one project and the trend line is meaningless. The skill passes `--project`, so keep it, but consider making `--project` required for `--shannon`.

**Suggestion:** Leave as is or tighten opportunistically. None of these is worth a round on its own.

### [NOTE] plugins/specclaw-review/tests/fixtures/shannon/report.md:1-10 — Design adherence (D8)
**Problem:** The headings `# Security Assessment Report`, `## Executive Summary`, `# Authentication Exploitation Evidence` and `## Successfully Exploited Vulnerabilities` read like Shannon's real report template. I cannot verify that, because I may not open the reports. The spec asks only for the `### <PREFIX>-VULN-<n>:` pattern and the two field names. The other headings are not needed for any assertion; the parser only needs `# <section>` and the finding heading.
**Suggestion:** Rename the filler headings to neutral text (`# Auth section`, `## Notes`) so the fixture cannot be read as copied template text.

### [NOTE] plugins/specclaw-review/tests/run-shannon-learn-tests.sh — Test quality
**Problem:** No tests cover the failure modes above: non-dict entries, an unclosed fence, punctuation after a leaked token, a `:line` suffix, a bare host, `method`+`path` keys, or a log dir that is a symlink into the repo. AC-4 greps for the string `ReviewError` in a traceback from the helper, so it would also pass for a crash that happens to be a `ReviewError`. The CLI-level exit-3 checks (broken JSON) are fine.
**Suggestion:** Add a "hostile report" fixture set alongside the fixes in the BLOCK and WARN items above, and assert on exit codes through the CLI.

## Verdict Rationale

Spec coverage and scope are good. All ten ACs have a passing check, the changed files match the task `Files:` lists, there is no client data in fixtures or code, and the private log is only ever written under the guarded directory (nothing in `shannon.py` writes into the repo). It is CHANGES_REQUESTED because the leak check, which exists to stop client hosts, emails and paths reaching public rule drafts, fails open on common real-world shapes. A host or path followed by a comma, full stop, bracket, asterisk or `:line` is not caught, and bare hostnames and relative source paths are not collected at all. Because exit 0 is the user's cue to commit, this is a security-control defect and not a polish item. Fix it before the PR. The fingerprint instability (`method` key, nested dict `"}` residue, host in route) and the crash or silent-drop paths on malformed JSON/SARIF shapes should be fixed in the same pass, since AC-5 and FR-5 are explicit about them.
