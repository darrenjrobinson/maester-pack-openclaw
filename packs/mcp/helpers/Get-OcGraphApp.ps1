function Get-OcGraphCatalog {
    <# .SYNOPSIS Maps Microsoft Graph permission IDs to names (application roles and delegated scopes). Cached for the run. #>
    [CmdletBinding()]
    param()
    if ($script:OcGraphCatalog) { return $script:OcGraphCatalog }
    $sp = Invoke-MtGraphRequest -RelativeUri 'servicePrincipals' -Filter "appId eq '00000003-0000-0000-c000-000000000000'" -Select @('id', 'appRoles', 'oauth2PermissionScopes') | Select-Object -First 1
    $roles = @{}; foreach ($r in $sp.appRoles) { $roles[[string]$r.id] = $r.value }
    $scopes = @{}; foreach ($s in $sp.oauth2PermissionScopes) { $scopes[[string]$s.id] = $s.value }
    $script:OcGraphCatalog = [pscustomobject]@{ Roles = $roles; Scopes = $scopes }
    $script:OcGraphCatalog
}

function Get-OcGraphApp {
    <# .SYNOPSIS Reads one app registration and its service principal: credentials, declared permissions and granted permissions. #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string] $AppId)
    $cat = Get-OcGraphCatalog
    $app = Invoke-MtGraphRequest -RelativeUri 'applications' -Filter "appId eq '$AppId'" -Select @('id', 'appId', 'displayName', 'signInAudience', 'passwordCredentials', 'keyCredentials', 'requiredResourceAccess', 'publicClient', 'web', 'api', 'identifierUris') | Select-Object -First 1
    if (-not $app) { return [pscustomobject]@{ AppId = $AppId; Found = $false } }
    $sp = Invoke-MtGraphRequest -RelativeUri 'servicePrincipals' -Filter "appId eq '$AppId'" -Select @('id', 'appRoleAssignmentRequired') | Select-Object -First 1
    $declared = @()
    foreach ($rr in $app.requiredResourceAccess) {
        foreach ($ra in $rr.resourceAccess) {
            $isRole = ($ra.type -eq 'Role')
            $name = if ($isRole) { $cat.Roles[[string]$ra.id] } else { $cat.Scopes[[string]$ra.id] }
            if (-not $name) { $name = "($($ra.id))" }
            $declared += [pscustomobject]@{ Kind = $(if ($isRole) { 'Application' } else { 'Delegated' }); Name = $name }
        }
    }
    $grantedApp = @(); $grantedDelegated = @()
    if ($sp) {
        foreach ($g in @(Invoke-MtGraphRequest -RelativeUri "servicePrincipals/$($sp.id)/appRoleAssignments")) { $n = $cat.Roles[[string]$g.appRoleId]; if ($n) { $grantedApp += $n } }
        foreach ($g in @(Invoke-MtGraphRequest -RelativeUri 'oauth2PermissionGrants' -Filter "clientId eq '$($sp.id)'")) { $grantedDelegated += @("$($g.scope)".Trim() -split '\s+' | Where-Object { $_ }) }
    }
    [pscustomobject]@{
        AppId = $AppId; Found = $true; Name = $app.displayName; ObjectId = $app.id; ServicePrincipalId = $sp.id
        Audience = $app.signInAudience; Secrets = @($app.passwordCredentials); Certificates = @($app.keyCredentials)
        PublicRedirects = @($app.publicClient.redirectUris); WebRedirects = @($app.web.redirectUris)
        IdentifierUris = @($app.identifierUris); ExposedScopes = @($app.api.oauth2PermissionScopes | ForEach-Object { $_.value })
        AssignmentRequired = $sp.appRoleAssignmentRequired
        Declared = $declared; GrantedApp = $grantedApp; GrantedDelegated = $grantedDelegated
    }
}

function Get-OcWritePattern {
    <# .SYNOPSIS Regular expression that matches Graph permission names which allow changes. #>
    [CmdletBinding()]
    param()
    '\.(ReadWrite|Write|Send|Manage|FullControl)(\.|$)'
}
