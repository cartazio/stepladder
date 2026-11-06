# Author: Carter Schonwald
# Read GHC .hp samples without treating profiling output as executable input.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Path,
    [int]$Top = 15,
    [string]$CategoryPattern = '^THUNK',
    [switch]$SummaryOnly
)
$ErrorActionPreference = 'Stop'
$resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
$culture = [Globalization.CultureInfo]::InvariantCulture
$samples = [Collections.Generic.List[object]]::new()
$categories = $null
$time = 0.0
foreach ($line in [IO.File]::ReadLines($resolved)) {
    if ($line.StartsWith('BEGIN_SAMPLE ')) {
        $time = [double]::Parse($line.Substring(13), $culture)
        $categories = @{}
    } elseif ($line.StartsWith('END_SAMPLE ') -and $null -ne $categories) {
        [long]$total = 0
        foreach ($bytes in $categories.Values) { $total += $bytes }
        [long]$selected = 0
        foreach ($category in $categories.GetEnumerator()) {
            if ($category.Key -match $CategoryPattern) { $selected += $category.Value }
        }
        $samples.Add([pscustomobject]@{ Seconds = $time; Bytes = $total; SelectedBytes = $selected; Categories = $categories })
        $categories = $null
    } elseif ($null -ne $categories -and $line -match '^(.+)\s+(\d+)$') {
        $name = $Matches[1].TrimEnd()
        $categories[$name] = [long]$categories[$name] + [long]$Matches[2]
    }
}
if ($samples.Count -eq 0) { throw "No complete heap samples in $resolved" }
$peak = $samples | Sort-Object Bytes -Descending | Select-Object -First 1
"Profile: $resolved"
"Complete samples: $($samples.Count)"
"Peak sampled heap: $($peak.Bytes) bytes at $($peak.Seconds) CPU seconds"
$selectedPeak = $samples | Sort-Object SelectedBytes -Descending | Select-Object -First 1
"Peak sampled categories matching '$CategoryPattern': $($selectedPeak.SelectedBytes) bytes at $($selectedPeak.Seconds) CPU seconds"
$peak.Categories.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top |
    Format-Table @{Name='Category at peak'; Expression={$_.Key}}, @{Name='Bytes'; Expression={$_.Value}}
if (-not $SummaryOnly) { $samples | Select-Object Seconds, Bytes | Format-Table }
