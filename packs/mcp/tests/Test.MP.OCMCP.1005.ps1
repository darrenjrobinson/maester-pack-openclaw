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
    $subs = @($AzureSubscriptionIds)
    if ($subs.Count -eq 0) { $subs = @(Get-OcAzureList -RelativeUri 'subscriptions' -ApiVersion '2022-12-01' | ForEach-Object { $_.subscriptionId }) }
    # The subscription-level list returns assignments at, above (management group, root) and below the subscription.
    # A pass is only allowed when the assignments were actually read.
    $assignments = @()
    foreach ($sub in $subs) {
        foreach ($ra in @(Get-OcAzureList -RelativeUri "subscriptions/$sub/providers/Microsoft.Authorization/roleAssignments" -ApiVersion '2022-04-01')) {
            $scope = [string]$ra.properties.scope
            $level = if ($scope -eq '/') { 'root' }
                     elseif ($scope -like '/providers/Microsoft.Management/managementGroups/*') { 'management group' }
                     elseif ($scope -eq "/subscriptions/$sub") { 'subscription' }
                     elseif ($scope -like "/subscriptions/$sub/*") { 'below' }
                     else { 'other' }
            $assignments += [pscustomobject]@{ Subscription = $sub; PrincipalId = $ra.properties.principalId; Level = $level; RoleDefinitionId = (($ra.properties.roleDefinitionId -split '/')[-1]) }
        }
    }
    if ($assignments.Count -eq 0) {
        Add-MtTestResultDetail -Investigate -Result 'No role assignments could be read, so no identity can be judged. Check that the scanning identity has Reader on the subscription.'
        return $null
    }
    # A role can change resources if any action or data action is not a read. Custom roles are judged the same way.
    $roleInfo = @{}
    foreach ($a in $assignments) {
        if ($roleInfo.ContainsKey($a.RoleDefinitionId)) { continue }
        $info = [pscustomobject]@{ Name = $a.RoleDefinitionId; CanWrite = $null }
        try {
            $d = @(Get-OcAzureList -RelativeUri "subscriptions/$($a.Subscription)/providers/Microsoft.Authorization/roleDefinitions/$($a.RoleDefinitionId)" -ApiVersion '2022-04-01') | Select-Object -First 1
            if ($d -and $d.properties) {
                $ops = @(@($d.properties.permissions | ForEach-Object { $_.actions }) + @($d.properties.permissions | ForEach-Object { $_.dataActions }) | Where-Object { $_ })
                $info = [pscustomobject]@{ Name = $d.properties.roleName; CanWrite = [bool](@($ops | Where-Object { $_ -notmatch '/read$' }).Count) }
            }
        } catch { }
        $roleInfo[$a.RoleDefinitionId] = $info
    }
    $lines = @(); $bad = 0; $investigate = 0
    foreach ($id in $AzureIdentityAppIds) {
        $sp = Invoke-MtGraphRequest -RelativeUri 'servicePrincipals' -Filter "appId eq '$id'" -Select @('id', 'displayName') | Select-Object -First 1
        if (-not $sp) { $bad++; $lines += "- An identity listed in the settings was **not found** in this tenant."; continue }
        $principals = @{ [string]$sp.id = 'directly' }
        $groupsRead = $true
        try { foreach ($g in @(Invoke-MtGraphRequest -RelativeUri "servicePrincipals/$($sp.id)/transitiveMemberOf/microsoft.graph.group" -Select @('id', 'displayName'))) { $principals[[string]$g.id] = "through group $($g.displayName)" } }
        catch { $groupsRead = $false }
        $mine = @($assignments | Where-Object { $principals.ContainsKey([string]$_.PrincipalId) })
        $high = @(); $low = @(); $unread = @()
        foreach ($m in $mine) {
            $r = $roleInfo[$m.RoleDefinitionId]
            $how = $principals[[string]$m.PrincipalId]
            if ($null -eq $r.CanWrite) { $unread += "role $($r.Name) at $($m.Level) scope ($how)"; continue }
            if (-not $r.CanWrite) { continue }
            if (('root', 'management group', 'subscription') -contains $m.Level) { $high += "**$($r.Name)** at $($m.Level) scope ($how)" }
            elseif ($m.Level -eq 'below') { $low += "$($r.Name) on a resource group or resource ($how)" }
        }
        $high = @($high | Sort-Object -Unique); $low = @($low | Sort-Object -Unique)
        $groupNote = if ($groupsRead) { "$($principals.Count - 1) group membership(s) checked" } else { 'group memberships could not be read' }
        if ($high.Count) { $bad++; $lines += "- **$($sp.displayName)** holds " + ($high -join '; ') + '.' }
        elseif ($low.Count -or $unread.Count -or -not $groupsRead) {
            $investigate++
            $parts = @()
            if ($low.Count) { $parts += 'can change resources below the subscription: ' + ($low -join '; ') }
            if ($unread.Count) { $parts += 'role definition(s) could not be read: ' + ($unread -join '; ') }
            if (-not $groupsRead) { $parts += 'group memberships could not be read, so inherited roles are unknown' }
            $lines += "- **$($sp.displayName)**: " + ($parts -join '. ') + '.'
        }
        else { $lines += "- **$($sp.displayName)**: no role that can change resources at subscription scope or above ($($mine.Count) role assignment(s) read, $groupNote)." }
    }
    if ($bad -gt 0) {
        Add-MtTestResultDetail -Result ("An identity used by an MCP server can change Azure resources. The Azure MCP's ``--read-only`` flag is only a client-side switch, and Lokka has no such switch the model cannot change, so the role assignment is the real guard:`n`n" + ($lines -join "`n"))
        return $false
    }
    if ($investigate -gt 0) {
        Add-MtTestResultDetail -Investigate -Result ("No write role at subscription scope or above, but check these:`n`n" + ($lines -join "`n"))
        return $null
    }
    Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n"))
    return $true
}
