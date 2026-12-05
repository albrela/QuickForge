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

$versionPath = Join-Path $source "Version.lua"
$versionContents = [System.IO.File]::ReadAllText($versionPath)
if ($versionContents -notmatch 'RELEASE\s*=\s*"([0-9]+\.[0-9]+\.[0-9]+)"') {
    throw "QuickForge Version.lua does not contain a valid centralized release enum."
}
$release = $Matches[1]
if ($versionContents -notmatch 'DESCRIPTION\s*=\s*"([^"]*)"') {
    throw "QuickForge Version.lua does not contain a centralized plugin description."
}
$description = $Matches[1]
$manifestPath = Join-Path $source "QuickForge.plugin"
$mainPath = Join-Path $source "Main.lua"
$manifestContents = [System.IO.File]::ReadAllText($manifestPath)
$mainContents = [System.IO.File]::ReadAllText($mainPath)
if (-not $manifestContents.Contains("<Version>BUILD_ID</Version>")) {
    throw "Plugin manifest does not contain the centralized BUILD_ID marker."
}
if (-not $manifestContents.Contains("<Description>DESCRIPTION</Description>")) {
    throw "Plugin manifest does not contain the centralized DESCRIPTION marker."
}
if (-not $mainContents.Contains("local BUILD_VERSION = QuickForgeVersion.getBuildMarker()")) {
    throw "Main.lua does not derive its build version from the centralized Version module."
}
if (-not $mainContents.Contains("local DEV_LOGGING = true")) {
    throw "Main.lua does not contain the expected development logging marker."
}

$buildId = ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() % 65536).ToString("x4")
$buildVersion = "$release+$buildId"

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
    "<Version>BUILD_ID</Version>",
    "<Version>$buildVersion</Version>"
)
$deployedManifest = $deployedManifest.Replace(
    "<Description>DESCRIPTION</Description>",
    "<Description>$description</Description>"
)
$deployedMain = [System.IO.File]::ReadAllText($deployedMainPath).Replace(
    "local BUILD_VERSION = QuickForgeVersion.getBuildMarker()",
    "local BUILD_VERSION = `"$buildVersion`""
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
