An MCP server that a person signs in to should be covered by Conditional Access, so a stolen password alone is not enough. A policy counts only if it is **enabled** (a report-only policy protects nothing), applies to all users, targets the app directly or through *All resources* without excluding it, and requires MFA, a compliant or joined device, or an authentication strength.

#### Remediation action

1. In Conditional Access, create a policy for the app that requires multifactor authentication.
2. Set it to **On**, not report-only, and exclude only your emergency access accounts.

#### Related links

- [Conditional Access policies](https://learn.microsoft.com/entra/identity/conditional-access/overview)

<!--- Results --->
%TestResult%
