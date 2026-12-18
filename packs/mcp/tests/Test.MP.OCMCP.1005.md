The Azure MCP server's `--read-only` option is enforced by the client. If the credential behind it holds Owner or Contributor, that flag is the only thing standing between an agent and your subscription. This test reads every role assignment that applies to the subscription, including those inherited from a management group or the root scope, and those the identity receives through group membership (transitive). Each role is judged by its definition: if any action or data action is not a read, the role can change resources, so custom roles are caught as well as Owner, Contributor and the access-administrator roles.

- **Fail:** a role that can change resources at subscription scope or above.
- **Investigate:** such a role only on a resource group or resource, a role definition that cannot be read, or group memberships that cannot be read.
- **Pass:** neither, and the assignments were actually read.

#### Remediation action

1. Replace the role with **Reader** for the identity.
2. If it needs data-plane access, grant a narrow role at the resource level instead of the subscription.

#### Related links

- [Azure built-in roles](https://learn.microsoft.com/azure/role-based-access-control/built-in-roles)

<!--- Results --->
%TestResult%
