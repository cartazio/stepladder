# Author: Carter Schonwald
# Serialized optimized loads, with inputs, executable and source fingerprints.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string[]]$InputPaths,
    [ValidateRange(1, 100)][int]$Trials = 3
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
Push-Location $repo
try {
    $inputs = @($InputPaths | ForEach-Object {
        $resolved = (Resolve-Path -LiteralPath $_).ProviderPath
        [pscustomobject]@{
            Path = $resolved
            Bytes = (Get-Item -LiteralPath $resolved).Length
            SHA256 = (Get-FileHash -LiteralPath $resolved -Algorithm SHA256).Hash
        }
    })
    & cabal build stepladder-core-measure --offline -O2 --disable-coverage --disable-profiling --builddir=dist-core-perf
    if ($LASTEXITCODE -ne 0) { throw 'Optimized build failed' }
    $binaryPath = & cabal list-bin stepladder-core-measure --offline -O2 --disable-coverage --disable-profiling --builddir=dist-core-perf
    if ($LASTEXITCODE -ne 0) { throw 'Executable discovery failed' }
    $binary = (Resolve-Path -LiteralPath $binaryPath.Trim()).ProviderPath
    $stamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ')
    $output = Join-Path $repo "dist-core-perf/run-$stamp"
    $null = New-Item -ItemType Directory -Path $output
    $sources = @(Get-ChildItem src, bench-core -Filter '*.hs' -Recurse)
    $sources += Get-Item stepladder.cabal, cabal.project, tools/Measure-Core.ps1
    $fingerprints = @($sources | Sort-Object FullName | ForEach-Object {
        [pscustomobject]@{
            Path = [IO.Path]::GetRelativePath($repo, $_.FullName)
            SHA256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash
        }
    })
    [pscustomobject]@{
        TimestampUTC = $stamp
        Compiler = (& ghc --numeric-version)
        Executable = $binary
        ExecutableSHA256 = (Get-FileHash -LiteralPath $binary -Algorithm SHA256).Hash
        Inputs = $inputs
        Sources = $fingerprints
        Trials = $Trials
        RTS = @('-T', '-s')
        Cache = 'Uncontrolled OS cache; input hashing precedes trials'
        Boundary = 'Read, parse, share, force Core; excludes final retained-heap GC'
    } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $output 'manifest.json')
    for ($trial = 1; $trial -le $Trials; $trial++) {
        for ($index = 0; $index -lt $inputs.Count; $index++) {
            $inputFile = $inputs[$index]
            $log = Join-Path $output "input-$index-trial-$trial.log"
            Write-Host "Trial $trial/$Trials : $($inputFile.Path)"
            & $binary $inputFile.Path +RTS -T -s 2>&1 | Tee-Object -FilePath $log
            if ($LASTEXITCODE -ne 0) { throw "Load failed; see $log" }
        }
    }
    foreach ($source in $fingerprints) {
        $actual = (Get-FileHash -LiteralPath (Join-Path $repo $source.Path) -Algorithm SHA256).Hash
        if ($actual -ne $source.SHA256) { throw "Source changed during measurement: $($source.Path)" }
    }
    Write-Host "Measurements: $output"
} finally {
    Pop-Location
}
