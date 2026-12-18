# maester-pack-openclaw

Two [Maester Packs](https://maester.dev/docs/packs) for [OpenClaw](https://openclaw.ai), plus the OpenClaw skill and automation that run them inside [NVIDIA OpenShell](https://docs.nvidia.com/openshell) sandboxes.

Status: work in progress for the DEV OpenClaw Challenge: Round 2 (16 to 23 Dec 2026).

## What it is

This repo answers two different questions:

| Pack | Code | What it checks | Needs |
|---|---|---|---|
| `packs/config` | `OCCFG` | The security configuration of an OpenClaw installation, from a redacted snapshot | Nothing. Offline, no network, no tenant. |
| `packs/mcp` | `OCMCP` | The Entra and Azure identities behind the MCP servers OpenClaw uses: OAuth clients, consent, Conditional Access, directory roles and Azure access | A read-only app registration |

Together they support a two-way story:
- **Maester checks OpenClaw** (`OCCFG`)
- **OpenClaw runs Maester to check its own MCP identities** (`OCMCP`)

## Why two packs
Maester packs declare what they reach (`Uses` in `maester-pack.json`), and Maester shows that at install. Keeping the offline config checks separate means the config pack declares nothing and installs as **Low risk**.

## Five-minute try-it path (no tenant, no OpenShell)

See the config pack catch a weak OpenClaw setup, using the synthetic snapshots in this repo. Needs PowerShell 7 and git; no tenant, no OpenShell, no sign-in.

```powershell
Install-Module Maester -RequiredVersion 3.0.0 -Scope CurrentUser -Force   # once
git clone https://github.com/darrenjrobinson/maester-pack-openclaw
$repo = (Resolve-Path ./maester-pack-openclaw).Path

Install-MtPack "$repo/packs/config" -AcceptRisk Low -NonInteractive
$cfg = @{ GlobalSettings = @{ 'OpenClaw.SnapshotPath' = "$repo/openclaw/fixtures/snapshot-mixed.json" } }
Invoke-Maester -Pack OCCFG -SkipBuiltIn -Config $cfg
```

Expected: 6 passed, 5 failed against `snapshot-mixed.json`. The pack reads its snapshot from the setting `OpenClaw.SnapshotPath`, passed here with `-Config`. Change the path to `snapshot-weak.json` (all 11 fail) or `snapshot-good.json` (all 11 pass) and run `Invoke-Maester` again to compare. Maester writes its HTML report under `./test-results` and tries to open it in a browser (on a server, add `-NonInteractive` to skip that). `Install-MtPack` records the pack in `~/.maester`.

> **Why `-Config` and not a `maester-config.json` file?** On Maester 3.0.0 we found that after `Install-MtPack` records a pack in `~/.maester/maester-config.json`, `GlobalSettings` from a `maester-config.json` in the current folder did not reach the pack's tests (each test errored with an empty snapshot path). Passing the settings with `-Config`, as a hashtable or a file path, works every time.

**The MCP identity pack without a tenant.** `OCMCP` needs a tenant to run for real, but its pass, fail and investigate logic can be tried offline against fake Graph and Azure data (this is also a CI job):

```powershell
& "$repo/openclaw/tests/ocmcp-false-pass.ps1"     # 17 cases, expected: 17 of 17 as expected
```

**Check your own OpenClaw.** On the machine that runs OpenClaw, `python3 -I openclaw/scripts/maester-collect.py --out snapshot.json` writes a redacted snapshot (secret-like values replaced; it runs `openclaw security audit --json` and never `--fix`). Point `OpenClaw.SnapshotPath` at that file. The results describe your real setup, so keep them to yourself.

**Installing from GitHub instead of a clone** (after the `v0.1.0` release): `Install-MtPack darrenjrobinson/maester-pack-openclaw/packs/config -AcceptRisk Low`. Maester installs only releases older than its 72-hour cooldown; add `-IncludeRecent` inside that window. For a public GitHub pack Maester sends one anonymous install event unless `MAESTER_DISABLE_TELEMETRY=1` is set. You still need a snapshot file, from the repo's `openclaw/fixtures/` or the collector.

## Sandboxed path (the real project)

![Architecture overview](docs/diagram/overview.png)

Interactive version, one scene per demo segment: open [`docs/diagram/index.html`](docs/diagram/index.html) in a browser (keys `0` to `6`).

The OpenClaw side runs both packs in OpenShell sandboxes:
- `OCCFG`: zero network
- `OCMCP`: read-only Microsoft Graph and Azure Resource Manager

The orchestration lives in:
- `openclaw/skills/maester-run/`
- `openclaw/scripts/`
- `openclaw/policies/`

## Weekly automation

A weekly OpenClaw automation job runs both packs against the live redacted config and the demo identities, compares the results with the prior run, and reports only changes.

That matters because the challenge judges want OpenClaw doing real runtime work, not merely having helped write the code.

## Safety model

Maester runs pack code in your own session, without a sandbox. This repo adds the missing boundary:
- the config pack runs with **no network at all**
- the MCP pack can reach only **read-only** Graph and ARM endpoints
- a hostile fixture under `openclaw/fixtures/hostile-pack/` proves the same runner path is blocked from both exfiltrating data and mutating Graph
- the sign-in endpoint is **bound to one tenant**: policies carry a `__TENANT_ID__` placeholder that `openclaw/scripts/render-policy.py` fills in at run time, so a token request for any other tenant, `/common` or `/organizations` is `policy_denied`
- secrets reach the sandbox with `--env-from` only, so the certificate password and IDs never appear in any process's arguments
- every policy sets Landlock to `hard_requirement`: the sandbox will not start without it

**Known limit.** The read-only app's certificate and its password are uploaded into the sandbox for the duration of a run, so code inside the sandbox, including a malicious pack, can read them. OpenShell's credential providers inject static secrets such as API keys; they cannot perform an Entra certificate sign-in for the code inside. The containment is therefore that the credential **cannot leave or be used elsewhere**: egress is GET-only to Graph and ARM plus a token request for this one tenant, the app holds only read permissions, and the sandbox is deleted after each run.

On the Anthropic CLI runtime, the pack agent itself is **not** inside OpenShell. It is confined by a narrow tool allow-list and workspace-only file access, and every privileged action happens in OpenShell sandboxes that the audit tool creates.

## Repo map

- `packs/config/` — `OCCFG`
- `packs/mcp/` — `OCMCP`
- `openclaw/skills/maester-run/` — the OpenClaw tool wrapper and runner
- `openclaw/policies/` — OpenShell policies and boundaries
- `openclaw/fixtures/` — synthetic config fixtures and hostile-pack demo fixture
- `docs/` — demo and setup notes
- `EVIDENCE.md` — claim-to-proof map for the challenge

## Evidence and setup

- `EVIDENCE.md` shows how OpenClaw does the work
- `docs/openshell-setup.md` records the sandbox setup
- `docs/pack-agent-setup.md` records the pack agent setup and confinement model
- `docs/demo-script.md` is the recording run sheet

## Credits

- [Maester](https://maester.dev) and the Maester team. Pack structure follows `merill/maester-pack-cloudflare` (MIT) and the Maester pack docs.
- [`aigov` (Copilot AI Governance)](https://packs.maester.cloud/p/aigov) by Chad Cox covers Microsoft 365 and Copilot agent governance. This project does not duplicate it.
- NVIDIA OpenShell.

## License

MIT
