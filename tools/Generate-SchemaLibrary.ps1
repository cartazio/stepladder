# Author: Carter Schonwald
# Generate the common typed read/write modules from one pinned EXPRESS schema.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Generator,
    [Parameter(Mandatory)][string]$Schema,
    [Parameter(Mandatory)][string]$OutputRoot,
    [Parameter(Mandatory)][ValidatePattern('^[A-Z][A-Za-z0-9]*(\.[A-Z][A-Za-z0-9]*)*$')][string]$Module,
    [string]$Ownership
)
$ErrorActionPreference = 'Stop'
$binary = (Resolve-Path -LiteralPath $Generator).ProviderPath
$source = (Resolve-Path -LiteralPath $Schema).ProviderPath
$prefix = Join-Path ([IO.Path]::GetFullPath($OutputRoot)) ($Module.Replace('.', [IO.Path]::DirectorySeparatorChar))
$null = [IO.Directory]::CreateDirectory($prefix)
$jobs = @()
if ($Ownership) {
    $plan = (Resolve-Path -LiteralPath $Ownership).ProviderPath
    $jobs += [pscustomobject]@{ Arguments=@('partitioned', $source, $plan, [IO.Path]::GetFullPath($OutputRoot), $Module) }
} else {
    $jobs += @(
    [pscustomobject]@{ Arguments=@($source, "$prefix.hs", $Module) },
    [pscustomobject]@{ Arguments=@('decoders', $source, "$prefix/Decode.hs", "$Module.Decode", $Module) },
    [pscustomobject]@{ Arguments=@('event-decoders', $source, "$prefix/Events.hs", "$Module.Events", $Module) },
    [pscustomobject]@{ Arguments=@('encoders', $source, "$prefix/Encode.hs", "$Module.Encode", $Module) }
    )
}
$jobs += @(
    [pscustomobject]@{ Arguments=@('components', $source, "$prefix/Components.hs", "$Module.Components", $Module, "$Module.Events", "$Module.Encode") },
    [pscustomobject]@{ Arguments=@('component-decoders', $source, "$prefix/ComponentDecode.hs", "$Module.ComponentDecode", "$Module.Components", "$Module.Decode") },
    [pscustomobject]@{ Arguments=@('dispatch', $source, "$prefix/Dispatch.hs", "$Module.Dispatch", $Module, "$Module.Decode", "$Module.Events", "$Module.Encode") }
)
if ($Ownership) {
    # The partitioned command already emits the public dispatch module and its
    # category implementations. Do not overwrite it with the monolithic form.
    $jobs = @($jobs | Where-Object { $_.Arguments[0] -notin @('dispatch', 'components', 'component-decoders') })
}
foreach ($job in $jobs) {
    $arguments = $job.Arguments
    & $binary @arguments
    if ($LASTEXITCODE -ne 0) { throw "Schema generation failed: $($arguments -join ' ')" }
}
Write-Output "Generated typed reader/writer modules for $Module"
