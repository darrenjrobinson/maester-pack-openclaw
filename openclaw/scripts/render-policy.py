#!/usr/bin/env python3
"""Render an OpenShell policy template for one tenant.

Policies in this repo carry the placeholder __TENANT_ID__ so the token endpoint can be bound to
one tenant without the repo holding a tenant ID. This writes a private copy (mode 600) with the
placeholder replaced, and refuses to write if the tenant value is not a GUID or a domain name.

  render-policy.py <template.yaml> <out.yaml>            tenant from MAESTER_TENANT_ID, else the private env file
"""
import os, re, sys

ENV_FILE = os.environ.get("MAESTER_ENV_FILE", os.path.expanduser("~/.openclaw/secrets/maester-pack/tenant.env"))
VALID = re.compile(r"^([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}|[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+)$")

def tenant():
    t = os.environ.get("MAESTER_TENANT_ID", "")
    if not t and os.path.exists(ENV_FILE):
        for line in open(ENV_FILE):
            if line.strip().startswith("MAESTER_TENANT_ID="):
                t = line.split("=", 1)[1].strip().strip('"\'')
    if not VALID.match(t):
        sys.exit("render-policy: MAESTER_TENANT_ID is missing or not a GUID or domain")
    return t

def main():
    if len(sys.argv) != 3: sys.exit(__doc__)
    src, out = sys.argv[1], sys.argv[2]
    text = open(src).read()
    if "__TENANT_ID__" not in text:
        sys.exit(f"render-policy: {os.path.basename(src)} has no __TENANT_ID__ placeholder")
    fd = os.open(out, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f: f.write(text.replace("__TENANT_ID__", tenant()))
    os.chmod(out, 0o600)

if __name__ == "__main__":
    main()
