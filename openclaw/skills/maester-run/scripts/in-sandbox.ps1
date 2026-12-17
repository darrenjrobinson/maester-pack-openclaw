<#
Runs one Maester pack INSIDE an OpenShell sandbox and leaves report.html, results.json and results.md in /sandbox/work.
Inputs the host wrapper uploaded: /sandbox/pack/<config|mcp> (the pack), /sandbox/maester-config.json (settings),
and for OCMCP the app-only credentials (/sandbox/cred/*) plus IDs in the environment.
#>
param([Parameter(Mandatory)][ValidateSet('occfg', 'ocmcp')][string] $Pack, [switch] $Interactive)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
Import-Module Maester
$work = '/sandbox/work'; New-Item -ItemType Directory -Force $work | Out-Null; Set-Location $work
Copy-Item /sandbox/maester-config.json ./maester-config.json
$folder = if ($Pack -eq 'occfg') { 'config' } else { 'mcp' }
$code   = if ($Pack -eq 'occfg') { 'OCCFG' } else { 'OCMCP' }
Install-MtPack "/sandbox/pack/$folder" -NonInteractive -AcceptRisk Low | Out-Null
if ($Pack -eq 'ocmcp') {
    Import-Module Microsoft.Graph.Authentication; Import-Module Az.Accounts
    $cert = [Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPemFile('/sandbox/cred/cert.pem', '/sandbox/cred/key.pem')
    Connect-MgGraph -TenantId $env:MAESTER_TENANT_ID -ClientId $env:MAESTER_CLIENT_ID -Certificate $cert -NoWelcome | Out-Null
    Disable-AzContextAutosave -Scope Process | Out-Null
    $sec = ConvertTo-SecureString $env:MAESTER_PFX_PASSWORD -AsPlainText -Force
    Connect-AzAccount -ServicePrincipal -ApplicationId $env:MAESTER_CLIENT_ID -Tenant $env:MAESTER_TENANT_ID -CertificatePath /sandbox/cred/cert.pfx -CertificatePassword $sec -Scope Process | Out-Null
}
$mode = if ($Interactive) { @{} } else { @{ NonInteractive = $true } }   # a hashtable splat passes a real switch; an array would pass a positional string
Invoke-Maester -Pack $code -SkipBuiltIn @mode -OutputHtmlFile "$work/report.html" -OutputJsonFile "$work/results.json" -OutputMarkdownFile "$work/results.md" | Out-Null
$r = Get-Content "$work/results.json" -Raw | ConvertFrom-Json
"DONE passed=$($r.PassedCount) failed=$($r.FailedCount) skipped=$($r.SkippedCount) notrun=$($r.NotRunCount) investigate=$($r.InvestigateCount) error=$($r.ErrorCount)"
