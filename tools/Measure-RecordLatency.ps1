# Author: Carter Schonwald
# Sequential full typed loads with first-record markers and RTS heap samples.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ExecutableRoot,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [ValidateRange(1,10)][int]$Trials = 2
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $ExecutableRoot).ProviderPath
$source = (Resolve-Path -LiteralPath $InputFile).ProviderPath
$destination = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $destination) { throw 'Use a new output directory' }
$null = [IO.Directory]::CreateDirectory($destination)
$variants = @('stepladder-ap214-direct-measure', 'stepladder-ap214-measure', 'stepladder-ap214-chunked-measure')
$inputHash = (Get-FileHash -LiteralPath $source).Hash
$runs = [Collections.Generic.List[object]]::new()
$expectedEntities = $null
for ($trial = 1; $trial -le $Trials; $trial++) {
    $order = @($variants)
    if ($trial % 2 -eq 0) { [Array]::Reverse($order) }
    foreach ($variant in $order) {
        $binary = Join-Path $root "$variant/opt/build/$variant/$variant.exe"
        $stem = Join-Path $destination "$trial-$variant"
        $eventlog = "$stem.eventlog"
        $lines = @(& $binary '--load-only' $source '+RTS' '-T' '-s' '-l' "-ol$eventlog" 2>&1)
        $exitCode = $LASTEXITCODE
        $lines | Set-Content -LiteralPath "$stem.log"
        if ($exitCode -ne 0) { throw "Load failed: $stem" }
        $fields = @{}
        foreach ($line in $lines) {
            if ($line -match '^([^=]+)=(.*)$') { $fields[$Matches[1]] = $Matches[2] }
        }
        if (-not $fields.ContainsKey('entities')) { throw 'Missing full-model entity count' }
        if ($null -eq $expectedEntities) { $expectedEntities = $fields['entities'] }
        if ($fields['entities'] -ne $expectedEntities) { throw 'Entity count changed' }
        $json = @(& python (Join-Path $PSScriptRoot 'Read-CadEventlog.py') $eventlog)
        if ($LASTEXITCODE -ne 0) { throw "Eventlog decode failed: $eventlog" }
        $report = ($json -join "`n") | ConvertFrom-Json
        if ([Math]::Abs($report.load_seconds - [double]$fields['load_seconds']) -gt 0.01) {
            throw 'Eventlog and monotonic-clock phase durations disagree'
        }
        $record = @($report.milestones | Where-Object { $_.label -like 'cad.first.data_record*' })
        if ($record.Count -ne 1) { throw 'Expected one first completed DATA record marker' }
        $runs.Add([pscustomobject]@{ Trial=$trial; Reader=$variant; Fields=$fields;
            ExecutableSHA256=(Get-FileHash -LiteralPath $binary).Hash; Eventlog=$report })
        Write-Output "$trial $variant first_record=$($record[0].seconds_from_load_start) load=$($fields['load_seconds']) live=$($fields['load_live_bytes_after_gc'])"
    }
}
[pscustomobject]@{ Input=$source; InputSHA256=$inputHash;
    Scope='Warm-input full typed AP214 construction with optional record-events diagnostic instrumentation. First-record construction is not public delivery. No save/reload in these runs.';
    Runs=$runs } | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $destination 'results.json')
