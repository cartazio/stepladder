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
$suites = @('examples', 'core-laws', 'internal-laws')

Push-Location $projectRoot
try {
    & cabal build @suites --offline --enable-coverage "--builddir=$buildRoot"
    if ($LASTEXITCODE -ne 0) { throw 'Instrumented build failed.' }
    New-Item -ItemType Directory -Path $reportRoot | Out-Null
    $sourceRoot = Join-Path $reportRoot 'sources'
    $sourceFiles = @()
    foreach ($directory in @('src', 'test', 'test-core', 'test-internal')) {
        $sourceFiles += Get-ChildItem -LiteralPath (Join-Path $projectRoot $directory) -Recurse -Filter '*.hs' -File
    }
    $sourceFiles += Get-Item -LiteralPath (Join-Path $projectRoot 'stepladder.cabal'),
        (Join-Path $projectRoot 'cabal.project'), (Join-Path $projectRoot 'tools/Test-Coverage.ps1'),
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
    foreach ($suite in $suites) {
        $binaryOutput = @(& cabal list-bin $suite --offline --enable-coverage "--builddir=$buildRoot")
        if ($LASTEXITCODE -ne 0 -or $binaryOutput.Count -ne 1) {
            throw "Cannot resolve executable for $suite."
        }
        $binary = (Resolve-Path $binaryOutput[0]).Path
        $tixPath = Join-Path $reportRoot "$suite.tix"
        [Environment]::SetEnvironmentVariable('HPCTIXFILE', $tixPath, 'Process')
        $suiteArguments = @()
        if ($Large -and $suite -eq 'core-laws') {
            $suiteArguments = @('test/corpus/boxy.stp', 'test/corpus/moon-buggy.stp',
                'test/corpus/voron-bambu.step', 'test/corpus/voron-manta.step',
                'test/large/Voron_2.4r2_Assembly.step')
        }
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
    $combined = Join-Path $reportRoot 'combined.tix'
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
