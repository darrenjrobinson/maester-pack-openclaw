function Get-OcSnapshot {
    <# .SYNOPSIS Reads the redacted OpenClaw snapshot. Throws a clear message when it is missing. #>
    [CmdletBinding()]
    param([string] $Path)
    if (-not $Path -or -not (Test-Path -LiteralPath $Path)) {
        throw "OpenClaw snapshot not found at '$Path'. Set GlobalSettings OpenClaw.SnapshotPath, or create one with openclaw/scripts/maester-collect.py."
    }
    Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -Depth 100
}

function Get-OcValue {
    <# .SYNOPSIS Reads a dotted path such as gateway.auth.mode from the snapshot config; returns $null when any part is missing. #>
    [CmdletBinding()]
    param($Node, [string] $Path)
    foreach ($part in $Path.Split('.')) {
        if ($null -eq $Node) { return $null }
        $prop = $Node.PSObject.Properties[$part]
        if ($null -eq $prop) { return $null }
        $Node = $prop.Value
    }
    $Node
}

function Find-OcKey {
    <# .SYNOPSIS Walks the config and returns Path/Value for every key whose name matches the pattern and whose value has the SAME TYPE as MatchValue and equals it. The type check matters: PowerShell coerces, so $true -eq 'any text' is true. #>
    [CmdletBinding()]
    param($Node, [string] $NamePattern, $MatchValue, [switch] $AnyValue, [string] $Path = '')
    if ($null -eq $Node) { return }
    if ($Node -is [System.Management.Automation.PSCustomObject]) {
        foreach ($p in $Node.PSObject.Properties) {
            $here = if ($Path) { "$Path.$($p.Name)" } else { $p.Name }
            if ($p.Name -match $NamePattern -and ($AnyValue -or ($null -ne $p.Value -and $null -ne $MatchValue -and $p.Value.GetType() -eq $MatchValue.GetType() -and $p.Value -ceq $MatchValue))) { [pscustomobject]@{ Path = $here; Value = $p.Value } }
            Find-OcKey -Node $p.Value -NamePattern $NamePattern -MatchValue $MatchValue -AnyValue:$AnyValue -Path $here
        }
    } elseif ($Node -is [System.Collections.IEnumerable] -and $Node -isnot [string]) {
        $i = 0; foreach ($x in $Node) { Find-OcKey -Node $x -NamePattern $NamePattern -MatchValue $MatchValue -AnyValue:$AnyValue -Path "$Path[$i]"; $i++ }
    }
}
