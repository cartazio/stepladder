# Author: Carter Schonwald
# Preserve experimental sources; promote their tested implementations into the
# library with module-local imports. Refuse to overwrite any destination.
$ErrorActionPreference = 'Stop'
$packageRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$promotions = @(
    @{ Source = 'experiments/packed/Arena.hs'; Target = 'src/Stepladder/Internal/Arena.hs'; Module = 'Arena' },
    @{ Source = 'experiments/scanner/Scanner.hs'; Target = 'src/Stepladder/Internal/Scanner.hs'; Module = 'Scanner' },
    @{ Source = 'experiments/grammar/Fast.hs'; Target = 'src/Stepladder/Internal/Interpret.hs'; Module = 'Fast' }
)
foreach ($promotion in $promotions) {
    $sourcePath = [System.IO.Path]::GetFullPath((Join-Path $packageRoot $promotion.Source))
    $targetPath = [System.IO.Path]::GetFullPath((Join-Path $packageRoot $promotion.Target))
    if (!$sourcePath.StartsWith($packageRoot + [System.IO.Path]::DirectorySeparatorChar) -or
        !$targetPath.StartsWith($packageRoot + [System.IO.Path]::DirectorySeparatorChar)) {
        throw 'Promotion path escaped package root'
    }
    if (Test-Path -LiteralPath $targetPath) { throw "Destination already exists: $targetPath" }
    $sourceText = [System.IO.File]::ReadAllText($sourcePath)
    $moduleName = if ($promotion.Module -eq 'Fast') { 'Interpret' } else { $promotion.Module }
    $sourceText = $sourceText.Replace('module ' + $promotion.Module + ' ', 'module Stepladder.Internal.' + $moduleName + ' ')
    $sourceText = $sourceText.Replace('import qualified Arena as A', 'import qualified Stepladder.Internal.Arena as Arena')
    $sourceText = $sourceText.Replace('A.', 'Arena.')
    $sourceText = $sourceText.Replace('import Scanner', 'import Stepladder.Internal.Scanner')
    $sourceText = $sourceText.Replace('import Stepladder' + "`n", 'import Stepladder.Types' + "`n" + 'import Stepladder.Codec (parseStep)' + "`n")
    if ($promotion.Module -eq 'Fast') {
        $sourceText = [regex]::Replace($sourceText, '\bc\b', 'cursor')
        $sourceText = [regex]::Replace($sourceText, '\bnames\b', 'symbolTable')
        $sourceText = [regex]::Replace($sourceText, '\bt\b', 'token')
        $sourceText = [regex]::Replace($sourceText, '\bacc\b', 'reversedValues')
    }
    [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($targetPath)) | Out-Null
    [System.IO.File]::WriteAllText($targetPath, $sourceText, [System.Text.UTF8Encoding]::new($false))
    Write-Output $targetPath
}
