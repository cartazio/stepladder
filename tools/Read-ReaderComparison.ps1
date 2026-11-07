# Author: Carter Schonwald
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Path)
$ErrorActionPreference = 'Stop'
$measurements = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
$runs = $measurements | Group-Object Input, Strategy, Trial | ForEach-Object {
    [pscustomobject]@{
        Input = $_.Group[0].Input
        Strategy = $_.Group[0].Strategy
        Trial = $_.Group[0].Trial
        Seconds = ($_.Group | Measure-Object Seconds -Sum).Sum
        AllocatedBytes = [long]($_.Group | Measure-Object AllocatedBytes -Sum).Sum
    }
}
$summary = @($runs | Group-Object Input, Strategy | ForEach-Object {
    $times = @($_.Group.Seconds | Sort-Object)
    $allocations = @($_.Group.AllocatedBytes | Sort-Object)
    $middle = [int][math]::Floor($times.Count/2)
    $median = if ($times.Count % 2) { $times[$middle] } else { ($times[$middle-1]+$times[$middle])/2 }
    [pscustomobject]@{
        Input = $_.Group[0].Input
        Strategy = $_.Group[0].Strategy
        Trials = $times.Count
        MedianSeconds = $median
        MinSeconds = $times[0]
        MaxSeconds = $times[-1]
        MinAllocatedBytes = $allocations[0]
        MaxAllocatedBytes = $allocations[-1]
    }
})
$summary | ConvertTo-Json -Depth 4
