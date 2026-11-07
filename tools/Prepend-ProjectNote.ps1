# Author: Carter Schonwald
# Preserve prior sidecar content and show the exact change before atomic replacement.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][string]$Note
)
$ErrorActionPreference = 'Stop'
$target = (Resolve-Path -LiteralPath $Path).ProviderPath
$directory = [IO.Path]::GetDirectoryName($target)
$draft = $target + '---draft-v2'
$previous = $target + '.prev'
$old = [IO.File]::ReadAllText($target)
$updated = $Note + [Environment]::NewLine + [Environment]::NewLine + $old
if (Test-Path -LiteralPath $draft) {
    if ([IO.File]::ReadAllText($draft) -cne $updated) { throw "Different draft must be inspected: $draft" }
} else { [IO.File]::WriteAllText($draft, $updated) }
& git diff --no-index -- $target $draft
if ($LASTEXITCODE -gt 1) { throw 'Could not inspect the note diff' }
if ([IO.File]::ReadAllText($target) -cne $old) { throw 'Target changed during preparation; preserving draft' }
if (Test-Path -LiteralPath $previous) {
    $bytes = [IO.File]::ReadAllBytes($previous)
    $start = [Diagnostics.ProcessStartInfo]::new('python')
    $start.ArgumentList.Add((Join-Path $env:USERPROFILE '.agent/scripts/sha3_trunc.py'))
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $process = [Diagnostics.Process]::Start($start)
    $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $process.StandardInput.Close()
    $hash = $process.StandardOutput.ReadToEnd().Trim()
    $process.WaitForExit()
    if ($process.ExitCode -ne 0 -or $hash -notmatch '^[0-9a-f]{12}$') { throw 'SHA3 helper failed' }
    $process.Dispose()
    $zone = [TimeZoneInfo]::FindSystemTimeZoneById('America/New_York')
    $stamp = [TimeZoneInfo]::ConvertTime([DateTimeOffset]::UtcNow, $zone).ToString('yyyyMMddTHHmmss')
    $history = Join-Path $directory 'history'
    $null = [IO.Directory]::CreateDirectory($history)
    $archive = Join-Path $history ([IO.Path]::GetFileNameWithoutExtension($target) + "_v1_${stamp}NYC_${hash}.md")
    [IO.File]::Copy($previous, $archive, $false)
}
[IO.File]::Replace($draft, $target, $previous)
if ([IO.File]::ReadAllText($target) -cne $updated) { throw 'Atomic note verification failed' }
Write-Output "Verified note: $target"
