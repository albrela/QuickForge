[CmdletBinding()]
param(
    [string]$LuaCommand = "lua"
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$luaUnit = Join-Path $repoRoot "tests\vendor\luaunit.lua"

if (-not (Test-Path $luaUnit)) {
    throw "LuaUnit is missing. Run .\tools\install-luaunit.ps1 first."
}

Push-Location $repoRoot
try {
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $version = & $LuaCommand -v 2>&1 | Out-String
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Could not execute '$LuaCommand'. Install Lua 5.1 and ensure it is on PATH."
    }
    if ($version -notmatch "Lua 5\.1") {
        throw "QuickForge tests require Lua 5.1. Found: $($version.Trim())"
    }

    & $LuaCommand "tests\run.lua"
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }

    & (Join-Path $PSScriptRoot "test-deploy.ps1")
    & (Join-Path $PSScriptRoot "test-deploy-dragdrop-probe.ps1")
    & (Join-Path $PSScriptRoot "test-deploy-ui-edit-probe.ps1")
    & (Join-Path $PSScriptRoot "test-package.ps1")
}
finally {
    Pop-Location
}
