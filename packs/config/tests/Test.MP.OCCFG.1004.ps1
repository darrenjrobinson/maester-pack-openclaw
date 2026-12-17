function Test-Occfg1004 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1004',
        Title    = 'Channels are not open to everyone',
        Product  = 'openclaw',
        Feature  = 'channels',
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
    $channels = Get-OcValue $snap.config 'channels'
    $open = @(Find-OcKey -Node $channels -NamePattern '^(dmPolicy|groupPolicy)$' -MatchValue 'open')
    $wild = @(Find-OcKey -Node $channels -NamePattern 'allowFrom$' -AnyValue | Where-Object { $_.Value -and $_.Value.PSObject.Properties['hasWildcard'] -and $_.Value.hasWildcard -eq $true })
    if ($open.Count -eq 0 -and $wild.Count -eq 0) {
        Add-MtTestResultDetail -Result 'Well done. No channel accepts messages from everyone.'
        return $true
    }
    $lines = @()
    foreach ($o in $open) { $lines += "- ``$($o.Path)`` is **open**." }
    foreach ($w in $wild) { $lines += "- ``$($w.Path)`` contains a wildcard that matches everyone." }
    Add-MtTestResultDetail -Result ("These channel settings let anyone reach the agents:`n`n" + ($lines -join "`n"))
    return $false
}
