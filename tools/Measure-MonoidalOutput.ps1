# Author: Carter Schonwald
[CmdletBinding()]
param([ValidateRange(1,10)][int]$Trials = 3)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$project = Join-Path $repo 'experiments/monoidal-output'
Push-Location $project
try {
    $binary = (& cabal list-bin monoidal-output).Trim()
    if ($LASTEXITCODE) { throw 'Binary lookup failed' }
    & $binary check
    if ($LASTEXITCODE) { throw 'Evaluation-mode equivalence failed' }
    $run = Join-Path $repo ('dist-parser-evaluation/monoid-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
    $null = New-Item -ItemType Directory -Path $run
    $inputPath = Join-Path $repo 'test/large/Voron_2.4r2_Assembly.step'
    $hashes = @(@($binary,$inputPath,'Main.hs','monoidal-output.cabal','cabal.project') | Get-FileHash -Algorithm SHA256)
    @{ Hashes=$hashes; Trials=$Trials; Scope='Byte recognition/count/checksum on real file prefixes. NOT a STEP reader or full CAD build.' } |
        ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $run 'manifest.json')
    Copy-Item Main.hs,monoidal-output.cabal,cabal.project -Destination $run
    foreach ($limit in @(1048576,4194304)) {
        $expected = $null
        foreach ($trial in 1..$Trials) {
            $modes = @('strict-whnf','lazy-whnf','lazy-nf','strict-nf','lazy-deferred','strict-deferred')
            if ($trial % 2 -eq 0) { [array]::Reverse($modes) }
            foreach ($mode in $modes) {
                $storage,$consumption = $mode.Split('-')
                $lines = @(& $binary $storage $consumption $inputPath $limit +RTS -T -s 2>&1)
                if ($LASTEXITCODE) { throw "Failed: $mode at $limit bytes" }
                $lines | Set-Content -LiteralPath (Join-Path $run "$limit-$mode-$trial.log")
                $summary = ($lines | Where-Object { "$_" -match 'Summary (\d+) (\d+)' }) -join ''
                if ($summary -notmatch 'Summary (\d+) (\d+)') { throw 'Missing count/checksum' }
                $value = "$($Matches[1]):$($Matches[2])"
                if ($null -eq $expected) { $expected = $value }
                if ($value -ne $expected) { throw 'Real input checksum disagreement' }
                Write-Host "$limit $mode trial $trial"
                $lines | Where-Object { "$_" -match '^seconds=|maximum residency|Summary' } | Write-Host
            }
        }
    }
    Write-Host "Monoidal evaluation results: $run"
} finally { Pop-Location }
