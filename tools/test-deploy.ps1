$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$testRoot = Join-Path $env:TEMP ("QuickForgeDeployTest-" + [Guid]::NewGuid().ToString("N"))
$pluginDirectory = Join-Path $testRoot "Plugins\QuickForge"
$unsafeDirectory = Join-Path $testRoot "Plugins\Unsafe"
$deployScript = Join-Path $PSScriptRoot "deploy.ps1"

try {
    New-Item -ItemType Directory -Force -Path $unsafeDirectory | Out-Null
    $sentinelPath = Join-Path $unsafeDirectory "preserve-me.txt"
    [System.IO.File]::WriteAllText($sentinelPath, "preserve")

    $unsafeTargetRejected = $false
    try {
        & $deployScript -PluginDirectory $unsafeDirectory | Out-Null
    }
    catch {
        $unsafeTargetRejected = $true
    }
    if (-not $unsafeTargetRejected) {
        throw "Deployment accepted a target outside Plugins\QuickForge."
    }
    if (-not (Test-Path -LiteralPath $sentinelPath)) {
        throw "Deployment deleted data in a rejected target directory."
    }

    & $deployScript -PluginDirectory $pluginDirectory | Out-Null

    $manifestPath = Join-Path $pluginDirectory "QuickForge.plugin"
    [xml]$manifest = [System.IO.File]::ReadAllText($manifestPath)
    $version = $manifest.Plugin.Information.Version

    if ($version -notmatch "^0\.0\.1\+([0-9a-f]{4})$") {
        throw "Deployed plugin version does not contain a four-character hexadecimal build ID: $version"
    }
    $buildId = $Matches[1]

    $mainPath = Join-Path $pluginDirectory "Main.lua"
    $main = [System.IO.File]::ReadAllText($mainPath)
    if (-not $main.Contains("local BUILD_VERSION = `"$version`"")) {
        throw "Deployed Main.lua does not contain the plugin manifest version: $version"
    }
    if (-not $main.Contains('log("Loaded " .. BUILD_VERSION')) {
        throw "Deployed load diagnostic does not use BUILD_VERSION."
    }
    if (-not $main.Contains("local DEV_LOGGING = true")) {
        throw "Default development deployment must enable development logging."
    }

    & $deployScript -PluginDirectory ($pluginDirectory + "\") -BuildMode Release | Out-Null
    [xml]$secondManifest = [System.IO.File]::ReadAllText($manifestPath)
    $secondVersion = $secondManifest.Plugin.Information.Version
    if ($secondVersion -notmatch "^0\.0\.1\+([0-9a-f]{4})$") {
        throw "Repeated deployment did not produce a valid hexadecimal build ID: $secondVersion"
    }
    if ($secondVersion -eq $version) {
        throw "Repeated deployment did not produce a distinct time-based build ID."
    }
    $releaseMain = [System.IO.File]::ReadAllText($mainPath)
    if (-not $releaseMain.Contains("local DEV_LOGGING = false")) {
        throw "Release deployment must suppress development logging."
    }

    Write-Host "Deployment tests passed: $version -> $secondVersion"
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
