# Author: Carter Schonwald
# Preserve upstream bytes and extract inspected raw Python literals without execution.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$revision = '547860b349a36cf24c564d6c87ffd8f60484f6fb'
$root = Join-Path $PSScriptRoot '../test/upstream/steputils'
$null = New-Item -ItemType Directory -Path $root -Force
$root = (Resolve-Path -LiteralPath $root).ProviderPath
$base = "https://raw.githubusercontent.com/mozman/steputils/$revision"
foreach ($item in @(
    @{ Remote = 'tests/p21/test_p21_parser.py'; Local = 'test_p21_parser.py' },
    @{ Remote = 'LICENSE.txt'; Local = 'LICENSE.txt' }
)) {
    $destination = Join-Path $root $item.Local
    if (-not (Test-Path -LiteralPath $destination)) {
        Invoke-WebRequest -Uri "$base/$($item.Remote)" -OutFile $destination
    }
}
$sourcePath = Join-Path $root 'test_p21_parser.py'
$blob = & git hash-object --no-filters $sourcePath
if ($LASTEXITCODE -ne 0 -or $blob -ne '288ea91aa2674573b2ae69f2b0e119b52f956ca2') {
    throw 'Upstream source differs from the inspected Git blob'
}
$source = [IO.File]::ReadAllText($sourcePath)
$entries = @(foreach ($entry in @(
    @{ Variable = 'STEP_FILE'; File = 'archicad.step' },
    @{ Variable = 'COMPLEX_FILE'; File = 'nested-typed.step' }
)) {
    $pattern = '(?ms)^' + $entry.Variable + ' = r"""(?<body>.*?)"""'
    $matches = [regex]::Matches($source, $pattern)
    if ($matches.Count -ne 1) { throw "Expected one raw literal: $($entry.Variable)" }
    $contents = $matches[0].Groups['body'].Value
    $destination = Join-Path $root $entry.File
    if (Test-Path -LiteralPath $destination) {
        if ([IO.File]::ReadAllText($destination) -cne $contents) {
            throw "Existing fixture differs: $destination"
        }
    } else {
        [IO.File]::WriteAllText($destination, $contents, [Text.UTF8Encoding]::new($false))
    }
    [ordered]@{
        file = $entry.File
        source = "$base/tests/p21/test_p21_parser.py"
        literal = $entry.Variable
        source_sha256 = (Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash
        sha256 = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
    }
})
$manifest = ConvertTo-Json -InputObject $entries
$manifestPath = Join-Path $root 'provenance.json'
if (Test-Path -LiteralPath $manifestPath) {
    if ([IO.File]::ReadAllText($manifestPath) -cne $manifest) { throw 'Existing provenance differs' }
} else {
    [IO.File]::WriteAllText($manifestPath, $manifest, [Text.UTF8Encoding]::new($false))
}
$entries
