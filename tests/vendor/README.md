# Test dependencies

Run `tools/install-luaunit.ps1` to place the single-file LuaUnit distribution here as `luaunit.lua`.

On Windows, if PowerShell blocks script execution, run this from the repository root:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\install-luaunit.ps1
```

LuaUnit is a development/test dependency and is not deployed to LOTRO.
