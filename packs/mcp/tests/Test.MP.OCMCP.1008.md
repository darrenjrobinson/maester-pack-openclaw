Lokka and similar Graph MCP servers act with the permissions of the app they sign in as. A write permission, such as `Mail.ReadWrite` or `Directory.ReadWrite.All`, means a model that is manipulated, or simply wrong, can change the tenant. Both the permissions *declared* on the app registration and those *granted* to its service principal are checked.

#### Remediation action

1. Remove every `ReadWrite`, `Write`, `Send`, `Manage` and `FullControl` permission from the app.
2. Grant only the read permissions the agent needs, and revoke the admin consent for any you removed.

#### Related links

- [Microsoft Graph permissions reference](https://learn.microsoft.com/graph/permissions-reference)

<!--- Results --->
%TestResult%
