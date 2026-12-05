$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$packageScript = Join-Path $PSScriptRoot "package.ps1"
$testRoot = Join-Path $env:TEMP ("QuickForgePackageTest-" + [Guid]::NewGuid().ToString("N"))
$outputDirectory = Join-Path $testRoot "dist"
$extractDirectory = Join-Path $testRoot "extracted"

try {
    if (-not (Test-Path -LiteralPath $packageScript)) {
        throw "Release packaging script is missing."
    }

    & $packageScript -OutputDirectory $outputDirectory | Out-Null

    $versionPath = Join-Path $repoRoot "src\QuickForge\Version.lua"
    $versionSource = [System.IO.File]::ReadAllText($versionPath)
    if ($versionSource -notmatch 'RELEASE\s*=\s*"([0-9]+\.[0-9]+\.[0-9]+)"') {
        throw "Central release version is invalid."
    }
    $release = $Matches[1]
    $archivePath = Join-Path $outputDirectory ("QuickForge-" + $release + ".zip")
    if (-not (Test-Path -LiteralPath $archivePath)) {
        throw "Package archive was not created: $archivePath"
    }

    Expand-Archive -LiteralPath $archivePath -DestinationPath $extractDirectory
    $pluginDirectory = Join-Path $extractDirectory "QuickForge"
    $manifestPath = Join-Path $pluginDirectory "QuickForge.plugin"
    $mainPath = Join-Path $pluginDirectory "Main.lua"
    $packagedVersionPath = Join-Path $pluginDirectory "Version.lua"
    $installPath = Join-Path $pluginDirectory "INSTALL.md"
    $licensePath = Join-Path $pluginDirectory "LICENSE"

    foreach ($requiredPath in @(
        $manifestPath,
        $mainPath,
        $packagedVersionPath,
        $installPath,
        $licensePath
    )) {
        if (-not (Test-Path -LiteralPath $requiredPath)) {
            throw "Package is missing required file: $requiredPath"
        }
    }

    [xml]$manifest = [System.IO.File]::ReadAllText($manifestPath)
    if ($manifest.Plugin.Package -ne "QuickForge.Main") {
        throw "Package manifest has an unexpected entry point."
    }
    if ($manifest.Plugin.Information.Version -notmatch (
        "^" + [regex]::Escape($release) + "\+([0-9a-f]{4})$"
    )) {
        throw "Package manifest version is not a release build version."
    }
    $buildId = $Matches[1]

    $packagedVersion = [System.IO.File]::ReadAllText($packagedVersionPath)
    if (-not $packagedVersion.Contains(
        ('Version.BUILD_MARKER = "' + $buildId + '"')
    )) {
        throw "Version.lua build marker does not match the package manifest."
    }
    $main = [System.IO.File]::ReadAllText($mainPath)
    if (-not $main.Contains("local DEV_LOGGING = false")) {
        throw "Release package must suppress development diagnostics."
    }
    if ($main.Contains("local DEV_LOGGING = true")) {
        throw "Release package still enables development diagnostics."
    }

    $unexpectedContent = Get-ChildItem -LiteralPath $pluginDirectory -Recurse -File |
        Where-Object {
            $_.FullName -match '[\\/]((tests)|(tools)|(docs))([\\/]|$)'
        }
    if ($unexpectedContent) {
        throw "Package must not contain repository tests, tools, or docs."
    }

    Write-Host "Release package tests passed: $archivePath"
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
