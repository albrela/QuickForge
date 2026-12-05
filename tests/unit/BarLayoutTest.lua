local lu = require("tests.vendor.luaunit")
local BarLayout = require("src.QuickForge.Core.BarLayout")
local PersistentBar = require("src.QuickForge.Model.PersistentBar")

---@class TestBarLayout
TestBarLayout = {}

---Checks that the first slot is positioned at the origin.
---@param self TestBarLayout
---@return nil
function TestBarLayout:testFirstSlotStartsAtOrigin()
    local position = BarLayout.calculateSlotPosition(1, 6, 36, 2)
    lu.assertEquals(position, { x = 0, y = 0 })
end

---Checks that horizontal slot positions include the configured spacing.
---@param self TestBarLayout
---@return nil
function TestBarLayout:testSecondSlotIncludesSpacing()
    local position = BarLayout.calculateSlotPosition(2, 6, 36, 2)
    lu.assertEquals(position, { x = 38, y = 0 })
end

---Checks that a slot after the column limit starts a new row.
---@param self TestBarLayout
---@return nil
function TestBarLayout:testNextRowStartsAfterColumnLimit()
    local position = BarLayout.calculateSlotPosition(7, 6, 36, 2)
    lu.assertEquals(position, { x = 0, y = 38 })
end

---Checks the dimensions of the twelve-slot, single-row comparison bar.
---@param self TestBarLayout
---@return nil
function TestBarLayout:testComparisonBarHasTwelveSlotsInOneRow()
    local size = BarLayout.calculateBarSize(
        PersistentBar.SLOT_COUNT,
        PersistentBar.SLOT_COUNT,
        BarLayout.DEFAULT_SLOT_SIZE,
        BarLayout.DEFAULT_SLOT_SPACING
    )
    lu.assertEquals(size, { width = 420, height = 35 })
end

function TestBarLayout:testRejectsFractionalIndicesAndCounts()
    local validIndex = pcall(function()
        BarLayout.calculateSlotPosition(1.5, 6, 36, 2)
    end)
    local validColumns = pcall(function()
        BarLayout.calculateSlotPosition(1, 2.5, 36, 2)
    end)
    local validSlotCount = pcall(function()
        BarLayout.calculateBarSize(1.5, 6, 36, 2)
    end)

    lu.assertFalse(validIndex)
    lu.assertFalse(validColumns)
    lu.assertFalse(validSlotCount)
end

function TestBarLayout:testRejectsInfiniteValues()
    local validIndex = pcall(function()
        BarLayout.calculateSlotPosition(math.huge, 6, 36, 2)
    end)
    local validSlotSize = pcall(function()
        BarLayout.calculateBarSize(6, 6, math.huge, 2)
    end)
    local validSpacing = pcall(function()
        BarLayout.calculateBarSize(6, 6, 36, math.huge)
    end)

    lu.assertFalse(validIndex)
    lu.assertFalse(validSlotSize)
    lu.assertFalse(validSpacing)
end
