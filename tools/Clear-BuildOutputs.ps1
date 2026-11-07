# Author: Carter Schonwald
# Explicitly requested cleanup of repository-root Cabal/experiment build trees.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$targets = @(Get-ChildItem -LiteralPath $root -Directory -Filter 'dist*')
foreach ($target in $targets) {
    $resolved = (Resolve-Path -LiteralPath $target.FullName).ProviderPath
    if ([IO.Path]::GetDirectoryName($resolved) -ne $root -or
        $target.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "Unexpected cleanup target: $resolved"
    }
    Write-Output "Removing $resolved"
    Remove-Item -LiteralPath $resolved -Recurse -Force
    if (Test-Path -LiteralPath $resolved) { throw "Removal incomplete: $resolved" }
}
Write-Output "Removed $($targets.Count) build directories."
