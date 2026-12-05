# Disposable LOTRO DragDrop Probe

This standalone plugin probes Quickslot drag/drop event order and runtime
event/`DragDropInfo` fields, including whether undocumented `DragStart` event
fields can cancel starting a Quickslot drag. It is not part of QuickForge and is
not included in normal deployment or LuaUnit tests. Its deployment safety and
contents are checked by `tools\test-deploy-dragdrop-probe.ps1`.

## Run

1. Run `.\tools\deploy-dragdrop-probe.ps1` or the VS Code task
   **QuickForge: Deploy DragDrop Probe**.
2. Run `/plugins refresh` and load **QuickForge DragDrop Probe**.
3. Find the probe panel directly below QuickForge at screen position
   `(100, 150)`. It has three Quickslots: slot 1 sets `args.Cancel = true` on
   `DragStart`, slot 2 sets `args.Handled = true`, and slot 3 is an unchanged
   baseline.
4. Put the same expendable shortcut in all three probe slots by dragging from a
   native LOTRO slot.
5. Try dragging each probe shortcut to empty space and to a native LOTRO slot.
   Record whether a drag starts, whether it can be dropped, and any effect on
   the source. Compare slots 1 and 2 with baseline slot 3.
6. Copy all `[DragDropProbe]` lines, including the `DragStart` arguments, then
   unload the probe.

The probe marks any received drop successful, matching QuickForge's current
target behavior, but never clears a source. The `Cancel` and `Handled` fields
are undocumented experimental assignments, not supported production APIs. The
probe retains its controls through `_G.DragDropProbeRuntime`.
