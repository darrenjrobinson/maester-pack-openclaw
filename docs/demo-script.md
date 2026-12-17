# Report: Demo Script — Maester Packs for OpenClaw, Made Safe by NVIDIA OpenShell

**Status:** Draft v0.1 for Doc to review
**Author:** Marvin (for Doc)
**Date:** 2026-12-18
**Version:** 0.1
**Length:** 3:00 main cut, 5:00 extended
**Track:** Workshop Wonders, plus North Pole Security

## 1. The pitch in thirty seconds

**Problem.** AI agents are identities now. OpenClaw reaches Microsoft Entra and Azure through MCP servers such as Lokka and the Azure MCP, and every one of them carries a credential. Maester is how the community tests a tenant, and its new **packs** run PowerShell inside your own session with no sandbox. Maester says so itself. So who audits the auditor?

**What we built.** Two Maester packs and the OpenClaw agent that runs them:

- **OCCFG** lets Maester check OpenClaw: 11 tests on gateway authentication, dangerous flags, open channels, plaintext secrets, MCP tool filters and the built-in audit. It reads a redacted snapshot and needs no network.
- **OCMCP** lets OpenClaw check Entra and Azure through Maester: the identities behind the MCP servers, covering write permissions, secrets versus certificates, and Azure roles.

**Why the sandbox is the point.** Everything runs inside **NVIDIA OpenShell**. The config pack runs with **no network at all**. Lokka, a tool with no read-only switch the model cannot change, runs behind a **GET-only policy** that refuses writes before they leave the sandbox. The **Policy Prover** shows the policies are safe instead of just claiming it.

**One line for the end of the video.** *Maester tells you what is wrong. OpenClaw runs it every week. OpenShell makes sure the checking cannot change anything.*

## 2. Problem statement (video intro and DEV post)

1. **An agent's identity lives in its MCP servers.** The Azure MCP uses whatever Azure credential is on the machine. Lokka signs in as an Entra app. Nobody reviews those identities after the weekend they were created.
2. **A read-only flag is not a permission.** The Azure MCP's `--read-only` option is enforced by the client. If the credential behind it holds Contributor, that flag is the only guard.
3. **The model can undo a soft control.** Lokka 2.x ships guardrails, but they are off by default, and Lokka exposes a tool that lets the model switch them off. It also exposes tools that create apps and grant permissions.
4. **Third-party Maester packs run unsandboxed.** A pack runs in your session with access to every connection in it. Maester scans packs at install, but it states plainly that it is not a sandbox.
5. **Agent platforms drift.** Gateway auth, open channels and dangerous flags change over time, and no tool reports that history in a security-test format.

## 3. Storyboard (main cut, 3:00)

The pack agent runs on Sonnet 5.5 through the Anthropic CLI. Narration is written to be spoken at an easy pace: about 340 words in total, which leaves room for the visuals to breathe.

| Time | On screen | Say | OpenShell moment |
|---|---|---|---|
| 0:00 to 0:20 | Title card, then a terminal. Three lines of text: agent identity, MCP credentials, packs run unsandboxed. | "AI agents are identities now. Mine reaches Entra and Azure through MCP servers like Lokka and the Azure MCP, and each one carries a credential. Maester tests a tenant, and its new packs run PowerShell in your own session, with no sandbox. So who audits the auditor?" | none yet: set up the stakes |
| 0:20 to 0:55 | Terminal. The collector writes `openclaw-snapshot.json`. Then the pack runs inside a sandbox. The Maester console dashboard fills in: 11 tests, red and green. | "Pack one: Maester checks OpenClaw itself. A collector writes a redacted snapshot of my config, secrets removed. The pack runs inside an NVIDIA OpenShell sandbox with no network rule at all. Watch: a request to Graph is blocked, and eleven tests run offline. Gateway auth, dangerous flags, open Telegram groups, plaintext secrets: pass or fail, in Maester's console." | **Zero egress.** A Graph request prints BLOCKED (no egress) from inside the sandbox |
| 0:55 to 1:35 | OpenClaw chat with the pack agent: "Audit the identities behind my MCP servers." Then the OCMCP results: Lokka app passes; `openclaw-agent` fails (Mail.ReadWrite, client secret); Azure MCP identity fails (Contributor). | "Pack two: OpenClaw checks Entra and Azure through Maester. I ask my pack agent to audit the identities behind my MCP servers. The Lokka app is clean: certificate only, read-only permissions. This agent app holds Mail.ReadWrite and a client secret. And the Azure MCP identity holds Contributor on the whole subscription. The read-only flag is just a client switch. The role is the real guard." | Each pack runs in a sandbox the tool creates for it. The agent has no shell and no file tool |
| 1:35 to 2:15 | Chat, the Lokka tool. First `lokka-get-guardrails` showing `enabled: false`. Then a read of the tenant name: success. Then a request to create an application: `403 policy_denied`. | "Now the dangerous part. Lokka can create apps, grant permissions, even switch its own guardrails off, and they are off right now. I ask the agent for the tenant name: fine. I ask it to create an application: blocked. That refusal is not Lokka and it is not Graph. It is the OpenShell policy around Lokka, checked per request, before anything leaves the sandbox." | **Per-request enforcement.** `policy_denied` names the policy and rule; the write never reaches Microsoft |
| 2:15 to 2:40 | Terminal: two `openshell-prover check` runs. `within_boundary`, then `exceeds_boundary` with a counterexample line. | "Anyone can say a policy is safe. OpenShell's prover checks it. The read-only policy is within the boundary. A policy that allows Azure writes exceeds it, and the prover names the exact request that breaks it: a PUT on management.azure.com." | **Proof, not assertion.** A counterexample the audience can read |
| 2:40 to 3:00 | The HTML report, packs in the sidebar, Low risk badges. Then the install command and the repo URL. | "Maester gives one offline report with both packs and their risk badge. Two packs, a sandbox, one install command. Maester tells you what is wrong. OpenClaw runs it every week. OpenShell makes sure the checking cannot change anything." | Closing line ties the three roles together |

### Extended cut (5:00): extra scenes

- **Install screen (0:30).** `Install-MtPack` shows "Adds 11 tests", "Reaches: only the services its tests list", "Risk: LOW". This is Maester's own pack trust model working in our favour.
- **Good against weak resource apps (0:40).** Test 1003 passes the single-tenant app that requires assignment and fails the multi-tenant one that does not.
- **Weekly drift (0:40).** The scheduled run sends one message with only what changed. Maester's console already shows "Drift since last run".
- **The runtime finding (0:30).** The same task on the `claude-cli` runtime is not sandboxed and was denied by the host policy; on the OpenAI runtime it ran in OpenShell. This is worth showing as real feedback.

## 4. Why NVIDIA OpenShell is the key

This is the argument for the North Pole Security award, in the order a judge will want it.

1. **It fills the gap Maester states.** Maester says a pack runs inside your session without a sandbox. OpenShell is the boundary that is missing, and it is applied per run: the config pack and the MCP pack get different policies.
2. **Deny by default is shown, not described.** The config pack has no network rule, so every request is refused. The sandbox prints the refusal on screen.
3. **It is enforced outside the model.** Lokka's own guardrails are off and the model can turn them off. The sandbox policy cannot be changed from inside the conversation, so it holds when the model is wrong or manipulated.
4. **It is specific.** The proxy inspects method and path. A `GET` on Graph passes; a `POST` to `/applications` returns `403 policy_denied` naming the rule. The filesystem is read-only apart from one log file, and the certificate lives only inside the sandbox.
5. **It is provable.** The Policy Prover checks a policy against an operator-owned boundary and returns a counterexample when it fails. That turns "trust me" into evidence.
6. **It is practical.** A fresh sandbox per MCP start takes about two seconds. The same sandbox runs the agent's own commands. It installs without root.

**Be honest about the limits, on camera or in the post:**

- A read-only method filter is not a guarantee that a `GET` has no side effect, and a Graph `$batch` request can carry sub-requests the proxy cannot see. The app's read-only permissions are the second layer.
- On the Anthropic CLI runtime the agent process is **not itself inside a sandbox**: exec is not routed into one, it could read host files before the confinement was added, and its skills were advertised at sandbox paths it cannot open. The pack agent is therefore confined by an allow-list of two tool families and workspace-only file access, and every privileged action happens in a sandbox the tool creates. Say this plainly.
- The first version of one test falsely passed an identity with Contributor. It was caught by running the bad example, and fixed. Say so: it shows why good-versus-bad examples matter.

## 5. Run sheet

You will record from another host, so run these over SSH on agenthost, in this order, with the terminal at 1080p and a large font. Use a terminal at 1080p with a large font. The console dashboard needs a real terminal, so do not record from a log.

| Scene | What to run | Expected result |
|---|---|---|
| 1: zero network | `bash openclaw/skills/maester-run/scripts/demo-egress.sh occfg` | Every request is BLOCKED (no egress) |
| 1 and 2: both packs | `python3 -I openclaw/skills/maester-run/scripts/maester_run.py --pack both --config mixed --identities demo --interactive` (or ask the pack agent in chat) | Maester's live console renders inside each sandbox; a summary and two report paths print |
| 3: Lokka | Pack agent chat: read the organisation, then try to create an application | Read succeeds; write returns `policy_denied` |
| 3b: policy answer | `bash openclaw/skills/maester-run/scripts/demo-egress.sh ocmcp` | GET returns 200; POST and PATCH return `policy_denied` |
| 4: prover | `openshell-prover check --boundary openclaw/policies/boundary-readonly-graph-arm.yaml openclaw/policies/ocmcp-graph-arm-readonly.yaml`, then the same with `candidate-bad-arm-readwrite.yaml` | `within_boundary`, then `exceeds_boundary` with a counterexample |
| 5: report | Open the generated HTML report; show the install command | Both packs in the sidebar with a Low risk badge |

## 6. What must be built before recording

| Item | State today | Needed for |
|---|---|---|
| OCCFG pack running in the zero-network sandbox | Done, 11 tests | Scene 1 |
| OCMCP tests 1005, 1008, 1009 against the demo tenant | Done | Scene 2 |
| Lokka read-only inside OpenShell, driven by the pack agent | Done, but the small model was inconsistent once | Scene 3 |
| Policy Prover runs | Done | Scene 4 |
| Maester console and HTML report with both packs | Done | Scenes 1, 2 and 5 |
| `maester-run` tool and skill so the agent can start an audit from chat | **Done.** Sonnet 5.5 on the Anthropic CLI runs it; the agent has only the audit and Lokka tools | Scene 2 |
| Weekly automation with a drift message | Not started (Maester already shows drift in the console) | Extended cut |
| Throwaway OpenClaw profile as the config target | Not started (synthetic snapshots are used) | Scene 1 realism |
| Remaining OCMCP tests (1001 to 1004, 1006, 1007) | Not started | Extended cut |
| Microsoft MCP Server for IT Admins in the pack agent | Planned for D4 when the repo is public | Optional scene |

**Fallbacks.** The pack agent now runs on Sonnet 5.5, which should not decline the Lokka call as the small model once did. If it does, run the scripted probe (`mcp-probe.py`). Record the Lokka scene last, with two attempts.

## 7. Recording checklist and safety

1. **No identifiers on screen.** The runners print names only. Lokka's raw tool output prints the tenant and app IDs, so show the summary line, not the raw JSON. Check the first frame of every take.
2. **Use the synthetic snapshot** for the config pack, not your real configuration, which has real findings.
3. **Do not show secrets.** The bad example app has a live client secret and `Mail.ReadWrite`. Show the test result, not the portal's secret page.
4. **After recording,** delete `openclaw-agent` and its secret, and the weak resource app.
5. **Redact the agent session** before uploading it to DEV, because tool results include tenant and app IDs.
6. **Repo order:** secret scan, make the repo public, then publish the immutable release.

## 8. DEV post outline

- **What it does:** the two packs, in one paragraph.
- **How it works:** the loop (OpenClaw runs Maester, Maester checks OpenClaw) and the sandbox, with the architecture diagram.
- **Demo:** the video.
- **Track:** Workshop Wonders, and the North Pole Security award.
- **OpenShell feedback** (also for the survey): the installer needs root and v0.1.13 has no Docker driver artifact; a zero-network policy must still list `/proc`, `/dev/urandom` and `/dev/null` or .NET fails to start; sandbox names are limited to 19 characters; `--upload` cannot be combined with a command and nests directories; the plugin's policy setting is global per plugin; a sandboxed agent on the `claude-cli` runtime is not actually confined (exec is not routed, host files were readable, skills are advertised at unreadable sandbox paths); `autoProviders` defaults to true; the prover and the `policy_denied` messages are excellent.
- **Setup:** repo link, the two install commands, the sandbox image build.
- **Disclosure:** Maester, Lokka (proprietary, free to use, not bundled), `aigov` and the Cloudflare pack for structure, the model providers, and that the work started on 17 Dec.
