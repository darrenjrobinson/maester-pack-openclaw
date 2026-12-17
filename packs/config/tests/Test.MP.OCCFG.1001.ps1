function Test-Occfg1001 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1001',
        Title    = 'Gateway requires authentication',
        Product  = 'openclaw',
        Feature  = 'gateway',
        Area     = 'access-control',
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
    $mode = Get-OcValue $snap.config 'gateway.auth.mode'
    $bind = Get-OcValue $snap.config 'gateway.bind'
    $ts   = Get-OcValue $snap.config 'gateway.tailscale.mode'
    $problems = @()
    if (-not $mode -or $mode -eq 'none') { $problems += "Gateway authentication is '$mode' (not set or none): anyone who can reach the gateway can use it." }
    if ($ts -eq 'funnel') { $problems += "Tailscale mode is 'funnel': the gateway is published to the public internet." }
    $summary = "Authentication mode: **$mode**. Bind: **$bind**. Tailscale: **$ts**."
    if ($problems.Count -eq 0) {
        Add-MtTestResultDetail -Result "Well done. The gateway requires authentication and is not published publicly.`n`n$summary"
        return $true
    }
    Add-MtTestResultDetail -Result ("The gateway is not protected as it should be:`n`n- " + ($problems -join "`n- ") + "`n`n$summary")
    return $false
}
