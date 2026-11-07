# Author: Carter Schonwald
# Read complete-process load/save measurements emitted by Compare-CadArena.sh.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Path)
$ErrorActionPreference = 'Stop'
Get-ChildItem -LiteralPath $Path -Filter '*.time' | Sort-Object Name | ForEach-Object {
    $timing = [IO.File]::ReadAllText($_.FullName)
    $logPath = [IO.Path]::ChangeExtension($_.FullName, '.log')
    $log = [IO.File]::ReadAllText($logPath)
    $wall = [regex]::Match($timing, 'Elapsed \(wall clock\) time \(h:mm:ss or m:ss\):\s*(\S+)')
    $rss = [regex]::Match($timing, 'Maximum resident set size \(kbytes\):\s*(\d+)')
    $allocation = [regex]::Match($log, '([\d,]+) bytes allocated in the heap')
    $residency = [regex]::Match($log, '([\d,]+) bytes maximum residency')
    $pause = [regex]::Match($log, '(?m)^\s*Gen\s+1[^\r\n]*\s([\d.]+)s\s*$')
    if ($wall.Success -and $allocation.Success -and $rss.Success) {
        [pscustomobject]@{
            Run = $_.BaseName
            Wall = $wall.Groups[1].Value
            AllocatedBytes = [long]$allocation.Groups[1].Value.Replace(',', '')
            SampledMaxLiveBytes = [long]$residency.Groups[1].Value.Replace(',', '')
            PeakRssKiB = [long]$rss.Groups[1].Value
            MajorGcMaxPauseSeconds = $pause.Groups[1].Value
            OutputVerified = Test-Path -LiteralPath ([IO.Path]::ChangeExtension($_.FullName, '.sha256'))
        }
    }
} | ConvertTo-Json
