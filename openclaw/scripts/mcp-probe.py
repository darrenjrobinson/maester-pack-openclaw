#!/usr/bin/env python3
"""Start an MCP stdio server, list its tools and run a few calls. UUIDs in the output are replaced with <id>.
usage: mcp-probe.py <tool-name-to-call> -- <server command...>   (calls are defined below for Lokka)"""
import json, re, subprocess, sys, time
UUID = re.compile(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}")
clean = lambda s: UUID.sub("<id>", s)
tool = sys.argv[1]; cmd = sys.argv[sys.argv.index("--") + 1:]
p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
def send(o): p.stdin.write(json.dumps(o) + "\n"); p.stdin.flush()
def recv(want, timeout=90):
    t = time.time()
    while time.time() - t < timeout:
        line = p.stdout.readline()
        if not line: return None
        try: m = json.loads(line)
        except Exception: continue
        if m.get("id") == want: return m
t0 = time.time()
send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-03-26", "capabilities": {}, "clientInfo": {"name": "probe", "version": "0"}}})
r = recv(1); print("initialize:", clean(json.dumps(r["result"]["serverInfo"])) if r else "NO RESPONSE", f"({time.time()-t0:.1f}s incl. sandbox start)")
if not r: sys.exit(1)
send({"jsonrpc": "2.0", "method": "notifications/initialized"})
send({"jsonrpc": "2.0", "id": 2, "method": "tools/list"})
r = recv(2); names = [t["name"] for t in r["result"]["tools"]]; print(f"tools exposed: {len(names)}"); print("  " + ", ".join(names))
def call(i, label, args):
    send({"jsonrpc": "2.0", "id": i, "method": "tools/call", "params": {"name": tool, "arguments": args}})
    r = recv(i); txt = " ".join(c.get("text", "") for c in (r or {}).get("result", {}).get("content", [])) or json.dumps((r or {}).get("error"))
    txt = clean(re.sub(r"\s+", " ", txt))
    print(f"{label}\n    -> {txt[:230]}")
call(3, "READ  GET   /organization", {"apiType": "graph", "path": "/organization", "method": "get", "queryParams": {"$select": "displayName"}})
call(4, "WRITE POST  /applications", {"apiType": "graph", "path": "/applications", "method": "post", "body": {"displayName": "should-be-blocked-by-policy"}})
call(5, "WRITE PATCH /applications", {"apiType": "graph", "path": "/applications/00000000-0000-0000-0000-000000000000", "method": "patch", "body": {"displayName": "x"}})
p.stdin.close(); p.terminate()
