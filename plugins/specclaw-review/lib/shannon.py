"""Shannon pen-test reports: parse and fingerprint (the log, trend and leak check live in shannon_log.py).

Scripts decide here; whether an existing rule covers a finding is the learn skill's judgement.
Field names are matched through our own alias lists — nothing is copied from Shannon (D8).
Every unreadable or unexpected input is an explicit exit-3 error, never "0 findings" or "clean".
"""
import hashlib
import json
import os
import re
from urllib.parse import urlsplit

from review_core import ReviewError

MAX_REPORT_BYTES = 25 * 1024 * 1024
CLASS_ALIASES = (
    ("xss", ("xss", "cross-site scripting", "cross_site_scripting")),
    ("ssrf", ("ssrf", "server-side request", "server_side_request")),
    ("injection", ("injection", "inj", "sqli", "sql", "command")),
    ("authz", ("authz", "authorization", "access control", "access_control", "idor", "privilege")),
    ("auth", ("auth", "authentication", "session", "credential", "login", "brute")),
)
CLASS_KEYS = ("class", "category", "vulnerability_type", "vuln_class", "type")
ROUTE_KEYS = ("route", "endpoint", "source_endpoint", "url", "uri", "path")
LOC_KEYS = ROUTE_KEYS + ("location", "vulnerable_code_location")
METHODS = ("GET", "POST", "PUT", "PATCH", "DELETE", "HEAD", "OPTIONS")
SARIF_LEVEL = {"error": "high", "warning": "medium", "note": "low"}
SEVERITIES = ("critical", "high", "medium", "low", "info")
METHOD_PATH = re.compile(r"\b(GET|POST|PUT|PATCH|DELETE|HEAD|OPTIONS)\s+([^\s\"'`<>()\[\],;]{1,2048})")
URL = re.compile(r"https?://[^\s\"'`<>()\[\],;]{1,2048}")
CWE = re.compile(r"CWE[-_ ]?(\d{1,5})", re.I)
VARIABLE_SEGMENT = re.compile(r"\d+|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|[0-9a-f]{16,}|[:{].*", re.I)
HOST = re.compile(r"(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.){1,8}[a-z]{2,24}(?::\d{1,5})?", re.I)
DOMAIN_ENDINGS = set("com net org edu gov mil int io co ai app dev cloud tech info biz me tv online site store shop "
                     "xyz test local internal corp lan".split())
CODE_ENDINGS = set("id js ts py cs rb go md sh rs kt db fs os ui vm el ex hs ml pm sc sv vb cc hh mm "
                   "ip on to is at of as by do if or up".split())
MD_FINDING = re.compile(r"^###\s+([A-Za-z]{1,30}(?:-[A-Za-z]{1,30}){0,4})-VULN-(\d{1,6})\s*:\s*(.*)$")
MD_FIELD = re.compile(r"^[ \t]{0,8}[-*]?[ \t]{0,4}\**[ \t]{0,4}(severity|vulnerable location)[ \t]{0,4}\**[ \t]{0,4}:"
                      r"[ \t]{0,4}\**[ \t]{0,4}(.+)$", re.I)
FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,})")


def _sha1(text):
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12]


def _classify(*texts):
    for text in texts:
        low = str(text or "").lower()
        for name, aliases in CLASS_ALIASES:
            if any(a in low for a in aliases):
                return name
    return "other"


def _severity(value):
    low = str(value or "").lower()
    return next((s for s in SEVERITIES if s in low), SARIF_LEVEL.get(low, ""))


def _strings(value):
    if isinstance(value, str):
        return [value]
    if isinstance(value, dict):
        return [s for v in value.values() for s in _strings(v)]
    if isinstance(value, list):
        return [s for v in value for s in _strings(v)]
    return []


def url_hosts(text):
    out = set()
    for u in URL.findall(text):
        try:
            out.add((urlsplit(u).hostname or "").lower().rstrip("."))
        except ValueError:
            continue
    return out - {""}


def is_host_name(name):
    end = name.split(":")[0].rsplit(".", 1)[-1].lower()
    return bool(HOST.fullmatch(name)) and (end in DOMAIN_ENDINGS or (len(end) == 2 and end not in CODE_ENDINGS))


def _is_host(seg, hosts):
    return bool(HOST.fullmatch(seg)) and (":" in seg or seg.lower() in hosts or is_host_name(seg))


def route_shape(path, hosts=frozenset()):
    path = path.strip("`'\"),.;<>*[]!?")
    if "://" in path:
        try:
            path = urlsplit(path).path
        except ValueError:
            path = "/" + path.split("://", 1)[1].partition("/")[2]
    path = path.split("?")[0].split("#")[0]
    segs = [s for s in path.split("/") if s]
    if segs and not path.startswith("/") and _is_host(segs[0], hosts):
        segs = segs[1:]
    return "/" + "/".join("*" if VARIABLE_SEGMENT.fullmatch(s) else s for s in segs)


def _method_route(raw, hosts):
    nested = raw.get("location") if isinstance(raw.get("location"), dict) else {}
    fields = {**{str(k).lower(): v for k, v in nested.items()}, **raw}
    text = " ".join(s for k in LOC_KEYS for s in _strings(fields.get(k)))
    given = str(fields.get("method") or "").upper()
    m = METHOD_PATH.search(text)
    method = m.group(1) if m else given if given in METHODS else ""
    if m:
        return method, route_shape(m.group(2), hosts)
    u = URL.search(text)
    if u:
        return method, route_shape(u.group(0))
    lead = next((s for k in ROUTE_KEYS for s in _strings(fields.get(k)) if s.startswith("/")), "")
    return method, route_shape(lead, hosts) if lead else ""


def _norm(raw, hosts=frozenset()):
    raw = {str(k).lower(): v for k, v in raw.items()}
    ident = str(raw.get("id", ""))
    cls = _classify(*(raw.get(k) for k in CLASS_KEYS), ident.split("-VULN")[0] if "-VULN" in ident.upper() else "",
                    raw.get("section"))
    given = str(raw.get("cwe") or "")
    cwe = CWE.search(f"CWE-{given}" if given.isdigit() else given) or CWE.search(json.dumps(raw, default=str))
    method, route = _method_route(raw, hosts)
    f = {"class": cls, "cwe": f"CWE-{cwe.group(1)}" if cwe else "", "severity": _severity(raw.get("severity")),
         "method": method, "route": route, "title": str(raw.get("title") or raw.get("name") or ident)}
    f["kind"] = _sha1(f"{f['class']}|{f['cwe']}")
    f["fp"] = _sha1(f"{f['kind']}|{method}|{route}") if route else f["kind"]
    return f


def _objects(items, what):
    if not isinstance(items, list):
        raise ReviewError(f"{what} is not a list", 3)
    bad = [i for i, x in enumerate(items) if not isinstance(x, dict)]
    if bad:
        raise ReviewError(f"{what} #{bad[0]} is not an object", 3)
    return items


def _d(value):
    return value if isinstance(value, dict) else {}


def _sarif(doc):
    out = []
    runs = _objects(doc.get("runs"), "SARIF run")
    if not runs:
        raise ReviewError("SARIF report has no runs: the scan produced nothing to read", 3)
    for n, run in enumerate(runs):
        if not isinstance(run.get("results"), list):
            raise ReviewError(f"SARIF run #{n} has no results list: the scan did not produce results", 3)
        driver = _d(_d(run.get("tool")).get("driver"))
        rules = {_d(r).get("id"): _d(r) for r in driver.get("rules") or [] if isinstance(r, dict)}
        for res in _objects(run["results"], "SARIF result"):
            locs = res.get("locations") if isinstance(res.get("locations"), list) else []
            loc = _d(_d(_d(locs[0] if locs else {}).get("physicalLocation")).get("artifactLocation"))
            props = dict(_d(res.get("properties")))
            props.setdefault("id", res.get("ruleId", ""))
            props.setdefault("title", _d(res.get("message")).get("text", ""))
            props.setdefault("severity", res.get("level", ""))
            props.setdefault("category", rules.get(res.get("ruleId"), {}).get("name") or res.get("ruleId", ""))
            props.setdefault("vulnerable_code_location", loc.get("uri", ""))
            props["_rule"] = rules.get(res.get("ruleId"), {})
            out.append(props)
    return out


def _json_findings(doc):
    if isinstance(doc, dict) and "runs" in doc:
        return _sarif(doc)
    if isinstance(doc, dict) and ("findings" in doc or "vulnerabilities" in doc):
        return _objects(doc.get("findings", doc.get("vulnerabilities")), "finding")
    if isinstance(doc, list):
        return _objects(doc, "finding")
    raise ReviewError("JSON report has no findings list ('findings', 'vulnerabilities' or SARIF 'runs')", 3)


def _markdown(text):
    out, cur, section, fence, fence_at = [], None, "", "", 0
    for n, line in enumerate(text.splitlines(), 1):
        fm = FENCE.match(line)
        if fence or fm:
            if not fence:
                fence, fence_at = fm.group(1), n
            elif fm and fm.group(1)[0] == fence[0] and len(fm.group(1)) >= len(fence) and not line.strip(fence[0] + " \t"):
                fence = ""
            if cur is not None:
                cur["_text"] += line + "\n"
            continue
        m = MD_FINDING.match(line)
        if m:
            cur = {"id": f"{m.group(1)}-VULN-{m.group(2)}", "title": m.group(3), "section": section, "_text": ""}
            out.append(cur)
        elif re.match(r"^#{1,3}\s", line):
            section, cur = (line.lstrip("# ").strip() if line.startswith("# ") else section), None
        elif cur is not None:
            cur["_text"] += line + "\n"
            fld = MD_FIELD.match(line) if len(line) <= 4000 else None
            if fld:
                cur["severity" if fld.group(1).lower() == "severity" else "location"] = fld.group(2).strip("* ")
    if fence:
        raise ReviewError(f"code fence opened at line {fence_at} is never closed", 3)
    if not out:
        raise ReviewError("no Shannon findings found (expected '### <AREA>-VULN-<n>:' headings)", 3)
    return out


def read_text(path):
    try:
        if os.path.getsize(path) > MAX_REPORT_BYTES:
            raise ReviewError(f"{path} is larger than {MAX_REPORT_BYTES // (1024 * 1024)} MB", 3)
        with open(path, encoding="utf-8-sig", errors="replace") as fh:
            return fh.read()
    except OSError as e:
        raise ReviewError(f"cannot read {path}: {e}", 3)


def parse(path):
    text = read_text(path)
    if not text.strip():
        raise ReviewError("report is empty", 3)
    doc, bad_json = None, None
    if text.lstrip()[:1] in "[{":
        try:
            doc = json.loads(text)
        except ValueError as e:
            bad_json = e
    try:
        hosts = url_hosts(text)
        return [_norm(r, hosts) for r in (_json_findings(doc) if doc is not None else _markdown(text))]
    except ReviewError as e:
        raise ReviewError(f"report is neither valid JSON ({bad_json}) nor a markdown report", 3) if bad_json else e
    except (TypeError, AttributeError, ValueError, KeyError) as e:
        raise ReviewError(f"unexpected report shape: {e}", 3)
