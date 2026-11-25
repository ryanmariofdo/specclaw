# Spec: Learn from a Shannon report

**Change:** 074-learn-from-shannon-report
**Size:** architectural

## Overview

After a Shannon run, one command reads the report, records each finding in a private log on this
machine, and hands the findings to the `learn` skill. The skill sorts them into *new* or *known but
missed*, drafts generic rules and practice tests, and writes nothing until a person says yes. A
client-data check stops report details from reaching a public draft.

Scripts decide (parse, fingerprint, log, data check); the model judges (does a rule cover this, what
should the new rule say).

## Decisions taken at plan time (proposal open questions)

- **No split.** Estimated diff ~380 lines. If T1–T3 come in over ~400, T3 (leak check) moves to its
  own change; recorded here so build does not need to ask.
- **Two fingerprints.** `kind` = class + CWE, project-independent: answers "seen in N projects".
  `fp` = kind + method + route shape: answers "this exact flaw came back in this project". The sink
  file is not used: file layout differs per project and would stop matches.
- **"Seen in N projects" is shown**, from the private log. It costs one pass over the log.

## Functional Requirements

- **FR-1 Read the report.** `specclaw-review learn --shannon <file> --project <name> [--json]`.
  Format by content, not extension:
  - JSON with a findings list (`findings` or `vulnerabilities` key, or a top-level list);
  - SARIF 2.1.0 (`runs[].results[]`);
  - markdown: one finding per `### <PREFIX>-VULN-<n>: <title>` heading, with its `Severity:` and
    `Vulnerable location:` lines; fenced code blocks are skipped.
  Each finding becomes `{class, cwe, severity, method, route, title}`. `class` is one of `injection`,
  `xss`, `ssrf`, `auth`, `authz`, `other`. Field names are matched through a small alias list written
  by us (D8), not copied from Shannon.
- **FR-2 Fingerprint.** `route` keeps only the path; hosts, query strings and fragments are dropped.
  Without a scheme, a leading segment counts as a host only when it carries a port or the same report
  names it as a URL host; anything else stays in the route (decided at review escalation, 2026-11-25:
  `acme.sh/x` and `index.php/api` cannot be told apart by shape). Such a value reaches only the private
  log, and the leak check still flags it in drafts.
  Numeric, UUID and long hex segments become `*`. `kind` and `fp` as above, as short sha1 hashes.
  Shannon's own finding IDs are never used in a fingerprint.
- **FR-3 Private log.** Append one JSON line per finding to `findings.jsonl` in
  `$SPECCLAW_SECURITY_LOG_DIR`, defaulting to `~/.claude/specclaw/security/`. Fields: `project`,
  `date`, `report` (sha256 of the report file), `kind`, `fp`, `class`, `cwe`, `severity`, `route`.
  `--project` is required (exit 2 without it): it names the pen-tested project, not this repo. The same report fed twice adds nothing.
  A log dir inside any git work tree is refused (exit 2); `~` in the env var is expanded; the dir is
  created `0700` and the file `0600`.
- **FR-4 Trend.** After writing, print counts by class for this report, and for each finding whether
  its `fp` was seen before in this project and in how many other projects its `kind` appeared.
  `--json` prints the findings plus these fields for the skill.
- **FR-5 Exit codes.** 0 parsed (a valid report with zero findings is 0 and says so), 2 usage or
  environment error, 3 unreadable or unrecognised report: bad JSON that is not markdown either, a
  finding that is not an object, an unclosed code fence, or a report over 25 MB. A 3 never prints
  "0 findings". JSON that fails to parse falls back to markdown.
- **FR-6 Leak check.** `specclaw-review learn --leak-check <report> <file>... [--project]` collects the
  report's hosts (any host the report names in a URL or an email address, or a bare dotted name ending in a real
  domain ending such as `.com`, `.io`, `.co.uk`; code words such as `req.headers` are not hosts — decided
  2026-11-25), the project name matched as a whole word ignoring `-`, `_` and spaces (any length), emails, IPv4 addresses, absolute and relative source paths,
  token-like secrets, specific routes (the fixed part before any variable segment) and the project name (`--project`, required), minus
  generic values (`localhost`, `169.254.169.254`, `/etc/...`, library names). It exits 1 and prints
  `file:line: <kind>` for each hit, with the value masked, and 0 when clean. With nothing to compare it
  exits 3 (not run), never "clean". It is a safety net, not a guarantee (decided 2026-11-25): it
  recognises values by shape and can miss unusual formats, so a person still reads and approves every
  draft (FR-7 step 4). Further shape gaps go to follow-ups rather than more review rounds.
- **FR-7 Skill flow.** `skills/learn/SKILL.md` gains a "Learn from a Shannon report" section:
  1. run FR-1 with `--json`;
  2. for each finding, compare with the preset `## Security` sections, review packs and
     `tests/evals/infosec/*/expect`, and label it *new* or *known but missed* (rule ID);
  3. for *known but missed*, list `Waiver:` lines naming that rule in `.specclaw/changes/*/` and
     `.specclaw/archive/*/`;
  4. show a dry-run of the drafts: a generic preset line plus a pack rule plus a practice test
     (`vulnerable.*`, `fixed.*`, `expect`) for *new*, and a stronger wording for *known but missed*;
  5. write only on the user's yes, then run FR-6 over every written file and remove any hit before
     committing;
  6. the PR goes through the normal lifecycle. The raw report is never copied into a repo.

## Non-Functional Requirements

- Python 3 stdlib only, like the rest of `specclaw-review`. Works on Windows: UTF-8 I/O, `/` and `\` paths.
- No Shannon prompt or schema text in code, fixtures or docs (D8). Fixtures are synthetic, with no
  client data (D13).
- Tests are offline and registered in `ci.yml`.

## Acceptance Criteria

- **AC-1** A JSON report fixture gives the expected `class`, `cwe`, `severity`, `method` and `route`
  for each finding, and no host appears in any output or log line.
- **AC-2** A SARIF fixture gives the same fields.
- **AC-3** A markdown fixture is parsed per `### …-VULN-n:` heading. A `# comment` line inside a
  fenced code block is not taken as a heading.
- **AC-4** An empty file, broken JSON, or a markdown file with no finding headings exits 3 with a
  reason and never prints "0 findings".
- **AC-5** The same flaw in two fixtures with different hosts, IDs and numeric path segments gives the
  same `kind` and `fp`. A different CWE gives a different `kind`.
- **AC-6** The log is written under `SPECCLAW_SECURITY_LOG_DIR` when set and under the default
  otherwise. Feeding the same report twice leaves the line count unchanged. A log dir inside the repo
  exits 2.
- **AC-7** On a second project's report, the trend line shows the earlier project count for a shared
  `kind`, and a repeat `fp` in the same project is marked as seen before.
- **AC-8** The leak check exits 1 naming `file:line` for a host, an email, an IP and an absolute path
  from the report, with values masked, and exits 0 on a clean file.
- **AC-9** `skills/learn/SKILL.md` covers FR-7 steps 1–6, including "nothing written without a yes"
  and "leak check before commit".
- **AC-10** The new test script runs in `ci.yml`, and every plugin is bumped once to the same version.

## Edge Cases

- A finding without a CWE: `cwe` is `""`, and `kind` uses the class alone.
- A finding without a route (for example code-only): `route` is `""`, and `fp` falls back to `kind`.
- An unknown class name maps to `other` and is still logged.
- Non-UTF-8 bytes in the report are replaced, not fatal.
- `HOME` unset (CI): the default dir resolves with `os.path.expanduser`, and if that fails it exits 2.
- A SARIF result with no `properties`: the CWE is taken from the rule's tags, or else left empty.
