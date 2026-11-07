# Author: Carter Schonwald
# Compare allocation by stable constructor family, not compiler-generated uniques.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Baseline,
    [Parameter(Mandatory)][string]$Candidate,
    [switch]$IncludeUnchanged
)
$ErrorActionPreference = 'Stop'
function Totals([string]$Path) {
    $result = @{}
    $rows = & (Join-Path $PSScriptRoot 'Read-TickyProfile.ps1') -Path $Path -PassThru
    foreach ($row in $rows) {
        # Non-constructor sites have no stable family across compilations.
        # Keep their kind totals rather than matching unstable STG names.
        $key = if ($row.Kind -eq 'Constructor') { $row.Family } else { $row.Kind }
        $result[$key] = [long]$result[$key] + [long]$row.AllocatedOf
    }
    return $result
}
$before = Totals $Baseline
$after = Totals $Candidate
$families = @($before.Keys) + @($after.Keys) | Sort-Object -Unique
foreach ($family in $families) {
    $old = [long]$before[$family]
    $new = [long]$after[$family]
    if ($IncludeUnchanged -or $old -ne $new) {
        [pscustomobject]@{
            Family = $family
            BaselineBytes = $old
            CandidateBytes = $new
            DeltaBytes = $new - $old
        }
    }
}
