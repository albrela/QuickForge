[CmdletBinding()]
param(
    [string]$PluginDirectory = (Join-Path $env:USERPROFILE "Documents\The Lord of the Rings Online\Plugins\DragDropProbe")
)

$ErrorActionPreference = "Stop"
$source = Join-Path $PSScriptRoot "spikes\DragDropProbe"
$fullPluginDirectory = [System.IO.Path]::GetFullPath($PluginDirectory).TrimEnd(
    [System.IO.Path]::DirectorySeparatorChar,
    [System.IO.Path]::AltDirectorySeparatorChar
)
$directoryName = [System.IO.Path]::GetFileName($fullPluginDirectory)
$parentDirectory = [System.IO.Path]::GetDirectoryName($fullPluginDirectory)
$parentName = [System.IO.Path]::GetFileName($parentDirectory)

if ($directoryName -ine "DragDropProbe" -or $parentName -ine "Plugins") {
    throw "Refusing to replace deployment target '$PluginDirectory'. The target must end in Plugins\DragDropProbe."
}

$manifestPath = Join-Path $source "DragDropProbe.plugin"
$mainPath = Join-Path $source "Main.lua"
if (-not (Test-Path -LiteralPath $manifestPath) -or
    -not (Test-Path -LiteralPath $mainPath)) {
    throw "DragDropProbe source files are missing from $source."
}

if (Test-Path -LiteralPath $fullPluginDirectory) {
    $existingTarget = Get-Item -LiteralPath $fullPluginDirectory
    if (($existingTarget.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "Refusing to replace deployment target '$fullPluginDirectory' because it is a link."
    }
    Remove-Item -LiteralPath $fullPluginDirectory -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $fullPluginDirectory | Out-Null
Copy-Item -LiteralPath $manifestPath -Destination $fullPluginDirectory -Force
Copy-Item -LiteralPath $mainPath -Destination $fullPluginDirectory -Force

[xml]$manifest = [System.IO.File]::ReadAllText(
    (Join-Path $fullPluginDirectory "DragDropProbe.plugin")
)

Write-Host "DragDropProbe deployed to:"
Write-Host $fullPluginDirectory
Write-Host "Plugin: $($manifest.Plugin.Information.Name)"
Write-Host "In LOTRO run /plugins refresh and load QuickForge DragDrop Probe."
