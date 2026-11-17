# Author: Carter Schonwald
# Compare complete typed loads with the same CPU-wide counter configuration.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Baseline,
    [Parameter(Mandatory)][string]$Candidate,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [ValidateRange(2,10)][int]$Pairs = 2
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$destination = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $destination) { throw 'Use a fresh output directory' }
$executables = @{
    baseline = (Resolve-Path -LiteralPath $Baseline).ProviderPath
    candidate = (Resolve-Path -LiteralPath $Candidate).ProviderPath
}
foreach ($metrics in @('ipc', 'dc,l2')) {
    for ($pair = 1; $pair -le $Pairs; $pair++) {
        $order = if ($pair % 2) { @('baseline','candidate') } else { @('candidate','baseline') }
        foreach ($variant in $order) {
            $output = Join-Path $destination "$metrics-$pair-$variant"
            & (Join-Path $PSScriptRoot 'Measure-CadCounters.ps1') `
                -Executable $executables[$variant] -InputFile $InputFile `
                -OutputDirectory $output -Metrics $metrics
            $lines = Get-Content -LiteralPath (Join-Path $output 'load.log')
            if (-not ($lines -match '^entities=\d+$')) { throw 'Missing completed model count' }
            Write-Output "Completed $metrics pair $pair $variant"
        }
    }
}
