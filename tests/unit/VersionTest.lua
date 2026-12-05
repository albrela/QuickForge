local lu = require("tests.vendor.luaunit")
local Version = require("src.QuickForge.Version")

---@class TestQuickForgeVersion
TestQuickForgeVersion = {}

---Checks that source and deployed version markers share the central release.
---@param self TestQuickForgeVersion
---@return nil
function TestQuickForgeVersion:testBuildMarkerUsesCentralRelease()
    lu.assertEquals(Version.RELEASE, "0.1.0")
    lu.assertEquals(Version.getBuildMarker(), "0.1.0+BUILD_ID")
end

---Checks that deployment builds append the time-based build identifier.
---@param self TestQuickForgeVersion
---@return nil
function TestQuickForgeVersion:testFormatCreatesFullBuildVersion()
    lu.assertEquals(Version.format("123a"), "0.1.0+123a")
end

---Checks that the plugin description is sourced from the central metadata.
---@param self TestQuickForgeVersion
---@return nil
function TestQuickForgeVersion:testDescriptionUsesCentralMetadata()
    lu.assertEquals(
        Version.DESCRIPTION,
        "Persistent action bar manager for LOTRO."
    )
end
