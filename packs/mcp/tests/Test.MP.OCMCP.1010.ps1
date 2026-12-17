function Test-Ocmcp1010 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1010',
        Title    = 'Legacy Microsoft MCP Server for Enterprise grants are removed',
        Product  = 'entra',
        Feature  = 'applications',
        Area     = 'agent-identity',
        Severity = 'Medium',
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
    $legacy = Invoke-MtGraphRequest -RelativeUri 'servicePrincipals' -Filter "appId eq 'e8c77dc2-69b3-43f4-bc51-3213c9d915b4'" -Select @('id', 'displayName') | Select-Object -First 1
    if (-not $legacy) {
        Add-MtTestResultDetail -Result 'Well done. The deprecated Microsoft MCP Server for Enterprise is not present in this tenant, so no client holds grants to it.'
        return $true
    }
    $lines = @(); $bad = 0
    foreach ($id in $ClientAppIds) {
        $a = Get-OcGraphApp -AppId $id
        if (-not $a.Found -or -not $a.ServicePrincipalId) { continue }
        $grants = @(Invoke-MtGraphRequest -RelativeUri 'oauth2PermissionGrants' -Filter "clientId eq '$($a.ServicePrincipalId)'" | Where-Object { $_.resourceId -eq $legacy.id })
        if ($grants.Count -eq 0) { $lines += "- **$($a.Name)**: no grant to the deprecated server." }
        else { $bad++; $lines += "- **$($a.Name)** still holds delegated grants to the deprecated server: " + ((@($grants | ForEach-Object { "$($_.scope)".Trim() -split '\s+' }) | Sort-Object -Unique | ForEach-Object { "``$_``" }) -join ', ') }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("Delegated grants to the deprecated server were not cleaned up after migrating to the IT Admins endpoint:`n`n" + ($lines -join "`n"))
    return $false
}
