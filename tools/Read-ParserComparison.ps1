# Author: Carter Schonwald
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Path, [switch]$AllowIncomplete)
$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath (Join-Path $Path 'manifest.json') -Raw | ConvertFrom-Json
$culture = [Globalization.CultureInfo]::InvariantCulture
$inputs = @($manifest.Hashes | Where-Object { $_.Path -match '\.(step|stp)$' })
$rows = foreach ($inputFile in $inputs) {
    $inputName = [IO.Path]::GetFileName($inputFile.Path)
    foreach ($backend in @('core','stream','bytes','atto','mega','parsec')) {
        $trials = @()
        $strategies = @()
        $sizes = @()
        foreach ($trial in 1..$manifest.Trials) {
            $log = Join-Path $Path "$inputName-$backend-$trial.log"
            if (!(Test-Path -LiteralPath $log)) { continue }
            $content = Get-Content -LiteralPath $log -Raw
            if (!$content) { continue }
            $measurement = [regex]::Match($content, "(?m)^$backend seconds=([0-9.]+) allocated_bytes=(\d+) retained_bytes=(\d+) gc_seconds=([0-9.]+)")
            $peak = [regex]::Match($content, '([0-9,]+) bytes maximum residency')
            if (!$measurement.Success -or !$peak.Success) { continue }
            $strategy = [regex]::Match($content, '(?m)^strategy: (.+)')
            $size = [regex]::Match($content, '(?m)^input: .+ \((\d+) bytes\)')
            if (!$strategy.Success -or !$size.Success) { throw "Missing workload description: $log" }
            $strategies += $strategy.Groups[1].Value.Trim()
            $inputBytes = [long]$size.Groups[1].Value
            $seconds = [double]::Parse($measurement.Groups[1].Value, $culture)
            $allocatedBytes = [long]$measurement.Groups[2].Value
            $retainedBytes = [long]$measurement.Groups[3].Value
            $sizes += $inputBytes
            $trials += [pscustomobject]@{
                Trial = $trial
                Seconds = $seconds
                InputMBPerSecond = $inputBytes / $seconds / 1e6
                AllocatedBytes = $allocatedBytes
                AllocationPerInputByte = $allocatedBytes / $inputBytes
                RetainedBytes = $retainedBytes
                RetainedPerInputByte = $retainedBytes / $inputBytes
                GCSeconds = [double]::Parse($measurement.Groups[4].Value, $culture)
                SampledPeakHeapBytes = [long]$peak.Groups[1].Value.Replace(',','')
            }
        }
        $strategies = @($strategies | Sort-Object -Unique)
        $sizes = @($sizes | Sort-Object -Unique)
        if ($strategies.Count -gt 1 -or $sizes.Count -gt 1) { throw "Inconsistent workload: $inputName $backend" }
        $check = Join-Path $Path "$inputName-$backend-check.log"
        $agreement = if ($backend -eq 'core') { 'Reference implementation' }
            elseif ((Test-Path -LiteralPath $check) -and
                (Select-String -LiteralPath $check -SimpleMatch "$backend`: complete content, identities, order and sharing counts agree" -Quiet)) { 'Passed' }
            else { 'Not established' }
        $complete = $trials.Count -eq $manifest.Trials -and $agreement -ne 'Not established'
        if (!$complete -and !$AllowIncomplete) { throw "Incomplete comparison: $inputName $backend ($($trials.Count)/$($manifest.Trials) trials; agreement: $agreement)" }
        $times = @($trials.Seconds | Sort-Object)
        $median = if ($times.Count) {
            $middle = [int][math]::Floor($times.Count / 2)
            if ($times.Count % 2) { $times[$middle] } else { ($times[$middle-1] + $times[$middle]) / 2 }
        } else { $null }
        [pscustomobject]@{
            Artifacts = (Resolve-Path -LiteralPath $Path).ProviderPath
            Input = $inputName; InputSHA256 = $inputFile.Hash; InputBytes = $sizes
            Backend = $backend; Strategy = $strategies; Contract = $manifest.Contract
            Build = $manifest.Build; Cache = $manifest.Cache
            Agreement = $agreement; Complete = $complete
            ExpectedTrials = $manifest.Trials; CompletedTrials = $trials.Count
            MedianSeconds = $median; Trials = $trials
        }
    }
}
$rows | ConvertTo-Json -Depth 6
