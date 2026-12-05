local lu = require("tests.vendor.luaunit")
local ShortcutMove = require("src.QuickForge.Core.ShortcutMove")

---@class TestShortcutMove
---@diagnostic disable-next-line: lowercase-global
TestShortcutMove = {}

function TestShortcutMove:testAcceptedShortcutDropMarksOperationSuccessful()
    local dropInfo = {
        shortcut = {},
        successful = false
    }

    function dropInfo:GetShortcut()
        return self.shortcut
    end

    function dropInfo:SetSuccessful(value)
        self.successful = value
    end

    local accepted = ShortcutMove.onDragDrop({}, { DragDropInfo = dropInfo })

    lu.assertTrue(accepted)
    lu.assertTrue(dropInfo.successful)
end

function TestShortcutMove:testAcceptedDropClearsDifferentTrackedSource()
    local shortcut = {}
    local emptyShortcut = {}
    local source = { shortcut = shortcut }
    local target = {}
    local dropInfo = {
        shortcut = {},
        successful = false
    }

    function source:SetShortcut(value)
        self.shortcut = value
    end

    function dropInfo:GetShortcut()
        return self.shortcut
    end

    function dropInfo:SetSuccessful(value)
        self.successful = value
    end

    ShortcutMove.onMouseDown(source)
    ShortcutMove.onDragLeave(source, {})
    local accepted = ShortcutMove.onDragDrop(
        target,
        { DragDropInfo = dropInfo },
        function()
            return emptyShortcut
        end
    )

    lu.assertTrue(accepted)
    lu.assertTrue(dropInfo.successful)
    lu.assertEquals(emptyShortcut, source.shortcut)
end

function TestShortcutMove:testEmptyDropIsNotMarkedSuccessful()
    local dropInfo = {
        shortcut = nil,
        successful = false
    }

    function dropInfo:GetShortcut()
        return self.shortcut
    end

    function dropInfo:SetSuccessful(value)
        self.successful = value
    end

    local accepted = ShortcutMove.onDragDrop({}, { DragDropInfo = dropInfo })

    lu.assertFalse(accepted)
    lu.assertFalse(dropInfo.successful)
end

function TestShortcutMove:testSourceRemainsVisibleUntilReleaseAfterDragLeave()
    local shortcut = {}
    local emptyShortcut = {}
    local source = { shortcut = shortcut }
    local other = { shortcut = {} }

    function source:GetShortcut()
        return self.shortcut
    end

    function source:SetShortcut(value)
        self.shortcut = value
    end

    function other:GetShortcut()
        return self.shortcut
    end

    function other:SetShortcut(value)
        self.shortcut = value
    end

    ShortcutMove.onMouseDown(source)

    local otherCleared = ShortcutMove.onDragLeave(other, {}, emptyShortcut)
    lu.assertFalse(otherCleared)
    lu.assertNotNil(other.shortcut)

    local sourceLeft = ShortcutMove.onDragLeave(
        source,
        {},
        function()
            return emptyShortcut
        end
    )
    lu.assertTrue(sourceLeft)
    lu.assertEquals(shortcut, source.shortcut)

    local sourceCleared = ShortcutMove.onMouseUp(
        source,
        {},
        function()
            return emptyShortcut
        end
    )
    lu.assertTrue(sourceCleared)
    lu.assertEquals(emptyShortcut, source.shortcut)
end

function TestShortcutMove:testMouseUpWithoutLeavingSourceDoesNotClearIt()
    local shortcut = {}
    local source = { shortcut = shortcut }

    function source:GetShortcut()
        return self.shortcut
    end

    function source:SetShortcut(value)
        self.shortcut = value
    end

    ShortcutMove.onMouseDown(source)

    local cleared = ShortcutMove.onMouseUp(source, {}, function()
        return {}
    end)

    lu.assertFalse(cleared)
    lu.assertEquals(shortcut, source.shortcut)
end

function TestShortcutMove:testMouseUpBeforeDragLeaveDoesNotClearWhileDragIsHeld()
    local shortcut = {}
    local emptyShortcut = {}
    local source = { shortcut = shortcut }

    function source:SetShortcut(value)
        self.shortcut = value
    end

    ShortcutMove.onMouseDown(source)
    local clearedOnMouseUp = ShortcutMove.onMouseUp(source, {}, function()
        return emptyShortcut
    end)

    lu.assertFalse(clearedOnMouseUp)
    lu.assertEquals(shortcut, source.shortcut)

    local tracked = ShortcutMove.onDragLeave(source, {}, function()
        return emptyShortcut
    end)

    lu.assertTrue(tracked)
    lu.assertEquals(shortcut, source.shortcut)

    local clearedOnRelease = ShortcutMove.onMouseUp(source, {}, function()
        return emptyShortcut
    end)

    lu.assertTrue(clearedOnRelease)
    lu.assertEquals(emptyShortcut, source.shortcut)
end

function TestShortcutMove:testReturningToSourceCancelsPendingClear()
    local shortcut = {}
    local source = { shortcut = shortcut }

    function source:GetShortcut()
        return self.shortcut
    end

    function source:SetShortcut(value)
        self.shortcut = value
    end

    ShortcutMove.onMouseDown(source)
    ShortcutMove.onDragLeave(source, {}, function()
        return {}
    end)
    ShortcutMove.onDragEnter(source)

    local cleared = ShortcutMove.onMouseUp(source, {}, function()
        return {}
    end)

    lu.assertFalse(cleared)
    lu.assertEquals(shortcut, source.shortcut)
end

---Checks that locking during a drag cancels its pending source clear.
---@param self TestShortcutMove
---@return nil
function TestShortcutMove:testCancelPendingMovePreservesTheSourceShortcut()
    local shortcut = {}
    local source = { shortcut = shortcut }

    function source:SetShortcut(value)
        self.shortcut = value
    end

    ShortcutMove.onMouseDown(source)
    ShortcutMove.onDragLeave(source, {})
    ShortcutMove.cancel()

    local cleared = ShortcutMove.onMouseUp(source, {}, function()
        return {}
    end)

    lu.assertFalse(cleared)
    lu.assertEquals(shortcut, source.shortcut)
end
