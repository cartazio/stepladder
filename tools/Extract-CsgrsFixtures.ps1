# Author: Carter Schonwald
# Materialize exact exchange inputs from the retained, pinned Rust tests.
# No Rust code is executed; only the inspected literal forms are accepted.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$fixtureRoot = (Resolve-Path (Join-Path $PSScriptRoot '../test/upstream/csgrs')).Path
$sourcePath = Join-Path $fixtureRoot 'part21.rs'
if ((Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash -ne
    'C791D6BA220155A8D719B20C13A27A8E6CEC5BF0E48CEEE858882F8E9FF7598A') {
    throw 'Source differs from the inspected csgrs revision.'
}
$source = [IO.File]::ReadAllText($sourcePath)
function Get-SingleCapture([string]$Pattern, [string]$Group) {
    $matches = [regex]::Matches($source, $Pattern)
    if ($matches.Count -ne 1) { throw "Expected exactly one match: $Pattern" }
    return $matches[0].Groups[$Group].Value
}
$template = Get-SingleCapture '"(?<template>ISO-10303-21;[^"\r\n]*\{records\}[^"\r\n]*)"' 'template'
$patterns = [ordered]@{
    'numbers.step' = 'file\("(?<body>#1=NUMBERS\([^"\r\n]+\);)"\)'
    'large-reference.step' = 'file\("(?<body>#18446744073709551615=[^"\r\n]+)"\)'
    'custom.step' = 'r#"(?<body>/\* before \*/[^\r\n]+)"#'
}
function Write-Exact([string]$Name, [string]$Contents) {
    $destination = Join-Path $fixtureRoot $Name
    if (Test-Path -LiteralPath $destination) {
        if ([IO.File]::ReadAllText($destination) -cne $Contents) {
            throw "Refusing to replace differing fixture: $destination"
        }
    } else {
        [IO.File]::WriteAllText($destination, $Contents, [Text.UTF8Encoding]::new($false))
    }
    Write-Host "${Name}: $([Text.Encoding]::UTF8.GetByteCount($Contents)) bytes"
}
foreach ($entry in $patterns.GetEnumerator()) {
    $body = Get-SingleCapture $entry.Value 'body'
    Write-Exact $entry.Key ($template.Replace('{records}', $body))
}

$invalidArray = Get-SingleCapture '(?s)fn malformed_delimiters_numbers_and_typed_values_are_rejected\(\) \{\s*for body in \[(?<array>.*?)\]\s*\{' 'array'
$names = @('leading-comma', 'trailing-comma', 'empty-typed', 'multiple-typed',
    'missing-comma', 'complex-comma', 'empty-complex', 'leading-dot-real',
    'missing-decimal-point', 'missing-exponent', 'sign-only', 'unterminated-string',
    'binary-tag', 'empty-padded-binary', 'unterminated-enumeration',
    'hyphenated-record', 'hyphenated-end-record', 'hyphenated-type',
    'hyphenated-end-type', 'unterminated-comment')
$lines = @($invalidArray -split '\r?\n' | Where-Object { $_.Trim().Length -gt 0 })
if ($lines.Count -ne $names.Count) { throw 'Unexpected upstream malformed-case count.' }
$manifest = @(for ($index = 0; $index -lt $lines.Count; $index++) {
    # These Rust literals use only JSON-compatible escaped double quotes.
    # Reject all other escape syntax instead of pretending to parse Rust.
    $literal = [regex]::Match($lines[$index], '^\s*(?<literal>"(?:[^"\\\r\n]|\\")*")\s*,\s*$')
    if (-not $literal.Success) { throw "Unsupported Rust literal: $($lines[$index])" }
    $body = ConvertFrom-Json -InputObject $literal.Groups['literal'].Value
    $name = "invalid-$($names[$index]).step"
    Write-Exact $name ($template.Replace('{records}', $body))
    [ordered]@{
        file = $name
        expected_error = if ($names[$index] -in 'unterminated-string', 'unterminated-comment') { 'lexical' } else { 'grammar' }
        sha256 = (Get-FileHash -LiteralPath (Join-Path $fixtureRoot $name) -Algorithm SHA256).Hash.ToLowerInvariant()
    }
})
Write-Exact 'invalid-fixtures.json' (ConvertTo-Json -InputObject $manifest -Depth 3)
