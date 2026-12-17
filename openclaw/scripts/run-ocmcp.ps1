<#
.SYNOPSIS
Connects to Graph and Azure app-only with the read-only app's certificate and runs the OCMCP pack.
.PARAMETER Scenario  good = only the good identities are listed; demo = good plus the seeded bad examples.
.NOTES
Reads the private env file values: MAESTER_TENANT_ID, MAESTER_CLIENT_ID, MAESTER_CERT_PEM, MAESTER_KEY_PEM, MAESTER_PFX_PATH,
MAESTER_PFX_PASSWORD, MAESTER_AZURE_SUBSCRIPTION_ID, MAESTER_LOKKA_APP_ID, MAESTER_AZUREMCP_APP_ID, MAESTER_BADAPP_APP_ID, MAESTER_MSMCP_APP_ID, MAESTER_DEMOMCP_APP_ID, MAESTER_WEAKMCP_APP_ID.
Nothing is printed that contains an ID.
#>
param([ValidateSet('good', 'demo')][string] $Scenario = 'demo', [switch] $Detail, [string] $Ids)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
Import-Module Microsoft.Graph.Authentication; Import-Module Az.Accounts; Import-Module Maester
$cert = [Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPemFile($env:MAESTER_CERT_PEM, $env:MAESTER_KEY_PEM)
Connect-MgGraph -TenantId $env:MAESTER_TENANT_ID -ClientId $env:MAESTER_CLIENT_ID -Certificate $cert -NoWelcome | Out-Null
Disable-AzContextAutosave -Scope Process | Out-Null
$sec = ConvertTo-SecureString $env:MAESTER_PFX_PASSWORD -AsPlainText -Force
Connect-AzAccount -ServicePrincipal -ApplicationId $env:MAESTER_CLIENT_ID -Tenant $env:MAESTER_TENANT_ID -CertificatePath $env:MAESTER_PFX_PATH -CertificatePassword $sec -Scope Process | Out-Null
$graphApps = @($env:MAESTER_LOKKA_APP_ID); $azureIds = @($env:MAESTER_LOKKA_APP_ID)
$clients = @($env:MAESTER_MSMCP_APP_ID); $resources = @($env:MAESTER_DEMOMCP_APP_ID)
if ($Scenario -eq 'demo') { $graphApps += $env:MAESTER_BADAPP_APP_ID; $azureIds += $env:MAESTER_AZUREMCP_APP_ID; $clients += $env:MAESTER_BADAPP_APP_ID; $resources += $env:MAESTER_WEAKMCP_APP_ID }
$config = @{ GlobalSettings = @{ 'OpenClawMcp.GraphMcpAppIds' = $graphApps; 'OpenClawMcp.AzureIdentityAppIds' = $azureIds; 'OpenClawMcp.AzureSubscriptionIds' = @($env:MAESTER_AZURE_SUBSCRIPTION_ID); 'OpenClawMcp.ClientAppIds' = $clients; 'OpenClawMcp.ResourceAppIds' = $resources } }
$pack = Join-Path $PSScriptRoot '../../packs/mcp'
$r = Invoke-MtTest -Path $pack -Config $config
$clean = { param($s) $s -replace '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}', '<id>' }
foreach ($t in @($r)) {
    '{0,-15} {1,-9} {2}' -f $t.Id, $t.Result, $t.Title
    if ($Detail -or $t.Result -in 'Error') {
        $txt = if ($t.Result -eq 'Error') { "$($t.ReasonCode): $($t.ReasonDetail)" } else { $t.ResultDetail.TestResult }
        (& $clean $txt) -split "`n" | Where-Object { $_.Trim() } | ForEach-Object { "      $_" }
    }
}
Disconnect-MgGraph | Out-Null; Disconnect-AzAccount | Out-Null
