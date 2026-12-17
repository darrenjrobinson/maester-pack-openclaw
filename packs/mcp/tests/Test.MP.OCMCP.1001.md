An MCP client that signs a person in should be a **public client**: it holds no secret, it registers its redirect under *Mobile and desktop*, and it asks only for delegated permissions, so everything it does is limited by the signed-in user. An app with application permissions or a client secret can act with no user at all, which is not what a sign-in client is for.

#### Remediation action

1. Remove application permissions from the client app; keep delegated ones.
2. Delete client secrets and certificates, and move any redirect URI from *Web* to *Mobile and desktop applications*.
3. Use only loopback (`http://127.0.0.1`) or `https` redirect URIs.

#### Related links

- [Register and configure an MCP client](https://github.com/microsoft/EnterpriseMCP#register-and-configure-an-mcp-client)

<!--- Results --->
%TestResult%
