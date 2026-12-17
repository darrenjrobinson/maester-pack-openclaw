function Test-Ocmcp1009 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1009',
        Title    = 'The Lokka app uses certificate credentials',
        Product  = 'entra',
        Feature  = 'applications',
        Area     = 'secrets',
        Severity = 'High',
        Service  = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClawMcp.GraphMcpAppIds')]
        [string[]] $GraphMcpAppIds = @(),
        [int] $MaxCertificateDays = 366
    )
    if (-not $GraphMcpAppIds -or $GraphMcpAppIds.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Graph MCP app is listed. Set OpenClawMcp.GraphMcpAppIds in GlobalSettings.'
        return $null
    }
    $now = Get-Date; $lines = @(); $bad = 0
    foreach ($id in $GraphMcpAppIds) {
        $a = Get-OcGraphApp -AppId $id
        if (-not $a.Found) { $bad++; $lines += "- An app listed in the settings was **not found** in this tenant."; continue }
        $problems = @()
        if ($a.Secrets.Count -gt 0) { $problems += "$($a.Secrets.Count) client secret(s)" }
        if ($a.Certificates.Count -eq 0) { $problems += 'no certificate' }
        foreach ($c in $a.Certificates) {
            $end = [datetime]$c.endDateTime; $start = [datetime]$c.startDateTime
            if ($end -lt $now) { $problems += 'an expired certificate' }
            elseif (($end - $start).TotalDays -gt $MaxCertificateDays) { $problems += "a certificate valid for more than $MaxCertificateDays days" }
        }
        if ($problems.Count -eq 0) {
            $soon = @($a.Certificates | Where-Object { ([datetime]$_.endDateTime - $now).TotalDays -lt 30 })
            $lines += "- **$($a.Name)**: certificate only, no secrets." + $(if ($soon.Count) { ' **Note:** a certificate expires within 30 days.' } else { '' })
        } else { $bad++; $lines += "- **$($a.Name)**: **$($problems -join '; ')**." }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("These apps authenticate in a way that is easy to leak:`n`n" + ($lines -join "`n"))
    return $false
}
