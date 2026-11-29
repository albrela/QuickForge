if _VERSION ~= "Lua 5.1" then
    error("QuickForge tests require Lua 5.1, found " .. tostring(_VERSION))
end

package.path = table.concat({
    "./?.lua",
    "./?/init.lua",
    package.path
}, ";")

require("tests.unit.BarLayoutTest")
require("tests.unit.ShortcutMoveTest")
local lu = require("tests.vendor.luaunit")
os.exit(lu.LuaUnit.run())
