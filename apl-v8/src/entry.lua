local App=require("app")
local Roblox=require("adapters.roblox")
local Entry={version=App.version}
-- The integrating game supplies a development-only store and authorized capabilities.
function Entry.new(options)
    assert(type(options)=="table" and options.userId,"options and userId required")
    return App.new(Roblox.new(options),tostring(options.userId))
end
return Entry
