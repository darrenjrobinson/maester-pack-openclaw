A directory role (even a read-only one such as Global Reader) is power that does not show up in an app's API permissions. An identity behind an MCP server should have none unless there is a written reason.

#### Remediation action

1. In **Roles and administrators**, remove the role assignment from the service principal.
2. If it genuinely needs a role, use the least privileged one and record why.

#### Related links

- [Roles in Microsoft Entra ID](https://learn.microsoft.com/entra/identity/role-based-access-control/permissions-reference)

<!--- Results --->
%TestResult%
