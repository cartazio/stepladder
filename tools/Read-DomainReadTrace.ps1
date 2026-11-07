# Author: Carter Schonwald
# Aggregate instrumented full-domain runs, preserving both raw read traces.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RunDirectory,
    [Parameter(Mandatory)][string]$OutputFile
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $RunDirectory).ProviderPath
if (Test-Path -LiteralPath $OutputFile) { throw 'Use a new output file' }
$metadata = Get-Content -Raw -LiteralPath (Join-Path $root 'results.json') | ConvertFrom-Json
$runs = foreach ($run in $metadata.Runs) {
    $stem = "$($run.Pair)-$($run.Variant)"
    $lines = @(Get-Content -LiteralPath (Join-Path $root "$stem.log"))
    $traces = @($lines | Where-Object { $_.StartsWith('read_trace=') })
    if ($traces.Count -ne 2) { throw "Expected load and verification traces: $stem" }
    if ($lines[-1] -ne 'verification=canonical-reread-write-equal') { throw "Unverified run: $stem" }
    $phases = for ($phase = 0; $phase -lt 2; $phase++) {
        $trace = $traces[$phase]
        if ($trace -notmatch '^read_trace=\(("(?:[^"\\]|\\.)*"),(\d+),\[(.*)\]\)$') {
            throw "Malformed trace: $stem"
        }
        $path = $Matches[1] | ConvertFrom-Json
        $requested = [long]$Matches[2]
        $payload = $Matches[3]
        $pairs = @([regex]::Matches($payload, '\((\d+),(\d+)\)'))
        if (($pairs.Value -join ',') -cne $payload) { throw 'Unparsed trace data' }
        $samples = @($pairs | ForEach-Object {
            [pscustomobject]@{ Bytes = [long]$_.Groups[1].Value; Nanoseconds = [long]$_.Groups[2].Value }
        })
        if ($samples.Count -eq 0 -or $samples[-1].Bytes -ne 0) { throw 'Missing EOF' }
        if (@($samples | Where-Object Bytes -EQ 0).Count -ne 1) { throw 'Unexpected zero read' }
        $size = (Get-Item -LiteralPath $path).Length
        $totalBytes = ($samples | Measure-Object Bytes -Sum).Sum
        if ($size -ne $totalBytes) { throw 'Read lengths do not cover file' }
        if (@($samples | Where-Object Bytes -GT $requested).Count) { throw 'Oversized read' }
        $durations = @($samples.Nanoseconds | Sort-Object)
        $shortReads = @($samples | Where-Object { $_.Bytes -gt 0 -and $_.Bytes -lt $requested })
        [pscustomobject]@{
            Phase = @('load','verification')[$phase]
            FileSHA256 = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
            Bytes = $size
            RequestedBytes = $requested
            Calls = $samples.Count
            ShortPayloadReads = $shortReads.Count
            ReadNanoseconds = ($samples | Measure-Object Nanoseconds -Sum).Sum
            MedianNanoseconds = $durations[[int][math]::Floor($durations.Count / 2)]
            P95Nanoseconds = $durations[[int][math]::Ceiling($durations.Count * 0.95) - 1]
            MaxNanoseconds = $durations[-1]
            Samples = $samples
        }
    }
    if ($phases[0].FileSHA256 -ne $metadata.InputSHA256 -or
        $phases[1].FileSHA256 -ne $run.OutputSHA256) { throw 'File hash changed after measurement' }
    [pscustomobject]@{
        Pair = $run.Pair; Variant = $run.Variant; Warmup = $run.Warmup
        Fields = $run.Fields; Phases = @($phases); RawLog = $lines
    }
}
[pscustomobject]@{
    Scope = 'Diagnostic hGetSome intervals during complete typed AP214 load/save. Same executable in both runner slots; not a strategy comparison. Phase load timing includes trace printing. Intervals can include runtime scheduling and GC; not kernel-only IO.'
    Provenance = $metadata
    Runs = @($runs)
} | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $OutputFile
