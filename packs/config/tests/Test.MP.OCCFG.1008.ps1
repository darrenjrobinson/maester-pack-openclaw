function Test-Occfg1008 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1008',
        Title    = 'Entra, Graph and Azure MCP servers are version pinned',
        Product  = 'openclaw',
        Feature  = 'mcp',
        Area     = 'supply-chain',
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
    $launchers = 'npx','uvx','pnpm','bunx','pipx'
    $servers = @(Get-OcMcpServer $snap.config | Where-Object { $_.Enabled -ne $false -and $_.CommandLine -match 'azure|lokka|graph' -and ($launchers -contains (Split-Path -Leaf $_.Command)) })
    if ($servers.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Azure, Graph or Lokka MCP server is started from a package spec.'
        return $null
    }
    $pin = '^(@[^/]+/)?[^@/]+@\d+\.\d+\.\d+([-+][0-9A-Za-z.+-]+)?$'
    $lines = @(); $bad = 0
    foreach ($s in $servers) {
        $spec = @($s.Args | Where-Object { "$_" -notmatch '^-' }) | Select-Object -First 1
        if ("$spec" -match $pin) { $lines += "- ``$($s.Name)``: pinned (``$spec``)." }
        else { $bad++; $lines += "- ``$($s.Name)``: **not pinned** (``$spec``)." }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("These servers can change underneath you on the next start:`n`n" + ($lines -join "`n"))
    return $false
}
