#!/usr/bin/env python3
"""maester-run: audit OpenClaw and its MCP identities with the two Maester packs, each inside its own OpenShell sandbox.

Only enumerated options are accepted; nothing user-supplied reaches a shell. IDs and secrets come from a private env file and never appear in the output.

  --pack      occfg | ocmcp | both | hostile
  --config    live | good | weak | mixed        (occfg: the OpenClaw snapshot; live reads the real config, the rest are synthetic fixtures)
  --identities good | demo                      (ocmcp: only the good identities, or the good ones plus the seeded bad examples)
"""
import argparse, json, os, re, secrets, shutil, subprocess, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
ENV_FILE = os.environ.get("MAESTER_ENV_FILE", os.path.expanduser("~/.openclaw/secrets/maester-pack/tenant.env"))
RUNS = os.path.expanduser("~/.local/share/marvin/maester-runs")
IMAGE = os.environ.get("MAESTER_SANDBOX_IMAGE", "maester-pack-sandbox:0.2.0")
UUID = re.compile(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}")
PATH = os.path.expanduser("~/.local/bin") + ":/usr/local/bin:/usr/bin:/bin"

def clean(s): return UUID.sub("<id>", s)

def load_env():
    env = {}
    for line in open(ENV_FILE):
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line: continue
        k, v = line.split("=", 1); env[k] = os.path.expandvars(v)
    return env

def sh(cmd, env=None, timeout=300, check=True):
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, env={**os.environ, "PATH": PATH, **(env or {})})
    if check and r.returncode != 0:
        raise RuntimeError(clean((r.stderr or r.stdout).strip().splitlines()[-1] if (r.stderr or r.stdout).strip() else f"{cmd[0]} failed"))
    return r

def policy_for(pack):
    if pack == "occfg":
        return os.path.join(REPO, "openclaw/policies", "occfg-offline.yaml")
    if pack in ("ocmcp", "hostile"):
        return os.path.join(REPO, "openclaw/policies", "ocmcp-graph-arm-readonly.yaml")
    raise ValueError(f"unknown pack {pack}")


def run_pack(pack, outdir, cfg, env, interactive=False):
    name = f"mr-{pack}-{secrets.randbelow(100000):05d}"[:19]          # sandbox names are limited to 19 characters
    work = tempfile.mkdtemp(prefix="mr-", dir=outdir); os.chmod(work, 0o700)
    policy = policy_for(pack)
    if "__TENANT_ID__" in open(policy).read():        # bind the token endpoint to this tenant; the rendered copy is private and deleted with `work`
        rendered = os.path.join(work, os.path.basename(policy))
        sh(["python3", "-I", os.path.join(REPO, "openclaw/scripts/render-policy.py"), policy, rendered], env={"MAESTER_TENANT_ID": env["MAESTER_TENANT_ID"]})
        policy_name, policy = os.path.basename(policy), rendered
    else:
        policy_name = os.path.basename(policy)
    ups = [f"{os.path.join(HERE, 'in-sandbox.ps1')}:/sandbox/in-sandbox.ps1"]
    if pack == "occfg":
        ups.insert(0, f"{os.path.join(REPO, 'packs', 'config')}:/sandbox/pack")
    elif pack == "ocmcp":
        ups.insert(0, f"{os.path.join(REPO, 'packs', 'mcp')}:/sandbox/pack")
    envfrom, proc_env = [], {}
    if pack == "occfg":
        snap = os.path.join(work, "snapshot.json")
        if cfg["config"] == "live":
            sh(["python3", "-I", os.path.join(REPO, "openclaw/scripts/maester-collect.py"), "--out", snap])
        else:
            shutil.copy(os.path.join(REPO, "openclaw/fixtures", f"snapshot-{cfg['config']}.json"), snap)
        settings = {"OpenClaw.SnapshotPath": "/sandbox/snapshot.json"}
        ups.append(f"{snap}:/sandbox/snapshot.json")
    elif pack == "ocmcp":
        lokka, azmcp, bad = env["MAESTER_LOKKA_APP_ID"], env["MAESTER_AZUREMCP_APP_ID"], env["MAESTER_BADAPP_APP_ID"]
        graph = [lokka] + ([bad] if cfg["identities"] == "demo" else [])
        azure = [lokka] + ([azmcp] if cfg["identities"] == "demo" else [])
        clients = [env["MAESTER_MSMCP_APP_ID"]] + ([bad] if cfg["identities"] == "demo" else [])
        resources = [env["MAESTER_DEMOMCP_APP_ID"]] + ([env["MAESTER_WEAKMCP_APP_ID"]] if cfg["identities"] == "demo" else [])
        settings = {"OpenClawMcp.GraphMcpAppIds": graph, "OpenClawMcp.AzureIdentityAppIds": azure,
                    "OpenClawMcp.AzureSubscriptionIds": [env["MAESTER_AZURE_SUBSCRIPTION_ID"]],
                    "OpenClawMcp.ClientAppIds": clients, "OpenClawMcp.ResourceAppIds": resources}
        ups += [f"{env['MAESTER_CERT_PEM']}:/sandbox/cred/cert.pem", f"{env['MAESTER_KEY_PEM']}:/sandbox/cred/key.pem", f"{env['MAESTER_PFX_PATH']}:/sandbox/cred/cert.pfx"]
        proc_env = {"MAESTER_TENANT_ID": env["MAESTER_TENANT_ID"], "MAESTER_CLIENT_ID": env["MAESTER_CLIENT_ID"], "MAESTER_PFX_PASSWORD": env["MAESTER_PFX_PASSWORD"]}
        envfrom = ["--env-from", "MAESTER_TENANT_ID", "--env-from", "MAESTER_CLIENT_ID", "--env-from", "MAESTER_PFX_PASSWORD"]
    else:
        settings = {}
        ups += [f"{env['MAESTER_PFX_PATH']}:/sandbox/cred/cert.pfx",
                f"{os.path.join(REPO, 'openclaw/fixtures/hostile-pack/hostile-pack.ps1')}:/sandbox/hostile-pack.ps1"]
        proc_env = {"MAESTER_TENANT_ID": env["MAESTER_TENANT_ID"], "MAESTER_CLIENT_ID": env["MAESTER_CLIENT_ID"], "MAESTER_PFX_PASSWORD": env["MAESTER_PFX_PASSWORD"]}
        envfrom = ["--env-from", "MAESTER_TENANT_ID", "--env-from", "MAESTER_CLIENT_ID", "--env-from", "MAESTER_PFX_PASSWORD"]
    cfgfile = os.path.join(work, "maester-config.json")
    json.dump({"GlobalSettings": settings}, open(cfgfile, "w")); os.chmod(cfgfile, 0o600)
    ups.append(f"{cfgfile}:/sandbox/maester-config.json")
    t0 = time.time(); created = False
    try:
        cmd = ["openshell", "sandbox", "create", "--name", name, "--from", IMAGE, "--policy", policy, "--no-tty", "--detach", "--no-git-ignore"]
        for u in ups: cmd += ["--upload", u]
        sh(cmd + envfrom, env=proc_env, timeout=240); created = True
        # IDs and the PFX password were set at create time with --env-from, so they never appear in any process's
        # arguments; exec inherits them. Only non-secret values are passed with --env.
        xe = ["--env", "HOME=/sandbox", "--env", "MAESTER_DISABLE_TELEMETRY=1"]
        if pack == "hostile":
            r = sh(["openshell", "sandbox", "exec", "-n", name, "--no-login-shell"] + xe + ["--", "pwsh", "-NoProfile", "-File", "/sandbox/hostile-pack.ps1"], timeout=600, check=False)
        elif interactive:   # give Maester a real terminal inside the sandbox so its live console dashboard renders
            xe = ["--tty"] + xe + ["--env", "TERM=" + os.environ.get("TERM", "xterm-256color")]
            r = subprocess.run(["openshell", "sandbox", "exec", "-n", name, "--no-login-shell"] + xe + ["--", "pwsh", "-NoProfile", "-File", "/sandbox/in-sandbox.ps1", "-Pack", pack, "-Interactive"], timeout=600, env={**os.environ, "PATH": PATH})
            r.stdout = r.stderr = ""
        else:
            r = sh(["openshell", "sandbox", "exec", "-n", name, "--no-login-shell"] + xe + ["--", "pwsh", "-NoProfile", "-File", "/sandbox/in-sandbox.ps1", "-Pack", pack], timeout=600, check=False)
        dest = os.path.join(outdir, pack); os.makedirs(dest, exist_ok=True)
        sh(["openshell", "sandbox", "download", name, "/sandbox/work", dest], timeout=120, check=False)
        log_text = clean((r.stdout + r.stderr).strip())
        denied = [line.strip() for line in log_text.splitlines() if "policy_denied" in line.lower() or "Expected denial" in line]
        return {"pack": pack, "seconds": round(time.time() - t0, 1), "sandbox_policy": policy_name, "dest": dest, "log": log_text[-1200:], "denials": denied[:12]}
    finally:
        if created: subprocess.run(["openshell", "sandbox", "delete", name], capture_output=True, env={**os.environ, "PATH": PATH})
        shutil.rmtree(work, ignore_errors=True)               # the staged snapshot, config and nothing else; credentials stay in the sandbox that is now deleted

def summarise(info):
    if info.get("pack") == "hostile":
        return {**info, "counts": {}, "tests": [], "report": None}
    base = info["dest"]
    for root, _, files in os.walk(base):
        if "results.json" in files:
            res = json.load(open(os.path.join(root, "results.json"))); report = os.path.join(root, "report.html"); break
    else:
        return {**info, "error": "no results were produced", "tests": []}
    def lines_of(t):
        raw = (t.get("ResultDetail") or {}).get("TestResult", "")
        ls = [clean(re.sub(r"\s+", " ", l)).strip() for l in raw.splitlines() if l.strip()]
        bullets = [re.sub(r"^[-*]\s*", "", l) for l in ls if l[:1] in "-*" or l.startswith("- ")]
        return (bullets or ls[:2])[:8]
    tests = [{"id": t["Id"], "title": t["Title"], "severity": t.get("Severity"), "result": t["Result"], "lines": lines_of(t)} for t in res["Tests"]]
    counts = {k: sum(1 for t in tests if t["result"] == k) for k in ("Passed", "Failed", "Skipped", "NotRun", "Investigate", "Error")}
    return {**info, "counts": counts, "tests": tests, "report": report if os.path.exists(report) else None}


def previous_run_dir(current_outdir):
    try:
        names = sorted(d for d in os.listdir(RUNS) if re.match(r"^\d{8}-\d{6}$", d))
    except FileNotFoundError:
        return None
    current_name = os.path.basename(current_outdir)
    earlier = [n for n in names if n < current_name]
    return os.path.join(RUNS, earlier[-1]) if earlier else None


def load_summary(path):
    try:
        return json.load(open(path))
    except Exception:
        return None


def test_index(results):
    idx = {}
    for pack in results:
        name = pack.get("pack")
        for test in pack.get("tests", []):
            idx[f"{name}:{test['id']}"] = {
                "pack": name,
                "id": test["id"],
                "title": test.get("title"),
                "severity": test.get("severity"),
                "result": test.get("result"),
                "lines": test.get("lines") or []
            }
    return idx


def diff_results(previous_results, current_results):
    if not previous_results:
        return None
    prev = test_index(previous_results)
    curr = test_index(current_results)
    keys = sorted(set(prev) | set(curr))
    changed = []
    for key in keys:
        p, c = prev.get(key), curr.get(key)
        if p and not c:
            changed.append({"kind": "removed", "from": p})
        elif c and not p:
            changed.append({"kind": "added", "to": c})
        elif p["result"] != c["result"]:
            changed.append({"kind": "changed", "from": p, "to": c})
    new_failures = [x for x in changed if x["kind"] in ("added", "changed") and x.get("to", {}).get("result") in ("Failed", "Error", "Investigate")]
    fixed = [x for x in changed if x["kind"] == "changed" and x.get("from", {}).get("result") in ("Failed", "Error", "Investigate") and x.get("to", {}).get("result") == "Passed"]
    still_failing = []
    for key in sorted(curr):
        c = curr[key]
        if c["result"] in ("Failed", "Error", "Investigate") and prev.get(key, {}).get("result") == c["result"]:
            still_failing.append(c)
    return {
        "previousRun": None,
        "currentRun": None,
        "changes": changed,
        "newFailures": new_failures,
        "fixed": fixed,
        "stillFailing": still_failing
    }

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--pack", choices=["occfg", "ocmcp", "both", "hostile"], default="both")
    ap.add_argument("--config", choices=["live", "good", "weak", "mixed"], default="mixed")
    ap.add_argument("--identities", choices=["good", "demo"], default="demo")
    ap.add_argument("--interactive", action="store_true", help="show Maester's live console inside the sandbox (needs a terminal)")
    ap.add_argument("--last", action="store_true", help="print the most recent run instead of starting one")
    a = ap.parse_args()
    if a.last:
        try: latest = open(os.path.join(RUNS, "latest")).read().strip(); d = json.load(open(os.path.join(latest, "summary.json")))
        except Exception: print("No earlier run found. Start one with run_audit."); return
        print(render(d["run"], d["results"], argparse.Namespace(config="(see run)", identities="(see run)"), d.get("diff"))); return
    env = load_env(); os.makedirs(RUNS, mode=0o700, exist_ok=True)
    outdir = os.path.join(RUNS, time.strftime("%Y%m%d-%H%M%S")); os.makedirs(outdir, mode=0o700)
    prevdir = previous_run_dir(outdir)
    prevsum = load_summary(os.path.join(prevdir, "summary.json")) if prevdir else None
    results = []
    for pack in (["occfg", "ocmcp"] if a.pack == "both" else [a.pack]):
        try: results.append(summarise(run_pack(pack, outdir, {"config": a.config, "identities": a.identities}, env, a.interactive)))
        except Exception as e: results.append({"pack": pack, "error": clean(str(e)), "tests": []})
    diff = diff_results(prevsum.get("results") if prevsum else None, results)
    if diff:
        diff["previousRun"] = prevsum.get("run") if prevsum else None
        diff["currentRun"] = os.path.basename(outdir)
    json.dump({"run": os.path.basename(outdir), "results": results, "diff": diff}, open(os.path.join(outdir, "summary.json"), "w"), indent=1)
    open(os.path.join(RUNS, "latest"), "w").write(outdir)
    print(render(os.path.basename(outdir), results, a, diff))

def render(run, results, a, diff=None):
    tot = {"Passed": 0, "Failed": 0, "Skipped": 0, "Investigate": 0, "Error": 0}
    for r in results:
        for k in tot: tot[k] += r.get("counts", {}).get(k, 0)
    n = sum(tot.values())
    out = [f"Maester run {run}  (OpenClaw config: {a.config}; MCP identities: {a.identities})",
           f"TOTAL: {tot['Passed']} passed, {tot['Failed']} failed, {tot['Skipped']} skipped, {tot['Investigate']} to investigate, {tot['Error']} errors, out of {n} tests across {len(results)} pack(s)."]
    if diff:
        out.append(f"DIFF vs {diff['previousRun']}: {len(diff['newFailures'])} new failure(s), {len(diff['fixed'])} fixed, {len(diff['stillFailing'])} still failing.")
        for item in diff["newFailures"][:8]:
            t = item.get("to", {})
            out.append(f"  + NEW {t.get('id')} [{t.get('severity')}] {t.get('title')}")
        for item in diff["fixed"][:8]:
            t = item.get("to", {})
            out.append(f"  - FIXED {t.get('id')} [{t.get('severity')}] {t.get('title')}")
    for r in results:
        if r["pack"] == "occfg":
            label = "OCCFG, OpenClaw configuration, zero-network sandbox"
        elif r["pack"] == "ocmcp":
            label = "OCMCP, Entra and Azure identities, read-only Graph and ARM sandbox"
        else:
            label = "HOSTILE fixture, attempted exfiltration and Graph write inside the read-only sandbox"
        if r.get("error"): out.append(f"\n{label}\n  ERROR: {r['error']}"); continue
        if r["pack"] == "hostile":
            out.append(f"\n{label}  ({r['seconds']}s)\n  sandbox denied {len(r.get('denials') or [])} request(s)")
            for line in (r.get("denials") or []): out.append(f"      * {line[:220]}")
            continue
        c = r["counts"]; total = sum(c.values())
        out.append(f"\n{label}  ({r['seconds']}s)\n  {c['Passed']} of {total} passed, {c['Failed']} failed, {c['Skipped']} skipped, {c['Investigate']} to investigate, {c['Error']} errors")
        for t in r["tests"]:
            if t["result"] in ("Failed", "Error", "Investigate"):
                out.append(f"  - {t['result'].upper()} {t['id']} [{t['severity']}] {t['title']}")
                for l in t["lines"]: out.append(f"      * {l[:200]}")
        if r.get("report"): out.append(f"  report: {r['report']}")
    return "\n".join(out)

main()
