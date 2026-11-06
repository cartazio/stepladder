# Author: Carter Schonwald
# Read GHC textual ticky counters; allocation columns are bytes, not counts.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Path, [int]$Top = 12)
$ErrorActionPreference = 'Stop'
$resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
$rows = [Collections.Generic.List[object]]::new()
foreach ($line in [IO.File]::ReadLines($resolved)) {
    if ($line -match '^\s*(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(.*?)\s{2,}(.+)$') {
        $name = $Matches[6]
        $entries = [long]$Matches[1]
        $allocatedBy = [long]$Matches[2]
        $allocatedOf = [long]$Matches[3]
        $kind = if ($name -match '\(thk[,)]') { 'Thunk' }
                elseif ($name -match '\(con:') { 'Constructor' }
                elseif ($name -match '\(fun\)') { 'Function' }
                else { 'Other' }
        $rows.Add([pscustomobject]@{
            Entries = $entries
            AllocatedBy = $allocatedBy
            AllocatedOf = $allocatedOf
            Kind = $kind
            Name = $name
        })
    }
}
if ($rows.Count -eq 0) { throw "No ticky rows found in $resolved" }
"Profile: $resolved"
$rows | Group-Object Kind | ForEach-Object {
    [pscustomobject]@{ Kind = $_.Name; AllocatedOf = ($_.Group | Measure-Object AllocatedOf -Sum).Sum }
} | Format-Table
"Largest thunk sites (AllocatedOf and AllocatedBy are different quantities):"
$rows | Where-Object Kind -EQ Thunk | Sort-Object AllocatedOf -Descending |
    Select-Object -First $Top | Format-List
