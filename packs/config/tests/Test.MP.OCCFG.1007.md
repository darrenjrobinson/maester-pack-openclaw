The Azure MCP server can create and change Azure resources. Its `--read-only` option stops that at the client. It is not a substitute for a least-privilege credential (see `MP.OCMCP.1005`), but without it the credential is the only guard.

#### Remediation action

1. Add `--read-only` to the server's arguments in `mcp.servers`.
2. Give the identity it runs as only the Reader role.

#### Related links

- [Azure MCP Server](https://learn.microsoft.com/azure/developer/azure-mcp-server/)

<!--- Results --->
%TestResult%
