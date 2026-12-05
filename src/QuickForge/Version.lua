---@class QuickForge.Version
local Version = {}

Version.RELEASE = "0.1.0"
Version.BUILD_MARKER = "BUILD_ID"
Version.DESCRIPTION = "Persistent action bar manager for LOTRO."

---Returns the source build version marker.
---@return string marker Release and build marker in plugin-version form.
function Version.getBuildMarker()
    return Version.RELEASE .. "+" .. Version.BUILD_MARKER
end

---Formats a deployed build version.
---@param buildId string Four-character hexadecimal build identifier.
---@return string version Full plugin version.
function Version.format(buildId)
    return Version.RELEASE .. "+" .. buildId
end

_G.QuickForgeVersion = Version

return Version
