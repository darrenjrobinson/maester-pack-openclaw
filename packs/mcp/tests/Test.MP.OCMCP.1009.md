A client secret is a password that lives in a file, a config or a chat. A certificate's private key can stay on one machine, and here it stays inside a sandbox. This test fails an app with any client secret, with no certificate, with an expired certificate, or with a certificate valid for longer than the configured maximum (366 days by default).

#### Remediation action

1. Add a certificate to the app and move Lokka to `USE_CERTIFICATE`.
2. Delete the client secret.
3. Keep certificates short-lived and rotate before they expire.

#### Related links

- [Microsoft Entra: certificate credentials](https://learn.microsoft.com/entra/identity-platform/certificate-credentials)

<!--- Results --->
%TestResult%
