A token, password or API key written straight into the configuration file is readable by anything that can read that file, ends up in backups, and is easy to paste into a chat by mistake. OpenClaw accepts references (an environment variable or a secret provider) in the same places.

#### Remediation action

1. Move each listed value into an environment variable or secret provider.
2. Replace the inline value with a reference, then rotate the secret, because it has been in a file.

#### Related links

- [OpenClaw security audit](https://docs.openclaw.ai/gateway/security)

<!--- Results --->
%TestResult%
