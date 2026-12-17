function Test-Ocmcp1003 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1003',
        Title    = 'MCP resource apps are hardened',
        Product  = 'entra',
        Feature  = 'applications',
        Area     = 'agent-identity',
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
    $lines = @(); $bad = 0
    foreach ($id in $ResourceAppIds) {
        $a = Get-OcGraphApp -AppId $id
        if (-not $a.Found) { $bad++; $lines += "- An app listed in the settings was **not found** in this tenant."; continue }
        $problems = @()
        if ($a.Audience -ne 'AzureADMyOrg') { $problems += 'accepts sign-ins from other tenants (not single tenant)' }
        if ($a.IdentifierUris.Count -eq 0) { $problems += 'has no identifier URI' }
        if ($a.ExposedScopes.Count -eq 0) { $problems += 'defines no scope' }
        if ($a.AssignmentRequired -ne $true) { $problems += 'does not require user assignment, so any user in the tenant can obtain a token' }
        if ($problems.Count -eq 0) { $lines += "- **$($a.Name)**: single tenant, identifier URI set, $($a.ExposedScopes.Count) scope(s), user assignment required." }
        else { $bad++; $lines += "- **$($a.Name)**: **$($problems -join '; ')**." }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("These Entra-protected MCP resource apps are looser than they should be:`n`n" + ($lines -join "`n"))
    return $false
}
