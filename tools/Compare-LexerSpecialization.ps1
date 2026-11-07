# Author: Carter Schonwald
# Hold the event-to-Core pipeline fixed; cross predicate specialization with cursor boxing.
[CmdletBinding()]
param([ValidateRange(1,20)][int]$Trials = 3,
      [ValidateRange(0,2147483647)][int]$AfterProcessId = 0)
$ErrorActionPreference = 'Stop'
if ($AfterProcessId) {
    $previous = Get-Process -Id $AfterProcessId -ErrorAction Stop
    Write-Host "Waiting for existing comparison process $AfterProcessId before building or measuring."
    Wait-Process -InputObject $previous
}
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
Push-Location $repo
try {
    $variants = @(
        @{ Name='generic-boxed'; Build='dist-newstyle'; Flags=@('-f-specialize-byte-scans','-f-unbox-byte-cursor') },
        @{ Name='specialized-boxed'; Build='dist-specialized'; Flags=@('-fspecialize-byte-scans','-f-unbox-byte-cursor') },
        @{ Name='generic-unboxed'; Build='dist-unboxed-cursor'; Flags=@('-f-specialize-byte-scans','-funbox-byte-cursor') },
        @{ Name='specialized-unboxed'; Build='dist-specialized-unboxed'; Flags=@('-fspecialize-byte-scans','-funbox-byte-cursor') }
    )
    foreach ($variant in $variants) {
        $options = @('--offline','-O2',"--builddir=$($variant.Build)") + $variant.Flags
        & cabal test internal-laws core-laws @options --test-options=--differential-only
        if ($LASTEXITCODE) { throw "Semantic checks failed: $($variant.Name)" }
        & cabal build stepladder-core-measure @options
        if ($LASTEXITCODE) { throw "Build failed: $($variant.Name)" }
        $variant.Binary = (& cabal list-bin stepladder-core-measure @options).Trim()
        if ($LASTEXITCODE) { throw "Binary lookup failed: $($variant.Name)" }
    }
    $run = Join-Path $repo ('dist-reader-comparison/predicates-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
    $null = New-Item -ItemType Directory -Path $run
    $inputs = @('Voron_2.4r2_Assembly.step','Scania-Engine-V8-XT-Turbo.step')
    $paths = @($variants | ForEach-Object { $_.Binary }) + @($inputs | ForEach-Object { Join-Path $repo "test/large/$_" })
    $hashes = @($paths | Get-FileHash -Algorithm SHA256)
    @{
        Variants=$variants; Trials=$Trials; Hashes=$hashes; Head=(& git rev-parse HEAD)
        Strategy='Input chunks -> incremental lexical spans -> structural/path events -> construction stack and occurrence tables -> fully forced generic STEP Core'
        Scope='Read, parse, build and force; retention GC excluded from timing; allocation includes small harness overhead'
        Cache='Warm/uncontrolled; equality checks precede trials; variant order alternates'
    } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $run 'manifest.json')
    & tar -cf (Join-Path $run 'sources.tar') src bench-core stepladder.cabal cabal.project tools/Compare-LexerSpecialization.ps1
    if ($LASTEXITCODE) { throw 'Source snapshot failed' }
    foreach ($inputName in $inputs) {
        $inputPath = Join-Path $repo "test/large/$inputName"
        foreach ($variant in $variants) {
            & $variant.Binary check $inputPath +RTS -T -s 2>&1 |
                Tee-Object -FilePath (Join-Path $run "$inputName-$($variant.Name)-check.log")
            if ($LASTEXITCODE) { throw "Model agreement failed: $inputName $($variant.Name)" }
        }
        foreach ($trial in 1..$Trials) {
            $order = @($variants)
            if ($trial % 2 -eq 0) { [array]::Reverse($order) }
            foreach ($variant in $order) {
                Write-Host "Trial $trial/$Trials $inputName $($variant.Name): chunks -> lexical spans -> events -> full Core"
                & $variant.Binary stream $inputPath +RTS -T -s 2>&1 |
                    Tee-Object -FilePath (Join-Path $run "$inputName-$($variant.Name)-$trial.log")
                if ($LASTEXITCODE) { throw "Load failed: $inputName $($variant.Name)" }
            }
        }
    }
    foreach ($before in $hashes) {
        if ((Get-FileHash -LiteralPath $before.Path -Algorithm SHA256).Hash -ne $before.Hash) { throw "Changed binary/input: $($before.Path)" }
    }
    Write-Host "Completed byte-predicate comparison: $run"
} finally { Pop-Location }
