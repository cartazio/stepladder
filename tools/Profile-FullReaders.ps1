# Author: Carter Schonwald
[CmdletBinding()]
param([ValidateSet('ticky','cost','heap','retainer')][string]$Kind = 'ticky',
      [string]$InputName = 'Voron_2.4r2_Assembly.step',
      [ValidateSet('direct','stream')][string[]]$Backends = @('direct','stream'),
      [switch]$SpecializeByteScans = $true,
      [switch]$UnboxByteCursor = $true,
      [switch]$SeparateConstructionFields)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
Push-Location $repo
try {
    $build = if ($Kind -eq 'ticky') { 'dist-ticky-full' } else { 'dist-profile-full' }
    if ($SpecializeByteScans) { $build += '-specialized' }
    if ($UnboxByteCursor) { $build += '-unboxed' }
    if ($SeparateConstructionFields) { $build += '-cells' }
    [string[]]$options = if ($Kind -eq 'ticky') {
        @('--ghc-options=-ticky -ticky-allocd -ticky-dyn-thunk -ddump-stg-final -ddump-to-file')
    } else { @('--enable-profiling','--profiling-detail=late') }
    $options += if ($SpecializeByteScans) { '-fspecialize-byte-scans' } else { '-f-specialize-byte-scans' }
    $options += if ($UnboxByteCursor) { '-funbox-byte-cursor' } else { '-f-unbox-byte-cursor' }
    $options += if ($SeparateConstructionFields) { '-fseparate-construction-fields' } else { '-f-separate-construction-fields' }
    & cabal build stepladder-core-measure --offline -O2 "--builddir=$build" @options
    if ($LASTEXITCODE) { throw 'Profile build failed' }
    $binary = (& cabal list-bin stepladder-core-measure --offline -O2 "--builddir=$build" @options).Trim()
    if ($LASTEXITCODE) { throw 'Profile executable lookup failed' }
    $inputPath = (Resolve-Path -LiteralPath (Join-Path $repo "test/large/$InputName")).ProviderPath
    $run = Join-Path $repo "$build/$Kind-$([DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))"
    $null = New-Item -ItemType Directory -Path $run
    $sources = @(Get-ChildItem src,bench-core -Recurse -Filter '*.hs') + @(Get-Item stepladder.cabal,tools/Profile-FullReaders.ps1)
    $hashes = @($sources.FullName + @($inputPath,$binary) | Get-FileHash -Algorithm SHA256)
    @{ Kind=$Kind; Input=$inputPath; Hashes=$hashes; Options=$options; Head=(& git rev-parse HEAD) } |
        ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $run 'manifest.json')
    # Preserve exact source contents, including untracked experiment modules.
    & tar -cf (Join-Path $run 'sources.tar') src bench-core stepladder.cabal tools/Profile-FullReaders.ps1
    if ($LASTEXITCODE) { throw 'Source snapshot failed' }
    # Build directories are reused. Preserve compiler witnesses before another
    # build overwrites the names referenced by this run's allocation counters.
    $dumpRoot = Join-Path $repo "$build/build"
    $dumps = @(Get-ChildItem -LiteralPath $dumpRoot -Recurse -File -Filter '*.dump-*')
    if ($dumps.Count -gt 0) {
        $dumpPaths = @($dumps | ForEach-Object { [IO.Path]::GetRelativePath($repo, $_.FullName) })
        & tar -czf (Join-Path $run 'compiler-dumps.tar.gz') @dumpPaths
        if ($LASTEXITCODE) { throw 'Compiler dump snapshot failed' }
        $dumps.FullName | Get-FileHash -Algorithm SHA256 | ConvertTo-Json |
            Set-Content -LiteralPath (Join-Path $run 'compiler-dump-hashes.json')
    }
    Push-Location $run
    try {
        foreach ($backend in $Backends) {
            $rts = switch ($Kind) {
                'ticky' { @('-T','-s',"-r$backend.ticky") }
                'cost' { @('-T','-s','-p',"-po$backend") }
                'heap' { @('-T','-s','-hT','-i0.02',"-po$backend") }
                'retainer' { @('-T','-s','-hr','-i0.05','-L100',"-po$backend") }
            }
            Write-Host "Profiling $backend with ${Kind}: $inputPath"
            & $binary $backend $inputPath +RTS @rts 2>&1 | Tee-Object -FilePath "$backend.log"
            if ($LASTEXITCODE) { throw "Profile failed: $backend" }
        }
    } finally { Pop-Location }
    foreach ($before in $hashes) {
        if ((Get-FileHash -LiteralPath $before.Path -Algorithm SHA256).Hash -ne $before.Hash) { throw "Changed during profiling: $($before.Path)" }
    }
    Write-Host "Profiles: $run"
} finally { Pop-Location }
