function Get-OcAzureList {
    <# .SYNOPSIS Reads an Azure Resource Manager list. Invoke-MtAzureRequest returns the raw response ({ value: [...] }), so the items are unwrapped here.
       Fails closed: a paged response (nextLink) throws instead of silently returning a partial list. #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string] $RelativeUri, [Parameter(Mandatory)][string] $ApiVersion)
    $items = @()
    foreach ($r in @(Invoke-MtAzureRequest -RelativeUri $RelativeUri -ApiVersion $ApiVersion)) {
        if ($null -ne $r.PSObject.Properties['nextLink'] -and $r.nextLink) { throw "The Azure response for '$RelativeUri' is paged. Reading only the first page would hide role assignments, so the test stops." }
        if ($null -ne $r.PSObject.Properties['value']) { $items += @($r.value) } else { $items += $r }
    }
    $items
}
