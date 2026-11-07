# Author: Carter Schonwald
# Profile a semantic schema executable, preserving commands and output hashes.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [ValidateSet('time','type','source','retainer')][string[]]$Modes = @('time','type','source','retainer'),
    [ValidateRange(0.001,10)][double]$SampleSeconds = 0.001,
    [ValidateRange(0.001,1)][double]$TickSeconds,
    [switch]$LoadOnly
)
$ErrorActionPreference = 'Stop'
$binary = (Resolve-Path -LiteralPath $Executable).ProviderPath
$source = (Resolve-Path -LiteralPath $InputFile).ProviderPath
$destination = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $destination) { throw 'Use a new output directory' }
$null = [IO.Directory]::CreateDirectory($destination)
foreach ($mode in $Modes) {
    $directory = Join-Path $destination $mode
    $null = [IO.Directory]::CreateDirectory($directory)
    $saved = Join-Path $directory 'saved.step'
    $profile = Join-Path $directory 'profile'
    $flag = switch ($mode) {
        'time' { '-P' }
        'type' { '-hy' }
        'source' { '-hc' }
        'retainer' { '-hr' }
    }
    $workload = if ($LoadOnly) { @('--load-only', $source) } else { @($source, $saved) }
    $interval = $SampleSeconds.ToString([Globalization.CultureInfo]::InvariantCulture)
    $arguments = $workload + @('+RTS', '-T', $flag, "-i$interval", '-L100', "-po$profile")
    if ($PSBoundParameters.ContainsKey('TickSeconds')) {
        $arguments += '-V' + $TickSeconds.ToString([Globalization.CultureInfo]::InvariantCulture)
    }
    $arguments | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $directory 'arguments.json')
    & $binary @arguments 2>&1 | Out-File -LiteralPath (Join-Path $directory 'command.log')
    $code = $LASTEXITCODE
    if ($code -ne 0) { throw "Profile $mode failed with exit $code" }
    $log = Get-Content -LiteralPath (Join-Path $directory 'command.log') -Raw
    if (-not $LoadOnly -and $log -notmatch 'verification=canonical-reread-write-equal') { throw "Profile $mode did not verify" }
    $entities = [regex]::Match($log, '(?m)^entities=(\d+)')
    if (-not $entities.Success) { throw 'Full-model entity count missing' }
    $strategy = [regex]::Match($log, '(?m)^strategy=([^\r\n]+)')
    if (-not $strategy.Success) { throw "Profile $mode did not identify its load/save strategy" }
    [pscustomobject]@{
        Strategy = $strategy.Groups[1].Value
        Mode = $mode
        LoadOnly = [bool]$LoadOnly
        Entities = [long]$entities.Groups[1].Value
        Executable = $binary
        SampleSeconds = $SampleSeconds
        TickSeconds = if ($PSBoundParameters.ContainsKey('TickSeconds')) { $TickSeconds } else { $null }
        ExecutableSHA256 = (Get-FileHash -LiteralPath $binary).Hash
        InputSHA256 = (Get-FileHash -LiteralPath $source).Hash
        OutputSHA256 = if ($LoadOnly) { $null } else { (Get-FileHash -LiteralPath $saved).Hash }
        ExitCode = $code
    } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $directory 'result.json')
    Write-Output "Completed $mode"
}
