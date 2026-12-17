<#
.SYNOPSIS
Connects to Microsoft Graph app-only with the pack's certificate and prints a summary. No IDs or tokens are printed.
.NOTES
Reads MAESTER_TENANT_ID, MAESTER_CLIENT_ID, MAESTER_CERT_PEM and MAESTER_KEY_PEM from the environment
(see the private tenant.env). Read-only: it only calls GET endpoints.
#>
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Import-Module Microsoft.Graph.Authentication
$cert = [System.Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPemFile($env:MAESTER_CERT_PEM, $env:MAESTER_KEY_PEM)
Connect-MgGraph -TenantId $env:MAESTER_TENANT_ID -ClientId $env:MAESTER_CLIENT_ID -Certificate $cert -NoWelcome | Out-Null
$ctx = Get-MgContext
"Connected      : $($null -ne $ctx)"
"AuthType       : $($ctx.AuthType)"
"Credential     : $($ctx.TokenCredentialType)"
$roles = @($ctx.Scopes | Sort-Object)
"Granted roles  : $($roles.Count)"
$roles | ForEach-Object { "  $_" }
foreach ($probe in @(
    @{ Name = 'applications (count)';       Uri = 'v1.0/applications?$select=id&$top=999' },
    @{ Name = 'servicePrincipals (count)';  Uri = 'v1.0/servicePrincipals?$select=id&$top=999' },
    @{ Name = 'conditionalAccess policies'; Uri = 'v1.0/identity/conditionalAccess/policies?$select=id' })) {
    try {
        $r = Invoke-MgGraphRequest -Method GET -Uri $probe.Uri
        "GET $($probe.Name): $(@($r.value).Count)"
    } catch {
        "GET $($probe.Name): FAILED ($($_.Exception.Message.Split([char]10)[0]))"
    }
}
Disconnect-MgGraph | Out-Null
