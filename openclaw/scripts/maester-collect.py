#!/usr/bin/env python3
"""Build a redacted snapshot of an OpenClaw installation for the OCCFG Maester pack.

Read-only: it reads the config file and file modes, and runs `openclaw security audit --json` (never --fix).
Secrets never reach the snapshot: inline secret values become "<redacted:inline-secret>", references stay
as "<reference>", and personal allow-lists are reduced to a count and a wildcard flag.

usage: maester-collect.py [--config PATH] [--out PATH] [--skip-audit]
"""
import argparse, json, os, re, stat, subprocess, sys, time

SECRET_KEY = re.compile(r"(token|secret|password|passwd|api[-_]?key|apikey|credential|authorization|bearer|cookie|private[-_]?key)", re.I)
ALLOW_KEY = re.compile(r"(allow[-_]?from|allowlist|allowed[-_]?(users|senders|ids))$", re.I)
REFERENCE = re.compile(r"^(\$\{?[A-Za-z_][A-Za-z0-9_]*\}?|env:.+|file:.+|secretref:.+|exec:.+|keychain:.+)$", re.I)
SECRET_VALUE = [re.compile(p) for p in (
    r"^(sk|pk|rk)-[A-Za-z0-9_\-]{16,}$", r"^gh[pousr]_[A-Za-z0-9]{20,}$", r"^github_pat_[A-Za-z0-9_]{20,}$",
    r"^xox[abprs]-[A-Za-z0-9-]{10,}$", r"^AIza[0-9A-Za-z_\-]{30,}$", r"^eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.",
    r"^[A-Fa-f0-9]{40,}$")]
counts = {"inlineSecretsRedacted": 0, "referencesKept": 0, "allowListsSummarised": 0}

def redact(node, key=""):
    if isinstance(node, dict):
        return {k: redact(v, k) for k, v in node.items()}
    if isinstance(node, list):
        if ALLOW_KEY.search(key):
            counts["allowListsSummarised"] += 1
            return {"count": len(node), "hasWildcard": any(str(x).strip() == "*" for x in node)}
        return [redact(x, key) for x in node]
    if isinstance(node, str) and node:
        if SECRET_KEY.search(key):
            if REFERENCE.match(node.strip()):
                counts["referencesKept"] += 1; return "<reference>"
            counts["inlineSecretsRedacted"] += 1; return "<redacted:inline-secret>"
        if " " not in node and "://" not in node and not node.startswith("/") and any(p.match(node) for p in SECRET_VALUE):
            counts["inlineSecretsRedacted"] += 1; return "<redacted:inline-secret>"
    return node

def mode_info(path):
    try: st = os.stat(path)
    except OSError: return {"exists": False}
    m = stat.S_IMODE(st.st_mode)
    return {"exists": True, "mode": format(m, "03o"), "ownedByCurrentUser": st.st_uid == os.getuid(),
            "groupReadable": bool(m & 0o040), "groupWritable": bool(m & 0o020),
            "worldReadable": bool(m & 0o004), "worldWritable": bool(m & 0o002)}

def run(cmd):
    try: return subprocess.run(cmd, capture_output=True, text=True, timeout=120)
    except Exception as e: return None

def mcp_bridges(cfg):
    """For each MCP entry that is an mcporter bridge (`mcporter ... serve`), the servers behind it: name and URL only.
    The bridge's own config is read on this host; client IDs, secrets and tokens are never copied."""
    out = {}
    for name, s in (((cfg.get("mcp") or {}).get("servers")) or {}).items():
        args = [str(x) for x in (s.get("args") or [])]
        if "mcporter" not in str(s.get("command", "")) or "serve" not in args:
            continue
        conf = args[args.index("--config") + 1] if "--config" in args and args.index("--config") + 1 < len(args) else None
        names = [x.strip() for x in args[args.index("--servers") + 1].split(",") if x.strip()] if "--servers" in args else []
        defs = {}
        if conf:
            try: defs = json.load(open(os.path.expanduser(conf))).get("mcpServers") or {}
            except Exception: defs = {}
        if not names: names = list(defs.keys())
        out[name] = [{"name": n, "url": str((defs.get(n) or {}).get("baseUrl") or (defs.get(n) or {}).get("url") or "")} for n in names]
    return out

def main():
    ap = argparse.ArgumentParser()
    state = os.environ.get("OPENCLAW_STATE_DIR", os.path.expanduser("~/.openclaw"))
    ap.add_argument("--config", default=os.environ.get("OPENCLAW_CONFIG_PATH", os.path.join(state, "openclaw.json")))
    ap.add_argument("--out", default="openclaw-snapshot.json")
    ap.add_argument("--skip-audit", action="store_true")
    a = ap.parse_args()
    cfg = json.load(open(a.config))
    snap = {"schemaVersion": 1, "collectedAt": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
            "config": redact(cfg),
            "files": {"config": mode_info(a.config), "stateDirectory": mode_info(state)}}
    v = run(["openclaw", "--version"]); snap["openclawVersion"] = (v.stdout.strip().split("\n")[0] if v and v.returncode == 0 else "unknown")
    snap["securityAudit"] = {"collected": False}
    if not a.skip_audit:
        r = run(["openclaw", "security", "audit", "--json"])      # read-only. --fix is never passed.
        if r and r.stdout:
            try:
                j = json.loads(r.stdout[r.stdout.index("{"):])
                snap["securityAudit"] = {"collected": True, "summary": j.get("summary", {}),
                    "findings": [{"checkId": f.get("checkId"), "severity": f.get("severity"), "title": f.get("title")} for f in j.get("findings", [])]}
            except Exception: pass
    snap["mcpBridges"] = mcp_bridges(cfg)
    snap["redaction"] = counts
    fd = os.open(a.out, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f: json.dump(snap, f, indent=2)
    print(f"snapshot written: {a.out}  (inline secrets redacted: {counts['inlineSecretsRedacted']}, references kept: {counts['referencesKept']}, allow-lists summarised: {counts['allowListsSummarised']})")

main()
