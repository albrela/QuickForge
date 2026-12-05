# Disposable LOTRO UI Edit Probe

This standalone plugin checks whether LOTRO's built-in UI Edit mode can select
and reposition plugin windows. It compares `Turbine.UI.Window`,
`Turbine.UI.Lotro.Window`, and `Turbine.UI.Lotro.GoldWindow`. It is not part of
QuickForge and is not included in normal deployment.

## Run

1. Run the VS Code task **QuickForge: Deploy UI Edit Probe**, or run
   `.\tools\deploy-ui-edit-probe.ps1`.
2. Run `/plugins refresh` and load **QuickForge UI Edit Probe**.
3. Find the three probe windows near the upper-left of the screen. The first is
   a plain dark window, the second is a silver LOTRO window, and the third is a
   gold LOTRO window.
4. With UI Edit mode off, note whether any window can be dragged.
5. Enable LOTRO's built-in UI Edit mode. Note which windows show the native
   selection/move control and whether dragging changes their positions.
6. Disable UI Edit mode and unload the probe. Copy the `[UiEditProbe]` output
   from chat, especially the `Activated`, `Deactivated`, `FocusGained`, and
   `FocusLost` events, plus each window's `zOrder`, `hasFocus`, and `visible`
   state.

The probe does not alter QuickForge settings or shortcuts.

## Check foreground-window stacking

1. Load the probe and note the initial window-state lines.
2. Click each probe window and note its activation/focus events.
3. Open a LOTRO window, such as the plugin manager, so it overlaps the probe
   windows. Check both visual stacking and whether the LOTRO window receives
   clicks in the overlap.
4. Run `/uieditprobe` while that window is open and record the probe windows'
   reported state.
5. Close the LOTRO window, click a probe window, then sample again.
6. Copy the relevant `[UiEditProbe]` output and include the LOTRO client
   version.

The probe uses the runtime's default Z-order and records both window
activation/deactivation and keyboard focus. Comparing these results separates
render stacking from focus behavior and shows whether a focus-based
Z-order change is worth testing in QuickForge.

## Check inventory visibility

The LOTRO API reference describes `Turbine.UI.Lotro.LotroUI.IsEnabled` and
the `Backpack1` through `Backpack6` UI elements. It does not specify whether
their enabled state tracks the inventory's open/closed state. Compare the
reported values in the client:

1. Load the probe and close all backpack windows.
2. Run `/uieditprobe` and copy the six `BackpackN enabled=...` lines.
3. Open the inventory with `I`, run `/uieditprobe` again, and copy the lines.
4. Close the inventory, run the command again, and compare the results.
5. If practical, repeat with additional backpack windows opened from the
   inventory UI.

The probe only calls `IsEnabled`; it does not change or reset built-in UI
state. The enabled state must be verified in LOTRO before QuickForge relies on
it as an inventory visibility signal.

## Observed result

The user reported that built-in UI Edit mode did not add native move controls
to any probe window. The silver and gold windows remained movable by their
title bars with UI Edit mode either enabled or disabled; the plain window could
not be moved. The LOTRO client version was not recorded.
