#!/usr/bin/env python3
"""Run a command and, every 0.1 s while it runs, read every process's arguments on this host.
Counts how often the PFX password and the tenant ID appear in any argument list. Prints the
counts only; the values themselves are never printed (the password is masked in the output).
usage: argv-guard.py <command...>"""
import subprocess, sys, time, os, pathlib
env = {}
for l in open(os.environ.get("MAESTER_ENV_FILE", os.path.expanduser("~/.openclaw/secrets/maester-pack/tenant.env"))):
    if "=" in l and not l.startswith("#"):
        k, v = l.strip().split("=", 1); env[k] = v.strip('"\'')
secret = env["MAESTER_PFX_PASSWORD"]; tenant = env["MAESTER_TENANT_ID"]
p = subprocess.Popen(sys.argv[1:], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
samples = pw_hits = tenant_hits = 0
while p.poll() is None:
    for d in pathlib.Path("/proc").iterdir():
        if not d.name.isdigit(): continue
        try: a = (d / "cmdline").read_bytes().replace(b"\0", b" ").decode(errors="ignore")
        except Exception: continue
        if "argv-guard" in a: continue
        if secret in a: pw_hits += 1
        if tenant in a: tenant_hits += 1
    samples += 1; time.sleep(0.1)
out = p.stdout.read()
print(out.replace(secret, "***").replace(tenant, "<tenant>"))
print(f"exit={p.returncode} ps-samples={samples} password-in-argv={pw_hits} tenant-id-in-argv={tenant_hits}")
