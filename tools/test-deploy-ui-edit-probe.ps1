$ErrorActionPreference = "Stop"
$testRoot = Join-Path $env:TEMP ("UiEditProbeDeployTest-" + [Guid]::NewGuid().ToString("N"))
$pluginDirectory = Join-Path $testRoot "Plugins\UiEditProbe"
$unsafeDirectory = Join-Path $testRoot "Plugins\Unsafe"
$deployScript = Join-Path $PSScriptRoot "deploy-ui-edit-probe.ps1"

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
        throw "Probe deployment accepted a target outside Plugins\UiEditProbe."
    }
    if (-not (Test-Path -LiteralPath $sentinelPath)) {
        throw "Probe deployment deleted data in a rejected target directory."
    }

    & $deployScript -PluginDirectory $pluginDirectory | Out-Null

    $manifestPath = Join-Path $pluginDirectory "UiEditProbe.plugin"
    $mainPath = Join-Path $pluginDirectory "Main.lua"
    if (-not (Test-Path -LiteralPath $manifestPath)) {
        throw "Probe deployment did not include UiEditProbe.plugin."
    }
    if (-not (Test-Path -LiteralPath $mainPath)) {
        throw "Probe deployment did not include Main.lua."
    }
    if (Test-Path -LiteralPath (Join-Path $pluginDirectory "README.md")) {
        throw "Probe deployment must not include development instructions."
    }

    [xml]$manifest = [System.IO.File]::ReadAllText($manifestPath)
    if ($manifest.Plugin.Package -ne "UiEditProbe.Main") {
        throw "Probe manifest has an unexpected package: $($manifest.Plugin.Package)"
    }

    $main = [System.IO.File]::ReadAllText($mainPath)
    if (-not $main.Contains("_G.UiEditProbeRuntime")) {
        throw "Probe controls must be retained in the global runtime registry."
    }
    if (-not $main.Contains("Turbine.UI.Lotro.LotroUI.IsEnabled(element)")) {
        throw "Probe must report backpack state using LotroUI.IsEnabled."
    }
    if (-not $main.Contains('AddCommand("uieditprobe", command)')) {
        throw "Probe must register the /uieditprobe report command."
    }
    if (-not $main.Contains("window.Activated = function(sender, args)")) {
        throw "Probe must log when its windows become foreground."
    }
    if (-not $main.Contains("window.Deactivated = function(sender, args)")) {
        throw "Probe must log when its windows leave foreground."
    }
    if (-not $main.Contains("window:GetZOrder()")) {
        throw "Probe must report live Z-order."
    }
    if ($main.Contains("window:SetZOrder(100)")) {
        throw "Probe must use the runtime's default Z-order."
    }

    Write-Host "UiEditProbe deployment tests passed."
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
