# Pack agent setup (OpenClaw side)

The pack agent audits with two Maester packs. Its only tools are a read-only Lokka and the audit tool. On the Anthropic CLI runtime the agent process is not itself inside OpenShell, so every privileged step runs in an OpenShell sandbox that the tool creates.

```bash
# 1. The audit tool, as an MCP server owned by the Gateway (no probe while the Gateway runs)
openclaw mcp add maester --no-probe --command python3 --arg -I \
  --arg "$PWD/openclaw/skills/maester-run/mcp/maester_mcp.py" \
  --connect-timeout 20 --timeout 900 --include 'run_audit,last_results'

# 2. The agent: own workspace, Sonnet 5.5 on the Anthropic CLI
openclaw agents add maesterpack --non-interactive --workspace ~/.openclaw/workspace-maesterpack --model anthropic/claude-sonnet-5-5
cp openclaw/agent/AGENTS.md ~/.openclaw/workspace-maesterpack/AGENTS.md

# 3. Confine it: two tool families only, files inside its workspace only
openclaw config set agents.entries.maesterpack.tools.allow '["maester__*","lokka__*","session_status"]' --strict-json
openclaw config set agents.entries.maesterpack.tools.fs.workspaceOnly true --strict-json
openclaw config set agents.entries.maesterpack.tools.sandbox.tools.alsoAllow '["lokka__*","maester__*"]' --strict-json

# 4. Keep every other agent away from these tools
openclaw config set agents.entries.<other>.tools.deny '["lokka__*","maester__*"]' --strict-json
```

Credentials, tenant IDs and the Azure subscription are read from a private env file by the tool (`MAESTER_ENV_FILE`), never from the agent. The agent cannot see them and the tool never prints them.

## Scheduled runs: the pack agent, every morning

Two OpenClaw automations make the pack agent run the audit on its own and report only what changed. Each runs in its own session, may call only the two audit tools, and announces its reply to the owner.

```bash
openclaw automations add --name "Maester daily audit (synthetic, publishable)" --agent maesterpack \
  --session-key agent:maesterpack:scheduled-synthetic --cron "0 7 * * *" --tz Australia/Sydney --exact --no-idle-only \
  --model openai/gpt-5.4 --tools "maester__run_audit,maester__last_results,session_status" --timeout-seconds 900 \
  --announce --delivery-target owner --best-effort-deliver \
  --message "Scheduled audit: run maester__run_audit with pack both, config mixed, identities demo. Report only what changed since the previous run, following your scheduled-run rules."

openclaw automations add --name "Maester daily audit (live, private)" --agent maesterpack \
  --session-key agent:maesterpack:scheduled-live --cron "5 7 * * *" --tz Australia/Sydney --exact --no-idle-only \
  --model openai/gpt-5.4 --tools "maester__run_audit,maester__last_results,session_status" --timeout-seconds 900 \
  --announce --delivery-target owner --best-effort-deliver \
  --message "Scheduled audit: run maester__run_audit with pack both, config live, identities demo. Report only what changed since the previous run, following your scheduled-run rules. These findings are private."

openclaw automations run <job-id>      # trigger one now
openclaw automations runs <job-id>     # the run record: status, model, duration, delivery, the agent's message
```

**Why the scheduled jobs use `openai/gpt-5.4`.** The pack agent has an OpenShell sandbox. OpenClaw refuses to run a sandboxed agent's automation on the `claude-cli` runtime, because that runtime executes on the host and cannot honour the sandbox (the first trigger failed with exactly that error; see `evidence/day4/06-*`). With an API-backed model OpenClaw accepts the job: `openclaw sandbox explain` shows the scheduled session as `runtime: sandboxed`, `backend: openshell` (`evidence/day4/08-*`). Be precise about what that means: the agent has no exec or file tool, only the two audit tools, which are MCP calls served on the Gateway host. So nothing the agent does executes inside that session sandbox; the work it triggers runs in the per-run OpenShell sandboxes the audit tool creates. The value of the check is that OpenClaw will not run a sandboxed agent's unattended turn on a runtime that ignores the sandbox. Interactive chat turns stay on Sonnet 5.5, confined by the tool allow-list. The synthetic job's records can be published; the live job's findings stay private.

The agent's scheduled-run rules are in `openclaw/agent/AGENTS.md`: run with the given parameters, report only new failures (with the fix steps the tool returns from each test's guidance) and fixed tests, and reply in one line when nothing changed.

## Microsoft MCP Server for IT Admins (formerly for Enterprise) in the pack agent

Microsoft's hosted server (`https://mcp.svc.cloud.microsoft/admin`) acts as the signed-in administrator. It runs at Microsoft, so it cannot be put in a sandbox; the controls are the client app, the tool filter and the user's roles.

**Why mcporter.** Microsoft documents two ways in: a client that supports a Client ID Metadata Document (CIMD), or a pre-registered client ID ("works with any MCP client that supports OAuth with CIMD or a preregistered client ID", Microsoft Learn, *Get started with Microsoft MCP Server for IT Admins*, checked 20 Dec 2026). We used the pre-registered public client, the route Microsoft documents for clients without CIMD. OpenClaw's MCP OAuth has a client-metadata URL option but no field for a pre-registered client ID, so mcporter signs in and OpenClaw talks to it as a local stdio MCP server. A CIMD route through OpenClaw's `--oauth-client-metadata-url` may now be possible; it is untested here.

```bash
# 1. Private mcporter config (outside the repo; mode 600). <client-app-id> is your public client app
#    ("Microsoft MCP Client"), with http://127.0.0.1:3434/callback under Mobile and desktop applications.
cat > ~/.openclaw/secrets/maester-pack/mcporter-msadmin.json <<'EOF'
{ "mcpServers": { "msadmin": {
    "baseUrl": "https://mcp.svc.cloud.microsoft/admin", "auth": "oauth",
    "oauthClientId": "<client-app-id>", "oauthRedirectUrl": "http://127.0.0.1:3434/callback",
    "lifecycle": "keep-alive" } } }
EOF

# 2. Sign in once (delegated, as an administrator). On a headless host, open the printed URL elsewhere and
#    send the final http://127.0.0.1:3434/callback?code=... address to the listener with curl.
mcporter --config ~/.openclaw/secrets/maester-pack/mcporter-msadmin.json --oauth-timeout 3600000 auth msadmin --no-browser

# 3. Register the bridge with READ tools only: request_access and the post/patch/put/delete tools are never exposed.
openclaw mcp add msadmin --no-probe --command "$(command -v mcporter)" \
  --arg --config --arg ~/.openclaw/secrets/maester-pack/mcporter-msadmin.json --arg serve --arg --servers --arg msadmin --arg --stdio \
  --connect-timeout 30 --timeout 120 \
  --include 'msadmin__microsoft_graph_suggest_queries,msadmin__microsoft_graph_get,msadmin__microsoft_graph_list_properties'

# 4. Only the pack agent may use it
openclaw config set agents.entries.maesterpack.tools.allow '["maester__*","lokka__*","msadmin__*","session_status"]' --strict-json
openclaw config set agents.entries.<other>.tools.deny '["lokka__*","maester__*","msadmin__*"]' --strict-json
```

Proof: the pack agent lists exactly the three read tools and answers a user count with a read-only `GET /v1.0/users/$count` (`evidence/day5/01-*`). The token cache holds a refresh token, so the sign-in renews itself.

**Gotchas.** mcporter keeps a per-user daemon for keep-alive servers. If that daemon is first started from a shell that has `HTTP(S)_PROXY` set, the bridge inherits the proxy and fails with `Proxy response (407)`; stop it (`mcporter daemon stop`) and let the Gateway start it. The config pack sees through the bridge: `maester-collect.py` records each bridged server's name and URL (never its client ID or tokens), OCCFG 1013 checks the bridge's tool filter (tool names with and without the `<server>__` prefix), and OCCFG 1014 checks the bridged URL; if a snapshot does not record it, 1014 returns Investigate. The optional setting `OpenClaw.MicrosoftMcpBridges` names bridged servers for snapshots without URLs.

## Why the agent is confined this way

On the Anthropic CLI runtime the agent process is not itself inside OpenShell. Exec is not routed into one, host files were readable before `workspaceOnly` was set, and skills are advertised at sandbox paths the agent cannot open. Confinement therefore comes from the tool allow-list and workspace-only file access, plus the OpenShell sandboxes the tool creates for each pack or hostile-fixture run. The instructions live in `AGENTS.md` for the same reason: the agent cannot read a skill file from a sandbox path.
