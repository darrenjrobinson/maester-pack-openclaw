function Test-MPOCCFG1001 {
    <#
    .SYNOPSIS
    Replace with your first check
    #>
    [MaesterTest(
        Id       = 'MP.OCCFG.1001',
        Title    = 'Replace with your first check',
        Severity = 'Medium',
        Service  = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Read the tenant state. The engine has already checked that the services above are connected,
    # and turns an uncaught error into an Error result, so no connection check or try/catch is needed.
    $settings = Invoke-MtGraphRequest -RelativeUri 'policies/authorizationPolicy'

    $passed = $null -ne $settings

    $resultMarkdown = if ($passed) { 'Well done. The tenant meets this requirement.' } else { 'The tenant does not meet this requirement.' }
    Add-MtTestResultDetail -Result $resultMarkdown

    return $passed
}
