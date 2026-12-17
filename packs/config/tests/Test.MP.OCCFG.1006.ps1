function Test-Occfg1006 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1006',
        Title    = 'Built-in security audit is clean',
        Product  = 'openclaw',
        Feature  = 'audit',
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
    $a = Get-OcValue $snap 'securityAudit'
    if (-not $a -or $a.collected -ne $true) {
        Add-MtTestResultDetail -Investigate -Result 'The snapshot has no security audit output. Run the collector without --skip-audit.'
        return $null
    }
    $crit = @($a.findings | Where-Object { $_.severity -eq 'critical' })
    $summary = "Audit summary: **$($a.summary.critical)** critical, **$($a.summary.warn)** warning, **$($a.summary.info)** info."
    if ($crit.Count -eq 0) {
        Add-MtTestResultDetail -Result "Well done. ``openclaw security audit`` reports no critical findings.`n`n$summary"
        return $true
    }
    $list = ($crit | ForEach-Object { "- ``$($_.checkId)``: $($_.title)" }) -join "`n"
    Add-MtTestResultDetail -Result "``openclaw security audit`` reports critical findings:`n`n$list`n`n$summary"
    return $false
}
