import "Turbine"
import "Turbine.UI"
import "Turbine.UI.Lotro"

local runtime = _G.UiEditProbeRuntime or {}
_G.UiEditProbeRuntime = runtime
runtime.Windows = {}

---Writes a diagnostic message to the LOTRO shell.
---@param message any Diagnostic message.
---@return nil
local function log(message)
    Turbine.Shell.WriteLine("[UiEditProbe] " .. tostring(message))
end

---Describes members exposed by a runtime API object.
---@param value any API object to inspect.
---@return string description Sorted member names and value types.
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

---Logs the new position of a probe window.
---@param sender any LOTRO window raising PositionChanged.
---@param args any LOTRO position event arguments.
---@return nil
local function logPosition(sender, args)
    local left, top = sender:GetPosition()
    log("PositionChanged x=" .. tostring(left) .. ", y=" .. tostring(top))
end

---Logs focus, visibility, and stacking state for a probe window.
---@param name string Probe window name.
---@param eventName string Event or sampling label.
---@param window any LOTRO window to inspect.
---@return nil
local function logWindowState(name, eventName, window)
    log(name .. " " .. eventName ..
        " zOrder=" .. tostring(window:GetZOrder()) ..
        "; hasFocus=" .. tostring(window:HasFocus()) ..
        "; visible=" .. tostring(window:IsVisible()))
end

---Logs the current state of all retained probe windows.
---@return nil
local function reportWindowStates()
    for name, window in pairs(runtime.Windows) do
        logWindowState(name, "state", window)
    end
end

---Logs LOTRO's enabled state for each backpack UI element.
---@return nil
local function reportBackpackStates()
    local backpackNames = {
        "Backpack1",
        "Backpack2",
        "Backpack3",
        "Backpack4",
        "Backpack5",
        "Backpack6"
    }

    for _, name in ipairs(backpackNames) do
        local element = Turbine.UI.Lotro.LotroUIElement[name]
        if type(element) == "number" then
            local enabled = Turbine.UI.Lotro.LotroUI.IsEnabled(element)
            log(name .. " enabled=" .. tostring(enabled) ..
                " element=" .. tostring(element))
        else
            log(name .. " unavailable; value type=" .. type(element))
        end
    end
end

---Registers a shell command for sampling backpack UI states on demand.
---@return nil
local function registerBackpackProbeCommand()
    if runtime.BackpackProbeCommand ~= nil then
        Turbine.Shell.RemoveCommand(runtime.BackpackProbeCommand)
    end

    local command = Turbine.ShellCommand()

    ---Reports the current enabled state of LOTRO's backpack UI elements.
    ---@param ... any Arguments supplied by the LOTRO shell.
    ---@return nil
    command.Execute = function(...)
        reportWindowStates()
        reportBackpackStates()
    end

    ---Returns short help for the backpack-state probe.
    ---@param self any Shell command.
    ---@return string help Short command help.
    function command:GetShortHelp()
        return "Report the enabled state of LOTRO backpack windows."
    end

    ---Returns detailed help for the backpack-state probe.
    ---@param self any Shell command.
    ---@return string help Detailed command help.
    function command:GetHelp()
        return "/uieditprobe reports the enabled state of Backpack1 through Backpack6."
    end

    runtime.BackpackProbeCommand = command
    if Turbine.Shell.AddCommand("uieditprobe", command) ~= 1 then
        log("Could not register /uieditprobe; the command name may already be in use.")
    end
end

---Adds a label to a probe window.
---@param parent any Window containing the label.
---@param text string Label text.
---@param width number Label width.
---@return any label Created label.
local function addLabel(parent, text, width)
    local label = Turbine.UI.Label()
    label:SetParent(parent)
    label:SetPosition(8, 8)
    label:SetSize(width - 16, 24)
    label:SetText(text)
    label:SetForeColor(Turbine.UI.Color(1, 1, 1, 1))
    label:SetVisible(true)
    return label
end

---Configures and retains a window used by the UI Edit probe.
---@param name string Window name.
---@param window any LOTRO window instance.
---@param left number Initial horizontal position.
---@param top number Initial vertical position.
---@param width number Window width.
---@param height number Window height.
---@param label string Visible probe label.
---@return nil
local function configureWindow(name, window, left, top, width, height, label)
    runtime.Windows[name] = window
    window:SetPosition(left, top)
    window:SetSize(width, height)
    window.PositionChanged = logPosition

---Logs when a probe window becomes the foreground window.
---@param sender any Activated LOTRO window.
---@param args any LOTRO event arguments.
---@return nil
window.Activated = function(sender, args)
    logWindowState(name, "Activated", sender)
end

---Logs when a probe window stops being the foreground window.
---@param sender any Deactivated LOTRO window.
---@param args any LOTRO event arguments.
---@return nil
window.Deactivated = function(sender, args)
    logWindowState(name, "Deactivated", sender)
end

---Logs when a probe window receives keyboard focus.
---@param sender any Focused LOTRO window.
---@param args any LOTRO event arguments.
---@return nil
window.FocusGained = function(sender, args)
    logWindowState(name, "FocusGained", sender)
end

---Logs when a probe window loses keyboard focus.
---@param sender any LOTRO window losing focus.
---@param args any LOTRO event arguments.
---@return nil
window.FocusLost = function(sender, args)
    logWindowState(name, "FocusLost", sender)
end

window:SetVisible(true)
logWindowState(name, "initial", window)
    addLabel(window, label, width)
end

log("Turbine.UI.Display API=" .. describe(Turbine.UI.Display))
log("Turbine.UI.Lotro.LotroUI API=" .. describe(Turbine.UI.Lotro.LotroUI))
log("Turbine.UI.Lotro.LotroUIElement API=" ..
    describe(Turbine.UI.Lotro.LotroUIElement))
log("Turbine.UI.Window API=" .. describe(Turbine.UI.Window))
log("Turbine.UI.Lotro.Window API=" .. describe(Turbine.UI.Lotro.Window))
log("Turbine.UI.Lotro.GoldWindow API=" .. describe(Turbine.UI.Lotro.GoldWindow))
reportBackpackStates()
registerBackpackProbeCommand()

local plainWindow = Turbine.UI.Window()
plainWindow:SetBackColor(Turbine.UI.Color(0.9, 0.12, 0.12, 0.12))
configureWindow(
    "plain",
    plainWindow,
    100,
    160,
    260,
    48,
    "UI Edit probe: Turbine.UI.Window"
)

local lotroWindow = Turbine.UI.Lotro.Window()
lotroWindow:SetText("UI Edit probe: LOTRO Window")
lotroWindow:SetResizable(false)
configureWindow(
    "lotro",
    lotroWindow,
    100,
    230,
    300,
    72,
    "Turbine.UI.Lotro.Window"
)

local goldWindow = Turbine.UI.Lotro.GoldWindow()
goldWindow:SetText("UI Edit probe: Gold Window")
goldWindow:SetResizable(false)
configureWindow(
    "gold",
    goldWindow,
    100,
    330,
    300,
    72,
    "Turbine.UI.Lotro.GoldWindow"
)

log("Three window types loaded at x=100; toggle LOTRO's UI Edit mode and test each.")
log("Run /uieditprobe to sample each window's focus and Z-order state.")
log("The probe does not set an explicit Z-order.")
