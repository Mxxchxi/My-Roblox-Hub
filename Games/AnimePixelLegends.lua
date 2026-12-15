-- My Roblox Hub | Anime Pixel Legends - Standard x10
local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local uiName = "AnimePixelLegendsHub"
local previous = playerGui:FindFirstChild(uiName)
local previousStep = previous and previous:GetAttribute("SummonStep")
if previous then previous:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = uiName
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000

local launcher = Instance.new("Frame")
launcher.Name = "AutoSummon"
launcher.Position = UDim2.fromOffset(12, 240)
launcher.Size = UDim2.fromOffset(248, 101)
launcher.BackgroundColor3 = Color3.fromRGB(32, 27, 54)
launcher.BorderSizePixel = 0
launcher.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Tools"
panel.Position = UDim2.fromOffset(0, 105)
panel.Size = UDim2.fromOffset(248, 430)
panel.BackgroundColor3 = launcher.BackgroundColor3
panel.Visible = false
panel.Parent = launcher

local function textControl(className, y, height, value, parent)
    local control = Instance.new(className)
    control.Position = UDim2.fromOffset(6, y)
    control.Size = UDim2.new(1, -12, 0, height)
    control.BackgroundColor3 = Color3.fromRGB(55, 45, 86)
    control.TextColor3 = Color3.fromRGB(248, 245, 255)
    control.Font = Enum.Font.Gotham
    control.TextSize = 12
    control.Text = value
    control.BorderSizePixel = 0
    control.Parent = parent or panel
    return control
end

local title = textControl("TextLabel", 5, 22, "AUTO SUMMON   /   x10   /   V3", launcher)
title.Font = Enum.Font.GothamBold
title.TextColor3 = Color3.fromRGB(143, 214, 255)
local notice = textControl("TextLabel", 28, 34, "Uses blue gems until stopped in game", launcher)
notice.Name = "Status"
notice.TextWrapped = true
notice.BackgroundTransparency = 1
local action = textControl("TextButton", 66, 29, "START AUTO x10", launcher)
action.Name = "Launch"
action.Font = Enum.Font.GothamBold
action.Size = UDim2.fromOffset(158, 29)
local readyColor = Color3.fromRGB(72, 70, 187)
action.BackgroundColor3 = readyColor
local tools = textControl("TextButton", 66, 29, "TOOLS", launcher)
tools.Position = UDim2.fromOffset(170, 66)
tools.Size = UDim2.fromOffset(72, 29)
tools.Activated:Connect(function()
    panel.Visible = not panel.Visible
    tools.Text = panel.Visible and "HIDE" or "TOOLS"
    local height = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 1080
    local top = panel.Visible and math.max(6, math.min(240, height - 785)) or 240
    launcher.Position = UDim2.fromOffset(12, top)
end)

textControl("TextLabel", 5, 22, "Summon Assistant")
local record = textControl("TextButton", 31, 24, "RECORD SUMMON UI")
local copy = textControl("TextButton", 59, 24, "COPY SUMMON REPORT")
local status = textControl("TextLabel", 87, 22, "Open Summon to begin")
local reportBox = textControl("TextBox", 506, 100, "")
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
textControl("TextLabel", 172, 17, "Reserve estimate (display only)")
local budget = textControl("TextLabel", 193, 34, "Open Standard Summon")
local result = textControl("TextLabel", 231, 164, "Results appear after a complete x10")
result.TextYAlignment = Enum.TextYAlignment.Top
budget.TextWrapped = true
result.TextWrapped = true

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
        local rendered = object.ContentText
        if rendered and rendered ~= "" then return rendered end
        return object.Text
    end
end

local scan = textControl("TextButton", 400, 24, "SCAN SUMMON BUTTONS")
local scanResult = textControl("TextLabel", 428, 72, "")
scanResult.TextWrapped = true
scanResult.Visible = false

local function buttonCenter(button)
    local pos, size = button.AbsolutePosition, button.AbsoluteSize
    return math.floor(pos.X + size.X / 2), math.floor(pos.Y + size.Y / 2)
end

local function describeButton(button)
    if not button then return "not found" end
    if not button:IsA("GuiButton") then return "not a button" end
    if not isVisible(button) then return "hidden" end
    return string.format("visible at %d, %d", buttonCenter(button))
end

local function summonButtons(hud)
    local roll = at(hud, "Roll", "panel")
    return roll, at(hud, "Summon"), at(roll, "FeaturedPage", "Pull10"), at(roll, "AutoSummon")
end

-- A caption may be a sibling of a transparent button or a nested label.
-- Search only for the menu opener, never for a purchase by its caption.
local function isMenuButton(button, hud)
    local node = button
    while node and node ~= hud do
        if node.Name == "Roll" or node.Name == "PaidRoll" or node.Name:match("^Pull") then
            return false
        end
        node = node.Parent
    end
    return node == hud
end

local function openerInside(root)
    if root:IsA("GuiButton") then return root end
    local found
    for _, child in ipairs(root:GetDescendants()) do
        if child:IsA("GuiButton") and isVisible(child) then
            if found then return nil end
            found = child
        end
    end
    return found
end

local function findOpener(hud, direct)
    if direct and isVisible(direct) then
        local button = openerInside(direct)
        if button and isMenuButton(button, hud) then return button end
    end
    local found
    for _, item in ipairs(hud:GetDescendants()) do
        local caption = visibleText(item)
        if caption and caption:upper():gsub("%s+", "") == "SUMMON" then
            local parent = item
            while parent and parent ~= hud and not parent:IsA("GuiButton") do
                parent = parent.Parent
            end
            if parent and parent ~= hud and isMenuButton(parent, hud) then
                if found and found ~= parent then return nil, "Multiple Summon buttons" end
                found = parent
            end
        end
    end
    if found then return found end
    if direct then return nil, "Summon hidden or missing a button" end
    return nil, "No Summon button in HUD"
end

scan.Activated:Connect(function()
    local hud = at(playerGui, "RollBrawl", "HUD")
    local _, summon, pull10, autoSummon = summonButtons(hud)
    if hud then summon = findOpener(hud, summon) or summon end
    scanResult.Text = table.concat({
        "Summon: " .. describeButton(summon),
        "Standard x10: " .. describeButton(pull10),
        "Auto Summon: " .. describeButton(autoSummon),
    }, "\n")
    scanResult.Visible = true
    panel.Size = UDim2.fromOffset(248, 502)
end)

local function numberFrom(text)
    local value = text and text:match("^%s*([%d,]+)%s*$")
    if not value then return end
    if value:match("^%d+$") then return tonumber(value) end
    local first, groups = value:match("^(%d%d?%d?)(,.+)$")
    if not first or groups:gsub(",%d%d%d", "") ~= "" then return end
    return tonumber((value:gsub(",", "")))
end

local function blueGemQuote(hud, pull10)
    local label = visibleText(at(pull10, "Label"))
    local price = numberFrom(label and label:match("^%s*[xX]10%s+([%d,]+)%s*$"))
    local balance = numberFrom(visibleText(at(hud, "Gems", "BlueGems", "Label")))
    return price, balance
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

local function refresh(hud)
    if not hud then return end

    local _, _, pull10 = summonButtons(hud)
    local price, balance = blueGemQuote(hud, pull10)
    local minimum = numberFrom(reserve.Text)
    if minimum == nil then
        budget.Text = "Enter a valid blue gem minimum"
    elseif price and price > 0 and balance then
        local affordable = math.max(0, math.floor((balance - minimum) / price))
        if affordable == 0 then
            budget.Text = "One x10 would go below the reserve"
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

-- Only start the game's own repeat mode. Once Pull10 has been clicked,
-- wait for the game's acknowledgement, even across a Loader rerun.
local input = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local focused = isrbxactive or isgameactive
local steps = {open = 1, standard = 2, arm = 3, pull = 4}
local launch
local nextStatusCheck, lastActive

local function textOf(button)
    local value = visibleText(at(button, "Label")) or visibleText(button) or ""
    return value:upper():gsub("%s+", " "):match("^%s*(.-)%s*$")
end

local function running(hud)
    for _, item in ipairs(hud:GetDescendants()) do
        if (item:IsA("TextLabel") or item:IsA("TextButton"))
            and item.Text:upper():match("^%s*STOP AUTO SUMMON") and isVisible(item) then
            return true
        end
    end
end

local function nextButton(hud)
    local roll, summon, pull, auto = summonButtons(hud)
    if not roll or not isVisible(roll) then
        local opener, reason = findOpener(hud, summon)
        if opener then return "open", opener, "Opening Summon" end
        return nil, nil, reason
    end

    if not pull or not isVisible(pull) then
        local tabs = at(roll, "Frame")
        if tabs then
            for _, tab in ipairs(tabs:GetChildren()) do
                if tab:IsA("GuiButton") and textOf(tab) == "STANDARD" then
                    return "standard", tab, "Selecting Standard"
                end
            end
        end
        return nil, nil, "Waiting for Standard x10"
    end

    -- PaidRoll, PullFree and Pull50 are separate controls in FeaturedPage.
    local price, balance = blueGemQuote(hud, pull)
    if not price or price < 1 or not balance then
        return nil, nil, "Waiting for blue gem balance and x10 price"
    end
    if balance < price then
        return nil, nil, string.format("Waiting for %d blue gems", price)
    end
    local mode = textOf(auto)
    if mode == "AUTO SUMMON: OFF" then
        return "arm", auto, "Enabling Auto Summon"
    end
    if mode == "AUTO: PICK A SUMMON" then
        return "pull", pull, string.format("Standard x10  /  %d blue gems", price)
    end
    return nil, nil, "Waiting for the Auto Summon state"
end

-- AbsolutePosition and the PlayerGui hit test use inset-relative coordinates.
local function overButton(button, x, y)
    for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(x, y)) do
        if object == button then return true end
        if object:IsA("GuiButton") or object:IsA("TextBox") then return false end
        if not object:IsDescendantOf(button) and
            (object.Active or object.BackgroundTransparency < 1) then
            return false
        end
    end
    return false
end

local function finishLaunch(message)
    notice.Text = message
    launch = nil
    action.Text = "START AUTO x10"
end

local function showActive()
    gui:SetAttribute("SummonStep", "active")
    finishLaunch("Use STOP AUTO SUMMON in game to stop.")
    action.Text = "AUTO RUNNING"
    action.Interactable = false
    action.BackgroundColor3 = Color3.fromRGB(24, 114, 91)
    lastActive = os.clock()
    nextStatusCheck = lastActive + 1
end

local function checkActive(hud)
    local now = os.clock()
    if not hud or now < nextStatusCheck then return end
    nextStatusCheck = now + 1
    if running(hud) then
        lastActive = now
        return
    end
    local off = textOf(at(hud, "Roll", "panel", "AutoSummon")) == "AUTO SUMMON: OFF"
    if off or now - lastActive >= 5 then
        action.Interactable = true
        action.BackgroundColor3 = readyColor
        finishLaunch(off and "Auto Summon is off" or "Auto Summon indicator no longer visible")
    end
end

local function setStep(step)
    gui:SetAttribute("SummonStep", step)
    launch.sentAt = os.clock()
    launch.candidate = nil
    launch.moves = 0
end

-- Approximate the movement scale from the last observed cursor displacement.
-- A remote desktop can scale each axis differently or clip at a window edge.
local function correction(errorPixels, moved, requested)
    local scale = 1
    if requested and math.abs(requested) >= 4 and moved * requested > 0 then
        scale = math.max(0.35, math.min(3, moved / requested))
    end
    return math.floor(errorPixels / scale + 0.5)
end

local function launchTick(hud)
    if not hud then
        notice.Text = "Waiting for the game HUD"
        return
    end
    if running(hud) then
        showActive()
        return
    end
    local sent = gui:GetAttribute("SummonStep")
    if sent == "pull" then
        if os.clock() - launch.sentAt > 12 then
            finishLaunch("x10 sent once. Auto Summon unconfirmed.")
        end
        return
    end
    if not focused() or guiService.MenuIsOpen or input:GetFocusedTextBox()
        or input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
        notice.Text = "Waiting for game focus and a free pointer"
        launch.candidate = nil
        return
    end

    local step, button, message = nextButton(hud)
    if not step then
        notice.Text = message
        launch.candidate = nil
        return
    end
    if sent and steps[step] <= steps[sent] then
        notice.Text = "Waiting for the game to confirm: " .. sent
        if os.clock() - launch.sentAt > 12 then
            gui:SetAttribute("SummonStep", nil)
            finishLaunch("Game did not confirm step: " .. sent)
        end
        return
    end
    if not button:IsA("GuiButton") then
        finishLaunch("Expected a button at " .. button.Name)
        return
    end
    if not button.Active or not button.Interactable or button.AbsoluteSize.X < 8 or button.AbsoluteSize.Y < 8 then
        notice.Text = "Waiting for " .. button.Name .. " to be enabled"
        launch.candidate = nil
        return
    end

    notice.Text = message
    local x, y = buttonCenter(button)
    if not overButton(button, x, y) then
        notice.Text = "Waiting for an unobstructed " .. button.Name
        launch.candidate = nil
        return
    end
    -- Let the panel finish animating before moving the foreground cursor.
    if launch.candidate ~= button or launch.x ~= x or launch.y ~= y or launch.quote ~= message then
        launch.candidate, launch.x, launch.y, launch.quote = button, x, y, message
        launch.moves = 0
        launch.previousMove = nil
        return
    end

    local inset = guiService:GetGuiInset()
    local mouse = input:GetMouseLocation()
    local mx, my = math.floor(mouse.X - inset.X), math.floor(mouse.Y - inset.Y)
    local dx, dy = x - mx, y - my
    local size = button.AbsoluteSize
    local inside = math.abs(dx) <= size.X * 0.35 and math.abs(dy) <= size.Y * 0.35
    if not inside then
        local last = launch.previousMove
        local movedX, movedY = 0, 0
        if last then
            movedX, movedY = mx - last.x, my - last.y
        end
        if launch.moves >= 12 then
            local reason = movedX == 0 and movedY == 0 and "Pointer stationary" or "Pointer offset"
            finishLaunch(string.format("%s: %s (%d, %d)", reason, button.Name, dx, dy))
            return
        end
        local moveX = correction(dx, movedX, last and last.dx)
        local moveY = correction(dy, movedY, last and last.dy)
        launch.previousMove = {x = mx, y = my, dx = moveX, dy = moveY}
        launch.moves = launch.moves + 1
        mousemoverel(moveX, moveY)
        return
    end
    if not overButton(button, mx, my) then
        notice.Text = "Pointer blocked on " .. button.Name
        return
    end
    if not focused() or not gui.Parent then return end
    setStep(step)
    if step == "pull" then
        notice.Text = "Waiting for STOP AUTO SUMMON"
        action.Text = "CHECKING GAME"
    end
    mouse1click()
end

local function startLaunch(resume)
    if type(focused) ~= "function" then
        finishLaunch("Window focus check unavailable")
        return
    end
    if type(mousemoverel) ~= "function" or type(mouse1click) ~= "function" then
        finishLaunch("Mouse controls unavailable")
        return
    end
    launch = {}
    setStep(resume)
    if resume == "pull" then
        action.Text = "CHECKING GAME"
        notice.Text = "Checking previous x10"
    else
        action.Text = "CANCEL START"
        notice.Text = "Waiting for Summon"
    end
end

action.Activated:Connect(function()
    if not action.Interactable then return end
    if not launch then
        startLaunch(nil)
    elseif gui:GetAttribute("SummonStep") ~= "pull" then
        gui:SetAttribute("SummonStep", "cancelled")
        finishLaunch("Launch cancelled. Check Auto in game.")
    end
end)

gui:SetAttribute("StartupReady", true)
gui.Parent = playerGui
gui:SetAttribute("SummonStep", previousStep)
local settings = type(getgenv) == "function" and getgenv() or _G
if (...) == "auto" or (type(settings) == "table" and settings.MyRobloxHubAutoSummon == true) then
    if previousStep == "active" then
        showActive()
    elseif previousStep == "cancelled" then
        notice.Text = "Launch cancelled for this session"
    else
        startLaunch(previousStep)
    end
end

task.defer(function()
    while gui.Parent do
        local hud = at(playerGui, "RollBrawl", "HUD")
        if launch then
            local ok, failure = pcall(launchTick, hud)
            if not ok then
                warn("[Summon] " .. tostring(failure))
                finishLaunch("Input failed. See console for details.")
            end
        elseif not action.Interactable then
            checkActive(hud)
        end
        refresh(hud)
        task.wait(launch and 0.15 or 0.1)
    end
end)
