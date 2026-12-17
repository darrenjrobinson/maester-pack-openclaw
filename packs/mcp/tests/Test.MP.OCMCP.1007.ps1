function Test-Ocmcp1007 {
    [MaesterTest(
        Id       = 'MP.OCMCP.1007',
        Title    = 'MCP service principals hold no directory roles',
        Product  = 'entra',
        Feature  = 'directory-roles',
        Area     = 'agent-identity',
        Severity = 'Medium',
        Service  = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClawMcp.GraphMcpAppIds')]
        [string[]] $GraphMcpAppIds = @(),

        [MaesterParameter(Setting = 'OpenClawMcp.AzureIdentityAppIds')]
        [string[]] $AzureIdentityAppIds = @(),

        [MaesterParameter(Setting = 'OpenClawMcp.ClientAppIds')]
        [string[]] $ClientAppIds = @()
    )
    $ids = @(@($GraphMcpAppIds) + @($AzureIdentityAppIds) + @($ClientAppIds) | Where-Object { $_ } | Sort-Object -Unique)
    if ($ids.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No MCP identity is listed in the settings.'
        return $null
    }
    $defs = @{}; foreach ($d in @(Invoke-MtGraphRequest -RelativeUri 'roleManagement/directory/roleDefinitions' -Select @('id', 'displayName'))) { $defs[[string]$d.id] = $d.displayName }
    $lines = @(); $bad = 0
    foreach ($id in $ids) {
        $sp = Invoke-MtGraphRequest -RelativeUri 'servicePrincipals' -Filter "appId eq '$id'" -Select @('id', 'displayName') | Select-Object -First 1
        if (-not $sp) { $bad++; $lines += "- An identity listed in the settings was **not found** in this tenant."; continue }
        $roles = @(Invoke-MtGraphRequest -RelativeUri 'roleManagement/directory/roleAssignments' -Filter "principalId eq '$($sp.id)'" | ForEach-Object { $defs[[string]$_.roleDefinitionId] } | Where-Object { $_ } | Sort-Object -Unique)
        if ($roles.Count -eq 0) { $lines += "- **$($sp.displayName)**: no directory role." }
        else { $bad++; $lines += "- **$($sp.displayName)** holds the directory role(s) " + (($roles | ForEach-Object { "``$_``" }) -join ', ') + '.' }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("An identity used by an MCP server holds a directory role, so it can act far beyond its API permissions:`n`n" + ($lines -join "`n"))
    return $false
}
