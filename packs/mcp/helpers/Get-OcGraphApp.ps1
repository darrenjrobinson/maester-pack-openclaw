function Get-OcResourceSp {
    <# .SYNOPSIS Reads a resource service principal (by appId or object id) with its app roles and delegated scopes. Cached for the run. Returns $null if it is not in this tenant. #>
    [CmdletBinding()]
    param([string] $AppId, [string] $Id)
    if (-not $script:OcSpCache) { $script:OcSpCache = @{} }
    $key = if ($Id) { "id:$Id" } else { "app:$AppId" }
    if ($script:OcSpCache.ContainsKey($key)) { return $script:OcSpCache[$key] }
    $filter = if ($Id) { "id eq '$Id'" } else { "appId eq '$AppId'" }
    $sp = Invoke-MtGraphRequest -RelativeUri 'servicePrincipals' -Filter $filter -Select @('id', 'appId', 'displayName', 'appRoles', 'oauth2PermissionScopes') | Select-Object -First 1
    $script:OcSpCache[$key] = $sp
    $sp
}

function Get-OcPermissionClass {
    <# .SYNOPSIS Classifies one permission name as Read, Write or Unknown. Read is an allow-list; anything not recognised is Unknown, never Read. #>
    [CmdletBinding()]
    param([string] $Name)
    if (-not $Name -or $Name.StartsWith('(')) { return 'Unknown' }                       # an ID that could not be resolved
    if ($Name -match (Get-OcWritePattern) -or (Get-OcWriteNames) -contains $Name) { return 'Write' }
    # MCP.Server.Access is a Microsoft Graph scope that only lets a client reach the Microsoft MCP Server for IT Admins (formerly for Enterprise);
    # what that server can then do is bounded by the client's other delegated scopes, which are classified on their own.
    if (('openid', 'profile', 'email', 'offline_access', 'MCP.Server.Access') -contains $Name) { return 'Read' }
    if ($Name -match '\.Read(Basic)?(\.|$)') { return 'Read' }
    'Unknown'
}

function Get-OcWriteNames {
    <# .SYNOPSIS Permission names that allow changes but do not follow the .ReadWrite naming pattern. #>
    [CmdletBinding()]
    param()
    ('user_impersonation', 'full_access_as_app', 'full_access_as_user', 'Directory.AccessAsUser.All', 'User.Invite.All', 'User.EnableDisableAccount.All')
}

function Get-OcPermissionLabel {
    <# .SYNOPSIS Display name of a permission: the bare name for Microsoft Graph, "Resource/name" for anything else. #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Permission)
    if ($Permission.IsGraph) { $Permission.Name } else { "$($Permission.Resource)/$($Permission.Name)" }
}

function Get-OcGraphApp {
    <# .SYNOPSIS Reads one app registration and its service principal: credentials, declared permissions and granted permissions, on every resource (not only Microsoft Graph). #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string] $AppId)
    $graphAppId = '00000003-0000-0000-c000-000000000000'
    $app = Invoke-MtGraphRequest -RelativeUri 'applications' -Filter "appId eq '$AppId'" -Select @('id', 'appId', 'displayName', 'signInAudience', 'passwordCredentials', 'keyCredentials', 'requiredResourceAccess', 'publicClient', 'web', 'api', 'identifierUris') | Select-Object -First 1
    if (-not $app) { return [pscustomobject]@{ AppId = $AppId; Found = $false } }
    $sp = Invoke-MtGraphRequest -RelativeUri 'servicePrincipals' -Filter "appId eq '$AppId'" -Select @('id', 'appRoleAssignmentRequired') | Select-Object -First 1
    $perms = @()
    foreach ($rr in $app.requiredResourceAccess) {
        $res = Get-OcResourceSp -AppId $rr.resourceAppId
        $isGraph = ($rr.resourceAppId -eq $graphAppId)
        $resName = if ($isGraph) { 'Microsoft Graph' } elseif ($res) { $res.displayName } else { 'an unknown resource' }
        foreach ($ra in $rr.resourceAccess) {
            $isRole = ($ra.type -eq 'Role')
            $name = $null
            if ($res) { $name = if ($isRole) { ($res.appRoles | Where-Object { [string]$_.id -eq [string]$ra.id } | Select-Object -First 1).value } else { ($res.oauth2PermissionScopes | Where-Object { [string]$_.id -eq [string]$ra.id } | Select-Object -First 1).value } }
            if (-not $name) { $name = "($($ra.id))" }
            $perms += [pscustomobject]@{ Source = 'Declared'; Kind = $(if ($isRole) { 'Application' } else { 'Delegated' }); Resource = $resName; IsGraph = $isGraph; Name = $name; Class = (Get-OcPermissionClass -Name $name) }
        }
    }
    if ($sp) {
        foreach ($g in @(Invoke-MtGraphRequest -RelativeUri "servicePrincipals/$($sp.id)/appRoleAssignments")) {
            $res = Get-OcResourceSp -Id $g.resourceId
            $isGraph = ($res -and $res.appId -eq $graphAppId)
            $name = if ($res) { ($res.appRoles | Where-Object { [string]$_.id -eq [string]$g.appRoleId } | Select-Object -First 1).value }
            if (-not $name) { $name = "($($g.appRoleId))" }
            $resName = if ($isGraph) { 'Microsoft Graph' } elseif ($g.resourceDisplayName) { $g.resourceDisplayName } elseif ($res) { $res.displayName } else { 'an unknown resource' }
            $perms += [pscustomobject]@{ Source = 'Granted'; Kind = 'Application'; Resource = $resName; IsGraph = $isGraph; Name = $name; Class = (Get-OcPermissionClass -Name $name) }
        }
        foreach ($g in @(Invoke-MtGraphRequest -RelativeUri 'oauth2PermissionGrants' -Filter "clientId eq '$($sp.id)'")) {
            $res = Get-OcResourceSp -Id $g.resourceId
            $isGraph = ($res -and $res.appId -eq $graphAppId)
            $resName = if ($isGraph) { 'Microsoft Graph' } elseif ($res) { $res.displayName } else { 'an unknown resource' }
            foreach ($n in @("$($g.scope)".Trim() -split '\s+' | Where-Object { $_ })) {
                $perms += [pscustomobject]@{ Source = 'Granted'; Kind = 'Delegated'; Resource = $resName; IsGraph = $isGraph; Name = $n; Class = (Get-OcPermissionClass -Name $n) }
            }
        }
    }
    [pscustomobject]@{
        AppId = $AppId; Found = $true; Name = $app.displayName; ObjectId = $app.id; ServicePrincipalId = $sp.id
        Audience = $app.signInAudience; Secrets = @($app.passwordCredentials); Certificates = @($app.keyCredentials)
        PublicRedirects = @($app.publicClient.redirectUris); WebRedirects = @($app.web.redirectUris)
        IdentifierUris = @($app.identifierUris); ExposedScopes = @($app.api.oauth2PermissionScopes | ForEach-Object { $_.value })
        AssignmentRequired = $sp.appRoleAssignmentRequired
        Permissions = $perms
        Declared = @($perms | Where-Object Source -eq 'Declared' | ForEach-Object { [pscustomobject]@{ Kind = $_.Kind; Name = (Get-OcPermissionLabel $_) } })
        GrantedApp = @($perms | Where-Object { $_.Source -eq 'Granted' -and $_.Kind -eq 'Application' } | ForEach-Object { Get-OcPermissionLabel $_ })
        GrantedDelegated = @($perms | Where-Object { $_.Source -eq 'Granted' -and $_.Kind -eq 'Delegated' } | ForEach-Object { Get-OcPermissionLabel $_ })
    }
}

function Get-OcWritePattern {
    <# .SYNOPSIS Regular expression that matches Graph permission names which allow changes. #>
    [CmdletBinding()]
    param()
    '\.(ReadWrite|Write|Send|Manage|FullControl|Create|Delete|Invite|AccessAsUser|EnableDisableAccount|ManageIdentities|RevokeSessions)(\.|$)'
}
