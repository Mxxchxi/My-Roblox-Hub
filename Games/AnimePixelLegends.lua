-- My Roblox Hub | Anime Pixel Legends Summon UI diagnostics
local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local uiName = "AnimePixelLegendsHub"
local previous = playerGui:FindFirstChild(uiName)
if previous then previous:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = uiName
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000

local panel = Instance.new("Frame")
panel.Position = UDim2.fromOffset(12, 265)
panel.Size = UDim2.fromOffset(208, 116)
panel.BackgroundColor3 = Color3.fromRGB(32, 27, 54)
panel.Parent = gui

local function textControl(className, y, height, value)
    local control = Instance.new(className)
    control.Position = UDim2.fromOffset(6, y)
    control.Size = UDim2.new(1, -12, 0, height)
    control.BackgroundColor3 = Color3.fromRGB(55, 45, 86)
    control.TextColor3 = Color3.fromRGB(248, 245, 255)
    control.Font = Enum.Font.Gotham
    control.TextSize = 12
    control.Text = value
    control.Parent = panel
    return control
end

textControl("TextLabel", 5, 22, "Anime Pixel Legends | Summon")
local record = textControl("TextButton", 31, 24, "RECORD SUMMON UI")
local copy = textControl("TextButton", 59, 24, "COPY SUMMON REPORT")
local status = textControl("TextLabel", 87, 22, "Open Summon to begin")
local reportBox = textControl("TextBox", 116, 100, "")
reportBox.MultiLine = true
reportBox.ClearTextOnFocus = false
reportBox.TextWrapped = true
reportBox.Visible = false

local recording = false
local samples = {}
local previousState = {}

local function isVisible(object)
    local current = object
    while current and current ~= playerGui do
        if current:IsA("GuiObject") and not current.Visible then return false end
        if current:IsA("LayerCollector") and not current.Enabled then return false end
        current = current.Parent
    end
    return current == playerGui
end

local function collectText()
    local state = {}
    for _, object in ipairs(playerGui:GetDescendants()) do
        if (object:IsA("TextLabel") or object:IsA("TextButton"))
            and not object:IsDescendantOf(gui)
            and not object:FindFirstAncestor("MyRobloxHub_LoaderStatus")
            and isVisible(object)
        then
            local value = object.Text:gsub("[%c]+", " "):match("^%s*(.-)%s*$")
            if value ~= "" then
                local path = object:GetFullName()
                local summonPanel = path:find(".RollBrawl.HUD.Roll.", 1, true)
                local blueGems = path:find(".RollBrawl.HUD.Gems.BlueGems.", 1, true)
                local combatHud = path:find(".RollBrawl.HUD.Cards.", 1, true)
                    or path:find(".RollBrawl.HUD.BattleStats", 1, true)
                local progress = value:match("^%d+%s*/%s*%d+")
                local numericOnly = value:match("^[%d%s,%.:%+%%%-]+$")
                if summonPanel or blueGems or
                    (not combatHud and (progress or not numericOnly))
                then
                    local key = path .. " = " .. value:sub(1, 180)
                    state[key] = true
                end
            end
        end
    end
    return state
end

local function sample(elapsed)
    local state = collectText()
    local added = {}
    for key in pairs(state) do
        if not previousState[key] then table.insert(added, key) end
    end
    table.sort(added)
    for _, key in ipairs(added) do
        if #samples >= 750 then break end
        table.insert(samples, string.format("%.2fs | %s", elapsed, key))
    end
    previousState = state
end

local function finish()
    recording = false
    record.Text = "RECORD SUMMON UI"
    status.Text = string.format("%d text changes captured", #samples)
end

record.Activated:Connect(function()
    if recording then
        finish()
        return
    end
    recording = true
    samples = {}
    previousState = {}
    reportBox.Visible = false
    local currentSamples = samples
    record.Text = "STOP RECORDING"
    status.Text = "Recording for up to 90s"
    task.spawn(function()
        local start = os.clock()
        while gui.Parent and recording and samples == currentSamples do
            local elapsed = os.clock() - start
            sample(elapsed)
            if elapsed >= 90 or #samples >= 750 then
                finish()
                break
            end
            task.wait(0.15)
        end
    end)
end)

copy.Activated:Connect(function()
    if #samples == 0 then
        status.Text = "Record the Summon UI first"
        return
    end
    if recording then finish() end
    local report = "ANIME PIXEL LEGENDS | SUMMON UI V2\nPlaceId=" .. tostring(game.PlaceId)
        .. "\n" .. table.concat(samples, "\n")
    if type(setclipboard) == "function" and pcall(setclipboard, report) then
        status.Text = "Report copied"
        return
    end
    reportBox.Text = report
    reportBox.Visible = true
    reportBox:CaptureFocus()
    reportBox.CursorPosition = #report + 1
    reportBox.SelectionStart = 1
    status.Text = "Press Ctrl+C to copy"
end)

gui:SetAttribute("StartupReady", true)
gui.Parent = playerGui
