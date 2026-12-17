<#
.SYNOPSIS
Read-only inventory of the demo apps and the Azure role assignments, with sanitised output (names only, no IDs).
.NOTES
Needs MAESTER_TENANT_ID, MAESTER_CLIENT_ID, MAESTER_CERT_PEM, MAESTER_KEY_PEM, MAESTER_PFX_PATH, MAESTER_PFX_PASSWORD,
MAESTER_AZURE_SUBSCRIPTION_ID and the app IDs MAESTER_LOKKA_APP_ID, MAESTER_AZUREMCP_APP_ID, MAESTER_MSMCP_APP_ID, MAESTER_DEMOMCP_APP_ID, MAESTER_WEAKMCP_APP_ID.
Every Graph read follows paging: a page holds 100 service principals by default, and a script that stops at page one misses objects.
#>
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
Import-Module Microsoft.Graph.Authentication; Import-Module Az.Accounts
function Get-All($uri) { $o = @(); do { $r = Invoke-MgGraphRequest -Uri $uri; $o += @($r.value); $uri = $r.'@odata.nextLink' } while ($uri); $o }
$c = [Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPemFile($env:MAESTER_CERT_PEM, $env:MAESTER_KEY_PEM)
Connect-MgGraph -TenantId $env:MAESTER_TENANT_ID -ClientId $env:MAESTER_CLIENT_ID -Certificate $c -NoWelcome | Out-Null
$graph = (Get-All 'v1.0/servicePrincipals?$filter=appId eq ''00000003-0000-0000-c000-000000000000''&$select=id,appRoles,oauth2PermissionScopes') | Select-Object -First 1
$rn = @{}; $graph.appRoles | ForEach-Object { $rn[$_.id] = $_.value }
$sn = @{}; $graph.oauth2PermissionScopes | ForEach-Object { $sn[$_.id] = $_.value }
$role = @{ $env:MAESTER_CLIENT_ID = 'Maester pack (read-only)'; $env:MAESTER_LOKKA_APP_ID = 'Lokka (good example)'; $env:MAESTER_AZUREMCP_APP_ID = 'Azure MCP'; $env:MAESTER_MSMCP_APP_ID = 'Microsoft MCP client'; $env:MAESTER_DEMOMCP_APP_ID = 'Demo MCP resource (good)'; $env:MAESTER_WEAKMCP_APP_ID = 'Demo MCP resource (weak)' }
$apps = Get-All 'v1.0/applications?$select=id,appId,displayName,signInAudience,passwordCredentials,keyCredentials,requiredResourceAccess,publicClient,web,api,identifierUris&$top=999'
$sps  = Get-All 'v1.0/servicePrincipals?$select=id,appId,displayName,appRoleAssignmentRequired&$top=999'
"Service principals in tenant (all pages): $($sps.Count)"
$names = @{}; $sps | ForEach-Object { $names[$_.id] = $_.displayName }
foreach ($a in $apps | Where-Object { $role.ContainsKey($_.appId) -or $_.displayName -eq 'openclaw-agent' }) {
    $label = if ($role.ContainsKey($a.appId)) { $role[$a.appId] } else { 'BAD EXAMPLE' }
    "=== [$label] $($a.displayName)"
    "    credentials : secrets=$(@($a.passwordCredentials).Count) certificates=$(@($a.keyCredentials).Count)"
    if ($a.api.oauth2PermissionScopes.Count -gt 0 -or $a.identifierUris.Count -gt 0) {
        "    exposes API : uri=[$((($a.identifierUris) -join ', ') -replace '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}','<id>')] scopes=[$((($a.api.oauth2PermissionScopes | ForEach-Object { $_.value }) -join ', '))] audience=$($a.signInAudience)"
    }
    "    redirects   : public=[$(($a.publicClient.redirectUris) -join ', ')] web=[$(($a.web.redirectUris) -join ', ')]"
    $req = foreach ($rr in $a.requiredResourceAccess) { foreach ($ra in $rr.resourceAccess) { $t = if ($ra.type -eq 'Role') { 'App' } else { 'Deleg' }; $n = if ($ra.type -eq 'Role') { $rn[$ra.id] } else { $sn[$ra.id] }; "${t}:$n" } }
    "    declared    : $((($req | Sort-Object) -join ', '))"
    $sp = $sps | Where-Object appId -eq $a.appId | Select-Object -First 1
    if (-not $sp) { "    service principal: none"; continue }
    "    assignment required : $($sp.appRoleAssignmentRequired)"
    $g = Get-All "v1.0/servicePrincipals/$($sp.id)/appRoleAssignments"
    "    granted app roles : $(((@($g) | ForEach-Object { $rn[$_.appRoleId] }) | Sort-Object) -join ', ')"
    $d = Get-All "v1.0/oauth2PermissionGrants?`$filter=clientId eq '$($sp.id)'"
    "    granted delegated : $((@($d) | ForEach-Object { $_.scope.Trim() }) -join ' | ')"
    "    directory roles   : $(@(Get-All "v1.0/servicePrincipals/$($sp.id)/memberOf").Count)"
}

"=== Tenant protection"
"Security Defaults enabled: $((Invoke-MgGraphRequest -Uri 'v1.0/policies/identitySecurityDefaultsEnforcementPolicy').isEnabled)"
$pol = Get-All 'v1.0/identity/conditionalAccess/policies'
"Conditional Access policies: $($pol.Count)"
$spName = @{}; $sps | ForEach-Object { $spName[$_.appId] = $_.displayName }
foreach ($x in $pol) {
    $apps = $x.conditions.applications.includeApplications | ForEach-Object { if ($_ -in 'All','None','Office365') { $_ } elseif ($spName.ContainsKey($_)) { $spName[$_] } else { '(app not resolved)' } }
    $inc  = @(); if ($x.conditions.users.includeUsers) { $inc += ($x.conditions.users.includeUsers | ForEach-Object { if ($_ -in 'All','None','GuestsOrExternalUsers') { $_ } else { 'user' } }) }
    if ($x.conditions.users.includeRoles) { $inc += "roles($(@($x.conditions.users.includeRoles).Count))" }
    $exc  = @($x.conditions.users.excludeUsers).Count
    "  [{0}] state={1}" -f $x.displayName, $x.state
    "      users include: $($inc -join ', ') | exclude: $exc user(s) | apps: $($apps -join ', ')"
    "      grant: $((@($x.grantControls.builtInControls) -join ', ')) ($($x.grantControls.operator))"
}
Disconnect-MgGraph | Out-Null
Disable-AzContextAutosave -Scope Process | Out-Null
$sec = ConvertTo-SecureString $env:MAESTER_PFX_PASSWORD -AsPlainText -Force
Connect-AzAccount -ServicePrincipal -ApplicationId $env:MAESTER_CLIENT_ID -Tenant $env:MAESTER_TENANT_ID -CertificatePath $env:MAESTER_PFX_PATH -CertificatePassword $sec -Scope Process | Out-Null
$sub = $env:MAESTER_AZURE_SUBSCRIPTION_ID
$defs = @{}; ((Invoke-AzRestMethod -Path "/subscriptions/$sub/providers/Microsoft.Authorization/roleDefinitions?api-version=2022-04-01").Content | ConvertFrom-Json).value | ForEach-Object { $defs[$_.id] = $_.properties.roleName }
$asg = ((Invoke-AzRestMethod -Path "/subscriptions/$sub/providers/Microsoft.Authorization/roleAssignments?api-version=2022-04-01").Content | ConvertFrom-Json).value
"=== Azure role assignments visible to the read-only app: $(@($asg).Count)"
foreach ($x in $asg) {
    # Show only this project's identities by name; other principals in the subscription stay anonymous.
    $ours = @('Lokka (OpenClaw)', 'Azure MCP (OpenClaw)', 'Maester OpenClaw Pack', 'openclaw-agent')
    $who = $names[$x.properties.principalId]
    if ($who -notin $ours) { $who = "(other $($x.properties.principalType))" }
    $where = if ($x.properties.scope -eq "/subscriptions/$sub") { 'SUBSCRIPTION' } else { 'single resource/group' }
    '  {0,-34} {1,-34} {2}' -f $who, $defs[$x.properties.roleDefinitionId], $where
}
$w = Invoke-AzRestMethod -Method PUT -Path "/subscriptions/$sub/resourcegroups/maester-write-probe-should-fail?api-version=2021-04-01" -Payload '{"location":"australiaeast"}'
"Write probe with the read-only app (create a resource group): HTTP $($w.StatusCode) $(($w.Content | ConvertFrom-Json).error.code)"
Disconnect-AzAccount | Out-Null
