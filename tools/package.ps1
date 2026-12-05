[CmdletBinding()]
param(
    [string]$OutputDirectory
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $repoRoot "src\QuickForge"
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $repoRoot "dist"
}
$source = $sourceRoot
$versionPath = Join-Path $source "Version.lua"
$manifestPath = Join-Path $source "QuickForge.plugin"
$mainPath = Join-Path $source "Main.lua"
$installReadmePath = Join-Path $repoRoot "docs\INSTALL.md"
$licensePath = Join-Path $repoRoot "LICENSE"
$versionContents = [System.IO.File]::ReadAllText($versionPath)
$manifestContents = [System.IO.File]::ReadAllText($manifestPath)
$mainContents = [System.IO.File]::ReadAllText($mainPath)

if ($versionContents -notmatch 'RELEASE\s*=\s*"([0-9]+\.[0-9]+\.[0-9]+)"') {
    throw "QuickForge Version.lua does not contain a valid centralized release version."
}
$release = $Matches[1]
if ($versionContents -notmatch 'DESCRIPTION\s*=\s*"([^"]*)"') {
    throw "QuickForge Version.lua does not contain a centralized plugin description."
}
$description = $Matches[1]

if (-not $versionContents.Contains('Version.BUILD_MARKER = "BUILD_ID"')) {
    throw "QuickForge Version.lua does not contain the expected build marker."
}
if (-not $manifestContents.Contains("<Version>BUILD_ID</Version>")) {
    throw "QuickForge.plugin does not contain the centralized build marker."
}
if (-not $manifestContents.Contains("<Description>DESCRIPTION</Description>")) {
    throw "QuickForge.plugin does not contain the centralized description marker."
}
if (-not $mainContents.Contains(
    "local BUILD_VERSION = QuickForgeVersion.getBuildMarker()"
)) {
    throw "Main.lua does not derive its version from QuickForge.Version."
}
if (-not $mainContents.Contains("local DEV_LOGGING = true")) {
    throw "Main.lua does not contain the expected development logging marker."
}
if (-not (Test-Path -LiteralPath $installReadmePath)) {
    throw "The player installation guide is missing: $installReadmePath"
}
if (-not (Test-Path -LiteralPath $licensePath)) {
    throw "The repository license is missing: $licensePath"
}

$buildId = ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() % 65536).ToString("x4")
$buildVersion = "$release+$buildId"
$fullOutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archivePath = Join-Path $fullOutputDirectory ("QuickForge-" + $release + ".zip")
$packageId = [Guid]::NewGuid().ToString("N")
$stageRoot = Join-Path $env:TEMP ("QuickForgePackage-" + $packageId)
$pluginStage = Join-Path $stageRoot "QuickForge"
$temporaryArchive = Join-Path $env:TEMP ("QuickForgePackage-" + $packageId + ".zip")

try {
    New-Item -ItemType Directory -Force -Path $pluginStage | Out-Null
    Copy-Item -Path (Join-Path $source "*") -Destination $pluginStage -Recurse -Force
    Copy-Item -LiteralPath $installReadmePath `
        -Destination (Join-Path $pluginStage "INSTALL.md") -Force
    Copy-Item -LiteralPath $licensePath `
        -Destination (Join-Path $pluginStage "LICENSE") -Force

    $utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
    $packagedVersion = $versionContents.Replace(
        'Version.BUILD_MARKER = "BUILD_ID"',
        ('Version.BUILD_MARKER = "' + $buildId + '"')
    )
    $packagedManifest = $manifestContents.Replace(
        "<Version>BUILD_ID</Version>",
        "<Version>$buildVersion</Version>"
    ).Replace(
        "<Description>DESCRIPTION</Description>",
        "<Description>$description</Description>"
    )
    $packagedMain = $mainContents.Replace(
        "local DEV_LOGGING = true",
        "local DEV_LOGGING = false"
    )

    [System.IO.File]::WriteAllText(
        (Join-Path $pluginStage "Version.lua"),
        $packagedVersion,
        $utf8WithoutBom
    )
    [System.IO.File]::WriteAllText(
        (Join-Path $pluginStage "QuickForge.plugin"),
        $packagedManifest,
        $utf8WithoutBom
    )
    [System.IO.File]::WriteAllText(
        (Join-Path $pluginStage "Main.lua"),
        $packagedMain,
        $utf8WithoutBom
    )

    New-Item -ItemType Directory -Force -Path $fullOutputDirectory | Out-Null
    Compress-Archive -Path $pluginStage -DestinationPath $temporaryArchive -Force
    Move-Item -LiteralPath $temporaryArchive -Destination $archivePath -Force

    Write-Host "QuickForge release package created:"
    Write-Host $archivePath
    Write-Host "Plugin version: $buildVersion"
}
finally {
    if (Test-Path -LiteralPath $stageRoot) {
        Remove-Item -LiteralPath $stageRoot -Recurse -Force
    }
    if (Test-Path -LiteralPath $temporaryArchive) {
        Remove-Item -LiteralPath $temporaryArchive -Force
    }
}
