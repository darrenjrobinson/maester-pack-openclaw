function Test-Ocmcp1004 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1004',
        Title    = 'Conditional Access protects MCP resource apps',
        Product  = 'entra',
        Feature  = 'conditional-access',
        Area     = 'access-control',
        Severity = 'Medium',
        Service  = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClawMcp.ResourceAppIds')]
        [string[]] $ResourceAppIds = @()
    )
    if (-not $ResourceAppIds -or $ResourceAppIds.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No MCP resource app is listed. Set OpenClawMcp.ResourceAppIds in GlobalSettings.'
        return $null
    }
    $enabled = @(Invoke-MtGraphRequest -RelativeUri 'identity/conditionalAccess/policies' | Where-Object { $_.state -eq 'enabled' })
    $lines = @(); $bad = 0
    foreach ($id in $ResourceAppIds) {
        $a = Get-OcGraphApp -AppId $id
        $name = if ($a.Found) { $a.Name } else { 'An app listed in the settings (not found)' }
        $covering = @()
        foreach ($p in $enabled) {
            $inc = @($p.conditions.applications.includeApplications); $exc = @($p.conditions.applications.excludeApplications)
            $applies = (($inc -contains $id) -or ($inc -contains 'All')) -and ($exc -notcontains $id)
            $everyone = @($p.conditions.users.includeUsers) -contains 'All'
            $controls = @($p.grantControls.builtInControls)
            $strong = ($controls -contains 'mfa') -or ($controls -contains 'compliantDevice') -or ($controls -contains 'domainJoinedDevice') -or ($null -ne $p.grantControls.authenticationStrength)
            if ($applies -and $everyone -and $strong) { $covering += [pscustomobject]@{ Name = $p.displayName; Direct = ($inc -contains $id) } }
        }
        if ($covering.Count -gt 0) {
            $direct = @($covering | Where-Object Direct).Count
            $lines += "- **$name**: $($covering.Count) enforced polic$(if ($covering.Count -eq 1) {'y requires'} else {'ies require'}) MFA or a managed device ($direct target it directly, $($covering.Count - $direct) through All resources)."
        } else { $bad++; $lines += "- **$name**: **no enabled policy requires MFA or a managed device for all users**." }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("These MCP resource apps can be reached without a strong sign-in:`n`n" + ($lines -join "`n"))
    return $false
}
