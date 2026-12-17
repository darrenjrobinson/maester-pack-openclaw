<# Runs the OCCFG pack against a snapshot file and prints one line per test.
   usage: pwsh -File run-occfg.ps1 -Snapshot <path> [-Detail] #>
param([Parameter(Mandatory)][string] $Snapshot, [switch] $Detail)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
Import-Module Maester
$pack = Join-Path $PSScriptRoot '../../packs/config'
$r = Invoke-MtTest -Path $pack -Config @{ GlobalSettings = @{ 'OpenClaw.SnapshotPath' = (Resolve-Path $Snapshot).Path } }
foreach ($t in @($r)) {
    '{0,-15} {1,-9} {2}' -f $t.Id, $t.Result, $t.Title
    if ($Detail -and $t.ResultDetail) { ($t.ResultDetail.TestResult -split "`n" | Where-Object { $_ } | ForEach-Object { "      $_" }) -join "`n" }
}
