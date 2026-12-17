Lokka can sign in with a client secret, a certificate, an interactive user session, or a token handed to it by the model. A client secret in the OpenClaw configuration is a long-lived credential in a text file, and a model-supplied token lets the agent choose its own identity. Lokka 2.x also sends an anonymous startup event unless telemetry is disabled.

#### Remediation action

1. Use `USE_CERTIFICATE=true` with a certificate kept outside the config, or `USE_INTERACTIVE=true`.
2. Remove `CLIENT_SECRET`, `ACCESS_TOKEN` and `USE_CLIENT_TOKEN`.
3. Set `LOKKA_DISABLE_TELEMETRY=true`.

#### Related links

- [Lokka](https://github.com/merill/lokka)

<!--- Results --->
%TestResult%
