import "Turbine"
import "Turbine.UI"
import "Turbine.UI.Lotro"
import "QuickForge.Version"
import "QuickForge.Core.BarLayout"
import "QuickForge.Core.ShortcutMove"
import "QuickForge.Model.PersistentBar"
import "QuickForge.Model.BarEditor"
import "QuickForge.Services.BarSettings"

local DEV_LOGGING = true
local BUILD_VERSION = QuickForgeVersion.getBuildMarker()

local SLOT_COUNT = PersistentBar.SLOT_COUNT
local COLUMNS = SLOT_COUNT
local SLOT_SIZE = BarLayout.DEFAULT_SLOT_SIZE
local SLOT_SPACING = BarLayout.DEFAULT_SLOT_SPACING
local MOVE_HANDLE_HEIGHT = 18
local MOVE_HANDLE_GAP = 6
local MOVE_TOOLTIP_WIDTH = 320
local MOVE_TOOLTIP_HEIGHT = 24
local MOVE_TOOLTIP_Z_ORDER = 1000
local BAR_NAME_PREFIX = "QF"
local BAR_NAME = "Action Bar"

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

---Converts drag/drop event arguments into stable diagnostic fields.
---@param args any LOTRO event arguments.
---@return string|table fields Argument type or named field summary.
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

---Reads a drop-success value when the LOTRO wrapper exposes it.
---@param args table|nil LOTRO drag/drop event arguments.
---@return string success Success state or unavailable marker.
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

local loadedSettings = PersistentBar.createDefaults()
local size = BarLayout.calculateBarSize(
    SLOT_COUNT,
    COLUMNS,
    SLOT_SIZE,
    SLOT_SPACING
)

runtime.Quickslots = {}
runtime.SlotWindows = {}

local bar = Turbine.UI.Window()
runtime.Bar = bar
local settingsKey = "QuickForgePersistentBar"
bar:SetPosition(
    loadedSettings.position.x,
    loadedSettings.position.y
)
bar:SetSize(size.width, size.height)
bar:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))
bar:SetVisible(true)

local moveHandleWindow = Turbine.UI.Window()
runtime.MoveHandleWindow = moveHandleWindow
moveHandleWindow:SetPosition(
    loadedSettings.position.x,
    loadedSettings.position.y - MOVE_HANDLE_HEIGHT - MOVE_HANDLE_GAP
)
moveHandleWindow:SetSize(size.width, MOVE_HANDLE_HEIGHT)
moveHandleWindow:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))
moveHandleWindow:SetVisible(false)

local moveHandle = Turbine.UI.Label()
runtime.MoveHandle = moveHandle
moveHandle:SetParent(moveHandleWindow)
moveHandle:SetPosition(0, 0)
moveHandle:SetText("")
moveHandle:SetSize(size.width, MOVE_HANDLE_HEIGHT)
moveHandle:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))
moveHandle:SetMouseVisible(true)
moveHandle:SetVisible(false)

local quickslots = runtime.Quickslots
local slotWindows = runtime.SlotWindows
local persistenceReady = false
local saveSettings
local setEditMode
local moveTooltipWindow
local updateMoveTooltipPosition
local setMoveTooltipVisible
local editState = BarEditor.createState()
local inventoryVisible = false
local shortcutDragActive = false
---@type {barPosition: QuickForge.BarEditor.Position, pointerPosition: QuickForge.BarEditor.Position}|nil
local moveDrag = nil

---Creates an empty LOTRO Undefined shortcut.
---@return table shortcut Empty LOTRO Shortcut.
local function createEmptyShortcut()
    return Turbine.UI.Lotro.Shortcut(
        Turbine.UI.Lotro.ShortcutType.Undefined,
        ""
    )
end

---Updates the opacity of a slot window from its shortcut and editor state.
---@param quickslot table|userdata LOTRO Quickslot to inspect.
---@param slotWindow table LOTRO Window containing the Quickslot.
---@return nil
local function updateQuickslotOpacity(quickslot, slotWindow)
    local shortcut = PersistentBar.captureShortcut(
        quickslot,
        Turbine.UI.Lotro.ShortcutType.Undefined
    )
    local opacity = BarEditor.getSlotOpacity(
        editState,
        shortcut ~= nil,
        inventoryVisible
    )

    slotWindow:SetOpacity(opacity)
end

---Updates the opacity of every Quickslot.
---@return nil
local function updateQuickslotOpacities()
    for index = 1, SLOT_COUNT do
        updateQuickslotOpacity(quickslots[index], slotWindows[index])
    end
end

---Shows empty-slot backgrounds while a drag is over a Quickslot.
---@param active boolean Whether a drag is over QuickForge's bar.
---@return nil
local function setDropTargetActive(active)
    BarEditor.setDropTargetActive(editState, active)
    updateQuickslotOpacities()
end

---Checks whether the pointer remains over the bar while changing Quickslots.
---@return boolean overBar Whether the pointer is within the slot-row bounds.
local function isPointerOverBar()
    local pointerX, pointerY = Turbine.UI.Display.GetMousePosition()
    local left, top = bar:GetPosition()
    return pointerX >= left
        and pointerX < left + size.width
        and pointerY >= top
        and pointerY < top + size.height
end

---Starts dragging the bar from the edit-mode label.
---@param sender table LOTRO move-handle label.
---@param args table LOTRO mouse event arguments.
---@return nil
moveHandle.MouseDown = function(sender, args)
    local pointerX, pointerY = Turbine.UI.Display.GetMousePosition()
    local barX, barY = bar:GetPosition()
    moveDrag = {
        barPosition = { x = barX, y = barY },
        pointerPosition = { x = pointerX, y = pointerY }
    }
end

---Moves the bar by the pointer delta while the label is held.
---@param sender table LOTRO move-handle label.
---@param args table LOTRO mouse event arguments.
---@return nil
moveHandle.MouseMove = function(sender, args)
    if not BarEditor.isEditing(editState) then
        return
    end

    if moveDrag == nil then
        return
    end

    local pointerX, pointerY = Turbine.UI.Display.GetMousePosition()
    local position = BarEditor.getBarPositionFromDrag(
        moveDrag.barPosition,
        moveDrag.pointerPosition,
        { x = pointerX, y = pointerY }
    )
    bar:SetPosition(position.x, position.y)
    local handlePosition = BarEditor.getMoveHandlePosition(
        position,
        MOVE_HANDLE_HEIGHT,
        MOVE_HANDLE_GAP
    )
    moveHandleWindow:SetPosition(handlePosition.x, handlePosition.y)
end

---Stops moving the bar when the pointer is released.
---@param sender table LOTRO move-handle label.
---@param args table LOTRO mouse event arguments.
---@return nil
moveHandle.MouseUp = function(sender, args)
    moveDrag = nil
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

    local slotWindow = Turbine.UI.Window()
    slotWindow:SetParent(bar)
    slotWindow:SetPosition(position.x, position.y)
    slotWindow:SetSize(SLOT_SIZE, SLOT_SIZE)
    slotWindow:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))
    slotWindow:SetOpacity(1)
    slotWindow:SetVisible(true)
    slotWindows[index] = slotWindow

    local quickslot = Turbine.UI.Lotro.Quickslot()
    quickslot:SetParent(slotWindow)
    quickslot:SetPosition(0, 0)
    quickslot:SetSize(SLOT_SIZE, SLOT_SIZE)
    quickslot:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))
    quickslot:SetAllowDrop(BarEditor.canMoveShortcuts(editState))
    quickslot.MouseDown = function(sender, args)
        ShortcutMove.onMouseDown(sender)
        log("Quickslot " .. tostring(index) .. " mouse down; source candidate tracked")
    end
    ---Shows empty-slot backgrounds while a QuickForge shortcut is dragged.
    ---@param sender table|userdata The Quickslot starting the drag.
    ---@param args table LOTRO drag-start event arguments.
    ---@return nil
    quickslot.DragStart = function(sender, args)
        shortcutDragActive = true
        setDropTargetActive(true)
        log("Quickslot " .. tostring(index) ..
            " drag start; args=" .. describeEventArgs(args))
    end
    ---Ends QuickForge-source drag aim mode after releasing the mouse.
    ---@param sender table|userdata The Quickslot receiving the release.
    ---@param args table LOTRO mouse event arguments.
    ---@return nil
    quickslot.MouseUp = function(sender, args)
        local cleared = ShortcutMove.onMouseUp(
            sender,
            args,
            createEmptyShortcut
        )
        if shortcutDragActive then
            shortcutDragActive = false
            setDropTargetActive(false)
        end
        log("Quickslot " .. tostring(index) ..
            " mouse up; button=" .. tostring(args.Button) ..
            "; source cleared after release=" .. tostring(cleared))
    end
    ---Shows empty-slot backgrounds while a drag enters a Quickslot.
    ---@param sender table|userdata The Quickslot entered by the drag.
    ---@param args table LOTRO drag-enter event arguments.
    ---@return nil
    quickslot.DragEnter = function(sender, args)
        setDropTargetActive(true)
        local restored = ShortcutMove.onDragEnter(sender)
        log("Quickslot " .. tostring(index) ..
            " drag enter; returned to source=" .. tostring(restored))
    end
    ---Hides drag aim backgrounds when a non-QuickForge drag leaves a Quickslot.
    ---@param sender table|userdata The Quickslot left by the drag.
    ---@param args table LOTRO drag-leave event arguments.
    ---@return nil
    quickslot.DragLeave = function(sender, args)
        if not shortcutDragActive and not isPointerOverBar() then
            setDropTargetActive(false)
        end
        local tracked = ShortcutMove.onDragLeave(
            sender,
            args
        )
        log("Quickslot " .. tostring(index) ..
            " drag leave; tracked source pending release=" .. tostring(tracked) ..
            "; args=" .. describeEventArgs(args) ..
            "; drop successful=" .. getDropSuccess(args))
    end
    ---Hides drag aim backgrounds after a Quickslot drop completes.
    ---@param sender table|userdata The Quickslot receiving the drop.
    ---@param args table LOTRO drag-drop event arguments.
    ---@return nil
    quickslot.DragDrop = function(sender, args)
        local accepted = ShortcutMove.onDragDrop(
            sender,
            args,
            createEmptyShortcut
        )
        shortcutDragActive = false
        setDropTargetActive(false)
        log("Quickslot " .. tostring(index) ..
            " drag drop; accepted=" .. tostring(accepted) ..
            "; successful=" .. getDropSuccess(args))
    end
    quickslot:SetShortcut(createEmptyShortcut())
    quickslot:SetVisible(true)
    quickslot:SetOpacity(1)
    updateQuickslotOpacity(quickslot, slotWindow)
    quickslot.ShortcutChanged = function(sender, args)
        updateQuickslotOpacity(sender, slotWindow)
        saveSettings()
    end
    quickslots[index] = quickslot
end

local headerRules = {}
local hoverFrame = {}
local tooltipFrame = {}
local decorationColor = Turbine.UI.Color(0.52, 0.62, 0.76, 0.88)
local tooltipFrameColor = Turbine.UI.Color(0.82, 0.72, 0.72, 0.66)

---Adds a thin, non-interactive rule to the edit-mode decoration.
---@param parent table Control that owns the rule.
---@param x number Horizontal position in the parent.
---@param y number Vertical position in the parent.
---@param width number Rule width.
---@param height number Rule height.
---@param color table Rule color.
---@return table rule Created rule control.
local function createDecorationRule(parent, x, y, width, height, color)
    local rule = Turbine.UI.Label()
    rule:SetParent(parent)
    rule:SetPosition(x, y)
    rule:SetSize(width, height)
    rule:SetBackColor(color)
    rule:SetMouseVisible(false)
    rule:SetVisible(false)
    return rule
end

headerRules[1] = createDecorationRule(
    moveHandleWindow,
    0,
    1,
    size.width,
    1,
    decorationColor
)
headerRules[2] = createDecorationRule(
    moveHandleWindow,
    0,
    MOVE_HANDLE_HEIGHT - 2,
    size.width,
    1,
    decorationColor
)

local headerTitle = Turbine.UI.Label()
headerTitle:SetParent(moveHandleWindow)
headerTitle:SetPosition(0, 0)
headerTitle:SetSize(size.width, MOVE_HANDLE_HEIGHT)
headerTitle:SetText(BAR_NAME_PREFIX .. " " .. BAR_NAME)
--headerTitle:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))
headerTitle:SetForeColor(Turbine.UI.Color(1, 1, 1, 1))
headerTitle:SetOutlineColor(Turbine.UI.Color(0.02, 0.03, 0.05))
headerTitle:SetFontStyle(Turbine.UI.FontStyle.Outline)
headerTitle:SetFont(Turbine.UI.Lotro.Font.Verdana10)
headerTitle:SetTextAlignment(Turbine.UI.ContentAlignment.MiddleCenter)
headerTitle:SetMouseVisible(false)
headerTitle:SetVisible(false)

hoverFrame[1] = createDecorationRule(
    bar,
    0,
    0,
    size.width,
    1,
    decorationColor
)
hoverFrame[2] = createDecorationRule(
    bar,
    0,
    size.height - 1,
    size.width,
    1,
    decorationColor
)
hoverFrame[3] = createDecorationRule(
    bar,
    0,
    0,
    1,
    size.height,
    decorationColor
)
hoverFrame[4] = createDecorationRule(
    bar,
    size.width - 1,
    0,
    1,
    size.height,
    decorationColor
)

moveTooltipWindow = Turbine.UI.Window()
runtime.MoveTooltip = moveTooltipWindow
moveTooltipWindow:SetSize(MOVE_TOOLTIP_WIDTH, MOVE_TOOLTIP_HEIGHT)
moveTooltipWindow:SetZOrder(MOVE_TOOLTIP_Z_ORDER)
moveTooltipWindow:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))
moveTooltipWindow:SetMouseVisible(false)
moveTooltipWindow:SetVisible(false)

local moveTooltip = Turbine.UI.Label()
moveTooltip:SetParent(moveTooltipWindow)
moveTooltip:SetPosition(1, 1)
moveTooltip:SetSize(MOVE_TOOLTIP_WIDTH - 2, MOVE_TOOLTIP_HEIGHT - 2)
moveTooltip:SetBackColor(Turbine.UI.Color(0.8, 0, 0, 0))
moveTooltip:SetBackColorBlendMode(Turbine.UI.BlendMode.AlphaBlend)
moveTooltip:SetMouseVisible(false)
moveTooltip:SetVisible(true)

local moveTooltipText = Turbine.UI.Label()
moveTooltipText:SetParent(moveTooltip)
moveTooltipText:SetPosition(4, 1)
moveTooltipText:SetSize(MOVE_TOOLTIP_WIDTH - 10, MOVE_TOOLTIP_HEIGHT - 4)
moveTooltipText:SetText(BarEditor.getMoveTooltip(Turbine.Engine.GetLocale()))
moveTooltipText:SetBackColor(Turbine.UI.Color(0, 0, 0, 0))
moveTooltipText:SetBackColorBlendMode(Turbine.UI.BlendMode.Overlay)
moveTooltipText:SetForeColor(Turbine.UI.Color(1, 1, 1, 1))
moveTooltipText:SetOutlineColor(Turbine.UI.Color(0, 0, 0, 1))
moveTooltipText:SetFontStyle(Turbine.UI.FontStyle.Outline)
moveTooltipText:SetFont(Turbine.UI.Lotro.Font.TrajanPro13)
moveTooltipText:SetTextAlignment(Turbine.UI.ContentAlignment.MiddleLeft)
moveTooltipText:SetMouseVisible(false)
moveTooltipText:SetVisible(true)

tooltipFrame[1] = createDecorationRule(
    moveTooltipWindow,
    0,
    0,
    MOVE_TOOLTIP_WIDTH,
    1,
    tooltipFrameColor
)
tooltipFrame[2] = createDecorationRule(
    moveTooltipWindow,
    0,
    MOVE_TOOLTIP_HEIGHT - 1,
    MOVE_TOOLTIP_WIDTH,
    1,
    tooltipFrameColor
)
tooltipFrame[3] = createDecorationRule(
    moveTooltipWindow,
    0,
    0,
    1,
    MOVE_TOOLTIP_HEIGHT,
    tooltipFrameColor
)
tooltipFrame[4] = createDecorationRule(
    moveTooltipWindow,
    MOVE_TOOLTIP_WIDTH - 1,
    0,
    1,
    MOVE_TOOLTIP_HEIGHT,
    tooltipFrameColor
)

---Updates the tooltip position from the current screen pointer.
---@return nil
updateMoveTooltipPosition = function()
    local pointerX, pointerY = Turbine.UI.Display.GetMousePosition()
    local position = BarEditor.getMoveTooltipPosition(
        { x = pointerX, y = pointerY },
        { width = MOVE_TOOLTIP_WIDTH, height = MOVE_TOOLTIP_HEIGHT },
        {
            width = Turbine.UI.Display.GetWidth(),
            height = Turbine.UI.Display.GetHeight()
        },
        SLOT_SIZE
    )
    moveTooltipWindow:SetPosition(position.x, position.y)
end

---Shows or hides the framed move instructions.
---@param visible boolean Whether the instructions should be shown.
---@return nil
setMoveTooltipVisible = function(visible)
    if visible and not moveTooltipWindow:IsVisible() then
        updateMoveTooltipPosition()
    end
    moveTooltipWindow:SetVisible(visible)
    for index = 1, #tooltipFrame do
        tooltipFrame[index]:SetVisible(visible)
    end
end

---Shows or hides the slot outline on header hover.
---@param visible boolean Whether the outline should be shown.
---@return nil
local function setHoverFrameVisible(visible)
    for index = 1, #hoverFrame do
        hoverFrame[index]:SetVisible(visible)
    end
end

---Shows the slot outline and localized help while hovering over the handle.
---@param sender table Move-handle label.
---@param args table LOTRO mouse event arguments.
---@return nil
moveHandle.MouseEnter = function(sender, args)
    if not BarEditor.isEditing(editState) then
        return
    end
    setHoverFrameVisible(true)
    setMoveTooltipVisible(true)
end

---Hides hover-only slot framing and instructions.
---@param sender table Move-handle label.
---@param args table LOTRO mouse event arguments.
---@return nil
moveHandle.MouseLeave = function(sender, args)
    setHoverFrameVisible(false)
    setMoveTooltipVisible(false)
end

---Shows or hides the always-visible edit-mode header rules and title.
---@param visible boolean Whether the header decoration should be shown.
---@return nil
local function setHeaderDecorationVisible(visible)
    headerTitle:SetVisible(visible)
    for index = 1, #headerRules do
        headerRules[index]:SetVisible(visible)
    end
end

---Shows native-inspired slot framing while hovering over the move strip.
---@param sender table Move-handle label.
---@param args table LOTRO mouse event arguments.
---@return nil
local optionsPanel = Turbine.UI.Control()
runtime.OptionsPanel = optionsPanel
optionsPanel:SetSize(400, 55)

local optionsTooltip = Turbine.UI.Label()
optionsTooltip:SetParent(optionsPanel)
optionsTooltip:SetPosition(165, 0)
optionsTooltip:SetSize(230, 50)
optionsTooltip:SetText(
    "Drag the strip to move. Click Lock Bar to finish."
)
optionsTooltip:SetMultiline(true)
optionsTooltip:SetForeColor(Turbine.UI.Color(1, 1, 1, 1))
optionsTooltip:SetMouseVisible(false)
optionsTooltip:SetVisible(false)

local optionsEditButton = Turbine.UI.Lotro.Button()
optionsEditButton:SetParent(optionsPanel)
optionsEditButton:SetPosition(0, 0)
optionsEditButton:SetSize(150, 30)
optionsEditButton:SetText("Enter Edit Mode")
optionsEditButton:SetVisible(true)
optionsEditButton:SetMouseVisible(true)

---Shows edit-mode help while the options button is hovered.
---@param sender table Edit-mode button.
---@param args table LOTRO mouse event arguments.
---@return nil
optionsEditButton.MouseHover = function(sender, args)
    optionsTooltip:SetVisible(true)
end

---Hides edit-mode help after the pointer leaves the options button.
---@param sender table Edit-mode button.
---@param args table LOTRO mouse event arguments.
---@return nil
optionsEditButton.MouseLeave = function(sender, args)
    optionsTooltip:SetVisible(false)
end

---Returns the QuickForge plugin's options panel.
---@param self any LOTRO plugin object.
---@return table optionsPanel QuickForge edit controls.
plugin.GetOptionsPanel = function(self)
    return optionsPanel
end

---Captures and saves the bar position and all Quickslot shortcuts.
---@param announceSuccess boolean|nil Whether to log a successful save.
---@return nil
saveSettings = function(announceSuccess)
    if not persistenceReady then
        return
    end

    local left, top = bar:GetPosition()
    local barPosition = { x = left, y = top }
    local data = PersistentBar.capture(
        quickslots,
        barPosition,
        Turbine.UI.Lotro.ShortcutType.Undefined
    )
    local stored, valid = PersistentBar.toStorage(data)
    if not valid then
        log("Bar settings were not saved because the captured data is invalid")
        return
    end

    BarSettings.save(settingsKey, stored, function(success, message)
        if success then
            if announceSuccess == true then
                log("Saved bar settings")
            end
        else
            log("Bar settings save failed: " .. tostring(message))
        end
    end)
end

---Enables or disables QuickForge's explicit bar-edit mode.
---@param enabled boolean Whether empty-slot frames should be shown.
---@return nil
setEditMode = function(enabled)
    local wasEditing = BarEditor.isEditing(editState)

    if enabled and not wasEditing then
        local left, top = bar:GetPosition()
        local handlePosition = BarEditor.getMoveHandlePosition(
            { x = left, y = top },
            MOVE_HANDLE_HEIGHT,
            MOVE_HANDLE_GAP
        )
        moveHandleWindow:SetPosition(handlePosition.x, handlePosition.y)
        BarEditor.setEditing(editState, true)
        moveHandle:SetVisible(true)
        setHeaderDecorationVisible(true)
        moveHandleWindow:SetVisible(true)
    elseif not enabled and wasEditing then
        moveDrag = nil
        moveHandleWindow:SetVisible(false)
        moveHandle:SetVisible(false)
        BarEditor.setEditing(editState, false)
        setHeaderDecorationVisible(false)
        setHoverFrameVisible(false)
        setMoveTooltipVisible(false)
    end

    optionsEditButton:SetText(enabled and "Lock Bar" or "Enter Edit Mode")
    updateQuickslotOpacities()

    if enabled then
        log("Edit mode enabled; empty slots are visible.")
    else
        moveDrag = nil
        moveHandleWindow:SetVisible(false)
        moveHandle:SetVisible(false)
        saveSettings(wasEditing)
        log("Edit mode disabled")
    end
end

---Toggles QuickForge edit mode from the plugin options panel.
---@param sender table Edit-mode button.
---@param args table LOTRO button event arguments.
---@return nil
optionsEditButton.Click = function(sender, args)
    setEditMode(not BarEditor.isEditing(editState))
end

---Saves external position changes to the bar.
---@param sender table LOTRO bar window.
---@param args table LOTRO position event arguments.
---@return nil
bar.PositionChanged = function(sender, args)
    if not BarEditor.isEditing(editState) then
        saveSettings()
    end
end

---Registers the QuickForge edit and lock shell commands.
---@return nil
local function registerEditCommand()
    if runtime.EditCommand ~= nil then
        Turbine.Shell.RemoveCommand(runtime.EditCommand)
    end

    local command = Turbine.ShellCommand()

    ---Executes a QuickForge edit command and logs all received values.
    ---@param ... any Arguments passed by the LOTRO shell.
    ---@return nil
    command.Execute = function(...)
        local received = {}
        for index = 1, select("#", ...) do
            local value = select(index, ...)
            received[#received + 1] = tostring(index) .. "=" ..
                type(value) .. ":" .. tostring(value)
        end

        log("ShellCommand.Execute received " .. tostring(#received) ..
            " argument(s): " .. table.concat(received, "; "))

        local action = BarEditor.parseCommandArguments(...)

        if action == "edit" then
            setEditMode(not BarEditor.isEditing(editState))
        elseif action == "lock" then
            setEditMode(false)
        else
            log("Unrecognized /quickforge action")
            log("Usage: /quickforge edit | /quickforge lock")
        end
    end

    ---Returns short help for the QuickForge command.
    ---@param self any Shell command.
    ---@return string help Short command help.
    function command:GetShortHelp()
        return "Edit or lock the QuickForge bar."
    end

    ---Returns detailed help for the QuickForge command.
    ---@param self any Shell command.
    ---@return string help Detailed command help.
    function command:GetHelp()
        return "/quickforge edit shows the move handle; /quickforge lock hides it."
    end

    runtime.EditCommand = command
    if Turbine.Shell.AddCommand("quickforge", command) ~= 1 then
        log("Could not register /quickforge; the command name may already be in use.")
    end
end

BarSettings.load(settingsKey, function(loaded)
    local decoded = PersistentBar.fromStorage(loaded)
    local settings, valid = PersistentBar.migrate(decoded)
    if not valid then
        log("Recovered bar settings with v1 defaults")
    end
    bar:SetPosition(settings.position.x, settings.position.y)
    local handlePosition = BarEditor.getMoveHandlePosition(
        settings.position,
        MOVE_HANDLE_HEIGHT,
        MOVE_HANDLE_GAP
    )
    moveHandleWindow:SetPosition(handlePosition.x, handlePosition.y)
    for index = 1, SLOT_COUNT do
        PersistentBar.restoreShortcut(
            quickslots[index],
            settings.shortcuts[index],
            function(shortcutType, data)
                if shortcutType == Turbine.UI.Lotro.ShortcutType.Undefined then
                    return createEmptyShortcut()
                end
                return Turbine.UI.Lotro.Shortcut(shortcutType, data)
            end
        )
    end
    updateQuickslotOpacities()
    persistenceReady = true
    registerEditCommand()
    log("Restored bar position and shortcuts")
end)

log("Loaded " .. BUILD_VERSION .. ": Hello Bar with " ..
    tostring(SLOT_COUNT) .. " Quickslots.")
log("Inventory visibility is not detected; empty-slot frames appear in edit mode only.")
