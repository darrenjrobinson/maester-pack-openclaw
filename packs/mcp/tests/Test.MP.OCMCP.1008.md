Lokka and similar Graph MCP servers act with the permissions of the app they sign in as. A write permission, such as `Mail.ReadWrite` or `Directory.ReadWrite.All`, means a model that is manipulated, or simply wrong, can change the tenant. Both the permissions *declared* on the app registration and those *granted* to its service principal are checked, on every resource the app reaches, not only Microsoft Graph (an Exchange `full_access_as_app` role or an Azure `user_impersonation` scope counts). Read-only is an allow-list (`.Read` / `.ReadBasic` names, `openid`, `profile`, `email`, `offline_access`). Recognised write permissions fail the test, including names outside the `ReadWrite` pattern such as `Directory.AccessAsUser.All`, `User.Invite.All` and `User.EnableDisableAccount.All`. Anything the test cannot classify, including a permission ID it cannot resolve, gives **Investigate**, never a pass.

#### Remediation action

1. Remove every write permission from the app: `ReadWrite`, `Write`, `Send`, `Manage`, `FullControl`, `Create`, `Delete`, `Invite` and `AccessAsUser` names, and any permission on another resource that allows changes.
2. Grant only the read permissions the agent needs, and revoke the admin consent for any you removed.

#### Related links

- [Microsoft Graph permissions reference](https://learn.microsoft.com/graph/permissions-reference)

<!--- Results --->
%TestResult%
