# maester-pack-openclaw

Two [Maester Packs](https://maester.dev/docs/packs) for [OpenClaw](https://openclaw.ai), plus the OpenClaw skills that run them inside an [NVIDIA OpenShell](https://docs.nvidia.com/openshell) sandbox.

Status: work in progress for the DEV OpenClaw Challenge: Round 2 (16 to 23 Dec 2026).

| Pack | Code | What it checks | Needs |
|---|---|---|---|
| `packs/config` | `OCCFG` | The security configuration of an OpenClaw installation, from a redacted snapshot | Nothing. Offline, no network, no tenant. |
| `packs/mcp` | `OCMCP` | The Entra and Azure identities behind the MCP servers OpenClaw uses: OAuth clients, consent, Conditional Access, Azure access | A read-only app registration |

## Why two packs
Maester packs declare what they reach (`Uses` in `maester-pack.json`), and Maester shows that at install. Keeping the offline config checks separate means that pack declares nothing and installs as Low risk.

## Install (once released)
```powershell
Install-MtPack darrenjrobinson/maester-pack-openclaw/packs/config
Invoke-Maester -Pack OCCFG
```
Maester applies a 72 hour cooldown to new releases. To install a release younger than that, add `-IncludeRecent`.

## Safety model
Maester runs pack code in your own session, without a sandbox. The OpenClaw skills in this repo run Maester and the packs inside OpenShell with a deny-by-default policy: the config pack runs with no network at all, and the MCP pack can reach only Microsoft Graph and Azure Resource Manager, read-only.

## Evidence and setup
`EVIDENCE.md` shows how OpenClaw does the work. `docs/openshell-setup.md` records the sandbox setup.

## Credits
- [Maester](https://maester.dev) and the Maester team. Pack structure follows `merill/maester-pack-cloudflare` (MIT) and the Maester pack docs.
- [`aigov` (Copilot AI Governance)](https://packs.maester.cloud/p/aigov) by Chad Cox covers Microsoft 365 and Copilot agent governance. This project does not duplicate it.
- NVIDIA OpenShell.

## License
MIT
