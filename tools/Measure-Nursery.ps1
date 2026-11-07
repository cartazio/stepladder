# Author: Carter Schonwald
# Full typed loads; vary nursery and large-object limits independently.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [ValidateRange(1,10)][int]$Trials = 2,
    [switch]$LargeNurseryOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$binary = (Resolve-Path -LiteralPath $Executable).ProviderPath
$source = (Resolve-Path -LiteralPath $InputFile).ProviderPath
$destination = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $destination) { throw 'Use a new output directory' }
$null = [IO.Directory]::CreateDirectory($destination)
$settings = @(
    @{ A=4; AL=4 }, @{ A=16; AL=4 }, @{ A=64; AL=4 },
    @{ A=128; AL=4 }, @{ A=4; AL=128 }, @{ A=128; AL=128 }
)
if ($LargeNurseryOnly) {
    $settings = @(@{ A=1024; AL=4 }, @{ A=1024; AL=1024 })
}
$rows = [Collections.Generic.List[object]]::new()
$expectedEntities = $null
for ($trial = 1; $trial -le $Trials; $trial++) {
    $order = @($settings)
    if ($trial % 2 -eq 0) { [Array]::Reverse($order) }
    foreach ($setting in $order) {
        $arguments = @('--load-only', $source, '+RTS', '-T', '-s',
            "-A$($setting.A)m", "-AL$($setting.AL)m")
        $lines = @(& $binary @arguments 2>&1)
        $exitCode = $LASTEXITCODE
        $log = Join-Path $destination "$trial-A$($setting.A)-AL$($setting.AL).log"
        $lines | Set-Content -LiteralPath $log
        if ($exitCode -ne 0) { throw "Load failed: $log" }
        $fields = @{}
        foreach ($line in $lines) {
            if ($line -match '^([^=]+)=(.*)$') { $fields[$Matches[1]] = $Matches[2] }
        }
        if (-not $fields.ContainsKey('entities') -or -not $fields.ContainsKey('load_seconds')) {
            throw "Incomplete load report: $log"
        }
        if ($null -eq $expectedEntities) { $expectedEntities = $fields['entities'] }
        if ($fields['entities'] -ne $expectedEntities) { throw 'Entity count changed' }
        $rows.Add([pscustomobject]@{ Trial=$trial; NurseryMiB=$setting.A;
            LargeObjectLimitMiB=$setting.AL; Fields=$fields; Log=[IO.Path]::GetFileName($log) })
        Write-Output "trial=$trial A=$($setting.A) AL=$($setting.AL) load=$($fields['load_seconds']) gc_ns=$($fields['load_gc_elapsed_ns'])"
    }
}
[pscustomobject]@{
    Executable=$binary; ExecutableSHA256=(Get-FileHash -LiteralPath $binary).Hash
    Input=$source; InputSHA256=(Get-FileHash -LiteralPath $source).Hash
    Scope='Full file IO and typed model construction only; no save or verification reload. The reader binary is separately round-trip tested.'
    Order='Forward configurations on odd trials, reverse on even trials. Warm input; no separate warmup.'
    Runs=$rows
} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $destination 'results.json')
