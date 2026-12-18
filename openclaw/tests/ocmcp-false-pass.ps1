#requires -Version 7
<#
.SYNOPSIS
Offline regression harness for OCMCP false passes. Runs tests 1002, 1005 and 1008 against fake Graph and ARM data,
with Maester's request and result functions replaced by local stand-ins. No network, no tenant, no credentials.

.PARAMETER PackPath   Folder of the OCMCP pack to test (default: packs/mcp in this repo). Point it at an older copy to show what it got wrong.
Exit code: 0 when every case gives the expected result, 1 otherwise.
#>
using module Maester
param([string] $PackPath = (Join-Path $PSScriptRoot '../../packs/mcp'))
$ErrorActionPreference = 'Stop'

Get-ChildItem (Join-Path $PackPath 'helpers') -Filter *.ps1 | ForEach-Object { . $_.FullName }
foreach ($n in '1002', '1005', '1008') { . (Join-Path $PackPath "tests/Test.MP.OCMCP.$n.ps1") }

# ---------- fake directory ----------
$GraphAppId = '00000003-0000-0000-c000-000000000000'
$Resources = @(
    [pscustomobject]@{ id = 'sp-graph'; appId = $GraphAppId; displayName = 'Microsoft Graph'
        appRoles = @(
            [pscustomobject]@{ id = 'r-dir-read'; value = 'Directory.Read.All' },
            [pscustomobject]@{ id = 'r-user-invite'; value = 'User.Invite.All' },
            [pscustomobject]@{ id = 'r-mail-rw'; value = 'Mail.ReadWrite' })
        oauth2PermissionScopes = @(
            [pscustomobject]@{ id = 's-user-read'; value = 'User.Read' },
            [pscustomobject]@{ id = 's-dir-aau'; value = 'Directory.AccessAsUser.All' },
            [pscustomobject]@{ id = 's-enable'; value = 'User.EnableDisableAccount.All' },
            [pscustomobject]@{ id = 's-sites-sel'; value = 'Sites.Selected' },
            [pscustomobject]@{ id = 's-mcp-gate'; value = 'MCP.Server.Access' }) },
    [pscustomobject]@{ id = 'sp-exo'; appId = '00000002-0000-0ff1-ce00-000000000000'; displayName = 'Office 365 Exchange Online'
        appRoles = @([pscustomobject]@{ id = 'r-exo-full'; value = 'full_access_as_app' }); oauth2PermissionScopes = @() },
    [pscustomobject]@{ id = 'sp-arm'; appId = '797f4846-ba00-4fd7-ba43-dac1f8f63013'; displayName = 'Windows Azure Service Management API'
        appRoles = @(); oauth2PermissionScopes = @([pscustomobject]@{ id = 's-arm-imp'; value = 'user_impersonation' }) },
    [pscustomobject]@{ id = 'sp-mcp'; appId = 'app-mcp-resource'; displayName = 'Demo MCP'
        appRoles = @(); oauth2PermissionScopes = @([pscustomobject]@{ id = 's-mcp'; value = 'MCP.Server.Access' }) }
)
$script:Fake = $null

function Invoke-MtGraphRequest {
    param([string] $RelativeUri, [string] $Filter, [string[]] $Select, [string] $ApiVersion, [switch] $DisableCache)
    $f = $script:Fake
    if ($Filter -match "^(appId|id|clientId) eq '([^']+)'$") { $field = $Matches[1]; $val = $Matches[2] }
    switch -Regex ($RelativeUri) {
        '^applications$' { return @($f.Apps | Where-Object appId -eq $val) }
        '^servicePrincipals$' {
            $all = @($Resources) + @($f.Apps | ForEach-Object { [pscustomobject]@{ id = $_.spId; appId = $_.appId; displayName = $_.displayName; appRoleAssignmentRequired = $false; appRoles = @(); oauth2PermissionScopes = @() } })
            return @($all | Where-Object { $_.$field -eq $val })
        }
        '^servicePrincipals/([^/]+)/appRoleAssignments$' { $id = $Matches[1]; return @(($f.Apps | Where-Object spId -eq $id).appRoleAssignments) }
        '^servicePrincipals/([^/]+)/transitiveMemberOf' { $id = $Matches[1]; return @(($f.Apps | Where-Object spId -eq $id).groups) }
        '^oauth2PermissionGrants$' { return @(($f.Apps | Where-Object spId -eq $val).grants) }
        default { throw "fake Graph: no data for $RelativeUri" }
    }
}
function Invoke-MtAzureRequest {
    param([string] $RelativeUri, [string] $ApiVersion)
    switch -Regex ($RelativeUri) {
        'roleAssignments$' { return [pscustomobject]@{ value = @($script:Fake.Assignments) } }
        'roleDefinitions/([^/]+)$' { return $script:Fake.RoleDefs[$Matches[1]] }
        '^subscriptions$' { return [pscustomobject]@{ value = @([pscustomobject]@{ subscriptionId = 'sub1' }) } }
        default { throw "fake ARM: no data for $RelativeUri" }
    }
}
function Add-MtTestResultDetail { param([string] $Result, [switch] $Investigate, [string] $SkippedBecause) $script:LastInvestigate = [bool]$Investigate }

function New-App($name, [object[]] $declared = @(), [object[]] $appRoles = @(), [object[]] $grants = @(), [object[]] $groups = @()) {
    [pscustomobject]@{ appId = "app-$name"; spId = "sp-$name"; id = "obj-$name"; displayName = $name; signInAudience = 'AzureADMyOrg'
        passwordCredentials = @(); keyCredentials = @(); publicClient = $null; web = $null; api = $null; identifierUris = @()
        requiredResourceAccess = @($declared); appRoleAssignments = @($appRoles); grants = @($grants); groups = @($groups) }
}
function Decl($resourceAppId, $id, $type) { [pscustomobject]@{ resourceAppId = $resourceAppId; resourceAccess = @([pscustomobject]@{ id = $id; type = $type }) } }
function Role($resourceSpId, $roleId, $resName) { [pscustomobject]@{ resourceId = $resourceSpId; appRoleId = $roleId; resourceDisplayName = $resName } }
function Grant($resourceSpId, $scope) { [pscustomobject]@{ resourceId = $resourceSpId; scope = $scope } }
$RoleDefs = @{
    'reader'      = [pscustomobject]@{ properties = [pscustomobject]@{ roleName = 'Reader'; permissions = @([pscustomobject]@{ actions = @('*/read'); dataActions = @() }) } }
    'contributor' = [pscustomobject]@{ properties = [pscustomobject]@{ roleName = 'Contributor'; permissions = @([pscustomobject]@{ actions = @('*'); dataActions = @() }) } }
    'owner'       = [pscustomobject]@{ properties = [pscustomobject]@{ roleName = 'Owner'; permissions = @([pscustomobject]@{ actions = @('*'); dataActions = @() }) } }
    'uaa'         = [pscustomobject]@{ properties = [pscustomobject]@{ roleName = 'User Access Administrator'; permissions = @([pscustomobject]@{ actions = @('*/read', 'Microsoft.Authorization/*'); dataActions = @() }) } }
    'vm-operator' = [pscustomobject]@{ properties = [pscustomobject]@{ roleName = 'Custom VM Operator'; permissions = @([pscustomobject]@{ actions = @('Microsoft.Compute/virtualMachines/read', 'Microsoft.Compute/virtualMachines/start/action'); dataActions = @() }) } }
    'blob-reader' = [pscustomobject]@{ properties = [pscustomobject]@{ roleName = 'Storage Blob Data Reader'; permissions = @([pscustomobject]@{ actions = @('Microsoft.Storage/storageAccounts/blobServices/containers/read'); dataActions = @('Microsoft.Storage/storageAccounts/blobServices/containers/blobs/read') }) } }
}
# The real role-definition IDs for the four roles the old test hard-coded, so the old code is judged fairly.
$RealId = @{ owner = '8e3af657-a8ff-443c-a75c-2fe8c4bcb635'; contributor = 'b24988ac-6180-42a0-ab88-20f7382dd24c'; uaa = '18d7d88d-d35e-4fb5-a5c3-7773c20a72d9'; reader = 'acdd72a7-3385-48ef-bd42-f606fba81ae7' }
$Defs = @{}; foreach ($k in $RoleDefs.Keys) { $Defs[$(if ($RealId[$k]) { $RealId[$k] } else { $k })] = $RoleDefs[$k] }
function RA($principal, $roleKey, $scope) {
    $rid = if ($RealId[$roleKey]) { $RealId[$roleKey] } else { $roleKey }
    [pscustomobject]@{ properties = [pscustomobject]@{ principalId = $principal; scope = $scope; roleDefinitionId = "/providers/Microsoft.Authorization/roleDefinitions/$rid" } }
}
$Mg = '/providers/Microsoft.Management/managementGroups/mg-platform'

# ---------- cases: test, description, fake state, parameters, expected (Passed | Failed | Investigate) ----------
$Cases = @(
    @{ T = '1005'; D = 'Contributor inherited from a management group'; A = @(New-App 'azmcp'); RA = @((RA 'sp-azmcp' 'contributor' $Mg)); E = 'Failed' }
    @{ T = '1005'; D = 'User Access Administrator at root scope'; A = @(New-App 'azmcp'); RA = @((RA 'sp-azmcp' 'uaa' '/')); E = 'Failed' }
    @{ T = '1005'; D = 'Owner through group membership'; A = @(New-App 'azmcp' -groups @([pscustomobject]@{ id = 'grp-ops'; displayName = 'Ops' })); RA = @((RA 'grp-ops' 'owner' '/subscriptions/sub1')); E = 'Failed' }
    @{ T = '1005'; D = 'Custom role with a write action at subscription scope'; A = @(New-App 'azmcp'); RA = @((RA 'sp-azmcp' 'vm-operator' '/subscriptions/sub1')); E = 'Failed' }
    @{ T = '1005'; D = 'Contributor on a resource group only'; A = @(New-App 'azmcp'); RA = @((RA 'sp-azmcp' 'contributor' '/subscriptions/sub1/resourceGroups/rg1')); E = 'Investigate' }
    @{ T = '1005'; D = 'Reader and a data-read role at subscription scope'; A = @(New-App 'azmcp'); RA = @((RA 'sp-azmcp' 'reader' '/subscriptions/sub1'), (RA 'sp-azmcp' 'blob-reader' '/subscriptions/sub1')); E = 'Passed' }
    @{ T = '1008'; D = 'Exchange full_access_as_app granted (not a Graph role)'; A = @(New-App 'lokka' -appRoles @((Role 'sp-exo' 'r-exo-full' 'Office 365 Exchange Online'))); E = 'Failed' }
    @{ T = '1008'; D = 'Graph app role ID not in the catalogue'; A = @(New-App 'lokka' -appRoles @((Role 'sp-graph' 'r-unknown' 'Microsoft Graph'))); E = 'Investigate' }
    @{ T = '1008'; D = 'ARM user_impersonation delegated'; A = @(New-App 'lokka' -grants @((Grant 'sp-arm' 'user_impersonation'))); E = 'Failed' }
    @{ T = '1008'; D = 'Directory.AccessAsUser.All delegated'; A = @(New-App 'lokka' -grants @((Grant 'sp-graph' 'User.Read Directory.AccessAsUser.All'))); E = 'Failed' }
    @{ T = '1008'; D = 'User.Invite.All application'; A = @(New-App 'lokka' -appRoles @((Role 'sp-graph' 'r-user-invite' 'Microsoft Graph'))); E = 'Failed' }
    @{ T = '1008'; D = 'Exchange full_access_as_app declared only'; A = @(New-App 'lokka' -declared @((Decl '00000002-0000-0ff1-ce00-000000000000' 'r-exo-full' 'Role'))); E = 'Failed' }
    @{ T = '1008'; D = 'Directory.Read.All and User.Read only'; A = @(New-App 'lokka' -appRoles @((Role 'sp-graph' 'r-dir-read' 'Microsoft Graph')) -grants @((Grant 'sp-graph' 'User.Read'))); E = 'Passed' }
    @{ T = '1002'; D = 'User.EnableDisableAccount.All delegated'; A = @(New-App 'client' -grants @((Grant 'sp-graph' 'openid User.EnableDisableAccount.All'))); E = 'Failed' }
    @{ T = '1002'; D = 'Graph Sites.Selected (scope not classifiable)'; A = @(New-App 'client' -grants @((Grant 'sp-graph' 'Sites.Selected'))); E = 'Investigate' }
    @{ T = '1002'; D = 'Microsoft MCP Server gate scope on Graph with read scopes'; A = @(New-App 'client' -grants @((Grant 'sp-graph' 'MCP.Server.Access User.Read'))); E = 'Passed' }
    @{ T = '1002'; D = "MCP server's own scope plus openid and offline_access"; A = @(New-App 'client' -grants @((Grant 'sp-mcp' 'MCP.Server.Access'), (Grant 'sp-graph' 'openid offline_access'))); E = 'Passed' }
)

$fail = 0
foreach ($c in $Cases) {
    $script:Fake = [pscustomobject]@{ Apps = $c.A; Assignments = @($c.RA); RoleDefs = $Defs }
    $script:OcSpCache = $null; $script:OcGraphCatalog = $null; $script:LastInvestigate = $false
    $appId = $c.A[0].appId
    try {
        $r = switch ($c.T) {
            '1005' { Test-Ocmcp1005 -AzureIdentityAppIds @($appId) -AzureSubscriptionIds @('sub1') }
            '1008' { Test-Ocmcp1008 -GraphMcpAppIds @($appId) }
            '1002' { Test-Ocmcp1002 -ClientAppIds @($appId) }
        }
        $got = if ($r -eq $true) { 'Passed' } elseif ($r -eq $false) { 'Failed' } elseif ($script:LastInvestigate) { 'Investigate' } else { 'Skipped' }
    } catch { $got = 'Error: ' + $_.Exception.Message.Split([char]10)[0] }
    $ok = ($got -eq $c.E)
    if (-not $ok) { $fail++ }
    '{0}  MP.OCMCP.{1}  expected {2,-11} got {3,-11}  {4}' -f $(if ($ok) { 'OK  ' } else { 'MISS' }), $c.T, $c.E, $got, $c.D
}
''
'{0} of {1} cases as expected.' -f ($Cases.Count - $fail), $Cases.Count
exit [int]($fail -gt 0)
