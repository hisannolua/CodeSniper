-- HISANNO diagnostic v3: EVERYTHING about this game's announcement system.
--
-- Static dump sections:
--   0. session info + executor capabilities (writefile/getconnections/...)
--   1. PlayerGui ScreenGuis list (announce-like marked)
--   2. announce-like GUI trees (AdminAnnounceGui, Notification, TopNotification,
--      Codes, ...) with live Text/Visible values
--   3. announcement controller scripts (AnnouncementController etc.):
--      path, attributes, children
--   4. FULL Packages.Net remote list (announce-like marked)
--   5. ReplicatedStorage announce-named remotes scan
--   6. handler analysis for RE_Announcement / RE_ServerNotify /
--      RE_NotificationService/Notify: per-connection getinfo / getconstants /
--      getupvalues (field names + GUI refs reveal the payload format)
--
-- Live capture (until CLOSE):
--   * args of every announce-like Net remote + the 3 main targets
--   * TextChatService messages (SYSTEM/PLAYER + TextSource UserId)
--   * AdminAnnounceGui / Notification / TopNotification label Text changes
--   * StarterGui.SetCore calls (SendNotification / ChatMakeSystemMessage),
--     passthrough-hooked when hookfunction exists, restored on CLOSE
--
-- Console UI: draggable header, collapse [-]/[+] button, COPY (clipboard),
-- DOWNLOAD (writefile -> workspace/HISANNO_announce_dump.txt, clipboard
-- fallback), FIRE TEST (fires string/table/(title,text) shapes at
-- RE_Announcement and captures the handler's reaction), CLOSE.
-- Screenshot/scroll the popup, press DOWNLOAD, or paste the text back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("HISANNO_DumpHandler")
if old then old:Destroy() end
local oldCore = nil
pcall(function() oldCore = game:GetService("CoreGui"):FindFirstChild("HISANNO_DumpHandler") end)
if oldCore then oldCore:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "HISANNO_DumpHandler"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.Size = UDim2.fromOffset(660, 440)
frame.BackgroundColor3 = Color3.fromRGB(14, 14, 17)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 36)
header.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
header.BorderSizePixel = 0
header.Parent = frame

local titleLabel = Instance.new("TextLabel")
titleLabel.Position = UDim2.fromOffset(10, 8)
titleLabel.Size = UDim2.fromOffset(310, 20)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "HISANNO ANNOUNCE DUMP"
titleLabel.TextColor3 = Color3.fromRGB(255, 213, 0)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 13
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Active = true
titleLabel.Parent = header

local function makeButton(text, width, rightOffset, color)
    local b = Instance.new("TextButton")
    b.AnchorPoint = Vector2.new(1, 0)
    b.Position = UDim2.new(1, -rightOffset, 0, 5)
    b.Size = UDim2.fromOffset(width, 26)
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.ZIndex = 5
    b.Parent = header
    return b
end
local closeBtn = makeButton("X", 30, 6, Color3.fromRGB(200, 60, 60))
local collapseBtn = makeButton("-", 30, 42, Color3.fromRGB(70, 70, 82))
local downloadBtn = makeButton("DOWNLOAD", 94, 78, Color3.fromRGB(40, 140, 70))
local copyBtn = makeButton("COPY", 58, 178, Color3.fromRGB(60, 90, 160))
local fireBtn = makeButton("FIRE TEST", 88, 242, Color3.fromRGB(160, 110, 30))

local body = Instance.new("ScrollingFrame")
body.Position = UDim2.fromOffset(0, 36)
body.Size = UDim2.new(1, 0, 1, -36)
body.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
body.BorderSizePixel = 0
body.ScrollBarThickness = 6
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.Parent = frame

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -16, 0, 0)
label.AutomaticSize = Enum.AutomaticSize.Y
label.Position = UDim2.fromOffset(8, 8)
label.BackgroundTransparency = 1
label.Text = "scanning announcements..."
label.TextColor3 = Color3.fromRGB(230, 230, 230)
label.Font = Enum.Font.Code
label.TextSize = 12
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.TextWrapped = true
label.Parent = body

if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
    gui.Parent = playerGui
end

local captureConns = {}
local setCoreRestore = nil
local function closeDump()
    for _, c in ipairs(captureConns) do
        pcall(function() c:Disconnect() end)
    end
    if setCoreRestore then
        pcall(setCoreRestore)
    end
    gui:Destroy()
end
closeBtn.Activated:Connect(closeDump)
closeBtn.MouseButton1Click:Connect(closeDump)

-- collapse / expand console body
local collapsed = false
collapseBtn.Activated:Connect(function()
    collapsed = not collapsed
    body.Visible = not collapsed
    frame.Size = UDim2.fromOffset(660, collapsed and 36 or 440)
    collapseBtn.Text = collapsed and "+" or "-"
end)
collapseBtn.MouseButton1Click:Connect(function()
    if not collapsed then collapseBtn.Activated:Wait() end
end)

-- drag window by title label
local dragging = false
local dragStart = nil
local frameStart = nil
local dragInput = nil
titleLabel.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        frameStart = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
titleLabel.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
pcall(function()
    game:GetService("UserInputService").InputChanged:Connect(function(input)
        if dragging and input == dragInput and dragStart and frameStart then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(frameStart.X.Scale, frameStart.X.Offset + delta.X, frameStart.Y.Scale, frameStart.Y.Offset + delta.Y)
        end
    end)
end)

local lines = {}
local capturedCount = 0
local function refresh()
    label.Text = table.concat(lines, "\n")
    task.defer(function()
        pcall(function()
            body.CanvasPosition = Vector2.new(0, body.AbsoluteCanvasSize.Y)
        end)
    end)
end
local function add(s)
    lines[#lines + 1] = tostring(s)
    if #lines % 30 == 0 then
        refresh()
    end
end
local function currentText()
    return table.concat(lines, "\n")
end

local function buttonFeedback(btn, txt)
    local orig = btn.Text
    btn.Text = txt
    task.delay(1.8, function()
        pcall(function() btn.Text = orig end)
    end)
end

local DUMP_FILENAME = "HISANNO_announce_dump.txt"
local function saveToWorkspaceFile()
    local text = currentText()
    if type(writefile) == "function" then
        local ok = pcall(writefile, DUMP_FILENAME, text)
        if ok then
            return true, text
        end
    end
    return false, text
end

downloadBtn.Activated:Connect(function()
    local ok, text = saveToWorkspaceFile()
    if ok then
        buttonFeedback(downloadBtn, "SAVED!")
        print("[HISANNO DUMP] saved workspace/" .. DUMP_FILENAME .. " (" .. tostring(#text) .. " chars, " .. tostring(#lines) .. " lines)")
    else
        local okc = false
        if type(setclipboard) == "function" then
            okc = pcall(setclipboard, text)
        end
        buttonFeedback(downloadBtn, okc and "COPIED!" or "NO WRITEFILE")
        print("[HISANNO DUMP] writefile unavailable; clipboard=" .. tostring(okc))
    end
end)
downloadBtn.MouseButton1Click:Connect(function() end)

copyBtn.Activated:Connect(function()
    local text = currentText()
    local okc = false
    if type(setclipboard) == "function" then
        okc = pcall(setclipboard, text)
    end
    buttonFeedback(copyBtn, okc and "COPIED!" or "NO CLIP!")
    if not okc then
        print(text)
    end
end)
copyBtn.MouseButton1Click:Connect(function() end)

task.spawn(function()
    local getinfoFn = (debug and (debug.getinfo or debug.info)) or getinfo
    local getconstantsFn = (debug and debug.getconstants) or getconstants
    local getupvaluesFn = (debug and debug.getupvalues) or getupvalues
    local connsFn = getconnections or (debug and debug.getconnections)

    local function describeValue(v, depth)
        local t = typeof(v)
        if t == "string" then
            return string.format("%q", string.sub(v, 1, 180))
        elseif t == "number" or t == "boolean" then
            return tostring(v) .. " (" .. t .. ")"
        elseif t == "table" then
            if depth and depth > 0 then
                local keys = {}
                local n = 0
                for k in pairs(v) do
                    n = n + 1
                    if n <= 20 then keys[#keys + 1] = tostring(k) end
                    if n > 20 then break end
                end
                return "table{keys(" .. tostring(n) .. "): " .. table.concat(keys, ", ") .. "}"
            end
            local parts = {}
            local n = 0
            for k, val in pairs(v) do
                n = n + 1
                if n <= 20 then
                    parts[#parts + 1] = tostring(k) .. "=" .. describeValue(val, 1)
                end
                if n > 20 then break end
            end
            return "{" .. table.concat(parts, ", ") .. "}"
        elseif t == "Instance" then
            local ok, full = pcall(function() return v:GetFullName() end)
            return "Instance[" .. v.ClassName .. "] " .. (ok and string.sub(full, 1, 120) or v.Name)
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
    local function describeArgs(...)
        local tbl = table.pack(...)
        local parts = {}
        for i = 1, tbl.n do
            parts[#parts + 1] = describeValue(tbl[i], 0)
        end
        return table.concat(parts, " | ")
    end
    local function captureLine(s)
        capturedCount = capturedCount + 1
        local line = string.format("[%s] %s", os.date("%H:%M:%S"), s)
        lines[#lines + 1] = line
        pcall(function()
            titleLabel.Text = "HISANNO ANNOUNCE DUMP (captured: " .. tostring(capturedCount) .. ")"
        end)
        refresh()
        print(line)
    end

    local function isAnnounceLike(name)
        local n = string.lower(tostring(name or ""))
        return string.find(n, "announc", 1, true) ~= nil
            or string.find(n, "notif", 1, true) ~= nil
            or string.find(n, "broadcast", 1, true) ~= nil
            or string.find(n, "servernotify", 1, true) ~= nil
    end
    local function guiText(v)
        local t = ""
        pcall(function() t = v.Text or "" end)
        return t
    end

    -- ===== 0. session info =====
    add("=== 0. SESSION ===")
    add("time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    pcall(function()
        add("game: PlaceId=" .. tostring(game.PlaceId) .. " GameId=" .. tostring(game.GameId) .. " JobId=" .. tostring(game.JobId))
        add("player: " .. player.Name .. " (UserId=" .. tostring(player.UserId) .. ") DisplayName=" .. tostring(player.DisplayName))
    end)
    pcall(function()
        local ex = nil
        if identifyexecutor then ex = identifyexecutor() end
        if not ex and getexecutorname then ex = getexecutorname() end
        add("executor: " .. tostring(ex or "unknown"))
    end)
    add("capabilities: writefile=" .. tostring(type(writefile) == "function")
        .. " setclipboard=" .. tostring(type(setclipboard) == "function")
        .. " getconnections=" .. tostring(type(connsFn) == "function")
        .. " hookfunction=" .. tostring(type(hookfunction) == "function")
        .. " firesignal=" .. tostring(type(firesignal) == "function")
        .. " getconstants=" .. tostring(type(getconstantsFn) == "function")
        .. " getupvalues=" .. tostring(type(getupvaluesFn) == "function"))

    -- ===== 1. PlayerGui ScreenGuis =====
    add("")
    add("=== 1. PlayerGui ScreenGuis ===")
    for _, g in ipairs(playerGui:GetChildren()) do
        local mark = isAnnounceLike(g.Name) and " <<< ANNOUNCE-LIKE" or ""
        local enabled = ""
        if g:IsA("ScreenGui") then
            enabled = " Enabled=" .. tostring(g.Enabled) .. " DisplayOrder=" .. tostring(g.DisplayOrder)
        end
        add("[" .. g.ClassName .. "] " .. g.Name .. enabled .. mark)
    end
    refresh()

    -- ===== 2. announce-like GUI trees =====
    add("")
    add("=== 2. Announce-like GUI trees ===")
    local guiTargets = {}
    for _, g in ipairs(playerGui:GetChildren()) do
        if g:IsA("ScreenGui") and (isAnnounceLike(g.Name) or g.Name == "Codes" or g.Name == "GlobalTimer") then
            guiTargets[#guiTargets + 1] = g
        end
    end
    if #guiTargets == 0 then
        add("(none found)")
    end
    for _, g in ipairs(guiTargets) do
        add("")
        add("--- ScreenGui: " .. g.Name .. " Enabled=" .. tostring(g.Enabled) .. " ---")
        local count = 0
        for _, v in ipairs(g:GetDescendants()) do
            count = count + 1
            if count > 400 then
                add("  ... (truncated at 400)")
                break
            end
            local extra = ""
            if v:IsA("TextLabel") or v:IsA("TextButton") or v:IsA("TextBox") then
                extra = string.format(" Text=%q", string.sub(guiText(v), 1, 100))
            end
            if v:IsA("GuiObject") then
                extra = extra .. " Visible=" .. tostring(v.Visible)
            end
            add("  [" .. v.ClassName .. "] " .. v.Name .. extra)
            if count % 100 == 0 then task.wait() end
        end
    end
    refresh()

    -- ===== 3. controller scripts =====
    add("")
    add("=== 3. Announcement controller scripts ===")
    local playerScripts = player:FindFirstChild("PlayerScripts")
    local foundController = false
    if playerScripts then
        local scanned = 0
        for _, v in ipairs(playerScripts:GetDescendants()) do
            scanned = scanned + 1
            if scanned % 200 == 0 then task.wait() end
            if (v:IsA("LocalScript") or v:IsA("ModuleScript") or v:IsA("Script")) and isAnnounceLike(v.Name) then
                foundController = true
                local full = ""
                pcall(function() full = v:GetFullName() end)
                add("[" .. v.ClassName .. "] " .. v.Name .. " -> " .. string.sub(full, 1, 160))
                pcall(function()
                    local attrs = v:GetAttributes()
                    local parts = {}
                    for k, val in pairs(attrs) do
                        parts[#parts + 1] = tostring(k) .. "=" .. tostring(val)
                    end
                    if #parts > 0 then
                        add("  attributes: " .. table.concat(parts, ", "))
                    end
                end)
                local childNames = {}
                local ci = 0
                for _, ch in ipairs(v:GetChildren()) do
                    ci = ci + 1
                    if ci <= 25 then
                        childNames[#childNames + 1] = ch.Name .. "[" .. ch.ClassName .. "]"
                    end
                end
                if ci > 0 then
                    add("  children(" .. tostring(ci) .. "): " .. table.concat(childNames, ", "))
                end
            end
        end
    end
    if not foundController then
        add("(no announce/notification controller script found under PlayerScripts)")
    end
    refresh()

    -- ===== 4+5. Net remotes + RS scan =====
    local packages = ReplicatedStorage:FindFirstChild("Packages")
    local net = packages and packages:FindFirstChild("Net")
    local liveRemotes = {}
    local liveSeen = {}
    local function addLiveRemote(remote, label)
        if remote and remote:IsA("RemoteEvent") and not liveSeen[remote] then
            liveSeen[remote] = true
            liveRemotes[#liveRemotes + 1] = { remote = remote, label = label or remote.Name }
        end
    end

    add("")
    add("=== 4. Packages.Net remotes (full list) ===")
    if not net then
        add("Packages.Net NOT FOUND")
    else
        local total = 0
        local marked = 0
        for _, v in ipairs(net:GetDescendants()) do
            total = total + 1
            if total % 100 == 0 then task.wait() end
            if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
                local mark = ""
                if isAnnounceLike(v.Name) then
                    mark = " <<< ANNOUNCE-LIKE"
                    marked = marked + 1
                    if v:IsA("RemoteEvent") then
                        addLiveRemote(v, v.Name)
                    end
                end
                local full = ""
                pcall(function() full = v:GetFullName() end)
                add("[" .. v.ClassName .. "] " .. string.sub(full, 1, 140) .. mark)
            end
        end
        add("Net descendants scanned: " .. tostring(total) .. ", announce-like remotes: " .. tostring(marked))
    end
    refresh()

    add("")
    add("=== 5. ReplicatedStorage announce-named remotes ===")
    local rsFound = 0
    local rsScanned = 0
    for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
        rsScanned = rsScanned + 1
        if rsScanned % 250 == 0 then task.wait() end
        if rsScanned > 6000 then
            add("  ...(RS scan capped at 6000)")
            break
        end
        if (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) and isAnnounceLike(v.Name) then
            rsFound = rsFound + 1
            local full = ""
            pcall(function() full = v:GetFullName() end)
            add("[" .. v.ClassName .. "] " .. string.sub(full, 1, 140))
            if v:IsA("RemoteEvent") and rsFound <= 15 then
                addLiveRemote(v, v.Name)
            end
        end
    end
    add("RS announce-named remotes: " .. tostring(rsFound))
    refresh()

    -- ===== 6. handler analysis =====
    add("")
    add("=== 6. Announcement handlers (getinfo/getconstants/getupvalues) ===")
    local function dumpConnection(remoteName, conn, idx)
        add(string.format("--- %s connection #%d ---", remoteName, idx))
        pcall(function()
            if conn.Enabled ~= nil then
                add("  Enabled=" .. tostring(conn.Enabled))
            end
        end)
        local fn = nil
        local fok, fval = pcall(function() return conn.Function end)
        if fok then fn = fval end
        if type(fn) ~= "function" then
            add("  (no Function access)")
            return
        end
        if getinfoFn then
            local ok, info = pcall(getinfoFn, fn, "slntua")
            if ok and type(info) == "table" then
                add("  source: " .. tostring(info.short_src or info.source or "?"))
                add("  linedefined=" .. tostring(info.linedefined) .. " lastlinedefined=" .. tostring(info.lastlinedefined)
                    .. " nparams=" .. tostring(info.nparams) .. " isvararg=" .. tostring(info.isvararg)
                    .. " name=" .. tostring(info.name) .. " namewhat=" .. tostring(info.namewhat) .. " what=" .. tostring(info.what))
            else
                add("  getinfo failed: " .. tostring(info))
            end
        else
            add("  NO getinfo in this executor")
        end
        if getconstantsFn then
            local ok, consts = pcall(getconstantsFn, fn)
            if ok and type(consts) == "table" then
                local count = consts.n or #consts
                add("  constants(" .. tostring(count) .. "):")
                for i = 1, math.min(count, 200) do
                    local v = consts[i]
                    if v ~= nil then
                        add("    const[" .. tostring(i) .. "] " .. describeValue(v, 1))
                    end
                end
                if count > 200 then
                    add("    ...(truncated at 200)")
                end
            else
                add("  getconstants failed: " .. tostring(consts))
            end
        else
            add("  NO getconstants in this executor")
        end
        if getupvaluesFn then
            local ok, ups = pcall(getupvaluesFn, fn)
            if ok and type(ups) == "table" then
                local idxs = {}
                for i in pairs(ups) do idxs[#idxs + 1] = i end
                table.sort(idxs, function(a, b) return tostring(a) < tostring(b) end)
                add("  upvalues(" .. tostring(#idxs) .. "):")
                local shown = 0
                for _, i in ipairs(idxs) do
                    shown = shown + 1
                    if shown > 60 then
                        add("    ...(truncated at 60)")
                        break
                    end
                    local nm = "?"
                    if debug and debug.getupvalue then
                        local nok, nval = pcall(debug.getupvalue, fn, tonumber(i) or i)
                        if nok and nval then nm = tostring(nval) end
                    end
                    add("    up[" .. tostring(i) .. "] (" .. nm .. ") = " .. describeValue(ups[i], 1))
                end
            else
                add("  getupvalues failed: " .. tostring(ups))
            end
        else
            add("  NO getupvalues in this executor")
        end
    end

    if not net then
        add("Packages.Net NOT FOUND - handler section skipped")
    else
        local targets = {}
        local targetSeen = {}
        local function addTarget(r)
            if r and not targetSeen[r] then
                targetSeen[r] = true
                targets[#targets + 1] = r
            end
        end
        for _, name in ipairs({"RE_Announcement", "RE_ServerNotify", "RE_NotificationService/Notify"}) do
            addTarget(net:FindFirstChild(name))
        end
        local notifService = net:FindFirstChild("RE_NotificationService")
        if notifService then
            addTarget(notifService:FindFirstChild("Notify"))
        end
        if not connsFn then
            add("NO getconnections in this executor - cannot list handler functions")
        end
        for _, remote in ipairs(targets) do
            add("")
            local full = ""
            pcall(function() full = remote:GetFullName() end)
            add("### " .. string.sub(full, 1, 140))
            addLiveRemote(remote, remote.Name)
            if connsFn then
                local ok, cs = pcall(connsFn, remote.OnClientEvent)
                if ok and type(cs) == "table" then
                    add("connections: " .. tostring(#cs))
                    for i, conn in ipairs(cs) do
                        dumpConnection(remote.Name, conn, i)
                        task.wait()
                    end
                else
                    add("getconnections failed: " .. tostring(cs))
                end
            end
        end
    end
    refresh()

    -- ===== LIVE CAPTURE =====
    add("")
    add("=== 7. LIVE CAPTURE ===")
    add(">>> capturing: announce remotes (" .. tostring(#liveRemotes) .. ") + system chat + GUI label changes + StarterGui.SetCore")
    add(">>> wait for a REAL announcement, or press FIRE TEST. Press DOWNLOAD any time to save workspace/" .. DUMP_FILENAME)
    refresh()

    for _, entry in ipairs(liveRemotes) do
        local remoteName = entry.label
        local remote = entry.remote
        pcall(function()
            captureConns[#captureConns + 1] = remote.OnClientEvent:Connect(function(...)
                captureLine(remoteName .. " args: " .. describeArgs(...))
            end)
        end)
    end

    pcall(function()
        local chatService = game:GetService("TextChatService")
        if chatService and chatService.MessageReceived then
            captureConns[#captureConns + 1] = chatService.MessageReceived:Connect(function(msg)
                local txt = ""
                local src = "SYSTEM"
                local uid = ""
                pcall(function()
                    txt = msg.Text or ""
                    if msg.TextSource then
                        src = "PLAYER"
                        uid = " uid=" .. tostring(msg.TextSource.UserId)
                    end
                end)
                captureLine("CHAT[" .. src .. " title=" .. tostring(msg and msg.PrefixText or "") .. uid .. "] " .. string.format("%q", string.sub(txt, 1, 200)))
            end)
        end
    end)

    for _, g in ipairs(guiTargets) do
        for _, v in ipairs(g:GetDescendants()) do
            if v:IsA("TextLabel") or v:IsA("TextButton") then
                local capturedObj = v
                local guiNameForLog = g.Name
                pcall(function()
                    captureConns[#captureConns + 1] = capturedObj:GetPropertyChangedSignal("Text"):Connect(function()
                        if capturedObj.Text and capturedObj.Text ~= "" then
                            captureLine(guiNameForLog .. "." .. capturedObj.Name .. " Text=" .. string.format("%q", string.sub(capturedObj.Text, 1, 200)))
                        end
                    end)
                end)
            end
        end
        if g:IsA("ScreenGui") then
            local capturedGui = g
            pcall(function()
                captureConns[#captureConns + 1] = capturedGui:GetPropertyChangedSignal("Enabled"):Connect(function()
                    captureLine(capturedGui.Name .. " Enabled=" .. tostring(capturedGui.Enabled))
                end)
            end)
        end
    end

    -- StarterGui.SetCore capture (passthrough, restored on CLOSE)
    pcall(function()
        if type(hookfunction) == "function" and StarterGui and StarterGui.SetCore then
            local oldFn = nil
            local newFn = function(arg, ...)
                local tbl = table.pack(...)
                pcall(function()
                    captureLine("SetCore method=" .. tostring(tbl[1]) .. " data=" .. describeValue(tbl[2], 0))
                end)
                return oldFn(arg, ...)
            end
            oldFn = hookfunction(StarterGui.SetCore, newFn)
            setCoreRestore = function()
                pcall(function()
                    if oldFn then
                        hookfunction(StarterGui.SetCore, oldFn)
                    end
                end)
            end
            captureLine("SetCore hook installed (SendNotification/ChatMakeSystemMessage capture ON)")
        end
    end)

    -- FIRE TEST button: fire 3 payload shapes at RE_Announcement, capture reaction
    local function fireShape(remote, labelText, ...)
        local args = table.pack(...)
        captureLine("FIRE TEST -> RE_Announcement shape=" .. labelText)
        if type(firesignal) == "function" then
            local parts = {}
            for i = 1, args.n do parts[#parts + 1] = args[i] end
            pcall(firesignal, remote.OnClientEvent, table.unpack(parts, 1, args.n))
        elseif type(connsFn) == "function" then
            local ok, cs = pcall(connsFn, remote.OnClientEvent)
            if ok and type(cs) == "table" then
                for _, c in ipairs(cs) do
                    if c.Enabled ~= false then
                        pcall(function() c:Fire(table.unpack(args, 1, args.n)) end)
                    end
                end
            end
        end
    end
    fireBtn.Activated:Connect(function()
        local remote = nil
        pcall(function()
            local pkgs = ReplicatedStorage:FindFirstChild("Packages")
            local netFolder = pkgs and pkgs:FindFirstChild("Net")
            remote = netFolder and netFolder:FindFirstChild("RE_Announcement")
        end)
        if not remote then
            captureLine("FIRE TEST: RE_Announcement NOT FOUND under Packages.Net")
            return
        end
        local testText = "USE CODE: HISANNO FIRE TEST"
        fireShape(remote, "string", testText)
        fireShape(remote, "table", {
            Text = testText,
            text = testText,
            Message = testText,
            message = testText,
            Content = testText,
            content = testText,
            Duration = 4,
            duration = 4,
            Sender = "System",
            sender = "System",
        })
        fireShape(remote, "(title,text)", "HISANNO TEST", testText)
        task.delay(0.8, function()
            captureLine("FIRE TEST done - look above for RE_Announcement args lines + AdminAnnounceGui label lines: whichever shape made the banner change is the format")
        end)
    end)
    fireBtn.MouseButton1Click:Connect(function() end)

    add("DONE static dump (" .. tostring(#lines) .. " lines). Live capture runs until CLOSE/X. Use DOWNLOAD to save the file.")
    refresh()

    -- auto-save static snapshot to workspace file when writefile exists
    local savedNow = false
    if type(writefile) == "function" then
        savedNow = pcall(writefile, DUMP_FILENAME, currentText())
    end
    if savedNow then
        captureLine("auto-saved static dump -> workspace/" .. DUMP_FILENAME .. " (press DOWNLOAD later to refresh with live lines)")
    end
end)
