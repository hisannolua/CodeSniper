-- HISANNO diagnostic v2: dump the game's announcement handler functions.
-- Shows for RE_Announcement / RE_ServerNotify / RE_NotificationService/Notify:
-- connection function source, parameters, constants (field names like Text/Duration
-- reveal the expected payload format) and upvalues (GUI refs), plus AdminAnnounceGui tree.
-- Read-only. Screenshot/scroll the popup and send the text back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("HISANNO_DumpHandler")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "HISANNO_DumpHandler"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local frame = Instance.new("ScrollingFrame")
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
label.Size = UDim2.new(1, -16, 0, 0)
label.AutomaticSize = Enum.AutomaticSize.Y
label.Position = UDim2.fromOffset(8, 8)
label.BackgroundTransparency = 1
label.Text = "scanning handlers..."
label.TextColor3 = Color3.fromRGB(230, 230, 230)
label.Font = Enum.Font.Code
label.TextSize = 13
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.TextWrapped = true
label.Parent = frame
local captureConns = {}
local closeBtn = Instance.new("TextButton")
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
local function closeDump()
    for _, c in ipairs(captureConns) do
        pcall(function() c:Disconnect() end)
    end
    gui:Destroy()
end
closeBtn.Activated:Connect(closeDump)
closeBtn.MouseButton1Click:Connect(closeDump)
if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
    gui.Parent = playerGui
end

task.spawn(function()
    local lines = {}
    local function add(s) lines[#lines + 1] = tostring(s) end
    local getinfoFn = (debug and (debug.getinfo or debug.info)) or getinfo
    local getconstantsFn = (debug and debug.getconstants) or getconstants
    local getupvaluesFn = (debug and debug.getupvalues) or getupvalues
    local connsFn = getconnections or (debug and debug.getconnections)

    local function summarize(v, depth)
        local t = typeof(v)
        if t == "string" then
            return string.format("%q", string.sub(v, 1, 80))
        elseif t == "number" or t == "boolean" then
            return t .. " " .. tostring(v)
        elseif t == "Instance" then
            local ok, full = pcall(function() return v:GetFullName() end)
            return "Instance " .. (ok and string.sub(full, 1, 110) or v.Name) .. " [" .. v.ClassName .. "]"
        elseif t == "table" then
            if depth and depth > 0 then return "table{...}" end
            local keys = {}
            local n = 0
            for k in pairs(v) do
                n += 1
                if n <= 30 then keys[#keys + 1] = tostring(k) end
                if n > 30 then break end
            end
            return "table keys(" .. tostring(n) .. "): " .. table.concat(keys, ", ")
        elseif t == "function" then
            if getinfoFn then
                local ok, info = pcall(getinfoFn, v, "s")
                if ok and type(info) == "table" then
                    return "function src=" .. tostring(info.short_src or info.source or "?")
                end
            end
            return "function"
        end
        return t
    end

    local function dumpFunction(remoteName, fn, idx)
        add(string.format("--- %s connection #%d ---", remoteName, idx))
        if getinfoFn then
            local ok, info = pcall(getinfoFn, fn, "slntua")
            if ok and type(info) == "table" then
                add("  source: " .. tostring(info.short_src or info.source or "?"))
                add("  linedefined=" .. tostring(info.linedefined) .. " lastlinedefined=" .. tostring(info.lastlinedefined)
                    .. " nparams=" .. tostring(info.nparams) .. " isvararg=" .. tostring(info.isvararg)
                    .. " namewhat=" .. tostring(info.namewhat) .. " what=" .. tostring(info.what))
            else
                add("  getinfo failed: " .. tostring(info))
            end
        end
        if getconstantsFn then
            local ok, consts = pcall(getconstantsFn, fn)
            if ok and type(consts) == "table" then
                local parts = {}
                local count = consts.n or #consts
                for i = 1, math.min(count, 250) do
                    local v = consts[i]
                    if v ~= nil then
                        parts[#parts + 1] = i .. "=" .. summarize(v, 1)
                    end
                end
                add("  constants(" .. tostring(count) .. "): " .. table.concat(parts, " | "))
            else
                add("  getconstants failed: " .. tostring(consts))
            end
        else
            add("  NO getconstants in this executor")
        end
        if getupvaluesFn then
            local ok, ups = pcall(getupvaluesFn, fn)
            if ok and type(ups) == "table" then
                local parts = {}
                for i, v in pairs(ups) do
                    parts[#parts + 1] = tostring(i) .. "=" .. summarize(v, 1)
                end
                table.sort(parts)
                add("  upvalues: " .. table.concat(parts, " | "))
            else
                add("  getupvalues failed: " .. tostring(ups))
            end
        else
            add("  NO getupvalues in this executor")
        end
    end

    add("=== AdminAnnounceGui structure ===")
    local announceGui = playerGui:FindFirstChild("AdminAnnounceGui")
    if announceGui then
        add("AdminAnnounceGui Enabled=" .. tostring(announceGui:IsA("ScreenGui") and announceGui.Enabled))
        for _, v in ipairs(announceGui:GetDescendants()) do
            local extra = ""
            if v:IsA("TextLabel") or v:IsA("TextButton") then
                local t = ""
                pcall(function() t = v.Text or "" end)
                extra = string.format(" Text=%q Visible=%s", string.sub(t, 1, 60), tostring(v.Visible))
            elseif v:IsA("GuiObject") then
                extra = " Visible=" .. tostring(v.Visible)
            end
            add("  [" .. v.ClassName .. "] " .. v.Name .. extra)
        end
    else
        add("AdminAnnounceGui NOT FOUND in PlayerGui")
    end

    add("")
    add("=== Notification / TopNotification structure (brief) ===")
    for _, guiName in ipairs({"Notification", "TopNotification"}) do
        local g = playerGui:FindFirstChild(guiName)
        if g then
            add(guiName .. " descendants:")
            local c = 0
            for _, v in ipairs(g:GetDescendants()) do
                c += 1
                if c > 40 then
                    add("  ... (truncated)")
                    break
                end
                local extra = ""
                if v:IsA("TextLabel") or v:IsA("TextButton") then
                    local t = ""
                    pcall(function() t = v.Text or "" end)
                    extra = string.format(" Text=%q Visible=%s", string.sub(t, 1, 60), tostring(v.Visible))
                end
                add("  [" .. v.ClassName .. "] " .. v.Name .. extra)
            end
        end
    end

    add("")
    add("=== Announcement handlers ===")
    local packages = ReplicatedStorage:FindFirstChild("Packages")
    local net = packages and packages:FindFirstChild("Net")
    if not net then
        add("Packages.Net NOT FOUND")
    else
        local targets = {}
        for _, name in ipairs({"RE_Announcement", "RE_ServerNotify", "RE_NotificationService/Notify"}) do
            local r = net:FindFirstChild(name)
            if r then targets[#targets + 1] = r end
        end
        local notifService = net:FindFirstChild("RE_NotificationService")
        if notifService then
            local n = notifService:FindFirstChild("Notify")
            if n then targets[#targets + 1] = n end
        end
        if not connsFn then
            add("NO getconnections in this executor - cannot list handler functions")
        end
        for _, remote in ipairs(targets) do
            add("")
            add("### " .. remote.Name)
            if connsFn then
                local ok, cs = pcall(connsFn, remote.OnClientEvent)
                if ok and type(cs) == "table" then
                    add("connections: " .. tostring(#cs))
                    for i, conn in ipairs(cs) do
                        local f, fn = pcall(function() return conn.Function end)
                        if f and type(fn) == "function" then
                            dumpFunction(remote.Name, fn, i)
                        else
                            add("--- connection #" .. tostring(i) .. " (no Function access)")
                        end
                        task.wait()
                    end
                else
                    add("getconnections failed: " .. tostring(cs))
                end
            end
        end
    end

    add("")
    add("=== LIVE CAPTURE: waiting for the next REAL announcement... ===")
    lines[#lines + 1] = ">>> live capture ON: remotes + system chat + AdminAnnounceGui labels."
    lines[#lines + 1] = ">>> wait for a real announcement (codes drop during events), then screenshot/paste this popup."
    label.Text = table.concat(lines, "\n")

    local function describeValue(v, depth)
        local t = typeof(v)
        if t == "string" then
            return string.format("%q", string.sub(v, 1, 120))
        elseif t == "number" or t == "boolean" then
            return tostring(v)
        elseif t == "table" then
            if depth and depth > 0 then return "table{...}" end
            local parts = {}
            local n = 0
            for k, val in pairs(v) do
                n += 1
                if n <= 20 then
                    parts[#parts + 1] = tostring(k) .. "=" .. describeValue(val, 1)
                end
                if n > 20 then break end
            end
            return "{" .. table.concat(parts, ", ") .. "}"
        elseif t == "Instance" then
            local ok, full = pcall(function() return v:GetFullName() end)
            return "Instance[" .. v.ClassName .. "] " .. (ok and string.sub(full, 1, 100) or v.Name)
        end
        return t
    end
    local function describeArgs(...)
        local tbl = table.pack(...)
        local parts = {}
        for i = 1, tbl.n do
            parts[#parts + 1] = describeValue(tbl[i], 0)
        end
        return table.concat(parts, " | ")
    end
    local function captureLine(s)
        local line = string.format("[%s] %s", os.date("%H:%M:%S"), s)
        lines[#lines + 1] = line
        label.Text = table.concat(lines, "\n")
        print(line)
    end

    if net then
        for _, name in ipairs({"RE_Announcement", "RE_ServerNotify", "RE_NotificationService/Notify"}) do
            local remote = net:FindFirstChild(name)
            if remote then
                captureConns[#captureConns + 1] = remote.OnClientEvent:Connect(function(...)
                    captureLine(name .. " args: " .. describeArgs(...))
                end)
            end
        end
        local notifService = net:FindFirstChild("RE_NotificationService")
        if notifService then
            local notifyRemote = notifService:FindFirstChild("Notify")
            if notifyRemote then
                captureConns[#captureConns + 1] = notifyRemote.OnClientEvent:Connect(function(...)
                    captureLine("RE_NotificationService/Notify args: " .. describeArgs(...))
                end)
            end
        end
    end

    local okChat, chatService = pcall(function() return game:GetService("TextChatService") end)
    if okChat and chatService and chatService.MessageReceived then
        captureConns[#captureConns + 1] = chatService.MessageReceived:Connect(function(msg)
            local txt = ""
            local src = "SYSTEM"
            pcall(function()
                txt = msg.Text or ""
                if msg.TextSource then src = "PLAYER" end
            end)
            captureLine("CHAT[" .. src .. "] " .. string.format("%q", string.sub(txt, 1, 160)))
        end)
    end

    if announceGui then
        for _, v in ipairs(announceGui:GetDescendants()) do
            if v:IsA("TextLabel") or v:IsA("TextButton") then
                local capturedObj = v
                captureConns[#captureConns + 1] = capturedObj:GetPropertyChangedSignal("Text"):Connect(function()
                    if capturedObj.Text and capturedObj.Text ~= "" then
                        captureLine("AdminAnnounceGui." .. capturedObj.Name .. " Text=" .. string.format("%q", string.sub(capturedObj.Text, 1, 160)))
                    end
                end)
            end
        end
    end

    add("DONE dumping. Live capture continues until CLOSE - send the captured lines.")
    local text = table.concat(lines, "\n")
    label.Text = text
    print(text)
    if type(setclipboard) == "function" then
        pcall(setclipboard, text)
    end
end)
