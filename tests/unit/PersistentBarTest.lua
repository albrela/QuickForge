local lu = require("tests.vendor.luaunit")
local PersistentBar = require("src.QuickForge.Model.PersistentBar")

---@class TestPersistentBar
TestPersistentBar = {}

---Checks that a missing settings payload creates the current defaults.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testMissingDataCreatesV1Defaults()
    local data = PersistentBar.migrate(nil)

    lu.assertEquals(data.schemaVersion, 1)
    lu.assertEquals(data.position, { x = 100, y = 100 })
    lu.assertNil(data.orientation)
    lu.assertEquals(#data.shortcuts, 12)
end

---Checks that v2 settings migrate safely to the horizontal-only schema.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testV2SettingsMigrateToV1WithoutOrientation()
    local input = {
        schemaVersion = 2,
        position = { x = 320, y = 240 },
        orientation = "vertical",
        shortcuts = {
            { type = 1, data = "skill-a" },
            { type = 2, data = "item-a" },
            nil,
            nil,
            nil,
            nil
        }
    }

    local data, valid = PersistentBar.migrate(input)

    lu.assertTrue(valid)
    lu.assertEquals(data.schemaVersion, 1)
    lu.assertEquals(data.position, input.position)
    lu.assertNil(data.orientation)
    lu.assertEquals(data.shortcuts[1], input.shortcuts[1])
    lu.assertEquals(#data.shortcuts, 12)
end

---Checks that existing v1 settings remain valid without orientation data.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testV1SettingsRemainValid()
    local data, valid = PersistentBar.migrate({
        schemaVersion = 1,
        position = { x = 320, y = 240 },
        shortcuts = {
            { type = 1, data = "skill-a" },
            { type = 2, data = "item-a" }
        }
    })

    lu.assertTrue(valid)
    lu.assertEquals(data.schemaVersion, 1)
    lu.assertEquals(data.position, { x = 320, y = 240 })
    lu.assertNil(data.orientation)
    lu.assertEquals(data.shortcuts[1], { type = 1, data = "skill-a" })
    lu.assertEquals(data.shortcuts[2], { type = 2, data = "item-a" })
    lu.assertEquals(#data.shortcuts, 12)
end

---Checks that invalid stored values fall back to safe defaults.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testInvalidDataFallsBackToDefaults()
    local data = PersistentBar.migrate({
        schemaVersion = 1,
        position = { x = "left", y = -20 },
        shortcuts = {}
    })

    lu.assertEquals(data.schemaVersion, 1)
    lu.assertEquals(data.position, { x = 100, y = 100 })
    lu.assertEquals(#data.shortcuts, 12)
end

---Checks that future schemas are not interpreted as v1 data.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testFutureSchemaReturnsDefaults()
    local data = PersistentBar.migrate({
        schemaVersion = 99,
        position = { x = 500, y = 500 },
        shortcuts = {}
    })

    lu.assertEquals(data.schemaVersion, 1)
    lu.assertEquals(data.position, { x = 100, y = 100 })
end

---Checks that shortcut descriptors describe all twelve slots safely.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testShortcutCaptureAndRestoreDescriptors()
    local shortcuts = {
        { type = 3, data = "one" },
        nil,
        nil,
        nil,
        nil,
        nil
    }

    lu.assertTrue(PersistentBar.isValidShortcutList(shortcuts))
    lu.assertEquals(PersistentBar.normalizeShortcuts(shortcuts)[2].type, 0)
end

---Checks that the first and last Quickslots are captured as descriptors.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testCaptureSerializesTwelveQuickslots()
    local quickslots = {}
    for index = 1, 12 do
        quickslots[index] = {
            GetShortcut = function()
                if index == 1 then
                    return {
                        GetType = function() return 4 end,
                        GetData = function() return "first-skill" end
                    }
                elseif index == 12 then
                    return {
                        GetType = function() return 5 end,
                        GetData = function() return "last-skill" end
                    }
                end
                return {
                    GetType = function() return 0 end,
                    GetData = function() return "" end
                }
            end
        }
    end

    local data = PersistentBar.capture(
        quickslots,
        { x = 410, y = 225 },
        0
    )

    lu.assertEquals(data.schemaVersion, 1)
    lu.assertEquals(data.position, { x = 410, y = 225 })
    lu.assertNil(data.orientation)
    lu.assertEquals(data.shortcuts[1], { type = 4, data = "first-skill" })
    lu.assertEquals(data.shortcuts[2], { type = 0, data = "" })
    lu.assertEquals(data.shortcuts[12], { type = 5, data = "last-skill" })
end

---Checks that shortcut capture accepts LOTRO controls exposed as userdata.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testCaptureShortcutAcceptsUserdataQuickslot()
    local quickslot = newproxy(true)
    local shortcut = newproxy(true)
    getmetatable(quickslot).__index = {
        GetShortcut = function()
            return shortcut
        end
    }
    getmetatable(shortcut).__index = {
        GetType = function()
            return 1
        end,
        GetData = function()
            return "item-data"
        end
    }

    lu.assertEquals(
        PersistentBar.captureShortcut(quickslot, 0),
        { type = 1, data = "item-data" }
    )
end

---Checks that a descriptor is restored into the matching Quickslot.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testRestoreWritesDescriptorToQuickslot()
    local shortcut
    local quickslot = {
        SetShortcut = function(self, value)
            shortcut = value
        end
    }
    local restoredShortcut = {
        type = 7,
        data = "restored-data"
    }

    local factory = function(shortcutType, data)
        return {
            type = shortcutType,
            data = data
        }
    end

    PersistentBar.restoreShortcut(
        quickslot,
        restoredShortcut,
        factory
    )

    lu.assertEquals(shortcut, restoredShortcut)
end

---Checks that PluginData keys contain only LOTRO-safe characters.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testStorageKeyUsesSafeCharacters()
    lu.assertTrue(PersistentBar.isValidStorageKey("QuickForgePersistentBar"))
    lu.assertFalse(PersistentBar.isValidStorageKey("QuickForge.PersistentBar"))
end

---Checks that saved payloads contain only locale-independent string values.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testStoragePayloadUsesStringKeysAndValues()
    local stored, valid = PersistentBar.toStorage({
        schemaVersion = 1,
        position = { x = 410, y = 225 },
        shortcuts = {
            [1] = { type = 4, data = "skill-data" },
            [2] = { type = 0, data = "" },
            [12] = { type = 5, data = "last-skill" }
        }
    })

    lu.assertTrue(valid)
    lu.assertEquals(stored.schemaVersion, "1")
    lu.assertEquals(stored.position, { x = "410", y = "225" })
    lu.assertNil(stored.orientation)
    lu.assertEquals(stored.shortcuts["1"], { type = "4", data = "skill-data" })
    lu.assertEquals(
        stored.shortcuts["12"],
        { type = "5", data = "last-skill" }
    )
    lu.assertEquals(stored.shortcuts[1], nil)
end

---Checks that string-only PluginData values decode to the runtime schema.
---@param self TestPersistentBar
---@return nil
function TestPersistentBar:testStoragePayloadDecodesToRuntimeValues()
    local decoded = PersistentBar.fromStorage({
        schemaVersion = "1",
        position = { x = "410", y = "225" },
        shortcuts = {
            ["1"] = { type = "4", data = "skill-data" },
            ["2"] = { type = "0", data = "" },
            ["12"] = { type = "5", data = "last-skill" }
        }
    })
    local data, valid = PersistentBar.migrate(decoded)

    lu.assertTrue(valid)
    lu.assertEquals(data.schemaVersion, 1)
    lu.assertEquals(data.position, { x = 410, y = 225 })
    lu.assertNil(data.orientation)
    lu.assertEquals(data.shortcuts[1], { type = 4, data = "skill-data" })
    lu.assertEquals(data.shortcuts[2], { type = 0, data = "" })
    lu.assertEquals(data.shortcuts[12], { type = 5, data = "last-skill" })
end
