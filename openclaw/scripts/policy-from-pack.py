#!/usr/bin/env python3
"""Generate a conservative OpenShell network policy from a Maester pack manifest.

Intent: turn the pack's advisory Uses.Network and Uses.Services declarations into an enforceable
network policy for demo and review. This keeps the mapping explicit and inspectable.

Current behaviour:
- Every generated policy allows the baseline .NET device paths via an existing boundary file, not here.
- Hosts in Uses.Network get GET-only access.
- If the pack uses Graph or Azure, token POST is allowed only for the configured tenant path.
- Graph also gets POST to /$batch because the read-only pack legitimately uses it.

This script emits YAML to stdout. It does not modify files in place.
"""
import json, os, sys


def die(msg):
    print(msg, file=sys.stderr)
    sys.exit(2)


def load_pack(path):
    with open(path) as f:
        return json.load(f)


def unique(items):
    out = []
    for item in items:
        if item not in out:
            out.append(item)
    return out


def token_rules(services, tenant_id):
    if not tenant_id:
        return []
    rules = []
    if "Graph" in services:
        rules.append({
            "host": "login.microsoftonline.com",
            "methods": ["POST"],
            "paths": [f"/{tenant_id}/oauth2/v2.0/token"]
        })
    if "Azure" in services:
        rules.append({
            "host": "login.microsoftonline.com",
            "methods": ["POST"],
            "paths": [f"/{tenant_id}/oauth2/v2.0/token"]
        })
    return rules


def host_rules(hosts):
    rules = []
    for host in hosts:
        if host == "graph.microsoft.com":
            rules.append({"host": host, "methods": ["GET"], "paths": ["/*"]})
            rules.append({"host": host, "methods": ["POST"], "paths": ["/$batch"]})
        else:
            rules.append({"host": host, "methods": ["GET"], "paths": ["/*"]})
    return rules


def yaml_list(items, indent=0):
    pad = " " * indent
    out = []
    for item in items:
        if isinstance(item, dict):
            out.append(f"{pad}-")
            for k, v in item.items():
                if isinstance(v, list):
                    out.append(f"{pad}  {k}:")
                    for vv in v:
                        out.append(f"{pad}    - {vv}")
                else:
                    out.append(f"{pad}  {k}: {v}")
        else:
            out.append(f"{pad}- {item}")
    return "\n".join(out)


def main(argv):
    if len(argv) not in (2, 3):
        die("usage: policy-from-pack.py <pack-manifest.json> [tenant-id]")
    manifest = argv[1]
    tenant_id = argv[2] if len(argv) == 3 else "__TENANT_ID__"   # placeholder; fill in with render-policy.py so the repo never holds a tenant ID
    pack = load_pack(manifest)
    uses = pack.get("Uses") or {}
    services = unique(uses.get("Services") or [])
    hosts = unique(uses.get("Network") or [])
    rules = host_rules(hosts) + token_rules(services, tenant_id)
    print("version: v1")
    print("network:")
    if rules:
        print("  egress:")
        print(yaml_list(rules, indent=4))
    else:
        print("  egress: []")


if __name__ == "__main__":
    main(sys.argv)
