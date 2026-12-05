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
    $versionModulePath = Join-Path (Split-Path -Parent $deployScript) "..\src\QuickForge\Version.lua"
    $versionModule = [System.IO.File]::ReadAllText($versionModulePath)
    if (-not $versionModule.Contains('RELEASE = "')) {
        throw "QuickForge version module is missing the centralized release enum."
    }
    if ($versionModule -notmatch 'RELEASE\s*=\s*"([0-9]+\.[0-9]+\.[0-9]+)"') {
        throw "QuickForge centralized release enum is invalid."
    }
    $release = $Matches[1]
    if ($versionModule -notmatch 'DESCRIPTION\s*=\s*"([^"]*)"') {
        throw "QuickForge centralized plugin description is invalid."
    }
    $description = $Matches[1]
    if ($manifest.Plugin.Information.Description -ne $description) {
        throw "Deployed plugin description does not match the centralized description."
    }

    if ($version -notmatch ("^" + [regex]::Escape($release) + "\+([0-9a-f]{4})$")) {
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
    if (-not $main.Contains("plugin.GetOptionsPanel = function(self)")) {
        throw "QuickForge must expose its edit control through the plugin options panel."
    }
    if ($main.Contains("runtime.EditButton")) {
        throw "The edit control must not remain permanently visible on the action bar."
    }
    if (-not $main.Contains("bar:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))")) {
        throw "The action-bar window must have a transparent background."
    }
    if (-not $main.Contains("quickslot:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))")) {
        throw "Each Quickslot must have a transparent solid background."
    }
    if (-not $main.Contains("quickslot:SetParent(slotWindow)")) {
        throw "Each Quickslot must be grouped in its own opacity window."
    }
    if (-not $main.Contains("slotWindow:SetOpacity(opacity)")) {
        throw "Edit and lock opacity must be applied per slot, not to the whole bar."
    }
    if ($main.Contains("bar:SetOpacity(")) {
        throw "The parent bar must not fade populated shortcuts."
    }
    if (-not $main.Contains("optionsEditButton.MouseHover = function(sender, args)")) {
        throw "Options-panel help text must appear on button hover."
    }
    if ($main.Contains("optionsDescription")) {
        throw "The options panel must not show persistent explanatory text."
    }

    & $deployScript -PluginDirectory ($pluginDirectory + "\") -BuildMode Release | Out-Null
    [xml]$secondManifest = [System.IO.File]::ReadAllText($manifestPath)
    $secondVersion = $secondManifest.Plugin.Information.Version
    if ($secondVersion -notmatch ("^" + [regex]::Escape($release) + "\+([0-9a-f]{4})$")) {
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
