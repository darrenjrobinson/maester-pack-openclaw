function Test-Occfg1013 {
    [MaesterTest(
        Id       = 'MP.OCCFG.1013',
        Title    = 'Escalation and write tools are filtered out',
        Product  = 'openclaw',
        Feature  = 'mcp',
        Area     = 'hardening',
        Severity = 'High',
        Service  = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [MaesterParameter(Setting = 'OpenClaw.SnapshotPath')]
        [string] $SnapshotPath = '',

        [MaesterParameter(Setting = 'OpenClaw.MicrosoftMcpBridges')]
        [string[]] $MicrosoftMcpBridges = @()
    )
    $snap = Get-OcSnapshot -Path $SnapshotPath
    $servers = @(Get-OcMcpServer $snap.config $snap.mcpBridges | Where-Object { $_.Enabled -ne $false })
    $lokkaBad = 'add-graph-permission','set-access-token','lokka-create-app','lokka-grant-app-permissions','lokka-consent-permissions','lokka-update-app-credential','lokka-add-user-connection','lokka-add-sp-connection','lokka-add-cert-connection','lokka-connect-created-app','lokka-set-guardrails-enabled','lokka-set-guardrails-scope','lokka-remove-guardrails-tenant','lokka-remove-connection'
    $msBad = 'request_access','microsoft_graph_post','microsoft_graph_put','microsoft_graph_patch','microsoft_graph_delete'
    $checks = @()
    foreach ($s in $servers) {
        if ($s.Name -match 'lokka' -or $s.CommandLine -match 'lokka') { $checks += [pscustomobject]@{ Server = $s; Bad = $lokkaBad } }
        elseif (Test-OcMicrosoftMcp -Server $s -Names $MicrosoftMcpBridges) { $checks += [pscustomobject]@{ Server = $s; Bad = $msBad } }
    }
    if ($checks.Count -eq 0) {
        Add-MtTestResultDetail -SkippedBecause NotApplicable -Result 'No Lokka or Microsoft MCP server is configured.'
        return $null
    }
    $lines = @(); $bad = 0
    foreach ($c in $checks) {
        $s = $c.Server
        # Behind an mcporter bridge, tools are named <server>__<tool>; check both forms.
        $prefixes = @('') + @($s.Bridged | ForEach-Object { "$($_.Name)__" })
        $exposed = @($c.Bad | Where-Object { $t = $_; @($prefixes | Where-Object { Test-OcToolExposed -Tool ($_ + $t) -Include $s.Include -Exclude $s.Exclude }).Count -gt 0 })
        $via = $(if ($s.IsBridge) { ' (via an mcporter bridge to ' + ((@($s.Bridged | ForEach-Object { "``$($_.Name)``" })) -join ', ') + ')' } else { '' })
        if ($exposed.Count -eq 0) { $lines += "- ``$($s.Name)``$($via): none of the $($c.Bad.Count) escalation or write tools are exposed." }
        else { $bad++; $lines += "- ``$($s.Name)``$($via): **exposes** " + (($exposed | ForEach-Object { "``$_``" }) -join ', ') + $(if (-not $s.HasFilter) { ' (no tool filter at all)' } else { '' }) + '.' }
    }
    if ($bad -eq 0) { Add-MtTestResultDetail -Result ("Well done.`n`n" + ($lines -join "`n")); return $true }
    Add-MtTestResultDetail -Result ("An agent can widen its own access or change the tenant through these tools:`n`n" + ($lines -join "`n"))
    return $false
}
