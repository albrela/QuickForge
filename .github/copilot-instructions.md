# QuickForge Copilot Instructions

QuickForge is a from-scratch action bar manager written for LUA 5.1 and the LOTRO Lua/Turbine API.

Read `docs/VISION.md` before making architectural or product decisions.
Read `docs/ARCHITECTURE.md` before introducing new modules or abstractions.
Read `docs/TESTING.md` before changing or adding tests.
Consult `docs/ROADMAP.md` before implementing functionality that has not
already been requested.

## Product philosophy

- Keep QuickForge focused on being an excellent action-bar manager.
- Do not recreate TonicBars or MysticBars feature-for-feature.
- Do not add speculative features or abstractions.
- Prefer explicit, readable Lua 5.1 code over clever or generic infrastructure.
- Do not invent Turbine classes, methods, events, or enum values.
- Treat LOTRO runtime behavior as authoritative and document confirmed quirks in `docs/LOTRO_API.md`.
- Every first-party Lua function, including local helpers and test methods, must have an EmmyLua documentation block. Describe its purpose and document every parameter and return value with LuaLS annotations; never leave an undocumented function. Exclude vendored third-party code.
- Document public Lua module APIs with accurate parameter and return types so LuaLS hover information is useful. Keep annotations consistent with actual runtime behavior; do not claim stricter types or guarantees than the code provides.

## Test-driven development is mandatory

For every behavior change, follow Red-Green-Refactor:

1. RED: add or modify the smallest test that describes the requested behavior and run it to verify that it fails for the expected reason.
2. GREEN: implement only the minimum production code required to pass that test.
3. REFACTOR: improve names and structure without changing behavior; run all tests again.

Never write production behavior first and add tests afterward, unless the code is an explicitly marked disposable LOTRO API spike. Convert knowledge from a spike into tests before integrating it into production code.

Before reporting completion:

- run `tools/test.ps1`;
- report the test command and result;
- identify behavior that can only be verified in the LOTRO client;
- update `tests/integration/ManualTestPlan.md` when integration behavior changes.

## Testability boundaries

- Keep models, validation, layout calculations, state transitions, and configuration migration independent from Turbine.
- Put direct Turbine API interaction behind small platform/UI boundaries.
- Do not build a complete Turbine mock framework. Mock only the API surface required by the current test.
- Unit tests use LuaUnit and Lua 5.1.
- Tests must be deterministic and must not require LOTRO.
- Real Quickslot behavior, drag and drop, rendering, UI scale, mouse interaction, and PluginData integration require LOTRO smoke tests.

## Development principles

- Target the LOTRO Lua environment and Lua 5.1.
- Use the Turbine API available to LOTRO plugins.
- Do not assume modern Lua features are available.
- Keep modules focused on one responsibility.
- Avoid unnecessary abstraction layers.
- Avoid premature generalization.
- Prefer readable explicit code over clever code.
- Do not introduce dependencies unless necessary.

## Architecture

Runtime plugin code belongs under:

`src/QuickForge/`

Development/build tooling belongs under:

`tools/`

Documentation belongs under:

`docs/`

Do not treat the LOTRO Plugins directory as the source repository.

## Change discipline

When implementing a feature:

1. Determine the smallest required change.
2. Reuse the existing architecture when appropriate.
3. Do not refactor unrelated code.
4. Do not add functionality beyond the requested scope.
5. Keep persisted configuration backward-compatible when practical.
6. Explain architectural changes before making large structural changes.

## Current development strategy

Build QuickForge vertically rather than implementing all features at once.

The first milestone is a minimal working action bar:

- plugin loads successfully
- one bar is displayed
- it contains LOTRO Quickslots
- shortcuts can be placed on those Quickslots
- useful diagnostic output exists

Settings, profiles, triggers and advanced behavior come later.

# Personal development preferences

- Prefer practical solutions over theoretical abstractions.
- Explain architectural decisions and their tradeoffs.
- Do not refactor unrelated code while implementing a feature.
- Prefer maintainable, explicit code over clever solutions.
- When suggesting a new abstraction, explain what current problem it solves.
- Give concrete paths and commands when describing development workflows.

## Repository and commit rules

- Keep the initial commit focused on the complete Hello Bar milestone, not as
  a collection of unrelated test, documentation, or tooling changes.
- Do not commit generated build output, `.plugindata` files, logs, local Lua
  executables, vendored test downloads, or user-specific VS Code settings.
- The external SSG U24 Lua documentation snapshot under
  `docs/SSG_U24_LuaDocumentation/` is a local reference and must remain
  ignored. README and LOTRO API documentation may link to or describe it.
- Commit confirmed LOTRO runtime behavior and integration limitations to
  `docs/LOTRO_API.md`; do not present Turbine API assumptions as confirmed.
- Update `tests/integration/ManualTestPlan.md` whenever LOTRO-only behavior,
  drag/drop behavior, UI behavior, or deployment behavior changes.
- Commit messages must describe the behavior and why it matters, not only list
  changed files. Include test scope and any client-only verification gaps.

## LOTRO API

QuickForge targets the LOTRO Lua/Turbine API.

Do not invent Turbine classes, methods, events or enum values.

When implementing functionality that depends on the LOTRO API:

1. Prefer API definitions available in the workspace/tooling.
2. Verify uncertain Turbine API behavior against the LOTRO API documentation.
3. Treat undocumented behavior as unverified.
4. Prefer a small in-game experiment when API behavior is uncertain.
5. Document confirmed LOTRO-specific quirks in `docs/LOTRO_API.md`.

The VS Code LotRO API extension is used for IntelliSense,
but IntelliSense alone must not be treated as proof of runtime behavior.
