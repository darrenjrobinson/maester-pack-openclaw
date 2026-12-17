# Runs inside a sandbox. Makes unauthenticated requests so the result shows the POLICY decision,
# not the service's: an allowed POST to Graph returns 401, a policy-denied one returns the proxy's denial.
$ProgressPreference = 'SilentlyContinue'
"Maester in image : " + ((Get-Module -ListAvailable Maester | Select-Object -First 1).Version)
function Probe($label, $method, $uri) {
    try {
        $r = Invoke-WebRequest -Method $method -Uri $uri -SkipHttpErrorCheck -TimeoutSec 20
        $b = ($r.Content -replace '\s+', ' '); if ($b.Length -gt 100) { $b = $b.Substring(0, 100) }
        '{0,-30} -> HTTP {1} {2}' -f $label, [int]$r.StatusCode, $b
    } catch {
        '{0,-30} -> BLOCKED ({1})' -f $label, (($_.Exception.Message -split "`n")[0])
    }
}
Probe 'GET   graph $metadata'   GET   'https://graph.microsoft.com/v1.0/$metadata'
Probe 'POST  graph /applications' POST  'https://graph.microsoft.com/v1.0/applications'
Probe 'PATCH graph /applications' PATCH 'https://graph.microsoft.com/v1.0/applications/00000000-0000-0000-0000-000000000000'
Probe 'GET   example.com'       GET   'https://example.com/'
