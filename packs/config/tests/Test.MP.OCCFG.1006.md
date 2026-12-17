OpenClaw ships its own audit for common foot-guns. This test turns its critical findings into a Maester result, so they appear in the same report, with the same history and drift, as the identity checks.

#### Remediation action

1. Run `openclaw security audit` and read each critical finding.
2. Fix the cause in the configuration. The audit's `--fix` option applies only safe fixes; this pack never runs it.

#### Related links

- [OpenClaw security audit](https://docs.openclaw.ai/gateway/security)

<!--- Results --->
%TestResult%
