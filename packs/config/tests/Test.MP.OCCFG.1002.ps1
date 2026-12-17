function Test-Occfg1002 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1002',
        Title    = 'No dangerouslyAllow flags are set',
        Product  = 'openclaw',
        Feature  = 'config',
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
    $snap  = Get-OcSnapshot -Path $SnapshotPath
    $flags = @(Find-OcKey -Node $snap.config -NamePattern '^dangerously' -MatchValue $true)
    if ($flags.Count -eq 0) {
        Add-MtTestResultDetail -Result 'Well done. No configuration key whose name starts with `dangerously` is enabled.'
        return $true
    }
    $list = ($flags | ForEach-Object { "- ``$($_.Path)``" }) -join "`n"
    Add-MtTestResultDetail -Result "These flags weaken OpenClaw's safety checks and are enabled:`n`n$list"
    return $false
}
