# QuickForge architecture

## Runtime

- Lua 5.1
- LOTRO Turbine API
- source repository separate from the installed LOTRO plugin

## Source and deployment

The repository is the source of truth. `tools/deploy.ps1` copies only `src/QuickForge` into the LOTRO Plugins directory. Tests, documentation, Git metadata, and development tools are never deployed.

## Architectural boundaries

### Pure Lua core

Code in the core/model area should not depend directly on `Turbine` when it can be expressed as pure behavior:

- layout calculations;
- bar configuration and defaults;
- validation;
- collapse/expand state transitions;
- stable identifiers;
- settings schema and migrations.

This code is developed with TDD and tested by LuaUnit under Lua 5.1.

### LOTRO integration

Direct calls to the Turbine API belong in thin UI/platform modules:

- creating Controls and Quickslots;
- handling LOTRO events;
- drag and drop;
- PluginData load/save;
- rendering and input.

Only the smallest current API surface is wrapped or mocked. QuickForge must not create a general-purpose Turbine emulator.

## Dependency direction

```text
LOTRO UI / Platform -> application/core -> model and pure functions
```

Pure core modules must not import UI or platform modules.

## TDD as an architectural constraint

A feature that is difficult to unit-test is a signal to examine whether game integration and portable behavior have been mixed. Do not distort simple UI code merely to reach artificial coverage, but extract meaningful rules and state transitions from Turbine controls.

## Diagnostics and errors

- Development deployments enable detailed startup and per-slot diagnostics in LOTRO chat.
- Release deployments suppress routine diagnostics; they do not catch or hide unexpected Lua errors, so LOTRO can report the original failure.
- When a recoverable, player-actionable failure exists, report it once with concise guidance. Keep implementation details in development diagnostics and avoid repeated or modal alerts.
- Do not add broad protected calls around startup or setter-style API calls without a specific recovery path.

## Initial structure

```text
src/QuickForge/
  QuickForge.plugin
  Main.lua
  Core/
  Model/
  Services/
  UI/
  Platform/
```

Directories are created as needed, not speculatively.
