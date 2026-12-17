function Test-Ocmcp1002 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1002',
        Title    = 'MCP OAuth client scopes are read-only',
        Product  = 'entra',
        Feature  = 'applications',
        Area     = 'agent-identity',
        Severity = 'High',
        Service  = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClawMcp.ClientAppIds')]
        [string[]] $ClientAppIds = @()
    )
    if (-not $ClientAppIds -or $ClientAppIds.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No MCP client app is listed. Set OpenClawMcp.ClientAppIds in GlobalSettings.'
        return $null
    }
    $broad = 'Directory.AccessAsUser.All', 'user_impersonation'
    $lines = @(); $bad = 0
    foreach ($id in $ClientAppIds) {
        $a = Get-OcGraphApp -AppId $id
        if (-not $a.Found) { $bad++; $lines += "- An app listed in the settings was **not found** in this tenant."; continue }
        $names = @(@($a.Declared | Where-Object { $_.Kind -eq 'Delegated' } | ForEach-Object { $_.Name }) + @($a.GrantedDelegated) | Where-Object { $_ } | Sort-Object -Unique)
        $risky = @($names | Where-Object { $_ -match (Get-OcWritePattern) -or $broad -contains $_ })
        if ($risky.Count -eq 0) { $lines += "- **$($a.Name)**: $($names.Count) delegated scope(s), none can change anything." }
        else { $bad++; $lines += "- **$($a.Name)** can change things as the signed-in user: " + (($risky | ForEach-Object { "``$_``" }) -join ', ') }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("These MCP clients hold delegated scopes that allow changes. The signed-in user's roles are the only limit:`n`n" + ($lines -join "`n"))
    return $false
}
