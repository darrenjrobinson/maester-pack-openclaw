function Test-Ocmcp1008 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1008',
        Title    = 'The Lokka app holds no write permissions',
        Product  = 'entra',
        Feature  = 'applications',
        Area     = 'agent-identity',
        Severity = 'High',
        Service  = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClawMcp.GraphMcpAppIds')]
        [string[]] $GraphMcpAppIds = @()
    )
    if (-not $GraphMcpAppIds -or $GraphMcpAppIds.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Graph MCP app is listed. Set OpenClawMcp.GraphMcpAppIds in GlobalSettings.'
        return $null
    }
    $lines = @(); $bad = 0
    foreach ($id in $GraphMcpAppIds) {
        $a = Get-OcGraphApp -AppId $id
        if (-not $a.Found) { $bad++; $lines += "- An app listed in the settings was **not found** in this tenant."; continue }
        $declared = @($a.Declared | Where-Object { $_.Name -match (Get-OcWritePattern) } | ForEach-Object { "$($_.Kind): $($_.Name)" })
        $granted  = @(@($a.GrantedApp | ForEach-Object { "Application: $_" }) + @($a.GrantedDelegated | ForEach-Object { "Delegated: $_" }) | Where-Object { ($_ -replace '^[A-Za-z]+: ', '') -match (Get-OcWritePattern) })
        if ($declared.Count -eq 0 -and $granted.Count -eq 0) { $lines += "- **$($a.Name)**: read-only. No write permission is declared or granted." }
        else {
            $bad++
            $lines += "- **$($a.Name)** can change the tenant:"
            if ($declared.Count) { $lines += "  - declared: " + (($declared | ForEach-Object { "``$_``" }) -join ', ') }
            if ($granted.Count)  { $lines += "  - granted:  " + (($granted  | ForEach-Object { "``$_``" }) -join ', ') }
        }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("At least one app behind a Graph MCP server holds write permissions. Lokka has no read-only switch the model cannot change, so these permissions are the last guard:`n`n" + ($lines -join "`n"))
    return $false
}
