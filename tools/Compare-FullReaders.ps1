# Author: Carter Schonwald
# Same complete Core and shared scalar decoder; separate processes.
[CmdletBinding()]
param([ValidateRange(1,20)][int]$Trials = 3)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
Push-Location $repo
try {
    $binary = (& cabal list-bin stepladder-core-measure -O2).Trim()
    if ($LASTEXITCODE) { throw 'Executable lookup failed' }
    $run = Join-Path $repo ('dist-reader-comparison/full-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
    $null = New-Item -ItemType Directory -Path $run
    $inputs = @('Voron_2.4r2_Assembly.step', 'Scania-Engine-V8-XT-Turbo.step')
    $hashes = @(@($binary) + @($inputs | ForEach-Object { Join-Path $repo "test/large/$_" }) | Get-FileHash -Algorithm SHA256)
    @{
        Head = (& git rev-parse HEAD); Dirty = @(& git status --short)
        Hashes = $hashes; Trials = $Trials
        Build = 'Native Windows GHC 9.14.1 -O2, non-profiled'
        Scope = 'Read + full Core construction + NFData force. Retained heap after major GC. Equality checked separately before timing trials.'
        Cache = 'Warm/uncontrolled: hashing and full equality check precede timing. Order alternates.'
    } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $run 'manifest.json')
    & git diff --binary | Set-Content -LiteralPath (Join-Path $run 'tracked-changes.patch')
    foreach ($inputName in $inputs) {
        $path = Join-Path $repo "test/large/$inputName"
        Write-Host "Checking complete model agreement: $inputName"
        & $binary check $path +RTS -T -s 2>&1 | Tee-Object -FilePath (Join-Path $run "$inputName-check.log")
        if ($LASTEXITCODE) { throw "Equivalence failed: $inputName" }
        foreach ($trial in 1..$Trials) {
            $backends = if ($trial % 2) { @('direct','stream') } else { @('stream','direct') }
            foreach ($backend in $backends) {
                Write-Host "Trial $trial/$Trials $inputName $backend"
                & $binary $backend $path +RTS -T -s 2>&1 |
                    Tee-Object -FilePath (Join-Path $run "$inputName-$backend-$trial.log")
                if ($LASTEXITCODE) { throw "Failed: $inputName $backend" }
            }
        }
    }
    foreach ($before in $hashes) {
        if ((Get-FileHash -LiteralPath $before.Path -Algorithm SHA256).Hash -ne $before.Hash) { throw "Input/binary changed: $($before.Path)" }
    }
    Write-Host "Completed full-reader comparison: $run"
} finally { Pop-Location }
