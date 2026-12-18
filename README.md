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

If you just want to see the OpenClaw config pack work on a clean machine:

```powershell
Install-MtPack darrenjrobinson/maester-pack-openclaw/packs/config
Invoke-Maester -Pack OCCFG -Path .\openclaw\fixtures\snapshot-mixed.json
```

If your Maester version expects the snapshot through settings rather than `-Path`, use the pack's documented setting instead. The goal here is to try the pack logic with the included synthetic fixture, not the full sandbox orchestration.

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
