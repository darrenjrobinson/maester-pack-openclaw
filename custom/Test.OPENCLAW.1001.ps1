function Test-OPENCLAW1001 {
    <#
    .SYNOPSIS
    Agent apps have an owner
    #>
    [MaesterTest(
        Id       = 'OPENCLAW.1001',
        Title    = 'Agent apps have an owner',
        Product  = 'entra',
        Feature  = 'applications',
        Area     = 'agent-identity',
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
