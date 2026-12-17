function Get-OcMcpServer {
    <# .SYNOPSIS Returns one object per MCP server in the snapshot config, with the fields the tests need. #>
    [CmdletBinding()]
    param($Config)
    $servers = Get-OcValue $Config 'mcp.servers'
    if ($null -eq $servers) { return }
    foreach ($p in $servers.PSObject.Properties) {
        $v = $p.Value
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
