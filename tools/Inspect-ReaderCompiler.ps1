# Author: Carter Schonwald
# Capture the complete optimized reader compositions, without profiling instrumentation.
[CmdletBinding()]
param([int]$AfterProcessId = 0,
      [ValidateSet('generic-boxed','specialized-boxed','generic-unboxed','specialized-unboxed')]
      [string[]]$VariantName = @('generic-boxed','specialized-boxed','generic-unboxed','specialized-unboxed'))
$ErrorActionPreference = 'Stop'
if ($AfterProcessId) {
    $previous = Get-Process -Id $AfterProcessId -ErrorAction SilentlyContinue
    if ($previous) { Wait-Process -InputObject $previous }
}
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
Push-Location $repo
try {
    $run = Join-Path $repo ('dist-reader-comparison/compiler-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
    $null = New-Item -ItemType Directory -Path $run
    $inputs = @(Get-ChildItem src,bench-core -Recurse -File -Filter '*.hs') +
        @(Get-Item stepladder.cabal,cabal.project)
    $before = @($inputs | Get-FileHash -Algorithm SHA256)
    & tar -cf (Join-Path $run 'sources.tar') src bench-core stepladder.cabal cabal.project tools/Inspect-ReaderCompiler.ps1
    if ($LASTEXITCODE) { throw 'Source snapshot failed' }
    $variants = @(
        @{ Name='generic-boxed'; Flags=@('-f-specialize-byte-scans','-f-unbox-byte-cursor') },
        @{ Name='specialized-boxed'; Flags=@('-fspecialize-byte-scans','-f-unbox-byte-cursor') },
        @{ Name='generic-unboxed'; Flags=@('-f-specialize-byte-scans','-funbox-byte-cursor') },
        @{ Name='specialized-unboxed'; Flags=@('-fspecialize-byte-scans','-funbox-byte-cursor') }
    )
    $variants = @($variants | Where-Object { $_.Name -in $VariantName })
    # Keep ghc-pkg's temporary package database paths below legacy Windows limits.
    $buildStamp = [DateTime]::UtcNow.ToString('yyMMddHHmmss')
    for ($index = 0; $index -lt $variants.Count; $index++) {
        $variants[$index].Build = Join-Path $repo "dist-cc-$buildStamp-$index"
    }
    $dumpFlags = '-ddump-simpl -ddump-stg-final -ddump-cmm -ddump-asm -ddump-to-file'
    @{
        Head=(& git rev-parse HEAD); Compiler=(& ghc --numeric-version)
        Variants=$variants; Sources=$before; Optimization='-O2'; Profiling=$false
        DumpFlags=$dumpFlags
        Compositions=@('Whole-file token tape -> direct shared Core in STE with CPS builder',
                       '64 KiB chunks -> lexical spans -> structural events -> shared Core in STE with CPS builder; STE runner per chunk')
    } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $run 'manifest.json')
    Write-Host "Compiler artifacts: $run"
    foreach ($variant in $variants) {
        $build = $variant.Build
        $options = @('--offline','-O2',"--builddir=$build","--ghc-options=$dumpFlags") + $variant.Flags
        & cabal build stepladder-core-measure @options 2>&1 |
            Tee-Object -FilePath (Join-Path $run "$($variant.Name).log")
        if ($LASTEXITCODE) { throw "Compiler capture failed: $($variant.Name)" }
        $dumps = @(Get-ChildItem -LiteralPath $build -Recurse -File -Filter '*.dump-*')
        foreach ($module in @('Reader/Stream','Internal/Interpret','Internal/Core','Internal/Incremental','Internal/DocumentStream','Internal/Structure')) {
            foreach ($stage in @('simpl','stg-final','cmm','asm')) {
                $suffix = ($module -replace '/', [IO.Path]::DirectorySeparatorChar) + ".dump-$stage"
                if (!($dumps | Where-Object { $_.FullName.EndsWith($suffix) })) {
                    throw "Missing compiler output: $($variant.Name) $module $stage"
                }
            }
        }
        $binary = (& cabal list-bin stepladder-core-measure @options).Trim()
        if ($LASTEXITCODE) { throw 'Binary lookup failed' }
        @($dumps | Get-FileHash -Algorithm SHA256) + @(Get-FileHash -LiteralPath $binary -Algorithm SHA256) |
            ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $run "$($variant.Name)-hashes.json")
        Write-Host "Captured $($variant.Name)"
    }
    foreach ($source in $before) {
        if ((Get-FileHash -LiteralPath $source.Path -Algorithm SHA256).Hash -ne $source.Hash) {
            throw "Source changed during capture: $($source.Path)"
        }
    }
    Write-Host "Completed compiler capture: $run"
} finally { Pop-Location }
