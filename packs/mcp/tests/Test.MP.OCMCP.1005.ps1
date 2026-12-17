function Test-Ocmcp1005 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1005',
        Title    = 'Azure identities behind the Azure MCP and Lokka are least privilege',
        Product  = 'entra',
        Feature  = 'azure-rbac',
        Area     = 'agent-identity',
        Severity = 'High',
        Service  = ('Graph', 'Azure')
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClawMcp.AzureIdentityAppIds')]
        [string[]] $AzureIdentityAppIds = @(),

        [MaesterParameter(Setting = 'OpenClawMcp.AzureSubscriptionIds')]
        [string[]] $AzureSubscriptionIds = @()
    )
    if (-not $AzureIdentityAppIds -or $AzureIdentityAppIds.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Azure identity is listed. Set OpenClawMcp.AzureIdentityAppIds in GlobalSettings.'
        return $null
    }
    $privileged = @{
        '8e3af657-a8ff-443c-a75c-2fe8c4bcb635' = 'Owner'
        'b24988ac-6180-42a0-ab88-20f7382dd24c' = 'Contributor'
        '18d7d88d-d35e-4fb5-a5c3-7773c20a72d9' = 'User Access Administrator'
        'f58310d9-a9f6-439a-9e8d-f62e7b41a168' = 'Role Based Access Control Administrator'
    }
    $subs = @($AzureSubscriptionIds)
    if ($subs.Count -eq 0) { $subs = @(Get-OcAzureList -RelativeUri 'subscriptions' -ApiVersion '2022-12-01' | ForEach-Object { $_.subscriptionId }) }
    # Read every role assignment once. A pass is only allowed when the assignments were actually read.
    $assignments = @()
    foreach ($sub in $subs) {
        foreach ($ra in @(Get-OcAzureList -RelativeUri "subscriptions/$sub/providers/Microsoft.Authorization/roleAssignments" -ApiVersion '2022-04-01')) {
            $assignments += [pscustomobject]@{ Subscription = $sub; PrincipalId = $ra.properties.principalId; Scope = $ra.properties.scope; RoleDefinitionId = (($ra.properties.roleDefinitionId -split '/')[-1]) }
        }
    }
    if ($assignments.Count -eq 0) {
        Add-MtTestResultDetail -Investigate -Result 'No role assignments could be read, so no identity can be judged. Check that the scanning identity has Reader on the subscription.'
        return $null
    }
    $lines = @(); $bad = 0
    foreach ($id in $AzureIdentityAppIds) {
        $sp = Invoke-MtGraphRequest -RelativeUri 'servicePrincipals' -Filter "appId eq '$id'" -Select @('id', 'displayName') | Select-Object -First 1
        if (-not $sp) { $bad++; $lines += "- An identity listed in the settings was **not found** in this tenant."; continue }
        $roles = @($assignments | Where-Object { $_.PrincipalId -eq $sp.id -and $_.Scope -eq "/subscriptions/$($_.Subscription)" -and $privileged.ContainsKey($_.RoleDefinitionId) } | ForEach-Object { $privileged[$_.RoleDefinitionId] } | Sort-Object -Unique)
        $total = @($assignments | Where-Object { $_.PrincipalId -eq $sp.id }).Count
        if ($roles.Count -eq 0) { $lines += "- **$($sp.displayName)**: no Owner, Contributor or access-administrator role at subscription scope ($total role assignment(s) read for this identity)." }
        else { $bad++; $lines += "- **$($sp.displayName)** holds **$($roles -join ', ')** at subscription scope." }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("An identity used by an MCP server can change Azure resources. The Azure MCP's ``--read-only`` flag is only a client-side switch, and Lokka has no such switch the model cannot change, so the role assignment is the real guard:`n`n" + ($lines -join "`n"))
    return $false
}
