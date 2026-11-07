# Author: Carter Schonwald
# Count decoded perf samples without treating truncated stacks as full callers.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Directory)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Directory).ProviderPath
foreach ($reader in @('direct', 'stream')) {
    $samples = [Collections.Generic.List[object]]::new()
    $frames = [Collections.Generic.List[string]]::new()
    foreach ($line in [IO.File]::ReadLines((Join-Path $root "$reader.stacks.txt"))) {
        if ([string]::IsNullOrWhiteSpace($line)) {
            if ($frames.Count) {
                $samples.Add([pscustomobject]@{Depth=$frames.Count; Leaf=$frames[0]; Unknown=(@($frames | Where-Object { $_ -match '\[unknown\]' }).Count -gt 0)})
                $frames.Clear()
            }
        } elseif ($line -match '^\s+[0-9a-f]+\s+(.+?)\s+\(') {
            $frames.Add($Matches[1])
        }
    }
    if ($frames.Count) { throw 'Unterminated sample; perf script output may be incomplete' }
    if (!$samples.Count) { throw "No decoded samples: $reader" }
    $haskell = @($samples | Where-Object { $_.Leaf -match 'Stepladder' })
    $hotspots = @([IO.File]::ReadLines((Join-Path $root "$reader.flat.txt")) |
        Where-Object { $_ -match '^\s+\d+\.\d+%\s' } | Select-Object -First 15)
    [pscustomobject]@{
        Reader=$reader
        Scope='Whole process, including final retention GC; CPU samples are not allocation counters'
        Samples=$samples.Count
        SingleFrame=@($samples | Where-Object Depth -eq 1).Count
        UnknownFrame=@($samples | Where-Object Unknown).Count
        StepladderLeafSamples=$haskell.Count
        StepladderLeafSingleFrame=@($haskell | Where-Object Depth -eq 1).Count
        DepthHistogram=@($samples | Group-Object Depth | Sort-Object { [int]$_.Name } |
            Select-Object @{Name='Depth'; Expression={[int]$_.Name}}, Count)
        Hotspots=$hotspots
    }
}
