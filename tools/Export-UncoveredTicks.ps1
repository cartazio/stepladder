# Author: Carter Schonwald
# Export exact zero-count HPC boxes without merging distinct compilation units.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$RunDirectory)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$run = (Resolve-Path -LiteralPath $RunDirectory).ProviderPath
$metadata = @(Get-ChildItem -LiteralPath (Join-Path $run 'metadata') -Directory)
if ($metadata.Count -eq 0) { throw 'No frozen HPC metadata' }
$arguments = @($metadata | ForEach-Object { "--hpcdir=$($_.FullName)" })
$pattern = '^\s*(?<index>\d+)\s+(?<count>\d+)\s+(?<unit>\S+)\s+(?<firstLine>\d+):(?<firstColumn>\d+)-(?<lastLine>\d+):(?<lastColumn>\d+)\s+(?<box>.+)$'
$manifest = @(foreach ($group in @('fixtures', 'combined')) {
    $counter = (Resolve-Path -LiteralPath (Join-Path $run "$group.tix")).ProviderPath
    $lines = @(& hpc show $counter @arguments)
    if ($LASTEXITCODE -ne 0) { throw "Cannot read $counter" }
    if ($lines.Count -eq 0) { throw "No ticks returned for $counter" }
    $uncovered = @(foreach ($line in $lines) {
        $match = [regex]::Match($line, $pattern)
        if (-not $match.Success) { throw "Unexpected hpc show output: $line" }
        if ($match.Groups['count'].Value -eq '0') {
            [pscustomobject]@{
                Unit = $match.Groups['unit'].Value
                Tick = [int]$match.Groups['index'].Value
                FirstLine = [int]$match.Groups['firstLine'].Value
                FirstColumn = [int]$match.Groups['firstColumn'].Value
                LastLine = [int]$match.Groups['lastLine'].Value
                LastColumn = [int]$match.Groups['lastColumn'].Value
                Box = $match.Groups['box'].Value
            }
        }
    })
    $destination = Join-Path $run "$group-uncovered.csv"
    $csv = ($uncovered | ConvertTo-Csv -NoTypeInformation) -join "`n"
    if (Test-Path -LiteralPath $destination) {
        if ([IO.File]::ReadAllText($destination) -cne $csv) { throw "Existing audit differs: $destination" }
    } else {
        [IO.File]::WriteAllText($destination, $csv, [Text.UTF8Encoding]::new($false))
    }
    [pscustomobject]@{
        Group = $group
        TotalBoxes = $lines.Count
        ZeroCountBoxes = $uncovered.Count
        CounterSHA256 = (Get-FileHash -LiteralPath $counter -Algorithm SHA256).Hash
        ExportSHA256 = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
        ToolSHA256 = (Get-FileHash -LiteralPath $PSCommandPath -Algorithm SHA256).Hash
    }
})
$manifest | Format-Table Group,TotalBoxes,ZeroCountBoxes
$json = ConvertTo-Json -InputObject $manifest
$manifestPath = Join-Path $run 'uncovered-export.json'
if (Test-Path -LiteralPath $manifestPath) {
    if ([IO.File]::ReadAllText($manifestPath) -cne $json) { throw 'Existing export manifest differs' }
} else {
    [IO.File]::WriteAllText($manifestPath, $json, [Text.UTF8Encoding]::new($false))
}
