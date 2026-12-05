---@class QuickForge.BarEditor.State
---@field editing boolean Whether edit mode is enabled.
---@field dropTargetActive boolean Whether a drag is over one of QuickForge's Quickslots.

---@class QuickForge.BarEditor.Position
---@field x number Horizontal screen position.
---@field y number Vertical screen position.

local MOVE_TOOLTIP_EDGE_MARGIN = 12

---@class BarEditor
local BarEditor = {}

---Creates a locked bar editor state.
---@return QuickForge.BarEditor.State state New editor state.
function BarEditor.createState()
    return {
        editing = false,
        dropTargetActive = false
    }
end

---Enables or disables edit mode.
---@param state QuickForge.BarEditor.State Editor state.
---@param enabled boolean Whether editing should be enabled.
---@return nil
function BarEditor.setEditing(state, enabled)
    state.editing = enabled
end

---Returns whether bar editing is enabled.
---@param state QuickForge.BarEditor.State Editor state.
---@return boolean editing Whether editing is enabled.
function BarEditor.isEditing(state)
    return state.editing
end

---Sets whether a drag is currently over one of QuickForge's Quickslots.
---@param state QuickForge.BarEditor.State Editor state.
---@param active boolean Whether a dragged item or skill is over a Quickslot.
---@return nil
function BarEditor.setDropTargetActive(state, active)
    state.dropTargetActive = active
end

---Returns whether Quickslot shortcuts can be moved.
---@param state QuickForge.BarEditor.State Bar edit state; locking the bar does not lock shortcuts.
---@return boolean allowed True because bar locking does not lock shortcuts.
function BarEditor.canMoveShortcuts(state)
    return true
end

---Returns localized instructions for the edit-mode move handle.
---@param locale string|nil LOTRO client locale identifier.
---@return string tooltip Localized move instructions.
function BarEditor.getMoveTooltip(locale)
    if type(locale) == "string"
        and string.match(string.lower(locale), "^de") ~= nil then
        return "KLICKEN UND ZIEHEN, UM LEISTE ZU BEWEGEN"
    end
    return "CLICK AND DRAG TO MOVE THE BAR"
end

---Positions the edit handle above the slot row with a visual gap.
---@param barPosition QuickForge.BarEditor.Position Top-left of the slot row.
---@param handleHeight number Height of the edit handle.
---@param gap number Space between the handle and slot row.
---@return QuickForge.BarEditor.Position position Top-left of the edit handle.
function BarEditor.getMoveHandlePosition(barPosition, handleHeight, gap)
    return {
        x = barPosition.x,
        y = barPosition.y - handleHeight - gap
    }
end

---Places hover instructions one slot down-right from the pointer.
---@param pointerPosition QuickForge.BarEditor.Position Current screen pointer position.
---@param tooltipSize {width:number,height:number} Tooltip dimensions.
---@param displaySize {width:number,height:number} Screen dimensions.
---@param slotSize number Size of one Quickslot in UI coordinates.
---@return QuickForge.BarEditor.Position position Tooltip screen position.
function BarEditor.getMoveTooltipPosition(
    pointerPosition,
    tooltipSize,
    displaySize,
    slotSize
)
    local x = pointerPosition.x + slotSize
    local y = pointerPosition.y + slotSize

    if x + tooltipSize.width > displaySize.width then
        x = pointerPosition.x - tooltipSize.width - MOVE_TOOLTIP_EDGE_MARGIN
    end
    if y + tooltipSize.height > displaySize.height then
        y = pointerPosition.y - tooltipSize.height - MOVE_TOOLTIP_EDGE_MARGIN
    end

    x = math.max(0, math.min(x, displaySize.width - tooltipSize.width))
    y = math.max(0, math.min(y, displaySize.height - tooltipSize.height))

    return { x = x, y = y }
end

---Returns whether empty-slot backgrounds should be visible.
---@param state QuickForge.BarEditor.State Editor state.
---@param inventoryVisible boolean Whether LOTRO's inventory is open.
---@return boolean visible Whether empty-slot backgrounds should be shown.
function BarEditor.shouldShowEmptySlotBackground(state, inventoryVisible)
    return state.editing
        or state.dropTargetActive
        or inventoryVisible == true
end

---Returns the opacity for one slot, keeping populated shortcuts fully visible.
---@param state QuickForge.BarEditor.State Editor state.
---@param hasShortcut boolean Whether the slot contains a shortcut.
---@param inventoryVisible boolean Whether LOTRO's inventory is open.
---@return number opacity Opacity from zero to one.
function BarEditor.getSlotOpacity(state, hasShortcut, inventoryVisible)
    if hasShortcut
        or BarEditor.shouldShowEmptySlotBackground(state, inventoryVisible) then
        return 1
    end
    return 0
end

---Calculates a bar position from the pointer movement since dragging began.
---@param startBarPosition QuickForge.BarEditor.Position Bar position at drag start.
---@param startPointerPosition QuickForge.BarEditor.Position Pointer position at drag start.
---@param currentPointerPosition QuickForge.BarEditor.Position Current screen pointer position.
---@return QuickForge.BarEditor.Position position Updated bar screen position.
function BarEditor.getBarPositionFromDrag(
    startBarPosition,
    startPointerPosition,
    currentPointerPosition
)
    return {
        x = startBarPosition.x
            + currentPointerPosition.x
            - startPointerPosition.x,
        y = startBarPosition.y
            + currentPointerPosition.y
            - startPointerPosition.y
    }
end

---Parses edit or lock actions from LOTRO shell arguments.
---@param argumentText any Shell command argument text.
---@return string|nil action Recognized action, or nil when invalid.
function BarEditor.parseCommand(argumentText)
    if type(argumentText) ~= "string" then
        return nil
    end

    local action = string.lower(string.match(
        argumentText,
        "^%s*(.-)%s*$"
    ) or "")
    action = string.gsub(action, "^/?quickforge%s+", "")

    if action == "edit" or action == "lock" then
        return action
    end
    return nil
end

---Finds a recognized action among LOTRO shell callback arguments.
---@param ... any Values supplied by LOTRO's ShellCommand callback.
---@return string|nil action Recognized action, or nil when invalid.
function BarEditor.parseCommandArguments(...)
    for index = select("#", ...), 1, -1 do
        local argument = select(index, ...)
        local action = BarEditor.parseCommand(argument)
        if action ~= nil then
            return action
        end
    end
    return nil
end

_G.BarEditor = BarEditor

return BarEditor
