function Test-Ocmcp1001 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1001',
        Title    = 'MCP OAuth clients are public clients with delegated access only',
        Product  = 'entra',
        Feature  = 'applications',
        Area     = 'agent-identity',
        Severity = 'High',
        Service  = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClawMcp.ClientAppIds')]
        [string[]] $ClientAppIds = @()
    )
    if (-not $ClientAppIds -or $ClientAppIds.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No MCP client app is listed. Set OpenClawMcp.ClientAppIds in GlobalSettings.'
        return $null
    }
    $lines = @(); $bad = 0
    foreach ($id in $ClientAppIds) {
        $a = Get-OcGraphApp -AppId $id
        if (-not $a.Found) { $bad++; $lines += "- An app listed in the settings was **not found** in this tenant."; continue }
        $problems = @()
        $appPerms = @(@($a.Declared | Where-Object { $_.Kind -eq 'Application' } | ForEach-Object { $_.Name }) + @($a.GrantedApp) | Sort-Object -Unique)
        if ($appPerms.Count -gt 0) { $problems += "holds application permissions (" + (($appPerms | ForEach-Object { "``$_``" }) -join ', ') + "), which act without a signed-in user" }
        if ($a.Secrets.Count -gt 0) { $problems += "$($a.Secrets.Count) client secret(s)" }
        if ($a.Certificates.Count -gt 0) { $problems += 'certificate credentials (a public client needs none)' }
        if ($a.WebRedirects.Count -gt 0) { $problems += 'redirect URIs under Web, which makes it a confidential client that needs a secret' }
        $plain = @($a.PublicRedirects | Where-Object { $_ -match '^http://' -and $_ -notmatch '^http://(localhost|127\.0\.0\.1)(:\d+)?(/|$)' })
        if ($plain.Count -gt 0) { $problems += 'a plain-http redirect URI that is not loopback' }
        if ($a.PublicRedirects.Count -eq 0 -and $a.WebRedirects.Count -eq 0) { $problems += 'no redirect URI, so it is not an interactive client' }
        if ($problems.Count -eq 0) { $lines += "- **$($a.Name)**: public client, delegated access only, no credentials." }
        else { $bad++; $lines += "- **$($a.Name)**: **$($problems -join '; ')**." }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("These apps are not safe OAuth clients for an MCP server:`n`n" + ($lines -join "`n"))
    return $false
}
