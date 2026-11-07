# Author: Carter Schonwald
# Hold parser feeds fixed while varying application read requests.
[CmdletBinding()]
param([ValidateRange(1,20)][int]$Trials = 3)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$binary = Join-Path $repo 'dist-newstyle/build/x86_64-windows/ghc-9.14.1/stepladder-0.1.0.0/x/stepladder-core-measure/opt/build/stepladder-core-measure/stepladder-core-measure.exe'
$inputFile = Join-Path $repo 'test/large/Voron_2.4r2_Assembly.step'
$stamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ')
$output = Join-Path $repo "dist-reader-comparison/input-$stamp"
$null = New-Item -ItemType Directory -Path $output
$binaryHash = (Get-FileHash -LiteralPath $binary -Algorithm SHA256).Hash
$manifest = [ordered]@{
    Trials = $Trials; Input = $inputFile
    InputSHA256 = (Get-FileHash -LiteralPath $inputFile -Algorithm SHA256).Hash
    Binary = $binary; BinarySHA256 = $binaryHash
    ParserFeedBytes = 4096; RequestBytes = @(4096,16384,65536,1048576)
    Strategy = 'hGetSome -> zero-copy 4096-byte slices -> lexical spans -> structural events -> CPS/STE builder -> forced generic Core'
    Cache = 'Warm/uncontrolled; file hashed before trials; no cache flush'
    Order = 'Sequential processes; ascending requests on odd trials, descending on even trials'
    Scope = 'Application read times include allocation/trimming. Not physical I/O coalescing, first paint, or scheduler latency.'
    Head = (& git -C $repo rev-parse HEAD)
    Dirty = @(& git -C $repo status --short)
}
$manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $output 'manifest.json')
$rows = [Collections.Generic.List[object]]::new()
$culture = [Globalization.CultureInfo]::InvariantCulture
function Read-Number([string]$Content, [string]$Pattern) {
    $found = [regex]::Match($Content, $Pattern)
    if (-not $found.Success) { throw "Missing measurement: $Pattern" }
    return [double]::Parse($found.Groups[1].Value, $culture)
}
foreach ($trial in 1..$Trials) {
    $requests = @(4096,16384,65536,1048576)
    if ($trial % 2 -eq 0) { [array]::Reverse($requests) }
    foreach ($request in $requests) {
        $lines = @(& $binary stream-sized $inputFile $request 4096 +RTS -T -s 2>&1)
        $exitCode = $LASTEXITCODE
        $log = Join-Path $output "$trial-$request.log"
        $lines | Set-Content -LiteralPath $log
        if ($exitCode -ne 0) { throw "Reader failed: $log" }
        $content = $lines -join "`n"
        $row = [pscustomobject]@{
            Trial = $trial; RequestBytes = $request; FeedBytes = 4096
            Seconds = Read-Number $content 'read \+ interpret \+ share \+ force: ([0-9.]+) seconds'
            AllocatedBytes = Read-Number $content 'cumulative allocation during load: ([0-9]+)'
            ReadNanoseconds = Read-Number $content 'read_elapsed_ns=([0-9]+)'
            LongestReadNanoseconds = Read-Number $content 'longest_read_ns=([0-9]+)'
            ReadCalls = Read-Number $content 'read_calls_including_eof=([0-9]+)'
            RetainedBytes = Read-Number $content 'live heap delta: ([0-9]+)'
        }
        $rows.Add($row)
        $rows | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $output 'measurements.json')
        Write-Host "trial=$trial request=$request seconds=$($row.Seconds) read_ms=$($row.ReadNanoseconds/1e6)"
    }
}
if ((Get-FileHash -LiteralPath $binary -Algorithm SHA256).Hash -ne $binaryHash) { throw 'Binary changed during measurement' }
Write-Host "Artifacts: $output"
