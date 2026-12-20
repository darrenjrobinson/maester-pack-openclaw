#requires -Version 7
<#
.SYNOPSIS
OCCFG sees the Microsoft MCP Server for IT Admins behind an mcporter bridge. Runs the config pack on four snapshots
and compares tests 1013 and 1014 with the expected result. No network, no tenant. Exit 0 when every case matches.
#>
param([string] $Repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("occfg-bridge-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory $tmp | Out-Null
$env:HOME = $tmp; Push-Location $tmp
try {
    Import-Module Maester
    Install-MtPack "$Repo/packs/config" -AcceptRisk Low -NonInteractive *> $null
    # A snapshot whose bridge URL was not recorded (older collector): the setting names the bridged server instead.
    $noUrl = Get-Content "$Repo/openclaw/fixtures/snapshot-good.json" -Raw | ConvertFrom-Json
    $noUrl.PSObject.Properties.Remove('mcpBridges'); $noUrl | ConvertTo-Json -Depth 20 | Set-Content "$tmp/snapshot-no-bridge-url.json"
    $cases = @(
        @{ Name = 'good: bridge with the three-tool filter'; Snap = "$Repo/openclaw/fixtures/snapshot-good.json"; Extra = @{}; Want = @{ '1013' = 'Passed'; '1014' = 'Passed' }; Mention = @{ '1013' = 'msadmin'; '1014' = 'msadmin' } },
        @{ Name = 'weak: bridge with no tool filter'; Snap = "$Repo/openclaw/fixtures/snapshot-weak.json"; Extra = @{}; Want = @{ '1013' = 'Failed'; '1014' = 'Failed' }; Mention = @{ '1013' = 'msadmin-bridge'; '1014' = 'microsoft-enterprise' } },
        @{ Name = 'bridge URL not recorded, server named in the setting'; Snap = "$tmp/snapshot-no-bridge-url.json"; Extra = @{ 'OpenClaw.MicrosoftMcpBridges' = @('msadmin') }; Want = @{ '1013' = 'Passed'; '1014' = 'Investigate' }; Mention = @{ '1013' = 'msadmin'; '1014' = 'msadmin' } }
    )
    $bad = 0
    foreach ($c in $cases) {
        $gs = @{ 'OpenClaw.SnapshotPath' = $c.Snap } + $c.Extra
        Invoke-Maester -Pack OCCFG -SkipBuiltIn -NonInteractive -Config @{ GlobalSettings = $gs } -OutputJsonFile "$tmp/r.json" *> $null
        $r = Get-Content "$tmp/r.json" -Raw | ConvertFrom-Json
        foreach ($id in '1013', '1014') {
            $t = $r.Tests | Where-Object Id -eq "MP.OCCFG.$id"
            $ok = ($t.Result -eq $c.Want[$id]) -and ("$($t.ResultDetail.TestResult)" -match [regex]::Escape($c.Mention[$id]))
            if (-not $ok) { $bad++ }
            $line = @("$($t.ResultDetail.TestResult)" -split "`n" | Where-Object { $_ -match [regex]::Escape($c.Mention[$id]) } | Select-Object -First 1)
            '{0}  MP.OCCFG.{1}  expected {2,-11} got {3,-11}  {4}' -f $(if ($ok) { 'OK  ' } else { 'MISS' }), $id, $c.Want[$id], $t.Result, $c.Name
            if ($line) { '      ' + $line[0].Trim() }
        }
    }
    ''
    '{0} of {1} checks as expected.' -f (6 - $bad), 6
    exit [int]($bad -gt 0)
}
finally { Pop-Location; Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
