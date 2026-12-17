OpenClaw names settings that deliberately weaken a safety check with a `dangerously` prefix, such as `dangerouslyAllowExternalBindSources` or `dangerouslyAllowHostHeaderOriginFallback`. They exist for specific workarounds and are easy to leave on.

#### Remediation action

1. For each flag listed, confirm the workaround it was added for is still needed.
2. If it is not, set it to `false` or remove it.
3. If it is, record why, and use a narrower alternative where one exists.

#### Related links

- [OpenClaw configuration reference](https://docs.openclaw.ai/gateway/configuration-reference)

<!--- Results --->
%TestResult%
