import "Turbine"
import "Turbine.UI"
import "Turbine.UI.Lotro"

local SLOT_COUNT = 3
local SLOT_SIZE = 36
local SLOT_SPACING = 2

local runtime = _G.DragDropProbeRuntime or {}
_G.DragDropProbeRuntime = runtime
runtime.Quickslots = {}

local function log(message)
    Turbine.Shell.WriteLine("[DragDropProbe] " .. tostring(message))
end

local function describe(value)
    local valueType = type(value)
    local fields = {}

    if valueType == "table" then
        for key, entry in pairs(value) do
            fields[#fields + 1] = tostring(key) .. ":" .. type(entry)
        end
    elseif valueType == "userdata" then
        local metatable = getmetatable(value)
        if type(metatable) == "table" then
            for key, entry in pairs(metatable) do
                fields[#fields + 1] = tostring(key) .. ":" .. type(entry)
            end
        elseif metatable ~= nil then
            fields[#fields + 1] = "metatable:" .. type(metatable)
        end
    end

    table.sort(fields)
    return valueType .. "[" .. table.concat(fields, ",") .. "]"
end

local function describeWrapped(value)
    if type(value) == "table" and value.__implementation ~= nil then
        return describe(value) ..
            "; implementation=" .. describe(value.__implementation)
    end
    return describe(value)
end

local function logEvent(slotNumber, eventName, args)
    log("slot " .. tostring(slotNumber) .. " " .. eventName ..
        "; args=" .. describe(args))
end

log("Turbine.UI.Display API=" .. describe(Turbine.UI.Display))
log("Turbine.UI.DragDropInfo API=" .. describe(Turbine.UI.DragDropInfo))
log("Turbine.UI.Lotro.DragDropInfo API=" ..
    describe(Turbine.UI.Lotro.DragDropInfo))
log("Turbine.UI.Lotro.LotroUI API=" ..
    describe(Turbine.UI.Lotro.LotroUI))
log("Turbine.UI.Lotro.Quickslot API=" ..
    describe(Turbine.UI.Lotro.Quickslot))

local window = Turbine.UI.Window()
runtime.Window = window
window:SetPosition(100, 150)
window:SetSize(240, SLOT_SIZE + 24)
window:SetBackColor(Turbine.UI.Color(0.9, 0.12, 0.12, 0.12))
window:SetZOrder(101)
window:SetVisible(true)

window.MouseDown = function(sender, args)
    log("window MouseDown; args=" .. describe(args))
end
window.MouseUp = function(sender, args)
    log("window MouseUp; args=" .. describe(args))
end
window.MouseClick = function(sender, args)
    log("window MouseClick; args=" .. describe(args))
end

local title = Turbine.UI.Label()
runtime.Title = title
title:SetParent(window)
title:SetPosition(0, SLOT_SIZE)
title:SetSize(240, 24)
title:SetText("DragStart probe: Cancel / Handled / baseline")
title:SetForeColor(Turbine.UI.Color(1, 1, 1, 1))
title:SetVisible(true)

local emptyShortcut = Turbine.UI.Lotro.Shortcut(
    Turbine.UI.Lotro.ShortcutType.Undefined,
    ""
)

for index = 1, SLOT_COUNT do
    local quickslot = Turbine.UI.Lotro.Quickslot()
    runtime.Quickslots[index] = quickslot
    quickslot:SetParent(window)
    quickslot:SetPosition((index - 1) * (SLOT_SIZE + SLOT_SPACING), 0)
    quickslot:SetSize(SLOT_SIZE, SLOT_SIZE)
    quickslot:SetAllowDrop(true)
    quickslot:SetShortcut(emptyShortcut)
    quickslot:SetVisible(true)

    quickslot.MouseDown = function(sender, args)
        logEvent(index, "MouseDown", args)
    end
    quickslot.MouseUp = function(sender, args)
        logEvent(index, "MouseUp", args)
    end
    quickslot.MouseClick = function(sender, args)
        logEvent(index, "MouseClick", args)
    end
    ---Tests whether DragStart cancellation fields prevent native slot drags.
    ---@param sender table The Quickslot starting the drag.
    ---@param args table The DragStart event arguments.
    ---@return nil
    quickslot.DragStart = function(sender, args)
        logEvent(index, "DragStart", args)
        if index == 1 then
            args.Cancel = true
            log("slot 1 set args.Cancel=true")
        elseif index == 2 then
            args.Handled = true
            log("slot 2 set args.Handled=true")
        else
            log("slot 3 baseline; no cancellation field set")
        end
    end
    quickslot.DragEnter = function(sender, args)
        logEvent(index, "DragEnter", args)
    end
    quickslot.DragLeave = function(sender, args)
        logEvent(index, "DragLeave", args)
    end
    quickslot.DragDrop = function(sender, args)
        logEvent(index, "DragDrop", args)

        local dragDropInfo = args and args.DragDropInfo
        if dragDropInfo == nil then
            log("slot " .. tostring(index) .. " DragDropInfo unavailable")
            return
        end

        log("DragDropInfo=" .. describeWrapped(dragDropInfo))
        local shortcut = dragDropInfo:GetShortcut()
        log("GetShortcut=" .. describeWrapped(shortcut) ..
            "; value=" .. tostring(shortcut))
        log("IsSuccessful before=" .. tostring(dragDropInfo:IsSuccessful()))
        dragDropInfo:SetSuccessful(true)
        log("IsSuccessful after=" .. tostring(dragDropInfo:IsSuccessful()))
    end
end

log("DragStart cancellation probe loaded; slot 1 tests Cancel, slot 2 " ..
    "tests Handled, and slot 3 is a baseline. It never clears source " ..
    "shortcuts. Window is below QuickForge at 100,150.")
