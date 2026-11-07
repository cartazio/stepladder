# Author: Carter Schonwald
[CmdletBinding()]
param([Parameter(Mandatory)][string]$RunDirectory)
$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath (Join-Path $RunDirectory 'manifest.json') -Raw | ConvertFrom-Json
$rows = @(Get-Content -LiteralPath (Join-Path $RunDirectory 'measurements.json') -Raw | ConvertFrom-Json)
if ($rows.Count -ne $manifest.Trials * $manifest.RequestBytes.Count) { throw 'Incomplete input-request comparison' }
function Median([double[]]$Values) {
    $ordered = @($Values | Sort-Object)
    $middle = [int][Math]::Floor($ordered.Count / 2)
    if ($ordered.Count % 2) { return $ordered[$middle] }
    return ($ordered[$middle-1] + $ordered[$middle]) / 2
}
Write-Output $manifest.Strategy
Write-Output $manifest.Cache
Write-Output $manifest.Scope
foreach ($request in $manifest.RequestBytes) {
    $cell = @($rows | Where-Object RequestBytes -EQ $request)
    if ($cell.Count -ne $manifest.Trials -or
        @($cell.Trial | Sort-Object -Unique).Count -ne $manifest.Trials -or
        @($cell | Where-Object FeedBytes -NE $manifest.ParserFeedBytes).Count) {
        throw "Invalid trial coverage for request $request"
    }
    [pscustomobject]@{
        RequestKiB = $request / 1024
        FeedKiB = $manifest.ParserFeedBytes / 1024
        Trials = $cell.Count
        MedianLoadSeconds = Median $cell.Seconds
        MinLoadSeconds = ($cell.Seconds | Measure-Object -Minimum).Minimum
        MaxLoadSeconds = ($cell.Seconds | Measure-Object -Maximum).Maximum
        MedianReadMs = (Median $cell.ReadNanoseconds) / 1e6
        WorstReadMs = ($cell.LongestReadNanoseconds | Measure-Object -Maximum).Maximum / 1e6
        MedianAllocatedBytes = Median $cell.AllocatedBytes
        ReadCalls = $cell[0].ReadCalls
    }
}
