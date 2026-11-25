# Tasks: Learn from a Shannon report

**Change:** 074-learn-from-shannon-report
**Created:** 2026-11-25
**Total Tasks:** 5

## Summary

Parse the report and fingerprint findings. Add the private log, the trend and the CLI, then the leak
check. The skill then does match, draft and approve. Finally, register the tests and bump the version.

## Tasks

### Wave 1 — Parser

- [x] `T1` — Read JSON / SARIF / markdown reports and fingerprint findings (AC-1, AC-2, AC-3, AC-4, AC-5)
  - Files: plugins/specclaw-review/lib/shannon.py, plugins/specclaw-review/tests/run-shannon-learn-tests.sh, plugins/specclaw-review/tests/fixtures/shannon/report.json, plugins/specclaw-review/tests/fixtures/shannon/report.sarif, plugins/specclaw-review/tests/fixtures/shannon/report.md
  - Estimate: medium
  - Kind: impl
  - Notes: stdlib only. Fixtures are synthetic: invented hosts such as `app.example.test` and
    invented routes, with no client data and no Shannon text. Include a fenced code block holding a
    `# comment` line in `report.md`. Tests call `shannon.py` through a small `python3 -c` harness
    until T2 adds the CLI.

### Wave 2 — Log, CLI, leak check

- [x] `T2` — Private log, trend and `learn --shannon` CLI (AC-6, AC-7)
  - Files: plugins/specclaw-review/lib/shannon.py, plugins/specclaw-review/bin/specclaw-review, plugins/specclaw-review/tests/run-shannon-learn-tests.sh
  - Depends: T1
  - Estimate: small
  - Kind: impl
  - Notes: log dir from `SPECCLAW_SECURITY_LOG_DIR`, default `~/.claude/specclaw/security`. Dedupe by
    `(project, report sha256)`. Refuse a dir inside the git root with exit 2. Map `ReportError` to
    exit 3. Tests use a temp log dir, and two "projects" built from copies of the fixture with another
    host and IDs.

- [x] `T3` — `learn --leak-check` (AC-8)
  - Files: plugins/specclaw-review/lib/shannon.py, plugins/specclaw-review/bin/specclaw-review, plugins/specclaw-review/tests/run-shannon-learn-tests.sh
  - Depends: T1
  - Estimate: small
  - Kind: impl
  - Notes: tokens come from the raw report text (hosts, emails, IPv4, absolute paths, project name).
    Output is `file:line: <kind> <masked>`. Test one hit of each kind plus a clean file.

### Wave 3 — Skill

- [x] `T4` — `learn` skill: match, waivers, draft, approve, leak check (AC-9)
  - Files: plugins/specclaw-review/skills/learn/SKILL.md
  - Depends: T2, T3
  - Estimate: small
  - Kind: docs
  - Notes: steps 1–6 of FR-7. Point at the existing rule locations and the eval-case format
    (`expect` = `rule: <PackID>|<PresetKeyword>`). Say plainly: never paste report text, and raw
    reports stay out of every repo.

### Wave 4 — Ship

- [x] `T5` — Register the tests and bump the version (AC-10)
  - Files: .github/workflows/ci.yml, plugins/*/.claude-plugin/plugin.json, .claude-plugin/marketplace.json
  - Depends: T4
  - Estimate: small
  - Kind: config
  - Notes: one `Run shannon-learn tests` step next to the specclaw-review tests. Patch-bump every
    plugin to the same version in its own commit (`chore: bump version to X.Y.Z`).
