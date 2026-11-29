import "Turbine"
import "Turbine.UI"
import "Turbine.UI.Lotro"
import "QuickForge.Core.BarLayout"
import "QuickForge.Core.ShortcutMove"

local DEV_LOGGING = true
local BUILD_VERSION = "0.0.1+BUILD_ID"

local SLOT_COUNT = 6
local COLUMNS = 6
local SLOT_SIZE = 36
local SLOT_SPACING = 2

local runtime = _G.QuickForgeRuntime or {}
_G.QuickForgeRuntime = runtime

---Writes a diagnostic message when development logging is enabled.
---@param message any Message to write to the LOTRO shell.
---@return nil
local function log(message)
    if DEV_LOGGING then
        Turbine.Shell.WriteLine("[QuickForge] " .. tostring(message))
    end
end

local function describeEventArgs(args)
    if type(args) ~= "table" then
        return type(args)
    end

    local fields = {}
    for key, value in pairs(args) do
        fields[#fields + 1] = tostring(key) .. ":" .. type(value)
    end
    return table.concat(fields, ",")
end

local function getDropSuccess(args)
    if type(args) ~= "table" then
        return "unavailable"
    end

    local dragDropInfo = args.DragDropInfo
    local infoType = type(dragDropInfo)
    if infoType ~= "table" and infoType ~= "userdata" then
        return "unavailable"
    end
    if type(dragDropInfo.IsSuccessful) ~= "function" then
        return "unavailable"
    end

    return tostring(dragDropInfo:IsSuccessful())
end

log("Hello Bar loading")

local size = BarLayout.calculateBarSize(
    SLOT_COUNT,
    COLUMNS,
    SLOT_SIZE,
    SLOT_SPACING
)

runtime.Quickslots = {}

local bar = Turbine.UI.Window()
runtime.Bar = bar
bar:SetPosition(100, 100)
bar:SetSize(size.width, size.height)
bar:SetZOrder(100)
bar:SetVisible(true)

local quickslots = runtime.Quickslots

local function createEmptyShortcut()
    return Turbine.UI.Lotro.Shortcut(
        Turbine.UI.Lotro.ShortcutType.Undefined,
        ""
    )
end

for index = 1, SLOT_COUNT do
    local position = BarLayout.calculateSlotPosition(
        index,
        COLUMNS,
        SLOT_SIZE,
        SLOT_SPACING
    )
    log("Creating Quickslot " .. tostring(index) ..
        " at " .. tostring(position.x) .. "," .. tostring(position.y))
    local quickslot = Turbine.UI.Lotro.Quickslot()
    quickslot:SetParent(bar)
    quickslot:SetPosition(position.x, position.y)
    quickslot:SetSize(SLOT_SIZE, SLOT_SIZE)
    quickslot:SetAllowDrop(true)
    quickslot.MouseDown = function(sender, args)
        ShortcutMove.onMouseDown(sender)
        log("Quickslot " .. tostring(index) .. " mouse down; source candidate tracked")
    end
    quickslot.DragStart = function(sender, args)
        log("Quickslot " .. tostring(index) ..
            " drag start; args=" .. describeEventArgs(args))
    end
    quickslot.MouseUp = function(sender, args)
        local cleared = ShortcutMove.onMouseUp(
            sender,
            args,
            createEmptyShortcut
        )
        log("Quickslot " .. tostring(index) ..
            " mouse up; button=" .. tostring(args.Button) ..
            "; source cleared after release=" .. tostring(cleared))
    end
    quickslot.DragEnter = function(sender, args)
        local restored = ShortcutMove.onDragEnter(sender)
        log("Quickslot " .. tostring(index) ..
            " drag enter; returned to source=" .. tostring(restored))
    end
    quickslot.DragLeave = function(sender, args)
        local tracked = ShortcutMove.onDragLeave(
            sender,
            args
        )
        log("Quickslot " .. tostring(index) ..
            " drag leave; tracked source pending release=" .. tostring(tracked) ..
            "; args=" .. describeEventArgs(args) ..
            "; drop successful=" .. getDropSuccess(args))
    end
    quickslot.DragDrop = function(sender, args)
        local accepted = ShortcutMove.onDragDrop(
            sender,
            args,
            createEmptyShortcut
        )
        log("Quickslot " .. tostring(index) ..
            " drag drop; accepted=" .. tostring(accepted) ..
            "; successful=" .. getDropSuccess(args))
    end
    quickslot:SetShortcut(createEmptyShortcut())
    quickslot:SetVisible(true)
    quickslots[index] = quickslot
end

log("Loaded " .. BUILD_VERSION .. ": Hello Bar with " ..
    tostring(SLOT_COUNT) .. " Quickslots.")
