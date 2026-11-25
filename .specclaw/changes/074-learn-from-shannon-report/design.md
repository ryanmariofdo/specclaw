# Design: Learn from a Shannon report

**Change:** 074-learn-from-shannon-report

## Approach

A new stdlib module, `plugins/specclaw-review/lib/shannon.py`, holds everything a script can decide:
parsing, fingerprinting, the log, the trend and the leak check. `bin/specclaw-review learn` gets two
flags, `--shannon` and `--leak-check`, that call it. Judging and drafting stay in the `learn` skill,
because "does an existing rule cover this flaw" is a model judgement, not a regex.

This extends `specclaw-review learn` instead of adding a new command or plugin (D22). Lessons land
where they already live: preset `## Security`, review packs and `tests/evals/infosec/`.

```
report ──► shannon.parse() ──► findings ──► fingerprint ──► log.append (private, dedupe by report sha)
                                                    └──► trend ──► --json ──► learn skill
                                                                           ├─ match: new / known-but-missed (+ waivers)
                                                                           ├─ draft: preset + pack rule + eval case
                                                                           ├─ human yes ──► write
                                                                           └─ --leak-check ──► commit ──► PR
```

## shannon.py

| Function | Does |
|---|---|
| `parse(path) -> list[dict]` | Detects SARIF (`runs` key), JSON findings (`findings` / `vulnerabilities` / list), else markdown. Raises `ReportError` (→ exit 3) on unreadable input or no findings structure. |
| `_norm(raw) -> dict` | Alias lookup for class, CWE, severity and location. CWE comes from a `cwe` field, else `CWE-\d+` anywhere in the finding's text. Method and route come from the first `METHOD /path` in the location text, else the path of the first URL. |
| `route_shape(path)` | Drops the query string and fragment. Numeric, UUID and 16+ hex-char segments become `*`. |
| `fingerprints(f)` | `kind = sha1(class|cwe)[:12]`, `fp = sha1(kind|method|route)[:12]`. |
| `log_dir()` | `SPECCLAW_SECURITY_LOG_DIR` or `~/.claude/specclaw/security`. Refuses a dir inside the git root. |
| `record(findings, project, report_sha)` | Appends only if `(project, report_sha)` is not already in the log. Returns the trend. |
| `leak_tokens(path)` / `leak_check(report, files)` | Collects hosts, emails, IPv4 and absolute paths from the raw report text. Scans files line by line, masking each value as `ab…yz`. |

Class aliases map Shannon's area words (for example `auth`, `authz`, `injection`, `xss`, `ssrf`) and
the ID prefix (`AUTH-VULN` → `auth`) onto our six classes. The list is our own; nothing is pasted
from Shannon (D8).

## CLI

```
specclaw-review learn --shannon <report> [--project <name>] [--json]
specclaw-review learn --leak-check <report> <file>...
```

Both are argparse flags on the existing `learn` subparser. A `ReportError` maps to exit 3, and the
existing `ReviewError` path handles exit 2.

## Key decisions

- **Two fingerprints** (see spec). The existing `review_memory.fingerprint` uses path segments, so it
  cannot match across projects. We do not reuse it.
- **Dedupe by report hash**, not by fingerprint. The same flaw found again in a *new* run must be
  logged so the trend counts it.
- **Leak check against the report's own values**, not a generic PII scan. That keeps false positives
  near zero on rule text like `http://localhost`.
- **No MCP tool** in this change. The skill shells out to the CLI, as `learn --import` already does.

## Risks

- **Current Shannon `report.json` field names are not confirmed against a real file.** Our samples
  are the older layout. Mitigation: alias lookup plus a CWE regex fallback, and the parser fails with
  exit 3 rather than guessing. A follow-up adds a fixture from the first real current-format report,
  with client data stripped.
- **Model drift in the match step** could call a covered flaw *new*. Mitigation: the dry-run shows
  the rule IDs it checked, and a human approves every draft.
- **Client data in drafts.** Mitigation: FR-6 leak check is required before commit, and the raw
  report is never stored in a repo.

## File changes

| File | Change |
|---|---|
| `plugins/specclaw-review/lib/shannon.py` | new (~170 lines) |
| `plugins/specclaw-review/bin/specclaw-review` | `--shannon`, `--project`, `--json`, `--leak-check` (~20 lines) |
| `plugins/specclaw-review/skills/learn/SKILL.md` | "Learn from a Shannon report" section (~35 lines) |
| `plugins/specclaw-review/tests/run-shannon-learn-tests.sh` | new, AC-1..AC-8 (~120 lines) |
| `plugins/specclaw-review/tests/fixtures/shannon/{report.json,report.sarif,report.md}` | synthetic fixtures |
| `.github/workflows/ci.yml` | one step |
| `plugins/*/.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` | version bump |
