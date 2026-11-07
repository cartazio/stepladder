# Author: Carter Schonwald
# Inspect the live-heap composition at the largest recorded sample.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Path, [switch]$TimeSeries)
$ErrorActionPreference = 'Stop'
$sampleTime = 0.0
$sampleBytes = [long]0
$peakTime = 0.0
$peakBytes = [long]0
$samples = 0
$bands = @{}
$peakBands = @{}
$timeline = [Collections.Generic.List[object]]::new()
foreach ($line in [IO.File]::ReadLines((Resolve-Path -LiteralPath $Path).ProviderPath)) {
    if ($line -match '^BEGIN_SAMPLE\s+([0-9.]+)') {
        $sampleTime = [double]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture)
        $sampleBytes = 0
        $bands = @{}
    } elseif ($line -match '^END_SAMPLE') {
        $samples++
        if ($TimeSeries) {
            $timeline.Add([pscustomobject]@{ Seconds=$sampleTime; LiveBytes=$sampleBytes; Bands=$bands })
        }
        if ($sampleBytes -gt $peakBytes) {
            $peakBytes = $sampleBytes
            $peakTime = $sampleTime
            $peakBands = $bands
        }
    } elseif ($line -match '^(.*)\t([0-9]+)$') {
        $bytes = [long]$Matches[2]
        $sampleBytes += $bytes
        $bands[$Matches[1]] = $bytes
    }
}
if ($samples -eq 0) { throw 'No heap samples found' }
[pscustomobject]@{
    File = $Path
    SHA256 = (Get-FileHash -LiteralPath $Path).Hash
    Samples = $samples
    PeakLiveBytes = $peakBytes
    PeakSampleSeconds = $peakTime
    LeadingBandsAtPeak = @($peakBands.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 12 | ForEach-Object {
        [pscustomobject]@{ Band=$_.Key; Bytes=$_.Value }
    })
    TimeSeries = @($timeline.ToArray())
} | ConvertTo-Json -Depth 6
