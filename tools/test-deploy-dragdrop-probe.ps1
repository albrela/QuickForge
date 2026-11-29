$ErrorActionPreference = "Stop"
$testRoot = Join-Path $env:TEMP ("DragDropProbeDeployTest-" + [Guid]::NewGuid().ToString("N"))
$pluginDirectory = Join-Path $testRoot "Plugins\DragDropProbe"
$unsafeDirectory = Join-Path $testRoot "Plugins\Unsafe"
$deployScript = Join-Path $PSScriptRoot "deploy-dragdrop-probe.ps1"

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
        throw "Probe deployment accepted a target outside Plugins\DragDropProbe."
    }
    if (-not (Test-Path -LiteralPath $sentinelPath)) {
        throw "Probe deployment deleted data in a rejected target directory."
    }

    & $deployScript -PluginDirectory $pluginDirectory | Out-Null

    $manifestPath = Join-Path $pluginDirectory "DragDropProbe.plugin"
    $mainPath = Join-Path $pluginDirectory "Main.lua"
    if (-not (Test-Path -LiteralPath $manifestPath)) {
        throw "Probe deployment did not include DragDropProbe.plugin."
    }
    if (-not (Test-Path -LiteralPath $mainPath)) {
        throw "Probe deployment did not include Main.lua."
    }
    if (Test-Path -LiteralPath (Join-Path $pluginDirectory "README.md")) {
        throw "Probe deployment must not include development instructions."
    }

    [xml]$manifest = [System.IO.File]::ReadAllText($manifestPath)
    if ($manifest.Plugin.Package -ne "DragDropProbe.Main") {
        throw "Probe manifest has an unexpected package: $($manifest.Plugin.Package)"
    }

    $main = [System.IO.File]::ReadAllText($mainPath)
    if (-not $main.Contains("_G.DragDropProbeRuntime")) {
        throw "Probe controls must be retained in the global runtime registry."
    }

    Write-Host "DragDropProbe deployment tests passed."
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
