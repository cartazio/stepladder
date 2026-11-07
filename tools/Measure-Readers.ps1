# Author: Carter Schonwald
# Sequential comparison of existing readers. Each strategy retains different
# output; the Core and direct-point routes additionally produce identical points.
[CmdletBinding()]
param([ValidateRange(1,20)][int]$Trials = 3)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$lexer = Join-Path $repo 'dist-newstyle/build/x86_64-windows/ghc-9.14.1/stepladder-0.1.0.0/x/stepladder-lexer-measure/opt/build/stepladder-lexer-measure/stepladder-lexer-measure.exe'
$points = Join-Path $repo 'experiments/point-storage/dist-newstyle/build/x86_64-windows/ghc-9.14.1/point-storage-0.1.0.0/x/step-point-storage/opt/build/step-point-storage/step-point-storage.exe'
$inputs = @('Voron_2.4r2_Assembly.step', 'Scania-Engine-V8-XT-Turbo.step')
$stamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ')
$output = Join-Path $repo "dist-reader-comparison/$stamp"
$null = New-Item -ItemType Directory -Path $output
$binaries = @($lexer, $points) | ForEach-Object {
    [pscustomobject]@{ Path = (Resolve-Path -LiteralPath $_).ProviderPath; SHA256 = (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash }
}
$inputFiles = @($inputs | ForEach-Object {
    $path = (Resolve-Path -LiteralPath (Join-Path $repo "test/large/$_")).ProviderPath
    [pscustomobject]@{ Name = $_; Path = $path; Bytes = (Get-Item -LiteralPath $path).Length; SHA256 = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
})
$manifest = [pscustomobject]@{
    Trials = $Trials; Inputs = $inputFiles; Binaries = $binaries
    Order = 'trial, file, strategy; sequential fresh processes; fixed order'
    Cache = 'OS cache uncontrolled; complete input hashing precedes runs; not cold-cache measurements'
    Compiler = 'GHC 9.14.1 -O2; native Windows; no profiling instrumentation'
    Scope = 'Reported phase time/allocation includes reads. Core-point verification is outside phase measurements. Whole-process RTS residency includes verification; do not treat it as per-phase peak.'
    Head = (& git -C $repo rev-parse HEAD)
    Dirty = @(& git -C $repo status --short)
}
$manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $output 'manifest.json')
$rows = [Collections.Generic.List[object]]::new()
$culture = [Globalization.CultureInfo]::InvariantCulture
foreach ($trial in 1..$Trials) {
    foreach ($inputFile in $inputFiles) {
        foreach ($strategy in @('drain','stream','document','tape','points-stream','points-core')) {
            Write-Host "Trial $trial/$Trials $($inputFile.Name) $strategy"
            if ($strategy -eq 'points-stream') {
                $binary = $points
                $arguments = @('--stream-only', $inputFile.Path, '+RTS', '-T', '-s')
            } elseif ($strategy -eq 'points-core') {
                $binary = $points
                $arguments = @($inputFile.Path, '+RTS', '-T', '-s')
            } else {
                $binary = $lexer
                $arguments = @($strategy, $inputFile.Path, '65536', '+RTS', '-T', '-s')
            }
            $lines = @(& $binary @arguments 2>&1)
            $exitCode = $LASTEXITCODE
            $log = Join-Path $output "$($inputFile.Name)-$strategy-$trial.log"
            $lines | Set-Content -LiteralPath $log
            if ($exitCode -ne 0) { throw "Reader failed with exit $exitCode; see $log" }
            $text = $lines -join "`n"
            $matchesFound = [regex]::Matches($text, '(?m)^(.*?): ([0-9.]+) seconds; ([0-9]+) allocated bytes; (-?[0-9]+) additional live bytes')
            if ($matchesFound.Count -gt 0) {
                foreach ($match in $matchesFound) {
                    $rows.Add([pscustomobject]@{
                        Input = $inputFile.Name; Trial = $trial; Strategy = $strategy
                        Phase = $match.Groups[1].Value
                        Seconds = [double]::Parse($match.Groups[2].Value, $culture)
                        AllocatedBytes = [long]$match.Groups[3].Value
                        RetainedDelta = [long]$match.Groups[4].Value
                    })
                }
            } elseif ($text -match 'seconds=([0-9.]+) allocated_bytes=([0-9]+) max_live_bytes=([0-9]+)') {
                $rows.Add([pscustomobject]@{
                    Input = $inputFile.Name; Trial = $trial; Strategy = $strategy; Phase = $strategy
                    Seconds = [double]::Parse($Matches[1], $culture)
                    AllocatedBytes = [long]$Matches[2]; SampledMaxLive = [long]$Matches[3]
                })
            } else { throw "No phase measurement in $log" }
            $rows | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $output 'measurements.json')
            $lines | Where-Object { "$_" -match '^seconds=|seconds;|agrees|agree' } | Write-Host
        }
    }
}
foreach ($binary in $binaries) {
    if ((Get-FileHash -LiteralPath $binary.Path -Algorithm SHA256).Hash -ne $binary.SHA256) {
        throw "Binary changed during comparison: $($binary.Path)"
    }
}
Write-Host "Comparison artifacts: $output"
