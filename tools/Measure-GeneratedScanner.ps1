# Author: Carter Schonwald
[CmdletBinding()]
param([ValidateRange(1,100)][int]$Trials = 3)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$project = Join-Path $repo 'experiments/generated'
Push-Location $project
try {
    & cabal build --offline generated-probe
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    $binary = (& cabal list-bin generated-probe).Trim()
    if ($LASTEXITCODE -ne 0) { throw 'Executable lookup failed' }
    $run = Join-Path $repo ('dist-core-perf/generated-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
    New-Item -ItemType Directory -Path $run | Out-Null
    $inputs = @(
        Join-Path $repo 'test/large/Voron_2.4r2_Assembly.step'
        Join-Path $repo 'test/large/Scania-Engine-V8-XT-Turbo.step'
    )
    $sources = @(
        Join-Path $project 'GeneratedScanner.x'
        Join-Path $project 'Main.hs'
        Join-Path $project 'generated-probe.cabal'
        Join-Path $repo 'src/Stepladder/Internal/Scanner.hs'
        Join-Path $repo 'src/Stepladder/Internal/Arena.hs'
        $PSCommandPath
    )
    $hashes = @($sources + $inputs + @($binary) | Get-FileHash -Algorithm SHA256)
    @{
        hashes = $hashes
        trials = $Trials
        timing = 'Monotonic scanner-only; read and correctness comparison excluded; full tape constructed'
        cache = 'Uncontrolled; hashes and equality check warm source files'
    } | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $run 'manifest.json')
    $fixtures = @(Get-ChildItem (Join-Path $repo 'test/corpus') -File | ForEach-Object FullName)
    & $binary check @fixtures @inputs 2>&1 | Tee-Object (Join-Path $run 'agreement.log')
    if ($LASTEXITCODE -ne 0) { throw 'Scanner differential check failed' }
    foreach ($path in $inputs) {
        $name = [IO.Path]::GetFileNameWithoutExtension($path)
        for ($trial = 1; $trial -le $Trials; $trial++) {
            # Alternate order to reduce systematic order bias; never overlap trials.
            $backends = if ($trial % 2) { @('native','alex') } else { @('alex','native') }
            foreach ($backend in $backends) {
                & $binary $backend $path +RTS -s -RTS 2>&1 |
                    Tee-Object (Join-Path $run "$name-$backend-$trial.log")
                if ($LASTEXITCODE -ne 0) { throw "Failed $backend trial $trial" }
            }
        }
    }
    foreach ($before in $hashes) {
        if ((Get-FileHash -LiteralPath $before.Path -Algorithm SHA256).Hash -ne $before.Hash) {
            throw "Changed during measurement: $($before.Path)"
        }
    }
    Write-Output "Verified results: $run"
} finally { Pop-Location }
