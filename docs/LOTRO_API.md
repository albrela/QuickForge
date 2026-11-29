# LOTRO API

QuickForge targets Lua 5.1 and the current LOTRO Turbine API.

## Development

VS Code extension:

LotRO API
Publisher: lunarwtr

Provides IntelliSense and Lua Language Server integration.

## References

LOTRO Lua documentation:
https://github.com/Goldbishop/Lotro_LUA

For local API lookup, QuickForge also keeps the SSG U24 Lua documentation
snapshot at `docs/SSG_U24_LuaDocumentation/`. It is an external reference
collection, not part of this repository, and is intentionally excluded from
Git by `.gitignore`.

## QuickForge API usage

QuickForge primarily relies on:

- Turbine
- Turbine.UI
- Turbine.UI.Lotro
- Turbine.UI.Lotro.Quickslot
- Turbine.UI.Lotro.Shortcut
- Turbine.PluginData

## Policy

- Do not invent or assume Turbine API members.
- Verify uncertain behavior against available documentation and the real client.
- Runtime behavior takes precedence over IntelliSense assumptions.
- Record confirmed quirks here with reproduction steps and the observed LOTRO update/client version.

## Hello Bar implementation notes

- `Turbine.UI.Lotro.Quickslot` inherits `Turbine.UI.Control` and provides
  `SetAllowDrop`, `SetShortcut`, and shortcut drag/drop events.
- The U24 Lua docs describe `Quickslot.ShortcutChanged` as firing when its
  shortcut changes, with no documented release or drag-completion fields in
  its arguments. It may help observe slot mutations, but it cannot by itself
  distinguish a completed drop from an early clear. `Quickslot.DragDrop` is
  documented as firing when a drag/drop operation completes; runtime probes
  have seen it on receiving slots, not on the source after an off-slot release.
  The docs list no `DragEnd`, `DragFinished`, or `DropComplete` event.
- Quickslot `DragDrop` arguments expose `DragDropInfo`; LOTRO's Quickslot
  drag/drop info provides `GetShortcut()`, and its base class provides
  `SetSuccessful(boolean)`. QuickForge tracks a candidate source on `MouseDown`,
  marks it pending on `DragLeave`, and clears it on a later `MouseUp` or an
  accepted drop onto another QuickForge slot. A user test on build `0.0.1+83b7`
  reported `MouseUp` before `DragLeave` while the mouse was still physically
  held, so `MouseUp` is not always a reliable release signal. Off-bar release
  detection remains unresolved. Re-entering the source cancels the pending
  clear. On build `0.0.1+c836`, the user reported no QuickForge event after
  `DragLeave` when releasing into empty space or dropping onto a native LOTRO
  bar; the QuickForge source remained populated in both cases. Drops from a
  native LOTRO slot into QuickForge populated the target but also left the
  native source populated, even though QuickForge marks the drop successful.
  A later diagnostic found no fields on the `DragLeave` args and no
  `DragDropInfo` success state there. The documented drag/drop info exposes the
  shortcut and success flag, but no source-control accessor.
- A disposable in-client probe found `DragDropInfo.IsSuccessful()` already
  `true` before QuickForge called `SetSuccessful(true)`. The wrapped runtime
  implementation exposed only `__gc`; the displayed `Turbine.UI.Display` API
  had mouse position methods but no mouse-button state query. This gives
  QuickForge no confirmed completion signal for a drop outside its own slots and
  no reference to clear a native LOTRO source slot.
- A later event-only probe installed `MouseDown`, `MouseUp`, and `MouseClick`
  handlers on both its Quickslots and parent `Turbine.UI.Window`. The source
  Quickslot's `MouseUp` still preceded `DragEnter`/`DragLeave`; the parent
  received no mouse callbacks, and no event followed `DragLeave` when the drag
  was released outside the probe. This rules out parent-window bubbling in
  this setup, but does not establish that no other LOTRO input route exists.
- MysticBars' public [`QuickslotList.lua`](https://github.com/MyysticOwl/MysticBars/blob/64d4a92e768f6c9bffd85d9455d3a50e6c2dcc22/Bars/Core/QuickslotList.lua)
  records its own source slot on `MouseDown` and calls `SetShortcut(nil)` for
  that slot in `DragLeave`; its destination handler then updates its own bars.
  It does not wait for `MouseUp` in that code path, and its origin tracking is
  limited to MysticBars bars. This differs from QuickForge's `Undefined`
  shortcut clear and conflicts with the reported in-client timing. The user
  rejected clearing on `DragLeave` as flickery and non-reversible when moving
  back to the source; QuickForge must not adopt that behavior.
  The QuickslotList change in MysticBars' [“Fixing Quickslot Moves” commit](https://github.com/MyysticOwl/MysticBars/commit/ab5af02ef409c8d77630b54a25bf44cd5ea1b3a7)
  only changes the `SaveQuickslots` bar ID argument; its drag handlers still
  clear on `DragLeave`. The public implementation caches source and target
  shortcut data, then replaces both slots on `DragDrop`, which can explain
  moves between its own bars without providing release-time clearing.
  Inspection of the exact [MysticBars v3.2.6 archive](https://www.lotrointerface.com/downloads/info370-TonicBars.html)
  confirms the same behavior: `MouseDown` caches the origin; `DragLeave`
  clears and saves it; `DragEnter` captures the destination's current shortcut;
  and `DragDrop` writes the cached origin and destination values into the two
  slots. There is no `MouseUp` handler in this path. Thus the reported
  “basically working, but ugly” result is consistent with the code: internal
  moves are reconstructed at the destination, while the origin is cleared
  during the drag. This is not a suitable model for QuickForge' required
  visible-and-reversible source behavior.
- Initialize empty Quickslots with a `Turbine.UI.Lotro.Shortcut` of type
  `Undefined` and empty data, as shown in the Quickslot `SetShortcut` API
  example.
- `Turbine.UI.Window` is the top-level bar container. Its controls are retained
  in `_G.QuickForgeRuntime` after the entry script finishes.
- Native Quickslot behavior is used for shortcuts and activation. QuickForge
  can complete moves between its own Quickslots. Cross-bar moves and off-bar
  removal remain unresolved in the QuickForge implementation because the tested
  client sends no QuickForge completion event after `DragLeave`.
- LOTRO `import "QuickForge.Core.BarLayout"` executes the module but does not
  expose the module's Lua `return` value. Runtime modules imported this way
  must also publish any entry-point API through `_G` or another explicit
  LOTRO namespace.

## Drag-off removal test

QuickForge considers off-bar removal unsupported until LOTRO exposes a
confirmed, reliable drop-cancellation or drop-completion signal. Native LOTRO
bars do remove shortcuts when released into empty game space, so this is not
presented as an impossible or non-existent client behavior. It is a limitation
of the QuickForge/Turbine integration available for testing: no documented or
verified QuickForge event identifies a completed off-bar release.

On the German client at 3840x1600 (UI scale not recorded), build
`0.0.1+b167` was tested by dragging a populated QuickForge Quickslot into empty
game space. The shortcut remained in its source slot. A later implementation
cleared the source as soon as the drag left, earlier than LOTRO's native
behavior. On build `0.0.1+83b7`, the user reported `MouseUp` occurring while
the pointer was still held and before `DragLeave`; clearing on that early
callback again made the source disappear too soon. The current implementation
keeps the source visible on that event order, but a reliable off-bar release
signal has not yet been confirmed.
