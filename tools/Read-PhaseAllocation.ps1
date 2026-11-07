# Author: Carter Schonwald
# Sum individual allocation (never inherited percentages) from GHC -P trees.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Path)
$ErrorActionPreference = 'Stop'
$stack = [Collections.Generic.List[object]]::new()
$rows = [Collections.Generic.List[object]]::new()
$allBytes = [long]0
$reportedBytes = [long]-1
$pattern = '^(?<indent> *)(?<name>\S+)\s+(?<module>\S+)\s+.+?\s+\d+\s+\d+\s+[0-9.]+\s+[0-9.]+\s+[0-9.]+\s+[0-9.]+\s+\d+\s+(?<bytes>\d+)\s*$'
foreach ($line in [IO.File]::ReadLines((Resolve-Path -LiteralPath $Path).ProviderPath)) {
    if ($line -match 'total alloc\s*=\s*([0-9,]+) bytes') {
        $reportedBytes = [long]($Matches[1] -replace ',', '')
    }
    if ($line -notmatch $pattern) { continue }
    $depth = $Matches.indent.Length
    $name = $Matches.name
    $module = $Matches.module
    $bytes = [long]$Matches.bytes
    $allBytes += $bytes
    while ($stack.Count -gt 0 -and $stack[$stack.Count - 1].Depth -ge $depth) {
        $stack.RemoveAt($stack.Count - 1)
    }
    $stack.Add([pscustomobject]@{ Depth=$depth; Name=$name; Module=$module })
    $phase = @($stack | Where-Object Name -In @('load_phase','save_phase','verification_phase') | Select-Object -Last 1)
    if ($phase.Count -eq 1 -and $bytes -gt 0) {
        $rows.Add([pscustomobject]@{
            Phase=$phase[0].Name; Site="$module.$name"; Bytes=$bytes
            Parent=if ($stack.Count -gt 1) { $stack[$stack.Count - 2].Module + '.' + $stack[$stack.Count - 2].Name } else { '' }
        })
    }
}
if ($rows.Count -eq 0) { throw 'No phase-labelled allocation rows; requires a GHC -P report' }
if ($allBytes -ne $reportedBytes) { throw "Tree allocation $allBytes differs from reported $reportedBytes" }
$result = foreach ($phase in $rows | Group-Object Phase) {
    [pscustomobject]@{
        Phase=$phase.Name
        Bytes=($phase.Group | Measure-Object Bytes -Sum).Sum
        Sites=@($phase.Group | Group-Object Site | ForEach-Object {
            [pscustomobject]@{ Site=$_.Name; Bytes=($_.Group | Measure-Object Bytes -Sum).Sum }
        } | Sort-Object Bytes -Descending | Select-Object -First 15)
        BindCallers=@($phase.Group | Where-Object Site -EQ 'GHC.Internal.Base.>>=' | Group-Object Parent | ForEach-Object {
            [pscustomobject]@{ Parent=$_.Name; Bytes=($_.Group | Measure-Object Bytes -Sum).Sum }
        } | Sort-Object Bytes -Descending | Select-Object -First 8)
    }
}
$result | ConvertTo-Json -Depth 5
