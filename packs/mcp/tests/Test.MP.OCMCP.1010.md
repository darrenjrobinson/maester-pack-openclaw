Microsoft MCP Server for Enterprise was replaced by Microsoft MCP Server for IT Admins, which does not use its `MCP.*` scopes. Microsoft's migration guide tells administrators to delete the delegated grants that give client apps those scopes once every client has moved. Leftover grants are permissions nobody is using and nobody is reviewing.

#### Remediation action

1. Confirm every client now uses `https://mcp.svc.cloud.microsoft/admin`.
2. Run Microsoft's clean-up script from the migration guide for each client app ID, which removes only the grants to the deprecated server.

#### Related links

- [Migrate from Microsoft MCP Server for Enterprise](https://github.com/microsoft/EnterpriseMCP#migrate-from-microsoft-mcp-server-for-enterprise)

<!--- Results --->
%TestResult%
