A server started with `npx -y package@latest` runs whatever was published most recently, with the credentials you gave it. For servers that reach a tenant or a subscription, that is a supply-chain risk.

#### Remediation action

1. Pin an exact version in the package spec, such as `@azure/mcp@4.0.0`.
2. Review release notes before changing the pin.

#### Related links

- [npm: package spec versions](https://docs.npmjs.com/cli/v10/using-npm/package-spec)

<!--- Results --->
%TestResult%
