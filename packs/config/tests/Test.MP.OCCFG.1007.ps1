function Test-Occfg1007 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1007',
        Title    = 'Azure MCP server runs read-only',
        Product  = 'openclaw',
        Feature  = 'mcp',
        Area     = 'hardening',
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
    $servers = @(Get-OcMcpServer $snap.config | Where-Object { $_.CommandLine -match '@azure/mcp' -and $_.Enabled -ne $false })
    if ($servers.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Azure MCP server is configured.'
        return $null
    }
    $bad = @($servers | Where-Object { $_.Args -notcontains '--read-only' })
    $lines = $servers | ForEach-Object { if ($_.Args -contains '--read-only') { "- ``$($_.Name)``: started with ``--read-only``." } else { "- ``$($_.Name)``: **not** started with ``--read-only``." } }
    if ($bad.Count -eq 0) {
        Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n"))
        return $true
    }
    Add-MtTestResultDetail -Result ("These Azure MCP servers can change resources:`n`n" + ($lines -join "`n"))
    return $false
}
