# Author: Carter Schonwald
# Run from any directory. Reports retain the distinction between library-unit
# coverage and internal-law tests compiled from the same private source files.
[CmdletBinding()]
param([switch]$Large)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$buildRoot = Join-Path $projectRoot 'dist-coverage'
$runName = 'run-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ')
$reportRoot = Join-Path $buildRoot $runName
$previousTix = [Environment]::GetEnvironmentVariable('HPCTIXFILE', 'Process')
$suites = @('examples', 'format-laws', 'internal-laws')

Push-Location $projectRoot
try {
    & cabal build @suites --offline --enable-coverage "--builddir=$buildRoot"
    if ($LASTEXITCODE -ne 0) { throw 'Instrumented build failed.' }
    New-Item -ItemType Directory -Path $reportRoot | Out-Null
    # Freeze the fixture selection and record the bytes actually tested, including
    # locally supplied large files that are deliberately absent from Git.
    $corpusPaths = @(Get-ChildItem -LiteralPath 'test/corpus' -File |
        Where-Object { $_.Extension -in '.step', '.stp', '.ifc', '.p21' } |
        Sort-Object Name | ForEach-Object { $_.FullName })
    if ($Large) {
        $largePaths = @(Get-ChildItem -LiteralPath 'test/large' -File |
            Where-Object { $_.Extension -in '.step', '.stp' } |
            Sort-Object Name | ForEach-Object { $_.FullName })
        if ($largePaths.Count -eq 0) { throw 'Large corpus requested but no STEP fixtures found.' }
        $corpusPaths += $largePaths
    }
    if ($corpusPaths.Count -eq 0) { throw 'No STEP corpus fixtures found.' }
    $fixtureManifest = @($corpusPaths | ForEach-Object {
        $fixture = Get-Item -LiteralPath $_
        [pscustomobject]@{
            Path = [IO.Path]::GetRelativePath($projectRoot, $fixture.FullName)
            Bytes = $fixture.Length
            SHA256 = (Get-FileHash -LiteralPath $fixture.FullName -Algorithm SHA256).Hash
        }
    })
    $fixtureManifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $reportRoot 'fixture-manifest.json')
    $sourceRoot = Join-Path $reportRoot 'sources'
    $sourceFiles = @()
    foreach ($directory in @('src', 'test', 'test-format', 'test-internal')) {
        $sourceFiles += Get-ChildItem -LiteralPath (Join-Path $projectRoot $directory) -Recurse -Filter '*.hs' -File
    }
    $sourceFiles += Get-ChildItem -LiteralPath (Join-Path $projectRoot 'test/upstream') -Recurse -File
    $sourceFiles += Get-Item -LiteralPath (Join-Path $projectRoot 'stepladder.cabal'),
        (Join-Path $projectRoot 'cabal.project'), (Join-Path $projectRoot 'tools/Test-Coverage.ps1'),
        (Join-Path $projectRoot 'tools/Generate-CodePages.py'), (Join-Path $projectRoot 'tools/Check-CodePages.hs'),
        (Join-Path $projectRoot 'tools/Report-FixtureCoverage.ps1'),
        (Join-Path $projectRoot 'tools/Extract-CsgrsFixtures.ps1'),
        (Join-Path $projectRoot 'tools/Import-SteputilsFixtures.ps1'),
        (Join-Path $projectRoot 'test/corpus-sources.json')
    $sourceManifest = @($sourceFiles | ForEach-Object {
        $relative = [IO.Path]::GetRelativePath($projectRoot, $_.FullName)
        $destination = Join-Path $sourceRoot $relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        Copy-Item -LiteralPath $_.FullName -Destination $destination
        [pscustomobject]@{ Path = $relative; SHA256 = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash }
    })
    $sourceManifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $reportRoot 'source-manifest.json')
    & ghc --version | Set-Content -LiteralPath (Join-Path $reportRoot 'tool-versions.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Cannot record GHC version.' }
    & cabal --version | Add-Content -LiteralPath (Join-Path $reportRoot 'tool-versions.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Cannot record Cabal version.' }
    $tixPaths = @()
    foreach ($suite in @($suites + @('corpus', 'upstream', 'code-pages'))) {
        $component = if ($suite -in 'corpus', 'upstream', 'code-pages') { 'format-laws' } else { $suite }
        $binaryOutput = @(& cabal list-bin $component --offline --enable-coverage "--builddir=$buildRoot")
        if ($LASTEXITCODE -ne 0 -or $binaryOutput.Count -ne 1) {
            throw "Cannot resolve executable for $suite."
        }
        $binary = (Resolve-Path $binaryOutput[0]).Path
        $tixPath = Join-Path $reportRoot "$suite.tix"
        [Environment]::SetEnvironmentVariable('HPCTIXFILE', $tixPath, 'Process')
        $suiteArguments = @()
        # Corpus and upstream fixtures have their own counter files below.
        # Do not execute them a second time through format-laws' default mode.
        if ($suite -eq 'format-laws') { $suiteArguments = @('--laws-only') }
        if ($suite -eq 'corpus') { $suiteArguments = @('--corpus-only') + $corpusPaths }
        if ($suite -eq 'upstream') { $suiteArguments = @('--upstream-only') }
        if ($suite -eq 'code-pages') { $suiteArguments = @('--code-pages-only') }
        & $binary @suiteArguments | Tee-Object -FilePath (Join-Path $reportRoot "$suite.log")
        if ($LASTEXITCODE -ne 0) { throw "Test suite $suite failed; see $reportRoot." }
        if (-not (Test-Path -LiteralPath $tixPath)) { throw "No coverage counters from $suite." }
        $tixPaths += $tixPath
    }

    # GHC places test-unit metadata beside its objects, not beside library
    # metadata. Discover both roots rather than hard-coding a GHC version.
    $mixRoots = @(Get-ChildItem -LiteralPath (Join-Path $buildRoot 'build') -Recurse -Filter '*.mix' -File |
        ForEach-Object { $_.Directory.Parent.FullName } | Sort-Object -Unique)
    if ($mixRoots.Count -eq 0) { throw 'No HPC metadata found.' }
    $metadataRoot = Join-Path $reportRoot 'metadata'
    New-Item -ItemType Directory -Path $metadataRoot | Out-Null
    $mixArguments = @()
    for ($index = 0; $index -lt $mixRoots.Count; $index++) {
        $savedMix = Join-Path $metadataRoot "mix-$index"
        Copy-Item -LiteralPath $mixRoots[$index] -Destination $savedMix -Recurse
        $mixArguments += "--hpcdir=$savedMix"
    }
    # Reject mixed evidence if source changed while a suite was running.
    foreach ($entry in $sourceManifest) {
        $currentHash = (Get-FileHash -LiteralPath (Join-Path $projectRoot $entry.Path) -Algorithm SHA256).Hash
        if ($currentHash -ne $entry.SHA256) { throw "Source changed during coverage run: $($entry.Path)" }
    }
    foreach ($entry in $fixtureManifest) {
        $currentHash = (Get-FileHash -LiteralPath (Join-Path $projectRoot $entry.Path) -Algorithm SHA256).Hash
        if ($currentHash -ne $entry.SHA256) { throw "Fixture changed during coverage run: $($entry.Path)" }
    }
    $combined = Join-Path $reportRoot 'combined.tix'
    $corpusTix = Join-Path $reportRoot 'corpus.tix'
    & hpc report $corpusTix @mixArguments --exclude=Main --exclude=Differential --per-module |
        Tee-Object -FilePath (Join-Path $reportRoot 'corpus-coverage.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Cannot report real-corpus coverage.' }
    & hpc markup $corpusTix @mixArguments --exclude=Main --exclude=Differential "--srcdir=$sourceRoot" "--destdir=$(Join-Path $reportRoot 'corpus-html')"
    if ($LASTEXITCODE -ne 0) { throw 'Cannot generate real-corpus HPC HTML.' }
    $upstreamTix = Join-Path $reportRoot 'upstream.tix'
    & hpc report $upstreamTix @mixArguments --exclude=Main --exclude=Differential --per-module |
        Tee-Object -FilePath (Join-Path $reportRoot 'upstream-coverage.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Cannot report upstream-fixture coverage.' }
    & hpc markup $upstreamTix @mixArguments --exclude=Main --exclude=Differential "--srcdir=$sourceRoot" "--destdir=$(Join-Path $reportRoot 'upstream-html')"
    if ($LASTEXITCODE -ne 0) { throw 'Cannot generate upstream-fixture HPC HTML.' }
    & (Join-Path $PSScriptRoot 'Report-FixtureCoverage.ps1') -RunDirectory $reportRoot
    # Generated conformance cases use upstream mapping data but are not
    # unmodified STEP fixtures. Preserve their counters separately.
    & hpc report (Join-Path $reportRoot 'code-pages.tix') @mixArguments --exclude=Main --exclude=Differential --per-module |
        Tee-Object -FilePath (Join-Path $reportRoot 'code-pages-coverage.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Cannot report generated code-page coverage.' }
    & hpc sum --union --exclude=Main --exclude=Differential "--output=$combined" @tixPaths
    if ($LASTEXITCODE -ne 0) { throw 'Cannot combine HPC counters.' }
    & hpc report $combined @mixArguments --per-module |
        Tee-Object -FilePath (Join-Path $reportRoot 'coverage.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Cannot report HPC counters.' }
    & hpc markup $combined @mixArguments "--srcdir=$sourceRoot" "--destdir=$(Join-Path $reportRoot 'html')"
    if ($LASTEXITCODE -ne 0) { throw 'Cannot generate HPC HTML.' }
    Write-Output "Coverage artifacts: $reportRoot"
}
finally {
    [Environment]::SetEnvironmentVariable('HPCTIXFILE', $previousTix, 'Process')
    Pop-Location
}
