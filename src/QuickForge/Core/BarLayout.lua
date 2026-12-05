---@class BarLayout.Position
---@field x number Horizontal position in pixels.
---@field y number Vertical position in pixels.

---@class BarLayout.Size
---@field width number Width in pixels.
---@field height number Height in pixels.

---@class BarLayout
local BarLayout = {}

BarLayout.DEFAULT_SLOT_SIZE = 35
BarLayout.DEFAULT_SLOT_SPACING = 0

local function isFiniteNumber(value)
    return type(value) == "number"
        and value == value
        and value ~= math.huge
        and value ~= -math.huge
end

local function assertIntegerAtLeast(value, name, minimum)
    assert(
        isFiniteNumber(value) and value >= minimum and value == math.floor(value),
        name .. " must be a finite integer at least " .. tostring(minimum)
    )
end

local function assertValidDimensions(slotSize, spacing)
    assert(
        isFiniteNumber(slotSize) and slotSize > 0,
        "slotSize must be finite and positive"
    )
    assert(
        isFiniteNumber(spacing) and spacing >= 0,
        "spacing must be finite and non-negative"
    )
end

---Calculates the top-left position of a one-based slot index.
---@param index number One-based slot index.
---@param columns number Number of columns in the bar.
---@param slotSize number Width and height of each slot in pixels.
---@param spacing number Gap between slots in pixels.
---@return BarLayout.Position position Slot position in pixels.
function BarLayout.calculateSlotPosition(index, columns, slotSize, spacing)
    assertIntegerAtLeast(index, "index", 1)
    assertIntegerAtLeast(columns, "columns", 1)
    assertValidDimensions(slotSize, spacing)

    local zeroBasedIndex = index - 1
    local column = zeroBasedIndex % columns
    local row = math.floor(zeroBasedIndex / columns)

    return {
        x = column * (slotSize + spacing),
        y = row * (slotSize + spacing)
    }
end

---Calculates the dimensions of a bar containing the requested slots.
---@param slotCount number Number of slots in the bar.
---@param columns number Maximum number of columns in the bar.
---@param slotSize number Width and height of each slot in pixels.
---@param spacing number Gap between slots in pixels.
---@return BarLayout.Size size Bar dimensions in pixels.
function BarLayout.calculateBarSize(slotCount, columns, slotSize, spacing)
    assertIntegerAtLeast(slotCount, "slotCount", 1)
    assertIntegerAtLeast(columns, "columns", 1)
    assertValidDimensions(slotSize, spacing)

    local rowCount = math.ceil(slotCount / columns)
    local columnCount = math.min(slotCount, columns)

    return {
        width = columnCount * slotSize + (columnCount - 1) * spacing,
        height = rowCount * slotSize + (rowCount - 1) * spacing
    }
end

-- LOTRO import loads this file without consuming a Lua return value.
_G.BarLayout = BarLayout

return BarLayout
