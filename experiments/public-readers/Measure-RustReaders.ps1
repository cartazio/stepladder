# Author: Carter Schonwald
[CmdletBinding()]
param([ValidateRange(1,20)][int]$Trials = 3,
      [string[]]$Backends = @('step-io','foxtrot'),
      [string]$TargetDirectory = 'rust-semantic-target')
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).ProviderPath
$binary = Join-Path $repo "dist-public-readers/$TargetDirectory/release/step-reader-probe.exe"
$run = Join-Path $repo ('dist-public-readers/rust-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
$null = New-Item -ItemType Directory -Path $run
$inputs = @('Voron_2.4r2_Assembly.step', 'Scania-Engine-V8-XT-Turbo.step')
$paths = @($binary) + @($inputs | ForEach-Object { Join-Path $repo "test/large/$_" })
$hashes = @($paths | Get-FileHash -Algorithm SHA256)
@{ Hashes=$hashes; Trials=$Trials; Backends=$Backends; Compiler=(& rustc +1.99.0 --version)
   Scope='File read plus eager construction; excludes entity census and destruction. step-io: typed arenas with reference resolution. Foxtrot: preprocessing plus borrowed AP214 entities, sequential. Others: owned generic graph. No tessellation. Not a semantic equivalence test.'
   Cache='Warm/uncontrolled: input hashing precedes runs'
   Validation='step-p21 residual checked; openbim strict; stepperoni stock parser does not enforce final EOF'
} | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $run 'manifest.json')
Copy-Item (Join-Path $PSScriptRoot 'rust/Cargo.lock') $run
Copy-Item (Join-Path $PSScriptRoot 'rust/Cargo.toml') $run
Copy-Item (Join-Path $PSScriptRoot 'rust/src/main.rs') $run
foreach ($inputName in $inputs) {
    foreach ($trial in 1..$Trials) {
        foreach ($backend in $Backends) {
            $log = Join-Path $run "$inputName-$backend-$trial.log"
            & $binary $backend (Join-Path $repo "test/large/$inputName") > $log 2>&1
            $code = $LASTEXITCODE
            Write-Host "$inputName $backend trial=$trial exit=$code"
            Get-Content $log -TotalCount 3
        }
    }
}
foreach ($before in $hashes) {
    if ((Get-FileHash -LiteralPath $before.Path -Algorithm SHA256).Hash -ne $before.Hash) { throw "Changed: $($before.Path)" }
}
Write-Host "Completed: $run"
