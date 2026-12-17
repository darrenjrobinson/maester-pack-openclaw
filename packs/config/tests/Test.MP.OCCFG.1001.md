The OpenClaw gateway is the front door to every agent, tool and channel. If it accepts unauthenticated requests, or is published to the public internet, anyone who can reach it can act as the operator.

#### Remediation action

1. Set `gateway.auth.mode` to `token`, `password` or `trusted-proxy`, and keep the token in a secret reference.
2. Do not use Tailscale Funnel for the gateway; use Tailscale Serve or keep it on loopback.
3. Check `gateway.bind`: `loopback` is the safest value.

#### Related links

- [OpenClaw security audit](https://docs.openclaw.ai/gateway/security)

<!--- Results --->
%TestResult%
