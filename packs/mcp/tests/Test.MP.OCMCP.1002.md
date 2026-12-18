The Microsoft MCP Server for IT Admins calls Graph with the permissions consented to the client app, as the signed-in user. A client with `ReadWrite`, `Send`, `Manage` or `FullControl` scopes, or with directory impersonation (`Directory.AccessAsUser.All`), lets an agent change the tenant whenever its user is an administrator. Both the scopes declared on the app and those granted tenant-wide are checked, on every resource, not only Microsoft Graph (for example `user_impersonation` on Azure Resource Manager). Read-only is an allow-list: `openid`, `profile`, `email`, `offline_access`, `MCP.Server.Access` and `.Read` / `.ReadBasic` scopes. A Microsoft Graph scope that is neither on the allow-list nor a recognised write scope gives **Investigate**, not a pass. An unrecognised scope on another resource is treated as the MCP server's own scope, which this test allows.

#### Remediation action

1. Replace write scopes with their `Read` equivalents where the scenario allows.
2. Remove `Directory.AccessAsUser.All`, `User.Invite.All`, `User.EnableDisableAccount.All` and any `user_impersonation` scope on Azure Resource Manager.
3. Revoke the admin consent for any scope you remove.

#### Related links

- [Microsoft Graph permissions reference](https://learn.microsoft.com/graph/permissions-reference)

<!--- Results --->
%TestResult%
