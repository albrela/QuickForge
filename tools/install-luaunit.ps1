[CmdletBinding()]
param(
    [string]$Version = "v3.5"
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$destinationDirectory = Join-Path $repoRoot "tests\vendor"
$destination = Join-Path $destinationDirectory "luaunit.lua"
$tagVersion = $Version -replace '^v', ''
$tag = "LUAUNIT_V$($tagVersion -replace '\.', '_')"
$url = "https://raw.githubusercontent.com/bluebird75/luaunit/$tag/luaunit.lua"

New-Item -ItemType Directory -Force -Path $destinationDirectory | Out-Null
Write-Host "Downloading LuaUnit $Version..."
Invoke-WebRequest -Uri $url -OutFile $destination

if (-not (Test-Path $destination) -or (Get-Item $destination).Length -lt 10000) {
    Remove-Item $destination -ErrorAction SilentlyContinue
    throw "LuaUnit download did not produce a valid file."
}

Write-Host "Installed LuaUnit at $destination"
