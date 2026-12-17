A messaging channel set to `open`, or an allow-list containing `*`, lets anyone who can message the bot start an agent turn. If that agent can run commands or read files, the channel is a remote control for the host.

#### Remediation action

1. Set `dmPolicy` to `pairing` or `allowlist`, and `groupPolicy` to `allowlist`.
2. Remove `*` from every `allowFrom` list and name the people or chats you trust.

#### Related links

- [OpenClaw security audit](https://docs.openclaw.ai/gateway/security)

<!--- Results --->
%TestResult%
