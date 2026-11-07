# Author: Carter Schonwald
# Remove explicit inlining requests from repository source and generator lines.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
Push-Location $repo
try {
    $files = @(& rg --files -g '*.hs' -g '*.hsc' -g '*.lhs' -g '*.x' -g '*.y')
    if ($LASTEXITCODE -ne 0) { throw 'Source discovery failed' }
    $total = 0
    foreach ($file in $files) {
        $path = (Resolve-Path -LiteralPath $file).ProviderPath
        $source = [IO.File]::ReadAllText($path)
        $pattern = '(?m)^.*\{-#\s+(?:INLINE|INLINABLE)\b[^\r\n]*#-\}[^\r\n]*(?:\r?\n|$)'
        $matches = [regex]::Matches($source, $pattern)
        if ($matches.Count -eq 0) { continue }
        $updated = [regex]::Replace($source, $pattern, '')
        if ($updated -match '\{-#\s+(?:INLINE|INLINABLE)\b') {
            throw "Unrecognised multiline directive in $file"
        }
        [IO.File]::WriteAllText($path, $updated, [Text.UTF8Encoding]::new($false))
        $total += $matches.Count
        Write-Output "$file : removed $($matches.Count) directive lines"
    }
    Write-Output "Removed $total directive lines."
} finally { Pop-Location }
