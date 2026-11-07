# Author: Carter Schonwald
# Compare optimized binaries without rebuilding them during measurements.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Baseline,
    [Parameter(Mandatory)][string]$Candidate,
    [ValidateSet('direct','stream')][string]$Backend = 'stream',
    [string]$InputName = 'Voron_2.4r2_Assembly.step',
    [ValidateRange(1,20)][int]$Trials = 3,
    [string[]]$RtsArguments = @()
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$inputFile = (Resolve-Path -LiteralPath (Join-Path $repo "test/large/$InputName")).ProviderPath
$binaries = @(
    [pscustomobject]@{Name='baseline'; Path=(Resolve-Path -LiteralPath $Baseline).ProviderPath},
    [pscustomobject]@{Name='candidate'; Path=(Resolve-Path -LiteralPath $Candidate).ProviderPath}
)
$run = Join-Path $repo ('dist-reader-comparison/builds-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
$null = New-Item -ItemType Directory -Path $run
$hashes = @($binaries.Path + @($inputFile) | Get-FileHash -Algorithm SHA256)
@{
    Binaries=$binaries; Hashes=$hashes; Trials=$Trials
    RtsArguments=@('-T','-s') + $RtsArguments
    Strategy=if ($Backend -eq 'stream') { '64 KiB file reads -> lexical spans -> structural events -> forced generic Core' }
             else { 'Whole-file bytes -> token tape -> direct forced generic Core' }
    Cache='Warm/uncontrolled; hashing precedes measurement'
    Order='Sequential processes; baseline/candidate on odd trials, reversed on even trials'
    Scope='Load time excludes final retention GC. Allocation includes small harness overhead. Correctness checks are separate.'
} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $run 'manifest.json')
$rows = [Collections.Generic.List[object]]::new()
$culture = [Globalization.CultureInfo]::InvariantCulture
function Number([string]$Content, [string]$Pattern) {
    $found = [regex]::Match($Content, $Pattern)
    if (-not $found.Success) { throw "Missing measurement: $Pattern" }
    return [double]::Parse($found.Groups[1].Value, $culture)
}
foreach ($trial in 1..$Trials) {
    $order = @($binaries)
    if ($trial % 2 -eq 0) { [array]::Reverse($order) }
    foreach ($binary in $order) {
        $lines = @(& $binary.Path $Backend $inputFile +RTS -T -s @RtsArguments 2>&1)
        $exitCode = $LASTEXITCODE
        $log = Join-Path $run "$($binary.Name)-$trial.log"
        $lines | Set-Content -LiteralPath $log
        if ($exitCode -ne 0) { throw "Reader failed: $log" }
        $content = $lines -join "`n"
        $row = [pscustomobject]@{
            Build=$binary.Name; Trial=$trial
            Seconds=Number $content 'read \+ interpret \+ share \+ force: ([0-9.]+) seconds'
            AllocatedBytes=Number $content 'cumulative allocation during load: ([0-9]+)'
            RetainedBytes=Number $content 'live heap delta: ([0-9]+)'
        }
        $rows.Add($row)
        $rows | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'measurements.json')
        Write-Host "$($binary.Name) trial=$trial seconds=$($row.Seconds) allocated=$($row.AllocatedBytes)"
    }
}
foreach ($before in $hashes) {
    if ((Get-FileHash -LiteralPath $before.Path -Algorithm SHA256).Hash -ne $before.Hash) { throw "Changed: $($before.Path)" }
}
Write-Host "Completed: $run"
