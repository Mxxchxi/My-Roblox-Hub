-- My Roblox Hub | Anime Pixel Legends Summon results and budget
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
panel.Size = UDim2.fromOffset(248, 400)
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

textControl("TextLabel", 5, 22, "Summon Assistant")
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


local target = textControl("TextBox", 116, 24, "")
target.PlaceholderText = "Target hero (optional)"
target.ClearTextOnFocus = false
local reserve = textControl("TextBox", 144, 24, "0")
reserve.PlaceholderText = "Minimum blue gems"
reserve.ClearTextOnFocus = false
textControl("TextLabel", 172, 17, "Minimum blue gems to keep")
local budget = textControl("TextLabel", 193, 34, "Open Standard Summon")
local result = textControl("TextLabel", 231, 164, "Results appear after a complete x10")
result.TextYAlignment = Enum.TextYAlignment.Top
budget.TextWrapped = true
result.TextWrapped = true
reportBox.Position = UDim2.fromOffset(6, 404)

local function at(parent, ...)
    for _, name in ipairs({...}) do
        parent = parent and parent:FindFirstChild(name)
    end
    return parent
end

local function visibleText(object)
    if object and (object:IsA("TextLabel") or object:IsA("TextButton"))
        and isVisible(object)
    then
        return object.Text
    end
end

local scan = textControl("TextButton", 400, 24, "SCAN SUMMON BUTTONS")
local scanResult = textControl("TextLabel", 428, 72, "")
scanResult.TextWrapped = true
scanResult.Visible = false
panel.Size = UDim2.fromOffset(248, 430)
reportBox.Position = UDim2.fromOffset(6, 506)

local function describeButton(label)
    local button = label and label:FindFirstAncestorWhichIsA("GuiButton")
    if not button then return "not found" end
    if not isVisible(button) then return "hidden" end
    local center = button.AbsolutePosition + button.AbsoluteSize / 2
    return string.format("visible at %d, %d", math.floor(center.X), math.floor(center.Y))
end

scan.Activated:Connect(function()
    local hud = at(playerGui, "RollBrawl", "HUD")
    local summonPanel = at(hud, "Roll", "panel")
    local summon = at(hud, "Summon", "Label")
    local pull10 = at(summonPanel, "FeaturedPage", "Pull10", "Label")
    local autoSummon = at(summonPanel, "AutoSummon", "Label")
    scanResult.Text = table.concat({
        "Summon: " .. describeButton(summon),
        "Standard x10: " .. describeButton(pull10),
        "Auto Summon: " .. describeButton(autoSummon),
    }, "\n")
    scanResult.Visible = true
    panel.Size = UDim2.fromOffset(248, 502)
end)

local function numberFrom(text)
    local digits = text and text:match("^%s*([%d,]+)%s*$")
    return digits and tonumber((digits:gsub(",", "")))
end

local lastGrid
local lastNames
local completed = 0

local function readResults(hud)
    for _, child in ipairs(hud:GetChildren()) do
        local grid = at(child, "PullGrid")
        local closeText = grid and visibleText(at(child, "Label"))
        if closeText and closeText:upper():match("^%s*TAP TO CLOSE%s*$") then
            local names = {}
            for index = 1, 10 do
                local name = visibleText(at(grid, "Pull_" .. index, "PullName"))
                if not name or not name:match("%S") then return end
                names[index] = name:match("^%s*(.-)%s*$")
            end
            if at(grid, "Pull_11") then return end
            return grid, names
        end
    end
end

local function refresh()
    local hud = at(playerGui, "RollBrawl", "HUD")
    if not hud then return end

    local roll = at(hud, "Roll", "panel")
    local priceLabel = visibleText(at(roll, "FeaturedPage", "Pull10", "Label"))
    local price = numberFrom(priceLabel and priceLabel:match("^%s*[xX]10%s+(.+)$"))
    local balance = numberFrom(visibleText(at(hud, "Gems", "BlueGems", "Label")))
    local minimum = numberFrom(reserve.Text)
    if minimum == nil then
        budget.Text = "Enter a valid blue gem minimum"
    elseif price and price > 0 and balance then
        local affordable = math.max(0, math.floor((balance - minimum) / price))
        if affordable == 0 then
            budget.Text = "STOP: x10 would go below your minimum"
        else
            budget.Text = string.format("x10 costs %d | After x10: %d", price, balance - price)
        end
    else
        budget.Text = "Open Standard Summon to check budget"
    end

    local grid, names = readResults(hud)
    if grid and grid ~= lastGrid then
        completed = completed + 1
        lastNames = names
    end
    lastGrid = grid
    if not lastNames then return end

    local wanted = target.Text:match("^%s*(.-)%s*$"):lower()
    local heading = string.format("Last x10 | Sets seen: %d", completed)
    for _, name in ipairs(lastNames) do
        if wanted ~= "" and name:lower() == wanted then
            heading = "TARGET FOUND: " .. name
            break
        end
    end
    result.Text = heading .. "\n" .. table.concat(lastNames, "\n")
end

task.defer(function()
    while gui.Parent do
        refresh()
        task.wait(0.1)
    end
end)

gui:SetAttribute("StartupReady", true)
gui.Parent = playerGui
