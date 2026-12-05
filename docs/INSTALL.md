# QuickForge 0.1.0

## Install

1. Extract the `QuickForge` folder from this archive into your LOTRO Plugins
   directory. The plugin file should be at
   `Plugins\QuickForge\QuickForge.plugin`, not nested inside a second
   `QuickForge` folder.
2. The default Windows directory is
   `%USERPROFILE%\Documents\The Lord of the Rings Online\Plugins`.
3. In LOTRO, run `/plugins refresh`, then load **QuickForge** in the plugin
   manager.

The archive includes the QuickForge plugin, this guide, and the MIT license.
No separate Lua runtime or plugin dependency is required in LOTRO.

## Use

- Open QuickForge in the plugin manager and choose **Enter Edit Mode** to show
  the move handle and empty-slot frames.
- Drag shortcuts onto the twelve Quickslots. The bar stores its position and
  shortcuts for the current character.
- Choose **Lock Bar** to fix the bar position and hide empty-slot frames. This
  does not prevent clicking or moving shortcuts.
- Use `/quickforge edit` and `/quickforge lock` to change those modes.

## Known limitations

- QuickForge provides one horizontal twelve-slot bar; bar count, rows,
  columns, slot size, and spacing are not user-configurable.
- LOTRO does not expose a global drag-state signal to plugins. For external
  drags, empty-slot backgrounds appear only after the pointer enters QuickForge.
- Empty-slot backgrounds do not automatically follow LOTRO inventory
  visibility.

When reporting a problem, include the plugin version shown in the plugin
manager, your LOTRO client version, locale, resolution, and UI scale.
