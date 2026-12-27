--[[
    HISANNO Code Sniper
    Menu: Ace Code Sniper menu, rebranded Ace -> HISANNO.
    Core: HISANNO reference logic (strict trigger matching, answer cleaning,
    math evaluation, multi-word collect, fast/spam redeem, chat / notification
    listeners) with its HUD and settings UI removed.
    Triggers: expanded with additional similar phrases (see seenCodes.triggers).
    Delays: fast redeem 0.01s, normal 0.02s (was 0.1s); other submit waits reduced.
    Built by tools/build_hisanno.py from the files in google_drive/.
]]
local cloneref = cloneref or function(object) return object end
local Players           = cloneref(game:GetService("Players"))
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local RunService        = cloneref(game:GetService("RunService"))
local UserInputService  = cloneref(game:GetService("UserInputService"))
local HttpService       = cloneref(game:GetService("HttpService"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

if getgenv and getgenv().StopHISANNO then pcall(getgenv().StopHISANNO) end
if getgenv and getgenv().StopAura then pcall(getgenv().StopAura) end

-- CONFIGURATION SYSTEM --
local CONFIG_FILE = "hisanno_code_sniper_config.json"
local OLD_CONFIG_FILE = "ace_code_sniper_auto_redeem_test_config.json" -- Ace-era config, read once for migration
local savedConfig = {
    codeSniper = true,
    autoSubmit = true,
    submitAfter = 3,
    retypeInvalid = false,
    riddleSolver = false,
    spamSubmit = false,
    insertMode = true,
    inputMethod = "insert",
    ultraMode = false,
    fastRedeem = true,
    logAll = true,
}
pcall(function()
    if type(isfile) == "function" and type(readfile) == "function" then
        local cfgFile = nil
        if isfile(CONFIG_FILE) then cfgFile = CONFIG_FILE
        elseif isfile(OLD_CONFIG_FILE) then cfgFile = OLD_CONFIG_FILE end
        if cfgFile then
        local decoded = HttpService:JSONDecode(readfile(cfgFile))
        if type(decoded) == "table" then
            if type(decoded.codeSniper) == "boolean" then savedConfig.codeSniper = decoded.codeSniper end
            if type(decoded.autoSubmit) == "boolean" then savedConfig.autoSubmit = decoded.autoSubmit end
            if type(decoded.submitAfter) == "number" then savedConfig.submitAfter = math.max(1, math.floor(decoded.submitAfter)) end
            if type(decoded.retypeInvalid) == "boolean" then savedConfig.retypeInvalid = decoded.retypeInvalid end
            if type(decoded.riddleSolver) == "boolean" then savedConfig.riddleSolver = decoded.riddleSolver end
            if type(decoded.spamSubmit) == "boolean" then savedConfig.spamSubmit = decoded.spamSubmit end
            if type(decoded.fastRedeem) == "boolean" then savedConfig.fastRedeem = decoded.fastRedeem end
            if type(decoded.logAll) == "boolean" then savedConfig.logAll = decoded.logAll end
            if type(decoded.insertMode) == "boolean" then savedConfig.insertMode = decoded.insertMode end
            if type(decoded.inputMethod) == "string" and ({insert = true, chunk = true, perchar = true, focused = true, remote = true, turbo = true, ghost = true})[decoded.inputMethod] then savedConfig.inputMethod = decoded.inputMethod end
            if type(decoded.ultraMode) == "boolean" then savedConfig.ultraMode = decoded.ultraMode end
        end
        end
    end
end)

local function saveConfig()
    if type(writefile) ~= "function" then return end
    pcall(function()
        writefile(CONFIG_FILE, HttpService:JSONEncode({
            codeSniper = savedConfig.codeSniper,
            autoSubmit = savedConfig.autoSubmit,
            submitAfter = savedConfig.submitAfter,
            retypeInvalid = savedConfig.retypeInvalid,
            riddleSolver = savedConfig.riddleSolver,
            spamSubmit = savedConfig.spamSubmit,
            fastRedeem = savedConfig.fastRedeem,
            logAll = savedConfig.logAll,
            insertMode = savedConfig.insertMode,
            inputMethod = savedConfig.inputMethod,
            ultraMode = savedConfig.ultraMode,
        }))
    end)
end

-- STATE VARIABLES --
local _enabled              = savedConfig.codeSniper
local _focused              = nil
local _lastBox              = nil
local _autoAccept           = savedConfig.autoSubmit
local _insertMode           = savedConfig.insertMode ~= false
local _inputMethod          = savedConfig.inputMethod or (_insertMode and "insert" or "chunk")
local _inputMethods         = {"insert", "chunk", "perchar", "focused", "remote", "turbo", "ghost"}
local _inputMethodNames     = {insert = "Insert rest", chunk = "Chunked", perchar = "Per-char", focused = "Focused", remote = "Remote", turbo = "Turbo 0.01", ghost = "Ghost 0.01"}
local _ultraOn = false
local _ultraToken = 0
local _ultraConns = {}
local function _ultraIsProtected(inst)
    local char = nil
    pcall(function()
        local lp = Players and Players.LocalPlayer
        char = lp and lp.Character
    end)
    if char then
        if inst == char then
            return true
        end
        local ok, inside = pcall(function() return inst:IsDescendantOf(char) end)
        if ok and inside then
            return true
        end
    end
    return false
end
local function _ultraAncestorNamed(o, name)
    local p = o
    while p ~= nil do
        if p.Name == name then return true end
        p = p.Parent
    end
    return false
end
local function _ultraIsServiceLevel(o)
    local par = o.Parent
    if not par then
        return true
    end
    local pc = par.ClassName
    return pc == "PlayerGui" or pc == "PlayerScripts" or pc == "Workspace" or pc == "StarterGui" or pc == "CoreGui"
end
local function _ultraFreezeInst(o)
    local cls = o.ClassName
    if cls == "Animator" then
        local ok, tracks = pcall(function() return o:GetPlayingAnimationTracks() end)
        if ok and tracks then
            for _, tr in ipairs(tracks) do
                pcall(function() tr:Stop(0) end)
                pcall(function() tr:Destroy() end)
            end
        end
    elseif cls == "LocalScript" then
        if not _ultraAncestorNamed(o, "HISANNOCodeSniperUI") and not _ultraAncestorNamed(o, "Codes") and not _ultraIsServiceLevel(o) then
            pcall(function() o.Enabled = false end)
        end
    end
end
local function _ultraFreezeAnimations(root)
    if not root then
        return
    end
    local ok, desc = pcall(function() return root:GetDescendants() end)
    if not ok or not desc then
        return
    end
    for _, d in ipairs(desc) do
        pcall(function() _ultraFreezeInst(d) end)
    end
end
local function _ultraCancelTweens()
    local ok, ts = pcall(function() return game:GetService("TweenService") end)
    if not ok or not ts then
        return
    end
    local ok2, tweens = pcall(function() return ts:GetTweens() end)
    if ok2 and tweens then
        for _, tw in ipairs(tweens) do
            pcall(function() tw:Cancel() end)
        end
    end
end
local function _ultraShouldDestroy(inst)
    if _ultraIsProtected(inst) then
        return false
    end
    if _ultraAncestorNamed(inst, "HISANNOCodeSniperUI") then
        return false
    end
    local cls = inst.ClassName
    if cls == "Decal" or cls == "Texture" or cls == "SurfaceAppearance" or cls == "ParticleEmitter" or cls == "Trail" or cls == "Beam" or cls == "Fire" or cls == "Smoke" or cls == "Sparkles" or cls == "PointLight" or cls == "SpotLight" or cls == "SurfaceLight" or cls == "Sound" or cls == "BillboardGui" or cls == "SurfaceGui" or cls == "SpecialMesh" or cls == "Mesh" or cls == "Tool" or cls == "Animation" or cls == "Attachment" or cls == "Clouds" or cls == "ForceField" or cls == "Highlight" or cls == "SelectionBox" or cls == "SelectionSphere" or cls == "ReflectionProbe" or cls == "Atmosphere" or cls == "Sky" or cls == "BloomEffect" or cls == "BlurEffect" or cls == "ColorCorrectionEffect" or cls == "SunRaysEffect" or cls == "DepthOfFieldEffect" or cls == "SpringConstraint" or cls == "AlignPosition" or cls == "AlignOrientation" or cls == "RopeConstraint" or cls == "RodConstraint" or cls == "HingeConstraint" or cls == "CylindricalConstraint" or cls == "PrismaticConstraint" or cls == "BallSocketConstraint" or cls == "BodyVelocity" or cls == "BodyGyro" or cls == "BodyPosition" or cls == "BodyForce" or cls == "BodyAngularVelocity" or cls == "VectorForce" or cls == "LinearVelocity" or cls == "AngularVelocity" or cls == "Torque" or cls == "UIGradient" or cls == "UIScale" or cls == "UIStroke" then
        return true
    end
    local nm = string.lower(inst.Name or "")
    if string.find(nm, "cutscene", 1, true) or string.find(nm, "vfx", 1, true) or string.find(nm, "particle", 1, true) then
        return true
    end
    return false
end
local function _ultraSweepRoot(root)
    if not root then
        return 0
    end
    local removed = 0
    local descendants = root:GetDescendants()
    for _, inst in ipairs(descendants) do
        if inst.Parent ~= nil and _ultraShouldDestroy(inst) then
            if pcall(function() inst:Destroy() end) then
                removed = removed + 1
            end
        end
    end
    return removed
end
local function _ultraSweep()
    local ws = game:GetService("Workspace")
    local removed = _ultraSweepRoot(ws)
    pcall(function()
        ws.Terrain.WaterWaveSize = 0
        ws.Terrain.WaterWaveSpeed = 0
        ws.Terrain.WaterTransparency = 1
    end)
    pcall(function()
        local cam = ws.CurrentCamera
        if cam then
            cam.CameraType = Enum.CameraType.Custom
        end
    end)
    local lighting = game:GetService("Lighting")
    pcall(function() lighting.GlobalShadows = false end)
    for _, inst in ipairs(lighting:GetDescendants()) do
        local cls = inst.ClassName
        if cls == "Atmosphere" or cls == "Sky" or cls == "BloomEffect" or cls == "BlurEffect" or cls == "ColorCorrectionEffect" or cls == "SunRaysEffect" or cls == "DepthOfFieldEffect" or _ultraShouldDestroy(inst) then
            pcall(function() inst:Destroy() end)
        end
    end
    pcall(function()
        removed = removed + _ultraSweepRoot(game:GetService("SoundService"))
    end)
    pcall(function()
        local lp = Players and Players.LocalPlayer
        local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
        if pg then
            removed = removed + _ultraSweepRoot(pg)
        end
    end)
    pcall(function()
        removed = removed + _ultraSweepRoot(game:GetService("StarterGui"))
    end)
    pcall(function() _ultraFreezeAnimations(ws) end)
    pcall(function()
        local lp2 = Players and Players.LocalPlayer
        local pg2 = lp2 and lp2:FindFirstChildOfClass("PlayerGui")
        _ultraFreezeAnimations(pg2)
    end)
    pcall(function() _ultraFreezeAnimations(game:GetService("PlayerScripts")) end)
    pcall(function() _ultraCancelTweens() end)
    return removed
end
local function _setUltraMode(on)
    _ultraOn = on
    for _, c in ipairs(_ultraConns) do
        pcall(function() c:Disconnect() end)
    end
    _ultraConns = {}
    _ultraToken = _ultraToken + 1
    local myToken = _ultraToken
    if not on then
        return
    end
    local removed = _ultraSweep()
    local function watch(root)
        if not root then
            return
        end
        pcall(function()
            _ultraConns[#_ultraConns + 1] = root.DescendantAdded:Connect(function(inst)
                if _ultraOn and _ultraToken == myToken then
                    if _ultraShouldDestroy(inst) then
                        pcall(function() inst:Destroy() end)
                    else
                        pcall(function() _ultraFreezeInst(inst) end)
                    end
                end
            end)
        end)
    end
    watch(game:GetService("Workspace"))
    pcall(function() watch(game:GetService("Lighting")) end)
    pcall(function() watch(game:GetService("SoundService")) end)
    pcall(function()
        local lp = Players and Players.LocalPlayer
        watch(lp and lp:FindFirstChildOfClass("PlayerGui"))
    end)
    task.spawn(function()
        while _ultraOn and _ultraToken == myToken do
            task.wait(3)
            if _ultraOn and _ultraToken == myToken then
                _ultraSweep()
            end
        end
    end)
    return removed
end
local _submitAfter          = savedConfig.submitAfter
local _lastWatchedBox       = nil
local _boxTextConn          = nil
local _boxAncestryConn      = nil
local _boxVisibilityConns   = {}
local _retypeInvalid        = savedConfig.retypeInvalid
local _riddleSolver         = savedConfig.riddleSolver
local _lastNonBlankBoxText  = ""
local _pendingRejectedText  = nil
local _pendingRejectedBox   = nil
local _pendingRejectedUntil = 0
local _pendingRejectedToken = 0
-- Word-count / case handling now lives in the HISANNO core (seenCodes.wordLimit).
local SUBMIT_DELAY = savedConfig.fastRedeem == false and 0.03 or 0.01 -- reduced submit delay (was 0.05s waits)
local seenCodes = nil -- assigned by the HISANNO core section below

local getupvalues = (debug and debug.getupvalues) or getupvalues
local getconns    = getconnections or (debug and debug.getconnections)
local setupv      = (debug and debug.setupvalue) or setupvalue

-- AI RIDDLE SOLVER --
local httpRequest   = (syn and syn.request) or (http and http.request) or request or http_request
local RIDDLE_URL    = "https://sab-riddle-solver.xyrcheatz.workers.dev"
local RIDDLE_TOKEN  = "0facce8d7ac3a4b6fc4b6ae068b3b219883009780cb2ca31"
local RIDDLE_MODEL  = "qwen"
local _solving      = 0
local _solvedCount  = 0
local _lastTypedSeq = 0
local _riddleSeq    = 0

local function normalizeCode(s)
    return (tostring(s or "")):match("^%s*(.-)%s*$") or ""
end

local function aiPost(path, body)
    if not httpRequest then return nil end
    local ok, res = pcall(httpRequest, {
        Url = RIDDLE_URL .. path,
        Method = "POST",
        Headers = {
            ["Content-Type"] = "application/json",
            ["Authorization"] = "Bearer " .. RIDDLE_TOKEN,
        },
        Body = HttpService:JSONEncode(body),
    })
    if not ok or type(res) ~= "table" then return nil end
    local raw = res.Body or res.body
    if type(raw) ~= "string" then return nil end
    local okd, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if okd and type(data) == "table" then return data end
    return nil
end

local function solveRiddle(message, seq)
    _solving = _solving + 1
    if setStatus then setStatus("AI solving riddle...", COLORS and COLORS.Text or Color3.fromRGB(200,200,200)) end
    task.spawn(function()
        local data = aiPost("/solve", { message = message, model = RIDDLE_MODEL, history = {} })
        _solving = math.max(0, _solving - 1)
        if not _enabled then return end
        local top = (data and data.riddle == true and type(data.answers) == "table" and data.answers[1])
                    and normalizeCode(data.answers[1]) or nil
        if top and #top > 0 and _riddleSolver and seq >= _lastTypedSeq then
            _lastTypedSeq = seq
            _solvedCount  = _solvedCount + 1
            if setStatus then setStatus("AI answer: " .. top, COLORS and COLORS.Green or Color3.fromRGB(0,255,0)) end
            if flashCode then flashCode(top) end
            if sendChat then sendChat(top) else typeAndSubmitCode(top) end
        elseif not top or #top == 0 then
            if setStatus then setStatus("AI: no answer found", COLORS and COLORS.Red or Color3.fromRGB(255,0,0)) end
        end
    end)
end

local setStatus, flashCode
local rememberPendingSubmission, clearPendingSubmission, handleRedemptionFeedback
local clearHisannoCapture
local typeAndSubmitCode, sendChat, setCodes, MatchTrigger, CleanAnswer, MentionTrigger, runSelfTest
local _lastStatusMsg = nil

-- UTILITY & REDEEM LOGIC --
local function isOurGui(instance)
    local p = instance
    for _ = 1, 10 do
        if not p then break end
        if p.Name == "HISANNOCodeSniperUI" or p.Name == "ACECodeSniperUI" or p.Name == "SourcesHubRedeemerGui" then return true end
        p = p.Parent
    end
    return false
end

local function isVisibleChain(inst)
    local current = inst
    while current do
        if current:IsA("GuiObject") and not current.Visible then return false end
        if current:IsA("ScreenGui") then return current.Enabled end
        current = current.Parent
    end
    return true
end

local function findAllTextBoxes(pg)
    local boxes = {}
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and not isOurGui(gui) then
            for _, d in ipairs(gui:GetDescendants()) do
                if d:IsA("TextBox") and not isOurGui(d) then
                    boxes[#boxes+1] = d
                end
            end
        end
    end
    return boxes
end

local function findCodeButtons(pg)
    local btns = {}
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and not isOurGui(gui) then
            for _, d in ipairs(gui:GetDescendants()) do
                if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                    local n  = d.Name:lower()
                    local pn = (d.Parent and d.Parent.Name or ""):lower()
                    if (n:find("code") or n:find("redeem") or pn:find("code") or pn:find("redeem"))
                        and isVisibleChain(d) then
                        btns[#btns+1] = d
                    end
                end
            end
        end
    end
    return btns
end

local function clickButton(btn)
    if not btn then return false end
    local methods = {}
    
    methods[#methods+1] = function() btn.MouseButton1Click:Fire() end
    methods[#methods+1] = function() btn.Activated:Fire() end
    
    if typeof(firesignal) == "function" then
        methods[#methods+1] = function() firesignal(btn.MouseButton1Click) end
        methods[#methods+1] = function() firesignal(btn.Activated) end
    end
    
    if typeof(getconns) == "function" then
        methods[#methods+1] = function()
            local ok, cs = pcall(getconns, btn.MouseButton1Click)
            if ok and type(cs) == "table" then
                for _, c in ipairs(cs) do pcall(function() c:Fire() end) end
            end
            local ok2, cs2 = pcall(getconns, btn.Activated)
            if ok2 and type(cs2) == "table" then
                for _, c in ipairs(cs2) do pcall(function() c:Fire() end) end
            end
        end
    end
    
    if typeof(fireclick) == "function" then
        methods[#methods+1] = function() fireclick(btn) end
    end
    
    local anyOk = false
    for _, fn in ipairs(methods) do
        local ok = pcall(fn)
        anyOk = anyOk or ok
    end
    return anyOk
end

local function fireBoxFocusLost(box)
    if not box then return false end
    local anyFired = false
    
    if typeof(firesignal) == "function" then
        local ok = pcall(firesignal, box.FocusLost, true)
        anyFired = anyFired or ok
    end
    
    if typeof(getconns) == "function" then
        local ok, cs = pcall(getconns, box.FocusLost)
        if ok and type(cs) == "table" then
            for _, c in ipairs(cs) do
                local fn
                pcall(function() fn = c.Function end)
                if fn and typeof(getupvalues) == "function" and typeof(setupv) == "function" then
                    local uOk, ups = pcall(getupvalues, fn)
                    if uOk and type(ups) == "table" then
                        for i, v in pairs(ups) do
                            if type(v) == "boolean" and v == true then
                                pcall(setupv, fn, i, false)
                            end
                        end
                    end
                end
                local fOk = pcall(function()
                    if c.Enabled ~= false then c:Fire(true) end
                end)
                anyFired = anyFired or fOk
            end
        end
    end
    
    return anyFired
end

local _antiKickInstalled = false
local function installAntiKick()
    if _antiKickInstalled then
        return
    end
    _antiKickInstalled = true
    pcall(function()
        if not (getrawmetatable and setreadonly and newcclosure and getnamecallmethod) then
            return
        end
        local mt = getrawmetatable(game)
        if not mt or not mt.__namecall then
            return
        end
        local oldNamecall = mt.__namecall
        setreadonly(mt, false)
        mt.__namecall = newcclosure(function(self, ...)
            if getnamecallmethod() == "Kick" then
                return nil
            end
            return oldNamecall(self, ...)
        end)
        setreadonly(mt, true)
    end)
    pcall(function()
        local hook = hookFn or hookfunction
        local players = game:GetService("Players")
        local lp = players and players.LocalPlayer
        if hook and lp and lp.Kick then
            hook(lp.Kick, function()
                return nil
            end)
        end
    end)
end
installAntiKick()

local _humanTypeToken = 0
local function humanTypeIntoBox(box, code)
    if not box then
        return false
    end
    _humanTypeToken = _humanTypeToken + 1
    local myToken = _humanTypeToken
    if _inputMethod ~= "insert" then
        task.wait(0.001 + math.random() * 0.002)
    end
    if myToken ~= _humanTypeToken then
        return false
    end
    if _inputMethod == "turbo" or _inputMethod == "ghost" then
        pcall(function() box.Text = code end)
        task.wait(0.001 + math.random() * 0.002)
        return myToken == _humanTypeToken
    end
    local current = ""
    pcall(function() current = box.Text or "" end)
    local prefix = 0
    local maxCommon = math.min(#current, #code)
    while prefix < maxCommon and string.sub(current, prefix + 1, prefix + 1) == string.sub(code, prefix + 1, prefix + 1) do
        prefix = prefix + 1
    end
    local typed = string.sub(code, 1, prefix)
    if prefix < #current then
        pcall(function() box.Text = typed end)
        if _inputMethod ~= "insert" then
            task.wait(0.001 + math.random() * 0.002)
        end
        if myToken ~= _humanTypeToken then
            return false
        end
    end
    local chunkSize = 3
    local typeUntil = #code
    if _inputMethod == "insert" then
        local firstSpace = string.find(code, " ", 1, true)
        if firstSpace then
            typeUntil = firstSpace - 1
        end
    elseif _inputMethod == "perchar" or _inputMethod == "focused" then
        chunkSize = 1
    end
    if _inputMethod == "focused" then
        pcall(function() box:CaptureFocus() end)
        task.wait(0.05 + math.random() * 0.1)
        if myToken ~= _humanTypeToken then
            return false
        end
    end
    local i = prefix + 1
    while i <= typeUntil do
        typed = string.sub(code, 1, math.min(i + chunkSize - 1, typeUntil))
        pcall(function() box.Text = typed end)
        if _inputMethod == "focused" then
            task.wait(0.025 + math.random() * 0.035)
        elseif _inputMethod ~= "insert" then
            task.wait(0.001 + math.random() * 0.002)
        end
        if myToken ~= _humanTypeToken then
            return false
        end
        i = i + chunkSize
    end
    if _inputMethod == "insert" and typeUntil < #code then
        if myToken ~= _humanTypeToken then
            return false
        end
        typed = code
        pcall(function() box.Text = typed end)
    end
    if _inputMethod ~= "insert" then
        task.wait(0.002 + math.random() * 0.004)
    end
    return myToken == _humanTypeToken
end

local _redeemRemote = nil
local function _tryRemoteRedeem(code)
    if not _redeemRemote then
        local rs = ReplicatedStorage
        if not rs then
            local okRs, gotRs = pcall(function() return game:GetService("ReplicatedStorage") end)
            if okRs then
                rs = gotRs
            end
        end
        if rs then
            local packages = rs:FindFirstChild("Packages")
            local net = packages and packages:FindFirstChild("Net")
            _redeemRemote = (net and net:FindFirstChild("RF_RedeemCode")) or (packages and packages:FindFirstChild("RF_RedeemCode", true)) or rs:FindFirstChild("RF_RedeemCode", true)
        end
    end
    if not _redeemRemote then
        return false, "RF_RedeemCode not found"
    end
    local okCall, res = pcall(function() return _redeemRemote:InvokeServer(code) end)
    if not okCall then
        _redeemRemote = nil
        return false, tostring(res)
    end
    if res == false then
        return false, "remote returned false"
    end
    return true, res
end

function typeAndSubmitCode(code)
    local pg = playerGui or player:FindFirstChildOfClass("PlayerGui")
    if not pg then return false, "no PlayerGui" end

    -- Strategy 1: Known UI path
    local codesGui = pg:FindFirstChild("Codes")
    if codesGui then
        if codesGui:IsA("ScreenGui") then codesGui.Enabled = true end
        local codesFrame = codesGui:FindFirstChild("Codes") or codesGui
        if codesFrame then
            if codesFrame:IsA("GuiObject") then codesFrame.Visible = true end
            local cur = codesFrame
            while cur and cur ~= codesGui do
                if cur:IsA("GuiObject") then cur.Visible = true end
                cur = cur.Parent
            end

            local box = nil
            for _, d in ipairs(codesFrame:GetDescendants()) do
                if d:IsA("TextBox") and not isOurGui(d) then
                    box = d
                    break
                end
            end

            local submitBtn = nil
            for _, d in ipairs(codesFrame:GetDescendants()) do
                if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                    local n = d.Name:lower()
                    local txt = ""
                    pcall(function() txt = d.Text:lower() end)
                    if n:find("submit") or txt:find("submit") or n:find("redeem") or txt:find("redeem") or n:find("claim") or txt:find("confirm") or n:find("enter") then
                        submitBtn = d
                        break
                    end
                end
            end
            if not submitBtn then
                for _, d in ipairs(codesFrame:GetDescendants()) do
                    if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                        local n = d.Name:lower()
                        if not n:find("close") and not n:find("x") and not n:find("toggle") then
                            submitBtn = d
                            break
                        end
                    end
                end
            end

            if box then
                humanTypeIntoBox(box, code)
                fireBoxFocusLost(box)
                if submitBtn then clickButton(submitBtn) end
                return true, "submitted via PlayerGui.Codes"
            end
        end
    end

    -- Strategy 2: Dynamic Search
    local btns = findCodeButtons(pg)
    for _, btn in ipairs(btns) do
        clickButton(btn)
        task.wait(SUBMIT_DELAY)
    end

    task.wait(0.05)

    local box = nil
    local deadline = tick() + 2
    while tick() < deadline do
        local allBoxes = findAllTextBoxes(pg)
        for _, d in ipairs(allBoxes) do
            if isVisibleChain(d) then
                local n  = d.Name:lower()
                local pn = (d.Parent and d.Parent.Name or ""):lower()
                if n:find("code") or pn:find("code") or n:find("redeem") or pn:find("redeem") or n:find("input") or pn:find("textbox") or n:find("enter") then
                    box = d
                    break
                end
            end
        end
        if not box then
            for _, d in ipairs(allBoxes) do
                if isVisibleChain(d) then box = d; break end
            end
        end
        if box then break end
        task.wait(0.03)
    end

    if not box then return false, "no codebox visible" end

    humanTypeIntoBox(box, code)

    local redeemBtn = nil
    local searchNames = {"submit","redeem","claim","confirm","enter","send","apply","ok","use","go","check"}
    local p = box.Parent
    for _ = 1, 8 do
        if not p then break end
        for _, d in ipairs(p:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) and d ~= box then
                local n = d.Name:lower()
                local txt = ""
                pcall(function() txt = d.Text:lower() end)
                for _, sn in ipairs(searchNames) do
                    if n:find(sn) or txt:find(sn) then
                        if isVisibleChain(d) then
                            redeemBtn = d
                            break
                        end
                    end
                end
                if redeemBtn then break end
            end
        end
        if redeemBtn then break end
        p = p.Parent
    end

    if redeemBtn then clickButton(redeemBtn) end
    fireBoxFocusLost(box)

    return true, "submitted via dynamic search"
end

local function hisannoCodeBox()
    local pg = playerGui
    local allBoxes = findAllTextBoxes(pg)
    for _, box in ipairs(allBoxes) do
        if isVisibleChain(box) then return box end
    end
    return nil
end

-- STYLING & HELPER UTILITIES --
local COLORS = {
    Window = Color3.fromRGB(6, 6, 7),
    Row = Color3.fromRGB(15, 15, 17),
    Control = Color3.fromRGB(35, 35, 39),
    Log = Color3.fromRGB(10, 10, 12),
    Border = Color3.fromRGB(82, 82, 89),
    White = Color3.fromRGB(245, 245, 245),
    Text = Color3.fromRGB(190, 190, 196),
    Dim = Color3.fromRGB(120, 120, 130),
    Accent = Color3.fromRGB(245, 245, 245),
    Green = Color3.fromRGB(70, 210, 100),
    Red = Color3.fromRGB(255, 70, 70),
}

local function addCorner(parent, radius)
    local value = Instance.new("UICorner")
    value.CornerRadius = UDim.new(0, radius)
    value.Parent = parent
    return value
end

local function addStroke(parent, color, thickness, transparency)
    local value = Instance.new("UIStroke")
    value.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    value.Color = color
    value.Thickness = thickness or 1
    value.Transparency = transparency or 0
    value.Parent = parent
    return value
end

local function makeLabel(parent, name, text, size, position, textSize, color, font)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Size = size
    label.Position = position
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextSize = textSize
    label.TextColor3 = color
    label.Font = font or Enum.Font.GothamMedium
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.Parent = parent
    return label
end

-- CLEANUP OLD GUIS --
pcall(function()
    for _, name in ipairs({"HISANNOCodeSniperUI", "ACECodeSniperUI", "AutoTypeCodesUI", "HISANNOPaste", "ACEPaste"}) do
        local previous = game.CoreGui:FindFirstChild(name)
        if previous then previous:Destroy() end
    end
end)
for _, name in ipairs({"HISANNOCodeSniperUI", "ACECodeSniperUI", "AutoTypeCodesUI", "HISANNOPaste", "ACEPaste"}) do
    local previous = playerGui:FindFirstChild(name)
    if previous then previous:Destroy() end
end

-- MAIN GUI CREATION --
local GUI = Instance.new("ScreenGui")
GUI.Name = "HISANNOCodeSniperUI"
GUI.ResetOnSpawn = false
GUI.IgnoreGuiInset = true
GUI.DisplayOrder = 999
if not pcall(function() GUI.Parent = game.CoreGui end) then GUI.Parent = playerGui end

local Window = Instance.new("Frame")
Window.Name = "Window"
Window.Size = UDim2.fromOffset(310, 464)
Window.AnchorPoint = Vector2.new(1, 0)
Window.Position = UDim2.new(1, -8, 0, 8)
Window.BackgroundColor3 = COLORS.Window
Window.BorderSizePixel = 0
Window.ClipsDescendants = true
Window.Parent = GUI
addCorner(Window, 14)
addStroke(Window, COLORS.White, 1, 0.58)

local InterfaceScale = Instance.new("UIScale")
InterfaceScale.Name = "InterfaceScale"
InterfaceScale.Scale = 0.92
InterfaceScale.Parent = Window

local viewportConnection
local function updateInterfaceScale()
    local camera = workspace.CurrentCamera
    if not camera then InterfaceScale.Scale = 0.92; return end
    local viewport = camera.ViewportSize
    local fitScale = math.min((viewport.X - 16) / 310, (viewport.Y - 16) / 406)
    if UserInputService.TouchEnabled then
        local mobileTarget = 0.72
        InterfaceScale.Scale = math.max(0.45, math.min(mobileTarget, fitScale))
    else
        InterfaceScale.Scale = 0.92
    end
end

local function watchViewport()
    if viewportConnection then viewportConnection:Disconnect(); viewportConnection = nil end
    local camera = workspace.CurrentCamera
    if camera then viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateInterfaceScale) end
    updateInterfaceScale()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchViewport)
watchViewport()

local BackgroundImage = Instance.new("ImageLabel")
BackgroundImage.Name = "HISANNOBackground"
BackgroundImage.Size = UDim2.new(1, 0, 1, 0)
BackgroundImage.Position = UDim2.fromOffset(0, 0)
BackgroundImage.BackgroundTransparency = 1
BackgroundImage.Image = "rbxassetid://137692455767789"
BackgroundImage.ImageTransparency = 0
BackgroundImage.ScaleType = Enum.ScaleType.Stretch
BackgroundImage.ZIndex = 1
BackgroundImage.Parent = Window
addCorner(BackgroundImage, 14)

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 64)
Header.BackgroundTransparency = 1
Header.Active = true
Header.ZIndex = 3
Header.Parent = Window

local Console, ConsoleOutput, updateConsoleCanvas
local featureStates = {}
local CONSOLE_COLORS = {
    Dim = "rgb(124,127,135)",
    Amber = "rgb(214,158,92)",
    Green = "rgb(105,190,132)",
    Red = "rgb(218,105,105)",
    Cyan = "rgb(101,174,183)",
}

local _consoleFollow = true
local _consoleProgrammatic = false
local function scrollConsoleToBottom()
    task.defer(function()
        task.wait()
        if not Console then return end
        local function goBottom()
            if not _consoleFollow then return end
            if updateConsoleCanvas then updateConsoleCanvas() end
            _consoleProgrammatic = true
            local bottom = math.max(0, Console.AbsoluteCanvasSize.Y - Console.AbsoluteWindowSize.Y)
            Console.CanvasPosition = Vector2.new(0, bottom)
            task.defer(function()
                _consoleProgrammatic = false
            end)
        end
        goBottom()
        task.wait()
        goBottom()
    end)
end

local function appendConsoleStatus(name, activated)
    if not ConsoleOutput then return end
    local state = activated and "ON" or "OFF"
    local stateColor = activated and CONSOLE_COLORS.Green or CONSOLE_COLORS.Red
    local line = '<font color="' .. CONSOLE_COLORS.Dim .. '">[setting]</font> '
        .. '<font color="' .. CONSOLE_COLORS.Amber .. '">' .. name .. "</font> "
        .. '<font color="' .. CONSOLE_COLORS.Dim .. '">-&gt;</font> '
        .. '<font color="' .. stateColor .. '">' .. state .. "</font>"
    if ConsoleOutput.Text == "" then ConsoleOutput.Text = line
    else ConsoleOutput.Text = ConsoleOutput.Text .. "\n\n" .. line end
    scrollConsoleToBottom()
end

local BrandMark = Instance.new("Frame")
BrandMark.Name = "BrandMark"
BrandMark.Size = UDim2.fromOffset(30, 30)
BrandMark.Position = UDim2.fromOffset(17, 15)
BrandMark.BackgroundColor3 = COLORS.Window
BrandMark.BackgroundTransparency = 1
BrandMark.BorderSizePixel = 0
BrandMark.ClipsDescendants = true
BrandMark.Parent = Header
addCorner(BrandMark, 15)

local BrandImage = Instance.new("TextLabel")
BrandImage.Name = "Logo"
BrandImage.Size = UDim2.fromScale(1, 1)
BrandImage.BackgroundTransparency = 1
BrandImage.Text = "H"
BrandImage.Font = Enum.Font.GothamBlack
BrandImage.TextSize = 20
BrandImage.TextColor3 = COLORS.Accent
BrandImage.Parent = BrandMark
addCorner(BrandImage, 15)

makeLabel(Header, "Title", "HISANNO CODE SNIPER", UDim2.fromOffset(220, 25), UDim2.fromOffset(56, 17), 15, COLORS.White, Enum.Font.GothamBold)

-- TOP RIGHT TOGGLE BUTTON (UPDATED FOR MOBILE & PC) --
local AutoWriteButton = Instance.new("TextButton")
AutoWriteButton.Name = "AutoWrite"
AutoWriteButton.Size = UDim2.fromOffset(47, 24)
AutoWriteButton.Position = UDim2.new(1, -64, 0, 18)
AutoWriteButton.BackgroundColor3 = COLORS.Accent
AutoWriteButton.BorderSizePixel = 0
AutoWriteButton.AutoButtonColor = false
AutoWriteButton.Active = true
AutoWriteButton.Text = ""
AutoWriteButton.ZIndex = 5
AutoWriteButton.Parent = Header
addCorner(AutoWriteButton, 12)

local AutoWriteStroke = addStroke(AutoWriteButton, COLORS.White, 1, 0.62)
local AutoWriteKnob = Instance.new("Frame")
AutoWriteKnob.Name = "Knob"
AutoWriteKnob.Size = UDim2.fromOffset(20, 20)
AutoWriteKnob.Position = UDim2.new(1, -22, 0.5, -10)
AutoWriteKnob.BackgroundColor3 = COLORS.Window
AutoWriteKnob.BorderSizePixel = 0
AutoWriteKnob.ZIndex = 6
AutoWriteKnob.Parent = AutoWriteButton
addCorner(AutoWriteKnob, 10)

local autoWriteEnabled = _enabled
_enabled = autoWriteEnabled
AutoWriteButton.BackgroundColor3 = autoWriteEnabled and COLORS.Accent or COLORS.Control
AutoWriteStroke.Transparency = autoWriteEnabled and 0.62 or 0.88
AutoWriteKnob.BackgroundColor3 = autoWriteEnabled and COLORS.Window or COLORS.White
AutoWriteKnob.Position = autoWriteEnabled and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)

local lastToggleTime = 0
local function toggleAutoWrite()
    if tick() - lastToggleTime < 0.35 then return end
    lastToggleTime = tick()

    autoWriteEnabled = not autoWriteEnabled
    _enabled = autoWriteEnabled
    if not autoWriteEnabled and clearHisannoCapture then clearHisannoCapture() end
    if autoWriteEnabled then _autoAccept = true; savedConfig.autoSubmit = true end
    savedConfig.codeSniper = autoWriteEnabled
    saveConfig()
    if setCodes then setCodes(autoWriteEnabled) end
    _lastStatusMsg = nil
    AutoWriteButton.BackgroundColor3 = autoWriteEnabled and COLORS.Accent or COLORS.Control
    AutoWriteStroke.Transparency = autoWriteEnabled and 0.62 or 0.88
    AutoWriteKnob.BackgroundColor3 = autoWriteEnabled and COLORS.Window or COLORS.White
    AutoWriteKnob.Position = autoWriteEnabled and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)
    
    if ConsoleOutput then
        if autoWriteEnabled then
            ConsoleOutput.Text = '<font color="' .. CONSOLE_COLORS.Amber .. '">&gt;</font> <font color="' .. CONSOLE_COLORS.Dim .. '">scanning for codes...</font>'
            for _, featureName in ipairs({"Auto submit", "Riddle solver", "Retype invalid", "ULTRA MODE"}) do
                if featureStates[featureName] then appendConsoleStatus(featureName, true) end
            end
        else
            ConsoleOutput.Text = '<font color="' .. CONSOLE_COLORS.Dim .. '">status:</font> <font color="' .. CONSOLE_COLORS.Red .. '">OFF</font>\n<font color="' .. CONSOLE_COLORS.Dim .. '">code sniper paused</font>'
        end
        scrollConsoleToBottom()
    end
end

-- MULTI-EVENT BINDING FOR MOBILE TOUCH STABILITY --
AutoWriteButton.Activated:Connect(toggleAutoWrite)

local HeaderAccent = Instance.new("Frame")
HeaderAccent.Name = "TitleDivider"
HeaderAccent.Size = UDim2.new(1, -34, 0, 1)
HeaderAccent.Position = UDim2.fromOffset(17, 54)
HeaderAccent.BackgroundColor3 = COLORS.White
HeaderAccent.BackgroundTransparency = 0.72
HeaderAccent.BorderSizePixel = 0
HeaderAccent.Parent = Header

local Settings = Instance.new("Frame")
Settings.Name = "Settings"
Settings.Size = UDim2.new(1, 0, 0, 236)
Settings.Position = UDim2.fromOffset(0, 65)
Settings.BackgroundTransparency = 1
Settings.ZIndex = 3
Settings.Parent = Window

local function makeCard(name, position, size)
    local card = Instance.new("Frame")
    card.Name = name
    card.Position = position
    card.Size = size
    card.BackgroundColor3 = COLORS.Row
    card.BackgroundTransparency = 0.68
    card.BorderSizePixel = 0
    card.Parent = Settings
    addCorner(card, 9)
    addStroke(card, COLORS.White, 1, 0.76)
    return card
end

local function makeStateButton(parent, enabled, consoleName, onToggle)
    parent.Active = true
    featureStates[consoleName] = enabled
    local button = Instance.new("TextButton")
    button.Name = "State"
    button.Size = UDim2.fromOffset(42, 20)
    button.Position = UDim2.new(1, -50, 0.5, -10)
    button.BackgroundColor3 = enabled and COLORS.Accent or COLORS.Control
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Active = true
    button.Text = enabled and "ON" or "OFF"
    button.TextSize = 8
    button.TextColor3 = enabled and COLORS.Window or COLORS.Dim
    button.Font = Enum.Font.GothamBold
    button.ZIndex = 5
    button.Parent = parent
    addCorner(button, 6)
    local outline = addStroke(button, COLORS.White, 1, enabled and 0.62 or 0.88)
    local state = enabled
    local lastSubToggle = 0
    
    local function toggleState()
        if tick() - lastSubToggle < 0.35 then return end
        lastSubToggle = tick()
        state = not state
        featureStates[consoleName] = state
        button.Text = state and "ON" or "OFF"
        button.BackgroundColor3 = state and COLORS.Accent or COLORS.Control
        button.TextColor3 = state and COLORS.Window or COLORS.Dim
        outline.Transparency = state and 0.62 or 0.88
        if autoWriteEnabled then appendConsoleStatus(consoleName, state) end
        if onToggle then onToggle(state) end
    end
    
    button.Activated:Connect(toggleState)
    return button
end

local AutoCard = makeCard("AutoSubmit", UDim2.fromOffset(17, 0), UDim2.fromOffset(135, 50))
makeLabel(AutoCard, "Title", "Auto submit", UDim2.new(1, -58, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
makeStateButton(AutoCard, _autoAccept, "Auto submit", function(state)
    _autoAccept = state
    savedConfig.autoSubmit = state
    saveConfig()
end)

local AICard = makeCard("AIRiddles", UDim2.fromOffset(158, 0), UDim2.fromOffset(135, 50))
makeLabel(AICard, "Title", "Riddle solver", UDim2.new(1, -58, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
makeStateButton(AICard, _riddleSolver, "Riddle solver", function(state)
    _riddleSolver = state
    savedConfig.riddleSolver = state
    saveConfig()
end)

local DelayCard = makeCard("SubmitAfter", UDim2.fromOffset(17, 57), UDim2.fromOffset(276, 43))
makeLabel(DelayCard, "Title", "Submit after msgs", UDim2.fromOffset(145, 43), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
local CounterShell = Instance.new("Frame")
CounterShell.Name = "Counter"
CounterShell.Size = UDim2.fromOffset(96, 31)
CounterShell.Position = UDim2.new(1, -105, 0.5, -15)
CounterShell.BackgroundColor3 = COLORS.Window
CounterShell.BackgroundTransparency = 0.05
CounterShell.BorderSizePixel = 0
CounterShell.Parent = DelayCard
addCorner(CounterShell, 7)
addStroke(CounterShell, COLORS.White, 1, 0.86)

local Minus = Instance.new("TextButton")
Minus.Name = "Minus"
Minus.Size = UDim2.fromOffset(25, 25)
Minus.Position = UDim2.fromOffset(3, 3)
Minus.BackgroundColor3 = COLORS.Control
Minus.BorderSizePixel = 0
Minus.AutoButtonColor = false
Minus.Active = true
Minus.Text = "-"
Minus.TextSize = 16
Minus.TextColor3 = COLORS.Text
Minus.Font = Enum.Font.GothamBold
Minus.Parent = CounterShell
addCorner(Minus, 5)

local Count = makeLabel(CounterShell, "Count", tostring(_submitAfter), UDim2.fromOffset(28, 25), UDim2.fromOffset(34, 3), 17, COLORS.White, Enum.Font.GothamBold)
Count.TextXAlignment = Enum.TextXAlignment.Center

local Plus = Instance.new("TextButton")
Plus.Name = "Plus"
Plus.Size = UDim2.fromOffset(25, 25)
Plus.Position = UDim2.fromOffset(68, 3)
Plus.BackgroundColor3 = COLORS.Control
Plus.BorderSizePixel = 0
Plus.AutoButtonColor = false
Plus.Active = true
Plus.Text = "+"
Plus.TextSize = 16
Plus.TextColor3 = COLORS.Text
Plus.Font = Enum.Font.GothamBold
Plus.Parent = CounterShell
addCorner(Plus, 5)

local function decr()
    _submitAfter = math.max(1, _submitAfter - 1)
    Count.Text = tostring(_submitAfter)
    savedConfig.submitAfter = _submitAfter
    if seenCodes then
        seenCodes.wordLimit = _submitAfter
        seenCodes.pending = {}
        seenCodes.awaiting = false
        seenCodes.awaitingAnswer = false
    end
    clearHisannoCapture()
    saveConfig()
end
local function incr()
    _submitAfter += 1
    Count.Text = tostring(_submitAfter)
    savedConfig.submitAfter = _submitAfter
    if seenCodes then
        seenCodes.wordLimit = _submitAfter
        seenCodes.pending = {}
        seenCodes.awaiting = false
        seenCodes.awaitingAnswer = false
    end
    clearHisannoCapture()
    saveConfig()
end

Minus.Activated:Connect(decr)
Plus.Activated:Connect(incr)

local RetypeCard = makeCard("RetypeInvalid", UDim2.fromOffset(17, 103), UDim2.fromOffset(276, 38))
makeLabel(RetypeCard, "Title", "Retype invalid", UDim2.new(1, -65, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
local RetypeState = makeStateButton(RetypeCard, _retypeInvalid, "Retype invalid", function(state)
    _retypeInvalid = state
    savedConfig.retypeInvalid = state
    saveConfig()
end)
RetypeState.Position = UDim2.new(1, -50, 0.5, -10)

local InsertCard = makeCard("InputMethod", UDim2.fromOffset(17, 191), UDim2.fromOffset(276, 38))
makeLabel(InsertCard, "Title", "Input method", UDim2.new(1, -160, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
local MethodButton = Instance.new("TextButton")
MethodButton.Name = "Method"
MethodButton.Size = UDim2.fromOffset(132, 24)
MethodButton.Position = UDim2.new(1, -144, 0.5, -12)
MethodButton.BackgroundColor3 = COLORS.Control
MethodButton.BorderSizePixel = 0
MethodButton.AutoButtonColor = false
MethodButton.Active = true
MethodButton.Text = _inputMethodNames[_inputMethod] or "Insert rest"
MethodButton.TextSize = 11
MethodButton.TextColor3 = COLORS.White
MethodButton.Font = Enum.Font.GothamBold
MethodButton.ZIndex = 5
MethodButton.Parent = InsertCard
addCorner(MethodButton, 6)
addStroke(MethodButton, COLORS.White, 1, 0.88)
MethodButton.Activated:Connect(function()
    local idx = table.find(_inputMethods, _inputMethod) or 1
    _inputMethod = _inputMethods[idx % #_inputMethods + 1]
    MethodButton.Text = _inputMethodNames[_inputMethod]
    savedConfig.inputMethod = _inputMethod
    savedConfig.insertMode = _inputMethod == "insert"
    saveConfig()
end)

local TestCard = makeCard("SelfTest", UDim2.fromOffset(17, 147), UDim2.fromOffset(276, 38))
makeLabel(TestCard, "Title", "Self-test (fake announcements)", UDim2.new(0, 190, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
local TestButton = Instance.new("TextButton")
TestButton.Name = "Test"
TestButton.Size = UDim2.fromOffset(62, 26)
TestButton.Position = UDim2.new(1, -70, 0.5, -13)
TestButton.BackgroundColor3 = COLORS.Control
TestButton.BorderSizePixel = 0
TestButton.AutoButtonColor = false
TestButton.Active = true
TestButton.Text = "TEST"
TestButton.TextSize = 11
TestButton.TextColor3 = COLORS.Text
TestButton.Font = Enum.Font.GothamBold
TestButton.ZIndex = 5
TestButton.Parent = TestCard
addCorner(TestButton, 6)
addStroke(TestButton, COLORS.White, 1, 0.88)
local lastTestTime = 0
local function onTestButton()
    if tick() - lastTestTime < 0.5 then return end
    lastTestTime = tick()
    if runSelfTest then runSelfTest() end
end
TestButton.Activated:Connect(onTestButton)

Console = Instance.new("ScrollingFrame")
Console.Name = "Console"
Console.Size = UDim2.new(1, -34, 0, 127)
Console.Position = UDim2.fromOffset(17, 312)
Console.BackgroundColor3 = COLORS.Log
Console.BorderSizePixel = 0
Console.ClipsDescendants = true
Console.Active = true
Console.ScrollingEnabled = true
Console.ScrollingDirection = Enum.ScrollingDirection.Y
Console.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
Console.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
Console.CanvasSize = UDim2.new(0, 0, 0, 0)
Console.AutomaticCanvasSize = Enum.AutomaticSize.None
Console.ScrollBarThickness = 4
Console.ScrollBarImageColor3 = COLORS.Dim
Console.ZIndex = 3
Console.Parent = Window
addCorner(Console, 9)
addStroke(Console, COLORS.White, 1, 0.88)

ConsoleOutput = Instance.new("TextLabel")
ConsoleOutput.Name = "ConsoleOutput"
ConsoleOutput.Size = UDim2.new(1, -18, 0, 115)
ConsoleOutput.AutomaticSize = Enum.AutomaticSize.Y
ConsoleOutput.Position = UDim2.fromOffset(9, 6)
ConsoleOutput.BackgroundTransparency = 1
ConsoleOutput.RichText = true
if autoWriteEnabled then
    ConsoleOutput.Text = '<font color="' .. CONSOLE_COLORS.Amber .. '">&gt;</font> <font color="' .. CONSOLE_COLORS.Dim .. '">scanning for codes...</font>'
else
    ConsoleOutput.Text = '<font color="' .. CONSOLE_COLORS.Dim .. '">status:</font> <font color="' .. CONSOLE_COLORS.Red .. '">OFF</font>\n<font color="' .. CONSOLE_COLORS.Dim .. '">code sniper paused</font>'
end
ConsoleOutput.TextSize = 14
ConsoleOutput.Font = Enum.Font.Code
ConsoleOutput.TextColor3 = COLORS.Dim
ConsoleOutput.TextXAlignment = Enum.TextXAlignment.Left
ConsoleOutput.TextYAlignment = Enum.TextYAlignment.Top
ConsoleOutput.TextWrapped = true
ConsoleOutput.ZIndex = 4
ConsoleOutput.Parent = Console

local CONSOLE_BOTTOM_PADDING = 30
updateConsoleCanvas = function()
    if not Console or not ConsoleOutput then return end
    local contentHeight = ConsoleOutput.Position.Y.Offset + ConsoleOutput.AbsoluteSize.Y + CONSOLE_BOTTOM_PADDING
    Console.CanvasSize = UDim2.new(0, 0, 0, contentHeight)
end
ConsoleOutput:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateConsoleCanvas)
task.defer(updateConsoleCanvas)
Console:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
    if _consoleProgrammatic then
        _consoleProgrammatic = false
        return
    end
    local gap = Console.AbsoluteCanvasSize.Y - (Console.CanvasPosition.Y + Console.AbsoluteWindowSize.Y)
    _consoleFollow = gap <= 8
end)

local BrandFooter = makeLabel(Window, "BrandFooter", "HISANNO", UDim2.fromOffset(140, 14), UDim2.new(0.5, -70, 0, 298), 10, COLORS.White, Enum.Font.GothamBold)
BrandFooter.TextXAlignment = Enum.TextXAlignment.Center
BrandFooter.BackgroundColor3 = COLORS.Window
BrandFooter.BackgroundTransparency = 1
BrandFooter.TextStrokeColor3 = COLORS.Window
BrandFooter.TextStrokeTransparency = 0.45
BrandFooter.ZIndex = 3

local UltraButton = Instance.new("TextButton")
UltraButton.Name = "UltraMode"
UltraButton.Size = UDim2.fromOffset(68, 18)
UltraButton.Position = UDim2.new(1, -78, 1, -23)
UltraButton.BackgroundColor3 = COLORS.Control
UltraButton.BorderSizePixel = 0
UltraButton.AutoButtonColor = false
UltraButton.Active = true
UltraButton.Text = "ULTRA"
UltraButton.TextSize = 9
UltraButton.TextColor3 = COLORS.White
UltraButton.Font = Enum.Font.GothamBold
UltraButton.ZIndex = 5
UltraButton.Parent = Window
addCorner(UltraButton, 6)
local UltraOutline = addStroke(UltraButton, COLORS.White, 1, 0.88)
featureStates["ULTRA MODE"] = savedConfig.ultraMode == true
local function refreshUltraButton()
    UltraButton.BackgroundColor3 = _ultraOn and COLORS.Accent or COLORS.Control
    UltraButton.TextColor3 = _ultraOn and COLORS.Window or COLORS.White
    UltraOutline.Transparency = _ultraOn and 0.62 or 0.88
end
refreshUltraButton()
local _lastUltraToggle = 0
UltraButton.Activated:Connect(function()
    if tick() - _lastUltraToggle < 0.35 then return end
    _lastUltraToggle = tick()
    local nowOn = not _ultraOn
    local removed = _setUltraMode(nowOn)
    savedConfig.ultraMode = nowOn
    saveConfig()
    featureStates["ULTRA MODE"] = nowOn
    refreshUltraButton()
    if autoWriteEnabled then
        if nowOn then
            appendConsoleStatus("ULTRA MODE -" .. tostring(removed or 0) .. " decor removed", true)
        else
            appendConsoleStatus("ULTRA MODE", false)
        end
    end
end)
if savedConfig.ultraMode then
    _ultraOn = true
    refreshUltraButton()
    task.defer(function()
        local removed = _setUltraMode(true)
        featureStates["ULTRA MODE"] = true
        if autoWriteEnabled then
            appendConsoleStatus("ULTRA MODE (auto) -" .. tostring(removed or 0) .. " decor removed", true)
        end
    end)
end


-- WINDOW DRAGGING SYSTEM WITH TOUCH INTEGRATION --
do
    local dragging = false
    local activeDragInput
    local dragStart
    local startPosition
    local dragMoved = false
    local DRAG_THRESHOLD = UserInputService.TouchEnabled and 10 or 3

    local function isOverHeaderControl(position)
        local btnPos = AutoWriteButton.AbsolutePosition
        local btnSize = AutoWriteButton.AbsoluteSize
        return position.X >= (btnPos.X - 10)
            and position.X <= (btnPos.X + btnSize.X + 10)
            and position.Y >= (btnPos.Y - 10)
            and position.Y <= (btnPos.Y + btnSize.Y + 10)
    end

    local function stopDragging(input)
        if input ~= activeDragInput then return end
        dragging = false
        activeDragInput = nil
        dragStart = nil
        startPosition = nil
    end

    Header.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if dragging or isOverHeaderControl(input.Position) then return end

        dragging = true
        activeDragInput = input
        dragStart = Vector2.new(input.Position.X, input.Position.Y)
        startPosition = Window.Position
        dragMoved = false

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                stopDragging(input)
            end
        end)
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging or not activeDragInput then return end
        local isTrackedTouch = activeDragInput.UserInputType == Enum.UserInputType.Touch and input == activeDragInput
        local isTrackedMouse = activeDragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
        if not isTrackedTouch and not isTrackedMouse then return end

        local current = Vector2.new(input.Position.X, input.Position.Y)
        local delta = current - dragStart
        if not dragMoved then
            if delta.Magnitude < DRAG_THRESHOLD then return end
            dragMoved = true
        end

        Window.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end)
end

local function col3ToRich(col)
    if col == COLORS.Green then return CONSOLE_COLORS.Green end
    if col == COLORS.Red then return CONSOLE_COLORS.Red end
    if col == COLORS.Text then return CONSOLE_COLORS.Amber end
    if col == COLORS.White then return CONSOLE_COLORS.Cyan end
    if col == COLORS.Dim then return CONSOLE_COLORS.Dim end
    return string.format("rgb(%d,%d,%d)", math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5))
end

function setStatus(msg, col)
    if not ConsoleOutput or not _enabled then return end
    if msg == _lastStatusMsg then return end
    _lastStatusMsg = msg
    col = col or COLORS.Dim
    local line = '<font color="' .. col3ToRich(col) .. '">' .. tostring(msg) .. "</font>"
    if ConsoleOutput.Text == "" then ConsoleOutput.Text = line
    else ConsoleOutput.Text = ConsoleOutput.Text .. "\n\n" .. line end
    scrollConsoleToBottom()
end

function flashCode(code, col)
    if not code or code == "" or code == "—" then return end
    setStatus("[code] -> " .. tostring(code), col or COLORS.White)
end


-- HISANNO core logger: same menu console as setStatus, also usable while turning off.
local function logLine(msg, col)
    if not ConsoleOutput then return end
    col = col or COLORS.Dim
    local line = '<font color="' .. col3ToRich(col) .. '">' .. tostring(msg) .. "</font>"
    if ConsoleOutput.Text == "" then ConsoleOutput.Text = line
    else ConsoleOutput.Text = ConsoleOutput.Text .. "\n\n" .. line end
    local _ctext = ConsoleOutput.Text
    if #_ctext > 20000 then
        local _ccut = string.find(_ctext, "<font", #_ctext - 8000, true) or (#_ctext - 8000)
        ConsoleOutput.Text = string.sub(_ctext, _ccut)
    end
    scrollConsoleToBottom()
end
local function resetPasteCounter()
    if seenCodes then
        seenCodes.pending = {}
        seenCodes.awaiting = false
        seenCodes.awaitingAnswer = false
    end
end
clearHisannoCapture = function()
    if seenCodes then
        seenCodes.pending = {}
        seenCodes.awaiting = false
        seenCodes.awaitingAnswer = false
    end
end

local function clearBoxWatchers()
    if _boxTextConn then pcall(function() _boxTextConn:Disconnect() end) end
    if _boxAncestryConn then pcall(function() _boxAncestryConn:Disconnect() end) end
    for _, connection in ipairs(_boxVisibilityConns) do pcall(function() connection:Disconnect() end) end
    _boxTextConn = nil
    _boxAncestryConn = nil
    _boxVisibilityConns = {}
    _lastWatchedBox = nil
end

local function watchBoxForBlankReset(box)
    if not box or _lastWatchedBox == box then return end
    clearBoxWatchers()
    _lastWatchedBox = box
    if box.Text ~= "" then _lastNonBlankBoxText = box.Text end
    _boxTextConn = box:GetPropertyChangedSignal("Text"):Connect(function()
        if box.Text == "" then resetPasteCounter()
        else _lastNonBlankBoxText = box.Text end
    end)
    _boxAncestryConn = box.AncestryChanged:Connect(function(_, parent)
        if not parent then resetPasteCounter(); clearBoxWatchers() end
    end)
end

UserInputService.TextBoxFocused:Connect(function(box)
    if box:IsDescendantOf(GUI) then return end
    if box ~= hisannoCodeBox() then return end
    _focused = box
    _lastBox = box
    watchBoxForBlankReset(box)
    if _enabled then setStatus("Ready", COLORS.Green) end
end)

UserInputService.TextBoxFocusReleased:Connect(function(box)
    if box:IsDescendantOf(GUI) then return end
    local codeBox = hisannoCodeBox()
    if box ~= codeBox and box ~= _lastBox then return end
    if _retypeInvalid and rememberPendingSubmission and (box == codeBox or box == _lastBox) then
        local submittedText = box.Text ~= "" and box.Text or _lastNonBlankBoxText
        rememberPendingSubmission(box, submittedText, false)
    end
    if _focused == box then
        _focused = nil
        if _enabled then
            setStatus((_lastBox and _lastBox.Parent) and "Ready" or "Click code box first", (_lastBox and _lastBox.Parent) and COLORS.Green or COLORS.Dim)
        end
    end
end)

clearPendingSubmission = function()
    _pendingRejectedToken += 1
    _pendingRejectedText = nil
    _pendingRejectedBox = nil
    _pendingRejectedUntil = 0
end

rememberPendingSubmission = function(box, text, replaceExisting)
    if not _retypeInvalid or not text or text == "" then return end
    if not replaceExisting and _pendingRejectedText and os.clock() <= _pendingRejectedUntil then return end
    _pendingRejectedToken += 1
    local token = _pendingRejectedToken
    _pendingRejectedText = text
    _pendingRejectedBox = box
    _pendingRejectedUntil = os.clock() + 8
    task.delay(8, function()
        if token == _pendingRejectedToken then clearPendingSubmission() end
    end)
end

local function restoreRejectedText(box, previousText)
    if not _retypeInvalid or not previousText or previousText == "" then return false end
    RunService.Heartbeat:Wait()
    local repasteBox = hisannoCodeBox() or box
    if not repasteBox or not isVisibleChain(repasteBox) then return false end
    local restored = pcall(function() repasteBox.Text = previousText end)
    if restored then
        _lastBox = repasteBox
        watchBoxForBlankReset(repasteBox)
    end
    return restored
end

handleRedemptionFeedback = function(text, feedbackObject)
    if not _retypeInvalid or not _pendingRejectedText then return end
    if os.clock() > _pendingRejectedUntil then clearPendingSubmission(); return end
    if feedbackObject and feedbackObject:IsDescendantOf(GUI) then return end
    local lower = tostring(text or ""):lower()
    local rejected = lower:find("invalid code", 1, true)
        or lower:find("code is invalid", 1, true)
        or lower:find("expired", 1, true)
        or lower:find("already redeemed", 1, true)
        or lower:find("already used", 1, true)
        or lower:find("doesn't exist", 1, true)
        or lower:find("does not exist", 1, true)
        or lower:find("not found", 1, true)
        or lower:find("rejected", 1, true)
    if not rejected then return end
    local previousText = _pendingRejectedText
    local previousBox = _pendingRejectedBox
    local restored = restoreRejectedText(previousBox, previousText)
    clearPendingSubmission()
    if restored then
        setStatus("Invalid - repasted: " .. previousText, COLORS.Text)
        flashCode(previousText, COLORS.Red)
    end
end


-- The Ace paste-to-box helper was replaced by pushWords() in the HISANNO core below.

local function watchRedemptionFeedbackObject(obj)
    if not (obj:IsA("TextLabel") or obj:IsA("TextButton")) then return end
    handleRedemptionFeedback(obj.Text or "", obj)
    obj:GetPropertyChangedSignal("Text"):Connect(function()
        handleRedemptionFeedback(obj.Text or "", obj)
    end)
end

for _, obj in ipairs(playerGui:GetDescendants()) do watchRedemptionFeedbackObject(obj) end
playerGui.DescendantAdded:Connect(function(obj)
    task.wait(0.01)
    watchRedemptionFeedbackObject(obj)
end)
-- HISANNO CORE (function only; HUD + settings UI removed) --
do
-- HISANNO CORE ADAPTERS --
-- The reference core expects HISANNO runtime globals; wire them to this standalone script + menu.
local LocalPlayer = player
local absoluteSize = GUI
local CoreGui = game:GetService("CoreGui")
local HSN = {
    Players = Players,
    StarterGui = game:GetService("StarterGui"),
    ReplicatedStorage = ReplicatedStorage,
}
local hookFn = hookfunction
local connFn = getconnections
local fireFn = firesignal

-- Trigger matching, answer processing, redeem handler and event listeners
    local _wordLimit = savedConfig.submitAfter or 3
    _wordLimit = math.floor(_wordLimit)
    if _wordLimit < 1 then _wordLimit = 1 elseif _wordLimit > 10 then _wordLimit = 10 end
    seenCodes = {
        enabled = _enabled,
        spam = savedConfig.spamSubmit == true,
        fast = savedConfig.fastRedeem ~= false,
        wordLimit = _wordLimit,
        logAll = savedConfig.logAll ~= false,
        awaiting = false,
        awaitingAnswer = false,
        lastCode = "",
        sniperStatus = "READY",
        lastSteps = {},
        pending = {},
        seenCodes = {},
        seenMessages = {},
        triggers = {
            "code is",
            "code is:",
            "code is :",
            "code:",
            "code :",
            "code;",
            "code =",
            "code=",
            "the code is",
            "the code is:",
            "the code is :",
            "the code",
            "new code",
            "new code is",
            "next code is",
            "code drop",
            "code drop is",
            "code word",
            "code word is",
            "code-word",
            "use code",
            "use code:",
            "usecode:",
            "usecode :",
            "usecode =",
            "usecode -",
            "use code :",
            "use the code",
            "usee code",
            "usse code",
            "us code",
            "use-code",
            "usee the code",
            "the riddle",
            "the riddle is",
            "the riddle og is",
            "riddle og is",
            "riddle is",
            "riddle:",
            "riddle is:",
            "use riddle",
            "use the riddle",
            "last riddle",
            "last riddle is",
            "the last riddle of today is",
            "final riddle",
            "final riddle is",
            "anagram is",
            "math is",
            "the math is",
            "math:",
            "math is:",
            "math og is",
            "the math og is",
            "the last math is",
            "the las math og is",
            "solve this",
            "solve:",
            "answer is",
            "answer:",
            "answer :",
            "answer =",
            "the answer is",
            "word is",
            "word:",
            "the word is",
            "the password is",
            "pass:",
            "the secret is",
            "og code is",
            "the og code is",
            "final code is",
            "the final code is",
            "last code is",
            "the last code is",
            "last code",
            "og code",
            "final code",
            "the last code",
            "the riddle og is :",
            "riddle og is :",
            "the riddle is :",
            "the riddle is...",
            "the final riddle is :",
            "the final riddle is...",
            "riddle is...",
            "riddle is :",
            "riddle...",
            "riddle!",
            "use riddle...",
            "use riddle :",
            "the math is :",
            "math is :",
            "code is...",
            "code is ;",
            "the final code is :",
            "the og code is :",
            "the last code is :",
            "the last riddle of today is :",
            "the math og is :",
            "the last math og is :",
            "the last math is :",
            "new riddle is",
            "new riddle is :",
            "new riddle is:",
            "next riddle is",
            "next riddle is :",
            "next riddle is:",
            "the new code is",
            "the new code is:",
            "the new code is :",
            "todays riddle is :",
            "today riddle is :",
            "the riddle of today is :",
            "the final riddle of today is :",
            "password is",
            "password is :",
            "password is:",
            "the password is",
            "the password is :",
            "the password is:",
            "passcode is",
            "passcode is :",
            "pass code is:",
            "passcode:",
            "passcode is:",
            "pass code:",
            "answer:",
            "answer is:",
            "the answer is:",
            "code word is:",
            "codeword:",
            "the codeword is:",
            "keyword:",
            "keyword is:",
            "key code:",
            "promo code:",
            "promo code is:",
            "secret code:",
            "secret code is:",
            "bonus code:",
            "bonus code is:",
            "og code is:",
            "og code is :",
            "og code:",
            "og code :",
            "og code;",
            "og code =",
            "og code=",
            "og the code is",
            "og the code is:",
            "og the code is :",
            "og the code",
            "og new code",
            "og new code is",
            "og next code is",
            "og code drop",
            "og code drop is",
            "og code word",
            "og code word is",
            "og code-word",
            "og use code",
            "og use code:",
            "og usecode:",
            "og usecode :",
            "og usecode =",
            "og usecode -",
            "og use code :",
            "og use the code",
            "og usee code",
            "og usse code",
            "og us code",
            "og use-code",
            "og usee the code",
            "og the riddle",
            "og the riddle is",
            "og the riddle og is",
            "og riddle og is",
            "og riddle is",
            "og riddle:",
            "og riddle is:",
            "og use riddle",
            "og use the riddle",
            "og last riddle",
            "og last riddle is",
            "og the last riddle of today is",
            "og final riddle",
            "og final riddle is",
            "og anagram is",
            "og math is",
            "og the math is",
            "og math:",
            "og math is:",
            "og math og is",
            "og the math og is",
            "og the last math is",
            "og the las math og is",
            "og solve this",
            "og solve:",
            "og answer is",
            "og answer:",
            "og answer :",
            "og answer =",
            "og the answer is",
            "og word is",
            "og word:",
            "og the word is",
            "og the password is",
            "og pass:",
            "og the secret is",
            "og og code is",
            "og the og code is",
            "og final code is",
            "og the final code is",
            "og last code is",
            "og the last code is",
            "og last code",
            "og og code",
            "og final code",
            "og the last code",
            "og the riddle og is :",
            "og riddle og is :",
            "og the riddle is :",
            "og the riddle is...",
            "og the final riddle is :",
            "og the final riddle is...",
            "og riddle is...",
            "og riddle is :",
            "og riddle...",
            "og riddle!",
            "og use riddle...",
            "og use riddle :",
            "og the math is :",
            "og math is :",
            "og code is...",
            "og code is ;",
            "og the final code is :",
            "og the og code is :",
            "og the last code is :",
            "og the last riddle of today is :",
            "og the math og is :",
            "og the last math og is :",
            "og the last math is :",
            "og new riddle is",
            "og new riddle is :",
            "og new riddle is:",
            "og next riddle is",
            "og next riddle is :",
            "og next riddle is:",
            "og the new code is",
            "og the new code is:",
            "og the new code is :",
            "og todays riddle is :",
            "og today riddle is :",
            "og the riddle of today is :",
            "og the final riddle of today is :",
            "og password is",
            "og password is :",
            "og password is:",
            "og the password is :",
            "og the password is:",
            "og passcode is",
            "og passcode is :",
            "og pass code is:",
            "og passcode:",
            "og passcode is:",
            "og pass code:",
            "og answer is:",
            "og the answer is:",
            "og code word is:",
            "og codeword:",
            "og the codeword is:",
            "og keyword:",
            "og keyword is:",
            "og key code:",
            "og promo code:",
            "og promo code is:",
            "og secret code:",
            "og secret code is:",
            "og bonus code:",
            "og bonus code is:",
            "celestial code is",
            "omega code is",
            "celestial code is:",
            "omega code is:",
            "celestial code is :",
            "omega code is :",
            "celestial code:",
            "omega code:",
            "celestial code :",
            "omega code :",
            "celestial code;",
            "omega code;",
            "celestial code =",
            "omega code =",
            "celestial code=",
            "omega code=",
            "celestial the code is",
            "omega the code is",
            "celestial the code is:",
            "omega the code is:",
            "celestial the code is :",
            "omega the code is :",
            "celestial the code",
            "omega the code",
            "celestial new code",
            "omega new code",
            "celestial new code is",
            "omega new code is",
            "celestial next code is",
            "omega next code is",
            "celestial code drop",
            "omega code drop",
            "celestial code drop is",
            "omega code drop is",
            "celestial code word",
            "omega code word",
            "celestial code word is",
            "omega code word is",
            "celestial code-word",
            "omega code-word",
            "celestial use code",
            "omega use code",
            "celestial use code:",
            "omega use code:",
            "celestial usecode:",
            "omega usecode:",
            "celestial usecode :",
            "omega usecode :",
            "celestial usecode =",
            "omega usecode =",
            "celestial usecode -",
            "omega usecode -",
            "celestial use code :",
            "omega use code :",
            "celestial use the code",
            "omega use the code",
            "celestial usee code",
            "omega usee code",
            "celestial usse code",
            "omega usse code",
            "celestial us code",
            "omega us code",
            "celestial use-code",
            "omega use-code",
            "celestial usee the code",
            "omega usee the code",
            "celestial the riddle",
            "omega the riddle",
            "celestial the riddle is",
            "omega the riddle is",
            "celestial the riddle og is",
            "omega the riddle og is",
            "celestial riddle og is",
            "omega riddle og is",
            "celestial riddle is",
            "omega riddle is",
            "celestial riddle:",
            "omega riddle:",
            "celestial riddle is:",
            "omega riddle is:",
            "celestial use riddle",
            "omega use riddle",
            "celestial use the riddle",
            "omega use the riddle",
            "celestial last riddle",
            "omega last riddle",
            "celestial last riddle is",
            "omega last riddle is",
            "celestial the last riddle of today is",
            "omega the last riddle of today is",
            "celestial final riddle",
            "omega final riddle",
            "celestial final riddle is",
            "omega final riddle is",
            "celestial anagram is",
            "omega anagram is",
            "celestial math is",
            "omega math is",
            "celestial the math is",
            "omega the math is",
            "celestial math:",
            "omega math:",
            "celestial math is:",
            "omega math is:",
            "celestial math og is",
            "omega math og is",
            "celestial the math og is",
            "omega the math og is",
            "celestial the last math is",
            "omega the last math is",
            "celestial the las math og is",
            "omega the las math og is",
            "celestial solve this",
            "omega solve this",
            "celestial solve:",
            "omega solve:",
            "celestial answer is",
            "omega answer is",
            "celestial answer:",
            "omega answer:",
            "celestial answer :",
            "omega answer :",
            "celestial answer =",
            "omega answer =",
            "celestial the answer is",
            "omega the answer is",
            "celestial word is",
            "omega word is",
            "celestial word:",
            "omega word:",
            "celestial the word is",
            "omega the word is",
            "celestial the password is",
            "omega the password is",
            "celestial pass:",
            "omega pass:",
            "celestial the secret is",
            "omega the secret is",
            "celestial og code is",
            "omega og code is",
            "celestial the og code is",
            "omega the og code is",
            "celestial final code is",
            "omega final code is",
            "celestial the final code is",
            "omega the final code is",
            "celestial last code is",
            "omega last code is",
            "celestial the last code is",
            "omega the last code is",
            "celestial last code",
            "omega last code",
            "celestial og code",
            "omega og code",
            "celestial final code",
            "omega final code",
            "celestial the last code",
            "omega the last code",
            "celestial the riddle og is :",
            "omega the riddle og is :",
            "celestial riddle og is :",
            "omega riddle og is :",
            "celestial the riddle is :",
            "omega the riddle is :",
            "celestial the riddle is...",
            "omega the riddle is...",
            "celestial the final riddle is :",
            "omega the final riddle is :",
            "celestial the final riddle is...",
            "omega the final riddle is...",
            "celestial riddle is...",
            "omega riddle is...",
            "celestial riddle is :",
            "omega riddle is :",
            "celestial riddle...",
            "omega riddle...",
            "celestial riddle!",
            "omega riddle!",
            "celestial use riddle...",
            "omega use riddle...",
            "celestial use riddle :",
            "omega use riddle :",
            "celestial the math is :",
            "omega the math is :",
            "celestial math is :",
            "omega math is :",
            "celestial code is...",
            "omega code is...",
            "celestial code is ;",
            "omega code is ;",
            "celestial the final code is :",
            "omega the final code is :",
            "celestial the og code is :",
            "omega the og code is :",
            "celestial the last code is :",
            "omega the last code is :",
            "celestial the last riddle of today is :",
            "omega the last riddle of today is :",
            "celestial the math og is :",
            "omega the math og is :",
            "celestial the last math og is :",
            "omega the last math og is :",
            "celestial the last math is :",
            "omega the last math is :",
            "celestial new riddle is",
            "omega new riddle is",
            "celestial new riddle is :",
            "omega new riddle is :",
            "celestial new riddle is:",
            "omega new riddle is:",
            "celestial next riddle is",
            "omega next riddle is",
            "celestial next riddle is :",
            "omega next riddle is :",
            "celestial next riddle is:",
            "omega next riddle is:",
            "celestial the new code is",
            "omega the new code is",
            "celestial the new code is:",
            "omega the new code is:",
            "celestial the new code is :",
            "omega the new code is :",
            "celestial todays riddle is :",
            "omega todays riddle is :",
            "celestial today riddle is :",
            "omega today riddle is :",
            "celestial the riddle of today is :",
            "omega the riddle of today is :",
            "celestial the final riddle of today is :",
            "omega the final riddle of today is :",
            "celestial password is",
            "omega password is",
            "celestial password is :",
            "omega password is :",
            "celestial password is:",
            "omega password is:",
            "celestial the password is :",
            "omega the password is :",
            "celestial the password is:",
            "omega the password is:",
            "celestial passcode is",
            "omega passcode is",
            "celestial passcode is :",
            "omega passcode is :",
            "celestial pass code is:",
            "omega pass code is:",
            "celestial passcode:",
            "omega passcode:",
            "celestial passcode is:",
            "omega passcode is:",
            "celestial pass code:",
            "omega pass code:",
            "celestial answer is:",
            "omega answer is:",
            "celestial the answer is:",
            "omega the answer is:",
            "celestial code word is:",
            "omega code word is:",
            "celestial codeword:",
            "omega codeword:",
            "celestial the codeword is:",
            "omega the codeword is:",
            "celestial keyword:",
            "omega keyword:",
            "celestial keyword is:",
            "omega keyword is:",
            "celestial key code:",
            "omega key code:",
            "celestial promo code:",
            "omega promo code:",
            "celestial promo code is:",
            "omega promo code is:",
            "celestial secret code:",
            "omega secret code:",
            "celestial secret code is:",
            "omega secret code is:",
            "celestial bonus code:",
            "omega bonus code:",
            "celestial bonus code is:",
            "omega bonus code is:",
            "og use code is",
            "og usecode",
            "og secret code is",
            "og code to use",
            "og the code to use is",
            "the og code",
            "the og code is is",
            "the og use code",
            "the og use code is",
            "the og riddle is",
            "the og riddle is is",
            "the og math is",
            "the og math is is",
            "celestial code",
            "celestial use code is",
            "celestial usecode",
            "celestial secret code is",
            "celestial code to use",
            "celestial the code to use is",
            "the celestial code",
            "the celestial code is",
            "the celestial code is is",
            "the celestial use code",
            "the celestial use code is",
            "the celestial riddle is",
            "the celestial riddle is is",
            "the celestial math is",
            "the celestial math is is",
            "omega code",
            "omega use code is",
            "omega usecode",
            "omega secret code is",
            "omega code to use",
            "omega the code to use is",
            "the omega code",
            "the omega code is",
            "the omega code is is",
            "the omega use code",
            "the omega use code is",
            "the omega riddle is",
            "the omega riddle is is",
            "the omega math is",
            "the omega math is is",
            "og use code is:",
            "og use code is :",
            "og use code;",
            "og use code=",
            "og use code...",
            "og use code!",
            "og code use:",
            "og code use is:",
            "og code use is :",
            "og code use is",
            "og code use :",
            "og code use;",
            "og code use=",
            "og code use...",
            "og code use!",
            "og usecode is:",
            "og usecode is :",
            "og usecode is",
            "og usecode;",
            "og usecode=",
            "og usecode...",
            "og usecode!",
            "og first code:",
            "og first code is:",
            "og first code is :",
            "og first code is",
            "og first code :",
            "og first code;",
            "og first code=",
            "og first code...",
            "og first code!",
            "first og code:",
            "first og code is:",
            "first og code is :",
            "first og code is",
            "first og code :",
            "first og code;",
            "first og code=",
            "first og code...",
            "first og code!",
            "og first code use:",
            "og first code use is:",
            "og first code use is :",
            "og first code use is",
            "og first code use :",
            "og first code use;",
            "og first code use=",
            "og first code use...",
            "og first code use!",
            "first og code use:",
            "first og code use is:",
            "first og code use is :",
            "first og code use is",
            "first og code use :",
            "first og code use;",
            "first og code use=",
            "first og code use...",
            "first og code use!",
            "first og use code:",
            "first og use code is:",
            "first og use code is :",
            "first og use code is",
            "first og use code :",
            "first og use code;",
            "first og use code=",
            "first og use code...",
            "first og use code!",
            "og first use code:",
            "og first use code is:",
            "og first use code is :",
            "og first use code is",
            "og first use code :",
            "og first use code;",
            "og first use code=",
            "og first use code...",
            "og first use code!",
            "og last code:",
            "og last code is:",
            "og last code is :",
            "og last code :",
            "og last code;",
            "og last code=",
            "og last code...",
            "og last code!",
            "last og code:",
            "last og code is:",
            "last og code is :",
            "last og code is",
            "last og code :",
            "last og code;",
            "last og code=",
            "last og code...",
            "last og code!",
            "og last code use:",
            "og last code use is:",
            "og last code use is :",
            "og last code use is",
            "og last code use :",
            "og last code use;",
            "og last code use=",
            "og last code use...",
            "og last code use!",
            "last og code use:",
            "last og code use is:",
            "last og code use is :",
            "last og code use is",
            "last og code use :",
            "last og code use;",
            "last og code use=",
            "last og code use...",
            "last og code use!",
            "last og use code:",
            "last og use code is:",
            "last og use code is :",
            "last og use code is",
            "last og use code :",
            "last og use code;",
            "last og use code=",
            "last og use code...",
            "last og use code!",
            "og last use code:",
            "og last use code is:",
            "og last use code is :",
            "og last use code is",
            "og last use code :",
            "og last use code;",
            "og last use code=",
            "og last use code...",
            "og last use code!",
            "og final code:",
            "og final code is:",
            "og final code is :",
            "og final code :",
            "og final code;",
            "og final code=",
            "og final code...",
            "og final code!",
            "final og code:",
            "final og code is:",
            "final og code is :",
            "final og code is",
            "final og code :",
            "final og code;",
            "final og code=",
            "final og code...",
            "final og code!",
            "og final code use:",
            "og final code use is:",
            "og final code use is :",
            "og final code use is",
            "og final code use :",
            "og final code use;",
            "og final code use=",
            "og final code use...",
            "og final code use!",
            "final og code use:",
            "final og code use is:",
            "final og code use is :",
            "final og code use is",
            "final og code use :",
            "final og code use;",
            "final og code use=",
            "final og code use...",
            "final og code use!",
            "final og use code:",
            "final og use code is:",
            "final og use code is :",
            "final og use code is",
            "final og use code :",
            "final og use code;",
            "final og use code=",
            "final og use code...",
            "final og use code!",
            "og final use code:",
            "og final use code is:",
            "og final use code is :",
            "og final use code is",
            "og final use code :",
            "og final use code;",
            "og final use code=",
            "og final use code...",
            "og final use code!",
            "celestial use code is:",
            "celestial use code is :",
            "celestial use code;",
            "celestial use code=",
            "celestial use code...",
            "celestial use code!",
            "celestial code use:",
            "celestial code use is:",
            "celestial code use is :",
            "celestial code use is",
            "celestial code use :",
            "celestial code use;",
            "celestial code use=",
            "celestial code use...",
            "celestial code use!",
            "celestial usecode is:",
            "celestial usecode is :",
            "celestial usecode is",
            "celestial usecode;",
            "celestial usecode=",
            "celestial usecode...",
            "celestial usecode!",
            "celestial first code:",
            "celestial first code is:",
            "celestial first code is :",
            "celestial first code is",
            "celestial first code :",
            "celestial first code;",
            "celestial first code=",
            "celestial first code...",
            "celestial first code!",
            "first celestial code:",
            "first celestial code is:",
            "first celestial code is :",
            "first celestial code is",
            "first celestial code :",
            "first celestial code;",
            "first celestial code=",
            "first celestial code...",
            "first celestial code!",
            "celestial first code use:",
            "celestial first code use is:",
            "celestial first code use is :",
            "celestial first code use is",
            "celestial first code use :",
            "celestial first code use;",
            "celestial first code use=",
            "celestial first code use...",
            "celestial first code use!",
            "first celestial code use:",
            "first celestial code use is:",
            "first celestial code use is :",
            "first celestial code use is",
            "first celestial code use :",
            "first celestial code use;",
            "first celestial code use=",
            "first celestial code use...",
            "first celestial code use!",
            "first celestial use code:",
            "first celestial use code is:",
            "first celestial use code is :",
            "first celestial use code is",
            "first celestial use code :",
            "first celestial use code;",
            "first celestial use code=",
            "first celestial use code...",
            "first celestial use code!",
            "celestial first use code:",
            "celestial first use code is:",
            "celestial first use code is :",
            "celestial first use code is",
            "celestial first use code :",
            "celestial first use code;",
            "celestial first use code=",
            "celestial first use code...",
            "celestial first use code!",
            "celestial last code:",
            "celestial last code is:",
            "celestial last code is :",
            "celestial last code :",
            "celestial last code;",
            "celestial last code=",
            "celestial last code...",
            "celestial last code!",
            "last celestial code:",
            "last celestial code is:",
            "last celestial code is :",
            "last celestial code is",
            "last celestial code :",
            "last celestial code;",
            "last celestial code=",
            "last celestial code...",
            "last celestial code!",
            "celestial last code use:",
            "celestial last code use is:",
            "celestial last code use is :",
            "celestial last code use is",
            "celestial last code use :",
            "celestial last code use;",
            "celestial last code use=",
            "celestial last code use...",
            "celestial last code use!",
            "last celestial code use:",
            "last celestial code use is:",
            "last celestial code use is :",
            "last celestial code use is",
            "last celestial code use :",
            "last celestial code use;",
            "last celestial code use=",
            "last celestial code use...",
            "last celestial code use!",
            "last celestial use code:",
            "last celestial use code is:",
            "last celestial use code is :",
            "last celestial use code is",
            "last celestial use code :",
            "last celestial use code;",
            "last celestial use code=",
            "last celestial use code...",
            "last celestial use code!",
            "celestial last use code:",
            "celestial last use code is:",
            "celestial last use code is :",
            "celestial last use code is",
            "celestial last use code :",
            "celestial last use code;",
            "celestial last use code=",
            "celestial last use code...",
            "celestial last use code!",
            "celestial final code:",
            "celestial final code is:",
            "celestial final code is :",
            "celestial final code :",
            "celestial final code;",
            "celestial final code=",
            "celestial final code...",
            "celestial final code!",
            "final celestial code:",
            "final celestial code is:",
            "final celestial code is :",
            "final celestial code is",
            "final celestial code :",
            "final celestial code;",
            "final celestial code=",
            "final celestial code...",
            "final celestial code!",
            "celestial final code use:",
            "celestial final code use is:",
            "celestial final code use is :",
            "celestial final code use is",
            "celestial final code use :",
            "celestial final code use;",
            "celestial final code use=",
            "celestial final code use...",
            "celestial final code use!",
            "final celestial code use:",
            "final celestial code use is:",
            "final celestial code use is :",
            "final celestial code use is",
            "final celestial code use :",
            "final celestial code use;",
            "final celestial code use=",
            "final celestial code use...",
            "final celestial code use!",
            "final celestial use code:",
            "final celestial use code is:",
            "final celestial use code is :",
            "final celestial use code is",
            "final celestial use code :",
            "final celestial use code;",
            "final celestial use code=",
            "final celestial use code...",
            "final celestial use code!",
            "celestial final use code:",
            "celestial final use code is:",
            "celestial final use code is :",
            "celestial final use code is",
            "celestial final use code :",
            "celestial final use code;",
            "celestial final use code=",
            "celestial final use code...",
            "celestial final use code!",
            "omega use code is:",
            "omega use code is :",
            "omega use code;",
            "omega use code=",
            "omega use code...",
            "omega use code!",
            "omega code use:",
            "omega code use is:",
            "omega code use is :",
            "omega code use is",
            "omega code use :",
            "omega code use;",
            "omega code use=",
            "omega code use...",
            "omega code use!",
            "omega usecode is:",
            "omega usecode is :",
            "omega usecode is",
            "omega usecode;",
            "omega usecode=",
            "omega usecode...",
            "omega usecode!",
            "omega first code:",
            "omega first code is:",
            "omega first code is :",
            "omega first code is",
            "omega first code :",
            "omega first code;",
            "omega first code=",
            "omega first code...",
            "omega first code!",
            "first omega code:",
            "first omega code is:",
            "first omega code is :",
            "first omega code is",
            "first omega code :",
            "first omega code;",
            "first omega code=",
            "first omega code...",
            "first omega code!",
            "omega first code use:",
            "omega first code use is:",
            "omega first code use is :",
            "omega first code use is",
            "omega first code use :",
            "omega first code use;",
            "omega first code use=",
            "omega first code use...",
            "omega first code use!",
            "first omega code use:",
            "first omega code use is:",
            "first omega code use is :",
            "first omega code use is",
            "first omega code use :",
            "first omega code use;",
            "first omega code use=",
            "first omega code use...",
            "first omega code use!",
            "first omega use code:",
            "first omega use code is:",
            "first omega use code is :",
            "first omega use code is",
            "first omega use code :",
            "first omega use code;",
            "first omega use code=",
            "first omega use code...",
            "first omega use code!",
            "omega first use code:",
            "omega first use code is:",
            "omega first use code is :",
            "omega first use code is",
            "omega first use code :",
            "omega first use code;",
            "omega first use code=",
            "omega first use code...",
            "omega first use code!",
            "omega last code:",
            "omega last code is:",
            "omega last code is :",
            "omega last code :",
            "omega last code;",
            "omega last code=",
            "omega last code...",
            "omega last code!",
            "last omega code:",
            "last omega code is:",
            "last omega code is :",
            "last omega code is",
            "last omega code :",
            "last omega code;",
            "last omega code=",
            "last omega code...",
            "last omega code!",
            "omega last code use:",
            "omega last code use is:",
            "omega last code use is :",
            "omega last code use is",
            "omega last code use :",
            "omega last code use;",
            "omega last code use=",
            "omega last code use...",
            "omega last code use!",
            "last omega code use:",
            "last omega code use is:",
            "last omega code use is :",
            "last omega code use is",
            "last omega code use :",
            "last omega code use;",
            "last omega code use=",
            "last omega code use...",
            "last omega code use!",
            "last omega use code:",
            "last omega use code is:",
            "last omega use code is :",
            "last omega use code is",
            "last omega use code :",
            "last omega use code;",
            "last omega use code=",
            "last omega use code...",
            "last omega use code!",
            "omega last use code:",
            "omega last use code is:",
            "omega last use code is :",
            "omega last use code is",
            "omega last use code :",
            "omega last use code;",
            "omega last use code=",
            "omega last use code...",
            "omega last use code!",
            "omega final code:",
            "omega final code is:",
            "omega final code is :",
            "omega final code :",
            "omega final code;",
            "omega final code=",
            "omega final code...",
            "omega final code!",
            "final omega code:",
            "final omega code is:",
            "final omega code is :",
            "final omega code is",
            "final omega code :",
            "final omega code;",
            "final omega code=",
            "final omega code...",
            "final omega code!",
            "omega final code use:",
            "omega final code use is:",
            "omega final code use is :",
            "omega final code use is",
            "omega final code use :",
            "omega final code use;",
            "omega final code use=",
            "omega final code use...",
            "omega final code use!",
            "final omega code use:",
            "final omega code use is:",
            "final omega code use is :",
            "final omega code use is",
            "final omega code use :",
            "final omega code use;",
            "final omega code use=",
            "final omega code use...",
            "final omega code use!",
            "final omega use code:",
            "final omega use code is:",
            "final omega use code is :",
            "final omega use code is",
            "final omega use code :",
            "final omega use code;",
            "final omega use code=",
            "final omega use code...",
            "final omega use code!",
            "omega final use code:",
            "omega final use code is:",
            "omega final use code is :",
            "omega final use code is",
            "omega final use code :",
            "omega final use code;",
            "omega final use code=",
            "omega final use code...",
            "omega final use code!",
            "the og use code:",
            "the og use code is:",
            "the og use code is :",
            "the og use code :",
            "the og use code;",
            "the og use code=",
            "the og use code...",
            "the og use code!",
            "the og code use:",
            "the og code use is:",
            "the og code use is :",
            "the og code use is",
            "the og code use :",
            "the og code use;",
            "the og code use=",
            "the og code use...",
            "the og code use!",
            "the og usecode:",
            "the og usecode is:",
            "the og usecode is :",
            "the og usecode is",
            "the og usecode :",
            "the og usecode;",
            "the og usecode=",
            "the og usecode...",
            "the og usecode!",
            "the og first code:",
            "the og first code is:",
            "the og first code is :",
            "the og first code is",
            "the og first code :",
            "the og first code;",
            "the og first code=",
            "the og first code...",
            "the og first code!",
            "first the og code:",
            "first the og code is:",
            "first the og code is :",
            "first the og code is",
            "first the og code :",
            "first the og code;",
            "first the og code=",
            "first the og code...",
            "first the og code!",
            "the og first code use:",
            "the og first code use is:",
            "the og first code use is :",
            "the og first code use is",
            "the og first code use :",
            "the og first code use;",
            "the og first code use=",
            "the og first code use...",
            "the og first code use!",
            "first the og code use:",
            "first the og code use is:",
            "first the og code use is :",
            "first the og code use is",
            "first the og code use :",
            "first the og code use;",
            "first the og code use=",
            "first the og code use...",
            "first the og code use!",
            "first the og use code:",
            "first the og use code is:",
            "first the og use code is :",
            "first the og use code is",
            "first the og use code :",
            "first the og use code;",
            "first the og use code=",
            "first the og use code...",
            "first the og use code!",
            "the og first use code:",
            "the og first use code is:",
            "the og first use code is :",
            "the og first use code is",
            "the og first use code :",
            "the og first use code;",
            "the og first use code=",
            "the og first use code...",
            "the og first use code!",
            "the og last code:",
            "the og last code is:",
            "the og last code is :",
            "the og last code is",
            "the og last code :",
            "the og last code;",
            "the og last code=",
            "the og last code...",
            "the og last code!",
            "last the og code:",
            "last the og code is:",
            "last the og code is :",
            "last the og code is",
            "last the og code :",
            "last the og code;",
            "last the og code=",
            "last the og code...",
            "last the og code!",
            "the og last code use:",
            "the og last code use is:",
            "the og last code use is :",
            "the og last code use is",
            "the og last code use :",
            "the og last code use;",
            "the og last code use=",
            "the og last code use...",
            "the og last code use!",
            "last the og code use:",
            "last the og code use is:",
            "last the og code use is :",
            "last the og code use is",
            "last the og code use :",
            "last the og code use;",
            "last the og code use=",
            "last the og code use...",
            "last the og code use!",
            "last the og use code:",
            "last the og use code is:",
            "last the og use code is :",
            "last the og use code is",
            "last the og use code :",
            "last the og use code;",
            "last the og use code=",
            "last the og use code...",
            "last the og use code!",
            "the og last use code:",
            "the og last use code is:",
            "the og last use code is :",
            "the og last use code is",
            "the og last use code :",
            "the og last use code;",
            "the og last use code=",
            "the og last use code...",
            "the og last use code!",
            "the og final code:",
            "the og final code is:",
            "the og final code is :",
            "the og final code is",
            "the og final code :",
            "the og final code;",
            "the og final code=",
            "the og final code...",
            "the og final code!",
            "final the og code:",
            "final the og code is:",
            "final the og code is :",
            "final the og code is",
            "final the og code :",
            "final the og code;",
            "final the og code=",
            "final the og code...",
            "final the og code!",
            "the og final code use:",
            "the og final code use is:",
            "the og final code use is :",
            "the og final code use is",
            "the og final code use :",
            "the og final code use;",
            "the og final code use=",
            "the og final code use...",
            "the og final code use!",
            "final the og code use:",
            "final the og code use is:",
            "final the og code use is :",
            "final the og code use is",
            "final the og code use :",
            "final the og code use;",
            "final the og code use=",
            "final the og code use...",
            "final the og code use!",
            "final the og use code:",
            "final the og use code is:",
            "final the og use code is :",
            "final the og use code is",
            "final the og use code :",
            "final the og use code;",
            "final the og use code=",
            "final the og use code...",
            "final the og use code!",
            "the og final use code:",
            "the og final use code is:",
            "the og final use code is :",
            "the og final use code is",
            "the og final use code :",
            "the og final use code;",
            "the og final use code=",
            "the og final use code...",
            "the og final use code!",
            "the celestial use code:",
            "the celestial use code is:",
            "the celestial use code is :",
            "the celestial use code :",
            "the celestial use code;",
            "the celestial use code=",
            "the celestial use code...",
            "the celestial use code!",
            "the celestial code use:",
            "the celestial code use is:",
            "the celestial code use is :",
            "the celestial code use is",
            "the celestial code use :",
            "the celestial code use;",
            "the celestial code use=",
            "the celestial code use...",
            "the celestial code use!",
            "the celestial usecode:",
            "the celestial usecode is:",
            "the celestial usecode is :",
            "the celestial usecode is",
            "the celestial usecode :",
            "the celestial usecode;",
            "the celestial usecode=",
            "the celestial usecode...",
            "the celestial usecode!",
            "the celestial first code:",
            "the celestial first code is:",
            "the celestial first code is :",
            "the celestial first code is",
            "the celestial first code :",
            "the celestial first code;",
            "the celestial first code=",
            "the celestial first code...",
            "the celestial first code!",
            "first the celestial code:",
            "first the celestial code is:",
            "first the celestial code is :",
            "first the celestial code is",
            "first the celestial code :",
            "first the celestial code;",
            "first the celestial code=",
            "first the celestial code...",
            "first the celestial code!",
            "the celestial first code use:",
            "the celestial first code use is:",
            "the celestial first code use is :",
            "the celestial first code use is",
            "the celestial first code use :",
            "the celestial first code use;",
            "the celestial first code use=",
            "the celestial first code use...",
            "the celestial first code use!",
            "first the celestial code use:",
            "first the celestial code use is:",
            "first the celestial code use is :",
            "first the celestial code use is",
            "first the celestial code use :",
            "first the celestial code use;",
            "first the celestial code use=",
            "first the celestial code use...",
            "first the celestial code use!",
            "first the celestial use code:",
            "first the celestial use code is:",
            "first the celestial use code is :",
            "first the celestial use code is",
            "first the celestial use code :",
            "first the celestial use code;",
            "first the celestial use code=",
            "first the celestial use code...",
            "first the celestial use code!",
            "the celestial first use code:",
            "the celestial first use code is:",
            "the celestial first use code is :",
            "the celestial first use code is",
            "the celestial first use code :",
            "the celestial first use code;",
            "the celestial first use code=",
            "the celestial first use code...",
            "the celestial first use code!",
            "the celestial last code:",
            "the celestial last code is:",
            "the celestial last code is :",
            "the celestial last code is",
            "the celestial last code :",
            "the celestial last code;",
            "the celestial last code=",
            "the celestial last code...",
            "the celestial last code!",
            "last the celestial code:",
            "last the celestial code is:",
            "last the celestial code is :",
            "last the celestial code is",
            "last the celestial code :",
            "last the celestial code;",
            "last the celestial code=",
            "last the celestial code...",
            "last the celestial code!",
            "the celestial last code use:",
            "the celestial last code use is:",
            "the celestial last code use is :",
            "the celestial last code use is",
            "the celestial last code use :",
            "the celestial last code use;",
            "the celestial last code use=",
            "the celestial last code use...",
            "the celestial last code use!",
            "last the celestial code use:",
            "last the celestial code use is:",
            "last the celestial code use is :",
            "last the celestial code use is",
            "last the celestial code use :",
            "last the celestial code use;",
            "last the celestial code use=",
            "last the celestial code use...",
            "last the celestial code use!",
            "last the celestial use code:",
            "last the celestial use code is:",
            "last the celestial use code is :",
            "last the celestial use code is",
            "last the celestial use code :",
            "last the celestial use code;",
            "last the celestial use code=",
            "last the celestial use code...",
            "last the celestial use code!",
            "the celestial last use code:",
            "the celestial last use code is:",
            "the celestial last use code is :",
            "the celestial last use code is",
            "the celestial last use code :",
            "the celestial last use code;",
            "the celestial last use code=",
            "the celestial last use code...",
            "the celestial last use code!",
            "the celestial final code:",
            "the celestial final code is:",
            "the celestial final code is :",
            "the celestial final code is",
            "the celestial final code :",
            "the celestial final code;",
            "the celestial final code=",
            "the celestial final code...",
            "the celestial final code!",
            "final the celestial code:",
            "final the celestial code is:",
            "final the celestial code is :",
            "final the celestial code is",
            "final the celestial code :",
            "final the celestial code;",
            "final the celestial code=",
            "final the celestial code...",
            "final the celestial code!",
            "the celestial final code use:",
            "the celestial final code use is:",
            "the celestial final code use is :",
            "the celestial final code use is",
            "the celestial final code use :",
            "the celestial final code use;",
            "the celestial final code use=",
            "the celestial final code use...",
            "the celestial final code use!",
            "final the celestial code use:",
            "final the celestial code use is:",
            "final the celestial code use is :",
            "final the celestial code use is",
            "final the celestial code use :",
            "final the celestial code use;",
            "final the celestial code use=",
            "final the celestial code use...",
            "final the celestial code use!",
            "final the celestial use code:",
            "final the celestial use code is:",
            "final the celestial use code is :",
            "final the celestial use code is",
            "final the celestial use code :",
            "final the celestial use code;",
            "final the celestial use code=",
            "final the celestial use code...",
            "final the celestial use code!",
            "the celestial final use code:",
            "the celestial final use code is:",
            "the celestial final use code is :",
            "the celestial final use code is",
            "the celestial final use code :",
            "the celestial final use code;",
            "the celestial final use code=",
            "the celestial final use code...",
            "the celestial final use code!",
            "the omega use code:",
            "the omega use code is:",
            "the omega use code is :",
            "the omega use code :",
            "the omega use code;",
            "the omega use code=",
            "the omega use code...",
            "the omega use code!",
            "the omega code use:",
            "the omega code use is:",
            "the omega code use is :",
            "the omega code use is",
            "the omega code use :",
            "the omega code use;",
            "the omega code use=",
            "the omega code use...",
            "the omega code use!",
            "the omega usecode:",
            "the omega usecode is:",
            "the omega usecode is :",
            "the omega usecode is",
            "the omega usecode :",
            "the omega usecode;",
            "the omega usecode=",
            "the omega usecode...",
            "the omega usecode!",
            "the omega first code:",
            "the omega first code is:",
            "the omega first code is :",
            "the omega first code is",
            "the omega first code :",
            "the omega first code;",
            "the omega first code=",
            "the omega first code...",
            "the omega first code!",
            "first the omega code:",
            "first the omega code is:",
            "first the omega code is :",
            "first the omega code is",
            "first the omega code :",
            "first the omega code;",
            "first the omega code=",
            "first the omega code...",
            "first the omega code!",
            "the omega first code use:",
            "the omega first code use is:",
            "the omega first code use is :",
            "the omega first code use is",
            "the omega first code use :",
            "the omega first code use;",
            "the omega first code use=",
            "the omega first code use...",
            "the omega first code use!",
            "first the omega code use:",
            "first the omega code use is:",
            "first the omega code use is :",
            "first the omega code use is",
            "first the omega code use :",
            "first the omega code use;",
            "first the omega code use=",
            "first the omega code use...",
            "first the omega code use!",
            "first the omega use code:",
            "first the omega use code is:",
            "first the omega use code is :",
            "first the omega use code is",
            "first the omega use code :",
            "first the omega use code;",
            "first the omega use code=",
            "first the omega use code...",
            "first the omega use code!",
            "the omega first use code:",
            "the omega first use code is:",
            "the omega first use code is :",
            "the omega first use code is",
            "the omega first use code :",
            "the omega first use code;",
            "the omega first use code=",
            "the omega first use code...",
            "the omega first use code!",
            "the omega last code:",
            "the omega last code is:",
            "the omega last code is :",
            "the omega last code is",
            "the omega last code :",
            "the omega last code;",
            "the omega last code=",
            "the omega last code...",
            "the omega last code!",
            "last the omega code:",
            "last the omega code is:",
            "last the omega code is :",
            "last the omega code is",
            "last the omega code :",
            "last the omega code;",
            "last the omega code=",
            "last the omega code...",
            "last the omega code!",
            "the omega last code use:",
            "the omega last code use is:",
            "the omega last code use is :",
            "the omega last code use is",
            "the omega last code use :",
            "the omega last code use;",
            "the omega last code use=",
            "the omega last code use...",
            "the omega last code use!",
            "last the omega code use:",
            "last the omega code use is:",
            "last the omega code use is :",
            "last the omega code use is",
            "last the omega code use :",
            "last the omega code use;",
            "last the omega code use=",
            "last the omega code use...",
            "last the omega code use!",
            "last the omega use code:",
            "last the omega use code is:",
            "last the omega use code is :",
            "last the omega use code is",
            "last the omega use code :",
            "last the omega use code;",
            "last the omega use code=",
            "last the omega use code...",
            "last the omega use code!",
            "the omega last use code:",
            "the omega last use code is:",
            "the omega last use code is :",
            "the omega last use code is",
            "the omega last use code :",
            "the omega last use code;",
            "the omega last use code=",
            "the omega last use code...",
            "the omega last use code!",
            "the omega final code:",
            "the omega final code is:",
            "the omega final code is :",
            "the omega final code is",
            "the omega final code :",
            "the omega final code;",
            "the omega final code=",
            "the omega final code...",
            "the omega final code!",
            "final the omega code:",
            "final the omega code is:",
            "final the omega code is :",
            "final the omega code is",
            "final the omega code :",
            "final the omega code;",
            "final the omega code=",
            "final the omega code...",
            "final the omega code!",
            "the omega final code use:",
            "the omega final code use is:",
            "the omega final code use is :",
            "the omega final code use is",
            "the omega final code use :",
            "the omega final code use;",
            "the omega final code use=",
            "the omega final code use...",
            "the omega final code use!",
            "final the omega code use:",
            "final the omega code use is:",
            "final the omega code use is :",
            "final the omega code use is",
            "final the omega code use :",
            "final the omega code use;",
            "final the omega code use=",
            "final the omega code use...",
            "final the omega code use!",
            "final the omega use code:",
            "final the omega use code is:",
            "final the omega use code is :",
            "final the omega use code is",
            "final the omega use code :",
            "final the omega use code;",
            "final the omega use code=",
            "final the omega use code...",
            "final the omega use code!",
            "the omega final use code:",
            "the omega final use code is:",
            "the omega final use code is :",
            "the omega final use code is",
            "the omega final use code :",
            "the omega final use code;",
            "the omega final use code=",
            "the omega final use code...",
            "the omega final use code!",
            "first code:",
            "first code is:",
            "first code is :",
            "first code is",
            "first code :",
            "first code;",
            "first code=",
            "first code...",
            "first code!",
            "first code use:",
            "first code use is:",
            "first code use is :",
            "first code use is",
            "first code use :",
            "first code use;",
            "first code use=",
            "first code use...",
            "first code use!",
            "first use code:",
            "first use code is:",
            "first use code is :",
            "first use code is",
            "first use code :",
            "first use code;",
            "first use code=",
            "first use code...",
            "first use code!",
            "last code:",
            "last code is:",
            "last code is :",
            "last code :",
            "last code;",
            "last code=",
            "last code...",
            "last code!",
            "last code use:",
            "last code use is:",
            "last code use is :",
            "last code use is",
            "last code use :",
            "last code use;",
            "last code use=",
            "last code use...",
            "last code use!",
            "last use code:",
            "last use code is:",
            "last use code is :",
            "last use code is",
            "last use code :",
            "last use code;",
            "last use code=",
            "last use code...",
            "last use code!",
            "final code:",
            "final code is:",
            "final code is :",
            "final code :",
            "final code;",
            "final code=",
            "final code...",
            "final code!",
            "final code use:",
            "final code use is:",
            "final code use is :",
            "final code use is",
            "final code use :",
            "final code use;",
            "final code use=",
            "final code use...",
            "final code use!",
            "final use code:",
            "final use code is:",
            "final use code is :",
            "final use code is",
            "final use code :",
            "final use code;",
            "final use code=",
            "final use code...",
            "final use code!",
            "code use:",
            "code use is:",
            "code use is :",
            "code use is",
            "code use :",
            "code use;",
            "code use=",
            "code use...",
            "code use!",
            "more code:",
            "more code is:",
            "more code is :",
            "more code is",
            "more code :",
            "more code;",
            "more code=",
            "more code...",
            "more code!",
            "more codes:",
            "more codes is:",
            "more codes is :",
            "more codes is",
            "more codes :",
            "more codes;",
            "more codes=",
            "more codes...",
            "more codes!",
            "more code ?",
            "more code?",
            "more codes ?",
            "more codes?",
            "og use codini:",
            "og use codini is:",
            "og use codini is :",
            "og use codini is",
            "og use codini :",
            "og use codini;",
            "og use codini=",
            "og use codini...",
            "og use codini!",
            "og codini use:",
            "og codini use is:",
            "og codini use is :",
            "og codini use is",
            "og codini use :",
            "og codini use;",
            "og codini use=",
            "og codini use...",
            "og codini use!",
            "og usecodini:",
            "og usecodini is:",
            "og usecodini is :",
            "og usecodini is",
            "og usecodini :",
            "og usecodini;",
            "og usecodini=",
            "og usecodini...",
            "og usecodini!",
            "og first codini:",
            "og first codini is:",
            "og first codini is :",
            "og first codini is",
            "og first codini :",
            "og first codini;",
            "og first codini=",
            "og first codini...",
            "og first codini!",
            "first og codini:",
            "first og codini is:",
            "first og codini is :",
            "first og codini is",
            "first og codini :",
            "first og codini;",
            "first og codini=",
            "first og codini...",
            "first og codini!",
            "og first codini use:",
            "og first codini use is:",
            "og first codini use is :",
            "og first codini use is",
            "og first codini use :",
            "og first codini use;",
            "og first codini use=",
            "og first codini use...",
            "og first codini use!",
            "first og codini use:",
            "first og codini use is:",
            "first og codini use is :",
            "first og codini use is",
            "first og codini use :",
            "first og codini use;",
            "first og codini use=",
            "first og codini use...",
            "first og codini use!",
            "first og use codini:",
            "first og use codini is:",
            "first og use codini is :",
            "first og use codini is",
            "first og use codini :",
            "first og use codini;",
            "first og use codini=",
            "first og use codini...",
            "first og use codini!",
            "og first use codini:",
            "og first use codini is:",
            "og first use codini is :",
            "og first use codini is",
            "og first use codini :",
            "og first use codini;",
            "og first use codini=",
            "og first use codini...",
            "og first use codini!",
            "og last codini:",
            "og last codini is:",
            "og last codini is :",
            "og last codini is",
            "og last codini :",
            "og last codini;",
            "og last codini=",
            "og last codini...",
            "og last codini!",
            "last og codini:",
            "last og codini is:",
            "last og codini is :",
            "last og codini is",
            "last og codini :",
            "last og codini;",
            "last og codini=",
            "last og codini...",
            "last og codini!",
            "og last codini use:",
            "og last codini use is:",
            "og last codini use is :",
            "og last codini use is",
            "og last codini use :",
            "og last codini use;",
            "og last codini use=",
            "og last codini use...",
            "og last codini use!",
            "last og codini use:",
            "last og codini use is:",
            "last og codini use is :",
            "last og codini use is",
            "last og codini use :",
            "last og codini use;",
            "last og codini use=",
            "last og codini use...",
            "last og codini use!",
            "last og use codini:",
            "last og use codini is:",
            "last og use codini is :",
            "last og use codini is",
            "last og use codini :",
            "last og use codini;",
            "last og use codini=",
            "last og use codini...",
            "last og use codini!",
            "og last use codini:",
            "og last use codini is:",
            "og last use codini is :",
            "og last use codini is",
            "og last use codini :",
            "og last use codini;",
            "og last use codini=",
            "og last use codini...",
            "og last use codini!",
            "og final codini:",
            "og final codini is:",
            "og final codini is :",
            "og final codini is",
            "og final codini :",
            "og final codini;",
            "og final codini=",
            "og final codini...",
            "og final codini!",
            "final og codini:",
            "final og codini is:",
            "final og codini is :",
            "final og codini is",
            "final og codini :",
            "final og codini;",
            "final og codini=",
            "final og codini...",
            "final og codini!",
            "og final codini use:",
            "og final codini use is:",
            "og final codini use is :",
            "og final codini use is",
            "og final codini use :",
            "og final codini use;",
            "og final codini use=",
            "og final codini use...",
            "og final codini use!",
            "final og codini use:",
            "final og codini use is:",
            "final og codini use is :",
            "final og codini use is",
            "final og codini use :",
            "final og codini use;",
            "final og codini use=",
            "final og codini use...",
            "final og codini use!",
            "final og use codini:",
            "final og use codini is:",
            "final og use codini is :",
            "final og use codini is",
            "final og use codini :",
            "final og use codini;",
            "final og use codini=",
            "final og use codini...",
            "final og use codini!",
            "og final use codini:",
            "og final use codini is:",
            "og final use codini is :",
            "og final use codini is",
            "og final use codini :",
            "og final use codini;",
            "og final use codini=",
            "og final use codini...",
            "og final use codini!",
            "celestial use codini:",
            "celestial use codini is:",
            "celestial use codini is :",
            "celestial use codini is",
            "celestial use codini :",
            "celestial use codini;",
            "celestial use codini=",
            "celestial use codini...",
            "celestial use codini!",
            "celestial codini use:",
            "celestial codini use is:",
            "celestial codini use is :",
            "celestial codini use is",
            "celestial codini use :",
            "celestial codini use;",
            "celestial codini use=",
            "celestial codini use...",
            "celestial codini use!",
            "celestial usecodini:",
            "celestial usecodini is:",
            "celestial usecodini is :",
            "celestial usecodini is",
            "celestial usecodini :",
            "celestial usecodini;",
            "celestial usecodini=",
            "celestial usecodini...",
            "celestial usecodini!",
            "celestial first codini:",
            "celestial first codini is:",
            "celestial first codini is :",
            "celestial first codini is",
            "celestial first codini :",
            "celestial first codini;",
            "celestial first codini=",
            "celestial first codini...",
            "celestial first codini!",
            "first celestial codini:",
            "first celestial codini is:",
            "first celestial codini is :",
            "first celestial codini is",
            "first celestial codini :",
            "first celestial codini;",
            "first celestial codini=",
            "first celestial codini...",
            "first celestial codini!",
            "celestial first codini use:",
            "celestial first codini use is:",
            "celestial first codini use is :",
            "celestial first codini use is",
            "celestial first codini use :",
            "celestial first codini use;",
            "celestial first codini use=",
            "celestial first codini use...",
            "celestial first codini use!",
            "first celestial codini use:",
            "first celestial codini use is:",
            "first celestial codini use is :",
            "first celestial codini use is",
            "first celestial codini use :",
            "first celestial codini use;",
            "first celestial codini use=",
            "first celestial codini use...",
            "first celestial codini use!",
            "first celestial use codini:",
            "first celestial use codini is:",
            "first celestial use codini is :",
            "first celestial use codini is",
            "first celestial use codini :",
            "first celestial use codini;",
            "first celestial use codini=",
            "first celestial use codini...",
            "first celestial use codini!",
            "celestial first use codini:",
            "celestial first use codini is:",
            "celestial first use codini is :",
            "celestial first use codini is",
            "celestial first use codini :",
            "celestial first use codini;",
            "celestial first use codini=",
            "celestial first use codini...",
            "celestial first use codini!",
            "celestial last codini:",
            "celestial last codini is:",
            "celestial last codini is :",
            "celestial last codini is",
            "celestial last codini :",
            "celestial last codini;",
            "celestial last codini=",
            "celestial last codini...",
            "celestial last codini!",
            "last celestial codini:",
            "last celestial codini is:",
            "last celestial codini is :",
            "last celestial codini is",
            "last celestial codini :",
            "last celestial codini;",
            "last celestial codini=",
            "last celestial codini...",
            "last celestial codini!",
            "celestial last codini use:",
            "celestial last codini use is:",
            "celestial last codini use is :",
            "celestial last codini use is",
            "celestial last codini use :",
            "celestial last codini use;",
            "celestial last codini use=",
            "celestial last codini use...",
            "celestial last codini use!",
            "last celestial codini use:",
            "last celestial codini use is:",
            "last celestial codini use is :",
            "last celestial codini use is",
            "last celestial codini use :",
            "last celestial codini use;",
            "last celestial codini use=",
            "last celestial codini use...",
            "last celestial codini use!",
            "last celestial use codini:",
            "last celestial use codini is:",
            "last celestial use codini is :",
            "last celestial use codini is",
            "last celestial use codini :",
            "last celestial use codini;",
            "last celestial use codini=",
            "last celestial use codini...",
            "last celestial use codini!",
            "celestial last use codini:",
            "celestial last use codini is:",
            "celestial last use codini is :",
            "celestial last use codini is",
            "celestial last use codini :",
            "celestial last use codini;",
            "celestial last use codini=",
            "celestial last use codini...",
            "celestial last use codini!",
            "celestial final codini:",
            "celestial final codini is:",
            "celestial final codini is :",
            "celestial final codini is",
            "celestial final codini :",
            "celestial final codini;",
            "celestial final codini=",
            "celestial final codini...",
            "celestial final codini!",
            "final celestial codini:",
            "final celestial codini is:",
            "final celestial codini is :",
            "final celestial codini is",
            "final celestial codini :",
            "final celestial codini;",
            "final celestial codini=",
            "final celestial codini...",
            "final celestial codini!",
            "celestial final codini use:",
            "celestial final codini use is:",
            "celestial final codini use is :",
            "celestial final codini use is",
            "celestial final codini use :",
            "celestial final codini use;",
            "celestial final codini use=",
            "celestial final codini use...",
            "celestial final codini use!",
            "final celestial codini use:",
            "final celestial codini use is:",
            "final celestial codini use is :",
            "final celestial codini use is",
            "final celestial codini use :",
            "final celestial codini use;",
            "final celestial codini use=",
            "final celestial codini use...",
            "final celestial codini use!",
            "final celestial use codini:",
            "final celestial use codini is:",
            "final celestial use codini is :",
            "final celestial use codini is",
            "final celestial use codini :",
            "final celestial use codini;",
            "final celestial use codini=",
            "final celestial use codini...",
            "final celestial use codini!",
            "celestial final use codini:",
            "celestial final use codini is:",
            "celestial final use codini is :",
            "celestial final use codini is",
            "celestial final use codini :",
            "celestial final use codini;",
            "celestial final use codini=",
            "celestial final use codini...",
            "celestial final use codini!",
            "omega use codini:",
            "omega use codini is:",
            "omega use codini is :",
            "omega use codini is",
            "omega use codini :",
            "omega use codini;",
            "omega use codini=",
            "omega use codini...",
            "omega use codini!",
            "omega codini use:",
            "omega codini use is:",
            "omega codini use is :",
            "omega codini use is",
            "omega codini use :",
            "omega codini use;",
            "omega codini use=",
            "omega codini use...",
            "omega codini use!",
            "omega usecodini:",
            "omega usecodini is:",
            "omega usecodini is :",
            "omega usecodini is",
            "omega usecodini :",
            "omega usecodini;",
            "omega usecodini=",
            "omega usecodini...",
            "omega usecodini!",
            "omega first codini:",
            "omega first codini is:",
            "omega first codini is :",
            "omega first codini is",
            "omega first codini :",
            "omega first codini;",
            "omega first codini=",
            "omega first codini...",
            "omega first codini!",
            "first omega codini:",
            "first omega codini is:",
            "first omega codini is :",
            "first omega codini is",
            "first omega codini :",
            "first omega codini;",
            "first omega codini=",
            "first omega codini...",
            "first omega codini!",
            "omega first codini use:",
            "omega first codini use is:",
            "omega first codini use is :",
            "omega first codini use is",
            "omega first codini use :",
            "omega first codini use;",
            "omega first codini use=",
            "omega first codini use...",
            "omega first codini use!",
            "first omega codini use:",
            "first omega codini use is:",
            "first omega codini use is :",
            "first omega codini use is",
            "first omega codini use :",
            "first omega codini use;",
            "first omega codini use=",
            "first omega codini use...",
            "first omega codini use!",
            "first omega use codini:",
            "first omega use codini is:",
            "first omega use codini is :",
            "first omega use codini is",
            "first omega use codini :",
            "first omega use codini;",
            "first omega use codini=",
            "first omega use codini...",
            "first omega use codini!",
            "omega first use codini:",
            "omega first use codini is:",
            "omega first use codini is :",
            "omega first use codini is",
            "omega first use codini :",
            "omega first use codini;",
            "omega first use codini=",
            "omega first use codini...",
            "omega first use codini!",
            "omega last codini:",
            "omega last codini is:",
            "omega last codini is :",
            "omega last codini is",
            "omega last codini :",
            "omega last codini;",
            "omega last codini=",
            "omega last codini...",
            "omega last codini!",
            "last omega codini:",
            "last omega codini is:",
            "last omega codini is :",
            "last omega codini is",
            "last omega codini :",
            "last omega codini;",
            "last omega codini=",
            "last omega codini...",
            "last omega codini!",
            "omega last codini use:",
            "omega last codini use is:",
            "omega last codini use is :",
            "omega last codini use is",
            "omega last codini use :",
            "omega last codini use;",
            "omega last codini use=",
            "omega last codini use...",
            "omega last codini use!",
            "last omega codini use:",
            "last omega codini use is:",
            "last omega codini use is :",
            "last omega codini use is",
            "last omega codini use :",
            "last omega codini use;",
            "last omega codini use=",
            "last omega codini use...",
            "last omega codini use!",
            "last omega use codini:",
            "last omega use codini is:",
            "last omega use codini is :",
            "last omega use codini is",
            "last omega use codini :",
            "last omega use codini;",
            "last omega use codini=",
            "last omega use codini...",
            "last omega use codini!",
            "omega last use codini:",
            "omega last use codini is:",
            "omega last use codini is :",
            "omega last use codini is",
            "omega last use codini :",
            "omega last use codini;",
            "omega last use codini=",
            "omega last use codini...",
            "omega last use codini!",
            "omega final codini:",
            "omega final codini is:",
            "omega final codini is :",
            "omega final codini is",
            "omega final codini :",
            "omega final codini;",
            "omega final codini=",
            "omega final codini...",
            "omega final codini!",
            "final omega codini:",
            "final omega codini is:",
            "final omega codini is :",
            "final omega codini is",
            "final omega codini :",
            "final omega codini;",
            "final omega codini=",
            "final omega codini...",
            "final omega codini!",
            "omega final codini use:",
            "omega final codini use is:",
            "omega final codini use is :",
            "omega final codini use is",
            "omega final codini use :",
            "omega final codini use;",
            "omega final codini use=",
            "omega final codini use...",
            "omega final codini use!",
            "final omega codini use:",
            "final omega codini use is:",
            "final omega codini use is :",
            "final omega codini use is",
            "final omega codini use :",
            "final omega codini use;",
            "final omega codini use=",
            "final omega codini use...",
            "final omega codini use!",
            "final omega use codini:",
            "final omega use codini is:",
            "final omega use codini is :",
            "final omega use codini is",
            "final omega use codini :",
            "final omega use codini;",
            "final omega use codini=",
            "final omega use codini...",
            "final omega use codini!",
            "omega final use codini:",
            "omega final use codini is:",
            "omega final use codini is :",
            "omega final use codini is",
            "omega final use codini :",
            "omega final use codini;",
            "omega final use codini=",
            "omega final use codini...",
            "omega final use codini!",
            "the og use codini:",
            "the og use codini is:",
            "the og use codini is :",
            "the og use codini is",
            "the og use codini :",
            "the og use codini;",
            "the og use codini=",
            "the og use codini...",
            "the og use codini!",
            "the og codini use:",
            "the og codini use is:",
            "the og codini use is :",
            "the og codini use is",
            "the og codini use :",
            "the og codini use;",
            "the og codini use=",
            "the og codini use...",
            "the og codini use!",
            "the og usecodini:",
            "the og usecodini is:",
            "the og usecodini is :",
            "the og usecodini is",
            "the og usecodini :",
            "the og usecodini;",
            "the og usecodini=",
            "the og usecodini...",
            "the og usecodini!",
            "the og first codini:",
            "the og first codini is:",
            "the og first codini is :",
            "the og first codini is",
            "the og first codini :",
            "the og first codini;",
            "the og first codini=",
            "the og first codini...",
            "the og first codini!",
            "first the og codini:",
            "first the og codini is:",
            "first the og codini is :",
            "first the og codini is",
            "first the og codini :",
            "first the og codini;",
            "first the og codini=",
            "first the og codini...",
            "first the og codini!",
            "the og first codini use:",
            "the og first codini use is:",
            "the og first codini use is :",
            "the og first codini use is",
            "the og first codini use :",
            "the og first codini use;",
            "the og first codini use=",
            "the og first codini use...",
            "the og first codini use!",
            "first the og codini use:",
            "first the og codini use is:",
            "first the og codini use is :",
            "first the og codini use is",
            "first the og codini use :",
            "first the og codini use;",
            "first the og codini use=",
            "first the og codini use...",
            "first the og codini use!",
            "first the og use codini:",
            "first the og use codini is:",
            "first the og use codini is :",
            "first the og use codini is",
            "first the og use codini :",
            "first the og use codini;",
            "first the og use codini=",
            "first the og use codini...",
            "first the og use codini!",
            "the og first use codini:",
            "the og first use codini is:",
            "the og first use codini is :",
            "the og first use codini is",
            "the og first use codini :",
            "the og first use codini;",
            "the og first use codini=",
            "the og first use codini...",
            "the og first use codini!",
            "the og last codini:",
            "the og last codini is:",
            "the og last codini is :",
            "the og last codini is",
            "the og last codini :",
            "the og last codini;",
            "the og last codini=",
            "the og last codini...",
            "the og last codini!",
            "last the og codini:",
            "last the og codini is:",
            "last the og codini is :",
            "last the og codini is",
            "last the og codini :",
            "last the og codini;",
            "last the og codini=",
            "last the og codini...",
            "last the og codini!",
            "the og last codini use:",
            "the og last codini use is:",
            "the og last codini use is :",
            "the og last codini use is",
            "the og last codini use :",
            "the og last codini use;",
            "the og last codini use=",
            "the og last codini use...",
            "the og last codini use!",
            "last the og codini use:",
            "last the og codini use is:",
            "last the og codini use is :",
            "last the og codini use is",
            "last the og codini use :",
            "last the og codini use;",
            "last the og codini use=",
            "last the og codini use...",
            "last the og codini use!",
            "last the og use codini:",
            "last the og use codini is:",
            "last the og use codini is :",
            "last the og use codini is",
            "last the og use codini :",
            "last the og use codini;",
            "last the og use codini=",
            "last the og use codini...",
            "last the og use codini!",
            "the og last use codini:",
            "the og last use codini is:",
            "the og last use codini is :",
            "the og last use codini is",
            "the og last use codini :",
            "the og last use codini;",
            "the og last use codini=",
            "the og last use codini...",
            "the og last use codini!",
            "the og final codini:",
            "the og final codini is:",
            "the og final codini is :",
            "the og final codini is",
            "the og final codini :",
            "the og final codini;",
            "the og final codini=",
            "the og final codini...",
            "the og final codini!",
            "final the og codini:",
            "final the og codini is:",
            "final the og codini is :",
            "final the og codini is",
            "final the og codini :",
            "final the og codini;",
            "final the og codini=",
            "final the og codini...",
            "final the og codini!",
            "the og final codini use:",
            "the og final codini use is:",
            "the og final codini use is :",
            "the og final codini use is",
            "the og final codini use :",
            "the og final codini use;",
            "the og final codini use=",
            "the og final codini use...",
            "the og final codini use!",
            "final the og codini use:",
            "final the og codini use is:",
            "final the og codini use is :",
            "final the og codini use is",
            "final the og codini use :",
            "final the og codini use;",
            "final the og codini use=",
            "final the og codini use...",
            "final the og codini use!",
            "final the og use codini:",
            "final the og use codini is:",
            "final the og use codini is :",
            "final the og use codini is",
            "final the og use codini :",
            "final the og use codini;",
            "final the og use codini=",
            "final the og use codini...",
            "final the og use codini!",
            "the og final use codini:",
            "the og final use codini is:",
            "the og final use codini is :",
            "the og final use codini is",
            "the og final use codini :",
            "the og final use codini;",
            "the og final use codini=",
            "the og final use codini...",
            "the og final use codini!",
            "the celestial use codini:",
            "the celestial use codini is:",
            "the celestial use codini is :",
            "the celestial use codini is",
            "the celestial use codini :",
            "the celestial use codini;",
            "the celestial use codini=",
            "the celestial use codini...",
            "the celestial use codini!",
            "the celestial codini use:",
            "the celestial codini use is:",
            "the celestial codini use is :",
            "the celestial codini use is",
            "the celestial codini use :",
            "the celestial codini use;",
            "the celestial codini use=",
            "the celestial codini use...",
            "the celestial codini use!",
            "the celestial usecodini:",
            "the celestial usecodini is:",
            "the celestial usecodini is :",
            "the celestial usecodini is",
            "the celestial usecodini :",
            "the celestial usecodini;",
            "the celestial usecodini=",
            "the celestial usecodini...",
            "the celestial usecodini!",
            "the celestial first codini:",
            "the celestial first codini is:",
            "the celestial first codini is :",
            "the celestial first codini is",
            "the celestial first codini :",
            "the celestial first codini;",
            "the celestial first codini=",
            "the celestial first codini...",
            "the celestial first codini!",
            "first the celestial codini:",
            "first the celestial codini is:",
            "first the celestial codini is :",
            "first the celestial codini is",
            "first the celestial codini :",
            "first the celestial codini;",
            "first the celestial codini=",
            "first the celestial codini...",
            "first the celestial codini!",
            "the celestial first codini use:",
            "the celestial first codini use is:",
            "the celestial first codini use is :",
            "the celestial first codini use is",
            "the celestial first codini use :",
            "the celestial first codini use;",
            "the celestial first codini use=",
            "the celestial first codini use...",
            "the celestial first codini use!",
            "first the celestial codini use:",
            "first the celestial codini use is:",
            "first the celestial codini use is :",
            "first the celestial codini use is",
            "first the celestial codini use :",
            "first the celestial codini use;",
            "first the celestial codini use=",
            "first the celestial codini use...",
            "first the celestial codini use!",
            "first the celestial use codini:",
            "first the celestial use codini is:",
            "first the celestial use codini is :",
            "first the celestial use codini is",
            "first the celestial use codini :",
            "first the celestial use codini;",
            "first the celestial use codini=",
            "first the celestial use codini...",
            "first the celestial use codini!",
            "the celestial first use codini:",
            "the celestial first use codini is:",
            "the celestial first use codini is :",
            "the celestial first use codini is",
            "the celestial first use codini :",
            "the celestial first use codini;",
            "the celestial first use codini=",
            "the celestial first use codini...",
            "the celestial first use codini!",
            "the celestial last codini:",
            "the celestial last codini is:",
            "the celestial last codini is :",
            "the celestial last codini is",
            "the celestial last codini :",
            "the celestial last codini;",
            "the celestial last codini=",
            "the celestial last codini...",
            "the celestial last codini!",
            "last the celestial codini:",
            "last the celestial codini is:",
            "last the celestial codini is :",
            "last the celestial codini is",
            "last the celestial codini :",
            "last the celestial codini;",
            "last the celestial codini=",
            "last the celestial codini...",
            "last the celestial codini!",
            "the celestial last codini use:",
            "the celestial last codini use is:",
            "the celestial last codini use is :",
            "the celestial last codini use is",
            "the celestial last codini use :",
            "the celestial last codini use;",
            "the celestial last codini use=",
            "the celestial last codini use...",
            "the celestial last codini use!",
            "last the celestial codini use:",
            "last the celestial codini use is:",
            "last the celestial codini use is :",
            "last the celestial codini use is",
            "last the celestial codini use :",
            "last the celestial codini use;",
            "last the celestial codini use=",
            "last the celestial codini use...",
            "last the celestial codini use!",
            "last the celestial use codini:",
            "last the celestial use codini is:",
            "last the celestial use codini is :",
            "last the celestial use codini is",
            "last the celestial use codini :",
            "last the celestial use codini;",
            "last the celestial use codini=",
            "last the celestial use codini...",
            "last the celestial use codini!",
            "the celestial last use codini:",
            "the celestial last use codini is:",
            "the celestial last use codini is :",
            "the celestial last use codini is",
            "the celestial last use codini :",
            "the celestial last use codini;",
            "the celestial last use codini=",
            "the celestial last use codini...",
            "the celestial last use codini!",
            "the celestial final codini:",
            "the celestial final codini is:",
            "the celestial final codini is :",
            "the celestial final codini is",
            "the celestial final codini :",
            "the celestial final codini;",
            "the celestial final codini=",
            "the celestial final codini...",
            "the celestial final codini!",
            "final the celestial codini:",
            "final the celestial codini is:",
            "final the celestial codini is :",
            "final the celestial codini is",
            "final the celestial codini :",
            "final the celestial codini;",
            "final the celestial codini=",
            "final the celestial codini...",
            "final the celestial codini!",
            "the celestial final codini use:",
            "the celestial final codini use is:",
            "the celestial final codini use is :",
            "the celestial final codini use is",
            "the celestial final codini use :",
            "the celestial final codini use;",
            "the celestial final codini use=",
            "the celestial final codini use...",
            "the celestial final codini use!",
            "final the celestial codini use:",
            "final the celestial codini use is:",
            "final the celestial codini use is :",
            "final the celestial codini use is",
            "final the celestial codini use :",
            "final the celestial codini use;",
            "final the celestial codini use=",
            "final the celestial codini use...",
            "final the celestial codini use!",
            "final the celestial use codini:",
            "final the celestial use codini is:",
            "final the celestial use codini is :",
            "final the celestial use codini is",
            "final the celestial use codini :",
            "final the celestial use codini;",
            "final the celestial use codini=",
            "final the celestial use codini...",
            "final the celestial use codini!",
            "the celestial final use codini:",
            "the celestial final use codini is:",
            "the celestial final use codini is :",
            "the celestial final use codini is",
            "the celestial final use codini :",
            "the celestial final use codini;",
            "the celestial final use codini=",
            "the celestial final use codini...",
            "the celestial final use codini!",
            "the omega use codini:",
            "the omega use codini is:",
            "the omega use codini is :",
            "the omega use codini is",
            "the omega use codini :",
            "the omega use codini;",
            "the omega use codini=",
            "the omega use codini...",
            "the omega use codini!",
            "the omega codini use:",
            "the omega codini use is:",
            "the omega codini use is :",
            "the omega codini use is",
            "the omega codini use :",
            "the omega codini use;",
            "the omega codini use=",
            "the omega codini use...",
            "the omega codini use!",
            "the omega usecodini:",
            "the omega usecodini is:",
            "the omega usecodini is :",
            "the omega usecodini is",
            "the omega usecodini :",
            "the omega usecodini;",
            "the omega usecodini=",
            "the omega usecodini...",
            "the omega usecodini!",
            "the omega first codini:",
            "the omega first codini is:",
            "the omega first codini is :",
            "the omega first codini is",
            "the omega first codini :",
            "the omega first codini;",
            "the omega first codini=",
            "the omega first codini...",
            "the omega first codini!",
            "first the omega codini:",
            "first the omega codini is:",
            "first the omega codini is :",
            "first the omega codini is",
            "first the omega codini :",
            "first the omega codini;",
            "first the omega codini=",
            "first the omega codini...",
            "first the omega codini!",
            "the omega first codini use:",
            "the omega first codini use is:",
            "the omega first codini use is :",
            "the omega first codini use is",
            "the omega first codini use :",
            "the omega first codini use;",
            "the omega first codini use=",
            "the omega first codini use...",
            "the omega first codini use!",
            "first the omega codini use:",
            "first the omega codini use is:",
            "first the omega codini use is :",
            "first the omega codini use is",
            "first the omega codini use :",
            "first the omega codini use;",
            "first the omega codini use=",
            "first the omega codini use...",
            "first the omega codini use!",
            "first the omega use codini:",
            "first the omega use codini is:",
            "first the omega use codini is :",
            "first the omega use codini is",
            "first the omega use codini :",
            "first the omega use codini;",
            "first the omega use codini=",
            "first the omega use codini...",
            "first the omega use codini!",
            "the omega first use codini:",
            "the omega first use codini is:",
            "the omega first use codini is :",
            "the omega first use codini is",
            "the omega first use codini :",
            "the omega first use codini;",
            "the omega first use codini=",
            "the omega first use codini...",
            "the omega first use codini!",
            "the omega last codini:",
            "the omega last codini is:",
            "the omega last codini is :",
            "the omega last codini is",
            "the omega last codini :",
            "the omega last codini;",
            "the omega last codini=",
            "the omega last codini...",
            "the omega last codini!",
            "last the omega codini:",
            "last the omega codini is:",
            "last the omega codini is :",
            "last the omega codini is",
            "last the omega codini :",
            "last the omega codini;",
            "last the omega codini=",
            "last the omega codini...",
            "last the omega codini!",
            "the omega last codini use:",
            "the omega last codini use is:",
            "the omega last codini use is :",
            "the omega last codini use is",
            "the omega last codini use :",
            "the omega last codini use;",
            "the omega last codini use=",
            "the omega last codini use...",
            "the omega last codini use!",
            "last the omega codini use:",
            "last the omega codini use is:",
            "last the omega codini use is :",
            "last the omega codini use is",
            "last the omega codini use :",
            "last the omega codini use;",
            "last the omega codini use=",
            "last the omega codini use...",
            "last the omega codini use!",
            "last the omega use codini:",
            "last the omega use codini is:",
            "last the omega use codini is :",
            "last the omega use codini is",
            "last the omega use codini :",
            "last the omega use codini;",
            "last the omega use codini=",
            "last the omega use codini...",
            "last the omega use codini!",
            "the omega last use codini:",
            "the omega last use codini is:",
            "the omega last use codini is :",
            "the omega last use codini is",
            "the omega last use codini :",
            "the omega last use codini;",
            "the omega last use codini=",
            "the omega last use codini...",
            "the omega last use codini!",
            "the omega final codini:",
            "the omega final codini is:",
            "the omega final codini is :",
            "the omega final codini is",
            "the omega final codini :",
            "the omega final codini;",
            "the omega final codini=",
            "the omega final codini...",
            "the omega final codini!",
            "final the omega codini:",
            "final the omega codini is:",
            "final the omega codini is :",
            "final the omega codini is",
            "final the omega codini :",
            "final the omega codini;",
            "final the omega codini=",
            "final the omega codini...",
            "final the omega codini!",
            "the omega final codini use:",
            "the omega final codini use is:",
            "the omega final codini use is :",
            "the omega final codini use is",
            "the omega final codini use :",
            "the omega final codini use;",
            "the omega final codini use=",
            "the omega final codini use...",
            "the omega final codini use!",
            "final the omega codini use:",
            "final the omega codini use is:",
            "final the omega codini use is :",
            "final the omega codini use is",
            "final the omega codini use :",
            "final the omega codini use;",
            "final the omega codini use=",
            "final the omega codini use...",
            "final the omega codini use!",
            "final the omega use codini:",
            "final the omega use codini is:",
            "final the omega use codini is :",
            "final the omega use codini is",
            "final the omega use codini :",
            "final the omega use codini;",
            "final the omega use codini=",
            "final the omega use codini...",
            "final the omega use codini!",
            "the omega final use codini:",
            "the omega final use codini is:",
            "the omega final use codini is :",
            "the omega final use codini is",
            "the omega final use codini :",
            "the omega final use codini;",
            "the omega final use codini=",
            "the omega final use codini...",
            "the omega final use codini!",
            "first codini:",
            "first codini is:",
            "first codini is :",
            "first codini is",
            "first codini :",
            "first codini;",
            "first codini=",
            "first codini...",
            "first codini!",
            "first codini use:",
            "first codini use is:",
            "first codini use is :",
            "first codini use is",
            "first codini use :",
            "first codini use;",
            "first codini use=",
            "first codini use...",
            "first codini use!",
            "first use codini:",
            "first use codini is:",
            "first use codini is :",
            "first use codini is",
            "first use codini :",
            "first use codini;",
            "first use codini=",
            "first use codini...",
            "first use codini!",
            "the first codini:",
            "the first codini is:",
            "the first codini is :",
            "the first codini is",
            "the first codini :",
            "the first codini;",
            "the first codini=",
            "the first codini...",
            "the first codini!",
            "last codini:",
            "last codini is:",
            "last codini is :",
            "last codini is",
            "last codini :",
            "last codini;",
            "last codini=",
            "last codini...",
            "last codini!",
            "last codini use:",
            "last codini use is:",
            "last codini use is :",
            "last codini use is",
            "last codini use :",
            "last codini use;",
            "last codini use=",
            "last codini use...",
            "last codini use!",
            "last use codini:",
            "last use codini is:",
            "last use codini is :",
            "last use codini is",
            "last use codini :",
            "last use codini;",
            "last use codini=",
            "last use codini...",
            "last use codini!",
            "the last codini:",
            "the last codini is:",
            "the last codini is :",
            "the last codini is",
            "the last codini :",
            "the last codini;",
            "the last codini=",
            "the last codini...",
            "the last codini!",
            "final codini:",
            "final codini is:",
            "final codini is :",
            "final codini is",
            "final codini :",
            "final codini;",
            "final codini=",
            "final codini...",
            "final codini!",
            "final codini use:",
            "final codini use is:",
            "final codini use is :",
            "final codini use is",
            "final codini use :",
            "final codini use;",
            "final codini use=",
            "final codini use...",
            "final codini use!",
            "final use codini:",
            "final use codini is:",
            "final use codini is :",
            "final use codini is",
            "final use codini :",
            "final use codini;",
            "final use codini=",
            "final use codini...",
            "final use codini!",
            "the final codini:",
            "the final codini is:",
            "the final codini is :",
            "the final codini is",
            "the final codini :",
            "the final codini;",
            "the final codini=",
            "the final codini...",
            "the final codini!",
            "use codini:",
            "use codini is:",
            "use codini is :",
            "use codini is",
            "use codini :",
            "use codini;",
            "use codini=",
            "use codini...",
            "use codini!",
            "codini use:",
            "codini use is:",
            "codini use is :",
            "codini use is",
            "codini use :",
            "codini use;",
            "codini use=",
            "codini use...",
            "codini use!",
            "usecodini:",
            "usecodini is:",
            "usecodini is :",
            "usecodini is",
            "usecodini :",
            "usecodini;",
            "usecodini=",
            "usecodini...",
            "usecodini!",
            "more codini:",
            "more codini is:",
            "more codini is :",
            "more codini is",
            "more codini :",
            "more codini;",
            "more codini=",
            "more codini...",
            "more codini!",
            "more codinis:",
            "more codinis is:",
            "more codinis is :",
            "more codinis is",
            "more codinis :",
            "more codinis;",
            "more codinis=",
            "more codinis...",
            "more codinis!",
            "more codini ?",
            "more codini?",
            "more codinis ?",
            "more codinis?",
            "usse codini:",
            "usse codini is:",
            "usse codini is :",
            "usse codini is",
            "usse codini :",
            "usse codini;",
            "usse codini=",
            "usse codini...",
            "usse codini!",
            "usee codini:",
            "usee codini is:",
            "usee codini is :",
            "usee codini is",
            "usee codini :",
            "usee codini;",
            "usee codini=",
            "usee codini...",
            "usee codini!",
            "ussee codini:",
            "ussee codini is:",
            "ussee codini is :",
            "ussee codini is",
            "ussee codini :",
            "ussee codini;",
            "ussee codini=",
            "ussee codini...",
            "ussee codini!",
            "uuse codini:",
            "uuse codini is:",
            "uuse codini is :",
            "uuse codini is",
            "uuse codini :",
            "uuse codini;",
            "uuse codini=",
            "uuse codini...",
            "uuse codini!",
            "og first riddle:",
            "og first riddle is:",
            "og first riddle is :",
            "og first riddle is",
            "og first riddle :",
            "og first riddle;",
            "og first riddle=",
            "og first riddle...",
            "og first riddle!",
            "og first math:",
            "og first math is:",
            "og first math is :",
            "og first math is",
            "og first math :",
            "og first math;",
            "og first math=",
            "og first math...",
            "og first math!",
            "og last riddle:",
            "og last riddle is:",
            "og last riddle is :",
            "og last riddle :",
            "og last riddle;",
            "og last riddle=",
            "og last riddle...",
            "og last riddle!",
            "og last math:",
            "og last math is:",
            "og last math is :",
            "og last math is",
            "og last math :",
            "og last math;",
            "og last math=",
            "og last math...",
            "og last math!",
            "og final riddle:",
            "og final riddle is:",
            "og final riddle is :",
            "og final riddle :",
            "og final riddle;",
            "og final riddle=",
            "og final riddle...",
            "og final riddle!",
            "og final math:",
            "og final math is:",
            "og final math is :",
            "og final math is",
            "og final math :",
            "og final math;",
            "og final math=",
            "og final math...",
            "og final math!",
            "celestial first riddle:",
            "celestial first riddle is:",
            "celestial first riddle is :",
            "celestial first riddle is",
            "celestial first riddle :",
            "celestial first riddle;",
            "celestial first riddle=",
            "celestial first riddle...",
            "celestial first riddle!",
            "celestial first math:",
            "celestial first math is:",
            "celestial first math is :",
            "celestial first math is",
            "celestial first math :",
            "celestial first math;",
            "celestial first math=",
            "celestial first math...",
            "celestial first math!",
            "celestial last riddle:",
            "celestial last riddle is:",
            "celestial last riddle is :",
            "celestial last riddle :",
            "celestial last riddle;",
            "celestial last riddle=",
            "celestial last riddle...",
            "celestial last riddle!",
            "celestial last math:",
            "celestial last math is:",
            "celestial last math is :",
            "celestial last math is",
            "celestial last math :",
            "celestial last math;",
            "celestial last math=",
            "celestial last math...",
            "celestial last math!",
            "celestial final riddle:",
            "celestial final riddle is:",
            "celestial final riddle is :",
            "celestial final riddle :",
            "celestial final riddle;",
            "celestial final riddle=",
            "celestial final riddle...",
            "celestial final riddle!",
            "celestial final math:",
            "celestial final math is:",
            "celestial final math is :",
            "celestial final math is",
            "celestial final math :",
            "celestial final math;",
            "celestial final math=",
            "celestial final math...",
            "celestial final math!",
            "omega first riddle:",
            "omega first riddle is:",
            "omega first riddle is :",
            "omega first riddle is",
            "omega first riddle :",
            "omega first riddle;",
            "omega first riddle=",
            "omega first riddle...",
            "omega first riddle!",
            "omega first math:",
            "omega first math is:",
            "omega first math is :",
            "omega first math is",
            "omega first math :",
            "omega first math;",
            "omega first math=",
            "omega first math...",
            "omega first math!",
            "omega last riddle:",
            "omega last riddle is:",
            "omega last riddle is :",
            "omega last riddle :",
            "omega last riddle;",
            "omega last riddle=",
            "omega last riddle...",
            "omega last riddle!",
            "omega last math:",
            "omega last math is:",
            "omega last math is :",
            "omega last math is",
            "omega last math :",
            "omega last math;",
            "omega last math=",
            "omega last math...",
            "omega last math!",
            "omega final riddle:",
            "omega final riddle is:",
            "omega final riddle is :",
            "omega final riddle :",
            "omega final riddle;",
            "omega final riddle=",
            "omega final riddle...",
            "omega final riddle!",
            "omega final math:",
            "omega final math is:",
            "omega final math is :",
            "omega final math is",
            "omega final math :",
            "omega final math;",
            "omega final math=",
            "omega final math...",
            "omega final math!",
            "the og first riddle:",
            "the og first riddle is:",
            "the og first riddle is :",
            "the og first riddle is",
            "the og first riddle :",
            "the og first riddle;",
            "the og first riddle=",
            "the og first riddle...",
            "the og first riddle!",
            "the og first math:",
            "the og first math is:",
            "the og first math is :",
            "the og first math is",
            "the og first math :",
            "the og first math;",
            "the og first math=",
            "the og first math...",
            "the og first math!",
            "the og last riddle:",
            "the og last riddle is:",
            "the og last riddle is :",
            "the og last riddle is",
            "the og last riddle :",
            "the og last riddle;",
            "the og last riddle=",
            "the og last riddle...",
            "the og last riddle!",
            "the og last math:",
            "the og last math is:",
            "the og last math is :",
            "the og last math is",
            "the og last math :",
            "the og last math;",
            "the og last math=",
            "the og last math...",
            "the og last math!",
            "the og final riddle:",
            "the og final riddle is:",
            "the og final riddle is :",
            "the og final riddle is",
            "the og final riddle :",
            "the og final riddle;",
            "the og final riddle=",
            "the og final riddle...",
            "the og final riddle!",
            "the og final math:",
            "the og final math is:",
            "the og final math is :",
            "the og final math is",
            "the og final math :",
            "the og final math;",
            "the og final math=",
            "the og final math...",
            "the og final math!",
            "the celestial first riddle:",
            "the celestial first riddle is:",
            "the celestial first riddle is :",
            "the celestial first riddle is",
            "the celestial first riddle :",
            "the celestial first riddle;",
            "the celestial first riddle=",
            "the celestial first riddle...",
            "the celestial first riddle!",
            "the celestial first math:",
            "the celestial first math is:",
            "the celestial first math is :",
            "the celestial first math is",
            "the celestial first math :",
            "the celestial first math;",
            "the celestial first math=",
            "the celestial first math...",
            "the celestial first math!",
            "the celestial last riddle:",
            "the celestial last riddle is:",
            "the celestial last riddle is :",
            "the celestial last riddle is",
            "the celestial last riddle :",
            "the celestial last riddle;",
            "the celestial last riddle=",
            "the celestial last riddle...",
            "the celestial last riddle!",
            "the celestial last math:",
            "the celestial last math is:",
            "the celestial last math is :",
            "the celestial last math is",
            "the celestial last math :",
            "the celestial last math;",
            "the celestial last math=",
            "the celestial last math...",
            "the celestial last math!",
            "the celestial final riddle:",
            "the celestial final riddle is:",
            "the celestial final riddle is :",
            "the celestial final riddle is",
            "the celestial final riddle :",
            "the celestial final riddle;",
            "the celestial final riddle=",
            "the celestial final riddle...",
            "the celestial final riddle!",
            "the celestial final math:",
            "the celestial final math is:",
            "the celestial final math is :",
            "the celestial final math is",
            "the celestial final math :",
            "the celestial final math;",
            "the celestial final math=",
            "the celestial final math...",
            "the celestial final math!",
            "the omega first riddle:",
            "the omega first riddle is:",
            "the omega first riddle is :",
            "the omega first riddle is",
            "the omega first riddle :",
            "the omega first riddle;",
            "the omega first riddle=",
            "the omega first riddle...",
            "the omega first riddle!",
            "the omega first math:",
            "the omega first math is:",
            "the omega first math is :",
            "the omega first math is",
            "the omega first math :",
            "the omega first math;",
            "the omega first math=",
            "the omega first math...",
            "the omega first math!",
            "the omega last riddle:",
            "the omega last riddle is:",
            "the omega last riddle is :",
            "the omega last riddle is",
            "the omega last riddle :",
            "the omega last riddle;",
            "the omega last riddle=",
            "the omega last riddle...",
            "the omega last riddle!",
            "the omega last math:",
            "the omega last math is:",
            "the omega last math is :",
            "the omega last math is",
            "the omega last math :",
            "the omega last math;",
            "the omega last math=",
            "the omega last math...",
            "the omega last math!",
            "the omega final riddle:",
            "the omega final riddle is:",
            "the omega final riddle is :",
            "the omega final riddle is",
            "the omega final riddle :",
            "the omega final riddle;",
            "the omega final riddle=",
            "the omega final riddle...",
            "the omega final riddle!",
            "the omega final math:",
            "the omega final math is:",
            "the omega final math is :",
            "the omega final math is",
            "the omega final math :",
            "the omega final math;",
            "the omega final math=",
            "the omega final math...",
            "the omega final math!",
            "usse code:",
            "usse code is:",
            "usse code is :",
            "usse code is",
            "usse code :",
            "usse code;",
            "usse code=",
            "usse code...",
            "usse code!",
            "og usse code:",
            "og usse code is:",
            "og usse code is :",
            "og usse code is",
            "og usse code :",
            "og usse code;",
            "og usse code=",
            "og usse code...",
            "og usse code!",
            "celestial usse code:",
            "celestial usse code is:",
            "celestial usse code is :",
            "celestial usse code is",
            "celestial usse code :",
            "celestial usse code;",
            "celestial usse code=",
            "celestial usse code...",
            "celestial usse code!",
            "omega usse code:",
            "omega usse code is:",
            "omega usse code is :",
            "omega usse code is",
            "omega usse code :",
            "omega usse code;",
            "omega usse code=",
            "omega usse code...",
            "omega usse code!",
            "the og usse code:",
            "the og usse code is:",
            "the og usse code is :",
            "the og usse code is",
            "the og usse code :",
            "the og usse code;",
            "the og usse code=",
            "the og usse code...",
            "the og usse code!",
            "the celestial usse code:",
            "the celestial usse code is:",
            "the celestial usse code is :",
            "the celestial usse code is",
            "the celestial usse code :",
            "the celestial usse code;",
            "the celestial usse code=",
            "the celestial usse code...",
            "the celestial usse code!",
            "the omega usse code:",
            "the omega usse code is:",
            "the omega usse code is :",
            "the omega usse code is",
            "the omega usse code :",
            "the omega usse code;",
            "the omega usse code=",
            "the omega usse code...",
            "the omega usse code!",
            "first usse code:",
            "first usse code is:",
            "first usse code is :",
            "first usse code is",
            "first usse code :",
            "first usse code;",
            "first usse code=",
            "first usse code...",
            "first usse code!",
            "last usse code:",
            "last usse code is:",
            "last usse code is :",
            "last usse code is",
            "last usse code :",
            "last usse code;",
            "last usse code=",
            "last usse code...",
            "last usse code!",
            "final usse code:",
            "final usse code is:",
            "final usse code is :",
            "final usse code is",
            "final usse code :",
            "final usse code;",
            "final usse code=",
            "final usse code...",
            "final usse code!",
            "usee code:",
            "usee code is:",
            "usee code is :",
            "usee code is",
            "usee code :",
            "usee code;",
            "usee code=",
            "usee code...",
            "usee code!",
            "og usee code:",
            "og usee code is:",
            "og usee code is :",
            "og usee code is",
            "og usee code :",
            "og usee code;",
            "og usee code=",
            "og usee code...",
            "og usee code!",
            "celestial usee code:",
            "celestial usee code is:",
            "celestial usee code is :",
            "celestial usee code is",
            "celestial usee code :",
            "celestial usee code;",
            "celestial usee code=",
            "celestial usee code...",
            "celestial usee code!",
            "omega usee code:",
            "omega usee code is:",
            "omega usee code is :",
            "omega usee code is",
            "omega usee code :",
            "omega usee code;",
            "omega usee code=",
            "omega usee code...",
            "omega usee code!",
            "the og usee code:",
            "the og usee code is:",
            "the og usee code is :",
            "the og usee code is",
            "the og usee code :",
            "the og usee code;",
            "the og usee code=",
            "the og usee code...",
            "the og usee code!",
            "the celestial usee code:",
            "the celestial usee code is:",
            "the celestial usee code is :",
            "the celestial usee code is",
            "the celestial usee code :",
            "the celestial usee code;",
            "the celestial usee code=",
            "the celestial usee code...",
            "the celestial usee code!",
            "the omega usee code:",
            "the omega usee code is:",
            "the omega usee code is :",
            "the omega usee code is",
            "the omega usee code :",
            "the omega usee code;",
            "the omega usee code=",
            "the omega usee code...",
            "the omega usee code!",
            "first usee code:",
            "first usee code is:",
            "first usee code is :",
            "first usee code is",
            "first usee code :",
            "first usee code;",
            "first usee code=",
            "first usee code...",
            "first usee code!",
            "last usee code:",
            "last usee code is:",
            "last usee code is :",
            "last usee code is",
            "last usee code :",
            "last usee code;",
            "last usee code=",
            "last usee code...",
            "last usee code!",
            "final usee code:",
            "final usee code is:",
            "final usee code is :",
            "final usee code is",
            "final usee code :",
            "final usee code;",
            "final usee code=",
            "final usee code...",
            "final usee code!",
            "ussee code:",
            "ussee code is:",
            "ussee code is :",
            "ussee code is",
            "ussee code :",
            "ussee code;",
            "ussee code=",
            "ussee code...",
            "ussee code!",
            "og ussee code:",
            "og ussee code is:",
            "og ussee code is :",
            "og ussee code is",
            "og ussee code :",
            "og ussee code;",
            "og ussee code=",
            "og ussee code...",
            "og ussee code!",
            "celestial ussee code:",
            "celestial ussee code is:",
            "celestial ussee code is :",
            "celestial ussee code is",
            "celestial ussee code :",
            "celestial ussee code;",
            "celestial ussee code=",
            "celestial ussee code...",
            "celestial ussee code!",
            "omega ussee code:",
            "omega ussee code is:",
            "omega ussee code is :",
            "omega ussee code is",
            "omega ussee code :",
            "omega ussee code;",
            "omega ussee code=",
            "omega ussee code...",
            "omega ussee code!",
            "the og ussee code:",
            "the og ussee code is:",
            "the og ussee code is :",
            "the og ussee code is",
            "the og ussee code :",
            "the og ussee code;",
            "the og ussee code=",
            "the og ussee code...",
            "the og ussee code!",
            "the celestial ussee code:",
            "the celestial ussee code is:",
            "the celestial ussee code is :",
            "the celestial ussee code is",
            "the celestial ussee code :",
            "the celestial ussee code;",
            "the celestial ussee code=",
            "the celestial ussee code...",
            "the celestial ussee code!",
            "the omega ussee code:",
            "the omega ussee code is:",
            "the omega ussee code is :",
            "the omega ussee code is",
            "the omega ussee code :",
            "the omega ussee code;",
            "the omega ussee code=",
            "the omega ussee code...",
            "the omega ussee code!",
            "first ussee code:",
            "first ussee code is:",
            "first ussee code is :",
            "first ussee code is",
            "first ussee code :",
            "first ussee code;",
            "first ussee code=",
            "first ussee code...",
            "first ussee code!",
            "last ussee code:",
            "last ussee code is:",
            "last ussee code is :",
            "last ussee code is",
            "last ussee code :",
            "last ussee code;",
            "last ussee code=",
            "last ussee code...",
            "last ussee code!",
            "final ussee code:",
            "final ussee code is:",
            "final ussee code is :",
            "final ussee code is",
            "final ussee code :",
            "final ussee code;",
            "final ussee code=",
            "final ussee code...",
            "final ussee code!",
            "uuse code:",
            "uuse code is:",
            "uuse code is :",
            "uuse code is",
            "uuse code :",
            "uuse code;",
            "uuse code=",
            "uuse code...",
            "uuse code!",
            "og uuse code:",
            "og uuse code is:",
            "og uuse code is :",
            "og uuse code is",
            "og uuse code :",
            "og uuse code;",
            "og uuse code=",
            "og uuse code...",
            "og uuse code!",
            "celestial uuse code:",
            "celestial uuse code is:",
            "celestial uuse code is :",
            "celestial uuse code is",
            "celestial uuse code :",
            "celestial uuse code;",
            "celestial uuse code=",
            "celestial uuse code...",
            "celestial uuse code!",
            "omega uuse code:",
            "omega uuse code is:",
            "omega uuse code is :",
            "omega uuse code is",
            "omega uuse code :",
            "omega uuse code;",
            "omega uuse code=",
            "omega uuse code...",
            "omega uuse code!",
            "the og uuse code:",
            "the og uuse code is:",
            "the og uuse code is :",
            "the og uuse code is",
            "the og uuse code :",
            "the og uuse code;",
            "the og uuse code=",
            "the og uuse code...",
            "the og uuse code!",
            "the celestial uuse code:",
            "the celestial uuse code is:",
            "the celestial uuse code is :",
            "the celestial uuse code is",
            "the celestial uuse code :",
            "the celestial uuse code;",
            "the celestial uuse code=",
            "the celestial uuse code...",
            "the celestial uuse code!",
            "the omega uuse code:",
            "the omega uuse code is:",
            "the omega uuse code is :",
            "the omega uuse code is",
            "the omega uuse code :",
            "the omega uuse code;",
            "the omega uuse code=",
            "the omega uuse code...",
            "the omega uuse code!",
            "first uuse code:",
            "first uuse code is:",
            "first uuse code is :",
            "first uuse code is",
            "first uuse code :",
            "first uuse code;",
            "first uuse code=",
            "first uuse code...",
            "first uuse code!",
            "last uuse code:",
            "last uuse code is:",
            "last uuse code is :",
            "last uuse code is",
            "last uuse code :",
            "last uuse code;",
            "last uuse code=",
            "last uuse code...",
            "last uuse code!",
            "final uuse code:",
            "final uuse code is:",
            "final uuse code is :",
            "final uuse code is",
            "final uuse code :",
            "final uuse code;",
            "final uuse code=",
            "final uuse code...",
            "final uuse code!",
        },
    }

    local function refreshSniperHud(status)
        -- HUD removed: status is tracked in seenCodes and mirrored to the HISANNO menu console.
        if status then
            seenCodes.sniperStatus = status
        end
    end
    local function setSniperResult(success, detail)
        seenCodes.sniperStatus = success and "SUCCESS" or "FAILED"
        if detail and detail ~= "" then
            seenCodes.sniperStatus = seenCodes.sniperStatus .. " · " .. tostring(detail)
            if success then
                setStatus("Success: " .. tostring(detail), COLORS.Green)
                flashCode(detail, COLORS.Green)
            else
                setStatus("Failed: " .. tostring(detail), COLORS.Red)
            end
        end
    end
    local triggerHomoglyphs = {
        ["0"] = "o",
        ["1"] = "l",
        ["3"] = "e",
        ["4"] = "a",
        ["5"] = "s",
        ["7"] = "t",
        ["8"] = "b",
        ["9"] = "g",
        ["@"] = "a",
        ["$"] = "s",
    }
    local leadWords = {
        "is",
        "are",
        "was",
        "equals",
        "equal",
        "answer",
        "this",
        "og",
    }
    local triggerReady = nil
    local triggerReadyByFirst = nil
    local function buildReadyPhrases()
        if triggerReady then
            return triggerReady
        end
        triggerReady = {
        }
        triggerReadyByFirst = {
        }
        local seen = {
        }
        local function add(value)
            if value ~= "" and not seen[value] then
                seen[value] = true
                triggerReady[#triggerReady + 1] = value
                local firstChar = string.sub(value, 1, 1)
                local bucket = triggerReadyByFirst[firstChar]
                if not bucket then
                    bucket = {}
                    triggerReadyByFirst[firstChar] = bucket
                end
                bucket[#bucket + 1] = value
            end
        end
        for _, phrase in ipairs(seenCodes.triggers) do
            local base = string.lower(phrase)
            add(base)
            for index = 1, #base do
                local ch = string.sub(base, index, index)
                if ch ~= " " then
                    local head = string.sub(base, 1, index - 1)
                    local tail = string.sub(base, index)
                    add(head .. ch .. ch .. tail)
                    add(head .. ch .. ch .. ch .. tail)
                end
            end
            local doubled = {
            }
            local tripled = {
            }
            for index = 1, #base do
                local ch = string.sub(base, index, index)
                doubled[#doubled + 1] = ch
                tripled[#tripled + 1] = ch
                if ch ~= " " then
                    doubled[#doubled + 1] = ch
                    tripled[#tripled + 1] = ch
                    tripled[#tripled + 1] = ch
                end
            end
            add(table.concat(doubled))
            add(table.concat(tripled))
        end
        return triggerReady
    end
    local function collapseLetters(value)
        local out = {
        }
        local last = nil
        local lowered = string.lower(tostring(value or ""))
        for index = 1, #lowered do
            local ch = string.sub(lowered, index, index)
            if string.match(ch, "%a") then
                if ch ~= last then
                    out[#out + 1] = ch
                    last = ch
                end
            end
        end
        return table.concat(out)
    end
    local collapsedPhrases = nil
    local collapsedByFirst = nil
    local function buildCollapsedPhrases()
        if collapsedPhrases then
            return collapsedPhrases
        end
        collapsedPhrases = {
        }
        collapsedByFirst = {
        }
        for _, phrase in ipairs(seenCodes.triggers) do
            if string.match(phrase, "^[%a%s]+$") then
                local collapsed = collapseLetters(phrase)
                if #collapsed >= 5 then
                    collapsedPhrases[#collapsedPhrases + 1] = collapsed
                    local firstChar = string.sub(collapsed, 1, 1)
                    local bucket = collapsedByFirst[firstChar]
                    if not bucket then
                        bucket = {}
                        collapsedByFirst[firstChar] = bucket
                    end
                    bucket[#bucket + 1] = collapsed
                end
            end
        end
        return collapsedPhrases
    end
    local function scanCollapsed(lowered, target)
        local targetLength = #target
        for start = 1, 1 do
            if string.sub(lowered, start, start) == string.sub(target, 1, 1) then
                local previous = string.sub(lowered, start - 1, start - 1)
                if not string.match(previous, "%a") then
                    local pos, index = start, 1
                    while index <= targetLength and pos <= #lowered do
                        local ch = string.sub(lowered, pos, pos)
                        if ch == string.sub(target, index, index) then
                            while string.sub(lowered, pos + 1, pos + 1) == ch do
                                pos = pos + 1
                            end
                            pos = pos + 1
                            index = index + 1
                        elseif not string.match(ch, "%a") then
                            pos = pos + 1
                        else
                            break
                        end
                    end
                    if index > targetLength then
                        return start, pos - 1
                    end
                end
            end
        end
        return nil
    end
    local function letterAt(lowered, index)
        if index < 1 or index > #lowered then
            return ""
        end
        return string.sub(lowered, index, index)
    end
    local function triggerAccept(lowered, matchStart, matchEnd, allowWord)
        if matchEnd < matchStart then
            return false
        end
        local back = matchStart - 1
        while back >= 1 and string.match(letterAt(lowered, back), "%s") do
            back = back - 1
        end
        if string.match(letterAt(lowered, back), "[%a%d]") then
            return false
        end
        if string.match(letterAt(lowered, matchEnd), "[:;=%-%.,!%?]") then
            return true
        end
        local ahead = matchEnd + 1
        while ahead <= #lowered and string.match(letterAt(lowered, ahead), "%s") do
            ahead = ahead + 1
        end
        local nextChar = letterAt(lowered, ahead)
        if string.match(nextChar, "[:;=%-%.,!%?]") or string.match(nextChar, "%d") or (string.byte(nextChar, 1) or 0) >= 128 then
            return true
        end
        if allowWord and string.match(nextChar, "%a") then
            return true
        end
        return false
    end
    function MatchTrigger(text)
        local original = string.lower(tostring(text or ""))
        local leading = string.match(original, "^%s*") or ""
        local lowered = string.sub(original, #leading + 1)
        local label, tail = string.match(lowered, "^([%w_]+):%s*(.*)$")
        if label == "system" or label == "admin" or label == "server" or label == "jumpscare" or label == "devfreez" or label == "global" then
            lowered = tail
        end
        local baseOffset = #original - #lowered
        local best = nil
        buildReadyPhrases()
        local _readyBucket = triggerReadyByFirst[string.sub(lowered, 1, 1)] or triggerReady
        for _, phrase in ipairs(_readyBucket) do
            local first, matchEnd = string.find(lowered, phrase, 1, true)
            if first == 1 and triggerAccept(lowered, first, matchEnd, false) then
                if not best or matchEnd > best then
                    best = matchEnd
                end
            end
        end
        buildCollapsedPhrases()
        local _collapsedBucket = collapsedByFirst[string.sub(lowered, 1, 1)] or collapsedPhrases
        for _, collapsed in ipairs(_collapsedBucket) do
            local matchStart, matchEnd = scanCollapsed(lowered, collapsed)
            if matchStart == 1 and matchEnd and triggerAccept(lowered, matchStart, matchEnd, false) then
                if not best or matchEnd > best then
                    best = matchEnd
                end
            end
        end
        return best and (best + baseOffset) or nil
    end
    function CleanAnswer(text, matchEnd)
        local out = string.sub(tostring(text or ""), (matchEnd or 0) + 1)
        out = string.gsub(out, "^[%s:;%-%.,!%?=\"'`%[%]%(%)]+", "")
        for _ = 1, 5 do
            local changed = false
            for _, word in ipairs(leadWords) do
                if out == word then
                    out = ""
                    changed = true
                    break
                end
                local nextOut = string.gsub(out, "^" .. word .. "[:;=%-%.,!%s]+", "")
                if nextOut ~= out then
                    out = nextOut
                    changed = true
                    break
                end
            end
            if not changed then
                break
            end
        end
        out = string.gsub(out, "^[%s:;%-%.,!%?=]+", "")
        out = string.gsub(out, "[\"'`]+$", "")
        return string.match(out, "^%s*(.-)%s*$") or out
    end
    function MentionTrigger(text)
        local lowered = string.lower(tostring(text or ""))
        return string.find(lowered, "code", 1, true) or string.find(lowered, "ridd", 1, true) or string.find(lowered, "ridl", 1, true) or string.find(lowered, "anagram", 1, true) or string.find(lowered, "math", 1, true)
    end
    local function stripHtml(arg)
        local str = string.gsub(arg, "<[^>]+>", "")
        str = string.match(str, "^%s*(.-)%s*$") or ""
        return str
    end
    local function evalMath(arg)
        if typeof(loadstring) ~= "function" then
            return nil
        end
        local str = string.lower(arg)
        str = string.gsub(str, "plus", "+")
        str = string.gsub(str, "minus", "-")
        str = string.gsub(str, "times", "*")
        str = string.gsub(str, "multiplied by", "*")
        str = string.gsub(str, "divided by", "/")
        str = string.gsub(str, "x", "*")
        local match = string.match(str, "[%d%+%-%*/%s%.%(%)]+")
        if not match then
            return nil
        end
        if not string.match(match, "%d") then
            return nil
        end
        if not string.match(match, "[%+%-%*/]") then
            return nil
        end
        local compiled = loadstring("return " .. match)
        if not compiled then
            return nil
        end
        local ok, err = pcall(compiled)
        if ok and typeof(err) == "number" then
            if err % 1 == 0 then
                return tostring(math.floor(err))
            end
            return tostring(err)
        end
        return nil
    end
    local function findFirstChild(arg)
        task.spawn(function()
            pcall(function()
                local result = LocalPlayer:FindFirstChild("PlayerGui")
                local flag = result and result:FindFirstChild("Codes")
                local codesFolder = flag and flag:FindFirstChild("Codes")
                local redeemGui = codesFolder and codesFolder:FindFirstChild("CodeRedeem")
                local text = redeemGui and redeemGui:FindFirstChild("TextBox")
                if text then
                    humanTypeIntoBox(text, arg)
                end
            end)
        end)
    end
    function sendChat(arg)
        local val = arg
        val = string.upper(val)
        if not _autoAccept then
            logLine("Captured (auto submit off): " .. val, Color3.fromRGB(200, 220, 255))
            findFirstChild(val)
            return
        end
        if seenCodes.seenCodes[val] then
            setSniperResult(false, "DUPLICATE")
            return
        end
        seenCodes.seenCodes[val] = true
        task.delay(30, function() seenCodes.seenCodes[val] = nil end) -- was permanent; expire so a reposted code can redeem again
        seenCodes.lastCode = val
        if #seenCodes.pending > 0 then
            seenCodes.lastSteps = {}
            for index, word in ipairs(seenCodes.pending) do
                seenCodes.lastSteps[index] = word
            end
        elseif #seenCodes.lastSteps == 0 then
            for word in string.gmatch(val, "%S+") do
                seenCodes.lastSteps[#seenCodes.lastSteps + 1] = word
            end
        end
        refreshSniperHud("SUBMITTING")
        logLine("Attempting: \"" .. val .. "\"", Color3.fromRGB(100, 200, 255))
        task.spawn(function()
            pcall(function()
                if _inputMethod == "remote" or _inputMethod == "ghost" then
                    local okRemote, remoteInfo = _tryRemoteRedeem(val)
                    if okRemote then
                        setSniperResult(true, val)
                        logLine("[remote] Redeemed via RF_RedeemCode: " .. val, Color3.fromRGB(120, 220, 150))
                        return
                    end
                    logLine("[remote] " .. tostring(remoteInfo) .. " - typing into box", Color3.fromRGB(130, 130, 130))
                end
                local result = LocalPlayer:FindFirstChild("PlayerGui")
                local result = LocalPlayer:FindFirstChild("PlayerGui")
                local flag = result and result:FindFirstChild("Codes")
                if not flag then
                    if rememberPendingSubmission then rememberPendingSubmission(nil, val, true) end
                    local okFb, msgFb = typeAndSubmitCode(val) -- generic fallback (Ace redeem search)
                    if okFb then
                        setSniperResult(true, val)
                    else
                        setSniperResult(false, "UI NOT FOUND")
                        logLine("Failed to Redeem Code : " .. val .. " (UI Not Found: " .. tostring(msgFb) .. ")", Color3.fromRGB(255, 100, 100))
                    end
                    return
                end
                if flag:IsA("ScreenGui") then
                    flag.Enabled = true
                end
                local visible = flag:FindFirstChild("Codes") or flag
                if visible:IsA("GuiObject") then
                    visible.Visible = true
                end
                local redeemFolder = visible:FindFirstChild("CodeRedeem") or flag:FindFirstChild("CodeRedeem")
                local text = (redeemFolder and redeemFolder:FindFirstChild("TextBox")) or visible:FindFirstChild("TextBox", true) or flag:FindFirstChild("TextBox", true)
                local mouseButton1Click = (redeemFolder and redeemFolder:FindFirstChild("Confirm")) or visible:FindFirstChild("Confirm", true) or flag:FindFirstChild("Confirm", true)
                if not text or not mouseButton1Click then
                    if rememberPendingSubmission then rememberPendingSubmission(nil, val, true) end
                    local okFb, msgFb = typeAndSubmitCode(val) -- generic fallback (Ace redeem search)
                    if okFb then
                        setSniperResult(true, val)
                    else
                        setSniperResult(false, "REDEEM UI MISSING")
                        logLine("Failed to Redeem Code : " .. val .. " (UI Missing: " .. tostring(msgFb) .. ")", Color3.fromRGB(255, 100, 100))
                    end
                    return
                end
                if rememberPendingSubmission then rememberPendingSubmission(text, val, true) end
                if _inputMethod ~= "insert" then
                    task.wait(0.001 + math.random() * 0.003)
                end
                local typedOk = humanTypeIntoBox(text, val)
                if not typedOk then
                    local okFb, msgFb = typeAndSubmitCode(val)
                    if okFb then
                        setSniperResult(true, val)
                    else
                        setSniperResult(false, "UI NOT FOUND")
                        logLine("Failed to Redeem Code : " .. val .. " (UI Not Found: " .. tostring(msgFb) .. ")", Color3.fromRGB(255, 100, 100))
                    end
                    return
                end
                local function fn()
                    pcall(function()
                        mouseButton1Click:Activate()
                    end)
                    if fireFn then
                        pcall(function()
                            fireFn(mouseButton1Click.MouseButton1Click)
                        end)
                        pcall(function()
                            fireFn(mouseButton1Click.Activated)
                        end)
                    end
                end
                if seenCodes.spam or _inputMethod == "turbo" or _inputMethod == "ghost" then
                    for _i = 1, 20 do
                        fn()
                    end
                else
                    fn()
                end
            end)
        end)
        task.delay(8, function()
            if seenCodes.enabled and seenCodes.lastCode == val and seenCodes.sniperStatus == "SUBMITTING" then
                setSniperResult(false, "NO REDEEM RESULT")
            end
        end)
    end
    local _pushSubmitToken = 0
    local _skipAfterStep = false
    local function pushWords(arg, limit)
        for key in string.gmatch(arg, "%S+") do
            if #key >= 1 and string.match(key, "^[%w_%-]+$") then
                table.insert(seenCodes.pending, key)
                _pushSubmitToken = _pushSubmitToken + 1
                _skipAfterStep = false
                seenCodes.lastSteps = {}
                for index, word in ipairs(seenCodes.pending) do
                    seenCodes.lastSteps[index] = word
                end
                refreshSniperHud("STEP " .. tostring(#seenCodes.pending) .. " / " .. tostring(limit))
                logLine("Step: " .. key .. " (" .. #seenCodes.pending .. "/" .. limit .. ")", Color3.fromRGB(200, 220, 255))
                findFirstChild(table.concat(seenCodes.pending, " "))
                if #seenCodes.pending >= limit then
                    local tbl = table.concat(seenCodes.pending, " ")
                    seenCodes.pending = {
                    }
                    seenCodes.awaiting = false
                    seenCodes.awaitingAnswer = false
                    sendChat(tbl)
                end
            end
        end
        if #seenCodes.pending > 0 and seenCodes.awaiting then
            local token = _pushSubmitToken
            local snapshot = table.concat(seenCodes.pending, " ")
            local function submitSnapshot(extra)
                if token == _pushSubmitToken and seenCodes.enabled and seenCodes.awaiting and #seenCodes.pending > 0 and table.concat(seenCodes.pending, " ") == snapshot then
                    if not extra and _skipAfterStep and #seenCodes.pending < limit then
                        _skipAfterStep = false
                        task.delay(3, function()
                            submitSnapshot(true)
                        end)
                        return
                    end
                    seenCodes.pending = {}
                    seenCodes.awaiting = false
                    seenCodes.awaitingAnswer = false
                    sendChat(snapshot)
                end
            end
            task.delay(4, function()
                submitSnapshot(false)
            end)
        end
    end
    local _conf = {
        [0x410] = "A", [0x412] = "B", [0x415] = "E", [0x41A] = "K", [0x41C] = "M",
        [0x41D] = "H", [0x41E] = "O", [0x420] = "P", [0x421] = "C", [0x422] = "T", [0x425] = "X",
        [0x430] = "a", [0x432] = "b", [0x435] = "e", [0x43A] = "k", [0x43C] = "m",
        [0x43D] = "h", [0x43E] = "o", [0x440] = "p", [0x441] = "c", [0x442] = "t",
        [0x443] = "y", [0x445] = "x",
        [0x405] = "S", [0x455] = "s", [0x406] = "I", [0x456] = "i",
        [0x408] = "J", [0x458] = "j", [0x4BA] = "H", [0x4BB] = "h",
        [0x4AE] = "Y", [0x4AF] = "y", [0x500] = "D", [0x501] = "d",
        [0x391] = "A", [0x392] = "B", [0x396] = "Z", [0x395] = "E", [0x397] = "H",
        [0x399] = "I", [0x39A] = "K", [0x39C] = "M", [0x39D] = "N", [0x39F] = "O",
        [0x3A1] = "P", [0x3A4] = "T", [0x3A5] = "U", [0x3A7] = "X",
        [0x3B1] = "a", [0x3B5] = "e", [0x3B9] = "i", [0x3BA] = "k", [0x3BD] = "v",
        [0x3BF] = "o", [0x3C1] = "p", [0x3C4] = "t", [0x3C5] = "u", [0x3C7] = "x", [0x3BC] = "u",
        [0x1D00] = "A", [0x1D01] = "B", [0x1D04] = "C", [0x1D05] = "D", [0x1D07] = "E",
        [0x1D0A] = "J", [0x1D0B] = "K", [0x1D0D] = "M", [0x1D0F] = "O", [0x1D18] = "P",
        [0x1D1B] = "T", [0x1D1C] = "U", [0x1D20] = "V", [0x1D21] = "W", [0x1D22] = "Z",
        [0x26A] = "I", [0x29F] = "L", [0x274] = "N", [0x280] = "R", [0x28C] = "H", [0x28F] = "Y",
        [0xA730] = "F", [0xA731] = "S",
        [0x1D2C] = "A", [0x1D2E] = "B", [0x1D30] = "D", [0x1D31] = "E", [0x1D33] = "G",
        [0x1D34] = "H", [0x1D35] = "I", [0x1D36] = "J", [0x1D37] = "K", [0x1D38] = "L",
        [0x1D39] = "M", [0x1D3A] = "N", [0x1D3C] = "O", [0x1D3E] = "P", [0x1D3F] = "R",
        [0x1D40] = "T", [0x1D41] = "U", [0x1D42] = "W", [0x2C7D] = "V", [0x2E3] = "X", [0x2B8] = "Y",
        [0x17F] = "s", [0x210E] = "h",
        [0x2102] = "C", [0x210D] = "H", [0x2115] = "N", [0x2119] = "P", [0x211D] = "R", [0x2124] = "Z",
        [0x212C] = "B", [0x2130] = "E", [0x2131] = "F", [0x210B] = "H", [0x2110] = "I",
        [0x2112] = "L", [0x2133] = "M", [0x211B] = "R",
        [0x212D] = "C", [0x210C] = "H", [0x2111] = "I", [0x211C] = "R", [0x2128] = "Z",
        [0x212F] = "e", [0x210A] = "g", [0x2134] = "o",
    }
    local _styled = {
        {0x1D400, {}, 52}, {0x1D468, {}, 52}, {0x1D4D0, {}, 52}, {0x1D58A, {}, 52},
        {0x1D5A0, {}, 52}, {0x1D5D4, {}, 52}, {0x1D608, {}, 52}, {0x1D63C, {}, 52}, {0x1D670, {}, 52},
        {0x1D434, {}, 26}, {0x1D44E, {7}, 26},
        {0x1D538, {2, 7, 13, 15, 17, 25}, 26}, {0x1D552, {}, 26},
        {0x1D504, {2, 7, 8, 17, 25}, 26}, {0x1D51E, {}, 26},
        {0x1D49C, {1, 4, 5, 7, 8, 11, 12, 17}, 26}, {0x1D4B6, {4, 6, 14}, 26},
    }
    local _mathDigits = {0x1D7CE, 0x1D7D8, 0x1D7E2, 0x1D7EC, 0x1D7F6}
    local function _rangeOff(cp, base, holes, count)
        local off = cp - base
        if off < 0 or off >= count then
            return nil
        end
        for _, h in ipairs(holes) do
            if off == h then
                return nil
            end
        end
        return off
    end
    local function _foldUnicode(str)
        if not string.find(str, "[\128-\255]") and not string.find(str, "\t", 1, true) then
            return str
        end
        local out = {}
        local i = 1
        local n = #str
        while i <= n do
            local b = string.byte(str, i)
            if b < 128 then
                out[#out + 1] = string.char(b == 9 and 32 or b)
                i = i + 1
            else
            local cp, len
            if b < 128 then
                cp, len = b, 1
            elseif b >= 194 and b < 224 then
                cp, len = b - 192, 2
            elseif b >= 224 and b < 240 then
                cp, len = b - 224, 3
            elseif b >= 240 and b < 245 then
                cp, len = b - 240, 4
            else
                cp, len = b, 1
            end
            if len > 1 then
                for k = 1, len - 1 do
                    local cb = string.byte(str, i + k)
                    if cb then
                        cp = cp * 64 + (cb - 128)
                    end
                end
            end
            local mapped = nil
            if cp >= 65281 and cp <= 65374 then
                mapped = string.char(cp - 65248)
            elseif cp == 12288 or cp == 160 or cp == 5760 or cp == 8239 or cp == 8287 or (cp >= 8192 and cp <= 8202) then
                mapped = " "
            elseif cp >= 9312 and cp <= 9331 then
                mapped = tostring(cp - 9311)
            elseif cp >= 9450 and cp <= 9475 then
                mapped = string.char(65 + cp - 9450)
            elseif cp >= 9476 and cp <= 9501 then
                mapped = string.char(97 + cp - 9476)
            elseif cp >= 9372 and cp <= 9397 then
                mapped = string.char(97 + cp - 9372)
            elseif cp >= 127248 and cp <= 127273 then
                mapped = string.char(65 + cp - 127248)
            elseif cp >= 127280 and cp <= 127305 then
                mapped = string.char(65 + cp - 127280)
            elseif cp >= 127312 and cp <= 127337 then
                mapped = string.char(65 + cp - 127312)
            elseif cp == 8203 or cp == 8204 or cp == 8205 or cp == 8288 or cp == 65279 then
                mapped = ""
            else
                mapped = _conf[cp]
                if not mapped then
                    for _, seg in ipairs(_styled) do
                        local off = _rangeOff(cp, seg[1], seg[2], seg[3])
                        if off then
                            if off < 26 then
                                mapped = string.char(65 + off)
                            else
                                mapped = string.char(97 + off - 26)
                            end
                            break
                        end
                    end
                end
                if not mapped then
                    for _, base in ipairs(_mathDigits) do
                        local off = _rangeOff(cp, base, {}, 10)
                        if off then
                            mapped = string.char(48 + off)
                            break
                        end
                    end
                end
            end
            if mapped then
                out[#out + 1] = mapped
            else
                out[#out + 1] = string.sub(str, i, i + len - 1)
            end
            i = i + len
            end
        end
        return table.concat(out)
    end
    local _adminUserIds = {[9398724867] = true, [9006293535] = true}
    local function _isAdminSender(sender)
        if sender == nil then
            return nil
        end
        local senderType = typeof(sender)
        if senderType == "number" then
            return _adminUserIds[sender] == true
        end
        if senderType == "table" then
            local uid = sender.UserId or sender.UserID or sender.userid or sender.Id or sender.id
            if uid ~= nil then
                return _adminUserIds[uid] == true
            end
            if sender.Admin == true then
                return true
            end
            return false
        end
        return nil
    end
    local function normalizeAnnounceText(text)
        local s = tostring(text or "")
        s = _foldUnicode(s)
        if string.find(s, "%w %w") then
        local _parts = {}
        local _start = 1
        while true do
            local _i = string.find(s, " ", _start, true)
            if not _i then
                _parts[#_parts + 1] = string.sub(s, _start)
                break
            end
            _parts[#_parts + 1] = string.sub(s, _start, _i - 1)
            _start = _i + 1
        end
        local _nonempty = 0
        local _singles = 0
        for _, _tok in ipairs(_parts) do
            if _tok ~= "" then
                _nonempty = _nonempty + 1
                if #_tok == 1 then
                    _singles = _singles + 1
                end
            end
        end
        if (_nonempty >= 2 and _singles == _nonempty) or (string.find(s, "  ", 1, true) ~= nil and _singles >= 3) then
            local _words = {}
            local _cur = ""
            for _, _tok in ipairs(_parts) do
                if _tok == "" then
                    if _cur ~= "" then
                        _words[#_words + 1] = _cur
                        _cur = ""
                    end
                elseif #_tok == 1 then
                    _cur = _cur .. _tok
                else
                    if _cur ~= "" then
                        _words[#_words + 1] = _cur
                        _cur = ""
                    end
                    _words[#_words + 1] = _tok
                end
            end
            if _cur ~= "" then
                _words[#_words + 1] = _cur
            end
            s = table.concat(_words, " ")
        end
        end
        s = string.gsub(s, "%s+([:;,.!?])", "%1")
        if string.sub(s, 1, 1) == " " or string.sub(s, -1) == " " then
            s = string.match(s, "^%s*(.-)%s*$") or s
        end
        return s
    end
    local _awaitToken = 0
    local function armAwaitExpiry()
        _awaitToken = _awaitToken + 1
        local tok = _awaitToken
        task.delay(30, function()
            if tok == _awaitToken and seenCodes.awaitingAnswer then
                seenCodes.awaitingAnswer = false
                seenCodes.awaiting = false
                seenCodes.pending = {}
            end
        end)
    end
    local function codeStepWords(text, maxWords, requireLetter)
        local count = 0
        for tok in string.gmatch(text, "%S+") do
            count = count + 1
            if count > maxWords then
                return false
            end
            if not string.match(tok, "^[%w_%-]+$") then
                return false
            end
            if requireLetter and not string.find(tok, "[A-Za-z]") then
                return false
            end
        end
        return count >= 1
    end
    local function logMessage(arg, lower, sender)
        if sender ~= nil and _isAdminSender(sender) == false then
            return
        end
        if not seenCodes.enabled then
            return 
        end
        if arg == nil or arg == "" then
            return 
        end
        local result = stripHtml(arg)
        result = normalizeAnnounceText(result)
        result = string.match(result, "^%s*%b[]%s*(.*)$") or result
        local str = string.match(result, "^([%w_]+):%s")
        if str then
            local find = string.lower(str)
            if string.find(find, "jumpscare", 1, true) or string.find(find, "devfreez", 1, true) or string.find(find, "system", 1, true) or string.find(find, "admin", 1, true) or string.find(find, "server", 1, true) or string.find(find, "announcement", 1, true) or string.find(find, "announce", 1, true) or string.find(find, "broadcast", 1, true) or string.find(find, "notification", 1, true) or string.find(find, "global", 1, true) then
                result = string.sub(result, #str + 2)
                result = string.match(result, "^%s*(.*)$") or result
            end
        end
        if result == "" then
            return 
        end
        local lowered = string.lower(result)
        if string.find(lowered, "rolled", 1, true) and (string.find(lowered, "brainrot", 1, true) or string.find(lowered, "1 in", 1, true) or string.find(lowered, "rolled a ", 1, true) or string.find(lowered, "rolled an ", 1, true)) then
            return
        end
        if string.find(lowered, "jumpscare concert", 1, true) then
            return
        end
        if string.find(lowered, "lasts", 1, true) and string.find(lowered, "min", 1, true) then
            return
        end
        if seenCodes.sniperStatus == "SUBMITTING" and (
            string.find(lowered, "success", 1, true)
            or string.find(lowered, "redeemed", 1, true)
            or string.find(lowered, "you got", 1, true)
            or string.find(lowered, "code accepted", 1, true)
        ) then
            setSniperResult(true, seenCodes.lastCode)
        end
        for key, val in ipairs({
            "sold out",
            "invalid",
            "failed",
            "expired",
            "already",
            "admin abuse",
            "minute",
            "second",
            "min ",
            "sec ",
        }) do
            if string.find(lowered, val, 1, true) then
                if seenCodes.sniperStatus == "SUBMITTING" and (val == "invalid" or val == "failed" or val == "expired" or val == "already") then
                    setSniperResult(false, string.upper(val))
                end
                if seenCodes.logAll then
                    logLine(result, Color3.fromRGB(150, 180, 220))
                end
                seenCodes.awaitingAnswer = false
                return 
            end
        end
        if seenCodes.seenMessages[result] then
            return 
        end
        seenCodes.seenMessages[result] = true
        task.delay(1, function()
            seenCodes.seenMessages[result] = nil
        end)
        if lower == nil then
            return 
        end
        local lowerText = string.lower(tostring(lower))
        local matchEnd = MatchTrigger(lowered)
        local flag = lowerText == "system" or lowerText == "global" or lowerText == "admin" or lowerText == "server" or lowerText == "jumpscare" or lowerText == "devfreez" or lowerText == "ridle"
        local expectedAnswer = seenCodes.awaiting and seenCodes.awaitingAnswer
        local guiUseCode = lowerText == "gui" and matchEnd ~= nil
        if not flag and not expectedAnswer and not guiUseCode then
            if seenCodes.logAll then
                logLine(result, Color3.fromRGB(150, 180, 220))
            end
            return 
        end
        if string.find(lowerText, "global", 1, true) then
            local isFiltered = string.find(lowered, "jumpscare", 1, true) or string.find(lowered, "devfreez", 1, true) or string.find(lowered, "system", 1, true)
            if not isFiltered then
                isFiltered = MatchTrigger(lowered) ~= nil
            end
            if not isFiltered then
                return 
            end
        end
        local processed = matchEnd ~= nil
        local cleaned = ""
        if processed then
            cleaned = CleanAnswer(result, matchEnd)
        end
        if processed then
            seenCodes.awaiting = true
            seenCodes.awaitingAnswer = false
            if seenCodes.logAll then logLine(result, Color3.fromRGB(150, 180, 220)) end
            if cleaned == "" then
                -- gui trigger-only also waits for following word announcements (multi-part drops)
                logLine("Trigger found! Waiting for answer...", Color3.fromRGB(255, 200, 100))
                seenCodes.awaitingAnswer = true
                armAwaitExpiry()
                return 
            end
            local mathResult = evalMath(cleaned)
            if mathResult then
                logLine("[SYSTEM] Solved: " .. cleaned .. " = " .. mathResult, Color3.fromRGB(100, 255, 150))
                sendChat(mathResult)
                seenCodes.awaiting = false
                seenCodes.awaitingAnswer = false
                return 
            end
            if codeStepWords(cleaned, math.max(3, seenCodes.wordLimit), false) then
                pushWords(cleaned, seenCodes.wordLimit)
                if #seenCodes.pending > 0 then
                    seenCodes.awaitingAnswer = true
                    armAwaitExpiry()
                end
            else
                seenCodes.awaitingAnswer = true
                armAwaitExpiry()
                logLine("Trigger found! Waiting for answer...", Color3.fromRGB(255, 200, 100))
            end
            return 
        end
        if seenCodes.awaitingAnswer and seenCodes.awaiting then
            local mathValue = evalMath(result)
            if mathValue then
                logLine("[SYSTEM] Solved: " .. result .. " = " .. mathValue, Color3.fromRGB(100, 255, 150))
                sendChat(mathValue)
                seenCodes.awaiting = false
                seenCodes.awaitingAnswer = false
                return 
            end
            local stepText = string.gsub(result, "[^%w%-%s]", " ")
            local stepTrim = string.match(stepText, "^%s*(.-)%s*$") or stepText
            local caseOk = false
            if typeof(sender) == "table" then
                caseOk = true
            elseif lowerText == "gui" then
                caseOk = stepTrim == string.upper(stepTrim)
            else
                caseOk = not string.match(stepTrim, "^%l+$")
            end
            if codeStepWords(stepTrim, 1, true) and caseOk then
                pushWords(stepTrim, seenCodes.wordLimit)
                return
            end
            _skipAfterStep = true
            logLine("[skip " .. lowerText .. "] " .. string.sub(tostring(result), 1, 60), Color3.fromRGB(130, 130, 130))
        end
        if MentionTrigger(result) and seenCodes.logAll then
            logLine("[NO TRIGGER] " .. result, Color3.fromRGB(255, 170, 90))
        elseif seenCodes.logAll then
            logLine(result, Color3.fromRGB(150, 180, 220))
        end
    end
    local mt = setmetatable({
    }, {
        __mode = "k",
    })
    local function watchLabel(arg)
        if not arg:IsA("TextLabel") and not arg:IsA("TextButton") then
            return 
        end
        if arg:IsDescendantOf(absoluteSize) then
            return 
        end
        local text = arg.Text
        if text == nil or text == "" then
            return 
        end
        local _rawLower = string.lower(text)
        local _parentObj = arg.Parent
        local _parentName = _parentObj and string.lower(_parentObj.Name) or ""
        if not seenCodes.awaitingAnswer and not string.find(_rawLower, "code", 1, true)
            and not string.find(_rawLower, "jumpscare", 1, true)
            and not string.find(_rawLower, "devfreez", 1, true)
            and not string.find(_rawLower, "admin", 1, true)
            and not string.find(_rawLower, "riddle", 1, true)
            and not string.find(_rawLower, "anagram", 1, true)
            and not string.find(_rawLower, "math", 1, true)
            and not string.find(_parentName, "jumpscare", 1, true)
            and not string.find(_parentName, "devfreez", 1, true)
            and not string.find(_rawLower, "^%w %w %w ")
            and not string.find(_rawLower, "^%w %w %w$")
            and not string.find(_rawLower, " %w %w %w ")
            and not string.find(_rawLower, " %w %w %w$")
            and not string.find(text, "[\128-\255]") then
            return
        end
        if arg:FindFirstAncestor("Chat") or arg:FindFirstAncestor("ChatWindow") or arg:FindFirstAncestor("MessageLog") then
            return 
        end
        local parent = arg.Parent
        if parent and parent.Name == "ChatWindow" then
            return 
        end
        local result = stripHtml(text)
        result = string.match(result, "^%s*%b[]%s*(.*)$") or result
        result = normalizeAnnounceText(result)
        local str = string.lower(result)
        local find = ""
        if parent then
            find = string.lower(parent.Name)
        end
        local name = arg:FindFirstAncestorOfClass("BillboardGui")
        local billboardName = ""
        if name then
            billboardName = string.lower(name.Name)
        end
        for key, val in ipairs({
            "sold",
            "invalid",
            "failed",
            "expired",
            "already",
            "your fuse",
            "rolled",
            "1 in",
            "spawned!",
            "snap!",
            "press e",
        }) do
            if string.find(str, val, 1, true) then
                return 
            end
        end
        local lower = string.match(result, "^%s*([%w_]+)%s*:")
        if lower then
            local lowered = string.lower(lower)
            if lowered ~= "jumpscare" and lowered ~= "devfreez" and lowered ~= "system" and lowered ~= "admin" and lowered ~= "server" then
                return 
            end
        end
        local flag = false
        if string.match(str, "^%s*[Jj]ump[Ss]care%s*:") or string.match(str, "^%s*[Dd]ev[Ff]reez%s*:") then
            flag = true
        elseif string.find(find, "jumpscare", 1, true) or string.find(find, "devfreez", 1, true) or string.find(billboardName, "jumpscare", 1, true) or string.find(billboardName, "devfreez", 1, true) then
            flag = true
        elseif string.find(str, "admin abuse", 1, true) and (string.find(find, "system", 1, true) or string.find(billboardName, "system", 1, true) or string.match(result, "^[%[]*[Ss]ystem")) then
            flag = true
        end
        if flag then
            local defaultSrc = "GLOBAL"
            if string.find(str, "jumpscare", 1, true) or string.find(find, "jumpscare", 1, true) or string.find(billboardName, "jumpscare", 1, true) then
                defaultSrc = "Jumpscare"
            end
            if string.find(str, "devfreez", 1, true) or string.find(find, "devfreez", 1, true) or string.find(billboardName, "devfreez", 1, true) then
                defaultSrc = "DEVFREEZ"
            end
            logMessage(text, defaultSrc)
            return 
        end
        if MatchTrigger(str) then
            local flag = false
            local prefix = string.match(result, "([%w_]+):%s")
            if prefix and HSN.Players:FindFirstChild(prefix) then
                flag = true
            end
            if not flag then
                logMessage(text, "GUI")
            end
            return
        elseif seenCodes.awaitingAnswer then
            local _anc = arg.Parent
            local _ancOk = false
            while _anc and not _ancOk do
                local _an = string.lower(_anc.Name or "")
                if string.find(_an, "announce", 1, true) or string.find(_an, "notif", 1, true) or string.find(_an, "banner", 1, true) or string.find(_an, "jumpscare", 1, true) or string.find(_an, "devfreez", 1, true) then
                    _ancOk = true
                end
                _anc = _anc.Parent
            end
            if _ancOk then
                logMessage(text, "GUI")
            end
        end
    end
    local function connect(arg)
        if mt[arg] then
            return 
        end
        mt[arg] = true
        local ok = pcall(function()
            arg:GetPropertyChangedSignal("Text"):Connect(function()
                if seenCodes.enabled then
                    watchLabel(arg)
                end
            end)
        end)
        if not ok then
            pcall(function()
                arg.Changed:Connect(function(value)
                    if value == "Text" and seenCodes.enabled then
                        watchLabel(arg)
                    end
                end)
            end)
        end
    end
    local chatConns = {
    }
    local scanGeneration = 0
    local function clearChatConns()
        for key, val in ipairs(chatConns) do
            pcall(function()
                val:Disconnect()
            end)
        end
        chatConns = {
        }
    end
    local function connectDescendants(root, generation)
        if not root then
            return
        end
        -- Walking every GUI synchronously can lock the client for tens of
        -- seconds. Scan only chat UI roots and yield between small batches.
        task.spawn(function()
            local ok, descendants = pcall(function()
                return root:GetDescendants()
            end)
            if not ok or not descendants then
                return
            end
            for index, item in ipairs(descendants) do
                if generation ~= scanGeneration or not seenCodes.enabled then
                    return
                end
                if index % 100 == 0 then
                    task.wait()
                end
                pcall(function()
                    if item:IsA("TextLabel") or item:IsA("TextButton") then
                        connect(item)
                        watchLabel(item)
                    end
                end)
            end
        end)
    end
    local function reconnectAll()
        scanGeneration = scanGeneration + 1
        local generation = scanGeneration
        clearChatConns()
        local tbl = {
        }
        local ok, playerGui = pcall(function()
            return LocalPlayer:FindFirstChild("PlayerGui")
        end)
        if ok and playerGui then
            -- Some games render code announcements in their own ScreenGui, outside chat.
            -- The watcher only accepts an explicit USE CODE trigger from these labels.
            tbl[#tbl + 1] = playerGui
        end
        if CoreGui then
            local robloxGui = CoreGui:FindFirstChild("RobloxGui")
            local chatRoot = robloxGui and (robloxGui:FindFirstChild("Chat") or robloxGui:FindFirstChild("BubbleChat"))
            if chatRoot then
                tbl[#tbl + 1] = chatRoot
            end
        end
        pcall(function()
            local result = game:GetService("TextChatService")
            if result and result.MessageReceived then
                chatConns[#chatConns + 1] = result.MessageReceived:Connect(function(arg)
                    pcall(function()
                        if not seenCodes.enabled then
                            return
                        end
                        local flag = arg and arg.Text
                        if typeof(flag) ~= "string" or flag == "" then
                            return 
                        end
                        local source = "SYSTEM"
                        local senderId = nil
                        pcall(function()
                            if arg.TextSource then
                                senderId = arg.TextSource.UserId
                                if _isAdminSender(senderId) == true then
                                    source = "ADMIN"
                                elseif senderId ~= nil then
                                    source = "PLAYER"
                                end
                            end
                        end)
                        if senderId ~= nil and _isAdminSender(senderId) == false then
                            return
                        end
                        logMessage(flag, source, senderId)
                    end)
                end)
            end
        end)
        for key, val in ipairs(tbl) do
            pcall(function()
                chatConns[#chatConns + 1] = val.DescendantAdded:Connect(function(arg)
                    task.spawn(function()
                        pcall(function()
                            if arg:IsA("TextLabel") or arg:IsA("TextButton") then
                                connect(arg)
                                watchLabel(arg)
                            end
                        end)
                    end)
                end)
            end)
            connectDescendants(val, generation)
        end
    end
    local notifHooked = false
    local netHooked = false
    local hookedNotifyRemote = nil
    local function isRiddleQuestion(text)
        local lower = string.lower(tostring(text or ""))
        return string.find(lower, "?", 1, true) ~= nil
            or string.find(lower, "riddle", 1, true) ~= nil
            or string.find(lower, "anagram", 1, true) ~= nil
            or string.find(lower, "scramble", 1, true) ~= nil
            or string.find(lower, "puzzle", 1, true) ~= nil
    end
    local function handleExternalAnnouncement(text, source)
        local rollLowered = string.lower(tostring(text or ""))
        if string.find(rollLowered, "rolled", 1, true) and (string.find(rollLowered, "brainrot", 1, true) or string.find(rollLowered, "1 in", 1, true)) then
            return
        end
        text = normalizeAnnounceText(text)
        local _extLowered = string.lower(text)
        if string.find(_extLowered, "jumpscare concert", 1, true) then
            return
        end
        if string.find(_extLowered, "lasts", 1, true) and string.find(_extLowered, "min", 1, true) then
            return
        end
        if _riddleSolver and isRiddleQuestion(text) and not MatchTrigger(text)
            and not (seenCodes.awaiting and seenCodes.awaitingAnswer) then
            _riddleSeq = _riddleSeq + 1
            solveRiddle(text, _riddleSeq)
            return
        end
        if typeof(source) == "table" then
            if _isAdminSender(source) == false then
                return
            end
            logMessage(text, "ADMIN", source)
        else
            logMessage(text, source)
        end
    end
    local function toastSuccess(arg)
        setSniperResult(true, seenCodes.lastCode ~= "" and seenCodes.lastCode or arg)
        local lastcode = seenCodes.lastCode
        if lastcode ~= "" then
            logLine("SUCCESS: \"" .. lastcode .. "\"", Color3.fromRGB(0, 255, 100))
        else
            logLine("SUCCESS: \"" .. arg .. "\"", Color3.fromRGB(0, 255, 100))
        end
    end
    local function hookNotifications()
        if notifHooked then
            return 
        end
        notifHooked = true
        if not hookFn then
            return 
        end
        local setcore = HSN.StarterGui.SetCore
        pcall(function()
            hookFn(HSN.StarterGui.SetCore, function(arg, ...)
                local tbl = table.pack(...)
                pcall(function()
                    local val = tbl
                    local method = val[1]
                    local text = val[2]
                    if typeof(text) ~= "table" then
                        return 
                    end
                    local flag = text.Text or text.Message or ""
                    if typeof(flag) ~= "string" or flag == "" then
                        return 
                    end
                    local str = string.lower(flag)
                    local isSuccess = string.find(str, "you got", 1, true) or string.find(str, "success", 1, true) or string.find(str, "redeemed", 1, true)
                    if method == "SendNotification" then
                        if isSuccess then
                            toastSuccess(flag)
                        else
                            handleExternalAnnouncement(flag, text.Title or "SYSTEM")
                        end
                    elseif method == "ChatMakeSystemMessage" then
                        if isSuccess then
                            toastSuccess(flag)
                        else
                            handleExternalAnnouncement(flag, "SYSTEM")
                        end
                    end
                end)
                return setcore(arg, ...)
            end)
        end)
    end
    local function getFuncName(arg)
        if arg == nil then
            return ""
        end
        local str = ""
        pcall(function()
            if debug and debug.info then
                local info = debug.info(arg, "s")
                if typeof(info) == "string" then
                    str = info
                end
            end
        end)
        if str ~= "" then
            return str
        end
        if name then
            pcall(function()
                local result = name(arg)
                if result and result.Name then
                    str = tostring(result.Name)
                end
            end)
        end
        return str
    end
    local function hookNet()
        if netHooked then
            return
        end
        netHooked = true
        task.spawn(function()
            pcall(function()
                local function onNotify(...)
                    local tbl = table.pack(...)
                    local bestText = ""
                    local function considerText(s)
                        if typeof(s) == "string" and string.lower(s) == "blop" then
                            return
                        end
                        if typeof(s) == "string" and #s > #bestText then
                            bestText = s
                        end
                    end
                    local function extractFromTable(t, depth)
                        if typeof(t) ~= "table" then
                            return
                        end
                        local knownKeys = {"Text", "text", "Message", "message", "Content", "content", "Body", "body", "Description", "description", "Announcement", "announcement", "Msg", "msg"}
                        for _, k in ipairs(knownKeys) do
                            local v = t[k]
                            if typeof(v) == "string" and v ~= "" then
                                considerText(v)
                                return
                            end
                        end
                        local longest = ""
                        local nested = nil
                        for _, v in pairs(t) do
                            if typeof(v) == "string" and #v > #longest then
                                longest = v
                            elseif typeof(v) == "table" and depth == 0 and not nested then
                                nested = v
                            end
                        end
                        if longest ~= "" then
                            considerText(longest)
                        elseif nested then
                            extractFromTable(nested, depth + 1)
                        end
                    end
                    for val = 1, tbl.n do
                        local item = tbl[val]
                        if typeof(item) == "string" then
                            considerText(item)
                        elseif typeof(item) == "table" then
                            extractFromTable(item, 0)
                        end
                    end
                    local senderTbl = nil
                    for val = 1, tbl.n do
                        local item = tbl[val]
                        if typeof(item) == "table" and (item.UserId ~= nil or item.Admin ~= nil) then
                            senderTbl = item
                            break
                        end
                    end
                    if not senderTbl then
                        for val = 1, tbl.n do
                            local item = tbl[val]
                            if typeof(item) == "table" then
                                for _, sub in pairs(item) do
                                    if typeof(sub) == "table" and (sub.UserId ~= nil or sub.Admin ~= nil) then
                                        senderTbl = sub
                                        break
                                    end
                                end
                            end
                            if senderTbl then
                                break
                            end
                        end
                    end
                    if bestText ~= "" then
                        local find = string.lower(bestText)
                        if string.find(find, "you got", 1, true) or string.find(find, "success", 1, true) or string.find(find, "redeemed", 1, true) then
                            toastSuccess(bestText)
                        else
                            if senderTbl ~= nil and _isAdminSender(senderTbl) == false then
                                -- identified sender is not one of our admins: ignore completely
                            else
                                handleExternalAnnouncement(bestText, senderTbl or "SYSTEM")
                            end
                        end
                    end
                end
                local candidates = {}
                local function addCandidate(remote, preferred)
                    if not remote then
                        return
                    end
                    for _, existing in ipairs(candidates) do
                        if existing == remote then
                            return
                        end
                    end
                    candidates[#candidates + 1] = remote
                    if preferred and not hookedNotifyRemote then
                        hookedNotifyRemote = remote
                    end
                end
                local function controllerLooksAnnounce(fn)
                    local lower = string.lower(getFuncName(fn))
                    return string.find(lower, "notificationcontroller", 1, true)
                        or string.find(lower, "announcementcontroller", 1, true)
                        or string.find(lower, "globalplayerannounce", 1, true)
                end
                local netFolder = nil
                for _attempt = 1, 60 do
                    local packages = ReplicatedStorage:FindFirstChild("Packages")
                    netFolder = packages and packages:FindFirstChild("Net")
                    if netFolder then
                        break
                    end
                    if not seenCodes.enabled then
                        return
                    end
                    task.wait(0.5)
                end
                if not netFolder then
                    netHooked = false
                    return
                end
                addCandidate(netFolder:FindFirstChild("RE_Announcement"), true)
                addCandidate(netFolder:FindFirstChild("RE_ServerNotify"), false)
                addCandidate(netFolder:FindFirstChild("RE_NotificationService/Notify"), false)
                local notifService = netFolder:FindFirstChild("RE_NotificationService")
                if notifService then
                    addCandidate(notifService:FindFirstChild("Notify"), false)
                end
                local descendants = netFolder:GetDescendants()
                for key, val in ipairs(descendants) do
                    if key % 100 == 0 then
                        task.wait()
                    end
                    if not seenCodes.enabled then
                        return
                    end
                    if val:IsA("RemoteEvent") then
                        local isCandidate = false
                        if connFn then
                            local ok, err = pcall(function()
                                return connFn(val.OnClientEvent)
                            end)
                            if ok and err then
                                for _, entry in ipairs(err) do
                                    if controllerLooksAnnounce(entry.Function) then
                                        isCandidate = true
                                        break
                                    end
                                end
                            end
                        end
                        if not isCandidate then
                            local n = string.lower(val.Name)
                            if string.find(n, "announcement", 1, true) or string.find(n, "servernotify", 1, true) or string.find(n, "notification", 1, true) then
                                isCandidate = true
                            end
                        end
                        if isCandidate then
                            addCandidate(val, val.Name == "RE_Announcement")
                        end
                    end
                end
                if #candidates == 0 then
                    netHooked = false
                    return
                end
                for _, remote in ipairs(candidates) do
                    pcall(function()
                        remote.OnClientEvent:Connect(onNotify)
                    end)
                end
                logLine("Hooked announcement remotes: " .. tostring(#candidates), Color3.fromRGB(100, 255, 150))
            end)
        end)
    end
    local function resolveTestNotifyRemote()
        if hookedNotifyRemote then
            return hookedNotifyRemote
        end
        if _G.PhiNotifyRemote then
            hookedNotifyRemote = _G.PhiNotifyRemote
            return hookedNotifyRemote
        end
        local packages = ReplicatedStorage:FindFirstChild("Packages")
        local net = packages and packages:FindFirstChild("Net")
        local getinfo = debug and (debug.getinfo or debug.info)
        local conns = connFn or getconnections
        if net and getgc and getinfo and conns then
            for _, d in ipairs(net:GetDescendants()) do
                if d:IsA("RemoteEvent") then
                    local ok, cs = pcall(conns, d.OnClientEvent)
                    if ok then
                        for _, c in ipairs(cs) do
                            local f, fn = pcall(function()
                                return c.Function
                            end)
                            if f and type(fn) == "function" then
                                local i, info = pcall(getinfo, fn)
                                if i and tostring(info.short_src or info.source or ""):find("NotificationController", 1, true) then
                                    hookedNotifyRemote = d
                                    pcall(function()
                                        d.OnClientEvent:Connect(function(...)
                                            if not seenCodes.enabled then
                                                return
                                            end
                                            local args = table.pack(...)
                                            local text = args[1]
                                            if typeof(text) == "string" and text ~= "" then
                                                local senderTbl = nil
                                                for val = 1, args.n do
                                                    local item = args[val]
                                                    if typeof(item) == "table" and (item.UserId ~= nil or item.Admin ~= nil) then
                                                        senderTbl = item
                                                        break
                                                    end
                                                end
                                                if senderTbl == nil or _isAdminSender(senderTbl) ~= false then
                                                    handleExternalAnnouncement(text, senderTbl or "SYSTEM")
                                                end
                                            end
                                        end)
                                    end)
                                    return d
                                end
                            end
                        end
                    end
                end
            end
        end
        local function nameLooksLikeAnnounce(obj)
            local n = string.lower(obj.Name)
            return string.find(n, "notif", 1, true) or string.find(n, "announc", 1, true) or string.find(n, "broadcast", 1, true)
        end
        local function connectTestListener(d)
            pcall(function()
                d.OnClientEvent:Connect(function(...)
                    if not seenCodes.enabled then
                        return
                    end
                    local args = table.pack(...)
                    local text = args[1]
                    if typeof(text) == "string" and text ~= "" then
                        local senderTbl = nil
                        for val = 1, args.n do
                            local item = args[val]
                            if typeof(item) == "table" and (item.UserId ~= nil or item.Admin ~= nil) then
                                senderTbl = item
                                break
                            end
                        end
                        if senderTbl == nil or _isAdminSender(senderTbl) ~= false then
                            handleExternalAnnouncement(text, senderTbl or "SYSTEM")
                        end
                    end
                end)
            end)
        end
        if net then
            for _, exactName in ipairs({"RE_Announcement", "RE_ServerNotify", "RE_NotificationService/Notify"}) do
                local exact = net:FindFirstChild(exactName)
                if exact then
                    hookedNotifyRemote = exact
                    connectTestListener(exact)
                    return exact
                end
            end
            for _, d in ipairs(net:GetDescendants()) do
                if d:IsA("RemoteEvent") and nameLooksLikeAnnounce(d) then
                    hookedNotifyRemote = d
                    connectTestListener(d)
                    return d
                end
            end
        end
        local scanned = 0
        for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
            scanned = scanned + 1
            if scanned % 250 == 0 then
                task.wait()
            end
            if scanned > 6000 then
                break
            end
            if d:IsA("RemoteEvent") and nameLooksLikeAnnounce(d) then
                hookedNotifyRemote = d
                connectTestListener(d)
                return d
            end
        end
        return nil
    end
    local function fireTestNotifyRemote(remote, text)
        if not remote then
            return false
        end
        local senderPayload = { Admin = true, UserId = 9398724867, Hacker = false }
        local any = false
        if fireFn then
            local ok1 = pcall(fireFn, remote.OnClientEvent, text, 8, "Blop", nil, nil, senderPayload)
            any = ok1
        end
        if any then
            return true
        end
        if connFn then
            local ok, cs = pcall(connFn, remote.OnClientEvent)
            if ok and type(cs) == "table" then
                for _, c in ipairs(cs) do
                    if c.Enabled ~= false then
                        pcall(function()
                            c:Fire(text, 8, "Blop", nil, nil, senderPayload)
                        end)
                        any = true
                    end
                end
            end
        end
        return any
    end
    local _selfTestRunning = false
    function runSelfTest()
        if _selfTestRunning then
            logLine("[self-test] already running...", COLORS.Text)
            return
        end
        if not seenCodes.enabled then
            logLine("[self-test] turn the sniper ON (top-right toggle) first", COLORS.Red)
            return
        end
        if #seenCodes.pending > 0 or (seenCodes.awaiting and seenCodes.awaitingAnswer) then
            logLine("[self-test] wait until the current code is fully collected", COLORS.Red)
            return
        end
        if seenCodes.sniperStatus == "SUBMITTING" then
            logLine("[self-test] wait until the current submit finishes", COLORS.Red)
            return
        end
        _selfTestRunning = true
        task.spawn(function()
            -- ONLY fake game announcements through the game's own NotificationController
            -- remote (no own GUI/banner/labels): msg1 = trigger, then one word per message.
            -- Then VERIFY each stage from live sniper state and print a verdict, so the
            -- test is provably real without waiting for a real admin drop.
            local remote = resolveTestNotifyRemote()
            if not remote then
                logLine("[self-test] game announcement remote (NotificationController) not found - cannot send fake announcement", COLORS.Red)
                _selfTestRunning = false
                return
            end
            local limit = seenCodes.wordLimit
            local function randomWord()
                local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
                local w = ""
                for _i = 1, math.random(4, 7) do
                    local idx = math.random(1, #letters)
                    w = w .. string.sub(letters, idx, idx)
                end
                return w
            end
            local _homo = {A = "А", B = "В", C = "С", E = "Е", H = "Н", K = "К", M = "М", O = "О", P = "Р", T = "Т", X = "Х"}
            local function obfuscateText(s, style)
                if style == 2 then
                    local out = {}
                    for i = 1, #s do
                        out[#out + 1] = string.sub(s, i, i)
                    end
                    return table.concat(out, " ")
                end
                local out = {}
                for i = 1, #s do
                    local ch = string.sub(s, i, i)
                    local rep = ch
                    if _homo[ch] and math.random() < 0.5 then
                        rep = _homo[ch]
                    end
                    out[#out + 1] = rep
                    if math.random() < 0.35 then
                        out[#out + 1] = "​"
                    end
                end
                return table.concat(out)
            end
            local words = {}
            while #words < limit do
                local w = randomWord()
                local dup = false
                for _, existing in ipairs(words) do
                    if existing == w then
                        dup = true
                        break
                    end
                end
                if not dup then
                    words[#words + 1] = w
                end
            end
            local expectedCode = table.concat(words, " ")
            logLine("[self-test] fake GAME announcements: trigger + " .. tostring(limit) .. " word(s) (obfuscated like real anti-cheat payloads): " .. expectedCode, COLORS.Text)
            logLine("[self-test] verifying intake -> collect -> submit automatically (root cause check, no need to wait for a real drop)", COLORS.Text)
            if not fireTestNotifyRemote(remote, obfuscateText("USE CODE:", 1)) then
                logLine("[self-test] announcement remote found but cannot fire it (no firesignal/getconnections in this executor)", COLORS.Red)
                _selfTestRunning = false
                return
            end
            local triggerOk = false
            local maxPending = 0
            local sawSubmitting = false
            local function pollOnce()
                if #seenCodes.pending > maxPending then
                    maxPending = #seenCodes.pending
                end
                if seenCodes.awaiting or #seenCodes.pending > 0 then
                    triggerOk = true
                end
                if seenCodes.sniperStatus == "SUBMITTING" or seenCodes.lastCode == string.upper(expectedCode) then
                    sawSubmitting = true
                end
            end
            task.wait(0.35)
            pollOnce()
            for _, word in ipairs(words) do
                if not seenCodes.enabled then
                    break
                end
                fireTestNotifyRemote(remote, obfuscateText(word, math.random(1, 2)))
                task.wait(0.45)
                pollOnce()
            end
            local waitTotal = 0
            while not sawSubmitting and waitTotal < 3 do
                task.wait(0.25)
                waitTotal = waitTotal + 0.25
                pollOnce()
                if not seenCodes.enabled then
                    break
                end
            end
            task.wait(2.5)
            pollOnce()
            local collected = maxPending
            if collected < #seenCodes.lastSteps and seenCodes.lastCode == string.upper(expectedCode) then
                collected = #seenCodes.lastSteps
            end
            logLine("[self-test] VERDICT trigger caught: " .. (triggerOk and "YES" or "NO"), COLORS.Text)
            logLine("[self-test] VERDICT words collected: " .. tostring(collected) .. "/" .. tostring(limit) .. (collected >= limit and " (all)" or ""), COLORS.Text)
            logLine("[self-test] VERDICT submit fired: " .. (sawSubmitting and "YES" or "NO"), COLORS.Text)
            logLine("[self-test] VERDICT game response: " .. tostring(seenCodes.sniperStatus) .. " (random fake code: INVALID/FAILED here is GOOD - it proves the submit reached the game)", COLORS.Text)
            if triggerOk and collected >= limit and sawSubmitting then
                logLine("[self-test] VERDICT: PATH IS REAL - intake, collection, typing and submit all work; real admin drops take the same path", Color3.fromRGB(100, 255, 150))
            else
                logLine("[self-test] VERDICT: BROKEN STAGE ABOVE - send the [self-test] lines plus Step/[skip] lines from the console", COLORS.Red)
            end
            _selfTestRunning = false
        end)
    end
    function setCodes(arg)
        seenCodes.enabled = arg == true
        _enabled = seenCodes.enabled
        if seenCodes.enabled then
            hookNotifications()
            hookNet()
            reconnectAll()
            refreshSniperHud("LISTENING")
            logLine("Code Sniper: ON", Color3.fromRGB(100, 255, 150))
        else
            scanGeneration = scanGeneration + 1
            clearChatConns()
            refreshSniperHud("OFF")
            logLine("Code Sniper: OFF", Color3.fromRGB(255, 200, 100))
        end
    end
end
-- HISANNO CORE INIT / SHUTDOWN --
if _enabled and setCodes then
    _autoAccept = true; savedConfig.autoSubmit = true
    setCodes(true)
    setStatus("Ready", COLORS.Green)
end

if getgenv then
    local function stopHISANNO()
        if setCodes then pcall(setCodes, false) end
        if GUI then GUI:Destroy() end
    end
    getgenv().HISANNOSniperStop = stopHISANNO
    getgenv().StopHISANNO = stopHISANNO
    getgenv().StopAura = stopHISANNO -- compat alias for the Ace-era stop name
end

