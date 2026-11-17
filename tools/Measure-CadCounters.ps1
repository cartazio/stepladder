# Author: Carter Schonwald
# Hardware counts on one pinned logical CPU. Counts include other work on that
# CPU; this is a counter diagnostic, not per-process sampled attribution.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [string]$Metrics = 'ipc',
    [string[]]$RtsArguments = @(),
    [int]$DurationSeconds = 15
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$binary = (Resolve-Path -LiteralPath $Executable).ProviderPath
$inputPath = (Resolve-Path -LiteralPath $InputFile).ProviderPath
$destination = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $destination) { throw 'Use a fresh output directory' }
$null = [IO.Directory]::CreateDirectory($destination)
$hostProcess = [Diagnostics.Process]::GetCurrentProcess()
$originalAffinity = $hostProcess.ProcessorAffinity
try {
    $hostProcess.ProcessorAffinity = [IntPtr]1
    & 'C:/Program Files/AMD/AMDuProf/bin/AMDuProfPcm.exe' `
        -m $Metrics -c core=0 -d $DurationSeconds -I 1000 -C `
        -o (Join-Path $destination 'counters.csv') -- `
        $binary --load-only $inputPath '+RTS' '-T' @RtsArguments '-RTS' 2>&1 |
        Tee-Object -FilePath (Join-Path $destination 'load.log')
    $result = $LASTEXITCODE
    [pscustomobject]@{
        Executable = $binary
        ExecutableSHA256 = (Get-FileHash -LiteralPath $binary).Hash
        Input = $inputPath
        InputSHA256 = (Get-FileHash -LiteralPath $inputPath).Hash
        InputBytes = (Get-Item -LiteralPath $inputPath).Length
        Metrics = $Metrics
        RtsArguments = @('-T') + $RtsArguments
        Affinity = 1
        ExitCode = $result
        Scope = 'Logical CPU 0 including unrelated work; full typed load only; process startup and final accounting GC included in counters'
    } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $destination 'run.json')
    if ($result -ne 0) { throw "Counter collection failed: $result" }
} finally {
    $hostProcess.ProcessorAffinity = $originalAffinity
    $hostProcess.Dispose()
}
