# captured: 2026-12-19T09:25:22+11:00
# host:     agenthost, inside a fresh mcr.microsoft.com/powershell:latest container (Maester installed from the PowerShell Gallery by the README itself)
# command:  the README 'Five-minute try-it path' code blocks, verbatim except git clone -> copy (repo private until release); then counts per fixture

    Risk        LOW: text files only; no findings from the content checks
  ✓ Installed OCCFG  darrenjrobinson.openclaw-config v0.1.0  11 tests (MP.OCCFG.*)
 ✓ 6 passed  ✗ 5 failed  ! 0 errors  ? 0 investigate  – 0 skipped  – 0 not run  (11 tests, 244 ms)
### README block 2
OK    MP.OCMCP.1005  expected Failed      got Failed       Contributor inherited from a management group
OK    MP.OCMCP.1005  expected Failed      got Failed       User Access Administrator at root scope
OK    MP.OCMCP.1005  expected Failed      got Failed       Owner through group membership
OK    MP.OCMCP.1005  expected Failed      got Failed       Custom role with a write action at subscription scope
OK    MP.OCMCP.1005  expected Investigate got Investigate  Contributor on a resource group only
OK    MP.OCMCP.1005  expected Passed      got Passed       Reader and a data-read role at subscription scope
OK    MP.OCMCP.1008  expected Failed      got Failed       Exchange full_access_as_app granted (not a Graph role)
OK    MP.OCMCP.1008  expected Investigate got Investigate  Graph app role ID not in the catalogue
OK    MP.OCMCP.1008  expected Failed      got Failed       ARM user_impersonation delegated
OK    MP.OCMCP.1008  expected Failed      got Failed       Directory.AccessAsUser.All delegated
OK    MP.OCMCP.1008  expected Failed      got Failed       User.Invite.All application
OK    MP.OCMCP.1008  expected Failed      got Failed       Exchange full_access_as_app declared only
OK    MP.OCMCP.1008  expected Passed      got Passed       Directory.Read.All and User.Read only
OK    MP.OCMCP.1002  expected Failed      got Failed       User.EnableDisableAccount.All delegated
OK    MP.OCMCP.1002  expected Investigate got Investigate  Graph Sites.Selected (scope not classifiable)
OK    MP.OCMCP.1002  expected Passed      got Passed       Microsoft MCP Server gate scope on Graph with read scopes
OK    MP.OCMCP.1002  expected Passed      got Passed       MCP server's own scope plus openid and offline_access
17 of 17 cases as expected.
### counts per fixture (not part of the README)
COUNT mixed passed=6 failed=5 skipped=0 investigate=0 error=0 total=11
COUNT weak passed=0 failed=11 skipped=0 investigate=0 error=0 total=11
COUNT good passed=11 failed=0 skipped=0 investigate=0 error=0 total=11
### report location
/work/test-results/TestResults-2026-12-18-222514.html

# exit: 0
