function Test-Occfg1005 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1005',
        Title    = 'No plaintext secrets in the config',
        Product  = 'openclaw',
        Feature  = 'config',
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
    $marker = '<redacted:inline-secret>'
    $hits = @(Find-OcKey -Node $snap.config -NamePattern '.' -MatchValue $marker)
    $count = [int](Get-OcValue $snap 'redaction.inlineSecretsRedacted')
    if ($hits.Count -eq 0 -and $count -eq 0) {
        Add-MtTestResultDetail -Result 'Well done. Every secret in the configuration is a reference, not an inline value.'
        return $true
    }
    $list = ($hits | ForEach-Object { "- ``$($_.Path)``" }) -join "`n"
    Add-MtTestResultDetail -Result "The collector found $count inline secret value(s). Their values are not in this report; these settings hold them:`n`n$list"
    return $false
}
