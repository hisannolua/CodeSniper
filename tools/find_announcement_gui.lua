-- HISANNO diagnostic: find the REAL announcement GUI + announcement remote of the game.
-- Run it in executor (best: while an announcement banner is on screen, e.g. ADMIN ABUSE event).
-- It shows a popup with the dump - screenshot it and send to the developer.
-- It only READS gui/remote structures; it does not fire anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- popup first, so the user sees progress on mobile
local old = playerGui:FindFirstChild("HISANNO_Finder")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "HISANNO_Finder"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local frame = Instance.new("ScrollingFrame")
frame.Name = "Dump"
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.Size = UDim2.new(0.92, 0, 0.78, 0)
frame.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
frame.BorderSizePixel = 0
frame.ScrollBarThickness = 6
frame.CanvasSize = UDim2.new(0, 0, 0, 0)
frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
frame.Parent = gui
local label = Instance.new("TextLabel")
label.Name = "Text"
label.Size = UDim2.new(1, -16, 0, 0)
label.AutomaticSize = Enum.AutomaticSize.Y
label.Position = UDim2.fromOffset(8, 8)
label.BackgroundTransparency = 1
label.Text = "scanning..."
label.TextColor3 = Color3.fromRGB(230, 230, 230)
label.Font = Enum.Font.Code
label.TextSize = 13
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.TextWrapped = true
label.Parent = frame
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "Close"
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -6, 0, 6)
closeBtn.Size = UDim2.fromOffset(64, 28)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
closeBtn.BorderSizePixel = 0
closeBtn.Text = "CLOSE"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.ZIndex = 5
closeBtn.Parent = frame
closeBtn.Activated:Connect(function() gui:Destroy() end)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)
if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
    gui.Parent = playerGui
end

task.spawn(function()
    local lines = {}
    local function add(s) lines[#lines + 1] = tostring(s) end
    local function pathOf(inst)
        local parts = {}
        local c = inst
        while c do
            table.insert(parts, 1, c.Name .. "[" .. c.ClassName .. "]")
            c = c.Parent
        end
        return table.concat(parts, ".")
    end
    local keywords = {"code", "redeem", "announc", "notif", "admin abuse", "broadcast", "global", "jumpscare", "devfreez", "use code"}
    local function hit(text)
        local t = string.lower(tostring(text or ""))
        for _, k in ipairs(keywords) do
            if string.find(t, k, 1, true) then return true end
        end
        return false
    end

    add("=== 1) PlayerGui ScreenGuis ===")
    for _, child in ipairs(playerGui:GetChildren()) do
        local en = ""
        if child:IsA("ScreenGui") then en = " Enabled=" .. tostring(child.Enabled) end
        add(" - " .. child.Name .. " [" .. child.ClassName .. "]" .. en)
    end

    add("")
    add("=== 2) TextLabels with announcement-like text/name (PlayerGui) ===")
    local shown = 0
    local idx = 0
    for _, v in ipairs(playerGui:GetDescendants()) do
        idx += 1
        if idx % 300 == 0 then task.wait() end
        if shown >= 60 then break end
        if v:IsA("TextLabel") or v:IsA("TextButton") then
            local t = ""
            pcall(function() t = v.Text or "" end)
            if (t ~= "" and hit(t)) or hit(v.Name) then
                local vis = "?"
                pcall(function() vis = tostring(v.Visible) end)
                add(string.format("[%s] vis=%s Text=%q\n    at: %s", v.ClassName, vis, string.sub(t, 1, 90), pathOf(v)))
                shown = shown + 1
            end
        end
    end
    if shown == 0 then add(" (none with text - try running this WHILE an announcement is on screen)") end

    add("")
    add("=== 3) Packages/Net remotes ===")
    local packages = ReplicatedStorage:FindFirstChild("Packages")
    local net = packages and packages:FindFirstChild("Net")
    local netRemotes = {}
    if net then
        for _, d in ipairs(net:GetDescendants()) do
            if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
                netRemotes[#netRemotes + 1] = d
                add(d.ClassName .. "  " .. pathOf(d))
            end
        end
        if #netRemotes == 0 then add(" (Net folder exists but no remotes inside?)") end
    else
        add("Packages.Net NOT FOUND in ReplicatedStorage")
    end

    add("")
    add("=== 4) RS remotes with announce-like names ===")
    local found4 = 0
    idx = 0
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        idx += 1
        if idx % 300 == 0 then task.wait() end
        if found4 >= 30 then break end
        if d:IsA("RemoteEvent") then
            local n = string.lower(d.Name)
            if string.find(n, "notif", 1, true) or string.find(n, "announc", 1, true) or string.find(n, "broadcast", 1, true) then
                add("RemoteEvent  " .. pathOf(d))
                found4 = found4 + 1
            end
        end
    end
    if found4 == 0 then add(" (none by name)") end

    add("")
    add("=== 5) Which remote has a NotificationController connection? ===")
    local conns = getconnections or (debug and debug.getconnections)
    local getinfo = debug and (debug.getinfo or debug.info)
    if conns and getinfo then
        local any = false
        for _, d in ipairs(netRemotes) do
            if d:IsA("RemoteEvent") then
                local ok, cs = pcall(conns, d.OnClientEvent)
                if ok and type(cs) == "table" then
                    for _, c in ipairs(cs) do
                        local f, fn = pcall(function() return c.Function end)
                        if f and type(fn) == "function" then
                            local i, info = pcall(getinfo, fn)
                            local src = ""
                            if i and type(info) == "table" then
                                src = tostring(info.short_src or info.source or "")
                            end
                            if string.find(string.lower(src), "notif", 1, true) or string.find(string.lower(src), "announc", 1, true) then
                                add(">>> " .. d.Name .. "  controller src: " .. src)
                                any = true
                            end
                        end
                    end
                end
            end
            task.wait()
        end
        if not any then add(" (no NotificationController-ish connection found in Net remotes)") end
    else
        add("NO getconnections in this executor (section 3/4 names are what matters)")
    end

    add("")
    add("=== 6) StarterGui children ===")
    for _, child in ipairs(StarterGui:GetChildren()) do
        add(" - " .. child.Name .. " [" .. child.ClassName .. "]")
    end

    add("")
    add("DONE. Screenshot this whole popup (scroll it) and send it.")
    local text = table.concat(lines, "\n")
    label.Text = text
    print(text)
    if type(setclipboard) == "function" then
        pcall(setclipboard, text)
    end
end)
