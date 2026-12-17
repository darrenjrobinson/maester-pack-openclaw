The Microsoft MCP Server for IT Admins calls Graph with the permissions consented to the client app, as the signed-in user. A client with `ReadWrite`, `Send`, `Manage` or `FullControl` scopes, or with directory impersonation (`Directory.AccessAsUser.All`), lets an agent change the tenant whenever its user is an administrator. Both the scopes declared on the app and those granted tenant-wide are checked.

#### Remediation action

1. Replace write scopes with their `Read` equivalents where the scenario allows.
2. Remove `Directory.AccessAsUser.All`.
3. Revoke the admin consent for any scope you remove.

#### Related links

- [Microsoft Graph permissions reference](https://learn.microsoft.com/graph/permissions-reference)

<!--- Results --->
%TestResult%
