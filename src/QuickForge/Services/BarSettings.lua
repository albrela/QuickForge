import "Turbine"

---@class BarSettings
local BarSettings = {}

---Loads settings through Turbine.PluginData.
---@param key string PluginData key.
---@param callback fun(data:table|nil):nil Callback with loaded data.
---@return nil
function BarSettings.load(key, callback)
    assert(type(key) == "string" and string.match(key, "^[%a%d]+$") ~= nil,
        "PluginData key must contain only alphanumeric characters")
    Turbine.PluginData.Load(
        Turbine.DataScope.Character,
        key,
        function(loaded)
            callback(loaded)
        end
    )
end

---Saves settings through Turbine.PluginData.
---@param key string PluginData key.
---@param data table Settings payload.
---@param callback fun(success:boolean,message:string|nil):nil Save result callback.
---@return nil
function BarSettings.save(key, data, callback)
    assert(type(key) == "string" and string.match(key, "^[%a%d]+$") ~= nil,
        "PluginData key must contain only alphanumeric characters")
    Turbine.PluginData.Save(
        Turbine.DataScope.Character,
        key,
        data,
        callback
    )
end

_G.BarSettings = BarSettings

return BarSettings
