# OCCFG — OpenClaw Configuration

`OCCFG` is a [Maester Pack](https://maester.dev/docs/packs) that checks the security configuration of an OpenClaw installation from a **redacted snapshot**.

It is intentionally offline:
- no tenant
- no Graph
- no network

That keeps the pack's declared reach empty and its Maester install risk low.

## What it checks

Current coverage includes tests for:
- gateway authentication being enabled
- dangerous `dangerously*` flags
- browser sandbox settings
- open channels and open group policy
- plaintext secrets in config
- built-in OpenClaw audit findings
- Azure MCP read-only configuration
- version pinning
- Lokka authentication and tool filtering
- deprecated Microsoft MCP endpoint usage

## Install

```powershell
Install-MtPack darrenjrobinson/maester-pack-openclaw/packs/config
```

If the release is younger than Maester's 72-hour cooldown window, add `-IncludeRecent`.

## Run

This pack expects a redacted snapshot prepared by the collector in `openclaw/scripts/maester-collect.py`.

In the full project, OpenClaw stages that snapshot into an OpenShell sandbox and runs the pack there.

For local development and demonstration, synthetic fixtures live under `openclaw/fixtures/`.

## Why it exists

OpenClaw configuration drifts over time. This pack lets Maester report that drift in the same format administrators already use for Entra and Microsoft 365 security checks.
