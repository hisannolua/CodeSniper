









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


local CONFIG_FILE = "hisanno_code_sniper_config.json"
local OLD_CONFIG_FILE = "ace_code_sniper_auto_redeem_test_config.json" 
local savedConfig = {
codeSniper = true,
autoSubmit = true,
submitAfter = 3,
retypeInvalid = false,
riddleSolver = false,
spamSubmit = false,
fastRedeem = true,
logAll = true,
ultraMode = false,
antiLag = true,
fpsBoost = false,
infJump = false,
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
if type(decoded.ultraMode) == "boolean" then savedConfig.ultraMode = decoded.ultraMode end
if type(decoded.antiLag) == "boolean" then savedConfig.antiLag = decoded.antiLag end
if type(decoded.fpsBoost) == "boolean" then savedConfig.fpsBoost = decoded.fpsBoost end
if type(decoded.infJump) == "boolean" then savedConfig.infJump = decoded.infJump end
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
ultraMode = savedConfig.ultraMode,
antiLag = savedConfig.antiLag,
fpsBoost = savedConfig.fpsBoost,
infJump = savedConfig.infJump,
}))
end)
end


local _enabled              = savedConfig.codeSniper
local _focused              = nil
local _lastBox              = nil
local _autoAccept           = savedConfig.autoSubmit
local _inputMethod          = "phone"
local _ultraF = { On = false, Token = 0, Conns = {}, DestroyClasses = { Decal = true, Texture = true, SurfaceAppearance = true, ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true, PointLight = true, SpotLight = true, SurfaceLight = true, Sound = true, BillboardGui = true, SurfaceGui = true, SpecialMesh = true, Mesh = true, Tool = true, Animation = true, Clouds = true, ForceField = true, Highlight = true, SelectionBox = true, SelectionSphere = true, ReflectionProbe = true, Atmosphere = true, Sky = true, BloomEffect = true, BlurEffect = true, ColorCorrectionEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true, SpringConstraint = true, AlignPosition = true, AlignOrientation = true, RopeConstraint = true, RodConstraint = true, HingeConstraint = true, CylindricalConstraint = true, PrismaticConstraint = true, BallSocketConstraint = true, BodyVelocity = true, BodyGyro = true, BodyPosition = true, BodyForce = true, BodyAngularVelocity = true, VectorForce = true, LinearVelocity = true, AngularVelocity = true, Torque = true, Explosion = true, Shirt = true, Pants = true, UIGradient = true, UIStroke = true } }
function _ultraF.IsProtected(inst)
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
function _ultraF.AncestorNamed(o, name)
local p = o
while p ~= nil do
if p.Name == name then return true end
p = p.Parent
end
return false
end
function _ultraF.IsServiceLevel(o)
local par = o.Parent
if not par then
return true
end
local pc = par.ClassName
return pc == "PlayerGui" or pc == "PlayerScripts" or pc == "Workspace" or pc == "StarterGui" or pc == "CoreGui"
end
function _ultraF.IsAnimScript(o)
local nm = string.lower(o.Name or "")
if string.find(nm, "entry", 1, true) or string.find(nm, "board", 1, true) or string.find(nm, "leader", 1, true) or string.find(nm, "shop", 1, true) or string.find(nm, "store", 1, true) or string.find(nm, "buy", 1, true) then
return false
end
local anc = o.Parent
while anc ~= nil do
local anm = string.lower(anc.Name or "")
if string.find(anm, "liveboard", 1, true) or string.find(anm, "leaderboard", 1, true) then
return false
end
anc = anc.Parent
end
if string.find(nm, "anim", 1, true) then
return true
end
local pats = {"spin", "rotat", "bob", "tween", "idle", "bounce", "pulse", "float", "wave", "dance", "emote", "orbit", "sway", "flap", "wag", "scale", "cutscene", "icon"}
for _, pat in ipairs(pats) do
if string.find(nm, pat, 1, true) then
return true
end
end
return false
end
function _ultraF.IsCreature(o)
local p = o
local steps = 0
local creature = false
while p ~= nil and steps < 6 do
local nm = string.lower(p.Name or "")
if string.find(nm, "brainrot", 1, true) or string.find(nm, "animal", 1, true) then
creature = true
break
end
if p.ClassName == "Model" and p.FindFirstChildOfClass then
local hum = p:FindFirstChildOfClass("Humanoid")
if hum then
creature = true
break
end
end
p = p.Parent
steps = steps + 1
end
if not creature then
return false
end
local okIn, inside = pcall(function()
local lp = Players and Players.LocalPlayer
local char = lp and lp.Character
if not char then
return false
end
return o:IsDescendantOf(char)
end)
if okIn and inside then
return false
end
return true
end
function _ultraF.IsShakeScript(o)
local nm = string.lower(o.Name or "")
if string.find(nm, "shake", 1, true) or string.find(nm, "recoil", 1, true) or string.find(nm, "tremor", 1, true) or string.find(nm, "wobble", 1, true) or string.find(nm, "jitter", 1, true) or string.find(nm, "cameraoffset", 1, true) then
return true
end
return false
end
function _ultraF.InstallHapticBlock()
if _ultraF._hb then
return
end
_ultraF._hb = true
pcall(function()
if not (getrawmetatable and setreadonly and newcclosure and getnamecallmethod) then
return
end
local mt = getrawmetatable(game)
if not mt or not mt.__namecall then
return
end
local oldNC = mt.__namecall
setreadonly(mt, false)
mt.__namecall = newcclosure(function(self, ...)
if _ultraF.On then
local m = getnamecallmethod()
if m == "SetMotor" or m == "Play" then
local cn = nil
pcall(function() cn = self.ClassName end)
if cn == "HapticService" then
return nil
end
elseif m == "BindToRenderStep" then
local nm = select(1, ...)
if type(nm) == "string" then
local lnm = string.lower(nm)
if string.find(lnm, "shake", 1, true) or string.find(lnm, "recoil", 1, true) or string.find(lnm, "cameraoffset", 1, true) then
return nil
end
end
end
end
return oldNC(self, ...)
end)
setreadonly(mt, true)
end)
end
function _ultraF.FreezeInst(o)
local cls = o.ClassName
if cls == "Animator" then
local ok, tracks = pcall(function() return o:GetPlayingAnimationTracks() end)
if ok and tracks then
for _, tr in ipairs(tracks) do
pcall(function() tr:Stop(0) end)
pcall(function() tr:Destroy() end)
end
end
if not _ultraF._ah then
_ultraF._ah = {}
end
if not _ultraF._ah[o] then
_ultraF._ah[o] = true
pcall(function()
o.AnimationPlayed:Connect(function(_tr)
pcall(function() _tr:Stop(0) end)
pcall(function() _tr:Destroy() end)
end)
end)
end
elseif cls == "ViewportFrame" then
if not _ultraF.AncestorNamed(o, "HISANNOCodeSniperUI") and not _ultraF.AncestorNamed(o, "Codes") then
local okDesc, desc = pcall(function() return o:GetDescendants() end)
if okDesc and desc then
for _, d in ipairs(desc) do
local dc = d.ClassName
if dc == "Animator" then
_ultraF.FreezeInst(d)
elseif dc == "LocalScript" then
if not _ultraF.IsServiceLevel(d) then
pcall(function() d.Enabled = false end)
end
elseif dc == "MeshPart" then
if d.TextureID ~= "" then
pcall(function() d.TextureID = "" end)
end
end
end
end
end
elseif cls == "LocalScript" then
if not _ultraF.AncestorNamed(o, "HISANNOCodeSniperUI") and not _ultraF.AncestorNamed(o, "Codes") and not _ultraF.IsServiceLevel(o) and (_ultraF.IsAnimScript(o) or _ultraF.IsCreature(o) or _ultraF.IsShakeScript(o)) then
pcall(function() o.Enabled = false end)
end
end
end
function _ultraF.FreezeAnimations(root)
if not root then
return
end
local ok, desc = pcall(function() return root:GetDescendants() end)
if not ok or not desc then
return
end
for _, d in ipairs(desc) do
pcall(function() _ultraF.FreezeInst(d) end)
end
end
function _ultraF.CancelTweens()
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
function _ultraF.ShouldDestroy(inst)
local cls = inst.ClassName
local byClass = _ultraF.DestroyClasses[cls]
local byName = false
if cls == "Model" or cls == "Part" or cls == "MeshPart" or cls == "Folder" or cls == "UnionOperation" then
local nm = string.lower(inst.Name or "")
if string.find(nm, "cutscene", 1, true) or string.find(nm, "particle", 1, true) or string.find(nm, "confetti", 1, true) or string.find(nm, "firework", 1, true) then
byName = true
end
end
if cls == "Frame" or cls == "ImageLabel" or cls == "ScreenGui" then
local nm2 = string.lower(inst.Name or "")
if string.find(nm2, "flash", 1, true) or string.find(nm2, "whiteout", 1, true) or string.find(nm2, "blackout", 1, true) or string.find(nm2, "vignette", 1, true) then
if not _ultraF.AncestorNamed(inst, "Codes") then
byName = true
end
end
end
if not byClass and not byName then
return false
end
if _ultraF.IsProtected(inst) then
return false
end
if _ultraF.AncestorNamed(inst, "HISANNOCodeSniperUI") then
return false
end
if byClass and (cls == "BillboardGui" or cls == "SurfaceGui") then
local okDesc, desc = pcall(function() return inst:GetDescendants() end)
if okDesc and desc then
for _, d in ipairs(desc) do
local dc = d.ClassName
if dc == "Frame" or dc == "TextButton" or dc == "ImageButton" or dc == "TextBox" then
return false
end
end
end
end
return true
end
function _ultraF.SweepRoot(root)
if not root then
return 0
end
local removed = 0
local hullF = Enum and Enum.CollisionFidelity and Enum.CollisionFidelity.Hull or nil
local perfF = Enum and Enum.RenderFidelity and Enum.RenderFidelity.Performance or nil
local descendants = root:GetDescendants()
local _syield = 0
local _stok = _ultraF.Token
for _, inst in ipairs(descendants) do
_syield = _syield + 1
if _syield >= 768 then
_syield = 0
if _ultraF.On == false or _ultraF.Token ~= _stok then
return removed
end
task.wait()
end
if inst.Parent ~= nil then
if _ultraF.ShouldDestroy(inst) then
if pcall(function() inst:Destroy() end) then
removed = removed + 1
end
else
local icls = inst.ClassName
if icls == "Animator" or icls == "LocalScript" or icls == "MeshPart" or icls == "ViewportFrame" then
pcall(function()
_ultraF.FreezeInst(inst)
if icls == "MeshPart" then
if hullF and inst.CollisionFidelity ~= hullF then
inst.CollisionFidelity = hullF
end
if perfF and inst.RenderFidelity ~= perfF then
inst.RenderFidelity = perfF
end
if inst.CastShadow then
inst.CastShadow = false
end
if inst.TextureID ~= "" and _ultraF.IsCreature(inst) then
inst.TextureID = ""
end
end
end)
end
end
end
end
return removed
end
function _ultraF.Sweep()
if _G._hisannoBusyUntil and os.clock() < _G._hisannoBusyUntil then
return 0
end
local ws = game:GetService("Workspace")
local removed = _ultraF.SweepRoot(ws)
pcall(function()
for _, _si in ipairs(ws:GetDescendants()) do
if _si:IsA("BasePart") and _si.CastShadow then
_si.CastShadow = false
end
end
end)
pcall(function()
ws.Terrain.WaterWaveSize = 0
ws.Terrain.WaterWaveSpeed = 0
ws.Terrain.WaterTransparency = 1
ws.Terrain.Decoration = false
ws.GlobalWindSpeed = 0
end)
pcall(function()
local cam = ws.CurrentCamera
if cam then
cam.CameraType = Enum.CameraType.Custom
end
end)
local lighting = game:GetService("Lighting")
pcall(function()
lighting.GlobalShadows = false
lighting.EnvironmentDiffuseScale = 0
lighting.EnvironmentSpecularScale = 0
end)
pcall(function() lighting.Technology = Enum.Technology.Voxel end)
pcall(function()
local rend = settings().Rendering
if rend.QualityLevel ~= Enum.QualityLevel.Level01 then
rend.QualityLevel = Enum.QualityLevel.Level01
end
end)
for _, inst in ipairs(lighting:GetDescendants()) do
local cls = inst.ClassName
if cls == "Atmosphere" or cls == "Sky" or cls == "BloomEffect" or cls == "BlurEffect" or cls == "ColorCorrectionEffect" or cls == "SunRaysEffect" or cls == "DepthOfFieldEffect" or _ultraF.ShouldDestroy(inst) then
pcall(function() inst:Destroy() end)
end
end
pcall(function()
removed = removed + _ultraF.SweepRoot(game:GetService("SoundService"))
end)
pcall(function()
local lp = Players and Players.LocalPlayer
local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
if pg then
removed = removed + _ultraF.SweepRoot(pg)
end
end)
pcall(function()
removed = removed + _ultraF.SweepRoot(game:GetService("StarterGui"))
end)
if not _ultraF._fz then
_ultraF._fz = true
pcall(function() _ultraF.FreezeAnimations(game:GetService("PlayerScripts")) end)
end
pcall(function() _ultraF.CancelTweens() end)
return removed
end
function _ultraF.SetMode(on)
_ultraF.On = on
for _, c in ipairs(_ultraF.Conns) do
pcall(function() c:Disconnect() end)
end
_ultraF.Conns = {}
_ultraF.Token = _ultraF.Token + 1
local myToken = _ultraF.Token
if not on then
return
end
_ultraF.InstallHapticBlock()
local removed = _ultraF.Sweep()
local function watch(root)
if not root then
return
end
pcall(function()
_ultraF.Conns[#_ultraF.Conns + 1] = root.DescendantAdded:Connect(function(inst)
if _ultraF.On and _ultraF.Token == myToken then
pcall(function()
if inst:IsA("BasePart") and inst.CastShadow then
inst.CastShadow = false
end
end)
if _ultraF.ShouldDestroy(inst) then
pcall(function() inst:Destroy() end)
else
local icls = inst.ClassName
if icls == "Animator" or icls == "LocalScript" or icls == "MeshPart" or icls == "ViewportFrame" then
pcall(function()
_ultraF.FreezeInst(inst)
if icls == "MeshPart" then
if Enum and Enum.CollisionFidelity and inst.CollisionFidelity ~= Enum.CollisionFidelity.Hull then
inst.CollisionFidelity = Enum.CollisionFidelity.Hull
end
if Enum and Enum.RenderFidelity and inst.RenderFidelity ~= Enum.RenderFidelity.Performance then
inst.RenderFidelity = Enum.RenderFidelity.Performance
end
if inst.TextureID ~= "" and _ultraF.IsCreature(inst) then
inst.TextureID = ""
end
end
end)
end
end
end
end)
end)
end
watch(game:GetService("Workspace"))
pcall(function() watch(game:GetService("PlayerScripts")) end)
pcall(function() watch(game:GetService("Lighting")) end)
pcall(function() watch(game:GetService("SoundService")) end)
pcall(function()
local lp = Players and Players.LocalPlayer
watch(lp and lp:FindFirstChildOfClass("PlayerGui"))
end)
task.spawn(function()
local _utick = 0
while _ultraF.On and _ultraF.Token == myToken do
task.wait(1)
if _ultraF.On and _ultraF.Token == myToken then
pcall(function()
if not _ultraF._hs then
_ultraF._hs = game:GetService("HapticService")
end
local hs = _ultraF._hs
if hs and Enum.UserInputType and Enum.VibrationMotor then
local inputs = {Enum.UserInputType.Gamepad1, Enum.UserInputType.Gamepad2, Enum.UserInputType.Gamepad3, Enum.UserInputType.Gamepad4}
local motors = {Enum.VibrationMotor.Large, Enum.VibrationMotor.Small, Enum.VibrationMotor.LeftTrigger, Enum.VibrationMotor.RightTrigger}
for _, inp in ipairs(inputs) do
for _, mot in ipairs(motors) do
pcall(function() hs:SetMotor(inp, mot, 0) end)
end
end
end
end)
pcall(function()
local lp = Players and Players.LocalPlayer
local ch = lp and lp.Character
local hum = ch and ch:FindFirstChildOfClass("Humanoid")
if hum then
local co = hum.CameraOffset
if co ~= Vector3.new(0, 0, 0) then
hum.CameraOffset = Vector3.new(0, 0, 0)
end
end
end)
pcall(function() _ultraF.CancelTweens() end)
_utick = _utick + 1
if _utick >= 20 then
_utick = 0
_ultraF.Sweep()
end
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

local SUBMIT_DELAY = savedConfig.fastRedeem == false and 0.03 or 0.01 
local seenCodes = nil 

local getconns    = getconnections or (debug and debug.getconnections)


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

local _stealth = {
vim = nil,
}
function _stealth:VIM()
if self.vim ~= nil then return self.vim end
local ok, vim = pcall(function() return game:GetService("VirtualInputManager") end)
self.vim = (ok and vim) or false
return self.vim
end
function _stealth:Click(gui)
local vim = self:VIM()
if not vim then return false end
local ok, pos, size = pcall(function() return gui.AbsolutePosition, gui.AbsoluteSize end)
if not ok or not pos or not size then return false end
local x = pos.X + size.X * 0.5
local y = pos.Y + size.Y * 0.5
pcall(function() vim:SendMouseMoveEvent(x, y, nil) end)
pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1, true, nil) end)
pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1, false, nil) end)
return true
end

local _kickLog = {
path = "HISANNO_kick_log.txt",
lines = {},
maxLines = 400,
writing = false,
code = nil,
method = nil,
box = nil,
boxText = nil,
typedOk = nil,
via = nil,
attempts = nil,
startClock = os.clock(),
}
function _kickLog:Add(msg)
local t = os.clock() - self.startClock
self.lines[#self.lines + 1] = string.format("[%7.2fs] %s", t, tostring(msg))
while #self.lines > self.maxLines do
table.remove(self.lines, 1)
end
end
function _kickLog:Write(reason)
if self.writing then return false end
self.writing = true
local okWrite = false
pcall(function()
if type(writefile) ~= "function" then return end
local parts = {}
local function _add(s) parts[#parts + 1] = tostring(s) end
_add("=== HISANNO KICK LOG ===")
_add("reason: " .. tostring(reason))
local dateStr = "unknown"
pcall(function() dateStr = os.date("%Y-%m-%d %H:%M:%S") end)
_add("date: " .. dateStr)
_add("os.clock: " .. tostring(os.clock()) .. " elapsed: " .. tostring(os.clock() - self.startClock))
pcall(function()
local lp = Players and Players.LocalPlayer
if lp then
_add("player: " .. tostring(lp.Name) .. " userId=" .. tostring(lp.UserId) .. " display=" .. tostring(lp.DisplayName))
end
end)
pcall(function() _add("placeId: " .. tostring(game.PlaceId) .. " jobId: " .. tostring(game.JobId)) end)
_add("inputMethod: " .. tostring(_inputMethod) .. " (log method field: " .. tostring(self.method) .. ")")
_add("code: " .. tostring(self.code))
local liveBox = nil
pcall(function() liveBox = self.box and self.box.Text end)
_add("boxText(stored): " .. tostring(self.boxText))
_add("boxText(live): " .. tostring(liveBox))
_add("typedOk: " .. tostring(self.typedOk) .. " via: " .. tostring(self.via) .. " attempts: " .. tostring(self.attempts) .. " sets: " .. tostring(self.sets) .. " focused: " .. self:Focused())
pcall(function()
if seenCodes then
_add("seenCodes: lastCode=" .. tostring(seenCodes.lastCode) .. " awaiting=" .. tostring(seenCodes.awaiting) .. " status=" .. tostring(seenCodes.sniperStatus) .. " spam=" .. tostring(seenCodes.spam) .. " wordLimit=" .. tostring(seenCodes.wordLimit))
_add("pending: " .. tostring(seenCodes.pending and table.concat(seenCodes.pending, " ")))
_add("lastSteps: " .. tostring(seenCodes.lastSteps and table.concat(seenCodes.lastSteps, " ")))
end
end)
_add("--- console history (oldest first) ---")
for _, _ln in ipairs(self.lines) do
_add(_ln)
end
writefile(self.path, table.concat(parts, "\n"))
okWrite = true
end)
self.writing = false
return okWrite
end
function _kickLog:BoxText()
local t = nil
pcall(function() t = self.box and self.box.Text end)
return tostring(t)
end
function _kickLog:Focused()
local f = nil
pcall(function() f = self.box and self.box:IsFocused() end)
return tostring(f)
end
function _kickLog:Note(msg)
local line = string.format("[%7.2fs] %s", os.clock() - self.startClock, tostring(msg))
self.lines[#self.lines + 1] = line
while #self.lines > self.maxLines do
table.remove(self.lines, 1)
end
pcall(function()
if type(appendfile) == "function" then
appendfile(self.path, line .. string.char(10))
else
self:Write("note: " .. tostring(msg))
end
end)
end
function _kickLog:ArmPending()
pcall(function()
if type(writefile) == "function" then
local ts = 0
pcall(function() ts = os.time() end)
writefile("HISANNO_kick_pending.txt", tostring(self.method) .. "|" .. tostring(ts))
end
end)
end
function _kickLog:ClearPending()
pcall(function()
if type(delfile) == "function" then
delfile("HISANNO_kick_pending.txt")
end
end)
end

local function clickButton(btn)
if not btn then return false end
_stealth:Click(btn)
task.wait(0.12 + math.random() * 0.08)
local actOk = pcall(function() btn:Activate() end)
if not actOk then
pcall(function() btn.Activated:Fire() end)
end
task.wait(0.10 + math.random() * 0.06)
if typeof(firesignal) == "function" then
pcall(function() firesignal(btn.MouseButton1Click) end)
end
return true
end

local function fireBoxFocusLost(box)
if not box then return false end
local anyFired = false
if typeof(firesignal) == "function" then
local ok = pcall(firesignal, box.FocusLost, true)
anyFired = anyFired or ok
end
if not anyFired and typeof(getconns) == "function" then
local ok, cs = pcall(getconns, box.FocusLost)
if ok and type(cs) == "table" then
for _, c in ipairs(cs) do
local fOk = pcall(function()
if c.Enabled ~= false then c:Fire(true) end
end)
anyFired = anyFired or fOk
end
end
end
return anyFired
end

pcall(function()
if type(readfile) == "function" and type(isfile) == "function" and isfile("HISANNO_kick_pending.txt") then
local raw = nil
pcall(function() raw = readfile("HISANNO_kick_pending.txt") end)
local pm = nil
local pt = nil
if raw then
pm, pt = string.match(raw, "^([^|]+)|(%d+)")
end
_kickLog:ClearPending()
if pm then
_kickLog:Note("previous session pending marker method=" .. tostring(pm))
end
end
_kickLog:Note("session start method=" .. tostring(_inputMethod) .. " place=" .. tostring(game.PlaceId))
end)

local _humanTypeToken = 0
local function humanTypeIntoBox(box, code)
if not box then
return false
end
_humanTypeToken = _humanTypeToken + 1
local myToken = _humanTypeToken
_kickLog.code = code
_kickLog.method = _inputMethod
_kickLog.typeClock = os.clock()
_kickLog.box = box
_kickLog.boxText = nil
_kickLog.typedOk = nil
_kickLog.via = _inputMethod
_kickLog.attempts = nil
_kickLog.sets = 0
_kickLog:ArmPending()
_kickLog:Note("type-start method=" .. tostring(_kickLog.method) .. " code=" .. tostring(code) .. " boxBefore=" .. _kickLog:BoxText() .. " focused=" .. _kickLog:Focused())
local stripped = string.gsub(code, "%s", "")
local function boxMatches(text)
if text == code then
return true
end
return stripped ~= code and text == stripped
end
local cur = ""
pcall(function() cur = box.Text or "" end)
local prefix = 0
local maxCommon = math.min(#cur, #code)
while prefix < maxCommon and string.sub(cur, prefix + 1, prefix + 1) == string.sub(code, prefix + 1, prefix + 1) do
prefix = prefix + 1
end
if prefix < #cur then
pcall(function() box.Text = string.sub(code, 1, prefix) end)
_kickLog.sets = _kickLog.sets + 1
end
local i = prefix + 1
while i <= #code do
if myToken ~= _humanTypeToken then
return nil
end
local chunk = string.sub(code, 1, math.min(i + 2, #code))
pcall(function() box.Text = chunk end)
_kickLog.sets = _kickLog.sets + 1
i = i + 3
task.wait(0.03 + math.random() * 0.05)
end
if myToken ~= _humanTypeToken then
return nil
end
local final = ""
pcall(function() final = box.Text or "" end)
if not boxMatches(final) then
pcall(function() box.Text = code end)
pcall(function() final = box.Text or "" end)
end
_kickLog.boxText = final
_kickLog.typedOk = boxMatches(final) == true
_kickLog.via = "phone progressive3 paced"
_kickLog.attempts = 1
_kickLog:Note("typed via=" .. tostring(_kickLog.via) .. " attempts=" .. tostring(_kickLog.attempts) .. " sets=" .. tostring(_kickLog.sets) .. " ok=" .. tostring(_kickLog.typedOk) .. " box=" .. _kickLog:BoxText() .. " focused=" .. _kickLog:Focused())
return (myToken == _humanTypeToken) and _kickLog.typedOk == true
end

function typeAndSubmitCode(code)
local pg = playerGui or player:FindFirstChildOfClass("PlayerGui")
if not pg then return false, "no PlayerGui" end

    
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
local _scrollQueued = false
local function scrollConsoleToBottom()
if _scrollQueued then return end
_scrollQueued = true
task.defer(function()
task.wait()
_scrollQueued = false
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
local MethodButton = Instance.new("TextLabel")
MethodButton.Name = "Method"
MethodButton.Size = UDim2.fromOffset(132, 24)
MethodButton.Position = UDim2.new(1, -144, 0.5, -12)
MethodButton.BackgroundColor3 = COLORS.Control
MethodButton.BorderSizePixel = 0
MethodButton.Text = "Phone fast"
MethodButton.TextSize = 11
MethodButton.TextColor3 = COLORS.White
MethodButton.Font = Enum.Font.GothamBold
MethodButton.ZIndex = 5
MethodButton.Parent = InsertCard
addCorner(MethodButton, 6)
addStroke(MethodButton, COLORS.White, 1, 0.88)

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
UltraButton.BackgroundColor3 = _ultraF.On and COLORS.Accent or COLORS.Control
UltraButton.TextColor3 = _ultraF.On and COLORS.Window or COLORS.White
UltraOutline.Transparency = _ultraF.On and 0.62 or 0.88
end
refreshUltraButton()
local _lastUltraToggle = 0
UltraButton.Activated:Connect(function()
if tick() - _lastUltraToggle < 0.35 then return end
_lastUltraToggle = tick()
local nowOn = not _ultraF.On
local removed = _ultraF.SetMode(nowOn)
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
_ultraF.On = true
refreshUltraButton()
task.defer(function()
local removed = _ultraF.SetMode(true)
featureStates["ULTRA MODE"] = true
if autoWriteEnabled then
appendConsoleStatus("ULTRA MODE (auto) -" .. tostring(removed or 0) .. " decor removed", true)
end
end)
end


(function()
local FpsButton = Instance.new("TextButton")
FpsButton.Name = "FpsBoost"
FpsButton.Size = UDim2.fromOffset(56, 18)
FpsButton.Position = UDim2.new(1, -140, 1, -23)
FpsButton.BackgroundColor3 = COLORS.Control
FpsButton.BorderSizePixel = 0
FpsButton.AutoButtonColor = false
FpsButton.Active = true
FpsButton.Text = "FPS+"
FpsButton.TextSize = 9
FpsButton.TextColor3 = COLORS.White
FpsButton.Font = Enum.Font.GothamBold
FpsButton.ZIndex = 5
FpsButton.Parent = Window
addCorner(FpsButton, 6)
local FpsOutline = addStroke(FpsButton, COLORS.White, 1, 0.88)

local InfButton = Instance.new("TextButton")
InfButton.Name = "InfJump"
InfButton.Size = UDim2.fromOffset(56, 18)
InfButton.Position = UDim2.new(1, -202, 1, -23)
InfButton.BackgroundColor3 = COLORS.Control
InfButton.BorderSizePixel = 0
InfButton.AutoButtonColor = false
InfButton.Active = true
InfButton.Text = "INF JUMP"
InfButton.TextSize = 9
InfButton.TextColor3 = COLORS.White
InfButton.Font = Enum.Font.GothamBold
InfButton.ZIndex = 5
InfButton.Parent = Window
addCorner(InfButton, 6)
local InfOutline = addStroke(InfButton, COLORS.White, 1, 0.88)

local _fpsOn = savedConfig.fpsBoost == true
local _infOn = savedConfig.infJump == true
local _fpsApplied = false

local function refreshFpsButton()
FpsButton.BackgroundColor3 = _fpsOn and COLORS.Accent or COLORS.Control
FpsButton.TextColor3 = _fpsOn and COLORS.Window or COLORS.White
FpsOutline.Transparency = _fpsOn and 0.62 or 0.88
end

local function refreshInfButton()
InfButton.BackgroundColor3 = _infOn and COLORS.Accent or COLORS.Control
InfButton.TextColor3 = _infOn and COLORS.Window or COLORS.White
InfOutline.Transparency = _infOn and 0.62 or 0.88
end

local function applyFpsBoost()
if not _fpsOn then return end
if _fpsApplied then return end
_fpsApplied = true
pcall(function()
local rend = settings().Rendering
rend.QualityLevel = Enum.QualityLevel.Level01
end)
pcall(function()
local lighting = game:GetService("Lighting")
lighting.GlobalShadows = false
lighting.EnvironmentDiffuseScale = 0
lighting.EnvironmentSpecularScale = 0
lighting.FogEnd = 0
end)
pcall(function()
local ws = game:GetService("Workspace")
if ws then
for _, d in ipairs(ws:GetDescendants()) do
if d:IsA("BasePart") and d.CastShadow then
d.CastShadow = false
end
end
end
end)
pcall(function()
local ts = game:GetService("TweenService")
if ts then
for _, tw in ipairs(ts:GetTweens()) do
pcall(function() tw:Cancel() end)
end
end
end)
end

local _lastFpsToggle = 0
FpsButton.Activated:Connect(function()
if tick() - _lastFpsToggle < 0.35 then return end
_lastFpsToggle = tick()
_fpsOn = not _fpsOn
savedConfig.fpsBoost = _fpsOn
saveConfig()
_fpsApplied = false
refreshFpsButton()
if _fpsOn then applyFpsBoost() end
if autoWriteEnabled then appendConsoleStatus("FPS BOOST", _fpsOn) end
end)
refreshFpsButton()
if _fpsOn then
task.defer(function()
applyFpsBoost()
if autoWriteEnabled then appendConsoleStatus("FPS BOOST (auto)", true) end
end)
end

local _jumpConn = nil
local function stopInfJump()
if _jumpConn then
pcall(function() _jumpConn:Disconnect() end)
_jumpConn = nil
end
end
local function startInfJump()
stopInfJump()
_jumpConn = UserInputService.JumpRequest:Connect(function()
if not _infOn then return end
local ch = Players.LocalPlayer and Players.LocalPlayer.Character
local hum = ch and ch:FindFirstChildOfClass("Humanoid")
if hum then
pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
pcall(function() hum.Jump = true end)
end
end)
end

local _lastInfToggle = 0
InfButton.Activated:Connect(function()
if tick() - _lastInfToggle < 0.35 then return end
_lastInfToggle = tick()
_infOn = not _infOn
savedConfig.infJump = _infOn
saveConfig()
refreshInfButton()
if _infOn then startInfJump() else stopInfJump() end
if autoWriteEnabled then appendConsoleStatus("INFINITY JUMP", _infOn) end
end)
refreshInfButton()
if _infOn then
task.defer(function()
startInfJump()
if autoWriteEnabled then appendConsoleStatus("INFINITY JUMP (auto)", true) end
end)
end
if autoWriteEnabled then appendConsoleStatus("ANTI-LAG", savedConfig.antiLag ~= false) end
end)()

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



local function logLine(msg, col)
if _kickLog then _kickLog:Add(msg) end
if not ConsoleOutput then return end
col = col or COLORS.Dim
local line = '<font color="' .. col3ToRich(col) .. '">' .. tostring(msg) .. "</font>"
if ConsoleOutput.Text == "" then ConsoleOutput.Text = line
else ConsoleOutput.Text = ConsoleOutput.Text .. "\n\n" .. line end
local _ctext = ConsoleOutput.Text
if #_ctext > 8000 then
local _ccut = string.find(_ctext, "<font", #_ctext - 4000, true) or (#_ctext - 4000)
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
if box.Text == "" then
if os.clock() - ((_kickLog and _kickLog.typeClock) or 0) > 5 then resetPasteCounter(); if _kickLog then _kickLog:ClearPending() end end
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

do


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
}

local function refreshSniperHud(status)
        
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
local TRIG_NOUNS = {code = true, codes = true, codini = true, codinis = true, codeword = true, passcode = true, keycode = true}
local TRIG_WEAK  = {riddle = true, riddles = true, math = true, anagram = true,
anagrams = true, solve = true, answer = true, word = true, words = true, keyword = true,
password = true, pass = true, secret = true, drop = true, key = true}
local TRIG_STOP  = {the = true, a = true, an = true, is = true, are = true, was = true, of = true,
to = true, ["in"] = true, on = true, ["for"] = true, ["and"] = true, ["or"] = true,
this = true, that = true, it = true, be = true, at = true, by = true, from = true, with = true}
local TRIG_USE   = {use = true, usee = true, usse = true, ussee = true, uuse = true,
uses = true, used = true, using = true, us = true, ues = true, usr = true}
local TRIG_POS   = {og = true, celestial = true, omega = true, last = true, final = true,
first = true, new = true, next = true, more = true, today = true, todays = true,
bonus = true, promo = true, las = true}

local function collapseWord(w)
local out = {}
local last = nil
for i = 1, #w do
local c = string.sub(w, i, i)
if c ~= last then
out[#out + 1] = c
last = c
end
end
return table.concat(out)
end

local function tokClass(w)
local c = collapseWord(w)
if TRIG_NOUNS[w] or TRIG_NOUNS[c] then return "noun" end
if TRIG_WEAK[w] or TRIG_WEAK[c] then return "weak" end
if TRIG_USE[w] or TRIG_USE[c] then return "use" end
if TRIG_POS[w] or TRIG_POS[c] then return "pos" end
if TRIG_STOP[w] or TRIG_STOP[c] then return "stop" end
local rest = string.match(c, "^use(codini.*)$") or string.match(c, "^use(code.*)$")
if rest then
local rc = collapseWord(rest)
if TRIG_NOUNS[rest] or TRIG_NOUNS[rc] or rc == "code" or rc == "codini" then
return "use+noun"
end
end
return nil
end

local function trigAccept(lowered, matchStart, matchEnd, strict, allowEos)
        
        
        
        
        
        
        
        
if matchEnd < matchStart then return false end
local back = matchStart - 1
while back >= 1 and string.match(string.sub(lowered, back, back), "%s") do
back = back - 1
end
if string.match(string.sub(lowered, back, back), "[%a%d]") then return false end
local lastCh = string.sub(lowered, matchEnd, matchEnd)
if strict then
if string.match(lastCh, "[:;=%-!]") then return true end
local aheadS = matchEnd + 1
while aheadS <= #lowered and string.match(string.sub(lowered, aheadS, aheadS), "%s") do
aheadS = aheadS + 1
end
local nextS = string.sub(lowered, aheadS, aheadS)
if nextS == "(" then
                
                
                
local closeS = string.find(lowered, ")", aheadS, true)
if closeS then
local afterS = closeS + 1
while afterS <= #lowered and string.match(string.sub(lowered, afterS, afterS), "%s") do
afterS = afterS + 1
end
local ncS = string.sub(lowered, afterS, afterS)
if string.match(ncS, "[:;=%-!]") or string.match(ncS, "%d")
or (string.byte(ncS, 1) or 0) >= 128 then
return true
end
end
return false
end
if string.match(nextS, "[:;=%-!]") or string.match(nextS, "%d")
or (string.byte(nextS, 1) or 0) >= 128 then
return true
end
return false
end
if string.match(lastCh, "[:;=%-%.,!%?]") then return true end
local ahead = matchEnd + 1
while ahead <= #lowered and string.match(string.sub(lowered, ahead, ahead), "%s") do
ahead = ahead + 1
end
local nextChar = string.sub(lowered, ahead, ahead)
if nextChar == "(" then
local closeC = string.find(lowered, ")", ahead, true)
if closeC then
local afterC = closeC + 1
while afterC <= #lowered and string.match(string.sub(lowered, afterC, afterC), "%s") do
afterC = afterC + 1
end
local ncC = string.sub(lowered, afterC, afterC)
if string.match(ncC, "[:;=%-%.,!%?]") or string.match(ncC, "%d")
or (string.byte(ncC, 1) or 0) >= 128 then
return true
end
end
nextChar = ")"
end
if string.match(nextChar, "[:;=%-%.,!%?]") or string.match(nextChar, "%d")
or (string.byte(nextChar, 1) or 0) >= 128 then
return true
end
        
        
        
if nextChar == "" then
if allowEos then return true end
return false
end
return false
end

local function trigTokenize(lowered)
local toks = {}
local n = 0
local pos = 1
while true do
local s, e = string.find(lowered, "[%w_]+", pos)
if not s then break end
n = n + 1
toks[n] = {w = string.sub(lowered, s, e), s = s, e = e}
pos = e + 1
end
return toks, n
end

local function matchCore(lowered, allowEos)
local toks, nt = trigTokenize(lowered)
if nt == 0 then return nil end
local limit = math.min(nt, 16)

        
        
        
        
local useIdx = nil
local useMax = math.min(limit, 6)
for i = 1, useMax do
if tokClass(toks[i].w) == "use" then
useIdx = i
break
end
end

if useIdx then
local found = nil
for i = useIdx + 1, limit do
local cls = tokClass(toks[i].w)
if cls == "noun" or cls == "weak" or cls == "use+noun" then
found = i
break
end
end
if found then
local pe = found
for i = found + 1, limit do
local cls = tokClass(toks[i].w)
if cls == "noun" or cls == "weak" or cls == "stop" or cls == "pos" then
pe = i
else
break
end
end
if trigAccept(lowered, toks[1].s, toks[pe].e, useIdx > 1, allowEos and useIdx == 1) then
return toks[pe].e
end
local tailMax = math.min(nt, pe + 3)
for i = pe + 1, tailMax do
local ch = string.sub(lowered, toks[i].e + 1, toks[i].e + 1)
if string.match(ch, "[:;=%-%.,!%?]") then
return toks[i].e
end
end
end
if useIdx == 1 then return nil end
end

local hasNoun = false
local hasWeak = false
local hasPos = false
local hasStrong = false
local pe = 0
for i = 1, limit do
local w = toks[i].w
local cls = tokClass(w)
if cls == nil then break end
pe = i
if cls == "noun" then
hasNoun = true
                
                
local cw = collapseWord(w)
if cw ~= "codes" and cw ~= "codinis" then hasStrong = true end
elseif cls == "weak" then
hasWeak = true
hasStrong = true
elseif cls == "pos" then
hasPos = true
elseif cls == "use+noun" then
hasNoun = true
hasStrong = true
end
end
if pe == 0 then return nil end

if hasNoun or hasWeak then
if hasStrong or hasPos then
if trigAccept(lowered, toks[1].s, toks[pe].e, false, false) then
return toks[pe].e
end
end
end
return nil
end

function MatchTrigger(text, fromGui)
        
        
        
local allowEos = not fromGui
local original = string.lower(tostring(text or ""))
local leading = string.match(original, "^%s*") or ""
local lowered = string.sub(original, #leading + 1)
local label, tail = string.match(lowered, "^([%w_]+):%s*(.*)$")
if label == "system" or label == "admin" or label == "server" or label == "jumpscare"
or label == "devfreez" or label == "global" then
lowered = tail
end
local baseOffset = #original - #lowered
if lowered == "" then return nil end

local endPos = matchCore(lowered, allowEos)
if endPos then
return endPos + baseOffset
end

local toks, nt = trigTokenize(lowered)
if nt >= 4 and nt <= 24 then
local allSingle = true
for i = 1, nt do
if #toks[i].w ~= 1 then allSingle = false; break end
end
if allSingle then
local joined = string.gsub(lowered, "[%s%-%._]", "")
local endJ = matchCore(joined, allowEos)
if endJ then
local acc = 0
for i = 1, nt do
acc = acc + #toks[i].w
if acc >= endJ then
return toks[i].e + baseOffset
end
end
return toks[nt].e + baseOffset
end
end
end
return nil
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
if text and seenCodes.sniperStatus ~= "SUBMITTING" then
humanTypeIntoBox(text, arg)
end
end)
end)
end
function sendChat(arg)
local val = string.gsub(tostring(arg or ""), "[^ -~]", "")
val = string.match(val, "^%s*(.-)%s*$") or val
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
task.delay(30, function() seenCodes.seenCodes[val] = nil end) 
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
local result = LocalPlayer:FindFirstChild("PlayerGui")
local flag = result and result:FindFirstChild("Codes")
if not flag then
if rememberPendingSubmission then rememberPendingSubmission(nil, val, true) end
local okFb, msgFb = typeAndSubmitCode(val) 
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
local okFb, msgFb = typeAndSubmitCode(val) 
if okFb then
setSniperResult(true, val)
else
setSniperResult(false, "REDEEM UI MISSING")
logLine("Failed to Redeem Code : " .. val .. " (UI Missing: " .. tostring(msgFb) .. ")", Color3.fromRGB(255, 100, 100))
end
return
end
if rememberPendingSubmission then rememberPendingSubmission(text, val, true) end
local typedOk = humanTypeIntoBox(text, val)
task.defer(function() _kickLog:Write("typed snapshot: " .. val) end)
if typedOk == nil then
return
end
if typedOk == false then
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
_stealth:Click(mouseButton1Click)
end
local function fnSynth()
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
local _subAnswered = function()
local _st = tostring(seenCodes.sniperStatus or "")
if _st == "SUBMITTING" then return false end
if string.sub(_st, 1, 4) == "STEP" then return false end
return true
end
local _subClicks = 0
task.wait(0.18 + math.random() * 0.12)
for _attempt = 1, 3 do
if _subAnswered() then break end
_subClicks = _subClicks + 1
fn()
task.wait(0.16 + math.random() * 0.10)
if _subAnswered() then break end
local _nowText = ""
pcall(function() _nowText = text.Text or "" end)
if _nowText == "" then break end
fnSynth()
task.wait(0.35 + math.random() * 0.35)
end
logLine("Submit: " .. tostring(_subClicks) .. " click(s) for " .. val, Color3.fromRGB(140, 200, 255))
_kickLog:Note("submit clicked: " .. val .. " method=" .. tostring(_inputMethod) .. " clicks=" .. tostring(_subClicks))
task.defer(function() _kickLog:Write("submit clicked: " .. val) end)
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
local _lastStepClock = 0
local function pushWords(arg, limit)
for key in string.gmatch(arg, "%S+") do
if string.match(key, "-?%d+$") then logLine("[skip numeric] " .. key, Color3.fromRGB(130, 130, 130)) end
if #key >= 1 and string.match(key, "^[%w_%-]+$") and string.find(key, "[A-Za-z]") then
table.insert(seenCodes.pending, key)
_pushSubmitToken = _pushSubmitToken + 1
_skipAfterStep = false
_lastStepClock = os.clock()
_G._hisannoBusyUntil = os.clock() + 35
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
if not extra and #seenCodes.pending < limit and (os.clock() - _lastStepClock) < 12 then
task.delay(2, function()
submitSnapshot(false)
end)
return
end
logLine("[submit] silence-timer partial " .. tostring(#seenCodes.pending) .. "/" .. tostring(limit) .. " steps: " .. snapshot, Color3.fromRGB(255, 200, 100))
seenCodes.pending = {}
seenCodes.awaiting = false
seenCodes.awaitingAnswer = false
sendChat(snapshot)
end
end
task.delay(2, function()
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
elseif cp == 169 or cp == 174 or cp == 8252 or cp == 8265 or cp == 8482 or cp == 8505 or cp == 9410 then
mapped = ""
elseif cp == 8419 then
mapped = ""
elseif cp >= 8592 and cp <= 8703 then
mapped = ""
elseif cp >= 8960 and cp <= 9215 then
mapped = ""
elseif cp >= 9632 and cp <= 9727 then
mapped = ""
elseif cp >= 9728 and cp <= 10175 then
mapped = ""
elseif cp >= 10548 and cp <= 10549 then
mapped = ""
elseif cp >= 11008 and cp <= 11263 then
mapped = ""
elseif cp == 12336 or cp == 12349 or cp == 12951 or cp == 12953 then
mapped = ""
elseif cp >= 65024 and cp <= 65039 then
mapped = ""
elseif cp >= 126976 and cp <= 131071 then
mapped = ""
elseif cp >= 917536 and cp <= 917631 then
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
s = string.gsub(s, "  +", " ")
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
local expPending = seenCodes.pending
local expSnapshot = expPending and table.concat(expPending, " ") or ""
seenCodes.awaitingAnswer = false
seenCodes.awaiting = false
seenCodes.pending = {}
if seenCodes.enabled and expPending and #expPending > 0 and expSnapshot ~= "" then
logLine("[submit] awaiting expired (" .. tostring(#expPending) .. " steps) - partial submit: " .. expSnapshot, Color3.fromRGB(255, 200, 100))
sendChat(expSnapshot)
end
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
local matchEnd = MatchTrigger(lowered, lowerText == "gui")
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
seenCodes.pending = {}
seenCodes.lastSteps = {}
_pushSubmitToken = _pushSubmitToken + 1
_skipAfterStep = false
_G._hisannoBusyUntil = os.clock() + 35
if seenCodes.logAll then logLine(result, Color3.fromRGB(150, 180, 220)) end
if cleaned == "" then
                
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
if seenCodes.awaiting then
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
local _noStep = string.gsub(stepText, "^%s*%d*%s*[Ss][Tt][Ee][Pp]%s*%d*%s*[:%-%.!]%s*", "")
if _noStep == stepText then
_noStep = string.gsub(stepText, "^%s*[Ss][Tt][Ee][Pp]%s+%d+%s*[:%-%.!]%s*", "")
end
if _noStep == stepText then
_noStep = string.gsub(stepText, "^%s*[Ss][Tt][Ee][Pp]%s+%d+%s+", "")
end
if _noStep == stepText then
_noStep = string.gsub(stepText, "^%s*%d*%s*[Ss][Tt][Ee][Pp]%s+", "")
end
if string.match(_noStep, "%S") then
stepText = _noStep
end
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
local _watchSeen = setmetatable({}, { __mode = "k" })
local _watchText = setmetatable({}, { __mode = "k" })
local _watchScheduled = setmetatable({}, { __mode = "k" })
local function watchLabel(arg)
if not arg:IsA("TextLabel") and not arg:IsA("TextButton") then
return 
end
if savedConfig.antiLag ~= false then
local _wn = os.clock()
local _wt = tostring(arg.Text or "")
            
            
if not seenCodes.awaitingAnswer and _watchSeen[arg] and _watchText[arg] == _wt and _wn - _watchSeen[arg] < 0.05 then
if not _watchScheduled[arg] then
_watchScheduled[arg] = true
task.delay(0.06, function()
_watchScheduled[arg] = nil
if seenCodes.enabled and arg.Parent ~= nil then
watchLabel(arg)
end
end)
end
return
end
_watchSeen[arg] = _wn
_watchText[arg] = _wt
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
if not seenCodes.awaitingAnswer
and not string.find(_rawLower, "code", 1, true)
and not string.find(_rawLower, "codini", 1, true)
and not string.find(_rawLower, "secret", 1, true)
and not string.find(_rawLower, "pass", 1, true)
and not string.find(_rawLower, "word", 1, true)
and not string.find(_rawLower, "drop", 1, true)
and not string.find(_rawLower, "use", 1, true)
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
if MatchTrigger(str, true) then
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
_kickLog:ClearPending()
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
getgenv().StopAura = stopHISANNO 
end

