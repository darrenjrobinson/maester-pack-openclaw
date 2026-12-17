function Test-Occfg1012 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1012',
        Title    = 'Lokka authenticates with a certificate or interactive sign-in',
        Product  = 'openclaw',
        Feature  = 'mcp',
        Area     = 'secrets',
        Severity = 'High',
        Service  = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClaw.SnapshotPath')]
        [string] $SnapshotPath = ''
    )
    $snap = Get-OcSnapshot -Path $SnapshotPath
    $servers = @(Get-OcMcpServer $snap.config | Where-Object { $_.Enabled -ne $false -and ($_.Name -match 'lokka' -or $_.CommandLine -match 'lokka') })
    if ($servers.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Lokka MCP server is configured.'
        return $null
    }
    $launchers = 'npx','uvx','pnpm','bunx','pipx'
    $lines = @(); $bad = 0
    foreach ($s in $servers) {
        $problems = @(); $notes = @()
        foreach ($k in 'CLIENT_SECRET','ACCESS_TOKEN') { if ($s.EnvKeys -contains $k) { $problems += "``$k`` is set in the OpenClaw config" } }
        if ((Get-OcValue $s.Env 'USE_CLIENT_TOKEN') -eq 'true') { $problems += '`USE_CLIENT_TOKEN` is true, so the model can supply tokens' }
        $viaLauncher = -not ($launchers -contains (Split-Path -Leaf $s.Command))
        $good = ((Get-OcValue $s.Env 'USE_CERTIFICATE') -eq 'true') -or ((Get-OcValue $s.Env 'USE_INTERACTIVE') -eq 'true')
        if (-not $good) { if ($viaLauncher) { $notes += 'authentication is set by the launcher, outside this config' } else { $problems += 'neither `USE_CERTIFICATE` nor `USE_INTERACTIVE` is set' } }
        if ((Get-OcValue $s.Env 'LOKKA_DISABLE_TELEMETRY') -ne 'true') { if ($viaLauncher) { $notes += 'telemetry is controlled by the launcher' } else { $problems += '`LOKKA_DISABLE_TELEMETRY` is not true' } }
        if ($problems.Count -gt 0) { $bad++; $lines += "- ``$($s.Name)``: **$($problems -join '; ')**." } else { $lines += "- ``$($s.Name)``: ok" + $(if ($notes) { " ($($notes -join '; '))" } else { '' }) + '.' }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("Lokka is set up in a way that weakens its identity:`n`n" + ($lines -join "`n"))
    return $false
}
