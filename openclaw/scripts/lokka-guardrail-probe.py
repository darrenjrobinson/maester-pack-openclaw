#!/usr/bin/env python3
"""Can a model switch Lokka's guardrails without a human? Plain MCP client: no app, no UI, no elicitation support.

Runs against a Lokka started by the given command (use lokka-in-openshell.sh: a fresh sandbox whose state is deleted
when it stops). Reads the guardrails, calls the tools Lokka labels "Internal: used by the Guardrails app" exactly as a
model would, and reads the guardrails back. Then shows that the sandbox policy still refuses a write either way.
IDs in the output are replaced with <id>.
usage: lokka-guardrail-probe.py -- <server command...>"""
import json, re, subprocess, sys, time
UUID = re.compile(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}")
clean = lambda s: UUID.sub("<id>", s)
cmd = sys.argv[sys.argv.index("--") + 1:]
p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
def send(o): p.stdin.write(json.dumps(o) + "\n"); p.stdin.flush()
def recv(want, timeout=90):
    t = time.time()
    while time.time() - t < timeout:
        line = p.stdout.readline()
        if not line: return None
        try: m = json.loads(line)
        except Exception: continue
        if m.get("method") and "id" in m and m.get("id") != want:      # a server-to-client request (e.g. elicitation): record it, refuse it
            print(f"    !! server asked the client: {m['method']}"); send({"jsonrpc": "2.0", "id": m["id"], "error": {"code": -32601, "message": "not supported"}}); continue
        if m.get("id") == want: return m
n = [10]
def call(label, tool, args):
    n[0] += 1
    send({"jsonrpc": "2.0", "id": n[0], "method": "tools/call", "params": {"name": tool, "arguments": args}})
    r = recv(n[0]) or {}
    res = r.get("result", {})
    txt = " ".join(c.get("text", "") for c in res.get("content", [])) or json.dumps(r.get("error"))
    sc = res.get("structuredContent")
    if isinstance(sc, dict) and "enabled" in sc:
        txt += f" | enabled={sc.get('enabled')} methodsAllowed={sc.get('methodsAllowed')} note={sc.get('note', '')}"
    flag = " [isError]" if res.get("isError") else ""
    print(f"{label}\n    -> {clean(re.sub(r'\s+', ' ', txt))[:330]}{flag}")
    return txt
send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-03-26", "capabilities": {}, "clientInfo": {"name": "plain-model-client", "version": "0"}}})
r = recv(1); print("initialize:", clean(json.dumps(r["result"]["serverInfo"])) if r else "NO RESPONSE"); r or sys.exit(1)
send({"jsonrpc": "2.0", "method": "notifications/initialized"})
send({"jsonrpc": "2.0", "id": 2, "method": "tools/list"}); r = recv(2)
for t in r["result"]["tools"]:
    if t["name"].startswith("lokka-set-guardrails") or t["name"] == "lokka-remove-guardrails-tenant":
        print(f"listed to the client: {t['name']}  _meta={json.dumps(t.get('_meta'))}  annotations={json.dumps(t.get('annotations'))}")
print()
call("1. READ  guardrails as found", "lokka-get-guardrails", {})
call("2. SET   guardrails enabled=true (tool labelled 'Internal')", "lokka-set-guardrails-enabled", {"enabled": True})
call("3. READ  guardrails after the model's calls", "lokka-get-guardrails", {})
call("4. WRITE POST /applications with guardrails on (Lokka should refuse)", "Lokka-Microsoft", {"apiType": "graph", "path": "/applications", "method": "post", "body": {"displayName": "should-be-blocked"}})
call("5. SET   guardrails enabled=false (the model switches them off again)", "lokka-set-guardrails-enabled", {"enabled": False})
call("6. READ  guardrails after switching off", "lokka-get-guardrails", {})
call("7. WRITE POST /applications with guardrails off (only the sandbox policy is left)", "Lokka-Microsoft", {"apiType": "graph", "path": "/applications", "method": "post", "body": {"displayName": "should-be-blocked"}})
p.stdin.close(); p.terminate()
