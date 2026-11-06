# Author: Carter Schonwald
[CmdletBinding()]
param(
    [ValidateSet('occt','steputils')][string[]]$Backends = @('occt','steputils'),
    [ValidateRange(1,20)][int]$Trials = 3
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$python = Join-Path $repo 'dist-public-readers/venv/Scripts/python.exe'
$probe = Join-Path $repo 'experiments/public-readers/measure.py'
$run = Join-Path $repo ('dist-public-readers/run-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
New-Item -ItemType Directory -Path $run | Out-Null
$inputs = @(
    Join-Path $repo 'test/large/Voron_2.4r2_Assembly.step'
    Join-Path $repo 'test/large/Scania-Engine-V8-XT-Turbo.step'
)
$hashes = @($inputs + @($probe, $PSCommandPath) | Get-FileHash -Algorithm SHA256)
$hashes | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $run 'hashes.json')
Copy-Item -LiteralPath $probe, $PSCommandPath -Destination $run
& uv pip freeze --python $python | Set-Content (Join-Path $run 'packages.txt')
if ($LASTEXITCODE -ne 0) { throw 'Package enumeration failed' }
foreach ($inputPath in $inputs) {
    foreach ($backend in $Backends) {
        for ($trial = 1; $trial -le $Trials; $trial++) {
            $name = [IO.Path]::GetFileNameWithoutExtension($inputPath)
            & $python $probe $backend $inputPath 2>&1 |
                Tee-Object (Join-Path $run "$backend-$name-$trial.log")
            $status = $LASTEXITCODE
            Write-Output "$backend $name trial $trial exit: $status"
            if ($status -ne 0) { break }
        }
    }
}
foreach ($before in $hashes) {
    if ((Get-FileHash -LiteralPath $before.Path -Algorithm SHA256).Hash -ne $before.Hash) {
        throw "Changed during comparison: $($before.Path)"
    }
}
Write-Output "Results: $run"
