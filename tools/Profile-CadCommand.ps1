# Author: Carter Schonwald
# Capture a complete file load/save with Windows CPU and I/O sampling.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory
)
$ErrorActionPreference = 'Stop'
$executablePath = (Resolve-Path -LiteralPath $Executable).Path
$inputPath = (Resolve-Path -LiteralPath $InputFile).Path
$directory = (Resolve-Path -LiteralPath $OutputDirectory).Path
$trace = Join-Path $directory 'load-save.etl'
$output = Join-Path $directory 'saved.step'
if ((Test-Path -LiteralPath $trace) -or (Test-Path -LiteralPath $output)) { throw 'Use a fresh output directory' }
$recording = $false
try {
    & wpr.exe -start CPU -start DiskIO -start FileIO -filemode 2>&1 | Out-File (Join-Path $directory 'start.log')
    if ($LASTEXITCODE -ne 0) { throw 'WPR start failed; see start.log' }
    $recording = $true
    $command = [Diagnostics.ProcessStartInfo]::new($executablePath)
    $command.UseShellExecute = $false
    $command.CreateNoWindow = $true
    $command.ArgumentList.Add($inputPath)
    $command.ArgumentList.Add($output)
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $process = [Diagnostics.Process]::Start($command)
    $processId = $process.Id
    $process.WaitForExit()
    $clock.Stop()
    [pscustomobject]@{
        Strategy = 'Whole-file ByteString; direct generic STEP Core construction; Builder save. Not full semantic CAD loading.'
        Executable = $executablePath
        ExecutableSHA256 = (Get-FileHash -LiteralPath $executablePath).Hash
        InputFile = $inputPath
        InputBytes = (Get-Item -LiteralPath $inputPath).Length
        OutputFile = $output
        ProcessId = $processId
        ExitCode = $process.ExitCode
        WallSeconds = $clock.Elapsed.TotalSeconds
        CpuSeconds = $process.TotalProcessorTime.TotalSeconds
        PeakWorkingSetBytes = $process.PeakWorkingSet64
        Scope = 'Process start through exit, combined load and save, WPR instrumentation enabled'
    } | ConvertTo-Json | Set-Content (Join-Path $directory 'result.json')
    if ($process.ExitCode -ne 0) { throw 'CAD command failed' }
} catch {
    $_ | Out-String | Set-Content (Join-Path $directory 'failure.txt')
    throw
} finally {
    if ($recording) {
        & wpr.exe -stop $trace 2>&1 | Out-File (Join-Path $directory 'stop.log')
        if ($LASTEXITCODE -ne 0) { throw 'WPR stop failed; see stop.log' }
    }
}
'Completed' | Set-Content (Join-Path $directory 'complete.txt')
