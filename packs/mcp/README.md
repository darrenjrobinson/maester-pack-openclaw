# OCMCP — OpenClaw MCP Servers (Entra and Azure)

`OCMCP` is a [Maester Pack](https://maester.dev/docs/packs) that checks the identities behind the MCP servers OpenClaw uses against Microsoft Entra and Azure.

It is read-only by design. In the full project, OpenClaw runs it inside an OpenShell sandbox that allows only:
- read-only Microsoft Graph
- read-only Azure Resource Manager
- token acquisition for the configured tenant

## What it checks

Current coverage includes tests for:
- OAuth client apps being public clients with delegated access only
- client scopes being read-only
- MCP resource apps being hardened
- Conditional Access protecting MCP resource apps
- Azure identities being least privilege
- no directory roles on MCP identities
- no write permissions on Lokka-style Graph identities
- certificate-only authentication where required
- no leftover grants to the deprecated Microsoft Enterprise MCP endpoint

## Install

```powershell
Install-MtPack darrenjrobinson/maester-pack-openclaw/packs/mcp
```

If the release is younger than Maester's 72-hour cooldown window, add `-IncludeRecent`.

## Run

This pack needs a read-only scanning identity and pack settings listing the client apps, resource apps and Azure subscriptions to inspect.

In the full project, OpenClaw supplies those settings, stages the certificate into a sandbox, runs the pack, then deletes the sandbox.

## Why it exists

MCP servers are identities with privileges, not just plumbing. This pack checks whether those identities are over-scoped, weakly authenticated or insufficiently protected.
