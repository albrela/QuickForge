# QuickForge manual smoke test

## First development action: move shortcuts, not copy them

Reported behavior: dropping a skill/item shortcut onto a QuickForge slot leaves
the source shortcut in place. Expected behavior: the target receives it, the
source becomes empty, and the actual item remains in inventory.

## Installation and loading

- [ ] Deploy with `tools/deploy.ps1`.
- [ ] Development deployment displays startup/per-slot diagnostics in chat.
- [ ] Release deployment suppresses routine QuickForge diagnostics.
- [ ] Run `/plugins refresh`.
- [ ] QuickForge appears in the plugin manager.
- [ ] QuickForge loads without a Lua error.
- [ ] In Development mode, chat shows the same version suffix as the plugin manager.

## Hello Bar

- [ ] One bar is visible at the upper-left.
- [ ] Twelve Quickslots are visible in one row and aligned.
- [ ] The bar remains visible after loading has finished.
- [ ] With the bar locked, open a LOTRO window (such as the plugin manager)
  over its screen area and verify the window renders and receives clicks above
  the bar. Distinguish transparent-window bleed-through from actual hit-test
  obstruction. Close it and verify the bar remains visible and usable.
- [ ] If the bar still overlays the LOTRO window, run the disposable
  `UiEditProbe` and record its activation/deactivation, focus, and Z-order
  output while opening and closing the same window.
- [ ] In locked mode, empty slot backgrounds are transparent while populated
  shortcut icons remain visible.
- [ ] Populated shortcut icons retain the same brightness in both edit and
  locked modes.
- [ ] Empty Quickslots with hidden frames still accept skill and item drops
  while the bar is locked.
- [x] Native LOTRO baseline confirmed by the user on 2026-12-05: all native
  action-bar empty-slot backgrounds appear while any item or skill is dragged
  anywhere on screen, even when the pointer is over no bar or slot.
- [ ] During an external item or skill drag, verify QuickForge backgrounds
  appear from drag start even when the pointer is over no slot, then hide after
  release or drop. This remains blocked by the missing global drag-state API.
- [ ] With the bar locked, begin dragging a skill or item from elsewhere in
  LOTRO and hover over any QuickForge slot; verify every empty-slot background
  appears and remains visible while moving between QuickForge slots. Verify the
  backgrounds hide after dropping or leaving the bar and populated shortcuts
  remain unaffected.
- [ ] Drag a shortcut from a QuickForge slot and verify the empty-slot
  backgrounds appear from drag start until the drop or release.
- [ ] In Edit Mode, drag a skill from the skills panel and an item from the
  inventory onto empty QuickForge slots; verify each target receives its
  shortcut.
- [ ] A skill can be dragged onto a slot.
- [ ] An item can be dragged onto a slot.
- [ ] A shortcut shows the expected icon and tooltip.
- [ ] A shortcut activates normally.

## Reload

- [ ] Plugin unload does not leave duplicate UI controls.
- [ ] Plugin reload creates exactly one bar.
- [ ] No Lua errors appear in chat.

## Persistent bar

- [ ] Options-panel help text is hidden until hovering over the edit button and
  disappears after the pointer leaves it.
- [ ] Open QuickForge's plugin **Options** panel and select **Enter Edit Mode**;
  verify empty slot frames appear and are not black-filled.
- [ ] In Edit Mode, verify an always-visible transparent "QF Action Bar" handle
  appears with a 54px clear gap between it and the slot row (50px more than
  before), without any visible jump in the slot row, and can be dragged to
  move the bar. Verify locking hides the handle without moving the slots again.
- [ ] Compare the twelve-slot row with a native bar at the same UI scale;
  confirm QuickForge's 35px slots and zero gaps match its spacing.
- [ ] Hover over the move strip and verify a thin outline appears around the
  complete slot row; move the pointer away and verify it disappears.
- [ ] Verify the handle has no filled background and its small white "QF Action
  Bar" title stays visible throughout Edit Mode while the body outline appears
  only on hover.
- [ ] Hover over the move strip and verify a compact, dark tooltip with
  LOTRO-style serif lettering and a muted frame appears one Quickslot
  down-right from the pointer, above overlapping UI elements, with an
  approximately 80%-opaque black background. Verify its text sits close to the
  frame like a native tooltip and the tooltip stays on-screen near display
  edges. While dragging the bar, verify the tooltip
  stays where it first appeared instead of following the pointer. The hint
  should be localized and visually consistent with the tooltip shown by a
  Quickslot; on German clients it should read "KLICKEN UND ZIEHEN, UM LEISTE
  ZU BEWEGEN". Verify it remains mouse-transparent and does not block clicks.
- [ ] Verify the hover tooltip does not block Quickslot clicks or drops.
- [ ] While moving the label, verify the Quickslots remain exposed and
  still receive item and skill drops.
- [ ] Select **Lock Bar** and verify it hides empty-slot frames and saves the
  final position.
- [ ] Re-enter Edit Mode and verify the label returns above the restored
  bar position.
- [ ] Reopen Options and select **Lock Bar** to hide empty-slot frames.
- [ ] Verify empty slot frames disappear, populated icons remain visible, and
  Quickslots work normally after locking.
- [ ] With the bar locked, click a populated Quickslot and verify the skill or
  item still activates.
- [ ] With the bar locked, drop a skill and an item from the inventory onto
  QuickForge Quickslots and verify both are accepted.
- [ ] With the bar locked, move a shortcut between two QuickForge Quickslots
  and verify the target receives it and the source clears.
- [ ] With the bar locked, try dragging a QuickForge shortcut onto a native
  LOTRO bar and verify whether the native target accepts the move.
- [ ] Verify `/quickforge edit` and `/quickforge lock` still toggle the same
  states.
- [ ] With the bar locked, open and close the inventory with I. Empty-slot
  frames currently do not follow inventory visibility because LOTRO exposes no
  confirmed open/close signal to QuickForge.
- [ ] Reload the plugin and verify the current bar position is restored.
- [ ] In Development mode, verify routine shortcut and position
  saves do not print success messages; locking after Edit Mode prints one
  `[QuickForge] Saved bar settings` confirmation when selecting **Lock Bar**.
  Save failures must still be reported.
- [ ] Place one skill and one item in Quickslots, reload, and verify both restore.
- [ ] Verify an empty Quickslot reloads empty.
- [ ] Change shortcuts and verify PluginData saves complete without a Lua error.
- [ ] On a localized client, verify the saved PluginData file contains valid
  Lua and that position and shortcuts survive a reload.
- [ ] Before retesting an existing malformed PluginData file, back up and
  remove that specific file so LOTRO can load the new format.
- [ ] Load a corrupt or future-schema settings record and verify the bar falls back to safe v1 defaults.

## Shortcut move verification

- [ ] Drag a skill/item shortcut from an existing Quickslot into QuickForge:
  the target receives the shortcut and the source slot becomes empty.
- [ ] While holding a QuickForge shortcut outside its source slot, verify the
  source shortcut remains visible.
- [ ] Release a populated QuickForge slot over empty game space: the source
  remains populated. Off-bar removal is currently unsupported; native LOTRO
  bars should be used as a comparison for confirming the in-game behavior.
- [ ] Drag a shortcut from one QuickForge slot to another: the original remains
  visible while held and becomes empty after the drop is accepted.
- [ ] Drag a shortcut back onto its original slot before releasing: the
  shortcut remains in that slot.
- [ ] Clearing the moved shortcut from QuickForge does not recreate a copy in
  the source slot.
- [ ] The actual item remains in inventory; only its shortcut placement moves.

## Drag event-order diagnostics

- [ ] Record the deployed build version.
- [ ] In a native LOTRO bar, drag a shortcut off its source and release; note
  when the source disappears. Repeat by moving it to another native slot.
- [ ] Repeat those actions with a QuickForge source, and note whether it remains
  visible while the mouse is held and clears after release.
- [ ] Copy the `[QuickForge]` MouseDown, DragStart, MouseUp (including button),
  DragEnter, DragLeave, and DragDrop messages in order. Include the event-args
  fields and `drop successful` value; note if there is no event after release.
- [ ] Drag from a native LOTRO slot into QuickForge and note whether the native
  source clears and the QuickForge target receives the shortcut.

Record the LOTRO update, resolution, UI scale, character class, locale, and result when running this plan.

### Empty-slot rendering (unresolved)

The user reports no visible difference between edit and locked modes. This
remained true after setting the bar and Quickslot solid background colors to
transparent. Determine whether the frame is native Quickslot artwork and
whether it can be hidden without disabling drag-and-drop before considering
this behavior complete. A later parent-window opacity probe visibly faded
populated shortcuts too. The current implementation isolates opacity in a
child window per Quickslot; verify that this hides empty frames while keeping
populated icons and empty-slot drop targets unaffected.

### Observed failure

On the German client at 3840x1600 (UI scale not recorded), build `0.0.1+b167`
left the QuickForge shortcut populated after a drag into empty game space. The
DragStart/DragLeave variant was later reported to make no visible difference.
A later diagnostic showed its DragLeave callbacks with
`tracked source cleared=false` for every slot.

On build `0.0.1+83b7`, the user reported a `MouseUp` callback before `DragLeave`
while the mouse button was still physically held. Treating that callback as
proof of release caused the source shortcut to disappear while dragging. The
current implementation ignores that early MouseUp unless the source has
already been marked pending; off-bar release behavior still needs verification.

On build `0.0.1+c836`, moves between QuickForge slots worked. A QuickForge
shortcut dropped onto a native LOTRO slot remained in QuickForge; a native
shortcut dropped onto QuickForge remained in the native source slot; and
releasing a QuickForge shortcut over empty space produced no event after
DragLeave. Cross-bar and off-bar removal therefore remain unresolved.

The later DragLeave diagnostic showed `args=` empty and
`drop successful=unavailable`, confirming that the event provides no
completion data in the tested client. The disposable probe also found
`IsSuccessful()` already true before setting it, no mouse-button state method
on `Turbine.UI.Display`, and no source-control accessor on the wrapped
`DragDropInfo`.

The event-only probe additionally logged `MouseDown`, `MouseUp`, and
`MouseClick` on both its Quickslots and parent window. The source Quickslot's
`MouseUp` still came before `DragEnter`/`DragLeave`; the parent received no
mouse callbacks, and no event followed `DragLeave` after release outside the
probe. This rules out parent-window bubbling for that setup, not every possible
LOTRO input route.

MysticBars' public `QuickslotList.lua` calls `SetShortcut(nil)` on the tracked
source during `DragLeave`; it does not wait for `MouseUp` there. The user
reports that clearing on leave flickers and prevents safely returning to the
source slot, so this is not an acceptable QuickForge behavior. Its Jan. 12,
2024 “Fixing Quickslot Moves” commit leaves that drag handler unchanged. The
exact v3.2.6 archive confirms it caches the source on `MouseDown`, clears and
saves it on `DragLeave`, then reconstructs an internal move at `DragDrop`;
there is no release handler in that path.
