local View=require("ui.roblox_view")
local SummonAdapter=require("adapters.summon")
local SupportAdapter=require("adapters.support")
local R={}
-- Explicit integration only. No executor globals, game input injection or network access.
function R.new(options)
    options=options or {}
    local run=game:GetService("RunService")
    local input=game:GetService("UserInputService")
    local http=game:GetService("HttpService")
    local gui=game:GetService("GuiService")
    local host={clock=os.clock,wall=os.time,store=options.store,play=options.playBridge,summon=SummonAdapter.bind(options.summonBridge),support=SupportAdapter.bind(options.supportBridge)}
    host.connectFrame=function(fn)
        local c=run.Heartbeat:Connect(fn)
        return function() c:Disconnect() end
    end
    host.createView=function(callbacks) return View.new(assert(options.parent,"PlayerGui parent required"),callbacks,input) end
    host.menuOpen=options.menuOpen or function()
        -- This detects Roblox menus and text focus only. Game panels require a game-provided adapter.
        if gui.MenuIsOpen or input:GetFocusedTextBox() then return true end
        return nil
    end
    host.encode=function(v) return http:JSONEncode(v) end
    host.decode=function(v) return http:JSONDecode(v) end
    if options.allowGraphics==true then
        host.graphics=function(q)
            local settings=UserSettings():GetService("UserGameSettings")
            settings.SavedQualityLevel=Enum.SavedQualitySetting["QualityLevel"..q]
            if settings.SavedQualityLevel==Enum.SavedQualitySetting["QualityLevel"..q] then return "confirmed" end
            return "requested"
        end
    end
    host.fps=options.setFps
    return host
end
return R
