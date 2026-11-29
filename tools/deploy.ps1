[CmdletBinding()]
param(
    [string]$PluginDirectory = (Join-Path $env:USERPROFILE "Documents\The Lord of the Rings Online\Plugins\QuickForge"),
    [ValidateSet("Development", "Release")]
    [string]$BuildMode = "Development"
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$source = Join-Path $repoRoot "src\QuickForge"
$fullPluginDirectory = [System.IO.Path]::GetFullPath($PluginDirectory).TrimEnd(
    [System.IO.Path]::DirectorySeparatorChar,
    [System.IO.Path]::AltDirectorySeparatorChar
)
$directoryName = [System.IO.Path]::GetFileName($fullPluginDirectory)
$parentDirectory = [System.IO.Path]::GetDirectoryName($fullPluginDirectory)
$parentName = [System.IO.Path]::GetFileName($parentDirectory)

if ($directoryName -ine "QuickForge" -or $parentName -ine "Plugins") {
    throw "Refusing to replace deployment target '$PluginDirectory'. The target must end in Plugins\QuickForge."
}

if (-not (Test-Path $source)) {
    throw "QuickForge source directory not found: $source"
}

$buildMarker = "0.0.1+BUILD_ID"
$manifestPath = Join-Path $source "QuickForge.plugin"
$mainPath = Join-Path $source "Main.lua"
$manifestContents = [System.IO.File]::ReadAllText($manifestPath)
$mainContents = [System.IO.File]::ReadAllText($mainPath)
if (-not $manifestContents.Contains("<Version>$buildMarker</Version>")) {
    throw "Plugin manifest does not contain the expected build version marker."
}
if (-not $mainContents.Contains("local BUILD_VERSION = `"$buildMarker`"")) {
    throw "Main.lua does not contain the expected build version marker."
}
if (-not $mainContents.Contains("local DEV_LOGGING = true")) {
    throw "Main.lua does not contain the expected development logging marker."
}

$buildId = ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() % 65536).ToString("x4")
$buildVersion = "0.0.1+$buildId"

if (Test-Path -LiteralPath $fullPluginDirectory) {
    $existingTarget = Get-Item -LiteralPath $fullPluginDirectory
    if (($existingTarget.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "Refusing to replace deployment target '$fullPluginDirectory' because it is a link."
    }
    Remove-Item -LiteralPath $fullPluginDirectory -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $fullPluginDirectory | Out-Null

Copy-Item -Path (Join-Path $source "*") -Destination $fullPluginDirectory -Recurse -Force

$utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
$deployedManifestPath = Join-Path $fullPluginDirectory "QuickForge.plugin"
$deployedMainPath = Join-Path $fullPluginDirectory "Main.lua"
$deployedManifest = [System.IO.File]::ReadAllText($deployedManifestPath).Replace(
    "<Version>$buildMarker</Version>",
    "<Version>$buildVersion</Version>"
)
$deployedMain = [System.IO.File]::ReadAllText($deployedMainPath).Replace(
    $buildMarker,
    $buildVersion
)
if ($BuildMode -eq "Release") {
    $deployedMain = $deployedMain.Replace(
        "local DEV_LOGGING = true",
        "local DEV_LOGGING = false"
    )
}
[System.IO.File]::WriteAllText($deployedManifestPath, $deployedManifest, $utf8WithoutBom)
[System.IO.File]::WriteAllText($deployedMainPath, $deployedMain, $utf8WithoutBom)

Write-Host "QuickForge deployed to:"
Write-Host $fullPluginDirectory
Write-Host "Build version: $buildVersion"
Write-Host "Build mode: $BuildMode"
Write-Host "In LOTRO run /plugins refresh and load QuickForge via the plugin manager."
