# QuickForge testing strategy

## Objective

Testing supports long-term maintenance. It should make behavioral changes safe without creating a second project that imitates LOTRO.

## Development cycle

QuickForge uses Red-Green-Refactor:

1. RED: describe one behavior with the smallest failing test.
2. GREEN: implement only enough production code to pass.
3. REFACTOR: improve structure while all tests remain green.

A failed test must fail for the intended missing behavior, not because of a broken path, missing dependency, or syntax error.

## Test pyramid

### 1. Unit tests: automated and fast

Use LuaUnit with Lua 5.1 for:

- layout calculations;
- model state;
- validation and defaults;
- settings serialization preparation;
- settings migration;
- collapse/expand transitions;
- recovery from incomplete data.

These tests do not require LOTRO or Turbine.

### 2. Boundary tests: automated with minimal test doubles

Use small hand-written fakes for the exact interaction currently required:

- settings repository contract;
- control position/size calls;
- application-to-view coordination;
- event forwarding.

Do not model the complete Turbine API.

### 3. In-client self-tests: LOTRO runtime

A future development command such as `/quickforge test` may validate:

- Turbine packages imported;
- settings loaded;
- supported schema present;
- expected Quickslot count created;
- parent/visibility invariants;
- save/load callback completion.

These tests run in LOTRO and are separate from LuaUnit.

### 4. Manual smoke tests

Required for behavior that automation outside LOTRO cannot prove:

- real Quickslot drag and drop;
- activation of skills/items;
- icons and tooltips;
- mouse interaction and overlapping controls;
- UI scaling and resolution differences;
- PluginData persistence across reload/login;
- plugin unload/reload behavior.

Use `tests/integration/ManualTestPlan.md` and update it with each relevant behavior change.

### 5. Community compatibility tests

Pre-release builds should gather structured feedback across:

- different resolutions and UI scales;
- different classes and shortcut types;
- localized clients;
- fresh and migrated settings;
- multiple characters/accounts where relevant.

## Definition of done

A change is done when:

- a test first demonstrated the missing behavior where automation is appropriate;
- all LuaUnit tests pass on Lua 5.1;
- no unrelated refactoring is included;
- applicable manual smoke checks pass in LOTRO;
- public behavior and architecture documentation are updated;
- confirmed API quirks are recorded in `docs/LOTRO_API.md`.

## Playwright

Playwright is not used for the LOTRO plugin. LOTRO UI controls are not browser DOM elements. Playwright becomes relevant only if QuickForge later gains a separate web-based configuration or preview tool, and then it tests that web tool rather than LOTRO.
