# Author: Carter Schonwald
[CmdletBinding()]
param([ValidateRange(1,10)][int]$Trials = 3)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
Push-Location (Join-Path $repo 'experiments/parsers')
try {
    & cabal build --offline -O2
    if ($LASTEXITCODE) { throw 'Parser build failed' }
    $binary = (& cabal list-bin parser-comparison -O2).Trim()
    if ($LASTEXITCODE) { throw 'Binary lookup failed' }
    $run = Join-Path $repo ('dist-reader-comparison/backends-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
    $null = New-Item -ItemType Directory -Path $run
    $fixtures = @(Get-ChildItem -LiteralPath (Join-Path $repo 'test/corpus') -File | ForEach-Object FullName)
    & $binary check @fixtures 2>&1 | Tee-Object -FilePath (Join-Path $run 'small-agreement.log')
    if ($LASTEXITCODE) { throw 'Small grammar/roundtrip checks failed' }
    $inputs = @('Voron_2.4r2_Assembly.step','Scania-Engine-V8-XT-Turbo.step')
    $hashes = @(@($binary) + @($inputs | ForEach-Object { Join-Path $repo "test/large/$_" }) | Get-FileHash -Algorithm SHA256)
    @{ Hashes=$hashes; Trials=$Trials; Build='Native GHC 9.14.1 -O2';
       Contract='Complete forced shared Core, including read. Same final representation; AST routes include AST construction and sharing.';
       Cache='Warm/uncontrolled. Validation and hashing precede timing. Alternating backend order.' } |
        ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $run 'manifest.json')
    & tar -C $repo -cf (Join-Path $run 'sources.tar') src experiments/parsers/Main.hs experiments/parsers/Mega.hs experiments/parsers/Atto.hs experiments/parsers/parser-comparison.cabal experiments/parsers/cabal.project stepladder.cabal tools/Compare-ParserBackends.ps1
    if ($LASTEXITCODE) { throw 'Source snapshot failed' }
    foreach ($inputName in $inputs) {
        $inputPath = Join-Path $repo "test/large/$inputName"
        foreach ($backend in @('stream','bytes','atto','mega','parsec')) {
            Write-Host "Checking full model: $backend $inputName"
            & $binary check-backend $backend $inputPath +RTS -T -s 2>&1 |
                Tee-Object -FilePath (Join-Path $run "$inputName-$backend-check.log")
            if ($LASTEXITCODE) { throw "Full model mismatch: $backend $inputName" }
        }
        foreach ($trial in 1..$Trials) {
            $backends = @('core','stream','bytes','atto','mega','parsec')
            if ($trial % 2 -eq 0) { [array]::Reverse($backends) }
            foreach ($backend in $backends) {
                Write-Host "Trial $trial/$Trials $backend $inputName"
                & $binary $backend $inputPath +RTS -T -s 2>&1 |
                    Tee-Object -FilePath (Join-Path $run "$inputName-$backend-$trial.log")
                if ($LASTEXITCODE) { throw "Load failed: $backend $inputName" }
            }
        }
    }
    foreach ($before in $hashes) {
        if ((Get-FileHash -LiteralPath $before.Path -Algorithm SHA256).Hash -ne $before.Hash) { throw "Changed binary/input: $($before.Path)" }
    }
    Write-Host "Full parser comparison: $run"
} finally { Pop-Location }
