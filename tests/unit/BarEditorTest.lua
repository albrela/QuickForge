local lu = require("tests.vendor.luaunit")
local BarEditor = require("src.QuickForge.Model.BarEditor")

---@class TestBarEditor
TestBarEditor = {}

---Checks that empty-slot backgrounds follow edit and inventory visibility.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testEmptySlotBackgroundVisibility()
    local state = BarEditor.createState()

    lu.assertFalse(BarEditor.shouldShowEmptySlotBackground(state, false))
    lu.assertTrue(BarEditor.shouldShowEmptySlotBackground(state, true))

    BarEditor.setDropTargetActive(state, true)
    lu.assertTrue(BarEditor.shouldShowEmptySlotBackground(state, false))
    BarEditor.setDropTargetActive(state, false)
    lu.assertFalse(BarEditor.shouldShowEmptySlotBackground(state, false))

    BarEditor.setEditing(state, true)
    lu.assertTrue(BarEditor.shouldShowEmptySlotBackground(state, false))
end

---Checks that locking the bar does not lock its Quickslot shortcuts.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testShortcutMovementIsIndependentOfBarEditMode()
    local state = BarEditor.createState()

    lu.assertTrue(BarEditor.canMoveShortcuts(state))
    BarEditor.setEditing(state, true)
    lu.assertTrue(BarEditor.canMoveShortcuts(state))
    BarEditor.setEditing(state, false)
    lu.assertTrue(BarEditor.canMoveShortcuts(state))
end

---Checks that move instructions follow the LOTRO client locale.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testMoveTooltipUsesGermanForGermanLocales()
    lu.assertEquals(
        BarEditor.getMoveTooltip("de-DE"),
        "KLICKEN UND ZIEHEN, UM LEISTE ZU BEWEGEN"
    )
    lu.assertEquals(
        BarEditor.getMoveTooltip("de_DE"),
        "KLICKEN UND ZIEHEN, UM LEISTE ZU BEWEGEN"
    )
    lu.assertEquals(
        BarEditor.getMoveTooltip("en-US"),
        "CLICK AND DRAG TO MOVE THE BAR"
    )
end

---Checks the edit handle stays above a slot row without moving the row.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testMoveHandlePositionPreservesSlotRowPosition()
    lu.assertEquals(
        BarEditor.getMoveHandlePosition({ x = 120, y = 200 }, 18, 4),
        { x = 120, y = 178 }
    )
end

---Checks that hover help opens one slot down-right with screen-edge clamping.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testMoveTooltipPositionFollowsPointer()
    lu.assertEquals(
        BarEditor.getMoveTooltipPosition(
            { x = 100, y = 100 },
            { width = 300, height = 34 },
            { width = 1024, height = 768 },
            36
        ),
        { x = 136, y = 136 }
    )
    lu.assertEquals(
        BarEditor.getMoveTooltipPosition(
            { x = 790, y = 590 },
            { width = 320, height = 34 },
            { width = 800, height = 600 },
            36
        ),
        { x = 458, y = 544 }
    )
end

---Checks that pointer movement translates the bar without changing the grab offset.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testMoveHandleDragUsesPointerDelta()
    lu.assertEquals(
        BarEditor.getBarPositionFromDrag(
            { x = 120, y = 200 },
            { x = 500, y = 600 },
            { x = 532, y = 575 }
        ),
        { x = 152, y = 175 }
    )
end

---Checks that edit opacity applies to empty slots but not populated slots.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testSlotOpacityOnlyFadesEmptyLockedSlots()
    local state = BarEditor.createState()

    lu.assertEquals(BarEditor.getSlotOpacity(state, false, false), 0)
    lu.assertEquals(BarEditor.getSlotOpacity(state, true, false), 1)
    lu.assertEquals(BarEditor.getSlotOpacity(state, false, true), 1)

    BarEditor.setDropTargetActive(state, true)
    lu.assertEquals(BarEditor.getSlotOpacity(state, false, false), 1)
    BarEditor.setDropTargetActive(state, false)

    BarEditor.setEditing(state, true)
    lu.assertEquals(BarEditor.getSlotOpacity(state, false, false), 1)
end

---Checks that shell command arguments parse with or without the command prefix.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testCommandArgumentsAcceptShellFormats()
    lu.assertEquals(BarEditor.parseCommand("edit"), "edit")
    lu.assertEquals(BarEditor.parseCommand("lock"), "lock")
    lu.assertEquals(BarEditor.parseCommand("/quickforge edit"), "edit")
    lu.assertEquals(BarEditor.parseCommand("quickforge lock"), "lock")
    lu.assertNil(BarEditor.parseCommand("unlock"))
end

---Checks that the action is selected from LOTRO's three-argument callback.
---@param self TestBarEditor
---@return nil
function TestBarEditor:testCommandArgumentsFindActionAfterCommandName()
    lu.assertEquals(
        BarEditor.parseCommandArguments({}, "quickforge", "lock"),
        "lock"
    )
end
