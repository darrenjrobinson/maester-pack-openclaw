An MCP server protected by Entra is an API with its own app registration. If it accepts other tenants, or does not require users to be assigned, then anyone who can sign in to the tenant can ask it for a token.

#### Remediation action

1. Set the supported account types to *this organizational directory only*.
2. Define an identifier URI and the scopes the API offers.
3. In **Enterprise applications**, set **Assignment required?** to **Yes** and assign the intended users or groups.

#### Related links

- [Restrict your Microsoft Entra app to a set of users](https://learn.microsoft.com/entra/identity-platform/howto-restrict-your-app-to-a-set-of-users)

<!--- Results --->
%TestResult%
