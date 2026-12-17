function Test-Occfg1014 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1014',
        Title    = 'Microsoft MCP Server uses the supported endpoint',
        Product  = 'openclaw',
        Feature  = 'mcp',
        Area     = 'hardening',
        Severity = 'Medium',
        Service  = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClaw.SnapshotPath')]
        [string] $SnapshotPath = ''
    )
    $snap = Get-OcSnapshot -Path $SnapshotPath
    $servers = @(Get-OcMcpServer $snap.config | Where-Object { $_.Enabled -ne $false -and $_.Url -match 'mcp\.svc\.cloud\.microsoft' })
    if ($servers.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Microsoft MCP Server is configured.'
        return $null
    }
    $old = @($servers | Where-Object { $_.Url -match '/enterprise' })
    if ($old.Count -eq 0) { Add-MtTestResultDetail -Result 'Well done. Every Microsoft MCP Server entry uses the supported endpoint.'; return $true }
    Add-MtTestResultDetail -Result ("These entries use the deprecated Microsoft MCP Server for Enterprise endpoint:`n`n" + (($old | ForEach-Object { "- ``$($_.Name)``" }) -join "`n"))
    return $false
}
