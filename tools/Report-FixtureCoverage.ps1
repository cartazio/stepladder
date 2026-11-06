# Author: Carter Schonwald
# Re-report a completed run using its frozen counters, metadata and sources.
# Includes downloaded CAD models and upstream regressions (downloaded files
# and exact inputs extracted from retained upstream tests, including invalid
# files). Excludes generated conformance cases and synthetic law tests.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$RunDirectory)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$runRoot = (Resolve-Path -LiteralPath $RunDirectory).Path
$sourceRoot = Join-Path $runRoot 'sources'
$inputs = @('corpus.tix', 'upstream.tix') | ForEach-Object {
    (Resolve-Path -LiteralPath (Join-Path $runRoot $_)).Path
}
$metadata = @(Get-ChildItem -LiteralPath (Join-Path $runRoot 'metadata') -Directory)
if ($metadata.Count -eq 0) { throw 'No frozen HPC metadata found.' }
if (-not (Test-Path -LiteralPath $sourceRoot -PathType Container)) {
    throw 'No frozen source snapshot found.'
}
$mixArguments = @($metadata | ForEach-Object { "--hpcdir=$($_.FullName)" })
$combined = Join-Path $runRoot 'fixtures.tix'
& hpc sum --union --exclude=Main --exclude=Differential "--output=$combined" @inputs
if ($LASTEXITCODE -ne 0) { throw 'Cannot combine fixture counters.' }
& hpc report $combined @mixArguments --per-module |
    Tee-Object -FilePath (Join-Path $runRoot 'fixtures-coverage.txt')
if ($LASTEXITCODE -ne 0) { throw 'Cannot report fixture coverage.' }
& hpc markup $combined @mixArguments "--srcdir=$sourceRoot" "--destdir=$(Join-Path $runRoot 'fixtures-html')"
if ($LASTEXITCODE -ne 0) { throw 'Cannot annotate fixture coverage.' }
