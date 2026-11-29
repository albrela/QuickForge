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
- [ ] Six Quickslots are visible and aligned.
- [ ] The bar remains visible after loading has finished.
- [ ] The bar's Z-order does not obstruct other LOTRO UI controls.
- [ ] Empty Quickslots are visible before adding shortcuts.
- [ ] A skill can be dragged onto a slot.
- [ ] An item can be dragged onto a slot.
- [ ] A shortcut shows the expected icon and tooltip.
- [ ] A shortcut activates normally.

## Reload

- [ ] Plugin unload does not leave duplicate UI controls.
- [ ] Plugin reload creates exactly one bar.
- [ ] No Lua errors appear in chat.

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
