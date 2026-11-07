# Author: Carter Schonwald
# Observe Windows process high-water counters during complete semantic read/write.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [switch]$LoadOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$binary = (Resolve-Path -LiteralPath $Executable).ProviderPath
$source = (Resolve-Path -LiteralPath $InputFile).ProviderPath
$directory = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $directory) { throw 'Use a new output directory' }
$null = [IO.Directory]::CreateDirectory($directory)
$saved = Join-Path $directory 'saved.step'
$start = [Diagnostics.ProcessStartInfo]::new($binary)
$start.UseShellExecute = $false
$start.CreateNoWindow = $true
$start.RedirectStandardOutput = $true
$start.RedirectStandardError = $true
$arguments = if ($LoadOnly) { @('--load-only', $source, '+RTS', '-T') }
             else { @($source, $saved, '+RTS', '-T') }
foreach ($argument in $arguments) { $start.ArgumentList.Add($argument) }
$process = [Diagnostics.Process]::Start($start)
$stdout = $process.StandardOutput.ReadToEndAsync()
$stderr = $process.StandardError.ReadToEndAsync()
$peakWorkingSet = [long]0
$peakPaged = [long]0
$observations = 0
try {
    while (-not $process.HasExited) {
        try {
            $process.Refresh()
            $peakWorkingSet = [Math]::Max($peakWorkingSet, $process.PeakWorkingSet64)
            $peakPaged = [Math]::Max($peakPaged, $process.PeakPagedMemorySize64)
            $observations++
        } catch [InvalidOperationException] {
            if (-not $process.HasExited) { throw }
        }
        $null = $process.WaitForExit(1)
    }
    $process.WaitForExit()
    $log = $stdout.GetAwaiter().GetResult()
    $errors = $stderr.GetAwaiter().GetResult()
    [IO.File]::WriteAllText((Join-Path $directory 'command.log'), $log)
    [IO.File]::WriteAllText((Join-Path $directory 'stderr.log'), $errors)
    if ($process.ExitCode -ne 0) { throw "Reader failed: $($process.ExitCode)" }
    if ($observations -eq 0 -or $peakWorkingSet -le 0) { throw 'No process memory observed' }
    if (-not $LoadOnly -and $log -notmatch 'verification=canonical-reread-write-equal') {
        throw 'Missing canonical verification'
    }
    $fields = @{}
    foreach ($line in ($log -split '\r?\n')) {
        if ($line -match '^([^=]+)=(.*)$') { $fields[$Matches[1]] = $Matches[2] }
    }
    if (-not $fields.ContainsKey('entities') -or -not $fields.ContainsKey('load_live_bytes_after_gc')) {
        throw 'Missing completed typed model measurement'
    }
    $strategy = [regex]::Match($log, '(?m)^strategy=([^\r\n]+)')
    if (-not $strategy.Success) { throw 'Missing reader strategy' }
    [pscustomobject]@{
        Strategy = $strategy.Groups[1].Value
        ExecutableSHA256 = (Get-FileHash -LiteralPath $binary).Hash
        InputSHA256 = (Get-FileHash -LiteralPath $source).Hash
        OutputSHA256 = if ($LoadOnly) { $null } else { (Get-FileHash -LiteralPath $saved).Hash }
        LoadOnly = [bool]$LoadOnly
        Fields = $fields
        ObservedPeakWorkingSetBytes = $peakWorkingSet
        ObservedPeakPagedBytes = $peakPaged
        Observations = $observations
        Scope = if ($LoadOnly) {
            'Process lifetime through full typed load and final GC; no save or verification reload. Polling OS lifetime high-water counters, potentially a lower bound at process exit. Includes RTS and input storage; not model-only or virtual reservation.'
        } else {
            'Entire process including load, save, verification reload/encode; polling OS lifetime high-water counters. Lower bound if a new high occurs after the last successful query. Not phase-specific, model-only, or virtual-address reservation.'
        }
        Timing = 'Do not use timings from this monitored run as the ordinary performance comparison.'
        CounterDocumentation = 'https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.peakworkingset64'
    } | ConvertTo-Json -Depth 4 | Tee-Object -FilePath (Join-Path $directory 'result.json')
} finally {
    $process.Dispose()
}
