function Test-Ocmcp1002 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1002',
        Title    = 'MCP OAuth client scopes are read-only',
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
    $lines = @(); $bad = 0; $unknown = 0
    foreach ($id in $ClientAppIds) {
        $a = Get-OcGraphApp -AppId $id
        if (-not $a.Found) { $bad++; $lines += "- An app listed in the settings was **not found** in this tenant."; continue }
        $del   = @($a.Permissions | Where-Object Kind -eq 'Delegated')
        $risky = @($del | Where-Object Class -eq 'Write' | ForEach-Object { Get-OcPermissionLabel $_ } | Sort-Object -Unique)
        # An unrecognised scope on a non-Graph resource is the MCP server's own scope, which this test allows by design.
        $unk   = @($del | Where-Object { $_.Class -eq 'Unknown' -and $_.IsGraph } | ForEach-Object { Get-OcPermissionLabel $_ } | Sort-Object -Unique)
        $own   = @($del | Where-Object { $_.Class -eq 'Unknown' -and -not $_.IsGraph } | ForEach-Object { Get-OcPermissionLabel $_ } | Sort-Object -Unique)
        $n     = @($del | ForEach-Object { Get-OcPermissionLabel $_ } | Sort-Object -Unique).Count
        $ownNote = if ($own.Count) { " MCP server scope(s): " + (($own | ForEach-Object { "``$_``" }) -join ', ') + '.' } else { '' }
        if ($risky.Count) { $bad++; $lines += "- **$($a.Name)** can change things as the signed-in user: " + (($risky | ForEach-Object { "``$_``" }) -join ', ') }
        elseif ($unk.Count) { $unknown++; $lines += "- **$($a.Name)** holds Microsoft Graph scope(s) this test cannot classify: " + (($unk | ForEach-Object { "``$_``" }) -join ', ') }
        else { $lines += "- **$($a.Name)**: $n delegated scope(s), none can change anything.$ownNote" }
    }
    if ($bad -gt 0) {
        Add-MtTestResultDetail -Result ("These MCP clients hold delegated scopes that allow changes. The signed-in user's roles are the only limit:`n`n" + ($lines -join "`n"))
        return $false
    }
    if ($unknown -gt 0) {
        Add-MtTestResultDetail -Investigate -Result ("No write scope was recognised, but some Microsoft Graph scopes are not on the read-only allow-list:`n`n" + ($lines -join "`n"))
        return $null
    }
    Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n"))
    return $true
}
