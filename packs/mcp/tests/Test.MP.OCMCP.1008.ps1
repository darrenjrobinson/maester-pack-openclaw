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
    $lines = @(); $bad = 0; $unknown = 0
    foreach ($id in $GraphMcpAppIds) {
        $a = Get-OcGraphApp -AppId $id
        if (-not $a.Found) { $bad++; $lines += "- An app listed in the settings was **not found** in this tenant."; continue }
        $write = @($a.Permissions | Where-Object Class -eq 'Write')
        $unk   = @($a.Permissions | Where-Object Class -eq 'Unknown')
        if ($write.Count) {
            $bad++
            $lines += "- **$($a.Name)** can change the tenant:"
            $d = @($write | Where-Object Source -eq 'Declared' | ForEach-Object { "$($_.Kind): $(Get-OcPermissionLabel $_)" } | Sort-Object -Unique)
            $g = @($write | Where-Object Source -eq 'Granted'  | ForEach-Object { "$($_.Kind): $(Get-OcPermissionLabel $_)" } | Sort-Object -Unique)
            if ($d.Count) { $lines += "  - declared: " + (($d | ForEach-Object { "``$_``" }) -join ', ') }
            if ($g.Count) { $lines += "  - granted:  " + (($g | ForEach-Object { "``$_``" }) -join ', ') }
        }
        elseif ($unk.Count) {
            $unknown++
            $lines += "- **$($a.Name)** holds permission(s) this test cannot classify, so it does not call them read-only: " + ((@($unk | ForEach-Object { "$($_.Kind): $(Get-OcPermissionLabel $_)" } | Sort-Object -Unique) | ForEach-Object { "``$_``" }) -join ', ')
        }
        else { $lines += "- **$($a.Name)**: read-only. $(@($a.Permissions).Count) permission entr(ies), all recognised as read-only." }
    }
    if ($bad -gt 0) {
        Add-MtTestResultDetail -Result ("At least one app behind a Graph MCP server holds write permissions. Lokka has no read-only switch the model cannot change, so these permissions are the last guard:`n`n" + ($lines -join "`n"))
        return $false
    }
    if ($unknown -gt 0) {
        Add-MtTestResultDetail -Investigate -Result ("No write permission was recognised, but some permissions are not on the read-only allow-list. Check them before treating the app as read-only:`n`n" + ($lines -join "`n"))
        return $null
    }
    Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n"))
    return $true
}
