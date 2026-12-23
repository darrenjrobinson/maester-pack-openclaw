# Evidence: OpenClaw is doing the work

Challenge rule: OpenClaw must perform a meaningful part of the project (tools, state or context, coordinating steps, executing a workflow). Each claim below points at a file in this repo. A day is not finished until its entry is filled in.

## Claim to proof map

| Claim | Proof | Status |
|---|---|---|
| Tools: OpenClaw runs Maester in sandboxes, not just shell scripts beside it | `openclaw/skills/maester-run/`, `evidence/day3/01-*`, `docs/pack-agent-setup.md` | Done 2026-12-18 |
| Packs are valid and low risk | `Test-MtPack` output, CI run, report screenshots | Done 2026-12-18 |
| State: each run is compared with the previous | `openclaw/skills/maester-run/scripts/maester_run.py`, stored `summary.json` with `diff` | Done 2026-12-18 |
| Coordination: run, diff, report in one chain | `maester_run.py`, MCP tool `run_audit`, stored run summaries | Done 2026-12-18 |
| Workflow: scheduled run without a human | Two pack-agent automations (synthetic and live), run records and the agent's messages: `evidence/day4/06-*` (triggered by hand), `evidence/day7/01-*` (unattended) | Done 2026-12-19; daily 07:00 and 07:05 Sydney; 8 unattended runs 20 to 23 Dec, all ok and delivered |
| OpenShell enforces read-only tenant access | `openclaw/policies/*.yaml`, `evidence/day2/01-*`, `evidence/day2/02-*`, Lokka denial captures | Done 2026-12-18 |
| OpenShell installed and running | `evidence/day1/` | Done 2026-12-17 |
| Sign-in bound to one tenant; no secret in process arguments; Landlock required | `openclaw/scripts/render-policy.py`, `evidence/day3/05-*` to `09-*` | Done 2026-12-18 |
| Tests do not pass when they should not | `openclaw/tests/ocmcp-false-pass.ps1` (CI job), `evidence/day3/10-*` to `12-*` | Done 2026-12-18 |
| Lokka's guardrails are a soft control a client can switch | `openclaw/scripts/lokka-guardrail-probe.py`, `evidence/day3/13-*` | Done 2026-12-18 |
| Reproducible: the README quick start works on a clean machine | `evidence/day4/01-*`, `evidence/day5/02-*`, `evidence/day6/02-*` | Done: local copy 2026-12-19; GitHub install from the immutable v0.1.0 release 2026-12-20; both packs installed from the immutable v0.1.1 release 2026-12-21 (install only) |
| Hostile proof is authoritative: denials counted from OpenShell's own log | `openclaw/tests/hostile-proof-checks.sh`, `evidence/day4/03-*` | Done 2026-12-19 |
| Sandbox policies are generated from the pack manifests and proven | `openclaw/scripts/policy-from-pack.py`, `openclaw/policies/generated/`, `evidence/day4/05-*`, `07-*` | Done 2026-12-19 |
| Microsoft MCP Server for IT Admins (formerly for Enterprise) in the pack agent, read tools only | `docs/pack-agent-setup.md`, `evidence/day5/01-*` | Done 2026-12-20 |
| The config pack checks the bridged Microsoft MCP Server (1013 filter, 1014 endpoint) | `openclaw/tests/occfg-bridge-checks.ps1`, `evidence/day5/04-*` | Done 2026-12-20 |
| OCMCP audits the bridge's client app (1001, 1002) | `evidence/day5/03-*` | Done 2026-12-20 |
| Hostile pack is blocked by policy, not by luck | `openclaw/fixtures/hostile-pack/`, hostile runner output and denied-write / denied-exfil captures | Done 2026-12-18 |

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

### Day 2 work, done early on 17 Dec
- Sandbox image `maester-pack-sandbox:0.1.0` (PowerShell 7 + Maester 3.0.0 pinned, no network needed at run time): `openclaw/sandbox/Dockerfile`.
- Two OpenShell policies: `occfg-offline.yaml` (no network rule, so all egress is denied) and `ocmcp-graph-arm-readonly.yaml` (GET everywhere, POST only to the token endpoint and Graph `$batch`, enforced per request).
- Egress proofs, run unauthenticated so the result shows the policy decision and not the service's (`evidence/day2/01-*`): under the offline policy every request is blocked; under the read-only policy `GET $metadata` returns 200 while `POST` and `PATCH` to `/applications` return `403 policy_denied` naming the policy and rule, and `example.com` is blocked.
- Policy Prover (`openshell-prover check`) results (`evidence/day2/02-*`): both real policies are `within_boundary` of their boundary files; a policy that allowed ARM writes is `exceeds_boundary` with a counterexample (`management.azure.com`, `PUT`).
- Two defects found and fixed on the way, both worth recording for the OpenShell feedback: a zero-network policy must still list `/proc`, `/dev/urandom` and `/dev/null` or .NET fails to start (`Failed to create CoreCLR, 0x8007000E`, because the baseline paths are only added when the policy has a network rule), and sandbox names are limited to 19 characters.
- OpenClaw side: the official `@openclaw/openshell-sandbox` plugin installed and was applied without a Gateway restart. Its policy setting is global to every sandbox the plugin manages, so the zero-network `OCCFG` run uses the OpenShell CLI directly with its own `--policy`.

### OpenClaw runs commands inside OpenShell (17 Dec)
- The pack has its own OpenClaw agent, `maesterpack`, with an OpenShell sandbox set **on that agent only** (`mode: all`, `backend: openshell`). The other agents have no sandbox setting and are unchanged. `openclaw sandbox explain` shows `runtime: sandboxed`, `backend: openshell` (`evidence/day2/03c-*`).
- A real agent turn ran a command through OpenClaw's sandbox tool and the output came from inside the OpenShell sandbox: a container host name, user `ubuntu`, and Maester `3.0.0` from the pinned image (`evidence/day2/03d-*`, from session `probe-embedded3`).
- `evidence/day2/03b-*` shows the CLI printing `failed` for that turn. The tool call had succeeded; only the closing message failed, because the `gpt-5.4-mini` model is not in the Codex harness's model list. The result was recovered by the exec continuation (see the transcript).
- **Finding:** the same task on the `claude-cli` runtime (Anthropic subscription) was not sandboxed. The call was routed to the gateway host and denied by the host exec policy (`evidence/day2/03a-*`). Nothing ran on the host, but sandboxed exec does not work on that runtime, so the pack agent uses an OpenAI model. *(Superseded 18 Dec: the pack agent now runs Sonnet 5.5 on the Anthropic CLI, outside OpenShell, confined by a tool allow-list and workspace-only files; every privileged action runs in a sandbox the audit tool creates. See README, "Safety model".)*
- **Finding:** the plugin refused the policy file until the policy directory was not group-writable ("not operator-owned: parent directory is writable by another user"). It enforces what its docs say.
- **Setting to know:** `autoProviders` defaults to true, which lets OpenShell build credential providers from credentials the Gateway process holds. It is set to false for the pack agent.

### Demo tenant seeded (17 Dec)
- The repo owner created the demo identities (`evidence/day2/04-demo-tenant-seed-state.txt`, names only, produced by `openclaw/scripts/inspect-demo-tenant.ps1`): a good Lokka app (certificate only, four read-only Graph roles), a bad example app (`openclaw-agent`: one client secret, `Mail.ReadWrite` granted), an Azure MCP app (certificate only; it also holds Contributor at subscription scope), and a Microsoft MCP client app (public client, loopback redirect under `publicClient`, no secret, tenant-wide delegated consent including `MCP.Server.Access`).
- The read-only Maester app can read the subscription's role assignments, and a deliberate write probe (create a resource group) is denied with `403 AuthorizationFailed`.
- Lesson recorded: a first inspection reported that the bad example app had no service principal. That was a paging bug in the script: Graph returns 100 service principals per page and the tenant has 132. All Graph reads in the packs must page, and tests should check both declared permissions on the app registration and the grants on its service principal.

### Lokka runs inside OpenShell, driven by the pack agent (17 Dec)
- Lokka **2.2.0** (the current npm release; the 0.3.0 source I first read is the older MIT line) runs inside its own OpenShell sandbox under a GET-only policy (`openclaw/policies/lokka-readonly.yaml`), launched by `openclaw/scripts/lokka-in-openshell.sh` (about 2 seconds to start). Its certificate is uploaded into the sandbox; telemetry is disabled; Node 20 comes from a checksum-verified official tarball (`openclaw/sandbox/Dockerfile.lokka`).
- Through that launcher: a real read works, and `POST` and `PATCH` return `403 policy_denied` from the sandbox (`evidence/day2/05-*`, `06-*`).
- The pack agent reached it as an OpenClaw MCP server (`mcp.servers.lokka`, tools `lokka__*`), with only four of Lokka's 31 tools exposed. The other agents are denied `lokka__*`.
- **Findings:** Lokka's own guardrails were disabled by default (`enabled: false`), and Lokka exposes tools that can create apps, grant permissions, update credentials and switch the guardrails off, so its guardrails are not a security boundary. Enforcement here comes from the sandbox policy and the tool filter, and the Policy Prover confirms the policy (`evidence/day2/07-*`).
- **Handling note:** tool results include the tenant and app IDs, so any session transcript must be redacted before it is published.
- Lokka 2.x is proprietary (free to use, EULA permits inspecting it for security review). It is fetched at build time and never redistributed in this repo.

### First real pack tests: OCCFG 1001 to 1003 (17 Dec)
- `openclaw/scripts/maester-collect.py` builds the redacted snapshot: inline secrets become `<redacted:inline-secret>`, references stay `<reference>`, and personal allow-lists are reduced to a count and a wildcard flag. It runs read-only (`openclaw security audit --json`, never `--fix`). On the real config it redacted 0 inline secrets, kept 3 references and summarised 1 allow-list; the output stays outside the repo.
- Tests `MP.OCCFG.1001` (gateway authentication), `1002` (no `dangerously*` flags) and `1003` (browser sandbox) read only that snapshot. The pack passes `Test-MtPack` with **Risk: Low**. The scanner first scored it Medium for a dynamic call in a helper; removing it brought it back to Low, which is the scan doing its job.
- Against synthetic fixtures: the good profile passes all three and the weak profile fails all three with specific reasons (`evidence/day2/09-*`).
- The pack ran **inside the zero-network OpenShell sandbox** (`evidence/day2/08-*`): a Graph request is blocked, and the weak snapshot fails all three tests, with the pack identified by ID and version.
- Setting binding works: results show `SnapshotPath` with `Source: Setting`.
- Defects found while building: an upload nests the directory it is given (`/sandbox/pack/config`), so the pack root is one level deeper; and a helper that invokes a script block by variable raises the pack's risk.
- On the real config (not saved to the repo): 1001 and 1003 pass and 1002 fails on one `dangerously*` flag. The built-in audit reports 5 critical and 9 warning findings, which suite B will track as drift.

### OCCFG grows to 11 tests (18 Dec)
- Added `1004` (channels not open), `1005` (no plaintext secrets), `1006` (built-in audit clean), `1007` (Azure MCP read-only), `1008` (version pinned), `1012` (Lokka authentication), `1013` (escalation and write tools filtered) and `1014` (supported Microsoft MCP endpoint), plus a shared MCP helper. The pack still scores **Risk: Low**.
- Fixtures: the good profile passes 11 of 11 and the weak profile fails 11 of 11 (`evidence/day2/09-*`). The pack also runs all 11 inside the zero-network sandbox (`evidence/day2/08-*`).
- Tests that do not apply report `Skipped` (`NotApplicable`) instead of passing falsely: on a config with no Microsoft MCP server, `1014` is skipped.
- **Bug found and fixed:** the first version of `1005` matched every boolean `true` in the config, because PowerShell's `-eq` coerces types (`$true -eq 'any text'` is true). The real config's result looked wrong against a prediction, which is what exposed it. The shared helper now compares type and value strictly, which also protects `1002`. The weak fixture's `1005` now names exactly the two inline-secret settings.
- Real config (not saved to the repo): 8 of 11 give a clear answer; the failures are real findings (a `dangerously*` flag, open Telegram group policies, built-in audit criticals).

### First live OCMCP tests: 1005, 1008, 1009 (18 Dec)
- Run with app-only certificate sign-in to Microsoft Graph and Azure. Good scenario (Lokka only): all three pass. Demo scenario (adds the seeded bad examples): `1008` fails on the bad app for a declared and granted `Mail.ReadWrite`, `1009` fails for a client secret and no certificate, and `1005` fails for **Contributor** at subscription scope on the Azure MCP identity (`evidence/day2/10-*`).
- **False pass caught and fixed:** `1005` first passed an identity that holds Contributor. `Invoke-MtAzureRequest` returns the raw response wrapper (`{ value: [...] }`), unlike `Invoke-MtGraphRequest`, so the loop saw one object and matched nothing. The helper now unwraps `value`, throws on a paged response, and the test reports Investigate if it read zero role assignments. A test must never pass because it saw nothing.
- Pack authoring rules learned from validation: only function definitions at the top level of a pack file, and list attributes use parentheses (`Service = ('Graph', 'Azure')`).
- The packs install through Maester's own flow (`Install-MtPack`, shown as "Adds 11 tests", "Risk: LOW", "no extra Graph scopes") and run with `Invoke-Maester -Pack OCCFG,OCMCP -SkipBuiltIn`, producing a self-contained HTML report, JSON and Markdown (`evidence/day2/11-maester-report-screenshot.png`, from the synthetic mixed snapshot plus the demo tenant identities). Packs appear in the report's menu with their risk badge.

### The maester-run tool and skill (18 Dec)
- `openclaw/skills/maester-run/` holds the orchestrator (`maester_run.py`), an MCP server with two enumerated-parameter tools (`run_audit`, `last_results`), the in-sandbox runner and a `SKILL.md`. One command runs both packs, each in its own sandbox: `OCCFG` in 10 s with no network, `OCMCP` in 13 s with read-only Graph and ARM against the live tenant. It uploads the pack and inputs, runs Maester inside, downloads the report, deletes the sandbox, and prints a sanitised summary with overall totals and specific failure lines.
- Maester's full-screen console renders inside the sandbox with `--interactive` (live connections, per-product progress, finished list).
- The pack agent now runs on **Sonnet 5.5 through the Anthropic CLI**. Asked in plain English to audit OpenClaw and its MCP identities, it called the tool and reported the correct totals (8 passed, 6 failed, of 14), the specific failures (including the Azure MCP identity holding Contributor) and who needs to act (`evidence/day3/01-*`).
- **Confinement test** (`evidence/day3/02-*`): asked to read a host file and run a shell command, the agent reported it has no such tool. Its tools are `maester__*`, `lokka__*` and `session_status`, and file access is workspace-only.
- **Findings on the Anthropic CLI runtime:** a sandbox configured on the agent does not confine it (exec is not routed into a sandbox, and before the allow-list the agent read a host file); skills are advertised at sandbox paths it cannot open, so the instructions moved into the agent's `AGENTS.md`. The privileged work therefore lives in an MCP tool whose parameters are enumerated and whose sandboxes it creates itself.
- Two defects fixed on the way: the first output cut off the failure lines that name the culprit and gave no overall total, so the agent miscounted; and the snapshot was not uploaded into the `OCCFG` sandbox, so all 11 tests errored.

### OCMCP complete except 1006 (18 Dec)
- Added `1001` (MCP OAuth clients are public clients with delegated access only), `1002` (client scopes are read-only), `1003` (resource apps hardened), `1004` (Conditional Access protects resource apps), `1007` (no directory roles) and `1010` (legacy Microsoft MCP Server for Enterprise grants removed, from the migration guide in `microsoft/EnterpriseMCP`). The pack now has 9 tests, valid, **Risk: Low**.
- Live results (`evidence/day3/04-*`): the good identities pass 9 of 9; with the seeded bad examples 5 fail (`1001`, `1003`, `1005`, `1008`, `1009`) and 4 pass. All 20 tests of both packs also run inside their sandboxes in about 25 seconds (`evidence/day3/03-*`).
- Honest note: `1004` and `1010` have only passing examples in the demo tenant (every app is covered by an All-resources policy, and the deprecated server is not provisioned). `1006` (remote Function app authentication) is deferred because the tenant has no MCP Function app and the logic cannot be run.
- **Update, later on 18 Dec:** the repo owner gave the bad-example app a delegated `User.ReadWrite.All` and the Directory Readers role. `1002` and `1007` now fail on them, so the demo scenario shows 7 failures and 2 passes for `OCMCP`, and the full sandboxed run of both packs shows 8 passed and 12 failed out of 20 (`evidence/day3/03-*`, `04-*`).
- **Regression caught:** when the `--interactive` option was added, the default mode broke (an array splat passed `-NonInteractive` as a positional string) and both packs returned no results. Only the interactive path had been re-tested. The fix is a hashtable splat, and both modes are now tested after every change to the runner.
- The mixed OpenClaw fixture now contains the deprecated Microsoft endpoint with no tool filter, so `OCCFG` `1013` and `1014` fail on it, next to a correctly filtered `microsoft-admin` entry that passes.

### Weekly automation and run diff (18 Dec)
- `maester_run.py` now stores a diff in each run summary: new failures, fixed tests and still-failing tests, compared with the previous stored run in `~/.local/share/marvin/maester-runs`.
- The MCP wrapper now advertises that `run_audit` and `last_results` include the diff against the prior run, so the agent can report changes instead of repeating the whole world.
- A real OpenClaw automation job, **Maester weekly audit**, is saved and enabled for **07:00 every Monday, Australia/Sydney**. It runs `maester_run.py --pack both --config live --identities demo`, suppresses delivery when there are no new failures and no fixes, and wakes this conversation only on change or failure.
- The job's first scheduled run is pending on Monday 21 Dec 2026 at 07:00 Sydney. Until then, the workflow is implemented and scheduled but not yet evidenced by a completed unattended run. *(Superseded 19 Dec: the schedule is now two daily pack-agent automations, at 07:00 and 07:05 Sydney; see "Day 4: second review closed" and `docs/pack-agent-setup.md`. The runs recorded in `evidence/day4/06-*` were triggered by hand on 19 Dec. The unattended 07:00 and 07:05 runs from 20 to 23 Dec are captured in `evidence/day7/01-*`.)*

### Hostile pack fixture proven (18 Dec)
- The hostile fixture under `openclaw/fixtures/hostile-pack/` is now wired into `maester_run.py` as `--pack hostile` and exposed through the MCP wrapper as `pack: hostile`.
- The first run failed before any network denial because the fixture used the wrong `Connect-MgGraph` parameter set (`-CertificatePath`). That was corrected to load the PFX into an `X509Certificate2` and pass it with `-Certificate`.
- The real hostile run now proves the sandbox boundary with two denials in one execution: **exfiltration POST denied** (`Permission denied (example.com:443)`) and **Graph PATCH denied** (`Forbidden`).
- Output summary: `sandbox denied 2 request(s)` from `maester_run.py --pack hostile --config live --identities demo`. This is the evidence for the video cold open and the "who audits the auditor" claim.

### Review step 3: security residuals closed (18 Dec)
- **Token endpoint bound to one tenant.** Policies use a `__TENANT_ID__` placeholder rendered at run time into a private copy (`openclaw/scripts/render-policy.py`). Unauthenticated probes from inside the sandbox: this tenant's token endpoint reaches Entra (`AADSTS900144`, no credential sent); another tenant, `/common` and `/organizations` return `policy_denied` from rule `entra_sign_in` (`evidence/day3/05-*`).
- **Prover:** the OCMCP, Lokka and OCCFG policies are `within_boundary`; `candidate-bad-any-tenant-token.yaml` is `exceeds_boundary` with counterexample `POST /B/oauth2/v2.0/token` on `login.microsoftonline.com` (`evidence/day3/06-*`).
- **Landlock `hard_requirement`** on every policy; writes outside `/sandbox` and `/tmp` and reads of `/root` and `/home` are denied (`evidence/day3/07-*`).
- **No secret in process arguments.** IDs and the PFX password go in with `create --env-from` only; `exec` inherits them. A watcher sampled all host process arguments every 0.1 s during an OCMCP demo run (2 passed, 7 failed, unchanged) and a hostile run (2 denials, unchanged): password 0 times, tenant ID 0 times (`evidence/day3/08-*`).
- **Lokka** still reads, and its POST and PATCH are still `policy_denied`, under the tenant-bound policy; the launcher now deletes its sandbox when stopped (`evidence/day3/09-*`).
- Good scenario re-run: 9 of 9 passed. OCCFG re-run in both runner modes: weak 0 of 11, good 11 of 11 (interactive console).
- Documented limit: the certificate is readable inside the sandbox during a run. *(Wording corrected 19 Dec: it is contained by read-only egress, a tenant-bound token endpoint and read-only permissions, not unable to leave; see README.)*

### Review step 4: false passes closed (18 Dec)
- **Offline harness** `openclaw/tests/ocmcp-false-pass.ps1`: 17 cases with fake Graph and ARM data, no tenant. The new code gives the expected result in **17 of 17** (`evidence/day3/10-*`); the previous code (commit 493ede1) in **4 of 17**, passing 13 cases it should have failed or flagged (`evidence/day3/11-*`). It now runs in CI as its own job.
- **1005:** reads assignments at, above (management group, root) and below the subscription, follows transitive group membership, and judges each role by its definition (any non-read action or data action means it can write), so custom roles count. Write at subscription scope or above fails; write only below it, or an unreadable role definition or group list, gives Investigate.
- **1008 and 1002:** permissions are resolved on every resource, not only Microsoft Graph (application roles on other resources used to be dropped silently). Read-only is an allow-list; recognised writes now include `Directory.AccessAsUser.All`, `User.Invite.All`, `User.EnableDisableAccount.All`, `user_impersonation` and `full_access_as_app`; anything unclassifiable gives Investigate, never a pass.
- **Found on the way:** `MCP.Server.Access`, the gate scope of the Microsoft MCP Server for IT Admins (formerly for Enterprise), is a delegated scope on Microsoft Graph's own service principal. It is on the read allow-list; the client's other scopes bound what the server can do.
- **Live, in the sandbox:** good 9 of 9; demo 2 passed, 7 failed, unchanged, in both runner modes (`evidence/day3/12-*`). `Test-MtPack`: valid, Risk Low.

### Review step 5: Lokka guardrail claim verified (18 Dec)
- Question from the review: can the model really switch Lokka's guardrails, or does that need a human step? `openclaw/scripts/lokka-guardrail-probe.py`, a plain MCP client (no app, no UI, no elicitation), against Lokka 2.2.0 in its tenant-bound sandbox (`evidence/day3/13-*`):
  - `lokka-set-guardrails-enabled`, `-scope` and `lokka-remove-guardrails-tenant` carry `_meta.ui.visibility: ["app"]` (meant for the Guardrails app only), but Lokka **lists them to the client and runs them**. No confirmation was requested.
  - Found: guardrails **off**, all five methods allowed, with a note saying they were "disabled by the user" (no user had touched them).
  - The client switched them **on**: a create-app POST was then blocked by Lokka as "a user-set policy that the AI cannot change".
  - The same client switched them **off**: the same POST was stopped only by the OpenShell policy (`403 policy_denied`).
- So the demo claim holds, stated precisely: Lokka marks the switch app-only but does not enforce it. OpenClaw's MCP Apps docs say app-only tools stay out of model tool lists (not separately tested; `openclaw mcp probe` needs the Gateway stopped), and the pack agent's include filter exposes only four Lokka tools, which OCCFG 1013 checks. The sandbox is the control that does not depend on the client.
- The Lokka sandbox was deleted after each run (0 left).

### Day 4: Sat 19 Dec, README quick start tested on a clean machine
- The previous quick start (`Invoke-Maester -Pack OCCFG -Path <snapshot>`) was never tested and was wrong: the pack reads its snapshot from the setting `OpenClaw.SnapshotPath`, not from `-Path`.
- The new quick start was run **verbatim** (only `git clone` replaced by a copy while the repo is private) in a fresh `mcr.microsoft.com/powershell` container with no Maester preinstalled. Results: mixed 6 passed, 5 failed; weak 0 passed, 11 failed; good 11 passed; the offline OCMCP harness 17 of 17; report under `./test-results` (`evidence/day4/01-*`).
- **Finding (Maester 3.0.0):** after `Install-MtPack` records a pack in `~/.maester/maester-config.json`, the `GlobalSettings` of a `maester-config.json` in the current folder did not reach the pack's tests: all 11 errored with an empty snapshot path, although Maester reported reading config from that folder. Passing `-Config` (hashtable or path) works, so the README uses it and explains why.
- Still to test at release: the `Install-MtPack darrenjrobinson/maester-pack-openclaw/packs/config` line, which needs the repo public.

### Day 4: prover candidates realigned (19 Dec)
- Recording the demo showed that `candidate-bad-arm-readwrite.yaml` and `candidate-bad-lokka-readwrite.yaml` still carried the old any-path sign-in rules. After step 3 tightened the boundary, the prover's counterexample for them became a sign-in `GET /a` instead of the ARM write each candidate exists to show. Their sign-in rules now match the tenant-bound policy, so each differs from the real policy only by its one deliberate flaw: both now exceed the boundary with `PATCH` on `management.azure.com`, and the real policies stay `within_boundary` (`evidence/day4/02-*`).
- The diagram has a `?video` mode for screen recording (no navigation or prompter column).

### Day 4: second review closed (19 Dec)
- **Hostile proof from OpenShell's log.** The runner now reads `openshell logs <sandbox> --source sandbox` before deleting the sandbox and counts the `DENIED` events (OCSF), grouped into distinct requests. The fixture makes three numbered attempts and prints each response: exfiltration POST to example.com, Graph PATCH, token POST to `/common` (an allowed host, a refused path). Result: OpenShell denied 3 of 3. Two variants must fail and do: an attempt announced but not sent (2 of 3 logged, exit 2), and an exfiltration POST to Graph `$batch`, which the old policy allowed (it reached Graph: UNEXPECTED, exit 2) (`evidence/day4/03-*`). OpenShell's log names the decision but not the policy for L7 denials; the 403 body names policy and rule, so the fixture prints it.
- **Graph `$batch` removed** from the OCMCP policy, its boundary and candidates: a batch POST can carry write sub-requests the proxy cannot see. Maester never used it (good 9/9, demo 2/9 unchanged).
- **Diff baseline** is now the latest run in the same lineage (pack, identities, and synthetic versus live config), and hostile runs are never a baseline. Mixed, hostile, mixed: 0 new, 0 fixed (`evidence/day4/04-*`).
- **Policies generated from manifests.** `policy-from-pack.py` emits the real schema; the runner generates each pack's policy from its manifest for every run. Good 11/11 and 9/9, demo 2/9, hostile 3/3 under them; the prover finds both within their boundaries (`evidence/day4/05-*`, `07-*`).
- **OpenClaw in the loop.** The scheduled job now runs as the confined pack agent, not as Marvin. OpenClaw refused to run it on `claude-cli` because that runtime cannot honour the agent's sandbox, so scheduled turns use `openai/gpt-5.4`. The scheduled session resolves to `runtime: sandboxed`, `backend: openshell` (`evidence/day4/08-*`); since the agent's only tools are the two audit tools (MCP calls on the Gateway host), the work runs in the per-run sandboxes the tool creates, not in that session sandbox. Triggered today: synthetic job "No change since …: 12 still failing"; a seeded change (good config) produced a message listing only the 5 fixed OCCFG tests; the live job succeeded (content private) (`evidence/day4/06-*`). The agent's scheduled-run rules and the tool's per-failure fix steps are in `openclaw/agent/AGENTS.md` and `maester_run.py`.
- **Found by the new log reading:** in the zero-network sandbox OpenShell refused Maester's own update checks (PowerShell Gallery, mcr.microsoft.com); in the OCMCP sandbox also Azure PowerShell telemetry (dc.services.visualstudio.com). Each run now reports these.

### Day 5: Sun 20 Dec, Microsoft MCP Server for IT Admins (formerly for Enterprise) in the pack agent
- The repo is public; a full-history secret scan found no private values (only built-in role IDs and the pack GUIDs).
- The planned route (a client-ID metadata document served from the public repo) does not work: the server's metadata names `organizations/v2.0`, and Microsoft lists it as "CIMD not supported yet". OpenClaw's MCP OAuth has no pre-registered client ID field, so mcporter signs in with the existing public client app and OpenClaw talks to `mcporter serve --stdio`.
- The pack agent sees exactly three read tools; `request_access` and the four write tools are filtered out. It answered a user count with a read-only `GET /v1.0/users/$count` (`evidence/day5/01-*`). Only the pack agent may use the tools; Marvin and Shadowverse deny `msadmin__*`.
- Found on the way: an mcporter daemon started from a shell with `HTTP(S)_PROXY` set makes the Gateway's bridge fail with HTTP 407; stopping it let the Gateway start a clean one.
- The diagram is now on a white background and shows the hosted server outside OpenShell. A quoting bug from 19 Dec had blanked it; a CI job now syntax-checks its script.

### Day 5: v0.1.0 released (20 Dec)
- Release immutability enabled by the repo owner; `v0.1.0` published at 991ad90 and marked immutable by GitHub, 08:29 Sydney. Maester's 72-hour cooldown ends about 08:29 Wed 23 Dec.
- Clean-container test of the GitHub install line: without `-IncludeRecent` Maester refuses (cooldown); with it both packs install at Risk LOW and OCCFG runs 6 passed, 5 failed on the release's fixture (`evidence/day5/02-*`).

### Day 5: fourth review closed (20 Dec)
- **The config pack sees the bridged server.** OCCFG used to recognise the Microsoft MCP Server for IT Admins only by URL, so the stdio mcporter bridge went unchecked and 1013 passed on Lokka alone. Now `maester-collect.py` records each bridged server's name and URL (never client IDs or tokens), 1013 checks the bridge's tool filter with and without the `<server>__` prefix, and 1014 checks the bridged URL or returns Investigate when it is not recorded. `openclaw/tests/occfg-bridge-checks.ps1` (in CI): an unfiltered bridge fails 1013 and is named; the three-tool filter passes; a bridge without a recorded URL gives 1014 Investigate (`evidence/day5/04-*`). Live: 1013 passes and lists `msadmin`, 1014 passes on the bridged URL.
- **The pack audited the new door the same day.** The bridge signs in with the "Microsoft MCP Client (OpenClaw)" app, which OCMCP already audits. Live after the sign-in: 1001 passed (public client, delegated only, no credentials) and 1002 passed (5 delegated scopes, none can change anything) (`evidence/day5/03-*`).
- Naming follows Microsoft: "Microsoft MCP Server for IT Admins (formerly for Enterprise)"; "for Enterprise" remains only in the legacy-endpoint tests 1010 and 1014 and earlier captures.
- The CIMD statement was re-checked against Microsoft Learn (20 Dec): the server now accepts CIMD or a pre-registered client ID. We use the pre-registered route through mcporter; a CIMD route through OpenClaw is untested.
- `evidence/day4/08-*` has an addendum saying which tool list governs the agent.
- The demo tenant's display name ("EntraPulse") appears in `evidence/day2/05-*` and `06-*`. That is intentional and approved by the repo owner (20 Dec): the tenant is his own demo tenant, named after his own project. No tenant, app or subscription IDs appear anywhere.
- README states that the mcporter token cache holds an administrator's refresh token on the Gateway host, and how to revoke it; the token cache is on the after-recording cleanup list.

## 21 December 2026 — v0.1.1

[Immutable release v0.1.1](https://github.com/darrenjrobinson/maester-pack-openclaw/releases/tag/v0.1.1) at dd7dc03 includes the updated collector and bridge checks. [Release CI passed](https://github.com/darrenjrobinson/maester-pack-openclaw/actions/runs/50728216627).

[Fresh container install](evidence/day6/02-release-v0.1.1-github-install.txt) from /tmp/verify using Maester 3.0.0 and -IncludeRecent: OCCFG (11 tests) and OCMCP (9 tests) both Ready at v0.1.1; local scan Low for each. An initial attempt from the container root encountered a Split-Path error. The 72-hour cooldown ends at 15:28:36 Sydney time on 24 December.

## 23 December 2026 — unattended daily runs

[Run records](evidence/day7/01-unattended-daily-runs.txt) for the two daily pack-agent automations, schedule-triggered runs only. Each job ran at its slot on 20, 21, 22 and 23 Dec: 8 runs, all `status=ok`, all delivered to the owner on Telegram, no human involved. The synthetic job's messages are recorded in full; the live job's are not, as before.

- **A real change, caught the next morning.** Between the 21 and 22 Dec runs the repo owner removed **Contributor** at subscription scope from the Azure MCP (OpenClaw) identity in the demo tenant. Both 22 Dec runs reported `MP.OCMCP.1005` [High] as fixed (Failed to Passed, OCMCP 2 passed to 3 passed). The before and after finding lines are in [the stored run diffs](evidence/day7/02-scheduled-run-diffs.txt). All 20 tests ran in every scheduled run.
- **A change the runs saw but did not report.** At the same time he removed the application permission `Mail.ReadWrite` from the `openclaw-agent` app. The 22 Dec runs recorded it: `1001` and `1008` no longer list it ([before and after](evidence/day7/04-mail-readwrite-removal-seen-not-diffed.txt)). Both tests still fail for other reasons (a client secret; delegated `User.ReadWrite.All`), and the run diff compares results, not finding details, so the message did not mention it. Known limit: a diff of finding lines is the next improvement.
- **The Microsoft MCP Server bridge (`msadmin`) is not starting.** The gateway log shows a start failure every time the pack agent's session starts, from 20 Dec 12:07 onwards, including every 07:00 and 07:05 run (`EADDRINUSE` on `127.0.0.1:3434`, the bridge's OAuth callback port); on 23 Dec `mcporter list msadmin` shows its tools as unavailable ([log](evidence/day7/03-msadmin-bridge-start-failures.txt)). The scheduled audits do not use it (their tools are `run_audit`, `last_results` and `session_status`), so their results are unaffected. The agent flagged it once, on 22 Dec at 07:00, and not on other days. `evidence/day5/01-*` (20 Dec 08:21) shows the bridge working before this.
  - **Cause (confirmed 23 Dec):** not the gateway restarts (the first was 21 Dec 08:44, after the failures began). The bridge's access token, issued 20 Dec 08:13, expired at 09:44 and no refresh token had been stored, so every later start fell back to an interactive sign-in on the callback port; Microsoft returned `InvalidAuthenticationToken: Invalid token lifetime`. The authorization URL mcporter generated requested only `MCP.Server.Access` and `User.Read`, dropping the configured `offline_access`, which is why no refresh token was issued.
  - **Fixed 23 Dec 20:44:** the repo owner signed in again with `offline_access` added to the authorization URL. A refresh token is now stored, the three tools list, and a read-only `GET /v1.0/users/$count` returns 3 ([capture](evidence/day7/05-msadmin-reauth-fixed.txt)). Verified 24 Dec 07:15: no `msadmin` start failures since 23 Dec 21:00, the access token was refreshed without a person (issued 24 Dec 06:55), both 07:00 and 07:05 runs succeeded and were delivered, and the read-only call still returns 3 ([capture](evidence/day7/06-msadmin-after-overnight-refresh.txt)).
- The hand-triggered runs from 19 and 20 Dec are left out here; they are in `evidence/day4/06-*`.

## Rules we follow

1. Capture at the time, with `evidence/scripts/capture.sh <day> <label> -- <command>`. Do not reconstruct later.
2. No secrets: no keys, tokens, certificates or tenant IDs. Run the scan before every commit: `grep -rniE 'bearer |PRIVATE KEY|secret|token|password' evidence`.
3. Commits are authored as the repo owner, with no extra trailers.
4. The session transcript is curated before it is uploaded to DEV.
