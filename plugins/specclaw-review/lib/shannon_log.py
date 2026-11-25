"""Private findings log, trend and leak check for Shannon reports (see shannon.py for parsing).

The log holds client project names and routes, so it never lives inside any git work tree (D13/D14).
The leak check is the control that keeps report values out of drafted public rules.
"""
import datetime
import hashlib
import ipaddress
import json
import os
import re
import subprocess

from review_core import ReviewError
from shannon import URL, is_host_name, parse, read_text, route_shape, url_hosts

LOG_FILE = "findings.jsonl"
DOC_V6 = ipaddress.IPv6Network("2001:db8::/32")
LOG_FIELDS = ("project", "date", "report", "kind", "fp", "class", "cwe", "severity", "route")
GENERIC = {"localhost", "example.com", "example.org", "example.net", "asp.net", "socket.io", "0.0.0.0",
           "169.254.169.254", "255.255.255.255"}
BARE_HOST = re.compile(r"(?<![\w.@/-])(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.){1,8}[a-z]{2,24}(?![\w-])", re.I)
EMAIL = re.compile(r"[\w.+-]{1,64}@[\w-]{1,63}(?:\.[\w-]{1,63}){1,8}")
IPV6_CANDIDATE = re.compile(r"(?<![\w:])[0-9a-f:]{2,39}(?![\w:])", re.I)
IPV4 = re.compile(r"(?<![\w.])(?:(?:25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(?:25[0-5]|2[0-4]\d|1?\d?\d)(?![\w.])")
ABS_PATH = re.compile(r"(?<![\w/.])(?:/(?:home|srv|var|opt|app|Users|mnt|data|www)(?:/[\w.@+-]{1,255}){1,30}"
                      r"|[A-Za-z]:(?:[\\/][\w.@+-]{1,255}){1,30})")
REL_PATH = re.compile(r"(?<![\w/.:-])(?:[\w.-]{1,64}/){1,12}[\w-]{1,64}\.[a-z0-9]{1,8}(?![\w/])", re.I)
NO_REPO = re.compile(r"not a git repository \(or any (?:of the parent directories|parent up to mount point)")
SECRET = re.compile(r"(?<![\w-])(?=[\w-]{0,511}\d)(?=[\w-]{0,511}[A-Za-z])[\w-]{24,512}(?![\w-])")


def log_dir():
    d = os.path.expanduser(os.environ.get("SPECCLAW_SECURITY_LOG_DIR") or os.path.join("~", ".claude", "specclaw", "security"))
    if d.startswith("~"):
        raise ReviewError("no home directory: set SPECCLAW_SECURITY_LOG_DIR")
    probe = os.path.abspath(d)
    while not os.path.isdir(probe) and os.path.dirname(probe) != probe:
        probe = os.path.dirname(probe)
    try:
        r = subprocess.run(["git", "-C", probe, "rev-parse", "--show-toplevel"], capture_output=True, text=True,
                           env=dict(os.environ, LC_ALL="C", LANGUAGE="C"))
    except OSError as e:
        raise ReviewError(f"cannot check that the private log is outside git: {e}")
    if r.returncode == 0:
        raise ReviewError(f"the private findings log must live outside every git repository; {d} is inside {r.stdout.strip()}")
    if not NO_REPO.search(r.stderr or ""):
        raise ReviewError(f"cannot check that the private log is outside git: {(r.stderr or '').strip() or 'git failed'}")
    return d


def _load(path):
    try:
        with open(path, encoding="utf-8") as fh:
            return [json.loads(line) for line in fh if line.strip()]
    except FileNotFoundError:
        return []
    except OSError as e:
        raise ReviewError(f"cannot read the private log {path}: {e}")
    except ValueError as e:
        raise ReviewError(f"private log {path} is not valid JSONL: {e}")


def _append(path, rows):
    os.makedirs(os.path.dirname(path), mode=0o700, exist_ok=True)
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
    with os.fdopen(fd, "a", encoding="utf-8") as fh:
        fh.writelines(json.dumps(r) + "\n" for r in rows)


def record(report, project):
    findings = parse(report)
    try:
        with open(report, "rb") as fh:
            sha = hashlib.sha256(fh.read()).hexdigest()
    except OSError as e:
        raise ReviewError(f"cannot read {report}: {e}", 3)
    path = os.path.join(log_dir(), LOG_FILE)
    log = _load(path)
    prior = [e for e in log if not (e.get("project") == project and e.get("report") == sha)]
    already = len(prior) != len(log)
    for f in findings:
        f["seen_here"] = any(e.get("fp") == f["fp"] and e.get("project") == project for e in prior)
        f["other_projects"] = len({e.get("project") for e in prior if e.get("kind") == f["kind"] and e.get("project") != project})
    if findings and not already:
        today = datetime.date.today().isoformat()
        _append(path, [{k: dict(f, project=project, date=today, report=sha)[k] for k in LOG_FIELDS} for f in findings])
    tokens = leak_tokens(report, project)
    for f in findings:
        f["title"] = _mask_all(URL.sub(lambda m: route_shape(m.group(0)), f["title"]), tokens)
    return {"findings": findings, "already_logged": already, "log": path}


def _ipv6(text):
    out = set()
    for c in IPV6_CANDIDATE.findall(text):
        if c.count(":") < 2:
            continue
        try:
            ip = ipaddress.IPv6Address(c)
        except ValueError:
            continue
        if not (ip.is_loopback or ip.is_unspecified or ip.is_link_local or ip in DOC_V6):
            out.add(c)
    return out


def _route_prefix(route):
    literal = route.split("/*")[0].rstrip("/")
    return literal if len([s for s in literal.split("/") if s]) >= 2 else ""


def leak_tokens(report, project=""):
    text = read_text(report)
    named = url_hosts(text)
    emails = EMAIL.findall(text)
    domains = {e.rsplit("@", 1)[1].lower().rstrip(".") for e in emails}
    bare = {h.lower() for h in BARE_HOST.findall(text) if is_host_name(h)}
    found = {("host", h) for h in named | domains | bare}
    found = {t for t in found if t[1] and t[1] not in GENERIC}
    found |= {("email", e) for e in emails}
    found |= {("ip", i) for i in IPV4.findall(text) if i not in GENERIC and not i.startswith("127.")}
    found |= {("ip", i) for i in _ipv6(text)}
    found |= {("path", p.rstrip(".")) for p in ABS_PATH.findall(text)}
    found |= {("path", p) for p in REL_PATH.findall(text)}
    found |= {("secret", s) for s in SECRET.findall(text)}
    found |= {("route", r) for r in (_route_prefix(f["route"]) for f in parse(report)) if r}
    if project.strip():
        found.add(("project", project.strip()))
    return [(k, v, _pattern(k, v)) for k, v in sorted(found, key=lambda t: -len(t[1]))]


def _pattern(kind, value):
    if kind != "project":
        return re.compile(re.escape(value), re.I)
    words = [re.escape(w) for w in re.split(r"[-_\s]+", value) if w]
    return re.compile(r"(?<![a-z0-9])" + r"[-_\s]*".join(words) + r"(?![a-z0-9])", re.I)


def _mask(value):
    return value[:2] + "…" + value[-2:] if len(value) > 6 else "…"


def _mask_all(text, tokens):
    for _, _, pat in tokens:
        text = pat.sub("<redacted>", text)
    return text


def leak_check(report, files, project):
    tokens = leak_tokens(report, project)
    if not [t for t in tokens if t[0] != "project"]:
        raise ReviewError("leak check NOT RUN: the report gave nothing to compare (no hosts, emails, paths, routes or project)", 3)
    hits = []
    for name in files:
        for n, line in enumerate(read_text(name).splitlines(), 1):
            hits += [f"{name}:{n}: {kind} {_mask(v)}" for kind, v, pat in tokens if pat.search(line)]
    return hits, len(tokens)


def summary(rec, name, project):
    fs = rec["findings"]
    if not fs:
        return f"{name}: the report lists 0 findings, nothing to learn."
    by = {}
    for f in fs:
        by[f["class"]] = by.get(f["class"], 0) + 1
    state = "already in the log" if rec["already_logged"] else f"logged to {rec['log']}"
    out = [f"{len(fs)} finding(s) in {name} for project {project} ({state})",
           "by class: " + ", ".join(f"{k} {v}" for k, v in sorted(by.items()))]
    for f in fs:
        notes = (["seen before in this project"] if f["seen_here"] else []) + \
                ([f"same kind in {f['other_projects']} other project(s)"] if f["other_projects"] else [])
        where = (f["method"] + " " + f["route"]).strip() or "-"
        out.append(f"  {f['class']} {f['cwe'] or '-'} {f['severity'] or '-'} {where}" + (f"  [{'; '.join(notes)}]" if notes else ""))
    return "\n".join(out)
