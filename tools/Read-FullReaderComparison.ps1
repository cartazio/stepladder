# Author: Carter Schonwald
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Path)
$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath (Join-Path $Path 'manifest.json') -Raw | ConvertFrom-Json
$rows = @(Get-ChildItem -LiteralPath $Path -Filter '*.log' | ForEach-Object {
    if ($_.Name -match '^(.*)-(direct|stream|(?:generic|specialized)-(?:boxed|unboxed))-(\d+)\.log$') {
        $inputName = $Matches[1]; $backend = $Matches[2]; $trial = [int]$Matches[3]
        $content = Get-Content -LiteralPath $_.FullName -Raw
        $seconds = [regex]::Match($content, 'read \+ interpret \+ share \+ force: ([0-9.]+) seconds')
        $allocation = [regex]::Match($content, 'cumulative allocation during load: (\d+) bytes')
        $retained = [regex]::Match($content, 'live heap delta: (\d+) bytes')
        $peak = [regex]::Match($content, '([0-9,]+) bytes maximum residency')
        $inputBytes = [regex]::Match($content, 'input bytes: (\d+)')
        if (!$seconds.Success -or !$allocation.Success -or !$retained.Success -or !$peak.Success -or !$inputBytes.Success) { throw "Incomplete log: $($_.Name)" }
        [pscustomobject]@{
            Input = $inputName; Backend = $backend; Trial = $trial
            InputBytes = [long]$inputBytes.Groups[1].Value
            Seconds = [double]::Parse($seconds.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
            AllocatedBytes = [long]$allocation.Groups[1].Value
            RetainedBytes = [long]$retained.Groups[1].Value
            SampledPeakHeapBytes = [long]($peak.Groups[1].Value.Replace(',',''))
        }
    }
})
# A directory with only its fastest completed cell is not a comparison.
$inputs = @($manifest.Hashes | Where-Object { $_.Path -match '\.(step|stp|p21|ifc)$' } |
    ForEach-Object { [IO.Path]::GetFileName($_.Path) })
$backends = if ($manifest.Variants) { @($manifest.Variants.Name) } else { @('direct','stream') }
if ($inputs.Count -eq 0) { throw 'Manifest has no input files' }
foreach ($inputName in $inputs) {
    foreach ($backend in $backends) {
        $cell = @($rows | Where-Object { $_.Input -eq $inputName -and $_.Backend -eq $backend })
        if ($cell.Count -ne $manifest.Trials -or
            @(Compare-Object @($cell.Trial | Sort-Object) @(1..$manifest.Trials)).Count) {
            throw "Incomplete trial coverage: $inputName $backend"
        }
        $checkName = if ($manifest.Variants) { "$inputName-$backend-check.log" } else { "$inputName-check.log" }
        $check = Get-Content -LiteralPath (Join-Path $Path $checkName) -Raw
        if ($check -notmatch 'Complete encoded content, source identities, ordering and sharing counts agree\.') {
            throw "Missing full-model agreement: $checkName"
        }
    }
}
if ($rows.Count -ne $inputs.Count * $backends.Count * $manifest.Trials) { throw 'Unexpected trial cells' }
$rows | Group-Object Input,Backend | ForEach-Object {
    $times = @($_.Group.Seconds | Sort-Object)
    $backend = $_.Group[0].Backend
    $axes = $backend -split '-'
    [pscustomobject]@{
        Input = $_.Group[0].Input; Backend = $_.Group[0].Backend; Trials = $times.Count
        ExpectedTrials = $manifest.Trials
        TrialsComplete = $times.Count -eq $manifest.Trials
        PredicateDispatch = if ($axes.Count -eq 2) {
            if ($axes[0] -eq 'specialized') { 'INLINE requested for scanRun and advance' }
            else { 'No explicit INLINE on scanRun or advance' }
        } else { 'Not recorded by variant name' }
        LoopCursor = if ($axes.Count -eq 2) {
            if ($axes[1] -eq 'unboxed') { 'Explicit Int# loop in source' }
            else { 'Strict Int loop in source; GHC may unbox it' }
        } else { 'Not recorded by variant name' }
        InputBytes = @($_.Group.InputBytes | Sort-Object -Unique)
        ReadStrategy = if ($_.Group[0].Backend -eq 'direct') {
            'Whole-file byte buffer scanned into a token tape'
        } else { 'Chunked input with incremental lexing and structural events' }
        ConstructionStrategy = if ($_.Group[0].Backend -eq 'direct') {
            'Interpret token tape while constructing Core tables'
        } else { 'Consume events with an aggregate/record construction stack; store completed values and records in Core tables' }
        Result = 'Fully forced generic STEP Core, including entity bindings and sharing tables; no schema-specialized CAD construction or rendering'
        TimedWork = 'Read input, parse, construct and force complete Core; excludes final retention GC and separate equivalence check'
        AllocationScope = 'Load plus small harness overhead and final retention GC; excludes separate equivalence check'
        MedianSeconds = if ($times.Count % 2) { $times[[int][math]::Floor($times.Count/2)] } else { ($times[$times.Count/2-1]+$times[$times.Count/2])/2 }
        MinSeconds = $times[0]; MaxSeconds = $times[-1]
        AllocatedBytes = @($_.Group.AllocatedBytes | Sort-Object -Unique)
        RetainedBytes = @($_.Group.RetainedBytes | Sort-Object -Unique)
        SampledPeakHeapBytes = @($_.Group.SampledPeakHeapBytes | Sort-Object -Unique)
        IndividualTrials = @($_.Group | Sort-Object Trial)
    }
} | ConvertTo-Json -Depth 4
