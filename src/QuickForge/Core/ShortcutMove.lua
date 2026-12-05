---@class ShortcutMove
local ShortcutMove = {}

local dragSource
local dragLeftSource = false

---Cancels tracked shortcut movement without changing the source Quickslot.
---@return nil
function ShortcutMove.cancel()
    dragSource = nil
    dragLeftSource = false
end

---Remembers the Quickslot where the pointer press began.
---@param sender table The Quickslot receiving the mouse press.
function ShortcutMove.onMouseDown(sender)
    dragSource = sender
    dragLeftSource = false
end

---Completes a pending clear after the Quickslot receives a release event.
---@param sender table The Quickslot receiving the mouse release.
---@param args table LOTRO mouse event arguments.
---@param createEmptyShortcut function Creates the Quickslot's empty shortcut.
---@return boolean cleared Whether the released source was cleared.
function ShortcutMove.onMouseUp(sender, args, createEmptyShortcut)
    if dragSource == nil or not dragLeftSource then
        return false
    end

    local source = dragSource
    dragSource = nil
    dragLeftSource = false
    source:SetShortcut(createEmptyShortcut())
    return true
end

---Marks the tracked source for clearing without changing its visible shortcut.
---@param sender table The Quickslot the drag left.
---@param args table LOTRO Quickslot drag/drop event arguments.
---@return boolean tracked Whether the leaving Quickslot was the source.
function ShortcutMove.onDragLeave(sender, args)
    if sender ~= dragSource then
        return false
    end

    dragLeftSource = true
    return true
end

---Cancels a pending clear when the drag returns to its source.
---@param sender table The Quickslot entered by the drag.
---@return boolean restored Whether the drag returned to its source.
function ShortcutMove.onDragEnter(sender)
    if sender ~= dragSource or not dragLeftSource then
        return false
    end

    dragLeftSource = false
    return true
end

---Marks a valid Quickslot drop as successful so LOTRO can complete the move.
---@param sender table The Quickslot receiving the drop.
---@param args table LOTRO Quickslot drag/drop event arguments.
---@param createEmptyShortcut function Creates the source's empty shortcut.
---@return boolean accepted Whether the drag/drop contained a shortcut.
function ShortcutMove.onDragDrop(sender, args, createEmptyShortcut)
    local dragDropInfo = args.DragDropInfo
    if dragDropInfo:GetShortcut() == nil then
        dragSource = nil
        dragLeftSource = false
        return false
    end

    dragDropInfo:SetSuccessful(true)
    if dragSource ~= nil and dragSource ~= sender and dragLeftSource then
        dragSource:SetShortcut(createEmptyShortcut())
    end

    dragSource = nil
    dragLeftSource = false
    return true
end

_G.ShortcutMove = ShortcutMove

return ShortcutMove
