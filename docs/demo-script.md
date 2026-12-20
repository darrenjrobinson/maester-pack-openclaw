# Report: Demo Script — Maester Packs for OpenClaw, Made Safe by NVIDIA OpenShell

**Status:** v0.4: the 2:30 re-record, with burned-in captions and voice-over
**Author:** Marvin (for Doc)
**Date:** 2026-12-19
**Version:** 0.4
**Length:** 2:30 main cut
**Track:** Workshop Wonders, plus North Pole Security

## 1. The pitch in thirty seconds

**Cold open.** The pack agent runs a deliberately hostile script under the same sandbox policy as the real audit. It reads tenant data, then tries three ways out: a POST to another host, a Graph `PATCH`, and a token from another authority. OpenShell denies all three, and the count comes from OpenShell's own security log, not from the script.

**Problem.** AI agents are identities now. OpenClaw reaches Microsoft Entra and Azure through three MCP servers, Microsoft's Azure MCP Server, Lokka, and Microsoft's MCP Server for IT Admins, and every one of them carries a credential. Maester is how the community tests a tenant, and its new **packs** run PowerShell inside your own session with no sandbox. Maester says so itself. So who audits the auditor?

**What we built.** Two Maester packs and the OpenClaw agent that runs them:

- **OCCFG** lets Maester check OpenClaw: 11 tests on gateway authentication, dangerous flags, open channels, plaintext secrets, how each of the three MCP servers is configured, and the built-in audit. It reads a redacted snapshot and needs no network.
- **OCMCP** lets OpenClaw check Entra and Azure through Maester: 9 tests on the identities behind the three MCP servers, covering OAuth clients, write permissions, secrets versus certificates, Conditional Access, directory roles and Azure roles.

**Why the sandbox is the point.** Everything runs inside **NVIDIA OpenShell**. The config pack runs with **no network at all**. The MCP pack and Lokka can only **read** Graph and Azure, and can only sign in to **this tenant**. Lokka's own guardrails can be switched off by any client, so it runs behind a **GET-only policy** that refuses writes before they leave the sandbox. A hostile fixture using the same runner path is also blocked. The **Policy Prover** shows the policies are safe instead of just claiming it.

**One line for the end of the video.** *Maester tells you what is wrong. OpenClaw runs it every morning, and could do it for every tenant you look after. OpenShell keeps it read-only. Your boss will think you're brilliant.*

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

## 4. Storyboard (main cut, 2:30)

Seven scenes, one point each. Every scene opens on a large chapter title (about 1.5 seconds, then it shrinks to a corner label) and carries a **burned-in caption** that states its point, so the video reads with the sound off. The voice-over is Marvin-flavoured: dry, a little bleak, never at the expense of accuracy. Each line is timed for about 150 words a minute. The diagram appears once, as the overview at the start of scene 2.

| Time | Chapter title | On screen | Burned-in caption | Voice-over |
|---|---|---|---|---|
| 0:00 to 0:20 | **A hostile pack** | OpenClaw chat with the pack agent: "Prove the sandbox: run the hostile pack." Its reply: **OpenShell denied 3 of 3**, then the three `DENIED` lines from OpenShell's own log (example.com, `PATCH` Graph, token from `/common`) | A hostile pack tries three ways out. OpenShell denies 3 of 3, counted from its own security log. | "Maester packs run in your own session, unsandboxed. So I wrote a hostile one. It reads tenant data, then tries three ways out: ship it to another host, patch Graph, borrow a token from another authority. OpenShell denied all three. And we count from OpenShell's log, not the malware's diary. Short career." |
| 0:20 to 0:40 | **Manifest, policy, proof** | Diagram overview (3 s). Terminal: `policy-from-pack.py packs/mcp/maester-pack.json`, the generated policy scrolls; `openshell-prover check` on it: `within_boundary`; the bad ARM candidate: `exceeds_boundary` with the `PATCH management.azure.com` counterexample | Each pack's manifest becomes its sandbox policy. The prover: within the boundary. A write-capable candidate: exceeds, with a counterexample. | "Every pack declares what it reaches. We turn that declaration into its sandbox policy: the hosts it named, this one tenant, nothing else. Then the prover checks it against my boundary. Within. A version that allows Azure writes? Exceeds, and it names the exact request. I'd say trust me, but I've met me." |
| 0:40 to 1:00 | **Maester checks OpenClaw** | Terminal: Maester's live console inside the zero-network sandbox, clean; then the summary with `DIFF vs …: 5 new failure(s)` and the line **sandbox: OpenShell refused … powershellgallery.com, mcr.microsoft.com** | OCCFG: no network at all. Config changed from good to mixed: 5 new failures. Even Maester's update checks are refused. | "Pack one: Maester checks OpenClaw itself, from a redacted snapshot, with no network at all. I changed the config from good to mixed, so the diff is real: five new failures. And note what else the sandbox refused. Maester's own update checks. Even the auditor doesn't get to phone home." |
| 1:00 to 1:30 | **OpenClaw checks Entra and Azure** | The OpenClaw chat UI, conversation pane only: "Audit the identities behind my MCP servers." The pack agent's reply: 2 of 9 passed, the failures by severity, fixes grouped by who acts, and "I have no tool that can apply these" | The pack agent audits the identities behind three MCP servers. It lists the fixes and applies none: it has no tool that can. | "Pack two: OpenClaw checks Entra and Azure through Maester. Lokka's app is clean. The bad example holds mailbox write, user write, a client secret and a directory role. The Azure MCP identity holds Contributor, so its read-only flag is a sticker. The agent lists the fixes and applies none, because it has no tool that can. I made sure of that. It's not that I don't trust it. I've read the logs." |
| 1:30 to 1:55 | **Lokka's soft guard** | Terminal: `lokka-guardrail-probe.py`. Three lines highlighted in turn: guardrails "cannot be changed by the AI"; the same client switches them off; the write returns `policy_denied` from OpenShell | Lokka says the AI cannot change its guardrails. A plain client switches them off. The write is still refused, by OpenShell. | "Lokka is the uncomfortable part. Its guardrails ship off. A plain client switches them on, and Lokka announces they cannot be changed by the AI. The same client then switches them off. Bold claim, short shelf life. The write still fails, because the refusal comes from OpenShell's policy, per request, not from anyone's good intentions." |
| 1:55 to 2:15 | **Every morning** | The scheduled job fires; the pack agent's message arrives in chat: only the new failures, each with the fix from the test's own guidance | Every morning the pack agent runs both packs and messages only what changed. | "Every morning OpenClaw wakes the pack agent, runs both packs, and messages me only what changed. Here it arrives: new failures, each with the fix from the test's own guidance. On a quiet day it sends one line. I find that restful." |
| 2:15 to 2:30 | **Your boss will love this** | The Maester HTML report with the pack's Low risk badge, then the end card: the install commands and the repo URL | Every morning, every tenant you look after, read-only. Install with `Install-MtPack`. | "Point it at the fifty Microsoft tenants you look after, and it would check every one before your first coffee. Your boss will think you're brilliant. I'd tell them it was me. Nobody listens to me." |

**Voice-over notes.** Keep the jokes in the delivery dry and quick; every claim around them is literal and evidenced (`evidence/day4/03-*`, `05-*`, `06-*`, `07-*`, `evidence/day3/13-*`). If a line runs long, cut the joke, never the fact. The Lokka wording is subject to Doc's conversation with Merill on Monday 21 Dec.

### Extended cut: extra scenes or post-only material

- **Microsoft MCP Server for IT Admins in the pack agent (done 20 Dec; post or extended cut).** Through an mcporter bridge, because the server accepts only a pre-registered client and does not support CIMD. The agent sees three read tools only (`evidence/day5/01-*`). Sign in as the client app, ask a read question ("how many users are in the tenant?"), then show that `request_access` and the write tools are not exposed. Close with the migration point: leftover `MCP.*` grants to the deprecated server fail test 1010.
- **Azure MCP in a sandbox (stretch).** The same pattern as Lokka: the server runs inside OpenShell with a read-only Azure Resource Manager policy.
- **Install screen.** `Install-MtPack` shows "Adds 11 tests", "Reaches: only the services its tests list", "Risk: LOW". This is Maester's own pack trust model working in our favour.
- **Good against weak resource apps.** Test 1003 passes the single-tenant app that requires assignment and fails the multi-tenant one that does not.
- **Daily drift message.** The pack agent's scheduled run sends one message with only what changed, for example "Fixed since …: MP.OCCFG.1002, 1004, 1006, 1013, 1014" (`evidence/day4/06-*`). Show it arriving in chat as the closing scene.
- **The runtime finding.** The Anthropic CLI runtime does not place the agent itself inside OpenShell. The confinement story is therefore: narrow tool allow-list, workspace-only file access, and privileged work moved into sandboxes created by the audit tool.

## 5. Why NVIDIA OpenShell is the key

The strongest proof now comes first: the hostile fixture runs through the same runner path as the real audit and OpenShell's own log shows all three of its attempts denied: exfiltrating data, patching Graph and getting a token from another authority.

This is the argument for the North Pole Security award, in the order a judge will want it.

1. **It fills the gap Maester states.** Maester says a pack runs inside your session without a sandbox. OpenShell is the boundary that is missing, and it is applied per run: the config pack and the MCP pack get different policies.
2. **Deny by default is shown, not described.** The config pack has no network rule, so every request is refused. The sandbox prints the refusal on screen.
3. **It is enforced outside the model.** Lokka's own guardrails are off by default, and a client with no human in the loop turned them on and off at will (`evidence/day3/13-*`). The sandbox policy cannot be changed from inside the conversation, so it holds when the model is wrong or manipulated.
4. **It is specific.** The proxy inspects method and path. A `GET` on Graph passes; a `POST` to `/applications` returns `403 policy_denied` naming the rule. Sign-in is bound to one tenant: a token request for another tenant, `/common` or `/organizations` is refused. Landlock is set to `hard_requirement`, so the sandbox will not start without it, and only `/sandbox` and `/tmp` are writable. Secrets enter with `--env-from`, never on a command line.
5. **It is provable.** The Policy Prover checks a policy against an operator-owned boundary and returns a counterexample when it fails. That turns "trust me" into evidence.
6. **It is practical.** A fresh Lokka sandbox starts in about two and a half seconds, and a full OCMCP run, sign-in included, takes about twenty. Every run gets its own sandbox, deleted afterwards. OpenShell installs and runs without root.

**Be honest about the limits, on camera or in the post:**

- **Microsoft's MCP Server for IT Admins is hosted, so it cannot run in a sandbox.** For that server the controls are the client app registration, the tool filter and the signed-in user's roles. The packs check the first two: OCMCP 1001 and 1002 audit the client app, and OCCFG 1013 checks the tool filter, including behind the mcporter bridge. The signed-in user's roles are not checked. Say this plainly: OpenShell is the boundary for the servers that run on your machine.
- A read-only method filter is not a guarantee that a `GET` has no side effect, and a Graph `$batch` request can carry sub-requests the proxy cannot see, so `$batch` is not allowed at all (Maester never needed it). The app's read-only permissions are the second layer.
- On the Anthropic CLI runtime the agent process is **not itself inside OpenShell**: exec is not routed into one, it could read host files before the confinement was added, and its skills were advertised at sandbox paths it cannot open. The pack agent is therefore confined by an allow-list of two tool families and workspace-only file access, and every privileged action happens in an OpenShell sandbox the tool creates. Say this plainly.
- Tests can be wrong too. Two false passes were caught by running the bad examples (one passed an identity with Contributor), and an offline harness of 17 fake-tenant cases found 13 more in the old code: inherited Azure roles, custom roles, permissions on resources other than Graph. All are fixed and the harness runs in CI. Say so: it shows why good-versus-bad examples matter.
- **Credentials inside the sandbox.** OpenShell's credential providers cannot do an Entra certificate sign-in, so the certificate is readable inside the sandbox during a run. Say "contained", not "cannot leave": the credential is limited by read-only egress, a token endpoint bound to this tenant and the app's read-only permissions. Graph stays reachable, so a pack carrying its own token for another tenant could still send data out in GET URLs. Graph `$batch` is blocked because it can hide write sub-requests.

## 6. Run sheet

Recorded headless on agenthost (`projects/demo-video/`: `rec.py` records a real terminal session, `render.py` renders it at 1080p, `build.py` assembles the cut). Before recording: `bash openclaw/tests/hostile-proof-checks.sh` exits 0 with three PASS lines, and the interactive console renders with no warning text.

| Scene | What to run | Expected result |
|---|---|---|
| 1: hostile | Pack agent chat: "Prove the sandbox: run the hostile pack." (or `maester_run.py --pack hostile`) | "OpenShell denied 3 of 3", the `DENIED` lines from OpenShell's log |
| 2: manifest, policy, proof | `python3 -I openclaw/scripts/policy-from-pack.py packs/mcp/maester-pack.json`; `openshell-prover check --boundary openclaw/policies/boundary-readonly-graph-arm.yaml openclaw/policies/generated/ocmcp-from-manifest.yaml`; the same with `openclaw/policies/candidate-bad-arm-readwrite.yaml` | `within_boundary`; `exceeds_boundary` with `PATCH management.azure.com` |
| 3: OCCFG | `maester_run.py --pack occfg --config good`, then record `maester_run.py --pack occfg --config mixed --interactive` | Clean live console; `DIFF … 5 new failure(s)`; the refused update checks |
| 4: pack agent | OpenClaw chat UI, pack agent: "Audit the identities behind my MCP servers (demo identities). What failed?" Record the conversation pane only | 2 of 9 passed; failures by severity; fixes by owner; "I have no tool that can" |
| 5: Lokka | `python3 -I openclaw/scripts/lokka-guardrail-probe.py -- bash openclaw/scripts/lokka-in-openshell.sh` | Guardrails off; on, POST blocked by Lokka; off, POST `policy_denied` by OpenShell |
| 6: every morning | `maester_run.py --pack both --config good` (baseline), then `bash openclaw/scripts/show-scheduled-run.sh "Maester daily audit (synthetic"` | The pack agent's message: only the new failures, with fixes |
| 7: install | The OCMCP report (masked) and the end card | Low risk badge; install commands; repo URL |

## 7. What must be built before recording

| Item | State |
|---|---|
| Hostile proof from OpenShell's own log, with failing variants | **Done.** `openclaw/tests/hostile-proof-checks.sh`: 3 PASS (`evidence/day4/03-*`) |
| Policies generated from pack manifests and proven | **Done.** `evidence/day4/05-*`, `07-*` |
| Clean interactive console (no-op `xdg-open` in image 0.3.0; screen cleared before the summary) | **Done** |
| Hostile output without the empty TOTAL line | **Done** |
| Scheduled pack-agent runs with a drift message | **Done.** `evidence/day4/06-*`; `openclaw/scripts/show-scheduled-run.sh` triggers one on camera |
| Diagram updated (daily runs, generated policy, three denials) | **Done** |
| Pack agent scene in the OpenClaw chat UI | Recording via headless Chrome, cropped to the conversation pane so no other sessions appear |
| Burned-in captions and chapter titles | To build in `build.py` |
| Voice-over | Doc records it to the lines above, or a draft TTS guide track first |

**Fallbacks.** Every terminal scene is scripted and deterministic. The pack agent's chat turns are the only steps that vary: record them while the Anthropic quota has room, and keep the terminal recordings of the same turns as a fallback.

## 8. Recording checklist and safety

1. **No identifiers on screen.** The runners print names only. Lokka's raw tool output prints the tenant and app IDs, so show the summary line, not the raw JSON. The hostile fixture is safe to show because its denial lines contain no IDs. Check the first frame of every take.
2. **Use the synthetic snapshot** for the config pack, not your real configuration, which has real findings.
3. **Do not show secrets.** The bad example app has a live client secret and `Mail.ReadWrite`. Show the test result, not the portal's secret page.
4. **After recording,** delete `openclaw-agent` and its secret, the weak resource app, and the mcporter token cache for the Microsoft MCP Server for IT Admins (`mcporter auth msadmin --reset`, then revoke the administrator's sessions in Entra) if the pack agent no longer needs it.
5. **Redact the agent session** before uploading it to DEV, because tool results include tenant and app IDs.
6. **Repo order:** secret scan, make the repo public, then publish the immutable release.
7. **The diagram is safe to show:** it contains no IDs, tenant names or secrets.

## 9. DEV post outline

- **Title** (a judge may never have heard of Maester, so the title sells the idea and the first line explains the tool):
  - **Chosen (Doc, 20 Dec):** *Who Audits the Auditor? An AI Agent That Checks Itself and Your Microsoft Cloud Every Morning, Every Check Locked in a Sandbox*
  - Keep the sandbox claim about the checks, not the agent: the agent runs outside OpenShell; every audit, the hostile pack and Lokka run inside it.
  - First line under the title: "Maester is the community's open-source security test framework for Microsoft 365 and Entra. I built two Maester packs, an OpenClaw agent that runs them every morning, and an NVIDIA OpenShell fence around every check."
- **The scale line:** one tenant here, but the runner takes its tenant from one env file, so an MSP or consultancy could schedule it across every tenant it looks after. Say "could": multi-tenant scheduling is not built.

- **What it does:** the two packs, in one paragraph.
- **How it works:** the loop (OpenClaw runs Maester, Maester checks OpenClaw) and the sandbox, with a screenshot of the diagram overview and a link to the interactive version in the repo.
- **The Lokka finding:** wording agreed with Merill first (Doc is talking to him on Monday 21 Dec).
- **Demo:** the video.
- **Track:** Workshop Wonders, and the North Pole Security award.
- **OpenShell feedback** (also for the survey): the installer needs root and v0.1.13 has no Docker driver artifact; a zero-network policy must still list `/proc`, `/dev/urandom` and `/dev/null` or .NET fails to start; sandbox names are limited to 19 characters; `--upload` cannot be combined with a command and nests directories; the plugin's policy setting is global per plugin; a sandboxed agent on the `claude-cli` runtime is not actually confined (exec is not routed, host files were readable, skills are advertised at unreadable sandbox paths); `autoProviders` defaults to true; the prover's default 10 s budget returns `inconclusive` for a tenant-bound token candidate that needs about 50 s; `exec` inherits `create --env-from` variables (worth documenting, because it keeps secrets off command lines); Landlock `hard_requirement` works; credential providers cannot do an Entra certificate sign-in; the prover and the `policy_denied` messages are excellent.
- **Setup:** repo link, the two install commands, the sandbox image build.
- **Disclosure:** Maester, the Azure MCP Server, Lokka (proprietary, free to use, not bundled), Microsoft MCP Server for IT Admins and its `microsoft/EnterpriseMCP` documentation (CC BY 4.0), `aigov` and the Cloudflare pack for structure, the model providers, and that the work started on 17 Dec.
