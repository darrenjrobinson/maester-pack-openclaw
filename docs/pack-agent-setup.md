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

## Why the agent is confined this way

On the Anthropic CLI runtime the agent process is not itself inside OpenShell. Exec is not routed into one, host files were readable before `workspaceOnly` was set, and skills are advertised at sandbox paths the agent cannot open. Confinement therefore comes from the tool allow-list and workspace-only file access, plus the OpenShell sandboxes the tool creates for each pack or hostile-fixture run. The instructions live in `AGENTS.md` for the same reason: the agent cannot read a skill file from a sandbox path.
