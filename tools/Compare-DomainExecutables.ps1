# Author: Carter Schonwald
# Alternate order for complete semantic load/save executables; retain every run.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Baseline,
    [Parameter(Mandatory)][string]$Candidate,
    [Parameter(Mandatory)][string]$InputFile,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [ValidateRange(2,30)][int]$Pairs = 6,
    [switch]$CompareReaderStrategies,
    [string[]]$RtsArguments = @(),
    [ValidateRange(0, [long]::MaxValue)][long]$AffinityMask = 0
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$executables = @{
    baseline = (Resolve-Path -LiteralPath $Baseline).ProviderPath
    candidate = (Resolve-Path -LiteralPath $Candidate).ProviderPath
}
$source = (Resolve-Path -LiteralPath $InputFile).ProviderPath
$destination = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $destination) { throw 'Use a new output directory' }
$null = [IO.Directory]::CreateDirectory($destination)
$rows = [Collections.Generic.List[object]]::new()
$expectedHash = $null
$expectedStrategy = $null
$strategies = @{}
$expectedEntities = $null
$hostProcess = [Diagnostics.Process]::GetCurrentProcess()
$originalAffinity = $hostProcess.ProcessorAffinity
try {
    if ($AffinityMask -ne 0) {
        # Windows child processes inherit this mask. Restrict only this harness;
        # restore it even when a benchmark or output verification fails.
        $hostProcess.ProcessorAffinity = [IntPtr]$AffinityMask
        if ($hostProcess.ProcessorAffinity.ToInt64() -ne $AffinityMask) {
            throw 'Requested benchmark affinity was not applied'
        }
    }
    $effectiveAffinity = $hostProcess.ProcessorAffinity.ToInt64()
    for ($pair = 0; $pair -le $Pairs; $pair++) {
        $order = if ($pair % 2 -eq 0) { @('baseline','candidate') } else { @('candidate','baseline') }
        foreach ($variant in $order) {
            $stem = Join-Path $destination "$pair-$variant"
            $output = $stem + '.step'
            $lines = @(& $executables[$variant] $source $output '+RTS' '-T' @RtsArguments 2>&1)
            $exitCode = $LASTEXITCODE
            $lines | Set-Content -LiteralPath ($stem + '.log')
            if ($exitCode -ne 0) { throw "$variant pair $pair failed: $exitCode" }
            $fields = @{}
            foreach ($line in $lines) {
                if ($line -match '^([^=]+)=(.*)$') { $fields[$Matches[1]] = $Matches[2] }
            }
            if ($fields['verification'] -ne 'canonical-reread-write-equal') { throw 'Missing canonical verification' }
            $hash = (Get-FileHash -LiteralPath $output -Algorithm SHA256).Hash
            if ($null -eq $expectedHash) {
                $expectedHash = $hash
                $expectedStrategy = $fields['strategy']
                $expectedEntities = $fields['entities']
            }
            if (-not $strategies.ContainsKey($variant)) { $strategies[$variant] = $fields['strategy'] }
            if ($fields['strategy'] -ne $strategies[$variant]) { throw 'Reader strategy changed between repetitions' }
            if (-not $CompareReaderStrategies -and $fields['strategy'] -ne $expectedStrategy) {
                throw 'Different strategies require explicit -CompareReaderStrategies'
            }
            if ($hash -ne $expectedHash -or
                $fields['entities'] -ne $expectedEntities) { throw 'Models or workload differ' }
            $rows.Add([pscustomobject]@{
                Pair = $pair; Variant = $variant; Warmup = ($pair -eq 0)
                Fields = $fields; OutputSHA256 = $hash
            })
            # The verified bytes can be reproduced from the input. Retain the
            # measurement and content hash, not another full CAD model per run.
            Remove-Item -LiteralPath $output
            Write-Output "$pair $variant load=$($fields['load_seconds']) save=$($fields['save_seconds'])"
        }
    }
    [pscustomobject]@{
        InputSHA256 = (Get-FileHash -LiteralPath $source).Hash
        BaselineSHA256 = (Get-FileHash -LiteralPath $executables.baseline).Hash
        CandidateSHA256 = (Get-FileHash -LiteralPath $executables.candidate).Hash
        Strategies = $strategies
        RtsArguments = @('-T') + $RtsArguments
        ProcessorAffinityMask = $effectiveAffinity
        Order = 'One warmup each, then alternating candidate/baseline and baseline/candidate pairs'
        Runs = $rows
    } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $destination 'results.json')
} finally {
    if ($AffinityMask -ne 0) { $hostProcess.ProcessorAffinity = $originalAffinity }
    $hostProcess.Dispose()
}
