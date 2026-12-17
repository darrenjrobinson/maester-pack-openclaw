function Test-Occfg1003 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1003',
        Title    = 'Browser sandbox is not disabled',
        Product  = 'openclaw',
        Feature  = 'browser',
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
    $browser = Get-OcValue $snap.config 'browser'
    $problems = @()
    if ((Get-OcValue $browser 'noSandbox') -eq $true) { $problems += '`browser.noSandbox` is true.' }
    $argLists = @(@{ Path = 'browser.extraArgs'; Args = @(Get-OcValue $browser 'extraArgs') })
    $profiles = Get-OcValue $browser 'profiles'
    if ($profiles) { foreach ($p in $profiles.PSObject.Properties) { $argLists += @{ Path = "browser.profiles.$($p.Name).extraArgs"; Args = @(Get-OcValue $p.Value 'extraArgs') } } }
    foreach ($l in $argLists) {
        foreach ($a in $l.Args) { if ("$a" -match '^--(no-sandbox|disable-setuid-sandbox)') { $problems += "``$($l.Path)`` contains ``$a``." } }
    }
    if ($problems.Count -eq 0) {
        Add-MtTestResultDetail -Result 'Well done. The browser sandbox is not disabled.'
        return $true
    }
    Add-MtTestResultDetail -Result ("The browser sandbox is disabled:`n`n- " + ($problems -join "`n- "))
    return $false
}
