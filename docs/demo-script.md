# Report: Demo Script — Maester Packs for OpenClaw, Made Safe by NVIDIA OpenShell

**Status:** Draft v0.2, three MCP servers added
**Author:** Marvin (for Doc)
**Date:** 2026-12-18
**Version:** 0.2
**Length:** 3:00 main cut, 5:00 extended
**Track:** Workshop Wonders, plus North Pole Security

## 1. The pitch in thirty seconds

**Cold open.** A deliberately hostile script runs inside the same read-only sandbox path as the real audit. It reads tenant data, tries to POST it to another host, and tries a Graph `PATCH`. Both are denied.

**Problem.** AI agents are identities now. OpenClaw reaches Microsoft Entra and Azure through three MCP servers, Microsoft's Azure MCP Server, Lokka, and Microsoft's MCP Server for IT Admins, and every one of them carries a credential. Maester is how the community tests a tenant, and its new **packs** run PowerShell inside your own session with no sandbox. Maester says so itself. So who audits the auditor?

**What we built.** Two Maester packs and the OpenClaw agent that runs them:

- **OCCFG** lets Maester check OpenClaw: 11 tests on gateway authentication, dangerous flags, open channels, plaintext secrets, how each of the three MCP servers is configured, and the built-in audit. It reads a redacted snapshot and needs no network.
- **OCMCP** lets OpenClaw check Entra and Azure through Maester: 9 tests on the identities behind the three MCP servers, covering OAuth clients, write permissions, secrets versus certificates, Conditional Access, directory roles and Azure roles.

**Why the sandbox is the point.** Everything runs inside **NVIDIA OpenShell**. The config pack runs with **no network at all**. Lokka, a tool with no read-only switch the model cannot change, runs behind a **GET-only policy** that refuses writes before they leave the sandbox. A hostile fixture using the same runner path is also blocked. The **Policy Prover** shows the policies are safe instead of just claiming it.

**One line for the end of the video.** *Maester tells you what is wrong. OpenClaw runs it every week. OpenShell makes sure the checking cannot change anything.*

## 2. Problem statement (video intro and DEV post)

1. **An agent's identity lives in its MCP servers.** The Azure MCP uses whatever Azure credential is on the machine. Lokka signs in as an Entra app. Microsoft's MCP Server for IT Admins acts as the signed-in administrator through a client app you register. Nobody reviews those identities after the weekend they were created.
2. **A read-only flag is not a permission.** The Azure MCP's `--read-only` option is enforced by the client. If the credential behind it holds Contributor, that flag is the only guard.
3. **The model can undo a soft control.** Lokka 2.x ships guardrails, but they are off by default. The tools that switch them are marked app-only (`_meta.ui.visibility: ["app"]`), yet Lokka lists them to any client and runs them when called: a plain MCP client, with no app and no human, switched the guardrails on and then off again (verified on 2.2.0, `evidence/day3/13-*`). While on, Lokka even described them as "set by the user" and "cannot be changed by the AI". It also exposes tools that create apps and grant permissions. OpenClaw keeps app-only tools out of model tool lists (per its MCP Apps docs; not separately tested here), and our include filter exposes only four Lokka tools, but a boundary should not depend on every client behaving.
4. **Third-party Maester packs run unsandboxed.** A pack runs in your session with access to every connection in it. Maester scans packs at install, but it states plainly that it is not a sandbox.
5. **Agent platforms drift.** Gateway auth, open channels and dangerous flags change over time, and no tool reports that history in a security-test format.

## 3. The cast: three MCP servers

These are the three servers the demo covers. Each one is a different kind of risk, and the packs check each one differently.

| | Azure MCP Server | Lokka | Microsoft MCP Server for IT Admins |
|---|---|---|---|
| **What it is** | Microsoft's server for Azure resources. Packages: `@azure/mcp` (npm), `Azure.Mcp` (NuGet), `msmcp-azure` (PyPI). A Docker image is documented | A community server for Microsoft Graph and Azure Resource Manager by Merill Fernando. Free to use; version 2.x is proprietary | Microsoft's hosted server for Entra (read and write) and Intune (read). Formerly "for Enterprise"; that `/enterprise` endpoint is deprecated |
| **Identity it acts as** | The Azure credential available on the machine | The Entra app it signs in as | The signed-in user, through a client app registration you create |
| **The risk** | Its `--read-only` option is a switch inside the server, not an Azure permission. The credential decides what is really possible | 31 tools, including ones that create apps, grant permissions and switch off its own guardrails. The guardrails are off by default | Write tools and a `request_access` tool for just-in-time permissions. It acts with the user's admin roles |
| **What the packs check** | OCCFG 1007 (read-only), 1008 (version pinned). OCMCP 1005 (its Azure role) | OCCFG 1012 (authentication), 1013 (tools filtered). OCMCP 1005, 1008 (no write permissions), 1009 (certificate only) | OCCFG 1013 (write tools and `request_access` filtered), 1014 (supported endpoint). OCMCP 1001 and 1002 (the client app), 1007, 1010 (legacy grants), plus 1003 and 1004 for a protected MCP resource |
| **Where OpenShell fits** | Not yet: the server could run in a sandbox with a read-only Azure policy, as Lokka does (stretch) | **Done.** Lokka runs inside a sandbox with a GET-only policy, so writes are refused | The server is hosted by Microsoft, so it cannot be sandboxed. The controls are the client app, the tool filter and the user's roles |

**In the demo data:** the Azure MCP identity holds Contributor (a deliberate bad example). Lokka's own app is clean, and a second app, `openclaw-agent`, holds `Mail.ReadWrite`, a delegated `User.ReadWrite.All`, a client secret and a directory role. A Microsoft server entry sits on the deprecated endpoint with no tool filter.

**Sources:**

- [Azure MCP Server: get started](https://learn.microsoft.com/azure/developer/azure-mcp-server/get-started)
- [Lokka](https://github.com/merill/lokka)
- [Microsoft MCP Server for IT Admins (microsoft/EnterpriseMCP)](https://github.com/microsoft/EnterpriseMCP) and its [overview on Learn](https://learn.microsoft.com/graph/mcp-server/overview)

## 4. Storyboard (main cut, about 2:30)

The pack agent runs on Sonnet 5.5 through the Anthropic CLI. It is **not itself inside OpenShell** on that runtime. Instead, it is confined by a narrow tool allow-list and workspace-only file access, and every privileged action happens in OpenShell sandboxes that the tool creates. Narration is written to keep the strongest moment first.

| Time | On screen | Say | OpenShell moment |
|---|---|---|---|
| 0:00 to 0:20 | Terminal. Run the hostile fixture. It reads tenant data, tries to POST it to another host, then tries a Graph PATCH. Both are denied. | "Start with the failure mode. Maester packs run in your own session with no sandbox. So I put a deliberately hostile script through the same read-only sandbox path as the real audit. It tries to exfiltrate tenant data and then patch Graph. Both are denied." | **Cold open.** Exfiltration POST denied; Graph PATCH denied |
| 0:20 to 0:45 | Terminal. The zero-network demo shows requests BLOCKED. Then the pack runs in a sandbox and Maester's live console fills in. | "Pack one: Maester checks OpenClaw itself. A redacted snapshot of my config goes into an NVIDIA OpenShell sandbox with no network at all. Even a simple request to Graph is blocked. Eleven offline tests then check gateway auth, dangerous flags, open channels and how the MCP servers are configured." | **Zero egress.** A Graph request prints BLOCKED (no egress) |
| 0:45 to 1:20 | OpenClaw chat with the pack agent: "Audit the identities behind my MCP servers." The reply lists failures: the Azure MCP identity (Contributor), the `openclaw-agent` client app (Mail.ReadWrite, User.ReadWrite.All, client secret, directory role), and the weak resource app. Lokka's app passes. | "Pack two: OpenClaw checks Entra and Azure through Maester. I ask the pack agent to audit the identities behind the MCP servers. Lokka's app is clean: certificate only, read-only. This bad example app holds mailbox write, user write, a client secret and a directory role. The Azure MCP identity holds Contributor on the whole subscription, so its read-only flag is just a switch. The Microsoft server's client app and resource get the same scrutiny." | Each real audit run happens in a sandbox the tool creates |
| 1:20 to 1:50 | Terminal: `lokka-guardrail-probe.py`. Guardrails found off. The client switches them on: a create-app POST is blocked by Lokka, which calls it "a user-set policy that the AI cannot change". The same client switches them off. The same POST: `403 policy_denied` from OpenShell. | "Lokka is the uncomfortable part. Its guardrails ship off. Its switch is meant for a human in its app, but Lokka will run it for any client. Here a plain client with no human turns the guardrail on, and Lokka says the AI can't change it. Then the same client turns it off. The write still fails, because that refusal is not Lokka and not the prompt. It is the OpenShell policy around Lokka, enforced per request, before anything leaves the sandbox." | **Per-request enforcement.** `policy_denied` after the model removed Lokka's own guard |
| 1:50 to 2:10 | Terminal: two `openshell-prover check` runs. `within_boundary`, then `exceeds_boundary` with a counterexample line. | "Then I prove the policy, instead of asking you to trust me. The read-only policy is within the boundary. A candidate that allows Azure writes exceeds it, and the prover names the exact request that breaks it." | **Proof, not assertion.** Counterexample on screen |
| 2:10 to 2:30 | The HTML report, packs in the sidebar, Low risk badges. Then the install command and the repo URL. | "Maester gives one offline report with both packs and their risk badge. OpenClaw runs the audit every week and reports only what changed. Two packs, one runner, one install path, and a sandbox that keeps the checking read-only." | Closing line ties together state, workflow and enforcement |

### Extended cut: extra scenes or post-only material

- **Microsoft MCP Server for IT Admins in the pack agent (post only, after the repo is public).** Sign in as the client app, ask a read question ("how many users are in the tenant?"), then show that `request_access` and the write tools are not exposed. Close with the migration point: leftover `MCP.*` grants to the deprecated server fail test 1010.
- **Azure MCP in a sandbox (stretch).** The same pattern as Lokka: the server runs inside OpenShell with a read-only Azure Resource Manager policy.
- **Install screen.** `Install-MtPack` shows "Adds 11 tests", "Reaches: only the services its tests list", "Risk: LOW". This is Maester's own pack trust model working in our favour.
- **Good against weak resource apps.** Test 1003 passes the single-tenant app that requires assignment and fails the multi-tenant one that does not.
- **Weekly drift.** The scheduled run sends one message with only what changed. Maester's console already shows "Drift since last run".
- **The runtime finding.** The Anthropic CLI runtime does not place the agent itself inside OpenShell. The confinement story is therefore: narrow tool allow-list, workspace-only file access, and privileged work moved into sandboxes created by the audit tool.

## 5. Why NVIDIA OpenShell is the key

The strongest proof now comes first: the hostile fixture runs through the same runner path as the real audit and is blocked from both exfiltrating data and mutating Graph.

This is the argument for the North Pole Security award, in the order a judge will want it.

1. **It fills the gap Maester states.** Maester says a pack runs inside your session without a sandbox. OpenShell is the boundary that is missing, and it is applied per run: the config pack and the MCP pack get different policies.
2. **Deny by default is shown, not described.** The config pack has no network rule, so every request is refused. The sandbox prints the refusal on screen.
3. **It is enforced outside the model.** Lokka's own guardrails are off by default, and a client with no human in the loop turned them on and off at will (`evidence/day3/13-*`). The sandbox policy cannot be changed from inside the conversation, so it holds when the model is wrong or manipulated.
4. **It is specific.** The proxy inspects method and path. A `GET` on Graph passes; a `POST` to `/applications` returns `403 policy_denied` naming the rule. The filesystem is read-only apart from one log file, and the certificate lives only inside the sandbox.
5. **It is provable.** The Policy Prover checks a policy against an operator-owned boundary and returns a counterexample when it fails. That turns "trust me" into evidence.
6. **It is practical.** A fresh sandbox per MCP start takes about two seconds. The same sandbox runs the agent's own commands. It installs without root.

**Be honest about the limits, on camera or in the post:**

- **Microsoft's MCP Server for IT Admins is hosted, so it cannot run in a sandbox.** For that server the controls are the client app registration, the tool filter and the signed-in user's roles, and the packs check all three. Say this plainly: OpenShell is the boundary for the servers that run on your machine.
- A read-only method filter is not a guarantee that a `GET` has no side effect, and a Graph `$batch` request can carry sub-requests the proxy cannot see. The app's read-only permissions are the second layer.
- On the Anthropic CLI runtime the agent process is **not itself inside OpenShell**: exec is not routed into one, it could read host files before the confinement was added, and its skills were advertised at sandbox paths it cannot open. The pack agent is therefore confined by an allow-list of two tool families and workspace-only file access, and every privileged action happens in an OpenShell sandbox the tool creates. Say this plainly.
- The first version of one test falsely passed an identity with Contributor. It was caught by running the bad example, and fixed. Say so: it shows why good-versus-bad examples matter.

## 6. Run sheet

You will record from another host, so run these over SSH on agenthost, in this order, with the terminal at 1080p and a large font. Use a terminal at 1080p with a large font. The console dashboard needs a real terminal, so do not record from a log.

| Scene | What to run | Expected result |
|---|---|---|
| 1: zero network | `bash openclaw/skills/maester-run/scripts/demo-egress.sh occfg` | Every request is BLOCKED (no egress) |
| 1 and 2: both packs | `python3 -I openclaw/skills/maester-run/scripts/maester_run.py --pack both --config mixed --identities demo --interactive` (or ask the pack agent in chat) | Maester's live console renders inside each sandbox; a summary and two report paths print |
| 3: Lokka | `python3 -I openclaw/scripts/lokka-guardrail-probe.py -- bash openclaw/scripts/lokka-in-openshell.sh` (optionally also pack agent chat: read the organisation, then try to create an application) | Guardrails off; switched on, POST blocked by Lokka; switched off, POST `policy_denied` by OpenShell |
| 3b: policy answer | `bash openclaw/skills/maester-run/scripts/demo-egress.sh ocmcp` | GET returns 200; POST and PATCH return `policy_denied`; a token request for this tenant reaches Entra, while another tenant, `/common` and `/organizations` are `policy_denied` |
| 4: prover | `openshell-prover check --boundary openclaw/policies/boundary-readonly-graph-arm.yaml openclaw/policies/ocmcp-graph-arm-readonly.yaml`, then the same with `candidate-bad-arm-readwrite.yaml` | `within_boundary`, then `exceeds_boundary` with a counterexample |
| 5: report | Open the generated HTML report; show the install command | Both packs in the sidebar with a Low risk badge |

## 7. What must be built before recording

| Item | State today | Needed for |
|---|---|---|
| Hostile fixture through the same runner path as the audit | **Done.** Exfiltration POST and Graph PATCH both denied in the read-only sandbox | Cold open |
| OCCFG pack running in the zero-network sandbox | Done, 11 tests | Scene 2 |
| OCMCP tests 1005, 1008, 1009 against the demo tenant | Done | Scene 3 |
| Lokka read-only inside OpenShell, driven by the pack agent | Done | Scene 4 |
| Policy Prover runs | Done | Scene 5 |
| Maester console and HTML report with both packs | Done | Scene 2, 3 and close |
| OCMCP tests 1001, 1002, 1003, 1004, 1005, 1007, 1008, 1009, 1010 | **Done.** Run live, good and demo, and inside the sandbox. `1006` (remote Function app authentication) is deferred: the demo tenant has no MCP Function app | All scenes |
| Bad examples for 1002 (a delegated write scope) and 1007 (a directory role) | **Done.** `openclaw-agent` now holds a delegated `User.ReadWrite.All` and the Directory Readers role. Only 1004 and 1010 still show a pass in the demo scenario, which is honest: every app is covered by an All-resources policy, and the legacy server is not provisioned | Extended cut |
| `maester-run` tool and skill so the agent can start an audit from chat | **Done.** Sonnet 5.5 on the Anthropic CLI runs it; the agent has only the audit and Lokka tools | Scene 2 |
| Weekly automation with a drift message | **Done.** `Maester weekly audit` scheduled for Monday 07:00 Sydney; first unattended run Mon 21 Dec | Extended cut |
| Throwaway OpenClaw profile as the config target | Not built; the good, weak and mixed synthetic snapshots stand in, and the narration says so | Scene 2 realism |
| Microsoft MCP Server for IT Admins in the pack agent | Planned for D4 when the repo is public (needs a hosted client metadata file and your sign-in) | Extended cut |
| Azure MCP Server inside OpenShell | Not started (stretch) | Extended cut |

**Fallbacks.** The pack agent now runs on Sonnet 5.5, which should not decline the Lokka call as the small model once did. If it does, run the scripted probe (`mcp-probe.py`). Record the Lokka scene last, with two attempts.

## 8. Recording checklist and safety

1. **No identifiers on screen.** The runners print names only. Lokka's raw tool output prints the tenant and app IDs, so show the summary line, not the raw JSON. The hostile fixture is safe to show because its denial lines contain no IDs. Check the first frame of every take.
2. **Use the synthetic snapshot** for the config pack, not your real configuration, which has real findings.
3. **Do not show secrets.** The bad example app has a live client secret and `Mail.ReadWrite`. Show the test result, not the portal's secret page.
4. **After recording,** delete `openclaw-agent` and its secret, and the weak resource app.
5. **Redact the agent session** before uploading it to DEV, because tool results include tenant and app IDs.
6. **Repo order:** secret scan, make the repo public, then publish the immutable release.

## 9. DEV post outline

- **What it does:** the two packs, in one paragraph.
- **How it works:** the loop (OpenClaw runs Maester, Maester checks OpenClaw) and the sandbox, with the architecture diagram.
- **Demo:** the video.
- **Track:** Workshop Wonders, and the North Pole Security award.
- **OpenShell feedback** (also for the survey): the installer needs root and v0.1.13 has no Docker driver artifact; a zero-network policy must still list `/proc`, `/dev/urandom` and `/dev/null` or .NET fails to start; sandbox names are limited to 19 characters; `--upload` cannot be combined with a command and nests directories; the plugin's policy setting is global per plugin; a sandboxed agent on the `claude-cli` runtime is not actually confined (exec is not routed, host files were readable, skills are advertised at unreadable sandbox paths); `autoProviders` defaults to true; the prover and the `policy_denied` messages are excellent.
- **Setup:** repo link, the two install commands, the sandbox image build.
- **Disclosure:** Maester, the Azure MCP Server, Lokka (proprietary, free to use, not bundled), Microsoft MCP Server for IT Admins and its `microsoft/EnterpriseMCP` documentation (CC BY 4.0), `aigov` and the Cloudflare pack for structure, the model providers, and that the work started on 17 Dec.
