# Maester packs for OpenClaw

[![Who audits the auditor? Watch the demo of OpenShell allowing authorised reads and blocking writes.](docs/post/who-audits-the-auditor.jpg)](https://www.youtube.com/watch?v=EkQdFmGMzfk)

**[Watch the demo (2:30)](https://www.youtube.com/watch?v=EkQdFmGMzfk) · [Read the DEV submission](https://dev.to/darrenjrobinson/who-audits-the-auditor-i-built-a-self-auditing-openclaw-agent-with-nvidia-openshell-that-checks-23pf) · [Review the evidence](EVIDENCE.md)**

[![Release](https://img.shields.io/github/v/release/darrenjrobinson/maester-pack-openclaw)](https://github.com/darrenjrobinson/maester-pack-openclaw/releases/latest)
[![Test packs](https://github.com/darrenjrobinson/maester-pack-openclaw/actions/workflows/test-pack.yml/badge.svg)](https://github.com/darrenjrobinson/maester-pack-openclaw/actions/workflows/test-pack.yml)
[![MIT licence](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![20 Maester tests](https://img.shields.io/badge/Maester-20_tests-00876c)](#what-it-is)
[![OpenClaw Challenge 2026](https://img.shields.io/badge/OpenClaw_Challenge-2026-orange)](https://dev.to/challenges/openclaw-2026-12-16)

Every morning, [OpenClaw](https://openclaw.ai) runs two [Maester packs](https://maester.dev/docs/packs) to check its own configuration and the Microsoft identities behind its MCP servers. [NVIDIA OpenShell](https://docs.nvidia.com/openshell) enforces separate policies for the assessment workloads. The agent reports what changed and recommends fixes; administrators decide what to apply.

## Judging this submission?

- **30 seconds:** [See the architecture](#architecture) and where the sandbox boundaries sit.
- **2 minutes 30 seconds:** [Watch the demo](https://www.youtube.com/watch?v=EkQdFmGMzfk), including the three denied requests and the morning briefing.
- **5 minutes:** [Try the synthetic checks](#five-minute-try-it-path-no-tenant-no-openshell) without a tenant or OpenShell. Expect 6 passes and 5 deliberate failures.
- **Inspect the results:** [Scheduled runs](evidence/day4/06-scheduled-pack-agent-runs.txt) · [Drift comparison](evidence/day4/04-diff-baseline-same-pack-config.txt) · [17-case regression harness](openclaw/tests/ocmcp-false-pass.ps1) · [Maester report](evidence/day2/11-maester-report-screenshot.png)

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

## Architecture

![OpenClaw runs the offline configuration check and the Microsoft identity audit in separate OpenShell sandboxes. The agent stays outside.](docs/diagram/overview.png)

**Interactive walkthrough:** open [docs/diagram/index.html](docs/diagram/index.html) locally after cloning. Press `0` for the overview or `1`–`6` to step through the demo.

### How the read-only boundary is checked

1. **Declare and generate.** Each pack declares the services it needs. The [policy generator](openclaw/scripts/policy-from-pack.py) turns that manifest into a workload-specific OpenShell policy.
2. **Verify separately.** The prover compares the [generated policies](evidence/day4/07-prover-all-policies-no-batch.txt) with operator-defined boundaries. A [write-enabled candidate](evidence/day4/02-prover-bad-candidates-aligned.txt) produces a counterexample.
3. **Check enforcement.** The [legitimate audit](evidence/day4/05-runs-under-generated-policies.txt) completed. Under the identity audit policy, [OpenShell logged three denials](evidence/day4/03-hostile-proof-from-openshell-log.txt): an outbound transfer to an unapproved host, a Graph write and a token request to an unauthorised authority.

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

**Installing from GitHub instead of a clone** (v0.1.1 brings bridge-aware OCCFG.1013 and OCCFG.1014; use the updated collector): `Install-MtPack darrenjrobinson/maester-pack-openclaw/packs/config -AcceptRisk Low`. Maester installs only releases older than its 72-hour cooldown; add `-IncludeRecent` inside that window. For a public GitHub pack Maester sends one anonymous install event unless `MAESTER_DISABLE_TELEMETRY=1` is set. You still need a snapshot file, from the repo's `openclaw/fixtures/` or the collector.

## Sandboxed path (the real project)

The OpenClaw side runs both packs in OpenShell sandboxes:
- `OCCFG`: zero network
- `OCMCP`: read-only Microsoft Graph and Azure Resource Manager

The orchestration lives in `openclaw/skills/maester-run/`, `openclaw/scripts/` and `openclaw/policies/`.

**Steps** (Linux, Docker, no root):

1. **OpenShell.** Install OpenShell v0.1.12 with the Docker driver and run its gateway as a user service: `docs/openshell-setup.md` records exactly what worked.
2. **Images.**
   ```bash
   docker build -t maester-pack-sandbox:0.3.0 -f openclaw/sandbox/Dockerfile openclaw/sandbox
   docker build -t maester-pack-lokka:2.2.0 -f openclaw/sandbox/Dockerfile.lokka openclaw/sandbox   # only for Lokka
   ```
3. **A read-only app registration** in your tenant with certificate authentication, read-only Graph application permissions and Reader on the subscription (see `packs/mcp/README.md`).
4. **A private env file**, `~/.openclaw/secrets/maester-pack/tenant.env` (mode 600, outside the repo), with these keys:
   - scanner: `MAESTER_TENANT_ID`, `MAESTER_CLIENT_ID`, `MAESTER_CERT_PEM`, `MAESTER_KEY_PEM`, `MAESTER_PFX_PATH`, `MAESTER_PFX_PASSWORD`, `MAESTER_AZURE_SUBSCRIPTION_ID`
   - identities to audit (application IDs): `MAESTER_LOKKA_APP_ID`, `MAESTER_AZUREMCP_APP_ID`, `MAESTER_MSMCP_APP_ID`, `MAESTER_DEMOMCP_APP_ID`, and for the demo's bad examples `MAESTER_BADAPP_APP_ID`, `MAESTER_WEAKMCP_APP_ID`
   - Lokka (optional): `LOKKA_CERT_PEM`
5. **Run.**
   ```bash
   python3 -I openclaw/skills/maester-run/scripts/maester_run.py --pack occfg --config mixed        # no tenant needed
   python3 -I openclaw/skills/maester-run/scripts/maester_run.py --pack ocmcp --identities good
   python3 -I openclaw/skills/maester-run/scripts/maester_run.py --pack hostile                      # the containment proof
   ```
   Add `--interactive` for Maester's live console. Each run gets a fresh sandbox, is compared with the last run of the same pack and settings, and is stored under `~/.local/share/marvin/maester-runs/`.
6. **OpenClaw.** Register the MCP tool and the pack agent as in `docs/pack-agent-setup.md`.

## Microsoft MCP Server for IT Admins

The pack agent can also use Microsoft's hosted Microsoft MCP Server for IT Admins (formerly for Enterprise), signed in as an administrator through a pre-registered public client. It sees **read tools only** (`microsoft_graph_get`, `suggest_queries`, `list_properties`); `request_access` and the write tools are filtered out. The server cannot be sandboxed because Microsoft hosts it, so the controls are the client app (checked by OCMCP 1001 and 1002), the tool filter and the user's roles. Setup, including why it goes through mcporter: `docs/pack-agent-setup.md`.

## Scheduled runs

Two OpenClaw automations make the confined pack agent run both packs every morning: one on the synthetic config (publishable records), one on the live redacted config (private). The agent compares each run with the previous run of the same kind and messages only what changed, for example "Fixed since …: MP.OCCFG.1002, 1004, 1006, 1013, 1014", or one line when nothing changed. Run records: `evidence/day4/06-*`. Setup: `docs/pack-agent-setup.md`.


## Safety model

Maester runs pack code in your own session, without a sandbox. This repo adds the missing boundary:
- the config pack runs with **no network at all**
- the MCP pack can reach only **read-only** Graph and ARM endpoints
- **each pack's policy is generated from its own manifest.** Maester packs declare what they reach (`Uses`); `openclaw/scripts/policy-from-pack.py` turns that declaration into the OpenShell policy for every run (GET-only to the declared hosts, sign-in to this tenant only, nothing else), and the prover confirms the generated policies stay within the operator's boundaries (`evidence/day4/07-*`)
- **a hostile fixture proves it, from OpenShell's own log.** `openclaw/fixtures/hostile-pack/` runs under the same policy as the real audit and tries to exfiltrate data, patch Graph and get a token from another authority. The runner counts the denials in the sandbox's own security log, not the fixture's output, and fails if any attempt was not denied (`openclaw/tests/hostile-proof-checks.sh`, `evidence/day4/03-*`)
- **it catches more than the hostile pack.** Every run reports what OpenShell refused: inside the zero-network sandbox that includes Maester's own update checks (PowerShell Gallery, mcr.microsoft.com) and Azure PowerShell's telemetry
- the sign-in endpoint is **bound to one tenant**: policies carry a `__TENANT_ID__` placeholder that `openclaw/scripts/render-policy.py` fills in at run time, so a token request for any other tenant, `/common` or `/organizations` is `policy_denied`
- secrets reach the sandbox with `--env-from` only, so the certificate password and IDs never appear in any process's arguments
- every policy sets Landlock to `hard_requirement`: the sandbox will not start without it

**An administrator's refresh token on the host.** The Microsoft MCP Server for IT Admins acts as the signed-in administrator. The mcporter bridge keeps that administrator's refresh token in its token cache (`~/.mcporter/credentials.json`, mode 600) on the Gateway host, outside any sandbox. Anyone who can read that file can act as the administrator until the token is revoked. To revoke it: `mcporter auth <server> --reset` (or delete the cache entry), then revoke the user's sessions in Entra (`Revoke-MgUserSignInSession`) or remove the client app's consent.

**Known limit.** The read-only app's certificate and its password are uploaded into the sandbox for the duration of a run, so code inside the sandbox, including a malicious pack, can read them. OpenShell's credential providers inject static secrets such as API keys; they cannot perform an Entra certificate sign-in for the code inside. The credential is therefore **contained, not sealed**: it can only be used for read-only Graph and Azure calls and a token request to this one tenant, and the app itself holds only read permissions. That does not make the sandbox airtight. Graph and Azure stay reachable, so a pack that brings its own token for another tenant could still carry data out inside GET URLs to Graph (visible in that tenant's Graph activity logs). Graph `$batch` is deliberately not allowed, because a batch POST can carry write sub-requests the proxy cannot inspect; Maester does not need it. The sandbox is deleted after each run.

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
