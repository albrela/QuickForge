# QuickForge Vision

QuickForge is a focused action-bar manager for The Lord of the Rings Online
(LOTRO). It is inspired by the value players have found in plugins such as
TonicBars and MysticBars, but it is a clean implementation, not a continuation
or feature-for-feature recreation of either project.

## Goal

Build an excellent, reliable and maintainable action-bar manager. QuickForge
should make it straightforward to:

- create bars containing real LOTRO Quickslots and use normal drag and drop;
- arrange bars freely and configure rows, columns, slot size and spacing;
- lock bars and provide a clear way to edit their configuration;
- collapse and expand bars reliably; and
- save and restore configuration reliably.

## Philosophy

Do the essential things extremely well. Keep QuickForge focused on action bars;
do not add features merely because earlier plugins had them. Every feature and
layer of complexity needs a clear reason, and stability and maintainability
take priority over feature count.

Preserve LOTRO's original, native look and feel as a high-priority product
goal. Action bars should feel at home in the game and provide a user experience
consistent with LOTRO, rather than imposing a competing visual style.

QuickForge should remain practical to understand and maintain over time. Favor
focused scope, readable code, documented decisions, automated tests for
portable logic and clear boundaries around LOTRO-specific behavior. This is a
maintenance strategy, not a promise of indefinite support.
