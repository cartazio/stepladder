# Author: Carter Schonwald
# Parse repository PowerShell tools without executing their operations.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$failed = $false
$scripts = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File)
foreach ($script in $scripts) {
    $tokens = $null
    $parseErrors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile(
        $script.FullName, [ref]$tokens, [ref]$parseErrors)
    foreach ($diagnostic in $parseErrors) {
        $failed = $true
        Write-Output "$($script.Name):$($diagnostic.Extent.StartLineNumber): $($diagnostic.Message)"
    }
}
if ($failed) { throw 'PowerShell syntax check failed' }
Write-Output "Parsed $($scripts.Count) PowerShell tools successfully."
