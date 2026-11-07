# Author: Carter Schonwald
# Account for net live growth at minor collections, including noncopied storage.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$StatsFile)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[long]$previousLive = 0
[long]$allocated = 0
[long]$growth = 0
[long]$copied = 0
[long]$majorAllocated = 0
[int]$minorCollections = 0
$seen = $false
foreach ($line in [IO.File]::ReadLines((Resolve-Path -LiteralPath $StatsFile).ProviderPath)) {
    if ($line -notmatch '^\s*(\d+)\s+(\d+)\s+(\d+).*\(Gen:\s*(\d+)\)') { continue }
    [long]$allocation = $Matches[1]
    [long]$copies = $Matches[2]
    [long]$live = $Matches[3]
    [int]$generation = $Matches[4]
    if ($seen -and $generation -eq 0) {
        $allocated += $allocation
        $growth += $live - $previousLive
        $copied += $copies
        $minorCollections++
    } elseif ($seen) { $majorAllocated += $allocation }
    $previousLive = $live
    $seen = $true
}
if ($minorCollections -eq 0) { throw 'No minor collection intervals found' }
[pscustomobject]@{
    StatsFile = (Resolve-Path -LiteralPath $StatsFile).ProviderPath
    SHA256 = (Get-FileHash -LiteralPath $StatsFile).Hash
    MinorCollections = $minorCollections
    AllocatedInMinorIntervals = $allocated
    NetLiveGrowthInMinorIntervals = $growth
    AllocatedMinusNetLiveGrowth = $allocated - $growth
    NetLiveGrowthPercent = 100.0 * $growth / $allocated
    ChurnPercent = 100.0 * ($allocated - $growth) / $allocated
    ReportedCopiedBytes = $copied
    AllocatedInExcludedMajorIntervals = $majorAllocated
    Scope = 'Net live-byte accounting over intervals ending in minor GC. Includes noncopied storage; not object-identity survival. Major intervals excluded because they also reclaim old objects. Copied includes remembered-set work.'
} | ConvertTo-Json
