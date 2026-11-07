# Author: Carter Schonwald
# Read-only diagnostics; no boot, virtualization, or security settings changed.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$directory = Join-Path $repo ('dist-windows-pmu/probe-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ'))
$null = New-Item -ItemType Directory -Path $directory
& bcdedit.exe /enum 2>&1 | Out-File (Join-Path $directory 'boot.txt')
& wpr.exe -pmcsources 2>&1 | Out-File (Join-Path $directory 'wpr-counters.txt')
& 'C:/Program Files/AMD/AMDuProf/bin/AMDuProfCLI.exe' info --system 2>&1 |
    Out-File (Join-Path $directory 'uprof-system.txt')
Get-CimInstance Win32_SystemDriver |
    Where-Object Name -Match 'AMD.*(Prof|Cpu|Pcm)|AMDPower' |
    Select-Object Name, State, PathName |
    ConvertTo-Json | Out-File (Join-Path $directory 'drivers.json')
'Read-only probe completed.' | Out-File (Join-Path $directory 'complete.txt')
