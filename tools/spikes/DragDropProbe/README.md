# Disposable LOTRO DragDrop Probe

This standalone plugin probes Quickslot drag/drop event order and runtime
event/`DragDropInfo` fields. It is not part of QuickForge and is not included in
normal deployment or LuaUnit tests. Its deployment safety and contents are
checked by `tools\test-deploy-dragdrop-probe.ps1`.

## Run

1. Run `.\tools\deploy-dragdrop-probe.ps1` or the VS Code task
   **QuickForge: Deploy DragDrop Probe**.
2. Run `/plugins refresh` and load **QuickForge DragDrop Probe**.
3. Find the dark probe panel labeled `DragDropProbe - event-only`, directly
   below QuickForge at screen position `(100, 150)`. This is a separate plugin,
   not the QuickForge bar.
4. Put a shortcut in a probe slot by dragging from a native LOTRO slot.
5. Drag the populated probe slot to another probe slot, to a native LOTRO slot,
   and to empty space. For each action, note what happens to the source after
   release and copy all `[DragDropProbe]` lines, including parent-window events.
6. Unload the probe.

The probe marks any received drop successful, matching QuickForge's current
target behavior but never clears a source. The probe retains its controls
through `_G.DragDropProbeRuntime`.
