# QuickForge

QuickForge is a new, focused action-bar manager for The Lord of the Rings Online.

It is inspired by the experience of using TonicBars and MysticBars, but it is a clean implementation rather than a fork. The intent is to provide reliable configurable LOTRO Quickslot bars while keeping the codebase understandable and realistically maintainable over the long term.

## Status

Early development. v0.1 adds character-scoped bar position and shortcut persistence, with schema validation and migration to a stable v1 payload.

## Principles

- Be an excellent action-bar manager first.
- Prefer a small reliable core over a large collection of partial solutions.
- Use test-driven development for testable behavior.
- Keep LOTRO/Turbine integration thin and explicit.
- Document decisions and runtime quirks.
- Develop publicly so maintenance does not depend on undocumented knowledge.

## Repository structure

```text
src/QuickForge/              LOTRO runtime source
tests/unit/                 LuaUnit tests for pure Lua logic
tests/support/              minimal test doubles
tests/integration/          manual LOTRO smoke-test plans
tests/vendor/               local LuaUnit single-file dependency
tools/test.ps1              test runner
tools/deploy.ps1            deployment into the LOTRO Plugins directory
tools/package.ps1           release ZIP builder
docs/                       vision, architecture, testing and roadmap
```

## LOTRO API documentation

QuickForge uses the [local SSG U24 Lua documentation](docs/SSG_U24_LuaDocumentation/Turbine.html)
for reference when developing against the LOTRO/Turbine API. This external
documentation snapshot is local-only and excluded by Git; see
[`docs/LOTRO_API.md`](docs/LOTRO_API.md) for QuickForge API usage, policy, and
confirmed runtime quirks.

## Requirements

- Windows with PowerShell
- Lua 5.1 available as `lua.exe`
- VS Code with Lua Language Server and the LotRO API extension
- LOTRO for integration testing

Verify the interpreter:

```powershell
lua -v
```

The result must report Lua 5.1.

## Install LuaUnit

LuaUnit is a test library, not a VS Code extension. QuickForge vendors its single-file distribution only for tests.

```powershell
.\tools\install-luaunit.ps1
```

The script downloads `luaunit.lua` into `tests/vendor/`. The file is intentionally ignored by Git in this starter; pin and commit it later if fully reproducible offline builds are preferred.

## Run tests

```powershell
.\tools\test.ps1
```

The initial test intentionally describes the first pure behavior: calculating slot positions in a bar layout.

## Deploy to LOTRO

Default destination:

```text
%USERPROFILE%\Documents\The Lord of the Rings Online\Plugins\QuickForge
```

Deploy:

```powershell
.\tools\deploy.ps1
```

The default `Development` build writes detailed diagnostics to LOTRO chat. For
a quieter player-facing build, deploy with:

```powershell
.\tools\deploy.ps1 -BuildMode Release
```

Release builds suppress routine diagnostics; unexpected Lua errors are not
caught or hidden and remain visible through LOTRO's error reporting. The
deployment script replaces the target directory, and only accepts a path ending
in `Plugins\QuickForge` to reduce the risk of deleting an unrelated directory.

Override the destination when required:

```powershell
.\tools\deploy.ps1 -PluginDirectory "D:\My LOTRO Data\Plugins\QuickForge"
```

Then use `/plugins refresh` and the LOTRO plugin manager.
Each deployment gets a four-digit UTC time-based hexadecimal suffix, shown in
the plugin manager version and, in Development builds, the in-game load
diagnostic. This short development identifier wraps after 65.536 seconds; it
is intended to identify recent local deploys, not to serve as a globally
unique release version.

## Build a v0.1 release package

Run the full automated checks, then build the player-facing ZIP:

```powershell
.\tools\test.ps1
.\tools\package.ps1
```

The package is written to the ignored `dist\QuickForge-0.1.0.zip`. It contains
the release-mode plugin under `QuickForge\`, an `INSTALL.md` guide, and the
MIT license. The plugin manager version retains a short build identifier while
the release number remains centrally managed in `Version.lua`. Review
[`tests/integration/ManualTestPlan.md`](tests/integration/ManualTestPlan.md)
and complete the required LOTRO smoke tests before publishing.

Open QuickForge's **Options** panel and select **Enter Edit Mode** to show
empty-slot frames and an always-visible transparent move handle above the bar.
Its smaller white "QF Action Bar" title stays visible in Edit Mode; the label
and prefix are source-level defaults intended for later customization. The
handle has a 54px gap above the slots (50px more than before), and entering or
leaving Edit Mode does not reposition the slot row. Hovering shows a localized
hint one Quickslot down-right from the pointer, with an 80%-opaque black
background and tight text padding. The hint stays at its initial hover position
while the bar is dragged and is drawn above overlapping UI without intercepting
mouse input. QuickForge starts with twelve 35px slots in one row, with no gaps, to compare
its spacing directly with a native action bar. Selecting
**Lock Bar** fixes the bar's position and hides empty slots and the move strip.
It does not lock Quickslot shortcuts: slots remain clickable, accept drops, and
allow shortcuts to be moved while the bar is locked, like native LOTRO bars.
A separate **Fixed** mode is not available yet; LOTRO's documented API does not
expose a way to prevent dragging from a Quickslot while preserving activation.
When a drag starts from a QuickForge Quickslot or enters one of its slots, all
empty-slot backgrounds temporarily appear as drop-target cues. For an external
drag, the documented API only lets QuickForge detect it after it enters the
bar. Hover over the edit button for its help text.
`/quickforge edit` and `/quickforge lock` remain available. LOTRO does not
currently expose a confirmed inventory-open signal, so empty-slot frames do not
automatically appear when the inventory is opened.

## TDD workflow

1. Add one failing test.
2. Run `tools/test.ps1` and verify the expected failure.
3. Implement the minimum production code.
4. Run all tests until green.
5. Refactor while staying green.
6. Deploy and execute the relevant LOTRO smoke test.

See `docs/TESTING.md` for the complete strategy.

## License

QuickForge is licensed under the MIT License. See `LICENSE`.
