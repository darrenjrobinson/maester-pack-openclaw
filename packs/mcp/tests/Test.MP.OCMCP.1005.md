The Azure MCP server's `--read-only` option is enforced by the client. If the credential behind it holds Owner or Contributor, that flag is the only thing standing between an agent and your subscription. This test reads the role assignments of the identities you list and fails any that hold Owner, Contributor, User Access Administrator or Role Based Access Control Administrator at subscription scope.

#### Remediation action

1. Replace the role with **Reader** for the identity.
2. If it needs data-plane access, grant a narrow role at the resource level instead of the subscription.

#### Related links

- [Azure built-in roles](https://learn.microsoft.com/azure/role-based-access-control/built-in-roles)

<!--- Results --->
%TestResult%
