# Evidence: OpenClaw is doing the work

Challenge rule: OpenClaw must perform a meaningful part of the project (tools, state or context, coordinating steps, executing a workflow). Each claim below points at a file in this repo. A day is not finished until its entry is filled in.

## Claim to proof map

| Claim | Proof | Status |
|---|---|---|
| Tools: skills call `pwsh`/Maester | `evidence/day*/` transcripts and video | Pending (Day 2+) |
| Packs are valid and low risk | `Test-MtPack` output, CI run | Done for scaffolds (D1) |
| State: each run is compared with the previous | stored result files and `maester-diff` output | Pending (Day 4) |
| Coordination: run, diff, triage in one chain | automation run record | Pending (Day 5) |
| Workflow: scheduled run without a human | `openclaw cron runs` output | Pending (Day 5) |
| OpenShell enforces read-only tenant access | policy file and denied-write capture | Pending (Day 2/5) |
| OpenShell installed and running | `evidence/day1/` | Done 2026-12-17 |

## Daily log

### Day 1: Thu 17 Dec
- OpenShell v0.1.12 installed with no root (CLI, gateway, Docker driver, prover) as a systemd user service with mTLS. Setup notes: `docs/openshell-setup.md`.
- Proof: `evidence/day1/01` to `05` (versions, unit, failure then success in the journal, status, a real sandbox run).
- Decisions: v0.1.12 not v0.1.13 (no Docker driver artifact in 0.1.13). OpenClaw config untouched; the pack gets its own agent.
- Demo certificate generated on agenthost (self-signed, RSA 2048, 90 days). The private key stays in a 700 directory outside the workspace and repo; only public details are recorded (`evidence/day1/06-demo-cert-public-details.txt`). The public certificate was sent to the repo owner to upload to a read-only app registration.
- GitHub repo created (private for now, made public at submission). First push succeeded once the owner added the repo to the token scope.
- Maester 3.0.0 (stable, pinned) and Microsoft.Graph.Authentication 2.42.0 installed in user scope on agenthost (`evidence/day1/07-install-maester.txt`).
- `New-MtTest` scaffolded `custom/Test.OPENCLAW.1001.ps1/.md` and `Get-MtTest` reports `IsValid: True` (`evidence/day1/08-scaffold-test-1001.txt`). This is only the scaffold: the test logic is not written and nothing has run against a tenant yet.
- Re-scoped on Doc's instruction. Repo renamed `maester-pack-openclaw` (Maester pack naming convention). The earlier non-pack scaffold was removed. Two real packs were scaffolded with `New-MtPack`: `packs/config` (`OCCFG`) and `packs/mcp` (`OCMCP`). `Test-MtPack` reports both `IsValid: True`, `Risk: Low` (`evidence/day1/09-*.txt`). No test logic is written yet.
- App registration created by the repo owner in the demo tenant with the demo certificate uploaded (1 certificate, 0 client secrets). First app-only connection with certificate auth succeeded (`AuthType: AppOnly`, `Credential: ClientCertificate`), but the app held 0 granted permissions, so all Graph reads returned 403 (`evidence/day1/10-first-graph-connect.txt`). That is the correct failure for an app with no permissions yet, and it proves authentication works independently of authorisation. Script: `openclaw/scripts/connect-demo.ps1` (reads IDs from a private environment file, prints none).
- After the owner granted the 35 read-only Graph application permissions (admin consent), the same check reports 35 granted roles, all `.Read.`, and live reads succeed: applications, service principals and Conditional Access policies (`evidence/day1/11-graph-connect-with-permissions.txt`). No write permission is held.
- Not yet shown on video: the OpenClaw side. OpenShell is running, but OpenClaw is not using it until the plugin is configured (Day 2).

## Rules we follow

1. Capture at the time, with `evidence/scripts/capture.sh <day> <label> -- <command>`. Do not reconstruct later.
2. No secrets: no keys, tokens, certificates or tenant IDs. Run the scan before every commit: `grep -rniE 'bearer |PRIVATE KEY|secret|token|password' evidence`.
3. Commits are authored as the repo owner, with no extra trailers.
4. The session transcript is curated before it is uploaded to DEV.
