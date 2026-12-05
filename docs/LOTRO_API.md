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

See [LOTRO_API_POTENTIALS.md](./LOTRO_API_POTENTIALS.md) for user-facing
capabilities that depend on additional LOTRO API support.

## PluginData

- QuickForge character-scoped PluginData keys must contain only alphanumeric
  characters. The runtime rejects keys containing punctuation.
- In the tested runtime, `QuickForge.PersistentBar` failed with
  `The key contains invalid characters!`; `QuickForgePersistentBar` is the
  current safe key.
- PluginData serialized numeric values using the active locale's decimal
  separator on a German client. The saved file contained invalid Lua such as
  `[1,000000]` and `1,000000`, causing `']' expected near ','` on reload.
  QuickForge now stores positions, schema version, and shortcut types as
  decimal-free strings, and uses string slot keys to avoid locale-formatted
  numeric table keys. This was observed in the client's generated file; verify
  persistence again in LOTRO after upgrading. Existing files with this invalid
  syntax must be backed up and removed before LOTRO can parse settings again;
  the new format prevents future saves but cannot repair a file that fails to
  parse.

## UI Edit mode

- In a user-run probe, enabling LOTRO's built-in UI Edit mode did not add a
  selection or move control to plugin windows. A plain `Turbine.UI.Window`
  could not be moved, while `Turbine.UI.Lotro.Window` and
  `Turbine.UI.Lotro.GoldWindow` were independently movable through their title
  bars regardless of UI Edit mode. The LOTRO client version was not recorded.
  QuickForge cannot rely on built-in UI Edit mode to position its current
  borderless bar.
- QuickForge uses a narrow, edit-only `Turbine.UI.Label` in a separate window
  above its Quickslots as a move handle, with a small visual gap above the
  slot row. The slot window never changes size, position, or child-slot
  coordinates when Edit Mode is toggled; the handle follows the bar using
  documented mouse-position and mouse events. Hover instructions use a
  mouse-invisible window positioned one Quickslot down-right from the pointer.
  Its screen position is fixed on hover and does not follow the pointer as the
  bar is dragged. The tooltip is styled after LOTRO's Quickslot hints with the
  documented `TrajanPro13` font, an 80%-opaque black background on an
  `AlphaBlend` label, tight text padding, and a muted frame. A separate
  transparent text label uses `Overlay` so it does not cover the background.
  The mouse-invisible tooltip window requests Z-order 1000 to render over
  overlapping UI without intercepting input; verify the stacking in LOTRO. The
  move handle itself has a transparent background. These are visual imitations,
  not native LOTRO controls. The label's
  `SetOutlineColor` outlines text only and requires `FontStyle.Outline`; it
  does not draw a control border. Dragging and drop coexistence still require
  verification in LOTRO.
- The local U24 API snapshot lists no dedicated progress/loading-bar control
  suitable for a draggable header. Do not substitute an unrelated scrollbar
  or guess native action-bar asset IDs.
- `Turbine.Engine.GetLocale()` is documented to return the application's
  locale identifier. QuickForge uses a German move tooltip for `de*` locales
  and English otherwise; other translations are not yet provided.
- `Quickslot:SetAllowDrop(false)` disables accepting drops onto the slot; the
  documented API has no setting to disable dragging from a Quickslot. QuickForge
  keeps incoming drops and its own slot-to-slot moves enabled while the bar is
  locked; locking only fixes the bar's position. A separate Fixed mode is not
  implemented because the documented API provides no source-side drag-disable
  setting that preserves Quickslot activation. Cross-bar drops still require
  in-client verification.
- In-client observation on 2026-12-05 confirmed native action bars reveal all
  empty-slot backgrounds while any item or skill is dragged across the screen,
  even when the pointer is not over a bar or slot. The DragDropProbe runtime
  output showed no global drag event or query in the exposed `Display` or
  `LotroUI` members; its drag callbacks were associated with individual
  Quickslots. QuickForge can show the cue for its own Quickslot `DragStart` and
  while an external drag is over QuickForge slots (`DragEnter`/`DragLeave`),
  but cannot currently match the native global behavior. Track the missing
  signal in [LOTRO_API_POTENTIALS.md](./LOTRO_API_POTENTIALS.md).
- A previous full-bar drag overlay intercepted Quickslot input and prevented
  shortcut drops while editing. Do not restore an overlay across the slots.
- The U24 API documentation lists `MouseEnter` and `MouseLeave` events on
  `Turbine.UI.Control`, but no cursor property or cursor-setting method. A
  plugin can use hover events to show a visual move cue, but changing the actual
  mouse pointer is not supported by the documented API. Do not call an
  undocumented cursor setter without first verifying it in a disposable
  in-client probe.
- The U24 docs say `Control:SetZOrder(value)` controls relative rendering:
  controls with higher values render above lower values. `Turbine.UI.Window`
  also documents `Activate()`, which brings that window to the front, and
  `Activated`/`Deactivated` events for entering or leaving the foreground.
  Keyboard focus is exposed separately through `FocusGained`, `FocusLost`, and
  `HasFocus()`. The reference documents no modal flag, global foreground-window
  query, or explicit deactivate method. Removing QuickForge's fixed Z-order did
  not visibly change overlap in the user's client; whether the remaining
  overlap is transparent-window bleed-through or true stacking/hit-test
  obstruction is not yet established. The disposable UI Edit probe now records
  activation, focus, and runtime Z-order so a focus-driven stacking approach
  can be evaluated before changing production behavior.

## Built-in UI enabled state

- The user tested `Turbine.UI.Lotro.LotroUI.IsEnabled` for
  `Backpack1` through `Backpack6`. All six returned `true` both while the
  inventory was open and while it was closed. The LOTRO client version was not
  recorded. This API reports the enabled state, not the current visibility of
  the inventory window, and must not be used to detect inventory open/close.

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
  completes moves between its own Quickslots only in Edit Mode. Locked slots
  reject incoming drops and do not accept QuickForge-internal moves. Cross-bar
  moves and off-bar removal remain unresolved in the QuickForge implementation
  because the tested client sends no QuickForge completion event after
  `DragLeave`.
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
