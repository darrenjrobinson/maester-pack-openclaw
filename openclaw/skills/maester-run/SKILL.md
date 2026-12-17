---
name: maester-run
description: Audit OpenClaw's own configuration and the Entra and Azure identities behind its MCP servers (Lokka, the Azure MCP, Microsoft MCP) with the OCCFG and OCMCP Maester packs, each run inside an NVIDIA OpenShell sandbox. Use when asked to run a Maester audit, check OpenClaw's security, audit MCP identities, or show what changed.
---

# maester-run

Runs two Maester packs and reports what failed.

| Pack | Checks | Runs in |
|---|---|---|
| `OCCFG` | OpenClaw's configuration: gateway authentication, dangerous flags, open channels, plaintext secrets, MCP tool filters, the built-in audit | an OpenShell sandbox with **no network at all** |
| `OCMCP` | The identities behind the MCP servers: write permissions, secrets versus certificates, Azure roles | an OpenShell sandbox that allows only **read-only** Microsoft Graph and Azure Resource Manager requests |

## Tools

- `maester__run_audit` with optional `pack` (`both`, `occfg`, `ocmcp`), `config` (`mixed`, `good`, `weak`, `live`) and `identities` (`demo`, `good`). It takes about 40 seconds for both packs.
- `maester__last_results` shows the previous run without starting a new one.

Defaults are `both`, `mixed` and `demo`. `mixed` and `weak` and `good` are synthetic OpenClaw configurations for demonstrations. Use `config: live` only when the user asks to audit the real configuration; it is redacted before the sandbox sees it, and its findings are private.

## How to report

1. State the counts per pack first, then list the **failed** tests, highest severity first, each with its reason in one line.
2. Group the fixes by who acts: OpenClaw configuration, Entra app registration, Azure role assignment.
3. Give fixes as steps for the user to take. **Never apply a fix yourself**, and do not try: the tools are read-only by design.
4. Mention the report path if one was returned, and that it is a single offline HTML file.
5. Do not print or ask for tenant IDs, application IDs, secrets or certificates. The tool does not return them; if one appears, do not repeat it.

## Boundaries

- A refusal from the sandbox (`policy_denied`, a blocked request) is the control working. Report it; do not look for a way around it.
- If a run errors, say so plainly and offer to retry with `pack: occfg` or `pack: ocmcp` to isolate it.
- The seeded failing examples (an app with a client secret and `Mail.ReadWrite`, an identity holding Contributor) are deliberate demo fixtures, not real incidents. Say so when `identities` is `demo`.
