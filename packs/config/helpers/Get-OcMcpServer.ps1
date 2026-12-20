function Get-OcMcpServer {
    <# .SYNOPSIS Returns one object per MCP server in the snapshot config, with the fields the tests need. #>
    [CmdletBinding()]
    param($Config, $Bridges)
    $servers = Get-OcValue $Config 'mcp.servers'
    if ($null -eq $servers) { return }
    foreach ($p in $servers.PSObject.Properties) {
        $v = $p.Value
        $argsRaw = @(Get-OcValue $v 'args') | Where-Object { $null -ne $_ } | ForEach-Object { [string]$_ }
        $isBridge = ([string](Get-OcValue $v 'command') -match 'mcporter') -and ($argsRaw -contains 'serve')
        $bridged = @()
        if ($isBridge) {
            $recorded = $(if ($Bridges) { $Bridges.PSObject.Properties[$p.Name] } else { $null })
            if ($recorded) { $bridged = @($recorded.Value | ForEach-Object { [pscustomobject]@{ Name = [string]$_.name; Url = [string]$_.url } }) }
            else {
                $i = [array]::IndexOf($argsRaw, '--servers')
                if ($i -ge 0 -and $i + 1 -lt $argsRaw.Count) { $bridged = @($argsRaw[$i + 1] -split ',' | Where-Object { $_ } | ForEach-Object { [pscustomobject]@{ Name = $_.Trim(); Url = '' } }) }
            }
        }
        $cmd = [string](Get-OcValue $v 'command')
        $argList = @(Get-OcValue $v 'args') | Where-Object { $null -ne $_ }
        $envObj = Get-OcValue $v 'env'
        $filter = Get-OcValue $v 'toolFilter'
        [pscustomobject]@{
            Name        = $p.Name
            Command     = $cmd
            Args        = @($argList)
            CommandLine = (("$cmd " + (@($argList) -join ' ')).Trim())
            Url         = [string](Get-OcValue $v 'url')
            Enabled     = (Get-OcValue $v 'enabled')
            Env         = $envObj
            EnvKeys     = $(if ($envObj) { @($envObj.PSObject.Properties.Name) } else { @() })
            HasFilter   = ($null -ne $filter)
            Include     = @(Get-OcValue $filter 'include') | Where-Object { $null -ne $_ }
            Exclude     = @(Get-OcValue $filter 'exclude') | Where-Object { $null -ne $_ }
            IsBridge    = $isBridge
            Bridged     = $bridged
        }
    }
}

function Test-OcToolExposed {
    <# .SYNOPSIS True when a tool name is reachable given an include and an exclude list (globs allowed). #>
    [CmdletBinding()]
    param([string] $Tool, [string[]] $Include, [string[]] $Exclude)
    foreach ($e in $Exclude) { if ($Tool -like $e) { return $false } }
    if (-not $Include -or $Include.Count -eq 0) { return $true }
    foreach ($i in $Include) { if ($Tool -like $i) { return $true } }
    return $false
}

function Test-OcMicrosoftMcp {
    <# .SYNOPSIS True when an MCP entry is the Microsoft MCP Server for IT Admins: by its URL, by a URL behind an mcporter bridge, or by name (OpenClaw.MicrosoftMcpBridges). #>
    [CmdletBinding()]
    param($Server, [string[]] $Names)
    if ($Server.Url -match 'mcp\.svc\.cloud\.microsoft') { return $true }
    foreach ($b in @($Server.Bridged)) {
        if ($b.Url -match 'mcp\.svc\.cloud\.microsoft') { return $true }
        if ($Names -and ($Names -contains $b.Name)) { return $true }
    }
    if ($Names -and ($Names -contains $Server.Name)) { return $true }
    return $false
}
