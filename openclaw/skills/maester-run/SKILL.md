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
- `maester__run_audit` with `pack: hostile` runs a deliberately hostile script under the OCMCP sandbox policy and counts the denials from OpenShell's own security log; it fails if any attempt was not denied.
- `maester__last_results` shows the previous run without starting a new one.
- Every run is diffed against the last run with the same pack and identities on the same kind of config: the synthetic configs share one baseline, live only compares with live, and hostile runs are never a baseline. New failures come with the first fix steps from the test's own guidance.

## Scheduled runs

Two OpenClaw automations run this agent daily at 07:00 Sydney: one on the synthetic `mixed` config and demo identities (its records are publishable), one on the live config (private). Their message starts with "Scheduled audit". Report only what changed since the previous run, with fixes from the tool output; if nothing changed, reply in one line. Setup: `docs/pack-agent-setup.md`.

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
