# Verify Report: 074-learn-from-shannon-report

**Verdict:** PASS

All ten acceptance criteria have passing evidence. The first verify pass found gaps in the leak check and
in parsing odd report shapes; they were fixed by class during the review loop (12 rounds, three user
decisions at escalations), and every fix carries table-driven variant tests.

## Acceptance Criteria
- ✅ **AC-1:** JSON fixture gives class/CWE/severity/method/route; no host in parsed fields, CLI output or log — "AC-1 …" checks, plus host-stripping rows (`app.example.test/api/x`, `:8443`, userinfo + trailing dot).
- ✅ **AC-2:** SARIF fixture gives the same fields; CWE from rule tags, level as severity — "AC-2 SARIF …".
- ✅ **AC-3:** markdown per `### …-VULN-n:` heading; fenced lines ignored, 4-backtick fences close correctly, an unclosed fence exits 3 — "AC-3 …", fence rows.
- ✅ **AC-4:** empty, broken JSON, no headings, no findings list, non-object findings, SARIF with no runs/results all exit 3, never "0 findings" — AC-4 rows and "bad shape" table.
- ✅ **AC-5:** same flaw on another host / ids / numbers → same kind and fp, across JSON, SARIF and markdown; another CWE → another kind — "AC-5 …".
- ✅ **AC-6:** log under `SPECCLAW_SECURITY_LOG_DIR` or `~/.claude/specclaw/security`; same report twice adds nothing; a log dir inside any git repo, or any git answer other than "no repo", exits 2; unreadable log exits 2 — AC-6 rows and git-answer table.
- ✅ **AC-7:** trend shows the earlier project count for a shared kind and marks a repeat as seen before; `--json` carries kind, fp, seen_here, other_projects — "AC-7 …".
- ✅ **AC-8:** leak check exits 1 with masked `file:line` for hosts (URL, email domain, bare name with a real domain ending incl. country codes), emails, IPv4/IPv6, absolute and relative paths, secrets, routes (incl. `/123`, `:id`, `{id}`) and the project name (any length, `-`/`_`/space alike); exits 0 on generic values (`req.ip`, `user.id`, `169.254.169.254`, `/etc/passwd`, `Node.js`); exits 3 when only the project could be compared — leak tables.
- ✅ **AC-9:** `skills/learn/SKILL.md` "Learn from a Shannon report" covers steps 1–6, stops on any non-zero exit, treats report text as untrusted, writes nothing without a yes, and says the leak check is a safety net with a person reading every draft.
- ✅ **AC-10:** `ci.yml` runs `run-shannon-learn-tests.sh`; every plugin manifest and marketplace entry bumped once, 0.9.19 → 0.9.20 (`16db598`).

## Commands
- `bash plugins/specclaw-review/tests/run-shannon-learn-tests.sh` → exit 0, 109/109 PASS.
- `bash plugins/specclaw-review/tests/run-review-tests.sh` → 144 pass, 7 fail at f315385 — the same 7 Windows-only failures as without this change (checked at T2).
- Hostile-input timing: 5 MB single-line reports parse + leak-scan in 1.6–3.5 s (linear).
- `shellcheck` / `pyflakes`: not installed on this machine — not run.

## Reviews
**Code Review:** CHANGES_REQUESTED on the first build (1 BLOCK, 5 WARN, 3 NOTE) — all BLOCK/WARN items fixed in `575968f` and the review loop; see `review-report.md`.
**InfoSec Review:** APPROVED_WITH_NOTES — 0 BLOCK, 4 WARN, 3 NOTE on the first build; all four WARNs fixed in `575968f`; see `security-report.md`.
**Security gate:** clear
**Local review:** Review: CLEAN — 12 rounds, final pass f315385013, models sonnet/opus; last round 0/0/2 b/M/m

## Decisions taken at review escalations (2026-11-25, user)
1. A scheme-less leading segment is a host only by one shared rule (`shannon.is_host_name`), not guessed per call site.
2. Hosts for the leak check: URL hosts, email domains, and bare names with a real domain ending; code words are not hosts.
3. The leak check is a safety net, not a guarantee; further shape gaps go to follow-ups.

## Notes
- Diff is larger than the ~400-line guide: ~480 lines of code and skill text, ~300 of tests and fixtures.
- Minors from the review loop (including three in #136's files) are in `follow-ups.md`.
