Some MCP servers expose tools that change what the agent is allowed to do: Lokka can create apps, grant permissions, update credentials and switch off its own guardrails, and the Microsoft MCP Server for IT Admins has `request_access` and write tools. A tool filter that lists only the tools the agent needs keeps these out of reach. Note that the general API tool (`Lokka-Microsoft`) can still send writes; the identity's permissions and the sandbox policy are what stop them.

#### Remediation action

1. Give each server a `toolFilter.include` list with only the tools the agent needs.
2. Never include the tools named in the result.

#### Related links

- [OpenClaw MCP tool filters](https://docs.openclaw.ai/tools/mcp)

<!--- Results --->
%TestResult%
