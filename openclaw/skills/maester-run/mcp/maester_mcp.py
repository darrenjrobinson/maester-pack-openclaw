#!/usr/bin/env python3
"""MCP stdio server for the maester-run skill. Two tools, both with enumerated parameters only:
  run_audit    runs the OCCFG and OCMCP Maester packs, each inside its own OpenShell sandbox, and returns a sanitised summary
  last_results returns the summary of the most recent run
It never runs arbitrary commands, never returns IDs or secrets, and holds no credentials itself."""
import json, os, subprocess, sys

RUNNER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts", "maester_run.py")
TOOLS = [
    {"name": "run_audit",
     "description": "Audit OpenClaw's configuration (pack OCCFG, run in a zero-network sandbox) and the Entra and Azure identities behind its MCP servers (pack OCMCP, run in a read-only Graph and ARM sandbox). Returns pass and fail counts, the failed tests with reasons, the latest diff against the prior run, and the path of the HTML report. Takes about 40 seconds for both packs. Read-only: it changes nothing.",
     "inputSchema": {"type": "object", "properties": {
         "pack": {"type": "string", "enum": ["both", "occfg", "ocmcp", "hostile"], "default": "both", "description": "Which pack to run. hostile runs a deliberately hostile script under the OCMCP sandbox policy and proves each attempt was denied by OpenShell."},
         "config": {"type": "string", "enum": ["mixed", "good", "weak", "live"], "default": "mixed", "description": "OpenClaw configuration to audit: three synthetic examples, or live for the real configuration (redacted before the sandbox sees it)."},
         "identities": {"type": "string", "enum": ["demo", "good"], "default": "demo", "description": "MCP identities to audit: demo includes the seeded bad examples; good only the clean ones."}},
         "additionalProperties": False}},
    {"name": "last_results", "description": "Show the summary of the most recent Maester audit, including its diff against the previous run, without running a new one.",
     "inputSchema": {"type": "object", "properties": {}, "additionalProperties": False}}]
ENUMS = {"pack": {"both", "occfg", "ocmcp", "hostile"}, "config": {"mixed", "good", "weak", "live"}, "identities": {"demo", "good"}}

def call(name, args):
    if name == "last_results": cmd = [sys.executable, "-I", RUNNER, "--last"]
    elif name == "run_audit":
        cmd = [sys.executable, "-I", RUNNER]
        for k in ("pack", "config", "identities"):
            v = args.get(k)
            if v is None: continue
            if v not in ENUMS[k]: return f"Invalid {k}: must be one of {sorted(ENUMS[k])}.", True
            cmd += [f"--{k}", v]
    else: return f"Unknown tool {name}.", True
    try: r = subprocess.run(cmd, capture_output=True, text=True, timeout=900)
    except subprocess.TimeoutExpired: return "The audit timed out after 15 minutes.", True
    out = (r.stdout or "").strip() or (r.stderr or "").strip()[-600:]
    return out or "No output.", r.returncode != 0

def reply(i, result=None, error=None):
    m = {"jsonrpc": "2.0", "id": i}
    if error: m["error"] = error
    else: m["result"] = result
    sys.stdout.write(json.dumps(m) + "\n"); sys.stdout.flush()

for line in sys.stdin:
    try: m = json.loads(line)
    except Exception: continue
    meth, i, p = m.get("method"), m.get("id"), m.get("params") or {}
    if meth == "initialize":
        reply(i, {"protocolVersion": p.get("protocolVersion", "2025-03-26"), "capabilities": {"tools": {"listChanged": False}}, "serverInfo": {"name": "maester-run", "version": "0.1.0"}})
    elif meth == "tools/list": reply(i, {"tools": TOOLS})
    elif meth == "tools/call":
        text, bad = call(p.get("name"), p.get("arguments") or {})
        reply(i, {"content": [{"type": "text", "text": text}], "isError": bad})
    elif meth == "ping": reply(i, {})
    elif i is not None: reply(i, error={"code": -32601, "message": f"Method not found: {meth}"})
