# Proposal: Learn from a Shannon report

**Created:** 2026-11-23
**Status:** ✅ Approved (2026-11-25)

## Problem

SpecClaw only prevents the flaws it already has rules for (069/070/072). Shannon keeps running on every
product and finds new kinds of flaws, but today a person has to read each report and hand-write new preset
rules, review-pack rules and practice tests. Nobody does that every time, so the same flaws come back, and
nobody can see whether a flaw SpecClaw *should* have caught slipped through anyway.

## Proposed Solution

One command, run after a Shannon run, pointed at the report (D11):

```
specclaw-review learn --shannon <report.json | report.sarif | report.md> [--project <name>]
```

1. **Read the report (script).** Prefer `report.json`, then `report.sarif`, then the markdown report as a
   fallback for older Shannon runs (D9). Each finding becomes: class (injection, XSS, SSRF, auth, authz),
   CWE, severity, method + route, sink file. Unparseable input fails with exit 3 — never "0 findings".
2. **Fingerprint (script).** A project-independent fingerprint (class + CWE + a normalised route/sink
   shape), so the same flaw in two projects matches. Shannon renumbers its IDs every run, so its IDs are
   never used.
3. **Write the private log (script, D12/D14/D24/D25).** One line per finding in
   `~/.claude/specclaw/security/findings.jsonl` (override: `SPECCLAW_SECURITY_LOG_DIR`): project, date,
   fingerprint, class, CWE, severity. Never inside a repo. The command prints a short trend for this
   machine's log: counts by class, and fingerprints seen before.
4. **Match against the rules (model judges, D22).** For each finding, the skill compares it with the
   current preset `## Security` sections, review packs and practice tests, and sorts it into:
   - **new** — no rule covers it;
   - **known but missed** (D19) — a rule exists; it shows the rule ID and any `Waiver:` line in a change
     that lifted it.
5. **Draft lessons (model, D5/D20).** For each *new* finding: a generic rule (no client names, hosts,
   paths, emails or secrets — D13) for the matching preset and review pack, plus a practice test in
   `plugins/specclaw/tests/evals/infosec/<case>/` (`vulnerable.*`, `fixed.*`, `expect`). For each
   *known but missed*: a stronger wording of the existing rule. Written in our own words, never Shannon's
   text (D8).
6. **Human approves (D5/D23).** Nothing is applied silently: drafts are shown as a dry-run; on a yes they
   are written to the working tree for a normal PR to the main SpecClaw repo. The raw report is never copied
   into any repo.

## Scope

### In Scope
- `--shannon` mode for `specclaw-review learn` (parser for JSON / SARIF / markdown, fingerprint, private log,
  trend print), plus the `learn` skill steps for match → draft → approve.
- A client-data guard: drafted rule and test text is scanned for hosts, emails, IPs and absolute paths from
  the report; any hit blocks the write.
- Tests: parser fixtures (synthetic, no client data) for all three formats, fingerprint stability across
  projects, log location + env override, the data guard, exit 3 on unreadable input; registered in `ci.yml`.
- One version bump.

### Out of Scope
- Whole-project security check (D17), Shannon config writer (D21), Shannon's gaps (D16), blocking by
  default for everyone (D26 step 2) — later changes.
- Merging logs across machines (D25).
- Running Shannon, or opening the PR automatically.
- The PDF report.

## Impact

- **Size:** architectural — a new command mode and a log format other changes will read (D17/D21 later).
- **Files affected:** ~8 (estimated): `plugins/specclaw-review/lib/` (new shannon parser module +
  `review_core.py` learn entry), `bin/specclaw-review` arg, `skills/learn/SKILL.md`, test script + fixtures,
  `ci.yml`, version files.
- **Complexity:** medium
- **Risk:** medium — the main risk is client data leaking into a public draft; the data guard and the
  "raw report never copied" rule are the controls.

## Open Questions

- If the diff goes past ~400 lines, split into 074 (parse + fingerprint + log + trend) and a follow-up
  (match + draft + data guard)?
- Fingerprint shape: is class + CWE + route shape (e.g. `POST /api/*/login`) the right grain, or should
  the sink file name count too?
- Should the matching step also read the private log to say "seen in 3 projects" when drafting?

---

**To proceed:** Review this proposal and approve to begin planning.
