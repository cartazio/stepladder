# Author: Carter Schonwald
# Run elevated for Windows kernel sampling; never cancel another recording.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$binary = (Resolve-Path -LiteralPath $Executable).ProviderPath
$inputPath = (Resolve-Path -LiteralPath $InputFile).ProviderPath
$destination = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $destination) { throw 'Use a fresh output directory' }
$null = [IO.Directory]::CreateDirectory($destination)
$profile = Join-Path $PSScriptRoot 'CadCounters.wprp'
$recording = $false
try {
    & wpr.exe -start "$profile!CadCounters" -filemode 2>&1 |
        Out-File (Join-Path $destination 'start.log')
    if ($LASTEXITCODE -ne 0) { throw 'WPR start failed; inspect start.log' }
    $recording = $true
    & $binary --load-only $inputPath '+RTS' '-T' '-RTS' 2>&1 |
        Out-File (Join-Path $destination 'load.log')
    if ($LASTEXITCODE -ne 0) { throw 'Typed load failed; inspect load.log' }
} catch {
    $_ | Out-String | Out-File (Join-Path $destination 'failure.txt')
    throw
} finally {
    if ($recording) {
        & wpr.exe -stop (Join-Path $destination 'load.etl') 2>&1 |
            Out-File (Join-Path $destination 'stop.log')
        if ($LASTEXITCODE -ne 0) { throw 'WPR stop failed; inspect stop.log' }
    }
}
'Completed' | Out-File (Join-Path $destination 'complete.txt')
