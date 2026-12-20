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
        [string] $SnapshotPath = '',

        [MaesterParameter(Setting = 'OpenClaw.MicrosoftMcpBridges')]
        [string[]] $MicrosoftMcpBridges = @()
    )
    $snap = Get-OcSnapshot -Path $SnapshotPath
    $servers = @(Get-OcMcpServer $snap.config $snap.mcpBridges | Where-Object { $_.Enabled -ne $false -and (Test-OcMicrosoftMcp -Server $_ -Names $MicrosoftMcpBridges) })
    if ($servers.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Microsoft MCP Server is configured.'
        return $null
    }
    # Each endpoint: the entry's own URL, or the URL recorded behind an mcporter bridge.
    $old = @(); $ok = @(); $unknown = @()
    foreach ($s in $servers) {
        $urls = @()
        if ($s.Url) { $urls += [pscustomobject]@{ Label = "``$($s.Name)``"; Url = $s.Url } }
        foreach ($b in @($s.Bridged)) { $urls += [pscustomobject]@{ Label = "``$($s.Name)`` (bridge to ``$($b.Name)``)"; Url = $b.Url } }
        foreach ($u in $urls) {
            if (-not $u.Url) { $unknown += $u.Label }
            elseif ($u.Url -match '/enterprise') { $old += $u.Label }
            elseif ($u.Url -match 'mcp\.svc\.cloud\.microsoft') { $ok += $u.Label }
        }
    }
    if ($old.Count) {
        Add-MtTestResultDetail -Result ("These entries use the deprecated Microsoft MCP Server for Enterprise endpoint:`n`n" + (($old | ForEach-Object { "- $_" }) -join "`n"))
        return $false
    }
    if ($unknown.Count) {
        Add-MtTestResultDetail -Investigate -Result ("The endpoint is not visible behind an mcporter bridge, so it cannot be checked. Re-collect the snapshot with maester-collect.py, which records bridged URLs, or check the bridge config:`n`n" + (($unknown | ForEach-Object { "- $_" }) -join "`n"))
        return $null
    }
    Add-MtTestResultDetail -Result ("Well done. Every Microsoft MCP Server entry uses the supported endpoint:`n`n" + (($ok | ForEach-Object { "- $_" }) -join "`n"))
    return $true
}
