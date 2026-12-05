---@class QuickForge.PersistentBar.Position
---@field x number Horizontal screen position.
---@field y number Vertical screen position.

---@class QuickForge.PersistentBar.Shortcut
---@field type number LOTRO ShortcutType value.
---@field data string LOTRO shortcut data.

---@class QuickForge.PersistentBar
---@field schemaVersion number Settings schema version.
---@field position QuickForge.PersistentBar.Position Bar position.
---@field shortcuts QuickForge.PersistentBar.Shortcut[] Slot shortcut descriptors.

---@class PersistentBar
local PersistentBar = {}

PersistentBar.CURRENT_SCHEMA_VERSION = 1
PersistentBar.SLOT_COUNT = 12

---Returns whether a PluginData key contains only LOTRO-safe characters.
---@param key any Candidate PluginData key.
---@return boolean valid Whether the key is alphanumeric and non-empty.
function PersistentBar.isValidStorageKey(key)
    if type(key) ~= "string" or key == "" then
        return false
    end
    return string.match(key, "^[%a%d]+$") ~= nil
end

---Returns whether a value is a finite Lua number.
---@param value any Value to inspect.
---@return boolean valid Whether the value is a finite number.
local function isFiniteNumber(value)
    return type(value) == "number"
        and value == value
        and value ~= math.huge
        and value ~= -math.huge
end

---Parses an integer stored as either a number or a decimal-free string.
---@param value any Stored numeric value.
---@return number|nil number Parsed value, or nil when invalid.
local function parseStoredInteger(value)
    if isFiniteNumber(value) then
        if value == math.floor(value) then
            return value
        end
        return nil
    end
    if type(value) ~= "string" or string.match(value, "^%-?%d+$") == nil then
        return nil
    end

    local parsed = tonumber(value)
    if isFiniteNumber(parsed) then
        return parsed
    end
    return nil
end

---Creates a fresh current-schema settings payload.
---@return QuickForge.PersistentBar data Fresh settings.
function PersistentBar.createDefaults()
    local shortcuts = {}
    for index = 1, PersistentBar.SLOT_COUNT do
        shortcuts[index] = { type = 0, data = "" }
    end

    return {
        schemaVersion = PersistentBar.CURRENT_SCHEMA_VERSION,
        position = { x = 100, y = 100 },
        shortcuts = shortcuts
    }
end

---Returns whether a shortcut descriptor is valid.
---@param shortcut any Candidate shortcut descriptor.
---@return boolean valid Whether the descriptor can be stored.
function PersistentBar.isValidShortcut(shortcut)
    if type(shortcut) ~= "table" then
        return false
    end
    if not isFiniteNumber(shortcut.type)
        or shortcut.type < 0
        or shortcut.type ~= math.floor(shortcut.type) then
        return false
    end
    if shortcut.type == 0 then
        return true
    end
    return type(shortcut.data) == "string"
end

---Normalizes a list to exactly twelve valid or empty slot descriptors.
---@param shortcuts any Candidate shortcut list.
---@return QuickForge.PersistentBar.Shortcut[] normalized Normalized slot list.
function PersistentBar.normalizeShortcuts(shortcuts)
    local normalized = {}
    for index = 1, PersistentBar.SLOT_COUNT do
        local shortcut = type(shortcuts) == "table" and shortcuts[index] or nil
        if PersistentBar.isValidShortcut(shortcut) then
            if shortcut.type == 0 then
                normalized[index] = { type = 0, data = "" }
            else
                normalized[index] = {
                    type = shortcut.type,
                    data = shortcut.data
                }
            end
        else
            normalized[index] = { type = 0, data = "" }
        end
    end
    return normalized
end

---Returns whether a shortcut list is structurally safe.
---@param shortcuts any Candidate shortcut list.
---@return boolean valid Whether the list contains at most twelve usable entries.
function PersistentBar.isValidShortcutList(shortcuts)
    if type(shortcuts) ~= "table" then
        return false
    end
    for index = 1, PersistentBar.SLOT_COUNT do
        local shortcut = shortcuts[index]
        if shortcut ~= nil and not PersistentBar.isValidShortcut(shortcut) then
            return false
        end
    end
    return true
end

---Validates a complete v1 settings payload.
---@param data any Candidate settings payload.
---@return QuickForge.PersistentBar normalized Normalized settings.
---@return boolean valid Whether the candidate was valid v2 settings.
function PersistentBar.validate(data)
    if type(data) ~= "table"
        or data.schemaVersion ~= PersistentBar.CURRENT_SCHEMA_VERSION
        or type(data.position) ~= "table"
        or not isFiniteNumber(data.position.x)
        or not isFiniteNumber(data.position.y)
        or data.position.x < 0
        or data.position.y < 0
        or not PersistentBar.isValidShortcutList(data.shortcuts) then
        return PersistentBar.createDefaults(), false
    end

    return {
        schemaVersion = PersistentBar.CURRENT_SCHEMA_VERSION,
        position = {
            x = math.floor(data.position.x),
            y = math.floor(data.position.y)
        },
        shortcuts = PersistentBar.normalizeShortcuts(data.shortcuts)
    }, true
end

---Converts runtime settings to a PluginData-safe, string-only table.
---@param data any Runtime settings payload.
---@return table|nil stored Locale-safe settings, or nil when invalid.
---@return boolean valid Whether the runtime payload was valid.
function PersistentBar.toStorage(data)
    local normalized, valid = PersistentBar.validate(data)
    if not valid then
        return nil, false
    end

    local shortcuts = {}
    for index = 1, PersistentBar.SLOT_COUNT do
        local shortcut = normalized.shortcuts[index]
        shortcuts[tostring(index)] = {
            type = tostring(shortcut.type),
            data = shortcut.data
        }
    end

    return {
        schemaVersion = tostring(normalized.schemaVersion),
        position = {
            x = tostring(normalized.position.x),
            y = tostring(normalized.position.y)
        },
        shortcuts = shortcuts
    }, true
end

---Converts PluginData values back to the runtime settings schema.
---@param data any Stored settings payload.
---@return table|nil runtime Runtime-shaped payload, or nil for non-tables.
function PersistentBar.fromStorage(data)
    if type(data) ~= "table" then
        return nil
    end

    local storedPosition = data.position
    local position = {}
    if type(storedPosition) == "table" then
        position.x = parseStoredInteger(storedPosition.x)
        position.y = parseStoredInteger(storedPosition.y)
    end

    local shortcuts = {}
    if type(data.shortcuts) == "table" then
        for index = 1, PersistentBar.SLOT_COUNT do
            local shortcut = data.shortcuts[tostring(index)]
                or data.shortcuts[index]
            if type(shortcut) == "table" then
                shortcuts[index] = {
                    type = parseStoredInteger(shortcut.type),
                    data = shortcut.data
                }
            end
        end
    end

    return {
        schemaVersion = parseStoredInteger(data.schemaVersion),
        position = position,
        shortcuts = shortcuts
    }
end

---Migrates a stored payload to the current schema or returns defaults.
---@param data any Stored settings payload.
---@return QuickForge.PersistentBar data Current validated settings.
---@return boolean valid Whether data was valid or migrated successfully.
function PersistentBar.migrate(data)
    local candidate = data
    if type(data) == "table" and data.schemaVersion == 2 then
        candidate = {
            schemaVersion = 1,
            position = data.position,
            shortcuts = data.shortcuts
        }
    end

    local normalized, valid = PersistentBar.validate(candidate)
    if valid then
        return normalized, true
    end
    return PersistentBar.createDefaults(), false
end

---Captures a LOTRO shortcut from a Quickslot.
---@param quickslot table|userdata LOTRO Quickslot to inspect.
---@param undefinedType number LOTRO Undefined ShortcutType value.
---@return QuickForge.PersistentBar.Shortcut|nil shortcut Captured descriptor.
function PersistentBar.captureShortcut(quickslot, undefinedType)
    local quickslotType = type(quickslot)
    if (quickslotType ~= "table" and quickslotType ~= "userdata")
        or type(quickslot.GetShortcut) ~= "function" then
        return nil
    end

    local shortcut = quickslot:GetShortcut()
    if shortcut == nil
        or type(shortcut.GetType) ~= "function"
        or type(shortcut.GetData) ~= "function" then
        return nil
    end

    local shortcutType = shortcut:GetType()
    local data = shortcut:GetData()
    if shortcutType == undefinedType or type(data) ~= "string" then
        return nil
    end
    if not isFiniteNumber(shortcutType) then
        return nil
    end

    return {
        type = shortcutType,
        data = data
    }
end

---Captures all Quickslots and the bar's current position.
---@param quickslots table[] LOTRO Quickslot array.
---@param position QuickForge.PersistentBar.Position Bar position.
---@param undefinedType number LOTRO Undefined ShortcutType value.
---@return QuickForge.PersistentBar data Settings payload.
function PersistentBar.capture(quickslots, position, undefinedType)
    local shortcuts = {}
    for index = 1, PersistentBar.SLOT_COUNT do
        shortcuts[index] = PersistentBar.captureShortcut(
            quickslots[index],
            undefinedType
        )
    end

    return {
        schemaVersion = PersistentBar.CURRENT_SCHEMA_VERSION,
        position = {
            x = position.x,
            y = position.y
        },
        shortcuts = PersistentBar.normalizeShortcuts(shortcuts)
    }
end

---Restores one descriptor onto a LOTRO Quickslot.
---@param quickslot table LOTRO Quickslot to update.
---@param shortcut QuickForge.PersistentBar.Shortcut|nil Descriptor to restore.
---@param createShortcut fun(shortcutType:number,data:any):table LOTRO Shortcut factory.
---@return nil
function PersistentBar.restoreShortcut(quickslot, shortcut, createShortcut)
    if shortcut == nil or not PersistentBar.isValidShortcut(shortcut) then
        quickslot:SetShortcut(createShortcut(0, ""))
        return
    end

    quickslot:SetShortcut(createShortcut(shortcut.type, shortcut.data))
end

_G.PersistentBar = PersistentBar

return PersistentBar
