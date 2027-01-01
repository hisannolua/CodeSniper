#!/usr/bin/env python3
"""
Build HISANNO_Code_Sniper.lua from the two reference sources in google_drive/:
  - Ace_code_sniper_updated_2.txt            -> menu/UI (rebranded ACE -> HISANNO)
  - HISANNO_Code_Sniper_Reference.lua.txt    -> core function only (HUD + settings UI removed)
Every replacement is asserted, so a source change fails loudly instead of
silently producing a half-merged file.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ACE_PATH = ROOT / "google_drive" / "Ace_code_sniper_updated_2.txt"
HIS_PATH = ROOT / "google_drive" / "HISANNO_Code_Sniper_Reference.lua.txt"
OUT_PATH = ROOT / "HISANNO_Code_Sniper.lua"


def rep(text, old, new, count=1, label=""):
    n = text.count(old)
    assert n == count, f"rep '{label or old[:60]}': expected {count}, found {n}"
    return text.replace(old, new)


def rep_re(text, pattern, new, count=1, label=""):
    text2, n = re.subn(pattern, new, text, count=count)
    assert n == count, f"rep_re '{label or pattern[:60]}': expected {count}, found {n}"
    return text2


STEALTH_BLOCK = '''local _stealth = {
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
        writefile(self.path, table.concat(parts, "\\n"))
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

'''



# ---------------------------------------------------------------- triggers
def expanded_triggers(existing):
    """Add only on-theme CODE phrases (user feedback): tier prefixes
    OG / CELESTIAL / OMEGA (+ THE OG ...), FIRST/LAST/FINAL positions and
    USE CODE word order, plus explicit USSE/USEE typo forms.
    No new nouns (no puzzle/hint/scramble) and no 'your ...' forms."""
    seen = list(existing)
    seen_set = set(seen)

    def add(t):
        t = t.strip()
        if t and t not in seen_set:
            seen_set.add(t)
            seen.append(t)

    separators = [":", " is:", " is :", " is", " :", ";", "=", "...", "!"]
    tiers = ["og", "celestial", "omega", "the og", "the celestial", "the omega"]
    positions = ["first", "last", "final"]

    def add_phrase(p):
        for sep in separators:
            add(p + sep)

    # CORE theme: "{tier} use code", "{tier} first/last code", "{pos} {tier} code use", ...
    for tier in tiers:
        add_phrase(f"{tier} use code")
        add_phrase(f"{tier} code use")
        add_phrase(f"{tier} usecode")
        for pos in positions:
            add_phrase(f"{tier} {pos} code")
            add_phrase(f"{pos} {tier} code")
            add_phrase(f"{tier} {pos} code use")
            add_phrase(f"{pos} {tier} code use")
            add_phrase(f"{pos} {tier} use code")
            add_phrase(f"{tier} {pos} use code")
    for pos in positions:
        add_phrase(f"{pos} code")
        add_phrase(f"{pos} code use")
        add_phrase(f"{pos} use code")
    add_phrase("code use")
    add_phrase("more code")
    add_phrase("more codes")
    add("more code ?")
    add("more code?")
    add("more codes ?")
    add("more codes?")

    # CODINI theme (user: THE LAST CODINI IS: / USE CODINI: / USE CODINI IS: /
    # OG LAST CODINI IS: ...): mirror of the CODE family with the new noun
    for tier in tiers:
        add_phrase(f"{tier} use codini")
        add_phrase(f"{tier} codini use")
        add_phrase(f"{tier} usecodini")
        for pos in positions:
            add_phrase(f"{tier} {pos} codini")
            add_phrase(f"{pos} {tier} codini")
            add_phrase(f"{tier} {pos} codini use")
            add_phrase(f"{pos} {tier} codini use")
            add_phrase(f"{pos} {tier} use codini")
            add_phrase(f"{tier} {pos} use codini")
    for pos in positions:
        add_phrase(f"{pos} codini")
        add_phrase(f"{pos} codini use")
        add_phrase(f"{pos} use codini")
        add_phrase(f"the {pos} codini")
    add_phrase("use codini")
    add_phrase("codini use")
    add_phrase("usecodini")
    add_phrase("more codini")
    add_phrase("more codinis")
    add("more codini ?")
    add("more codini?")
    add("more codinis ?")
    add("more codinis?")
    for base in ["usse codini", "usee codini", "ussee codini", "uuse codini"]:
        add_phrase(base)

    # Same tier/position theme for riddle/math (original file already had tier blocks for them)
    for tier in tiers:
        for pos in positions:
            add_phrase(f"{tier} {pos} riddle")
            add_phrase(f"{tier} {pos} math")

    # Explicit typo forms of USE CODE (also auto-generated by buildReadyPhrases, but listed explicitly)
    typo_bases = ["usse code", "usee code", "ussee code", "uuse code"]
    for base in typo_bases:
        add_phrase(base)
        for tier in tiers:
            add_phrase(f"{tier} {base}")
        for pos in positions:
            add_phrase(f"{pos} {base}")

    return seen

ENGINE_LUA = '''    local TRIG_NOUNS = {code = true, codes = true, codini = true, codinis = true, codeword = true, passcode = true, keycode = true}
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
        -- strict: "use" was not the first word, so require an explicit hard
        -- separator (":", "=", ";", "!", "-") right after the phrase. Sentence
        -- text like "Press E to use the code." or "how to use code?" stays out.
        -- allowEos: only phrases that contain "use" (USE CODE / USE THE OG CODINI
        -- without a colon, as requested) may end the string. Plain noun phrases
        -- ("CODES", "CODE", "MORE CODES", GUI labels) need a real separator -
        -- the old engine behaved that way, and accepting them made "CODES" a
        -- trigger that wiped the words already collected.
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
                -- "USE THIS CODE(HUH):" - bracketed noise right after the phrase;
                -- accept only when a real separator follows the closing bracket
                -- (so "Press E to use code (free)" stays rejected).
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
        -- allowEos: only a "USE ... CODE/CODINI" phrase may end the line without
        -- a separator (user rule: USE + CODE present => trigger). Plain nouns
        -- (CODES / CODE / CODINI labels) need a real separator, like before.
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

        -- "use" may be anywhere near the start of the announcement, not only the
        -- first word: "HUH THE USE THIS CODE IS:", "THE OG USE CODE:", "USE OG CODE:".
        -- When it is not the first word we require an explicit separator (":", "=", ...)
        -- after the phrase so plain GUI text like "Press E to use code" never triggers.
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
                -- "codes"/"codinis" alone are NOT a trigger (a "CODES" label
                -- in the game GUI fired one and wiped the collected words).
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
        -- fromGui: a GUI label ("USE CODE", "CODES" on the redeem window) must
        -- carry a real separator; only announcements/chat may trigger on a bare
        -- "USE CODE" without a colon.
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

'''


def main():
    ace_lines = ACE_PATH.read_text(encoding="utf-8").splitlines()
    his_lines = HIS_PATH.read_text(encoding="utf-8").splitlines()
    assert len(ace_lines) == 1240, len(ace_lines)
    assert len(his_lines) == 1767, len(his_lines)

    # original triggers
    his_text = HIS_PATH.read_text(encoding="utf-8")
    m = re.search(r"triggers = \{(.*?)\n        \}", his_text, re.S)
    assert m, "triggers block not found"
    orig_triggers = re.findall(r'"([^"]*)"', m.group(1))
    all_triggers = expanded_triggers(orig_triggers)
    for t in all_triggers:
        assert '"' not in t and "\\" not in t, t
    print(f"triggers: {len(orig_triggers)} -> {len(all_triggers)} (+{len(all_triggers)-len(orig_triggers)})")
    for t in all_triggers:
        low = t.lower()
        assert "puzzle" not in low and "scramble" not in low and "hint" not in low, t
        assert not re.search(r"\byour\b", low), t
    for ex in ["og use code:", "celestial first code:", "omega last code:", "last og code use:", "usse code:", "usee code:"]:
        assert ex in all_triggers, ex

    # ================================================================ SEG A
    seg_a = "\n".join(ace_lines[0:395])  # lines 1-395 (incl. aceCodeBox)

    seg_a = rep(seg_a,
        "if getgenv and getgenv().StopAura then pcall(getgenv().StopAura) end",
        "if getgenv and getgenv().StopHISANNO then pcall(getgenv().StopHISANNO) end\n"
        "if getgenv and getgenv().StopAura then pcall(getgenv().StopAura) end",
        label="stop-previous")

    seg_a = rep(seg_a,
        'local CONFIG_FILE = "ace_code_sniper_auto_redeem_test_config.json"',
        'local CONFIG_FILE = "hisanno_code_sniper_config.json"\n'
        'local OLD_CONFIG_FILE = "ace_code_sniper_auto_redeem_test_config.json" -- Ace-era config, read once for migration',
        label="config-file")

    seg_a = rep(seg_a,
        "    riddleSolver = false,\n}",
        "    riddleSolver = false,\n    spamSubmit = false,\n    fastRedeem = true,\n    logAll = true,\n}",
        label="savedConfig-defaults")

    seg_a = rep(seg_a,
        '    if type(isfile) == "function" and type(readfile) == "function"\n'
        '    and isfile(CONFIG_FILE) then\n'
        '        local decoded = HttpService:JSONDecode(readfile(CONFIG_FILE))',
        '    if type(isfile) == "function" and type(readfile) == "function" then\n'
        '        local cfgFile = nil\n'
        '        if isfile(CONFIG_FILE) then cfgFile = CONFIG_FILE\n'
        '        elseif isfile(OLD_CONFIG_FILE) then cfgFile = OLD_CONFIG_FILE end\n'
        '        if cfgFile then\n'
        '        local decoded = HttpService:JSONDecode(readfile(cfgFile))',
        label="config-load-file")

    seg_a = rep(seg_a,
        '            if type(decoded.riddleSolver) == "boolean" then savedConfig.riddleSolver = decoded.riddleSolver end\n'
        '        end\n'
        '    end\n'
        'end)',
        '            if type(decoded.riddleSolver) == "boolean" then savedConfig.riddleSolver = decoded.riddleSolver end\n'
        '            if type(decoded.spamSubmit) == "boolean" then savedConfig.spamSubmit = decoded.spamSubmit end\n'
        '            if type(decoded.fastRedeem) == "boolean" then savedConfig.fastRedeem = decoded.fastRedeem end\n'
        '            if type(decoded.logAll) == "boolean" then savedConfig.logAll = decoded.logAll end\n'
        '        end\n'
        '        end\n'
        '    end\n'
        'end)',
        label="config-load-fields")

    seg_a = rep(seg_a,
        "            riddleSolver = savedConfig.riddleSolver,\n",
        "            riddleSolver = savedConfig.riddleSolver,\n"
        "            spamSubmit = savedConfig.spamSubmit,\n"
        "            fastRedeem = savedConfig.fastRedeem,\n"
        "            logAll = savedConfig.logAll,\n",
        label="config-save-fields")

    seg_a = rep_re(seg_a, r"local _seen\s+= \{\}\n", "", label="drop _seen")
    seg_a = rep_re(seg_a, r"local _capturedParts\s+= \{\}\n", "", label="drop _capturedParts")
    seg_a = rep_re(seg_a,
        r'local ACE_CASE_MODE\s+= "EXACT"\nlocal ACE_WORD_COUNT\s+= 1\n',
        "-- Word-count / case handling now lives in the HISANNO core (seenCodes.wordLimit).\n"
        "local SUBMIT_DELAY = savedConfig.fastRedeem == false and 0.03 or 0.01 -- reduced submit delay (was 0.05s waits)\n"
        "local seenCodes = nil -- assigned by the HISANNO core section below\n",
        label="state-ace-consts")

    seg_a = rep(seg_a, "typeAndSubmitCode(top)",
                "if sendChat then sendChat(top) else typeAndSubmitCode(top) end",
                label="solveRiddle->sendChat")

    seg_a = rep(seg_a, "local setStatus, flashCode, appendToBox\n",
                "local setStatus, flashCode\n", label="forward-status")
    seg_a = rep(seg_a, "local clearAceCapture\n",
                "local clearHisannoCapture\n"
                "local typeAndSubmitCode, sendChat, setCodes, MatchTrigger, CleanAnswer, MentionTrigger, runSelfTest\n",
                label="forward-core")

    seg_a = rep(seg_a,
        'if p.Name == "ACECodeSniperUI" or p.Name == "SourcesHubRedeemerGui" then return true end',
        'if p.Name == "HISANNOCodeSniperUI" or p.Name == "ACECodeSniperUI" or p.Name == "SourcesHubRedeemerGui" then return true end',
        label="isOurGui")

    seg_a = rep(seg_a, "local function typeAndSubmitCode(code)",
                "function typeAndSubmitCode(code)", label="typeAndSubmit-def")

    n05 = seg_a.count("task.wait(0.05)")
    assert n05 == 3, f"task.wait(0.05) count {n05}"
    seg_a = seg_a.replace("task.wait(0.05)", "task.wait(SUBMIT_DELAY)")
    seg_a = rep(seg_a, "task.wait(0.2)", "task.wait(0.05)", label="strategy2-open-wait")



    seg_a = rep(seg_a,
        'local _autoAccept           = savedConfig.autoSubmit\n',
        'local _autoAccept           = savedConfig.autoSubmit\nlocal _inputMethod          = "phone"\nlocal _ultraF = { On = false, Token = 0, Conns = {}, DestroyClasses = { Decal = true, Texture = true, SurfaceAppearance = true, ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true, PointLight = true, SpotLight = true, SurfaceLight = true, Sound = true, BillboardGui = true, SurfaceGui = true, SpecialMesh = true, Mesh = true, Tool = true, Animation = true, Clouds = true, ForceField = true, Highlight = true, SelectionBox = true, SelectionSphere = true, ReflectionProbe = true, Atmosphere = true, Sky = true, BloomEffect = true, BlurEffect = true, ColorCorrectionEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true, SpringConstraint = true, AlignPosition = true, AlignOrientation = true, RopeConstraint = true, RodConstraint = true, HingeConstraint = true, CylindricalConstraint = true, PrismaticConstraint = true, BallSocketConstraint = true, BodyVelocity = true, BodyGyro = true, BodyPosition = true, BodyForce = true, BodyAngularVelocity = true, VectorForce = true, LinearVelocity = true, AngularVelocity = true, Torque = true, Explosion = true, Shirt = true, Pants = true, UIGradient = true, UIStroke = true } }\nfunction _ultraF.IsProtected(inst)\n    local char = nil\n    pcall(function()\n        local lp = Players and Players.LocalPlayer\n        char = lp and lp.Character\n    end)\n    if char then\n        if inst == char then\n            return true\n        end\n        local ok, inside = pcall(function() return inst:IsDescendantOf(char) end)\n        if ok and inside then\n            return true\n        end\n    end\n    return false\nend\nfunction _ultraF.AncestorNamed(o, name)\n    local p = o\n    while p ~= nil do\n        if p.Name == name then return true end\n        p = p.Parent\n    end\n    return false\nend\nfunction _ultraF.IsServiceLevel(o)\n    local par = o.Parent\n    if not par then\n        return true\n    end\n    local pc = par.ClassName\n    return pc == "PlayerGui" or pc == "PlayerScripts" or pc == "Workspace" or pc == "StarterGui" or pc == "CoreGui"\nend\nfunction _ultraF.IsAnimScript(o)\n    local nm = string.lower(o.Name or "")\n    if string.find(nm, "entry", 1, true) or string.find(nm, "board", 1, true) or string.find(nm, "leader", 1, true) or string.find(nm, "shop", 1, true) or string.find(nm, "store", 1, true) or string.find(nm, "buy", 1, true) then\n        return false\n    end\n    local anc = o.Parent\n    while anc ~= nil do\n        local anm = string.lower(anc.Name or "")\n        if string.find(anm, "liveboard", 1, true) or string.find(anm, "leaderboard", 1, true) then\n            return false\n        end\n        anc = anc.Parent\n    end\n    if string.find(nm, "anim", 1, true) then\n        return true\n    end\n    local pats = {"spin", "rotat", "bob", "tween", "idle", "bounce", "pulse", "float", "wave", "dance", "emote", "orbit", "sway", "flap", "wag", "scale", "cutscene", "icon"}\n    for _, pat in ipairs(pats) do\n        if string.find(nm, pat, 1, true) then\n            return true\n        end\n    end\n    return false\nend\nfunction _ultraF.IsCreature(o)\n    local p = o\n    local steps = 0\n    local creature = false\n    while p ~= nil and steps < 6 do\n        local nm = string.lower(p.Name or "")\n        if string.find(nm, "brainrot", 1, true) or string.find(nm, "animal", 1, true) then\n            creature = true\n            break\n        end\n        if p.ClassName == "Model" and p.FindFirstChildOfClass then\n            local hum = p:FindFirstChildOfClass("Humanoid")\n            if hum then\n                creature = true\n                break\n            end\n        end\n        p = p.Parent\n        steps = steps + 1\n    end\n    if not creature then\n        return false\n    end\n    local okIn, inside = pcall(function()\n        local lp = Players and Players.LocalPlayer\n        local char = lp and lp.Character\n        if not char then\n            return false\n        end\n        return o:IsDescendantOf(char)\n    end)\n    if okIn and inside then\n        return false\n    end\n    return true\nend\nfunction _ultraF.IsShakeScript(o)\n    local nm = string.lower(o.Name or "")\n    if string.find(nm, "shake", 1, true) or string.find(nm, "recoil", 1, true) or string.find(nm, "tremor", 1, true) or string.find(nm, "wobble", 1, true) or string.find(nm, "jitter", 1, true) or string.find(nm, "cameraoffset", 1, true) then\n        return true\n    end\n    return false\nend\nfunction _ultraF.InstallHapticBlock()\n    if _ultraF._hb then\n        return\n    end\n    _ultraF._hb = true\n    pcall(function()\n        if not (getrawmetatable and setreadonly and newcclosure and getnamecallmethod) then\n            return\n        end\n        local mt = getrawmetatable(game)\n        if not mt or not mt.__namecall then\n            return\n        end\n        local oldNC = mt.__namecall\n        setreadonly(mt, false)\n        mt.__namecall = newcclosure(function(self, ...)\n            if _ultraF.On then\n                local m = getnamecallmethod()\n                if m == "SetMotor" or m == "Play" then\n                    local cn = nil\n                    pcall(function() cn = self.ClassName end)\n                    if cn == "HapticService" then\n                        return nil\n                    end\n                elseif m == "BindToRenderStep" then\n                    local nm = select(1, ...)\n                    if type(nm) == "string" then\n                        local lnm = string.lower(nm)\n                        if string.find(lnm, "shake", 1, true) or string.find(lnm, "recoil", 1, true) or string.find(lnm, "cameraoffset", 1, true) then\n                            return nil\n                        end\n                    end\n                end\n            end\n            return oldNC(self, ...)\n        end)\n        setreadonly(mt, true)\n    end)\nend\nfunction _ultraF.FreezeInst(o)\n    local cls = o.ClassName\n    if cls == "Animator" then\n        local ok, tracks = pcall(function() return o:GetPlayingAnimationTracks() end)\n        if ok and tracks then\n            for _, tr in ipairs(tracks) do\n                pcall(function() tr:Stop(0) end)\n                pcall(function() tr:Destroy() end)\n            end\n        end\n        if not _ultraF._ah then\n            _ultraF._ah = {}\n        end\n        if not _ultraF._ah[o] then\n            _ultraF._ah[o] = true\n            pcall(function()\n                o.AnimationPlayed:Connect(function(_tr)\n                    pcall(function() _tr:Stop(0) end)\n                    pcall(function() _tr:Destroy() end)\n                end)\n            end)\n        end\n    elseif cls == "ViewportFrame" then\n        if not _ultraF.AncestorNamed(o, "HISANNOCodeSniperUI") and not _ultraF.AncestorNamed(o, "Codes") then\n            local okDesc, desc = pcall(function() return o:GetDescendants() end)\n            if okDesc and desc then\n                for _, d in ipairs(desc) do\n                    local dc = d.ClassName\n                    if dc == "Animator" then\n                        _ultraF.FreezeInst(d)\n                    elseif dc == "LocalScript" then\n                        if not _ultraF.IsServiceLevel(d) then\n                            pcall(function() d.Enabled = false end)\n                        end\n                    elseif dc == "MeshPart" then\n                        if d.TextureID ~= "" then\n                            pcall(function() d.TextureID = "" end)\n                        end\n                    end\n                end\n            end\n        end\n    elseif cls == "LocalScript" then\n        if not _ultraF.AncestorNamed(o, "HISANNOCodeSniperUI") and not _ultraF.AncestorNamed(o, "Codes") and not _ultraF.IsServiceLevel(o) and (_ultraF.IsAnimScript(o) or _ultraF.IsCreature(o) or _ultraF.IsShakeScript(o)) then\n            pcall(function() o.Enabled = false end)\n        end\n    end\nend\nfunction _ultraF.FreezeAnimations(root)\n    if not root then\n        return\n    end\n    local ok, desc = pcall(function() return root:GetDescendants() end)\n    if not ok or not desc then\n        return\n    end\n    for _, d in ipairs(desc) do\n        pcall(function() _ultraF.FreezeInst(d) end)\n    end\nend\nfunction _ultraF.CancelTweens()\n    local ok, ts = pcall(function() return game:GetService("TweenService") end)\n    if not ok or not ts then\n        return\n    end\n    local ok2, tweens = pcall(function() return ts:GetTweens() end)\n    if ok2 and tweens then\n        for _, tw in ipairs(tweens) do\n            pcall(function() tw:Cancel() end)\n        end\n    end\nend\nfunction _ultraF.ShouldDestroy(inst)\n    local cls = inst.ClassName\n    local byClass = _ultraF.DestroyClasses[cls]\n    local byName = false\n    if cls == "Model" or cls == "Part" or cls == "MeshPart" or cls == "Folder" or cls == "UnionOperation" then\n        local nm = string.lower(inst.Name or "")\n        if string.find(nm, "cutscene", 1, true) or string.find(nm, "particle", 1, true) or string.find(nm, "confetti", 1, true) or string.find(nm, "firework", 1, true) then\n            byName = true\n        end\n    end\n    if cls == "Frame" or cls == "ImageLabel" or cls == "ScreenGui" then\n        local nm2 = string.lower(inst.Name or "")\n        if string.find(nm2, "flash", 1, true) or string.find(nm2, "whiteout", 1, true) or string.find(nm2, "blackout", 1, true) or string.find(nm2, "vignette", 1, true) then\n            if not _ultraF.AncestorNamed(inst, "Codes") then\n                byName = true\n            end\n        end\n    end\n    if not byClass and not byName then\n        return false\n    end\n    if _ultraF.IsProtected(inst) then\n        return false\n    end\n    if _ultraF.AncestorNamed(inst, "HISANNOCodeSniperUI") then\n        return false\n    end\n    if byClass and (cls == "BillboardGui" or cls == "SurfaceGui") then\n        local okDesc, desc = pcall(function() return inst:GetDescendants() end)\n        if okDesc and desc then\n            for _, d in ipairs(desc) do\n                local dc = d.ClassName\n                if dc == "Frame" or dc == "TextButton" or dc == "ImageButton" or dc == "TextBox" then\n                    return false\n                end\n            end\n        end\n    end\n    return true\nend\nfunction _ultraF.SweepRoot(root)\n    if not root then\n        return 0\n    end\n    local removed = 0\n    local hullF = Enum and Enum.CollisionFidelity and Enum.CollisionFidelity.Hull or nil\n    local perfF = Enum and Enum.RenderFidelity and Enum.RenderFidelity.Performance or nil\n    local descendants = root:GetDescendants()\n    local _syield = 0\n    local _stok = _ultraF.Token\n    for _, inst in ipairs(descendants) do\n        _syield = _syield + 1\n        if _syield >= 768 then\n            _syield = 0\n            if _ultraF.On == false or _ultraF.Token ~= _stok then\n                return removed\n            end\n            task.wait()\n        end\n        if inst.Parent ~= nil then\n            if _ultraF.ShouldDestroy(inst) then\n                if pcall(function() inst:Destroy() end) then\n                    removed = removed + 1\n                end\n            else\n                local icls = inst.ClassName\n                if icls == "Animator" or icls == "LocalScript" or icls == "MeshPart" or icls == "ViewportFrame" then\n                    pcall(function()\n                        _ultraF.FreezeInst(inst)\n                        if icls == "MeshPart" then\n                            if hullF and inst.CollisionFidelity ~= hullF then\n                                inst.CollisionFidelity = hullF\n                            end\n                            if perfF and inst.RenderFidelity ~= perfF then\n                                inst.RenderFidelity = perfF\n                            end\n                            if inst.CastShadow then\n                                inst.CastShadow = false\n                            end\n                            if inst.TextureID ~= "" and _ultraF.IsCreature(inst) then\n                                inst.TextureID = ""\n                            end\n                        end\n                    end)\n                end\n            end\n        end\n    end\n    return removed\nend\nfunction _ultraF.Sweep()\n    if _G._hisannoBusyUntil and os.clock() < _G._hisannoBusyUntil then\n        return 0\n    end\n    local ws = game:GetService("Workspace")\n    local removed = _ultraF.SweepRoot(ws)\n    pcall(function()\n        for _, _si in ipairs(ws:GetDescendants()) do\n            if _si:IsA("BasePart") and _si.CastShadow then\n                _si.CastShadow = false\n            end\n        end\n    end)\n    pcall(function()\n        ws.Terrain.WaterWaveSize = 0\n        ws.Terrain.WaterWaveSpeed = 0\n        ws.Terrain.WaterTransparency = 1\n        ws.Terrain.Decoration = false\n        ws.GlobalWindSpeed = 0\n    end)\n    pcall(function()\n        local cam = ws.CurrentCamera\n        if cam then\n            cam.CameraType = Enum.CameraType.Custom\n        end\n    end)\n    local lighting = game:GetService("Lighting")\n    pcall(function()\n        lighting.GlobalShadows = false\n        lighting.EnvironmentDiffuseScale = 0\n        lighting.EnvironmentSpecularScale = 0\n    end)\n    pcall(function() lighting.Technology = Enum.Technology.Voxel end)\n    pcall(function()\n        local rend = settings().Rendering\n        if rend.QualityLevel ~= Enum.QualityLevel.Level01 then\n            rend.QualityLevel = Enum.QualityLevel.Level01\n        end\n    end)\n    for _, inst in ipairs(lighting:GetDescendants()) do\n        local cls = inst.ClassName\n        if cls == "Atmosphere" or cls == "Sky" or cls == "BloomEffect" or cls == "BlurEffect" or cls == "ColorCorrectionEffect" or cls == "SunRaysEffect" or cls == "DepthOfFieldEffect" or _ultraF.ShouldDestroy(inst) then\n            pcall(function() inst:Destroy() end)\n        end\n    end\n    pcall(function()\n        removed = removed + _ultraF.SweepRoot(game:GetService("SoundService"))\n    end)\n    pcall(function()\n        local lp = Players and Players.LocalPlayer\n        local pg = lp and lp:FindFirstChildOfClass("PlayerGui")\n        if pg then\n            removed = removed + _ultraF.SweepRoot(pg)\n        end\n    end)\n    pcall(function()\n        removed = removed + _ultraF.SweepRoot(game:GetService("StarterGui"))\n    end)\n    if not _ultraF._fz then\n        _ultraF._fz = true\n        pcall(function() _ultraF.FreezeAnimations(game:GetService("PlayerScripts")) end)\n    end\n    pcall(function() _ultraF.CancelTweens() end)\n    return removed\nend\nfunction _ultraF.SetMode(on)\n    _ultraF.On = on\n    for _, c in ipairs(_ultraF.Conns) do\n        pcall(function() c:Disconnect() end)\n    end\n    _ultraF.Conns = {}\n    _ultraF.Token = _ultraF.Token + 1\n    local myToken = _ultraF.Token\n    if not on then\n        return\n    end\n    _ultraF.InstallHapticBlock()\n    local removed = _ultraF.Sweep()\n    local function watch(root)\n        if not root then\n            return\n        end\n        pcall(function()\n            _ultraF.Conns[#_ultraF.Conns + 1] = root.DescendantAdded:Connect(function(inst)\n                if _ultraF.On and _ultraF.Token == myToken then\n                    pcall(function()\n                        if inst:IsA("BasePart") and inst.CastShadow then\n                            inst.CastShadow = false\n                        end\n                    end)\n                    if _ultraF.ShouldDestroy(inst) then\n                        pcall(function() inst:Destroy() end)\n                    else\n                        local icls = inst.ClassName\n                        if icls == "Animator" or icls == "LocalScript" or icls == "MeshPart" or icls == "ViewportFrame" then\n                            pcall(function()\n                                _ultraF.FreezeInst(inst)\n                                if icls == "MeshPart" then\n                                    if Enum and Enum.CollisionFidelity and inst.CollisionFidelity ~= Enum.CollisionFidelity.Hull then\n                                        inst.CollisionFidelity = Enum.CollisionFidelity.Hull\n                                    end\n                                    if Enum and Enum.RenderFidelity and inst.RenderFidelity ~= Enum.RenderFidelity.Performance then\n                                        inst.RenderFidelity = Enum.RenderFidelity.Performance\n                                    end\n                                    if inst.TextureID ~= "" and _ultraF.IsCreature(inst) then\n                                        inst.TextureID = ""\n                                    end\n                                end\n                            end)\n                        end\n                    end\n                end\n            end)\n        end)\n    end\n    watch(game:GetService("Workspace"))\n    pcall(function() watch(game:GetService("PlayerScripts")) end)\n    pcall(function() watch(game:GetService("Lighting")) end)\n    pcall(function() watch(game:GetService("SoundService")) end)\n    pcall(function()\n        local lp = Players and Players.LocalPlayer\n        watch(lp and lp:FindFirstChildOfClass("PlayerGui"))\n    end)\n    task.spawn(function()\n        local _utick = 0\n        while _ultraF.On and _ultraF.Token == myToken do\n            task.wait(1)\n            if _ultraF.On and _ultraF.Token == myToken then\n                pcall(function()\n                    if not _ultraF._hs then\n                        _ultraF._hs = game:GetService("HapticService")\n                    end\n                    local hs = _ultraF._hs\n                    if hs and Enum.UserInputType and Enum.VibrationMotor then\n                        local inputs = {Enum.UserInputType.Gamepad1, Enum.UserInputType.Gamepad2, Enum.UserInputType.Gamepad3, Enum.UserInputType.Gamepad4}\n                        local motors = {Enum.VibrationMotor.Large, Enum.VibrationMotor.Small, Enum.VibrationMotor.LeftTrigger, Enum.VibrationMotor.RightTrigger}\n                        for _, inp in ipairs(inputs) do\n                            for _, mot in ipairs(motors) do\n                                pcall(function() hs:SetMotor(inp, mot, 0) end)\n                            end\n                        end\n                    end\n                end)\n                pcall(function()\n                    local lp = Players and Players.LocalPlayer\n                    local ch = lp and lp.Character\n                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")\n                    if hum then\n                        local co = hum.CameraOffset\n                        if co ~= Vector3.new(0, 0, 0) then\n                            hum.CameraOffset = Vector3.new(0, 0, 0)\n                        end\n                    end\n                end)\n                pcall(function() _ultraF.CancelTweens() end)\n                _utick = _utick + 1\n                if _utick >= 20 then\n                    _utick = 0\n                    _ultraF.Sweep()\n                end\n            end\n        end\n    end)\n    return removed\nend\n',
        label="insertmode-state-var")
    seg_a = rep(seg_a,
        '    logAll = true,\n',
        '    logAll = true,\n    ultraMode = false,\n    antiLag = true,\n    fpsBoost = false,\n    infJump = false,\n',
        label="ultramode-config-default")

    seg_a = rep(seg_a,
        '            if type(decoded.logAll) == "boolean" then savedConfig.logAll = decoded.logAll end\n',
        '            if type(decoded.logAll) == "boolean" then savedConfig.logAll = decoded.logAll end\n            if type(decoded.ultraMode) == "boolean" then savedConfig.ultraMode = decoded.ultraMode end\n            if type(decoded.antiLag) == "boolean" then savedConfig.antiLag = decoded.antiLag end\n            if type(decoded.fpsBoost) == "boolean" then savedConfig.fpsBoost = decoded.fpsBoost end\n            if type(decoded.infJump) == "boolean" then savedConfig.infJump = decoded.infJump end\n',
        label="ultramode-config-load")

    seg_a = rep(seg_a,
        '            logAll = savedConfig.logAll,\n',
        '            logAll = savedConfig.logAll,\n            ultraMode = savedConfig.ultraMode,\n            antiLag = savedConfig.antiLag,\n            fpsBoost = savedConfig.fpsBoost,\n            infJump = savedConfig.infJump,\n',
        label="ultramode-config-save")


    seg_a = rep(seg_a, "function typeAndSubmitCode(code)",
        'pcall(function()\n    if type(readfile) == \"function\" and type(isfile) == \"function\" and isfile(\"HISANNO_kick_pending.txt\") then\n        local raw = nil\n        pcall(function() raw = readfile(\"HISANNO_kick_pending.txt\") end)\n        local pm = nil\n        local pt = nil\n        if raw then\n            pm, pt = string.match(raw, \"^([^|]+)|(%d+)\")\n        end\n        _kickLog:ClearPending()\n        if pm then\n            _kickLog:Note(\"previous session pending marker method=\" .. tostring(pm))\n        end\n    end\n    _kickLog:Note(\"session start method=\" .. tostring(_inputMethod) .. \" place=\" .. tostring(game.PlaceId))\nend)\n\nfunction typeAndSubmitCode(code)',
        label="anti-kick-hook")
    seg_a = rep(seg_a, "function typeAndSubmitCode(code)",
        'local _humanTypeToken = 0\nlocal function humanTypeIntoBox(box, code)\n    if not box then\n        return false\n    end\n    _humanTypeToken = _humanTypeToken + 1\n    local myToken = _humanTypeToken\n    _kickLog.code = code\n    _kickLog.method = _inputMethod\n    _kickLog.typeClock = os.clock()\n    _kickLog.box = box\n    _kickLog.boxText = nil\n    _kickLog.typedOk = nil\n    _kickLog.via = _inputMethod\n    _kickLog.attempts = nil\n    _kickLog.sets = 0\n    _kickLog:ArmPending()\n    _kickLog:Note(\"type-start method=\" .. tostring(_kickLog.method) .. \" code=\" .. tostring(code) .. \" boxBefore=\" .. _kickLog:BoxText() .. \" focused=\" .. _kickLog:Focused())\n    local stripped = string.gsub(code, \"%s\", \"\")\n    local function boxMatches(text)\n        if text == code then\n            return true\n        end\n        return stripped ~= code and text == stripped\n    end\n    local cur = \"\"\n    pcall(function() cur = box.Text or \"\" end)\n    local prefix = 0\n    local maxCommon = math.min(#cur, #code)\n    while prefix < maxCommon and string.sub(cur, prefix + 1, prefix + 1) == string.sub(code, prefix + 1, prefix + 1) do\n        prefix = prefix + 1\n    end\n    if prefix < #cur then\n        pcall(function() box.Text = string.sub(code, 1, prefix) end)\n        _kickLog.sets = _kickLog.sets + 1\n    end\n    local i = prefix + 1\n    while i <= #code do\n        if myToken ~= _humanTypeToken then\n            return nil\n        end\n        local chunk = string.sub(code, 1, math.min(i + 2, #code))\n        pcall(function() box.Text = chunk end)\n        _kickLog.sets = _kickLog.sets + 1\n        i = i + 3\n        task.wait(0.03 + math.random() * 0.05)\n    end\n    if myToken ~= _humanTypeToken then\n        return nil\n    end\n    local final = \"\"\n    pcall(function() final = box.Text or \"\" end)\n    if not boxMatches(final) then\n        pcall(function() box.Text = code end)\n        pcall(function() final = box.Text or \"\" end)\n    end\n    _kickLog.boxText = final\n    _kickLog.typedOk = boxMatches(final) == true\n    _kickLog.via = \"phone progressive3 paced\"\n    _kickLog.attempts = 1\n    _kickLog:Note(\"typed via=\" .. tostring(_kickLog.via) .. \" attempts=\" .. tostring(_kickLog.attempts) .. \" sets=\" .. tostring(_kickLog.sets) .. \" ok=\" .. tostring(_kickLog.typedOk) .. \" box=\" .. _kickLog:BoxText() .. \" focused=\" .. _kickLog:Focused())\n    return (myToken == _humanTypeToken) and _kickLog.typedOk == true\nend\n\nfunction typeAndSubmitCode(code)',
        label="human-typing-helper")

    seg_a = rep(seg_a,
        "local function clickButton(btn)\n    if not btn then return false end\n    local methods = {}",
        STEALTH_BLOCK + "local function clickButton(btn)\n    if not btn then return false end\n    _stealth:Click(btn)\n    local methods = {}",
        label="stealth-real-click-button")


    seg_a = rep(seg_a,
        '            if box then\n                pcall(function() box.Text = code end)\n                task.wait(SUBMIT_DELAY)\n                if submitBtn then clickButton(submitBtn) end\n                fireBoxFocusLost(box)\n                return true, "submitted via PlayerGui.Codes"\n            end',
        '            if box then\n                humanTypeIntoBox(box, code)\n                if submitBtn then clickButton(submitBtn) end\n                return true, "submitted via PlayerGui.Codes"\n            end',
        label="human-type-strategy1")

    seg_a = rep(seg_a,
        '    pcall(function() box.Text = code end)\n    task.wait(SUBMIT_DELAY)',
        '    humanTypeIntoBox(box, code)',
        label="human-type-strategy2")
    seg_a = rep(seg_a,
        '            if box then\n                humanTypeIntoBox(box, code)\n                if submitBtn then clickButton(submitBtn) end\n',
        '            if box then\n                humanTypeIntoBox(box, code)\n                fireBoxFocusLost(box)\n                if submitBtn then clickButton(submitBtn) end\n',
        label="strategy1-focuslost")








    seg_a = rep(seg_a, "        if box then break end\n        task.wait(0.1)",
                "        if box then break end\n        task.wait(0.03)", label="poll-wait")

    seg_a = seg_a.replace("aceCodeBox", "hisannoCodeBox")

    # ================================================================ SEG GUI
    seg_gui = "\n".join(ace_lines[395:939])  # lines 396-939

    seg_gui = rep(seg_gui, '{"ACECodeSniperUI", "AutoTypeCodesUI", "ACEPaste"}',
                  '{"HISANNOCodeSniperUI", "ACECodeSniperUI", "AutoTypeCodesUI", "HISANNOPaste", "ACEPaste"}',
                  count=2, label="cleanup-gui-names")
    seg_gui = rep(seg_gui, 'GUI.Name = "ACECodeSniperUI"', 'GUI.Name = "HISANNOCodeSniperUI"', label="gui-name")
    seg_gui = rep(seg_gui, 'BackgroundImage.Name = "ACEBackground"', 'BackgroundImage.Name = "HISANNOBackground"', label="bg-name")
    seg_gui = rep(seg_gui, "Window.Size = UDim2.fromOffset(310, 370)",
                  "Window.Size = UDim2.fromOffset(310, 406)", label="window-height")
    seg_gui = rep(seg_gui, "(viewport.Y - 16) / 370)", "(viewport.Y - 16) / 406)", label="window-fit")
    seg_gui = rep(seg_gui, "Settings.Size = UDim2.new(1, 0, 0, 154)",
                  "Settings.Size = UDim2.new(1, 0, 0, 192)", label="settings-height")
    seg_gui = rep(seg_gui, "Console.Position = UDim2.fromOffset(17, 216)",
                  "Console.Position = UDim2.fromOffset(17, 254)", label="console-y")
    seg_gui = rep(seg_gui, "UDim2.new(0.5, -70, 0, 346)", "UDim2.new(0.5, -70, 0, 384)", label="footer-y")
    seg_gui = rep(seg_gui,
        'makeLabel(Header, "Title", "ACE CODE SNIPER", UDim2.fromOffset(180, 25)',
        'makeLabel(Header, "Title", "HISANNO CODE SNIPER", UDim2.fromOffset(220, 25)',
        label="title")

    seg_gui = rep(seg_gui,
        "    savedConfig.codeSniper = autoWriteEnabled\n    saveConfig()\n",
        "    if autoWriteEnabled then _autoAccept = true; savedConfig.autoSubmit = true end\n"
        "    savedConfig.codeSniper = autoWriteEnabled\n    saveConfig()\n"
        "    if setCodes then setCodes(autoWriteEnabled) end\n",
        label="toggle->setCodes")

    seg_gui = rep(seg_gui,
        "AutoWriteButton.Activated:Connect(toggleAutoWrite)\n"
        "AutoWriteButton.MouseButton1Click:Connect(toggleAutoWrite)\n"
        "AutoWriteButton.InputBegan:Connect(function(input)\n"
        "    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then\n"
        "        toggleAutoWrite()\n"
        "    end\n"
        "end)",
        "AutoWriteButton.Activated:Connect(toggleAutoWrite)",
        label="master-switch-single-binding")

    seg_gui = rep(seg_gui, "if tick() - lastToggleTime < 0.15 then return end",
                  "if tick() - lastToggleTime < 0.35 then return end", label="master-toggle-debounce")

    seg_gui = rep(seg_gui,
        "    button.Activated:Connect(toggleState)\n"
        "    button.MouseButton1Click:Connect(toggleState)\n"
        "    button.InputBegan:Connect(function(input)\n"
        "        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then\n"
        "            toggleState()\n"
        "        end\n"
        "    end)",
        "    button.Activated:Connect(toggleState)",
        label="state-button-single-binding")
    seg_gui = rep(seg_gui,
        '            for _, featureName in ipairs({"Auto submit", "Riddle solver", "Retype invalid"}) do\n',
        '            for _, featureName in ipairs({"Auto submit", "Riddle solver", "Retype invalid"}) do\n',
        label="insertmode-feature-list")
    seg_gui = rep(seg_gui,
        '            for _, featureName in ipairs({"Auto submit", "Riddle solver", "Retype invalid"}) do\n',
        '            for _, featureName in ipairs({"Auto submit", "Riddle solver", "Retype invalid", "ULTRA MODE"}) do\n',
        label="ultramode-feature-list")


    seg_gui = rep(seg_gui,
        'Settings.Size = UDim2.new(1, 0, 0, 192)\n',
        'Settings.Size = UDim2.new(1, 0, 0, 236)\n',
        label="settings-height-extend")

    seg_gui = rep(seg_gui,
        'Console.Position = UDim2.fromOffset(17, 254)\n',
        'Console.Position = UDim2.fromOffset(17, 298)\n',
        label="console-position-shift")

    seg_gui = rep(seg_gui,
        'Window.Size = UDim2.fromOffset(310, 406)\n',
        'Window.Size = UDim2.fromOffset(310, 450)\n',
        label="window-height-extend")


    seg_gui = rep(seg_gui, "if tick() - lastSubToggle < 0.15 then return end",
                  "if tick() - lastSubToggle < 0.35 then return end", label="state-button-debounce")

    seg_gui = rep(seg_gui,
        'local BrandImage = Instance.new("ImageLabel")\nBrandImage.Name = "Logo"\nBrandImage.Size = UDim2.fromScale(1, 1)\nBrandImage.BackgroundTransparency = 1\nBrandImage.Image = "rbxassetid://71891923282375"\nBrandImage.ScaleType = Enum.ScaleType.Fit\nBrandImage.Parent = BrandMark\naddCorner(BrandImage, 15)',
        'local BrandImage = Instance.new("TextLabel")\nBrandImage.Name = "Logo"\nBrandImage.Size = UDim2.fromScale(1, 1)\nBrandImage.BackgroundTransparency = 1\nBrandImage.Text = "H"\nBrandImage.Font = Enum.Font.GothamBlack\nBrandImage.TextSize = 20\nBrandImage.TextColor3 = COLORS.Accent\nBrandImage.Parent = BrandMark\naddCorner(BrandImage, 15)',
        label="brand-icon-H")

    seg_gui = rep(seg_gui,
        "Minus.Activated:Connect(decr)\n"
        "Minus.MouseButton1Click:Connect(decr)\n"
        "Plus.Activated:Connect(incr)\n"
        "Plus.MouseButton1Click:Connect(incr)",
        "Minus.Activated:Connect(decr)\n"
        "Plus.Activated:Connect(incr)",
        label="counter-single-binding")

    seg_gui = rep(seg_gui,
        "local function decr()\n"
        "    _submitAfter = math.max(1, _submitAfter - 1)\n"
        "    Count.Text = tostring(_submitAfter)\n"
        "    savedConfig.submitAfter = _submitAfter\n"
        "    clearAceCapture()\n"
        "    saveConfig()\n"
        "end",
        "local function decr()\n"
        "    _submitAfter = math.max(1, _submitAfter - 1)\n"
        "    Count.Text = tostring(_submitAfter)\n"
        "    savedConfig.submitAfter = _submitAfter\n"
        "    if seenCodes then\n"
        "        seenCodes.wordLimit = _submitAfter\n"
        "        seenCodes.pending = {}\n"
        "        seenCodes.awaiting = false\n"
        "        seenCodes.awaitingAnswer = false\n"
        "    end\n"
        "    clearHisannoCapture()\n"
        "    saveConfig()\n"
        "end",
        label="decr-sync")

    seg_gui = rep(seg_gui,
        "local function incr()\n"
        "    _submitAfter += 1\n"
        "    Count.Text = tostring(_submitAfter)\n"
        "    savedConfig.submitAfter = _submitAfter\n"
        "    clearAceCapture()\n"
        "    saveConfig()\n"
        "end",
        "local function incr()\n"
        "    _submitAfter += 1\n"
        "    Count.Text = tostring(_submitAfter)\n"
        "    savedConfig.submitAfter = _submitAfter\n"
        "    if seenCodes then\n"
        "        seenCodes.wordLimit = _submitAfter\n"
        "        seenCodes.pending = {}\n"
        "        seenCodes.awaiting = false\n"
        "        seenCodes.awaitingAnswer = false\n"
        "    end\n"
        "    clearHisannoCapture()\n"
        "    saveConfig()\n"
        "end",
        label="incr-sync")

    seg_gui = seg_gui.replace("clearAceCapture", "clearHisannoCapture")
    seg_gui = seg_gui.replace("aceCodeBox", "hisannoCodeBox")

    seg_gui = rep(seg_gui,
        'local DiscordFooter = makeLabel(Window, "DiscordFooter", "discord.gg/aceduels",',
        'local BrandFooter = makeLabel(Window, "BrandFooter", "HISANNO",',
        label="footer")
    seg_gui = seg_gui.replace("DiscordFooter.", "BrandFooter.")

    seg_gui = rep(seg_gui,
        "RetypeState.Position = UDim2.new(1, -50, 0.5, -10)",
        "RetypeState.Position = UDim2.new(1, -50, 0.5, -10)\n"
        "\n"
        'local TestCard = makeCard("SelfTest", UDim2.fromOffset(17, 147), UDim2.fromOffset(276, 38))\n'
        'makeLabel(TestCard, "Title", "Self-test (fake announcements)", UDim2.new(0, 190, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)\n'
        'local TestButton = Instance.new("TextButton")\n'
        'TestButton.Name = "Test"\n'
        'TestButton.Size = UDim2.fromOffset(62, 26)\n'
        'TestButton.Position = UDim2.new(1, -70, 0.5, -13)\n'
        'TestButton.BackgroundColor3 = COLORS.Control\n'
        'TestButton.BorderSizePixel = 0\n'
        'TestButton.AutoButtonColor = false\n'
        'TestButton.Active = true\n'
        'TestButton.Text = "TEST"\n'
        'TestButton.TextSize = 11\n'
        'TestButton.TextColor3 = COLORS.Text\n'
        'TestButton.Font = Enum.Font.GothamBold\n'
        'TestButton.ZIndex = 5\n'
        'TestButton.Parent = TestCard\n'
        'addCorner(TestButton, 6)\n'
        'addStroke(TestButton, COLORS.White, 1, 0.88)\n'
        'local lastTestTime = 0\n'
        'local function onTestButton()\n'
        '    if tick() - lastTestTime < 0.5 then return end\n'
        '    lastTestTime = tick()\n'
        '    if runSelfTest then runSelfTest() end\n'
        'end\n'
        'TestButton.Activated:Connect(onTestButton)',
        label="testcard")
    seg_gui = rep(seg_gui,
        'local TestCard = makeCard("SelfTest", UDim2.fromOffset(17, 147), UDim2.fromOffset(276, 38))\n',
        'local InsertCard = makeCard("InputMethod", UDim2.fromOffset(17, 191), UDim2.fromOffset(276, 38))\nmakeLabel(InsertCard, "Title", "Input method", UDim2.new(1, -160, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)\nlocal MethodButton = Instance.new("TextLabel")\nMethodButton.Name = "Method"\nMethodButton.Size = UDim2.fromOffset(132, 24)\nMethodButton.Position = UDim2.new(1, -144, 0.5, -12)\nMethodButton.BackgroundColor3 = COLORS.Control\nMethodButton.BorderSizePixel = 0\nMethodButton.Text = "Phone fast"\nMethodButton.TextSize = 11\nMethodButton.TextColor3 = COLORS.White\nMethodButton.Font = Enum.Font.GothamBold\nMethodButton.ZIndex = 5\nMethodButton.Parent = InsertCard\naddCorner(MethodButton, 6)\naddStroke(MethodButton, COLORS.White, 1, 0.88)\n\nlocal TestCard = makeCard("SelfTest", UDim2.fromOffset(17, 147), UDim2.fromOffset(276, 38))\n',
        label="insertmode-card")
    seg_gui = rep(seg_gui,
        'local function scrollConsoleToBottom()\n    task.defer(function()\n        task.wait()\n        if not Console then return end\n        if updateConsoleCanvas then updateConsoleCanvas() end\n        local bottom = math.max(0, Console.AbsoluteCanvasSize.Y - Console.AbsoluteWindowSize.Y)\n        Console.CanvasPosition = Vector2.new(0, bottom)\n    end)\nend\n',
        'local _consoleFollow = true\nlocal function scrollConsoleToBottom()\n    task.defer(function()\n        task.wait()\n        if not Console then return end\n        if updateConsoleCanvas then updateConsoleCanvas() end\n        if not _consoleFollow then return end\n        local bottom = math.max(0, Console.AbsoluteCanvasSize.Y - Console.AbsoluteWindowSize.Y)\n        Console.CanvasPosition = Vector2.new(0, bottom)\n    end)\nend\n',
        label="console-follow-tail")

    seg_gui = rep(seg_gui,
        'ConsoleOutput:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateConsoleCanvas)\ntask.defer(updateConsoleCanvas)\n',
        'ConsoleOutput:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateConsoleCanvas)\ntask.defer(updateConsoleCanvas)\nConsole:GetPropertyChangedSignal("CanvasPosition"):Connect(function()\n    local gap = Console.AbsoluteCanvasSize.Y - (Console.CanvasPosition.Y + Console.AbsoluteWindowSize.Y)\n    _consoleFollow = gap <= 48\nend)\n',
        label="console-follow-signal")
    seg_gui = rep(seg_gui,
        'local _consoleFollow = true\n',
        'local _consoleFollow = true\nlocal _consoleProgrammatic = false\n',
        label="console-programmatic-decl")

    seg_gui = rep(seg_gui,
        'local function scrollConsoleToBottom()\n    task.defer(function()\n        task.wait()\n        if not Console then return end\n        if updateConsoleCanvas then updateConsoleCanvas() end\n        if not _consoleFollow then return end\n        local bottom = math.max(0, Console.AbsoluteCanvasSize.Y - Console.AbsoluteWindowSize.Y)\n        Console.CanvasPosition = Vector2.new(0, bottom)\n    end)\nend\n',
        'local _scrollQueued = false\nlocal function scrollConsoleToBottom()\n    if _scrollQueued then return end\n    _scrollQueued = true\n    task.defer(function()\n        task.wait()\n        _scrollQueued = false\n        if not Console then return end\n        local function goBottom()\n            if not _consoleFollow then return end\n            if updateConsoleCanvas then updateConsoleCanvas() end\n            _consoleProgrammatic = true\n            local bottom = math.max(0, Console.AbsoluteCanvasSize.Y - Console.AbsoluteWindowSize.Y)\n            Console.CanvasPosition = Vector2.new(0, bottom)\n            task.defer(function()\n                _consoleProgrammatic = false\n            end)\n        end\n        goBottom()\n        task.wait()\n        goBottom()\n    end)\nend\n',
        label="console-follow-v2")

    seg_gui = rep(seg_gui,
        'Console:GetPropertyChangedSignal("CanvasPosition"):Connect(function()\n    local gap = Console.AbsoluteCanvasSize.Y - (Console.CanvasPosition.Y + Console.AbsoluteWindowSize.Y)\n    _consoleFollow = gap <= 48\nend)\n',
        'Console:GetPropertyChangedSignal("CanvasPosition"):Connect(function()\n    if _consoleProgrammatic then\n        _consoleProgrammatic = false\n        return\n    end\n    local gap = Console.AbsoluteCanvasSize.Y - (Console.CanvasPosition.Y + Console.AbsoluteWindowSize.Y)\n    _consoleFollow = gap <= 8\nend)\n',
        label="console-watcher-v2")


    seg_gui = rep(seg_gui,
        'Console.Position = UDim2.fromOffset(17, 298)\n',
        'Console.Position = UDim2.fromOffset(17, 312)\n',
        label="console-position-312")

    seg_gui = rep(seg_gui,
        'local BrandFooter = makeLabel(Window, "BrandFooter", "HISANNO", UDim2.fromOffset(140, 19), UDim2.new(0.5, -70, 0, 384), 10, COLORS.White, Enum.Font.GothamBold)\n',
        'local BrandFooter = makeLabel(Window, "BrandFooter", "HISANNO", UDim2.fromOffset(140, 14), UDim2.new(0.5, -70, 0, 298), 10, COLORS.White, Enum.Font.GothamBold)\n',
        label="brandfooter-above-console")

    seg_gui = rep(seg_gui,
        'Window.Size = UDim2.fromOffset(310, 450)\n',
        'Window.Size = UDim2.fromOffset(310, 464)\n',
        label="window-height-464")
    seg_gui = rep(seg_gui,
        'BrandFooter.ZIndex = 3\n',
        'BrandFooter.ZIndex = 3\n\nlocal UltraButton = Instance.new("TextButton")\nUltraButton.Name = "UltraMode"\nUltraButton.Size = UDim2.fromOffset(68, 18)\nUltraButton.Position = UDim2.new(1, -78, 1, -23)\nUltraButton.BackgroundColor3 = COLORS.Control\nUltraButton.BorderSizePixel = 0\nUltraButton.AutoButtonColor = false\nUltraButton.Active = true\nUltraButton.Text = "ULTRA"\nUltraButton.TextSize = 9\nUltraButton.TextColor3 = COLORS.White\nUltraButton.Font = Enum.Font.GothamBold\nUltraButton.ZIndex = 5\nUltraButton.Parent = Window\naddCorner(UltraButton, 6)\nlocal UltraOutline = addStroke(UltraButton, COLORS.White, 1, 0.88)\nfeatureStates["ULTRA MODE"] = savedConfig.ultraMode == true\nlocal function refreshUltraButton()\n    UltraButton.BackgroundColor3 = _ultraF.On and COLORS.Accent or COLORS.Control\n    UltraButton.TextColor3 = _ultraF.On and COLORS.Window or COLORS.White\n    UltraOutline.Transparency = _ultraF.On and 0.62 or 0.88\nend\nrefreshUltraButton()\nlocal _lastUltraToggle = 0\nUltraButton.Activated:Connect(function()\n    if tick() - _lastUltraToggle < 0.35 then return end\n    _lastUltraToggle = tick()\n    local nowOn = not _ultraF.On\n    local removed = _ultraF.SetMode(nowOn)\n    savedConfig.ultraMode = nowOn\n    saveConfig()\n    featureStates["ULTRA MODE"] = nowOn\n    refreshUltraButton()\n    if autoWriteEnabled then\n        if nowOn then\n            appendConsoleStatus("ULTRA MODE -" .. tostring(removed or 0) .. " decor removed", true)\n        else\n            appendConsoleStatus("ULTRA MODE", false)\n        end\n    end\nend)\nif savedConfig.ultraMode then\n    _ultraF.On = true\n    refreshUltraButton()\n    task.defer(function()\n        local removed = _ultraF.SetMode(true)\n        featureStates["ULTRA MODE"] = true\n        if autoWriteEnabled then\n            appendConsoleStatus("ULTRA MODE (auto) -" .. tostring(removed or 0) .. " decor removed", true)\n        end\n    end)\nend\n\n\n(function()\nlocal FpsButton = Instance.new(\"TextButton\")\nFpsButton.Name = \"FpsBoost\"\nFpsButton.Size = UDim2.fromOffset(56, 18)\nFpsButton.Position = UDim2.new(1, -140, 1, -23)\nFpsButton.BackgroundColor3 = COLORS.Control\nFpsButton.BorderSizePixel = 0\nFpsButton.AutoButtonColor = false\nFpsButton.Active = true\nFpsButton.Text = \"FPS+\"\nFpsButton.TextSize = 9\nFpsButton.TextColor3 = COLORS.White\nFpsButton.Font = Enum.Font.GothamBold\nFpsButton.ZIndex = 5\nFpsButton.Parent = Window\naddCorner(FpsButton, 6)\nlocal FpsOutline = addStroke(FpsButton, COLORS.White, 1, 0.88)\n\nlocal InfButton = Instance.new(\"TextButton\")\nInfButton.Name = \"InfJump\"\nInfButton.Size = UDim2.fromOffset(56, 18)\nInfButton.Position = UDim2.new(1, -202, 1, -23)\nInfButton.BackgroundColor3 = COLORS.Control\nInfButton.BorderSizePixel = 0\nInfButton.AutoButtonColor = false\nInfButton.Active = true\nInfButton.Text = \"INF JUMP\"\nInfButton.TextSize = 9\nInfButton.TextColor3 = COLORS.White\nInfButton.Font = Enum.Font.GothamBold\nInfButton.ZIndex = 5\nInfButton.Parent = Window\naddCorner(InfButton, 6)\nlocal InfOutline = addStroke(InfButton, COLORS.White, 1, 0.88)\n\nlocal _fpsOn = savedConfig.fpsBoost == true\nlocal _infOn = savedConfig.infJump == true\nlocal _fpsApplied = false\n\nlocal function refreshFpsButton()\n    FpsButton.BackgroundColor3 = _fpsOn and COLORS.Accent or COLORS.Control\n    FpsButton.TextColor3 = _fpsOn and COLORS.Window or COLORS.White\n    FpsOutline.Transparency = _fpsOn and 0.62 or 0.88\nend\n\nlocal function refreshInfButton()\n    InfButton.BackgroundColor3 = _infOn and COLORS.Accent or COLORS.Control\n    InfButton.TextColor3 = _infOn and COLORS.Window or COLORS.White\n    InfOutline.Transparency = _infOn and 0.62 or 0.88\nend\n\nlocal function applyFpsBoost()\n    if not _fpsOn then return end\n    if _fpsApplied then return end\n    _fpsApplied = true\n    pcall(function()\n        local rend = settings().Rendering\n        rend.QualityLevel = Enum.QualityLevel.Level01\n    end)\n    pcall(function()\n        local lighting = game:GetService(\"Lighting\")\n        lighting.GlobalShadows = false\n        lighting.EnvironmentDiffuseScale = 0\n        lighting.EnvironmentSpecularScale = 0\n        lighting.FogEnd = 0\n    end)\n    pcall(function()\n        local ws = game:GetService(\"Workspace\")\n        if ws then\n            for _, d in ipairs(ws:GetDescendants()) do\n                if d:IsA(\"BasePart\") and d.CastShadow then\n                    d.CastShadow = false\n                end\n            end\n        end\n    end)\n    pcall(function()\n        local ts = game:GetService(\"TweenService\")\n        if ts then\n            for _, tw in ipairs(ts:GetTweens()) do\n                pcall(function() tw:Cancel() end)\n            end\n        end\n    end)\nend\n\nlocal _lastFpsToggle = 0\nFpsButton.Activated:Connect(function()\n    if tick() - _lastFpsToggle < 0.35 then return end\n    _lastFpsToggle = tick()\n    _fpsOn = not _fpsOn\n    savedConfig.fpsBoost = _fpsOn\n    saveConfig()\n    _fpsApplied = false\n    refreshFpsButton()\n    if _fpsOn then applyFpsBoost() end\n    if autoWriteEnabled then appendConsoleStatus(\"FPS BOOST\", _fpsOn) end\nend)\nrefreshFpsButton()\nif _fpsOn then\n    task.defer(function()\n        applyFpsBoost()\n        if autoWriteEnabled then appendConsoleStatus(\"FPS BOOST (auto)\", true) end\n    end)\nend\n\nlocal _jumpConn = nil\nlocal function stopInfJump()\n    if _jumpConn then\n        pcall(function() _jumpConn:Disconnect() end)\n        _jumpConn = nil\n    end\nend\nlocal function startInfJump()\n    stopInfJump()\n    _jumpConn = UserInputService.JumpRequest:Connect(function()\n        if not _infOn then return end\n        local ch = Players.LocalPlayer and Players.LocalPlayer.Character\n        local hum = ch and ch:FindFirstChildOfClass(\"Humanoid\")\n        if hum then\n            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)\n            pcall(function() hum.Jump = true end)\n        end\n    end)\nend\n\nlocal _lastInfToggle = 0\nInfButton.Activated:Connect(function()\n    if tick() - _lastInfToggle < 0.35 then return end\n    _lastInfToggle = tick()\n    _infOn = not _infOn\n    savedConfig.infJump = _infOn\n    saveConfig()\n    refreshInfButton()\n    if _infOn then startInfJump() else stopInfJump() end\n    if autoWriteEnabled then appendConsoleStatus(\"INFINITY JUMP\", _infOn) end\nend)\nrefreshInfButton()\nif _infOn then\n    task.defer(function()\n        startInfJump()\n        if autoWriteEnabled then appendConsoleStatus(\"INFINITY JUMP (auto)\", true) end\n    end)\nend\nif autoWriteEnabled then appendConsoleStatus(\"ANTI-LAG\", savedConfig.antiLag ~= false) end\nend)()',
        label="ultramode-button")




    # ================================================================ SEG B
    seg_b = "\n".join(ace_lines[939:964])  # col3ToRich, setStatus, flashCode
    seg_b += (
        "\n\n-- HISANNO core logger: same menu console as setStatus, also usable while turning off.\n"
        "local function logLine(msg, col)\n"
        "    if _kickLog then _kickLog:Add(msg) end\n"
        "    if not ConsoleOutput then return end\n"
        "    col = col or COLORS.Dim\n"
        '    local line = \'<font color="\' .. col3ToRich(col) .. \'">\' .. tostring(msg) .. "</font>"\n'
        '    if ConsoleOutput.Text == "" then ConsoleOutput.Text = line\n'
        '    else ConsoleOutput.Text = ConsoleOutput.Text .. "\\n\\n" .. line end\n'
'    local _ctext = ConsoleOutput.Text\n'
'    if #_ctext > 8000 then\n'
'        local _ccut = string.find(_ctext, "<font", #_ctext - 4000, true) or (#_ctext - 4000)\n'
'        ConsoleOutput.Text = string.sub(_ctext, _ccut)\n'
'    end\n'
        "    scrollConsoleToBottom()\n"
        "end"
    )

    # ================================================================ SEG C
    seg_c1 = "\n".join(ace_lines[964:1074])   # lines 965-1074
    seg_c2 = "\n".join(ace_lines[1127:1140])  # lines 1128-1140
    seg_c = seg_c1 + "\n\n-- The Ace paste-to-box helper was replaced by pushWords() in the HISANNO core below.\n\n" + seg_c2
    seg_c = rep(seg_c,
        "local function resetPasteCounter() _capturedParts = {} end\n"
        "clearAceCapture = function() _capturedParts = {} end",
        "local function resetPasteCounter()\n"
        "    if seenCodes then\n"
        "        seenCodes.pending = {}\n"
        "        seenCodes.awaiting = false\n"
        "        seenCodes.awaitingAnswer = false\n"
        "    end\n"
        "end\n"
        "clearHisannoCapture = function()\n"
        "    if seenCodes then\n"
        "        seenCodes.pending = {}\n"
        "        seenCodes.awaiting = false\n"
        "        seenCodes.awaitingAnswer = false\n"
        "    end\n"
        "end",
        label="reset-capture")
    seg_c = rep(seg_c,
        "if box.Text == \"\" then resetPasteCounter()\n",
        "if box.Text == \"\" then\n            if os.clock() - ((_kickLog and _kickLog.typeClock) or 0) > 5 then resetPasteCounter(); if _kickLog then _kickLog:ClearPending() end end\n        ",
        label="watcher-blank-guard")
    seg_c = seg_c.replace("aceCodeBox", "hisannoCodeBox")
    seg_c = rep(seg_c, "    task.wait(0.04)", "    task.wait(0.01)", label="feedback-watch-wait")

    # ================================================================ SEG D
    seg_d_lines_before = his_lines[142:143]  # line 143 comment
    seg_d_rest = "\n".join(his_lines[775:1662])  # lines 776-1662 (refreshSniperHud .. setCodes)

    trig_lines = ",\n".join(f'            "{t}"' for t in all_triggers)
    init_block = (
        "    local _wordLimit = savedConfig.submitAfter or 3\n"
        "    _wordLimit = math.floor(_wordLimit)\n"
        "    if _wordLimit < 1 then _wordLimit = 1 elseif _wordLimit > 10 then _wordLimit = 10 end\n"
        "    seenCodes = {\n"
        "        enabled = _enabled,\n"
        "        spam = savedConfig.spamSubmit == true,\n"
        "        fast = savedConfig.fastRedeem ~= false,\n"
        "        wordLimit = _wordLimit,\n"
        "        logAll = savedConfig.logAll ~= false,\n"
        "        awaiting = false,\n"
        "        awaitingAnswer = false,\n"
        '        lastCode = "",\n'
        '        sniperStatus = "READY",\n'
        "        lastSteps = {},\n"
        "        pending = {},\n"
        "        seenCodes = {},\n"
        "        seenMessages = {},\n"
        "    }\n"
    )
    seg_d = "\n".join(seg_d_lines_before) + "\n" + init_block + "\n" + seg_d_rest

    # HUD status functions -> menu console
    seg_d = rep(seg_d,
        "    local function refreshSniperHud(status)\n"
        "        if status then\n"
        "            seenCodes.sniperStatus = status\n"
        "        end\n"
        "        local words = #seenCodes.pending > 0 and seenCodes.pending or seenCodes.lastSteps\n"
        "        if sniperHudRender then\n"
        "            pcall(sniperHudRender, words, seenCodes.wordLimit, seenCodes.sniperStatus, seenCodes.enabled)\n"
        "        end\n"
        "    end\n"
        "    local function setSniperResult(success, detail)\n"
        '        seenCodes.sniperStatus = success and "SUCCESS" or "FAILED"\n'
        '        if detail and detail ~= "" then\n'
        '            seenCodes.sniperStatus = seenCodes.sniperStatus .. " · " .. tostring(detail)\n'
        "        end\n"
        "        refreshSniperHud()\n"
        "    end",
        "    local function refreshSniperHud(status)\n"
        "        -- HUD removed: status is tracked in seenCodes and mirrored to the HISANNO menu console.\n"
        "        if status then\n"
        "            seenCodes.sniperStatus = status\n"
        "        end\n"
        "    end\n"
        "    local function setSniperResult(success, detail)\n"
        '        seenCodes.sniperStatus = success and "SUCCESS" or "FAILED"\n'
        '        if detail and detail ~= "" then\n'
        '            seenCodes.sniperStatus = seenCodes.sniperStatus .. " · " .. tostring(detail)\n'
        "            if success then\n"
        '                setStatus("Success: " .. tostring(detail), COLORS.Green)\n'
        "                flashCode(detail, COLORS.Green)\n"
        "            else\n"
        '                setStatus("Failed: " .. tostring(detail), COLORS.Red)\n'
        "            end\n"
        "        end\n"
        "    end",
        label="hud->console")

    # trigger bucket optimisation (first-letter buckets; matcher only ever matches at pos 1)
    # --- FAST TRIGGER ENGINE (O(n) keyword matcher replaces the 136k-variant phrase list)
    _eng_i = seg_d.index("    local triggerReady = nil\n")
    _eng_j = seg_d.index("    function CleanAnswer(text, matchEnd)", _eng_i)
    seg_d = seg_d[:_eng_i] + ENGINE_LUA + seg_d[_eng_j:]

    # --- sendChat slice edits
    i0 = seg_d.index("    function sendChat(arg)")
    i1 = seg_d.index("    local function pushWords(arg, limit)")
    sl = seg_d[i0:i1]

    sl = rep(sl,
        "        local val = arg\n        val = string.upper(val)\n",
        "        local val = arg\n        val = string.upper(val)\n"
        "        if not _autoAccept then\n"
        '            logLine("Captured (auto submit off): " .. val, Color3.fromRGB(200, 220, 255))\n'
        "            findFirstChild(val)\n"
        "            return\n"
        "        end\n",
        label="sendChat-autosubmit-gate")

    sl = rep(sl,
        "        seenCodes.seenCodes[val] = true\n",
        "        seenCodes.seenCodes[val] = true\n"
        "        task.delay(30, function() seenCodes.seenCodes[val] = nil end) -- was permanent; expire so a reposted code can redeem again\n",
        label="sendChat-dedupe-expiry")

    sl = rep(sl,
        "                if not flag then\n"
        '                    setSniperResult(false, "UI NOT FOUND")\n'
        '                    logLine("Failed to Redeem Code : " .. val .. " (UI Not Found)", Color3.fromRGB(255, 100, 100))\n'
        "                    return\n"
        "                end",
        "                if not flag then\n"
        "                    if rememberPendingSubmission then rememberPendingSubmission(nil, val, true) end\n"
        "                    local okFb, msgFb = typeAndSubmitCode(val) -- generic fallback (Ace redeem search)\n"
        "                    if okFb then\n"
        "                        setSniperResult(true, val)\n"
        "                    else\n"
        '                        setSniperResult(false, "UI NOT FOUND")\n'
        '                        logLine("Failed to Redeem Code : " .. val .. " (UI Not Found: " .. tostring(msgFb) .. ")", Color3.fromRGB(255, 100, 100))\n'
        "                    end\n"
        "                    return\n"
        "                end",
        label="sendChat-fallback-1")

    sl = rep(sl,
        "                if not text or not mouseButton1Click then\n"
        '                    setSniperResult(false, "REDEEM UI MISSING")\n'
        '                    logLine("Failed to Redeem Code : " .. val .. " (UI Missing)", Color3.fromRGB(255, 100, 100))\n'
        "                    return\n"
        "                end",
        "                if not text or not mouseButton1Click then\n"
        "                    if rememberPendingSubmission then rememberPendingSubmission(nil, val, true) end\n"
        "                    local okFb, msgFb = typeAndSubmitCode(val) -- generic fallback (Ace redeem search)\n"
        "                    if okFb then\n"
        "                        setSniperResult(true, val)\n"
        "                    else\n"
        '                        setSniperResult(false, "REDEEM UI MISSING")\n'
        '                        logLine("Failed to Redeem Code : " .. val .. " (UI Missing: " .. tostring(msgFb) .. ")", Color3.fromRGB(255, 100, 100))\n'
        "                    end\n"
        "                    return\n"
        "                end",
        label="sendChat-fallback-2")

    sl = rep(sl,
        "                text.Text = val\n",
        "                if rememberPendingSubmission then rememberPendingSubmission(text, val, true) end\n"
        "                text.Text = val\n",
        label="sendChat-remember")

    sl = rep(sl,
        "                if seenCodes.fast then\n"
        "                    task.wait(0.01)\n"
        "                else\n"
        "                    task.wait(0.1)\n"
        "                end",
        "                if seenCodes.fast then\n"
        "                    task.wait(0.01) -- fast redeem delay\n"
        "                else\n"
        "                    task.wait(0.02) -- normal redeem delay (was 0.1s)\n"
        "                end",
        label="sendChat-delays-1")

    sl = rep(sl,
        "                task.wait(0.1)\n                if text.Text == val then",
        "                task.wait(0.02)\n                if text.Text == val then",
        label="sendChat-delays-2")

    seg_d = seg_d[:i0] + sl + seg_d[i1:]

    # --- hookNet: retry packages/net instead of giving up immediately
    seg_d = rep_re(seg_d,
        r'local result = HSN\.ReplicatedStorage:FindFirstChild\("Packages"\)\s+'
        r'local flag = result and result:FindFirstChild\("Net"\)\s+'
        r'if not flag then\s+return\s+end',
        "local flag = nil\n"
        "                for _attempt = 1, 20 do\n"
        '                    local result = HSN.ReplicatedStorage:FindFirstChild("Packages")\n'
        '                    flag = result and result:FindFirstChild("Net")\n'
        "                    if flag then\n"
        "                        break\n"
        "                    end\n"
        "                    if not seenCodes.enabled then\n"
        "                        return\n"
        "                    end\n"
        "                    task.wait(0.5)\n"
        "                end\n"
        "                if not flag then\n"
        "                    return\n"
        "                end",
        label="hookNet-retry")

    # --- AI riddle helper for external announcements (Ace feature, kept)
    seg_d = rep(seg_d,
        "    local function toastSuccess(arg)",
        "    local function isRiddleQuestion(text)\n"
        "        local lower = string.lower(tostring(text or \"\"))\n"
        '        return string.find(lower, "?", 1, true) ~= nil\n'
        '            or string.find(lower, "riddle", 1, true) ~= nil\n'
        '            or string.find(lower, "anagram", 1, true) ~= nil\n'
        '            or string.find(lower, "scramble", 1, true) ~= nil\n'
        '            or string.find(lower, "puzzle", 1, true) ~= nil\n'
        "    end\n"
        "    local function handleExternalAnnouncement(text, source)\n"
        "        local rollLowered = string.lower(tostring(text or \"\"))\n"
        "        if string.find(rollLowered, \"rolled\", 1, true) and (string.find(rollLowered, \"brainrot\", 1, true) or string.find(rollLowered, \"1 in\", 1, true)) then\n"
        "            return\n"
        "        end\n"
        "        text = normalizeAnnounceText(text)\n"
        "        if _riddleSolver and isRiddleQuestion(text) and not MatchTrigger(text)\n"
        "            and not (seenCodes.awaiting and seenCodes.awaitingAnswer) then\n"
        "            _riddleSeq = _riddleSeq + 1\n"
        "            solveRiddle(text, _riddleSeq)\n"
        "            return\n"
        "        end\n"
        "        logMessage(text, source)\n"
        "    end\n"
        "    local function toastSuccess(arg)",
        label="ai-helper-insert")

    seg_d = rep(seg_d, 'logMessage(flag, text.Title or "SYSTEM")',
                'handleExternalAnnouncement(flag, text.Title or "SYSTEM")', label="ai-hook-1")
    seg_d = rep(seg_d, 'logMessage(flag, "SYSTEM")',
                'handleExternalAnnouncement(flag, "SYSTEM")', label="ai-hook-2")
    seg_d = rep(seg_d, "logMessage(str, source)",
                "handleExternalAnnouncement(str, source)", label="ai-hook-3")

    # --- roll guard in logMessage: silently drop roll announcements
    # ("player rolled (brainrot) 1 in? ...") so they never reach the console
    # matcher or become code steps. A single-word step "ROLLED" has none of
    # the second markers and is unaffected.
    seg_d = rep(seg_d,
        "        local lowered = string.lower(result)\n"
        "        if seenCodes.sniperStatus == \"SUBMITTING\" and (\n",
        "        local lowered = string.lower(result)\n"
        "        if string.find(lowered, \"rolled\", 1, true) and (string.find(lowered, \"brainrot\", 1, true) or string.find(lowered, \"1 in\", 1, true) or string.find(lowered, \"rolled a \", 1, true) or string.find(lowered, \"rolled an \", 1, true)) then\n"
        "            return\n"
        "        end\n"
        "        if seenCodes.sniperStatus == \"SUBMITTING\" and (\n",
        label="roll-guard-logmessage")

    # --- GUI trigger gate: accept ANY matched trigger from GUI labels
    # (watchLabel already requires MatchTrigger at string start + blocklists
    # noise). Reference only accepted ^use code/^usecode, so tiered triggers
    # like "OG LAST CODE USE:" from the banner label were dropped.
    seg_d = rep(seg_d,
        "        local guiUseCode = lowerText == \"gui\" and matchEnd ~= nil and (string.match(lowered, \"^%s*use%s+code%s*[:;=%-%.,!%?]\") or string.match(lowered, \"^%s*usecode%s*[:;=%-%.,!%?]\"))\n",
        "        local guiUseCode = lowerText == \"gui\" and matchEnd ~= nil\n",
        label="gui-trigger-generalize")

    # --- GUI trigger-only: do not bail out before awaitingAnswer is set, or
    # following word announcements (multi-part drops) can never be collected.
    seg_d = rep(seg_d,
        "            if cleaned == \"\" then\n"
        "                if lowerText == \"gui\" then return end\n",
        "            if cleaned == \"\" then\n"
        "                -- gui trigger-only also waits for following word announcements (multi-part drops)\n",
        label="gui-trigger-no-bail")

    # --- logMessage prefix strip: drop "[SYSTEM] " brackets and
    # System:/Admin:/Server:/Announcement: style prefixes so the
    # start-anchored trigger matcher sees the real trigger first.
    seg_d = rep(seg_d,
        "        local result = stripHtml(arg)\n"
        "        local str = string.match(result, \"^([%w_]+):%s\")\n"
        "        if str then\n"
        "            local find = string.lower(str)\n"
        "            if string.find(find, \"jumpscare\", 1, true) or string.find(find, \"devfreez\", 1, true) then\n",
        "        local result = stripHtml(arg)\n"
        "        result = string.match(result, \"^%s*%b[]%s*(.*)$\") or result\n"
        "        local str = string.match(result, \"^([%w_]+):%s\")\n"
        "        if str then\n"
        "            local find = string.lower(str)\n"
        "            if string.find(find, \"jumpscare\", 1, true) or string.find(find, \"devfreez\", 1, true) or string.find(find, \"system\", 1, true) or string.find(find, \"admin\", 1, true) or string.find(find, \"server\", 1, true) or string.find(find, \"announcement\", 1, true) or string.find(find, \"announce\", 1, true) or string.find(find, \"broadcast\", 1, true) or string.find(find, \"notification\", 1, true) or string.find(find, \"global\", 1, true) then\n",
        label="logmessage-prefix-strip")

    # --- GUI triggers need a real separator: the redeem window has plain
    # "USE CODE" / "CODES" labels that must never start a new trigger.
    seg_d = rep(seg_d,
        "        if MatchTrigger(str) then\n",
        "        if MatchTrigger(str, true) then\n",
        label="watchlabel-gui-strict-trigger")

    # --- logMessage: a GUI-sourced text needs a real separator too, otherwise
    # a plain "USE CODE" label forwarded during awaiting would wipe the words.
    seg_d = rep(seg_d,
        "        local matchEnd = MatchTrigger(lowered)\n",
        "        local matchEnd = MatchTrigger(lowered, lowerText == \"gui\")\n",
        label="logmessage-gui-strict-trigger")

    # --- watchLabel: same bracket-prefix strip for its trigger check.
    seg_d = rep(seg_d,
        "        local result = stripHtml(text)\n"
        "        local str = string.lower(result)\n",
        "        local result = stripHtml(text)\n"
        "        result = string.match(result, \"^%s*%b[]%s*(.*)$\") or result\n"
        "        local str = string.lower(result)\n",
        label="watchlabel-prefix-strip")

    # --- after prefix strip, trim the leftover leading space(s) so the
    # start-anchored matcher sees the trigger at position 1.
    seg_d = rep(seg_d,
        "                result = string.sub(result, #str + 2)\n",
        "                result = string.sub(result, #str + 2)\n"
        "                result = string.match(result, \"^%s*(.*)$\") or result\n",
        label="prefix-strip-trim")

    # --- anti-cheat normalization: the game obfuscates EVERY announcement
    # text with Cyrillic homoglyphs + zero-width chars between letters
    # ("MORE CODE ?" arrives mixed-script). Strip zero-widths and map
    # homoglyphs to Latin before matching, on every intake channel.
    seg_d = rep(seg_d,
        "    local function logMessage(arg, lower)\n",
'    local _conf = {\n'
'        [0x410] = "A", [0x412] = "B", [0x415] = "E", [0x41A] = "K", [0x41C] = "M",\n'
'        [0x41D] = "H", [0x41E] = "O", [0x420] = "P", [0x421] = "C", [0x422] = "T", [0x425] = "X",\n'
'        [0x430] = "a", [0x432] = "b", [0x435] = "e", [0x43A] = "k", [0x43C] = "m",\n'
'        [0x43D] = "h", [0x43E] = "o", [0x440] = "p", [0x441] = "c", [0x442] = "t",\n'
'        [0x443] = "y", [0x445] = "x",\n'
'        [0x405] = "S", [0x455] = "s", [0x406] = "I", [0x456] = "i",\n'
'        [0x408] = "J", [0x458] = "j", [0x4BA] = "H", [0x4BB] = "h",\n'
'        [0x4AE] = "Y", [0x4AF] = "y", [0x500] = "D", [0x501] = "d",\n'
'        [0x391] = "A", [0x392] = "B", [0x396] = "Z", [0x395] = "E", [0x397] = "H",\n'
'        [0x399] = "I", [0x39A] = "K", [0x39C] = "M", [0x39D] = "N", [0x39F] = "O",\n'
'        [0x3A1] = "P", [0x3A4] = "T", [0x3A5] = "U", [0x3A7] = "X",\n'
'        [0x3B1] = "a", [0x3B5] = "e", [0x3B9] = "i", [0x3BA] = "k", [0x3BD] = "v",\n'
'        [0x3BF] = "o", [0x3C1] = "p", [0x3C4] = "t", [0x3C5] = "u", [0x3C7] = "x", [0x3BC] = "u",\n'
'        [0x1D00] = "A", [0x1D01] = "B", [0x1D04] = "C", [0x1D05] = "D", [0x1D07] = "E",\n'
'        [0x1D0A] = "J", [0x1D0B] = "K", [0x1D0D] = "M", [0x1D0F] = "O", [0x1D18] = "P",\n'
'        [0x1D1B] = "T", [0x1D1C] = "U", [0x1D20] = "V", [0x1D21] = "W", [0x1D22] = "Z",\n'
'        [0x26A] = "I", [0x29F] = "L", [0x274] = "N", [0x280] = "R", [0x28C] = "H", [0x28F] = "Y",\n'
'        [0xA730] = "F", [0xA731] = "S",\n'
'        [0x1D2C] = "A", [0x1D2E] = "B", [0x1D30] = "D", [0x1D31] = "E", [0x1D33] = "G",\n'
'        [0x1D34] = "H", [0x1D35] = "I", [0x1D36] = "J", [0x1D37] = "K", [0x1D38] = "L",\n'
'        [0x1D39] = "M", [0x1D3A] = "N", [0x1D3C] = "O", [0x1D3E] = "P", [0x1D3F] = "R",\n'
'        [0x1D40] = "T", [0x1D41] = "U", [0x1D42] = "W", [0x2C7D] = "V", [0x2E3] = "X", [0x2B8] = "Y",\n'
'        [0x17F] = "s", [0x210E] = "h",\n'
'        [0x2102] = "C", [0x210D] = "H", [0x2115] = "N", [0x2119] = "P", [0x211D] = "R", [0x2124] = "Z",\n'
'        [0x212C] = "B", [0x2130] = "E", [0x2131] = "F", [0x210B] = "H", [0x2110] = "I",\n'
'        [0x2112] = "L", [0x2133] = "M", [0x211B] = "R",\n'
'        [0x212D] = "C", [0x210C] = "H", [0x2111] = "I", [0x211C] = "R", [0x2128] = "Z",\n'
'        [0x212F] = "e", [0x210A] = "g", [0x2134] = "o",\n'
'    }\n'
'    local _styled = {\n'
'        {0x1D400, {}, 52}, {0x1D468, {}, 52}, {0x1D4D0, {}, 52}, {0x1D58A, {}, 52},\n'
'        {0x1D5A0, {}, 52}, {0x1D5D4, {}, 52}, {0x1D608, {}, 52}, {0x1D63C, {}, 52}, {0x1D670, {}, 52},\n'
'        {0x1D434, {}, 26}, {0x1D44E, {7}, 26},\n'
'        {0x1D538, {2, 7, 13, 15, 17, 25}, 26}, {0x1D552, {}, 26},\n'
'        {0x1D504, {2, 7, 8, 17, 25}, 26}, {0x1D51E, {}, 26},\n'
'        {0x1D49C, {1, 4, 5, 7, 8, 11, 12, 17}, 26}, {0x1D4B6, {4, 6, 14}, 26},\n'
'    }\n'
'    local _mathDigits = {0x1D7CE, 0x1D7D8, 0x1D7E2, 0x1D7EC, 0x1D7F6}\n'
'    local function _rangeOff(cp, base, holes, count)\n'
'        local off = cp - base\n'
'        if off < 0 or off >= count then\n'
'            return nil\n'
'        end\n'
'        for _, h in ipairs(holes) do\n'
'            if off == h then\n'
'                return nil\n'
'            end\n'
'        end\n'
'        return off\n'
'    end\n'
'    local function _foldUnicode(str)\n'
'        if not string.find(str, "[\\128-\\255]") and not string.find(str, "\\t", 1, true) then\n'
'            return str\n'
'        end\n'
'        local out = {}\n'
'        local i = 1\n'
'        local n = #str\n'
'        while i <= n do\n'
'            local b = string.byte(str, i)\n'
'            if b < 128 then\n'
'                out[#out + 1] = string.char(b == 9 and 32 or b)\n'
'                i = i + 1\n'
'            else\n'
'            local cp, len\n'
'            if b < 128 then\n'
'                cp, len = b, 1\n'
'            elseif b >= 194 and b < 224 then\n'
'                cp, len = b - 192, 2\n'
'            elseif b >= 224 and b < 240 then\n'
'                cp, len = b - 224, 3\n'
'            elseif b >= 240 and b < 245 then\n'
'                cp, len = b - 240, 4\n'
'            else\n'
'                cp, len = b, 1\n'
'            end\n'
'            if len > 1 then\n'
'                for k = 1, len - 1 do\n'
'                    local cb = string.byte(str, i + k)\n'
'                    if cb then\n'
'                        cp = cp * 64 + (cb - 128)\n'
'                    end\n'
'                end\n'
'            end\n'
'            local mapped = nil\n'
'            if cp >= 65281 and cp <= 65374 then\n'
'                mapped = string.char(cp - 65248)\n'
'            elseif cp == 12288 or cp == 160 or cp == 5760 or cp == 8239 or cp == 8287 or (cp >= 8192 and cp <= 8202) then\n'
'                mapped = " "\n'
'            elseif cp >= 9312 and cp <= 9331 then\n'
'                mapped = tostring(cp - 9311)\n'
'            elseif cp >= 9450 and cp <= 9475 then\n'
'                mapped = string.char(65 + cp - 9450)\n'
'            elseif cp >= 9476 and cp <= 9501 then\n'
'                mapped = string.char(97 + cp - 9476)\n'
'            elseif cp >= 9372 and cp <= 9397 then\n'
'                mapped = string.char(97 + cp - 9372)\n'
'            elseif cp >= 127248 and cp <= 127273 then\n'
'                mapped = string.char(65 + cp - 127248)\n'
'            elseif cp >= 127280 and cp <= 127305 then\n'
'                mapped = string.char(65 + cp - 127280)\n'
'            elseif cp >= 127312 and cp <= 127337 then\n'
'                mapped = string.char(65 + cp - 127312)\n'
'            elseif cp == 8203 or cp == 8204 or cp == 8205 or cp == 8288 or cp == 65279 then\n'
'                mapped = ""\n'
'            elseif cp == 169 or cp == 174 or cp == 8252 or cp == 8265 or cp == 8482 or cp == 8505 or cp == 9410 then\n'
'                mapped = ""\n'
'            elseif cp == 8419 then\n'
'                mapped = ""\n'
'            elseif cp >= 8592 and cp <= 8703 then\n'
'                mapped = ""\n'
'            elseif cp >= 8960 and cp <= 9215 then\n'
'                mapped = ""\n'
'            elseif cp >= 9632 and cp <= 9727 then\n'
'                mapped = ""\n'
'            elseif cp >= 9728 and cp <= 10175 then\n'
'                mapped = ""\n'
'            elseif cp >= 10548 and cp <= 10549 then\n'
'                mapped = ""\n'
'            elseif cp >= 11008 and cp <= 11263 then\n'
'                mapped = ""\n'
'            elseif cp == 12336 or cp == 12349 or cp == 12951 or cp == 12953 then\n'
'                mapped = ""\n'
'            elseif cp >= 65024 and cp <= 65039 then\n'
'                mapped = ""\n'
'            elseif cp >= 126976 and cp <= 131071 then\n'
'                mapped = ""\n'
'            elseif cp >= 917536 and cp <= 917631 then\n'
'                mapped = ""\n'
'            else\n'
'                mapped = _conf[cp]\n'
'                if not mapped then\n'
'                    for _, seg in ipairs(_styled) do\n'
'                        local off = _rangeOff(cp, seg[1], seg[2], seg[3])\n'
'                        if off then\n'
'                            if off < 26 then\n'
'                                mapped = string.char(65 + off)\n'
'                            else\n'
'                                mapped = string.char(97 + off - 26)\n'
'                            end\n'
'                            break\n'
'                        end\n'
'                    end\n'
'                end\n'
'                if not mapped then\n'
'                    for _, base in ipairs(_mathDigits) do\n'
'                        local off = _rangeOff(cp, base, {}, 10)\n'
'                        if off then\n'
'                            mapped = string.char(48 + off)\n'
'                            break\n'
'                        end\n'
'                    end\n'
'                end\n'
'            end\n'
'            if mapped then\n'
'                out[#out + 1] = mapped\n'
'            else\n'
'                out[#out + 1] = string.sub(str, i, i + len - 1)\n'
'            end\n'
'            i = i + len\n'
'            end\n'
'        end\n'
'        return table.concat(out)\n'
'    end\n'
'    local _adminUserIds = {[9398724867] = true, [9006293535] = true}\n'
'    local function _isAdminSender(sender)\n'
'        if sender == nil then\n'
'            return nil\n'
'        end\n'
'        local senderType = typeof(sender)\n'
'        if senderType == "number" then\n'
'            return _adminUserIds[sender] == true\n'
'        end\n'
'        if senderType == "table" then\n'
'            local uid = sender.UserId or sender.UserID or sender.userid or sender.Id or sender.id\n'
'            if uid ~= nil then\n'
'                return _adminUserIds[uid] == true\n'
'            end\n'
'            if sender.Admin == true then\n'
'                return true\n'
'            end\n'
'            return false\n'
'        end\n'
'        return nil\n'
'    end\n'
        "    local function normalizeAnnounceText(text)\n"
        "        local s = tostring(text or \"\")\n"
'        s = _foldUnicode(s)\n'
'        if string.find(s, "%w %w") then\n'
        "        local _parts = {}\n"
        "        local _start = 1\n"
        "        while true do\n"
        "            local _i = string.find(s, \" \", _start, true)\n"
        "            if not _i then\n"
        "                _parts[#_parts + 1] = string.sub(s, _start)\n"
        "                break\n"
        "            end\n"
        "            _parts[#_parts + 1] = string.sub(s, _start, _i - 1)\n"
        "            _start = _i + 1\n"
        "        end\n"
        "        local _nonempty = 0\n"
        "        local _singles = 0\n"
        "        for _, _tok in ipairs(_parts) do\n"
        "            if _tok ~= \"\" then\n"
        "                _nonempty = _nonempty + 1\n"
        "                if #_tok == 1 then\n"
        "                    _singles = _singles + 1\n"
        "                end\n"
        "            end\n"
        "        end\n"
        "        if (_nonempty >= 2 and _singles == _nonempty) or (string.find(s, \"  \", 1, true) ~= nil and _singles >= 3) then\n"
        "            local _words = {}\n"
        "            local _cur = \"\"\n"
        "            for _, _tok in ipairs(_parts) do\n"
        "                if _tok == \"\" then\n"
        "                    if _cur ~= \"\" then\n"
        "                        _words[#_words + 1] = _cur\n"
        "                        _cur = \"\"\n"
        "                    end\n"
        "                elseif #_tok == 1 then\n"
        "                    _cur = _cur .. _tok\n"
        "                else\n"
        "                    if _cur ~= \"\" then\n"
        "                        _words[#_words + 1] = _cur\n"
        "                        _cur = \"\"\n"
        "                    end\n"
        "                    _words[#_words + 1] = _tok\n"
        "                end\n"
        "            end\n"
        "            if _cur ~= \"\" then\n"
        "                _words[#_words + 1] = _cur\n"
        "            end\n"
        "            s = table.concat(_words, \" \")\n"
        "        end\n"
'        end\n'
'        s = string.gsub(s, "%s+([:;,.!?])", "%1")\n'
'        if string.sub(s, 1, 1) == " " or string.sub(s, -1) == " " then\n'
'            s = string.match(s, "^%s*(.-)%s*$") or s\n'
'        end\n'
        "        return s\n"
        "    end\n"
        "    local function logMessage(arg, lower)\n",
        label="normalize-helper-def")

    seg_d = rep(seg_d,
        "        local result = stripHtml(arg)\n",
        "        local result = stripHtml(arg)\n"
        "        result = normalizeAnnounceText(result)\n",
        label="normalize-logmessage")

    seg_d = rep(seg_d,
        "        result = string.match(result, \"^%s*%b[]%s*(.*)$\") or result\n"
        "        local str = string.lower(result)\n",
        "        result = string.match(result, \"^%s*%b[]%s*(.*)$\") or result\n"
        "        result = normalizeAnnounceText(result)\n"
        "        local str = string.lower(result)\n",
        label="normalize-watchlabel")
    seg_d = rep(seg_d,
        '    local function logMessage(arg, lower)\n',
        '    local function logMessage(arg, lower, sender)\n        if sender ~= nil and _isAdminSender(sender) == false then\n            return\n        end\n',
        label="admin-filter-logmessage")

    seg_d = rep(seg_d,
        '        logMessage(text, source)\n',
        '        if typeof(source) == "table" then\n            if _isAdminSender(source) == false then\n                return\n            end\n            logMessage(text, "ADMIN", source)\n        else\n            logMessage(text, source)\n        end\n',
        label="admin-filter-external")

    seg_d = rep(seg_d,
        '                        local source = "SYSTEM"\n                        pcall(function()\n                            if arg.TextSource then\n                                source = "PLAYER"\n                            end\n                        end)\n                        logMessage(flag, source)\n',
        '                        local source = "SYSTEM"\n                        local senderId = nil\n                        pcall(function()\n                            if arg.TextSource then\n                                senderId = arg.TextSource.UserId\n                                if _isAdminSender(senderId) == true then\n                                    source = "ADMIN"\n                                elseif senderId ~= nil then\n                                    source = "PLAYER"\n                                end\n                            end\n                        end)\n                        if senderId ~= nil and _isAdminSender(senderId) == false then\n                            return\n                        end\n                        logMessage(flag, source, senderId)\n',
        label="admin-filter-textchat")
    seg_d = rep(seg_d,
        '        local text = arg.Text\n        if text == nil or text == "" then\n            return \n        end\n',
        '        local text = arg.Text\n        if text == nil or text == "" then\n            return \n        end\n        local _rawLower = string.lower(text)\n        local _parentObj = arg.Parent\n        local _parentName = _parentObj and string.lower(_parentObj.Name) or ""\n        if not seenCodes.awaitingAnswer\n            and not string.find(_rawLower, "code", 1, true)\n            and not string.find(_rawLower, "codini", 1, true)\n            and not string.find(_rawLower, "secret", 1, true)\n            and not string.find(_rawLower, "pass", 1, true)\n            and not string.find(_rawLower, "word", 1, true)\n            and not string.find(_rawLower, "drop", 1, true)\n            and not string.find(_rawLower, "use", 1, true)\n            and not string.find(_rawLower, "jumpscare", 1, true)\n            and not string.find(_rawLower, "devfreez", 1, true)\n            and not string.find(_rawLower, "admin", 1, true)\n            and not string.find(_rawLower, "riddle", 1, true)\n            and not string.find(_rawLower, "anagram", 1, true)\n            and not string.find(_rawLower, "math", 1, true)\n            and not string.find(_parentName, "jumpscare", 1, true)\n            and not string.find(_parentName, "devfreez", 1, true)\n            and not string.find(_rawLower, "^%w %w %w ")\n            and not string.find(_rawLower, "^%w %w %w$")\n            and not string.find(_rawLower, " %w %w %w ")\n            and not string.find(_rawLower, " %w %w %w$")\n            and not string.find(text, "[\\128-\\255]") then\n            return\n        end\n',
        label="watchlabel-prefilter")

    seg_d = rep(seg_d,
        '    local function watchLabel(arg)\n        if not arg:IsA("TextLabel") and not arg:IsA("TextButton") then\n            return \n        end\n',
        '    local _watchSeen = setmetatable({}, { __mode = "k" })\n    local _watchText = setmetatable({}, { __mode = "k" })\n    local _watchScheduled = setmetatable({}, { __mode = "k" })\n    local function watchLabel(arg)\n        if not arg:IsA("TextLabel") and not arg:IsA("TextButton") then\n            return \n        end\n        if savedConfig.antiLag ~= false then\n            local _wn = os.clock()\n            local _wt = tostring(arg.Text or "")\n            -- Throttle ONLY a repeat of the SAME text. A new word in the label\n            -- always goes through (throttling by clock alone dropped words).\n            if not seenCodes.awaitingAnswer and _watchSeen[arg] and _watchText[arg] == _wt and _wn - _watchSeen[arg] < 0.05 then\n                if not _watchScheduled[arg] then\n                    _watchScheduled[arg] = true\n                    task.delay(0.06, function()\n                        _watchScheduled[arg] = nil\n                        if seenCodes.enabled and arg.Parent ~= nil then\n                            watchLabel(arg)\n                        end\n                    end)\n                end\n                return\n            end\n            _watchSeen[arg] = _wn\n            _watchText[arg] = _wt\n        end\n',
        label="watchlabel-throttle")

    seg_d = rep(seg_d,
        '                if rememberPendingSubmission then rememberPendingSubmission(text, val, true) end\n                text.Text = val\n                if seenCodes.fast then\n                    task.wait(0.01) -- fast redeem delay\n                else\n                    task.wait(0.02) -- normal redeem delay (was 0.1s)\n                end\n                local function fn()\n                    pcall(function()\n                        mouseButton1Click:Activate()\n                    end)\n                    if fireFn then\n                        pcall(function()\n                            fireFn(mouseButton1Click.MouseButton1Click)\n                        end)\n                        pcall(function()\n                            fireFn(mouseButton1Click.Activated)\n                        end)\n                    end\n                end\n                if seenCodes.spam then\n                    for val = 1, 20 do\n                        fn()\n                        task.wait()\n                    end\n                else\n                    fn()\n                end\n                task.wait(0.02)\n                if text.Text == val then\n                    text.Text = ""\n                end\n',
        '                if rememberPendingSubmission then rememberPendingSubmission(text, val, true) end\n                task.wait(0.001 + math.random() * 0.003)\n                humanTypeIntoBox(text, val)\n                local function fn()\n                    pcall(function()\n                        mouseButton1Click:Activate()\n                    end)\n                    if fireFn then\n                        pcall(function()\n                            fireFn(mouseButton1Click.MouseButton1Click)\n                        end)\n                        pcall(function()\n                            fireFn(mouseButton1Click.Activated)\n                        end)\n                    end\n                end\n                if seenCodes.spam then\n                    for val = 1, 20 do\n                        fn()\n                        task.wait(0.15)\n                    end\n                else\n                    fn()\n                end\n',
        label="humanized-sendchat")

    seg_d = rep(seg_d,
        '                local text = redeemGui and redeemGui:FindFirstChild("TextBox")\n                if text then\n                    text.Text = arg\n                end\n',
        '                local text = redeemGui and redeemGui:FindFirstChild("TextBox")\n                if text then\n                    humanTypeIntoBox(text, arg)\n                end\n',
        label="humanized-livefill")

    seg_d = rep(seg_d,
        '        if string.find(lowered, "rolled", 1, true) and (string.find(lowered, "brainrot", 1, true) or string.find(lowered, "1 in", 1, true) or string.find(lowered, "rolled a ", 1, true) or string.find(lowered, "rolled an ", 1, true)) then\n            return\n        end\n',
        '        if string.find(lowered, "rolled", 1, true) and (string.find(lowered, "brainrot", 1, true) or string.find(lowered, "1 in", 1, true) or string.find(lowered, "rolled a ", 1, true) or string.find(lowered, "rolled an ", 1, true)) then\n            return\n        end\n        if string.find(lowered, "jumpscare concert", 1, true) then\n            return\n        end\n        if string.find(lowered, "lasts", 1, true) and string.find(lowered, "min", 1, true) then\n            return\n        end\n',
        label="drop-jumpscare-concert-logmessage")

    seg_d = rep(seg_d,
        '        text = normalizeAnnounceText(text)\n        if _riddleSolver and isRiddleQuestion(text) and not MatchTrigger(text)\n',
        '        text = normalizeAnnounceText(text)\n        local _extLowered = string.lower(text)\n        if string.find(_extLowered, "jumpscare concert", 1, true) then\n            return\n        end\n        if string.find(_extLowered, "lasts", 1, true) and string.find(_extLowered, "min", 1, true) then\n            return\n        end\n        if _riddleSolver and isRiddleQuestion(text) and not MatchTrigger(text)\n',
        label="drop-jumpscare-concert-external")
    seg_d = rep(seg_d,
        '    local function logMessage(arg, lower, sender)\n',
        '    local _awaitToken = 0\n    local function armAwaitExpiry()\n        _awaitToken = _awaitToken + 1\n        local tok = _awaitToken\n        task.delay(20, function()\n            if tok == _awaitToken and seenCodes.awaitingAnswer then\n                local expPending = seenCodes.pending\n                local expSnapshot = expPending and table.concat(expPending, " ") or ""\n                seenCodes.awaitingAnswer = false\n                seenCodes.awaiting = false\n                seenCodes.pending = {}\n                if seenCodes.enabled and expPending and #expPending > 0 and expSnapshot ~= "" then\n                    logLine("[submit] awaiting expired (" .. tostring(#expPending) .. " steps) - partial submit: " .. expSnapshot, Color3.fromRGB(255, 200, 100))\n                    sendChat(expSnapshot)\n                end\n            end\n        end)\n    end\n    local function codeStepWords(text, maxWords, requireLetter)\n        local count = 0\n        for tok in string.gmatch(text, "%S+") do\n            count = count + 1\n            if count > maxWords then\n                return false\n            end\n            if not string.match(tok, "^[%w_%-]+$") then\n                return false\n            end\n            if requireLetter and not string.find(tok, "[A-Za-z]") then\n                return false\n            end\n        end\n        return count >= 1\n    end\n    local function logMessage(arg, lower, sender)\n',
        label="await-expiry-and-stepwords-decl")

    seg_d = rep(seg_d,
        '            pushWords(cleaned, seenCodes.wordLimit)\n            return \n',
        '            if codeStepWords(cleaned, math.max(3, seenCodes.wordLimit), false) then\n                pushWords(cleaned, seenCodes.wordLimit)\n            else\n                seenCodes.awaitingAnswer = true\n                armAwaitExpiry()\n                logLine("Trigger found! Waiting for answer...", Color3.fromRGB(255, 200, 100))\n            end\n            return \n',
        label="trigger-branch-wordcap")

    seg_d = rep(seg_d,
        '                seenCodes.awaitingAnswer = true\n                return \n',
        '                seenCodes.awaitingAnswer = true\n                armAwaitExpiry()\n                return \n',
        label="trigger-only-arm-expiry")

    seg_d = rep(seg_d,
        '            pushWords(result, seenCodes.wordLimit)\n            return \n',
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n            if codeStepWords(stepText, 2, true) then\n                armAwaitExpiry()\n                pushWords(stepText, seenCodes.wordLimit)\n                return\n            end\n',
        label="awaiting-step-guard")
    seg_d = rep(seg_d,
        '            if codeStepWords(cleaned, math.max(3, seenCodes.wordLimit), false) then\n                pushWords(cleaned, seenCodes.wordLimit)\n            else\n',
        '            if codeStepWords(cleaned, math.max(3, seenCodes.wordLimit), false) then\n                pushWords(cleaned, seenCodes.wordLimit)\n                if seenCodes.awaiting then\n                    seenCodes.awaitingAnswer = true\n                    armAwaitExpiry()\n                end\n            else\n',
        label="trigger-partial-arm")

    seg_d = rep(seg_d,
        '            if not flag then\n                logMessage(text, "GUI")\n            end\n            return\n        end\n    end\n',
        '            if not flag then\n                logMessage(text, "GUI")\n            end\n            return\n        elseif seenCodes.awaitingAnswer then\n            logMessage(text, "GUI")\n        end\n    end\n',
        label="watchlabel-await-forward")
    seg_d = rep(seg_d,
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n            if codeStepWords(stepText, 2, true) then\n                armAwaitExpiry()\n                pushWords(stepText, seenCodes.wordLimit)\n                return\n            end\n',
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n            if codeStepWords(stepText, 2, true) and (lowerText ~= "gui" or stepText == string.upper(stepText)) then\n                if lowerText ~= "gui" then\n                    armAwaitExpiry()\n                end\n                pushWords(stepText, seenCodes.wordLimit)\n                return\n            end\n',
        label="awaiting-gui-caps-guard")
    seg_d = rep(seg_d,
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n            if codeStepWords(stepText, 2, true) and (lowerText ~= "gui" or stepText == string.upper(stepText)) then\n                if lowerText ~= "gui" then\n                    armAwaitExpiry()\n                end\n                pushWords(stepText, seenCodes.wordLimit)\n                return\n            end\n',
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n            local stepTrim = string.match(stepText, "^%s*(.-)%s*$") or stepText\n            if codeStepWords(stepTrim, 1, true) and stepTrim == string.upper(stepTrim) and string.match(stepTrim, "^[%w_%-][%w_%-]+$") then\n                pushWords(stepTrim, seenCodes.wordLimit)\n                return\n            end\n',
        label="awaiting-step-strict")
    seg_d = rep(seg_d,
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n            local stepTrim = string.match(stepText, "^%s*(.-)%s*$") or stepText\n            if codeStepWords(stepTrim, 1, true) and stepTrim == string.upper(stepTrim) and string.match(stepTrim, "^[%w_%-][%w_%-]+$") then\n                pushWords(stepTrim, seenCodes.wordLimit)\n                return\n            end\n',
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n            local stepTrim = string.match(stepText, "^%s*(.-)%s*$") or stepText\n            local caseOk = false\n            if typeof(sender) == "table" then\n                caseOk = true\n            elseif lowerText == "gui" then\n                caseOk = stepTrim == string.upper(stepTrim)\n            else\n                caseOk = not string.match(stepTrim, "^%l+$")\n            end\n            if codeStepWords(stepTrim, 1, true) and caseOk and string.match(stepTrim, "^[%w_%-][%w_%-][%w_%-]+$") then\n                pushWords(stepTrim, seenCodes.wordLimit)\n                return\n            end\n',
        label="awaiting-step-case-by-source")

    seg_d = rep(seg_d,
        '                humanTypeIntoBox(text, val)\n',
        '                local typedOk = humanTypeIntoBox(text, val)\n                if typedOk == nil then\n                    return\n                end\n                if typedOk == false then\n                    local okFb, msgFb = typeAndSubmitCode(val)\n                    if okFb then\n                        setSniperResult(true, val)\n                    else\n                        setSniperResult(false, "UI NOT FOUND")\n                        logLine("Failed to Redeem Code : " .. val .. " (UI Not Found: " .. tostring(msgFb) .. ")", Color3.fromRGB(255, 100, 100))\n                    end\n                    return\n                end\n',
        label="sendchat-typed-fallback")
    seg_d = rep(seg_d,
        '            if codeStepWords(stepTrim, 1, true) and caseOk and string.match(stepTrim, "^[%w_%-][%w_%-][%w_%-]+$") then\n',
        '            if codeStepWords(stepTrim, 1, true) and caseOk then\n',
        label="awaiting-step-no-length-rule")
    seg_d = rep(seg_d,
        '            if codeStepWords(stepTrim, 1, true) and caseOk then\n                pushWords(stepTrim, seenCodes.wordLimit)\n                return\n            end\n        end\n',
        '            if codeStepWords(stepTrim, 1, true) and caseOk then\n                pushWords(stepTrim, seenCodes.wordLimit)\n                return\n            end\n            logLine("[skip " .. lowerText .. "] " .. string.sub(tostring(result), 1, 60), Color3.fromRGB(130, 130, 130))\n        end\n',
        label="awaiting-skip-diagnostic")

    # --- patch69: the game posts steps like "1 Step: HUH 🤌" / "3 Step KEK 🎄".
    # _foldUnicode now strips the emoji, and this removes the "N Step:" label
    # so the single code word is accepted as a step.
    seg_d = rep(seg_d,
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n'
        '            local stepTrim = string.match(stepText, "^%s*(.-)%s*$") or stepText\n',
        '            local stepText = string.gsub(result, "[^%w%-%s]", " ")\n'
        '            local _noStep = string.gsub(stepText, "^%s*%d*%s*[Ss][Tt][Ee][Pp]%s*%d*%s*[:%-%.!]%s*", "")\n'
        '            if _noStep == stepText then\n'
        '                _noStep = string.gsub(stepText, "^%s*[Ss][Tt][Ee][Pp]%s+%d+%s*[:%-%.!]%s*", "")\n'
        '            end\n'
        '            if _noStep == stepText then\n'
        '                _noStep = string.gsub(stepText, "^%s*[Ss][Tt][Ee][Pp]%s+%d+%s+", "")\n'
        '            end\n'
        '            if _noStep == stepText then\n'
        '                _noStep = string.gsub(stepText, "^%s*%d*%s*[Ss][Tt][Ee][Pp]%s+", "")\n'
        '            end\n'
        '            if string.match(_noStep, "%S") then\n'
        '                stepText = _noStep\n'
        '            end\n'
        '            local stepTrim = string.match(stepText, "^%s*(.-)%s*$") or stepText\n',
        label="patch69-step-prefix-strip")
    seg_d = rep(seg_d,
        '            logLine("[skip " .. lowerText .. "] " .. string.sub(tostring(result), 1, 60), Color3.fromRGB(130, 130, 130))\n',
        '            _skipAfterStep = true\n            logLine("[skip " .. lowerText .. "] " .. string.sub(tostring(result), 1, 60), Color3.fromRGB(130, 130, 130))\n',
        label="skipafterstep-set")


    seg_d = rep(seg_d,
        '                local visible = flag:FindFirstChild("Codes")\n                if visible and visible:IsA("GuiObject") then\n                    visible.Visible = true\n                end\n                local redeemFolder = visible and visible:FindFirstChild("CodeRedeem")\n                local text = redeemFolder and redeemFolder:FindFirstChild("TextBox")\n                local mouseButton1Click = visible and visible:FindFirstChild("Confirm")\n',
        '                local visible = flag:FindFirstChild("Codes") or flag\n                if visible:IsA("GuiObject") then\n                    visible.Visible = true\n                end\n                local redeemFolder = visible:FindFirstChild("CodeRedeem") or flag:FindFirstChild("CodeRedeem")\n                local text = (redeemFolder and redeemFolder:FindFirstChild("TextBox")) or visible:FindFirstChild("TextBox", true) or flag:FindFirstChild("TextBox", true)\n                local mouseButton1Click = (redeemFolder and redeemFolder:FindFirstChild("Confirm")) or visible:FindFirstChild("Confirm", true) or flag:FindFirstChild("Confirm", true)\n',
        label="sendchat-tolerant-ui-search")

    seg_d = rep(seg_d,
        '        local processed = matchEnd ~= nil\n        local cleaned = ""\n        if processed then\n            cleaned = CleanAnswer(result, matchEnd)\n        end\n        if processed then\n            seenCodes.awaiting = true\n            seenCodes.awaitingAnswer = false\n',
        '        local processed = matchEnd ~= nil\n        local cleaned = ""\n        if processed then\n            cleaned = CleanAnswer(result, matchEnd)\n        end\n        if processed then\n            seenCodes.awaiting = true\n            seenCodes.awaitingAnswer = false\n            seenCodes.pending = {}\n            seenCodes.lastSteps = {}\n            _pushSubmitToken = _pushSubmitToken + 1\n            _skipAfterStep = false\n            _G._hisannoBusyUntil = os.clock() + 35\n            if seenCodes.logAll then logLine(result, Color3.fromRGB(150, 180, 220)) end\n',
        label="trigger-real-text-log")



    seg_d = rep(seg_d,
        '                        task.wait(0.15)\n',
        '                        task.wait(0.03)\n',
        label="spam-interval-fast")
    seg_d = rep(seg_d,
        '                if seenCodes.spam then\n                    for val = 1, 20 do\n                        fn()\n                        task.wait(0.03)\n                    end\n                else\n                    fn()\n                end\n',
        '                for _i = 1, 20 do\n                    fn()\n                end\n'
        '                _kickLog:Note("submit clicked: " .. val .. " method=" .. tostring(_inputMethod))\n                task.defer(function() _kickLog:Write("submit clicked: " .. val) end)\n',
        label="instant-spam-submit")
    seg_d = rep(seg_d,
        '                task.wait(0.001 + math.random() * 0.003)\n                local typedOk = humanTypeIntoBox(text, val)\n',
        '                local typedOk = humanTypeIntoBox(text, val)\n',
        label="insert-nowait-pretype")
    seg_d = rep(seg_d,
        '                local typedOk = humanTypeIntoBox(text, val)\n',
        '                local typedOk = humanTypeIntoBox(text, val)\n                task.defer(function() _kickLog:Write("typed snapshot: " .. val) end)\n',
        label="kicklog-typed-snapshot")

    seg_d = rep(seg_d,
        "                local function fn()\n                    pcall(function()\n                        mouseButton1Click:Activate()\n                    end)\n",
        "                local function fn()\n                    _stealth:Click(mouseButton1Click)\n                    pcall(function()\n                        mouseButton1Click:Activate()\n                    end)\n",
        label="stealth-real-click-confirm")

    seg_a = rep(seg_a,
        "local getupvalues = (debug and debug.getupvalues) or getupvalues\n"
        "local getconns    = getconnections or (debug and debug.getconnections)\n"
        "local setupv      = (debug and debug.setupvalue) or setupvalue\n",
        "local getconns    = getconnections or (debug and debug.getconnections)\n",
        label="patch68-drop-unused-upvalue-aliases")


    # ============================================================ patch68 (anticheat)
    # Kick on code submit: the phone path fired Confirm 20x in ONE frame
    # (each fn = VIM click + Activate + 2 firesignal) => ~80 redeem handler
    # runs / remote calls per frame -> server-side anti-spam kick. Client
    # Kick hooks never fired: the kick is server-side.
    # Now: one real mouse click, wait for the game to answer (status change or
    # the box being cleared), only then a single synthetic fallback click;
    # at most 3 paced attempts. Also dropped the getrawmetatable/__namecall/
    # hookfunction(lp.Kick) anti-kick hooks (classic exploit-detect signature
    # and useless against a server kick) and the getupvalues/setupv upvalue
    # patching + getconns fire-all in clickButton/fireBoxFocusLost.
    seg_d = rep(seg_d,
        '                local function fn()\n'
        '                    _stealth:Click(mouseButton1Click)\n'
        '                    pcall(function()\n'
        '                        mouseButton1Click:Activate()\n'
        '                    end)\n'
        '                    if fireFn then\n'
        '                        pcall(function()\n'
        '                            fireFn(mouseButton1Click.MouseButton1Click)\n'
        '                        end)\n'
        '                        pcall(function()\n'
        '                            fireFn(mouseButton1Click.Activated)\n'
        '                        end)\n'
        '                    end\n'
        '                end\n',
        '                local function fn()\n'
        '                    _stealth:Click(mouseButton1Click)\n'
        '                end\n'
        '                local function fnSynth()\n'
        '                    pcall(function()\n'
        '                        mouseButton1Click:Activate()\n'
        '                    end)\n'
        '                    if fireFn then\n'
        '                        pcall(function()\n'
        '                            fireFn(mouseButton1Click.MouseButton1Click)\n'
        '                        end)\n'
        '                        pcall(function()\n'
        '                            fireFn(mouseButton1Click.Activated)\n'
        '                        end)\n'
        '                    end\n'
        '                end\n',
        label="patch68-confirm-single-click")

    seg_d = rep(seg_d,
        '                for _i = 1, 20 do\n'
        '                    fn()\n'
        '                end\n'
        '                _kickLog:Note("submit clicked: " .. val .. " method=" .. tostring(_inputMethod))\n'
        '                task.defer(function() _kickLog:Write("submit clicked: " .. val) end)\n',
        '                local _subAnswered = function()\n'
        '                    local _st = tostring(seenCodes.sniperStatus or "")\n'
        '                    if _st == "SUBMITTING" then return false end\n'
        '                    if string.sub(_st, 1, 4) == "STEP" then return false end\n'
        '                    return true\n'
        '                end\n'
        '                local _subClicks = 0\n'
        '                task.wait(0.18 + math.random() * 0.12)\n'
        '                for _attempt = 1, 3 do\n'
        '                    if _subAnswered() then break end\n'
        '                    _subClicks = _subClicks + 1\n'
        '                    fn()\n'
        '                    task.wait(0.16 + math.random() * 0.10)\n'
        '                    if _subAnswered() then break end\n'
        '                    local _nowText = ""\n'
        '                    pcall(function() _nowText = text.Text or "" end)\n'
        '                    if _nowText == "" then break end\n'
        '                    fnSynth()\n'
        '                    task.wait(0.35 + math.random() * 0.35)\n'
        '                end\n'
        '                logLine("Submit: " .. tostring(_subClicks) .. " click(s) for " .. val, Color3.fromRGB(140, 200, 255))\n'
        '                _kickLog:Note("submit clicked: " .. val .. " method=" .. tostring(_inputMethod) .. " clicks=" .. tostring(_subClicks))\n'
        '                task.defer(function() _kickLog:Write("submit clicked: " .. val) end)\n',
        label="patch68-submit-paced-retry")

    # --- patch70: no emoji anywhere in a code. The core normaliser strips them
    # from announcements, but codes also come from the AI riddle solver and from
    # sendChat() callers, so scrub the code itself too.

    seg_d = rep(seg_d,
        '        local val = arg\n'
        '        val = string.upper(val)\n',
        '        local val = string.gsub(tostring(arg or ""), "[^ -~]", "")\n'
        '        val = string.match(val, "^%s*(.-)%s*$") or val\n'
        '        val = string.upper(val)\n',
        label="patch70-sendchat-fold")

    # --- patch70: emoji removal leaves double spaces ("GLOB 🤌 GLOB" ->
    # "GLOB  GLOB"). Collapse them AFTER the spaced-letter join (which relies on
    # a double space as the word break: "U S E  C O D E:" -> "USE CODE:").
    seg_d = rep(seg_d,
        '        s = string.gsub(s, "%s+([:;,.!?])", "%1")\n',
        '        s = string.gsub(s, "  +", " ")\n'
        '        s = string.gsub(s, "%s+([:;,.!?])", "%1")\n',
        label="patch70-collapse-spaces")

    seg_d = rep(seg_d,
        '                local text = redeemGui and redeemGui:FindFirstChild("TextBox")\n'
        '                if text then\n'
        '                    humanTypeIntoBox(text, arg)\n'
        '                end\n',
        '                local text = redeemGui and redeemGui:FindFirstChild("TextBox")\n'
        '                if text and seenCodes.sniperStatus ~= "SUBMITTING" then\n'
        '                    humanTypeIntoBox(text, arg)\n'
        '                end\n',
        label="patch68-prefill-no-submit-race")

    seg_a = rep_re(seg_a,
        r"local function clickButton\(btn\)\n    if not btn then return false end\n    _stealth:Click\(btn\)\n[\s\S]*?\n(?=local function fireBoxFocusLost\(box\))",
        'local function clickButton(btn)\n'
        '    if not btn then return false end\n'
        '    _stealth:Click(btn)\n'
        '    task.wait(0.12 + math.random() * 0.08)\n'
        '    local actOk = pcall(function() btn:Activate() end)\n'
        '    if not actOk then\n'
        '        pcall(function() btn.Activated:Fire() end)\n'
        '    end\n'
        '    task.wait(0.10 + math.random() * 0.06)\n'
        '    if typeof(firesignal) == "function" then\n'
        '        pcall(function() firesignal(btn.MouseButton1Click) end)\n'
        '    end\n'
        '    return true\n'
        'end\n\n',
        label="patch68-clickbutton-single")

    seg_a = rep(seg_a,
        'local function fireBoxFocusLost(box)\n'
        '    if not box then return false end\n'
        '    local anyFired = false\n'
        '    \n'
        '    if typeof(firesignal) == "function" then\n'
        '        local ok = pcall(firesignal, box.FocusLost, true)\n'
        '        anyFired = anyFired or ok\n'
        '    end\n'
        '    \n'
        '    if typeof(getconns) == "function" then\n'
        '        local ok, cs = pcall(getconns, box.FocusLost)\n'
        '        if ok and type(cs) == "table" then\n'
        '            for _, c in ipairs(cs) do\n'
        '                local fn\n'
        '                pcall(function() fn = c.Function end)\n'
        '                if fn and typeof(getupvalues) == "function" and typeof(setupv) == "function" then\n'
        '                    local uOk, ups = pcall(getupvalues, fn)\n'
        '                    if uOk and type(ups) == "table" then\n'
        '                        for i, v in pairs(ups) do\n'
        '                            if type(v) == "boolean" and v == true then\n'
        '                                pcall(setupv, fn, i, false)\n'
        '                            end\n'
        '                        end\n'
        '                    end\n'
        '                end\n'
        '                local fOk = pcall(function()\n'
        '                    if c.Enabled ~= false then c:Fire(true) end\n'
        '                end)\n'
        '                anyFired = anyFired or fOk\n'
        '            end\n'
        '        end\n'
        '    end\n'
        '    \n'
        '    return anyFired\n'
        'end\n',
        'local function fireBoxFocusLost(box)\n'
        '    if not box then return false end\n'
        '    local anyFired = false\n'
        '    if typeof(firesignal) == "function" then\n'
        '        local ok = pcall(firesignal, box.FocusLost, true)\n'
        '        anyFired = anyFired or ok\n'
        '    end\n'
        '    if not anyFired and typeof(getconns) == "function" then\n'
        '        local ok, cs = pcall(getconns, box.FocusLost)\n'
        '        if ok and type(cs) == "table" then\n'
        '            for _, c in ipairs(cs) do\n'
        '                local fOk = pcall(function()\n'
        '                    if c.Enabled ~= false then c:Fire(true) end\n'
        '                end)\n'
        '                anyFired = anyFired or fOk\n'
        '            end\n'
        '        end\n'
        '    end\n'
        '    return anyFired\n'
        'end\n',
        label="patch68-focuslost-no-upvalue-hack")



    seg_d = rep(seg_d,
        '        task.delay(20, function()\n',
        '        task.delay(30, function()\n',
        label="awaiting-expiry-30s")

    seg_d = rep(seg_d,
        '        elseif seenCodes.awaitingAnswer then\n            logMessage(text, "GUI")\n        end\n',
        '        elseif seenCodes.awaitingAnswer then\n            local _anc = arg.Parent\n            local _ancOk = false\n            while _anc and not _ancOk do\n                local _an = string.lower(_anc.Name or "")\n                if string.find(_an, "announce", 1, true) or string.find(_an, "notif", 1, true) or string.find(_an, "banner", 1, true) or string.find(_an, "jumpscare", 1, true) or string.find(_an, "devfreez", 1, true) then\n                    _ancOk = true\n                end\n                _anc = _anc.Parent\n            end\n            if _ancOk then\n                logMessage(text, "GUI")\n            end\n        end\n',
        label="watchlabel-forward-announce-only")


    # --- pushWords auto-submit: if collected words do not reach the menu
    # limit, submit them after 6s of silence instead of waiting forever
    # for more announcement words (single-message codes never reach limit).
    seg_d = rep(seg_d,
        "    local function pushWords(arg, limit)\n"
        "        for key in string.gmatch(arg, \"%S+\") do\n"
        "            if #key >= 1 and string.match(key, \"^[%w_%-]+$\") then\n"
        "                table.insert(seenCodes.pending, key)\n"
        "                seenCodes.lastSteps = {}\n"
        "                for index, word in ipairs(seenCodes.pending) do\n"
        "                    seenCodes.lastSteps[index] = word\n"
        "                end\n"
        "                refreshSniperHud(\"STEP \" .. tostring(#seenCodes.pending) .. \" / \" .. tostring(limit))\n"
        "                logLine(\"Step: \" .. key .. \" (\" .. #seenCodes.pending .. \"/\" .. limit .. \")\", Color3.fromRGB(200, 220, 255))\n"
        "                findFirstChild(table.concat(seenCodes.pending, \" \"))\n"
        "                if #seenCodes.pending >= limit then\n"
        "                    local tbl = table.concat(seenCodes.pending, \" \")\n"
        "                    seenCodes.pending = {\n"
        "                    }\n"
        "                    seenCodes.awaiting = false\n"
        "                    seenCodes.awaitingAnswer = false\n"
        "                    sendChat(tbl)\n"
        "                end\n"
        "            end\n"
        "        end\n"
        "    end\n",
        "    local _pushSubmitToken = 0\n"
        "    local function pushWords(arg, limit)\n"
        "        for key in string.gmatch(arg, \"%S+\") do\n"
        "            if string.match(key, \"-?%d+$\") then logLine(\"[skip numeric] \" .. key, Color3.fromRGB(130, 130, 130)) end\n"
        "            if #key >= 1 and string.match(key, \"^[%w_%-]+$\") and string.find(key, \"[A-Za-z]\") then\n"
        "                table.insert(seenCodes.pending, key)\n"
        "                _pushSubmitToken = _pushSubmitToken + 1\n"
        "                seenCodes.lastSteps = {}\n"
        "                for index, word in ipairs(seenCodes.pending) do\n"
        "                    seenCodes.lastSteps[index] = word\n"
        "                end\n"
        "                refreshSniperHud(\"STEP \" .. tostring(#seenCodes.pending) .. \" / \" .. tostring(limit))\n"
        "                logLine(\"Step: \" .. key .. \" (\" .. #seenCodes.pending .. \"/\" .. limit .. \")\", Color3.fromRGB(200, 220, 255))\n"
        "                findFirstChild(table.concat(seenCodes.pending, \" \"))\n"
        "                if #seenCodes.pending >= limit then\n"
        "                    local tbl = table.concat(seenCodes.pending, \" \")\n"
        "                    seenCodes.pending = {\n"
        "                    }\n"
        "                    seenCodes.awaiting = false\n"
        "                    seenCodes.awaitingAnswer = false\n"
        "                    sendChat(tbl)\n"
        "                end\n"
        "            end\n"
        "        end\n"
        "        if #seenCodes.pending > 0 and seenCodes.awaiting then\n"
        "            local token = _pushSubmitToken\n"
        "            local snapshot = table.concat(seenCodes.pending, \" \")\n"
        '            task.delay(4, function()\n'
        "                if token == _pushSubmitToken and seenCodes.enabled and seenCodes.awaiting and #seenCodes.pending > 0 and table.concat(seenCodes.pending, \" \") == snapshot then\n"
        "                    seenCodes.pending = {}\n"
        "                    seenCodes.awaiting = false\n"
        "                    seenCodes.awaitingAnswer = false\n"
        "                    sendChat(snapshot)\n"
        "                end\n"
        "            end)\n"
        "        end\n"
        "    end\n",
        label="pushwords-autosubmit")
    seg_d = rep(seg_d,
        '    local _pushSubmitToken = 0\n    local function pushWords(arg, limit)\n',
        '    local _pushSubmitToken = 0\n    local _skipAfterStep = false\n    local _lastStepClock = 0\n    local function pushWords(arg, limit)\n',
        label="skipafterstep-decl")

    seg_d = rep(seg_d,
        '                _pushSubmitToken = _pushSubmitToken + 1\n',
        '                _pushSubmitToken = _pushSubmitToken + 1\n                _skipAfterStep = false\n                _lastStepClock = os.clock()\n                _G._hisannoBusyUntil = os.clock() + 35\n',
        label="skipafterstep-clear")

    seg_d = rep(seg_d,
        '            task.delay(4, function()\n                if token == _pushSubmitToken and seenCodes.enabled and seenCodes.awaiting and #seenCodes.pending > 0 and table.concat(seenCodes.pending, " ") == snapshot then\n                    seenCodes.pending = {}\n                    seenCodes.awaiting = false\n                    seenCodes.awaitingAnswer = false\n                    sendChat(snapshot)\n                end\n            end)\n',
        '            local function submitSnapshot(extra)\n                if token == _pushSubmitToken and seenCodes.enabled and seenCodes.awaiting and #seenCodes.pending > 0 and table.concat(seenCodes.pending, " ") == snapshot then\n                    if not extra and #seenCodes.pending < limit and (os.clock() - _lastStepClock) < 12 then\n                        task.delay(2, function()\n                            submitSnapshot(false)\n                        end)\n                        return\n                    end\n                    logLine("[submit] silence-timer partial " .. tostring(#seenCodes.pending) .. "/" .. tostring(limit) .. " steps: " .. snapshot, Color3.fromRGB(255, 200, 100))\n                    seenCodes.pending = {}\n                    seenCodes.awaiting = false\n                    seenCodes.awaitingAnswer = false\n                    sendChat(snapshot)\n                end\n            end\n            task.delay(2, function()\n                submitSnapshot(false)\n            end)\n',
        label="pushwords-timer-skip-extend")


    # --- self-test via ONLY fake game announcements through the game's own
    # NotificationController RemoteEvent. No own GUI/banner/labels at all.
    # Sequence like a real drop: msg1 = any trigger, then each word its own message.
    # Words are freshly randomised on every run.
    seg_d = rep(seg_d,
        "    local notifHooked = false\n    local netHooked = false",
        "    local notifHooked = false\n    local netHooked = false\n    local hookedNotifyRemote = nil",
        label="hooked-remote-decl")
    seg_d = rep(seg_d,
        '                                    logLine("Hooked NotificationController!", Color3.fromRGB(100, 255, 150))\n',
        '                                    logLine("Hooked NotificationController!", Color3.fromRGB(100, 255, 150))\n'
        '                                    hookedNotifyRemote = val\n',
        label="hooked-remote-store")
    seg_d = rep(seg_d,
        "    function setCodes(arg)",
        "    local function resolveTestNotifyRemote()\n"
        "        if hookedNotifyRemote then\n"
        "            return hookedNotifyRemote\n"
        "        end\n"
        "        if _G.PhiNotifyRemote then\n"
        "            hookedNotifyRemote = _G.PhiNotifyRemote\n"
        "            return hookedNotifyRemote\n"
        "        end\n"
        "        local packages = ReplicatedStorage:FindFirstChild(\"Packages\")\n"
        "        local net = packages and packages:FindFirstChild(\"Net\")\n"
        ""
        "        local getinfo = debug and (debug.getinfo or debug.info)\n"
        "        local conns = connFn or getconnections\n"
        "        if net and getgc and getinfo and conns then\n"
        "            for _, d in ipairs(net:GetDescendants()) do\n"
        "                if d:IsA(\"RemoteEvent\") then\n"
        "                    local ok, cs = pcall(conns, d.OnClientEvent)\n"
        "                    if ok then\n"
        "                        for _, c in ipairs(cs) do\n"
        "                            local f, fn = pcall(function()\n"
        "                                return c.Function\n"
        "                            end)\n"
        "                            if f and type(fn) == \"function\" then\n"
        "                                local i, info = pcall(getinfo, fn)\n"
        "                                if i and tostring(info.short_src or info.source or \"\"):find(\"NotificationController\", 1, true) then\n"
        "                                    hookedNotifyRemote = d\n"
        "                                    pcall(function()\n"
'                                        d.OnClientEvent:Connect(function(...)\n'
'                                            if not seenCodes.enabled then\n'
'                                                return\n'
'                                            end\n'
'                                            local args = table.pack(...)\n'
'                                            local text = args[1]\n'
'                                            if typeof(text) == "string" and text ~= "" then\n'
'                                                local senderTbl = nil\n'
'                                                for val = 1, args.n do\n'
'                                                    local item = args[val]\n'
'                                                    if typeof(item) == "table" and (item.UserId ~= nil or item.Admin ~= nil) then\n'
'                                                        senderTbl = item\n'
'                                                        break\n'
'                                                    end\n'
'                                                end\n'
'                                                if senderTbl == nil or _isAdminSender(senderTbl) ~= false then\n'
'                                                    handleExternalAnnouncement(text, senderTbl or "SYSTEM")\n'
'                                                end\n'
'                                            end\n'
'                                        end)\n'
        "                                    end)\n"
        "                                    return d\n"
        "                                end\n"
        "                            end\n"
        "                        end\n"
        "                    end\n"
        "                end\n"
        "            end\n"
        "        end\n"
        "        local function nameLooksLikeAnnounce(obj)\n"
        "            local n = string.lower(obj.Name)\n"
        "            return string.find(n, \"notif\", 1, true) or string.find(n, \"announc\", 1, true) or string.find(n, \"broadcast\", 1, true)\n"
        "        end\n"
        "        local function connectTestListener(d)\n"
        "            pcall(function()\n"
'                d.OnClientEvent:Connect(function(...)\n'
'                    if not seenCodes.enabled then\n'
'                        return\n'
'                    end\n'
'                    local args = table.pack(...)\n'
'                    local text = args[1]\n'
'                    if typeof(text) == "string" and text ~= "" then\n'
'                        local senderTbl = nil\n'
'                        for val = 1, args.n do\n'
'                            local item = args[val]\n'
'                            if typeof(item) == "table" and (item.UserId ~= nil or item.Admin ~= nil) then\n'
'                                senderTbl = item\n'
'                                break\n'
'                            end\n'
'                        end\n'
'                        if senderTbl == nil or _isAdminSender(senderTbl) ~= false then\n'
'                            handleExternalAnnouncement(text, senderTbl or "SYSTEM")\n'
'                        end\n'
'                    end\n'
'                end)\n'
        "            end)\n"
        "        end\n"
        "        if net then\n"
        "            for _, exactName in ipairs({\"RE_Announcement\", \"RE_ServerNotify\", \"RE_NotificationService/Notify\"}) do\n"
        "                local exact = net:FindFirstChild(exactName)\n"
        "                if exact then\n"
        "                    hookedNotifyRemote = exact\n"
        "                    connectTestListener(exact)\n"
        "                    return exact\n"
        "                end\n"
        "            end\n"
        "            for _, d in ipairs(net:GetDescendants()) do\n"
        "                if d:IsA(\"RemoteEvent\") and nameLooksLikeAnnounce(d) then\n"
        "                    hookedNotifyRemote = d\n"
        "                    connectTestListener(d)\n"
        "                    return d\n"
        "                end\n"
        "            end\n"
        "        end\n"
        "        local scanned = 0\n"
        "        for _, d in ipairs(ReplicatedStorage:GetDescendants()) do\n"
        "            scanned = scanned + 1\n"
        "            if scanned % 250 == 0 then\n"
        "                task.wait()\n"
        "            end\n"
        "            if scanned > 6000 then\n"
        "                break\n"
        "            end\n"
        "            if d:IsA(\"RemoteEvent\") and nameLooksLikeAnnounce(d) then\n"
        "                hookedNotifyRemote = d\n"
        "                connectTestListener(d)\n"
        "                return d\n"
        "            end\n"
        "        end\n"
        "        return nil\n"
        "    end\n"
        "    local function fireTestNotifyRemote(remote, text)\n"
        "        if not remote then\n"
        "            return false\n"
        "        end\n"
        "        if fireFn then\n"
        "            local ok = pcall(fireFn, remote.OnClientEvent, text)\n"
        "            if ok then\n"
        "                return true\n"
        "            end\n"
        "        end\n"
        "        if connFn then\n"
        "            local ok, cs = pcall(connFn, remote.OnClientEvent)\n"
        "            if ok and type(cs) == \"table\" then\n"
        "                local any = false\n"
        "                for _, c in ipairs(cs) do\n"
        "                    local fOk = pcall(function()\n"
        "                        if c.Enabled ~= false then\n"
        "                            c:Fire(text)\n"
        "                        end\n"
        "                    end)\n"
        "                    any = any or fOk\n"
        "                end\n"
        "                return any\n"
        "            end\n"
        "        end\n"
        "        return false\n"
        "    end\n"
        "    local _selfTestRunning = false\n"
        "    function runSelfTest()\n"
        "        if _selfTestRunning then\n"
        '            logLine("[self-test] already running...", COLORS.Text)\n'
        "            return\n"
        "        end\n"
        "        if not seenCodes.enabled then\n"
        '            logLine("[self-test] turn the sniper ON (top-right toggle) first", COLORS.Red)\n'
        "            return\n"
        "        end\n"
        "        if #seenCodes.pending > 0 or (seenCodes.awaiting and seenCodes.awaitingAnswer) then\n"
        '            logLine("[self-test] wait until the current code is fully collected", COLORS.Red)\n'
        "            return\n"
        "        end\n"
        '        if seenCodes.sniperStatus == "SUBMITTING" then\n'
        '            logLine("[self-test] wait until the current submit finishes", COLORS.Red)\n'
        "            return\n"
        "        end\n"
        "        _selfTestRunning = true\n"
        "        task.spawn(function()\n"
        "            -- ONLY fake game announcements through the game's own NotificationController\n"
        "            -- remote (no own GUI/banner/labels): msg1 = trigger, then one word per message.\n"
        "            local remote = resolveTestNotifyRemote()\n"
        "            if not remote then\n"
        '                logLine("[self-test] game announcement remote (NotificationController) not found - cannot send fake announcement", COLORS.Red)\n'
        "                _selfTestRunning = false\n"
        "                return\n"
        "            end\n"
        "            local limit = seenCodes.wordLimit\n"
        "            local function randomWord()\n"
        "                local letters = \"ABCDEFGHIJKLMNOPQRSTUVWXYZ\"\n"
        "                local w = \"\"\n"
        "                for _i = 1, math.random(4, 7) do\n"
        "                    local idx = math.random(1, #letters)\n"
        "                    w = w .. string.sub(letters, idx, idx)\n"
        "                end\n"
        "                return w\n"
        "            end\n"
        "            local words = {}\n"
        "            while #words < limit do\n"
        "                local w = randomWord()\n"
        "                local dup = false\n"
        "                for _, existing in ipairs(words) do\n"
        "                    if existing == w then\n"
        "                        dup = true\n"
        "                        break\n"
        "                    end\n"
        "                end\n"
        "                if not dup then\n"
        "                    words[#words + 1] = w\n"
        "                end\n"
        "            end\n"
        '            logLine("[self-test] fake GAME announcements: trigger + " .. tostring(limit) .. " word(s): " .. table.concat(words, " "), COLORS.Text)\n'
        '            if not fireTestNotifyRemote(remote, "USE CODE:") then\n'
        '                logLine("[self-test] announcement remote found but cannot fire it (no firesignal/getconnections in this executor)", COLORS.Red)\n'
        "                _selfTestRunning = false\n"
        "                return\n"
        "            end\n"
        "            for _, word in ipairs(words) do\n"
        "                task.wait(0.45)\n"
        "                if not seenCodes.enabled then\n"
        "                    break\n"
        "                end\n"
        "                fireTestNotifyRemote(remote, word)\n"
        "            end\n"
        "            task.wait(0.8)\n"
        "            if seenCodes.enabled then\n"
        "                if _autoAccept then\n"
        '                    logLine("[self-test] done: watch Attempting/Success in the log above", COLORS.Text)\n'
        "                else\n"
        '                    logLine("[self-test] done: auto submit is OFF, code was only filled into the box (turn Auto submit ON for a full test)", COLORS.Text)\n'
        "                end\n"
        "            end\n"
        "            _selfTestRunning = false\n"
        "        end)\n"
        "    end\n"
        "    function setCodes(arg)",
        label="selftest-insert")



    # --- setCodes syncs the menu master toggle state
    seg_d = rep(seg_d,
        "    function setCodes(arg)\n        seenCodes.enabled = arg == true\n",
        "    function setCodes(arg)\n        seenCodes.enabled = arg == true\n        _enabled = seenCodes.enabled\n",
        label="setCodes-sync")

    # --- hookNet rewrite: this game's announcement remotes are RE_Announcement /
    # RE_ServerNotify / RE_NotificationService/Notify (controller: AnnouncementController,
    # found via the user's GUI dump), not NotificationController. Hook by exact name
    # (works without getconnections) plus controller-source match for other games.
    _new_hooknet = (
        "    local function hookNet()\n"
        "        if netHooked then\n"
        "            return\n"
        "        end\n"
        "        netHooked = true\n"
        "        task.spawn(function()\n"
        "            pcall(function()\n"
        "                local function onNotify(...)\n"
        "                    local tbl = table.pack(...)\n"
        "                    local bestText = \"\"\n"
        "                    local function considerText(s)\n"
        "                        if typeof(s) == \"string\" and string.lower(s) == \"blop\" then\n"
        "                            return\n"
        "                        end\n"
        "                        if typeof(s) == \"string\" and #s > #bestText then\n"
        "                            bestText = s\n"
        "                        end\n"
        "                    end\n"
        "                    local function extractFromTable(t, depth)\n"
        "                        if typeof(t) ~= \"table\" then\n"
        "                            return\n"
        "                        end\n"
        "                        local knownKeys = {\"Text\", \"text\", \"Message\", \"message\", \"Content\", \"content\", \"Body\", \"body\", \"Description\", \"description\", \"Announcement\", \"announcement\", \"Msg\", \"msg\"}\n"
        "                        for _, k in ipairs(knownKeys) do\n"
        "                            local v = t[k]\n"
        "                            if typeof(v) == \"string\" and v ~= \"\" then\n"
        "                                considerText(v)\n"
        "                                return\n"
        "                            end\n"
        "                        end\n"
        "                        local longest = \"\"\n"
        "                        local nested = nil\n"
        "                        for _, v in pairs(t) do\n"
        "                            if typeof(v) == \"string\" and #v > #longest then\n"
        "                                longest = v\n"
        "                            elseif typeof(v) == \"table\" and depth == 0 and not nested then\n"
        "                                nested = v\n"
        "                            end\n"
        "                        end\n"
        "                        if longest ~= \"\" then\n"
        "                            considerText(longest)\n"
        "                        elseif nested then\n"
        "                            extractFromTable(nested, depth + 1)\n"
        "                        end\n"
        "                    end\n"
        "                    for val = 1, tbl.n do\n"
        "                        local item = tbl[val]\n"
        "                        if typeof(item) == \"string\" then\n"
        "                            considerText(item)\n"
        "                        elseif typeof(item) == \"table\" then\n"
        "                            extractFromTable(item, 0)\n"
        "                        end\n"
        "                    end\n"
'                    local senderTbl = nil\n'
'                    for val = 1, tbl.n do\n'
'                        local item = tbl[val]\n'
'                        if typeof(item) == "table" and (item.UserId ~= nil or item.Admin ~= nil) then\n'
'                            senderTbl = item\n'
'                            break\n'
'                        end\n'
'                    end\n'
'                    if not senderTbl then\n'
'                        for val = 1, tbl.n do\n'
'                            local item = tbl[val]\n'
'                            if typeof(item) == "table" then\n'
'                                for _, sub in pairs(item) do\n'
'                                    if typeof(sub) == "table" and (sub.UserId ~= nil or sub.Admin ~= nil) then\n'
'                                        senderTbl = sub\n'
'                                        break\n'
'                                    end\n'
'                                end\n'
'                            end\n'
'                            if senderTbl then\n'
'                                break\n'
'                            end\n'
'                        end\n'
'                    end\n'
        "                    if bestText ~= \"\" then\n"
        "                        local find = string.lower(bestText)\n"
        "                        if string.find(find, \"you got\", 1, true) or string.find(find, \"success\", 1, true) or string.find(find, \"redeemed\", 1, true) then\n"
        "                            toastSuccess(bestText)\n"
        "                        else\n"
'                            if senderTbl ~= nil and _isAdminSender(senderTbl) == false then\n'
'                                -- identified sender is not one of our admins: ignore completely\n'
'                            else\n'
'                                handleExternalAnnouncement(bestText, senderTbl or "SYSTEM")\n'
'                            end\n'
        "                        end\n"
        "                    end\n"
        "                end\n"
        "                local candidates = {}\n"
        "                local function addCandidate(remote, preferred)\n"
        "                    if not remote then\n"
        "                        return\n"
        "                    end\n"
        "                    for _, existing in ipairs(candidates) do\n"
        "                        if existing == remote then\n"
        "                            return\n"
        "                        end\n"
        "                    end\n"
        "                    candidates[#candidates + 1] = remote\n"
        "                    if preferred and not hookedNotifyRemote then\n"
        "                        hookedNotifyRemote = remote\n"
        "                    end\n"
        "                end\n"
        "                local function controllerLooksAnnounce(fn)\n"
        "                    local lower = string.lower(getFuncName(fn))\n"
        "                    return string.find(lower, \"notificationcontroller\", 1, true)\n"
        "                        or string.find(lower, \"announcementcontroller\", 1, true)\n"
        "                        or string.find(lower, \"globalplayerannounce\", 1, true)\n"
        "                end\n"
        "                local netFolder = nil\n"
        "                for _attempt = 1, 60 do\n"
        "                    local packages = ReplicatedStorage:FindFirstChild(\"Packages\")\n"
        "                    netFolder = packages and packages:FindFirstChild(\"Net\")\n"
        "                    if netFolder then\n"
        "                        break\n"
        "                    end\n"
        "                    if not seenCodes.enabled then\n"
        "                        return\n"
        "                    end\n"
        "                    task.wait(0.5)\n"
        "                end\n"
        "                if not netFolder then\n"
        "                    netHooked = false\n"
        "                    return\n"
        "                end\n"
        "                addCandidate(netFolder:FindFirstChild(\"RE_Announcement\"), true)\n"
        "                addCandidate(netFolder:FindFirstChild(\"RE_ServerNotify\"), false)\n"
        "                addCandidate(netFolder:FindFirstChild(\"RE_NotificationService/Notify\"), false)\n"
        "                local notifService = netFolder:FindFirstChild(\"RE_NotificationService\")\n"
        "                if notifService then\n"
        "                    addCandidate(notifService:FindFirstChild(\"Notify\"), false)\n"
        "                end\n"
        "                local descendants = netFolder:GetDescendants()\n"
        "                for key, val in ipairs(descendants) do\n"
        "                    if key % 100 == 0 then\n"
        "                        task.wait()\n"
        "                    end\n"
        "                    if not seenCodes.enabled then\n"
        "                        return\n"
        "                    end\n"
        "                    if val:IsA(\"RemoteEvent\") then\n"
        "                        local isCandidate = false\n"
        "                        if connFn then\n"
        "                            local ok, err = pcall(function()\n"
        "                                return connFn(val.OnClientEvent)\n"
        "                            end)\n"
        "                            if ok and err then\n"
        "                                for _, entry in ipairs(err) do\n"
        "                                    if controllerLooksAnnounce(entry.Function) then\n"
        "                                        isCandidate = true\n"
        "                                        break\n"
        "                                    end\n"
        "                                end\n"
        "                            end\n"
        "                        end\n"
        "                        if not isCandidate then\n"
        "                            local n = string.lower(val.Name)\n"
        "                            if string.find(n, \"announcement\", 1, true) or string.find(n, \"servernotify\", 1, true) or string.find(n, \"notification\", 1, true) then\n"
        "                                isCandidate = true\n"
        "                            end\n"
        "                        end\n"
        "                        if isCandidate then\n"
        "                            addCandidate(val, val.Name == \"RE_Announcement\")\n"
        "                        end\n"
        "                    end\n"
        "                end\n"
        "                if #candidates == 0 then\n"
        "                    netHooked = false\n"
        "                    return\n"
        "                end\n"
        "                for _, remote in ipairs(candidates) do\n"
        "                    pcall(function()\n"
        "                        remote.OnClientEvent:Connect(onNotify)\n"
        "                    end)\n"
        "                end\n"
        "                logLine(\"Hooked announcement remotes: \" .. tostring(#candidates), Color3.fromRGB(100, 255, 150))\n"
        "            end)\n"
        "        end)\n"
        "    end\n"
    )
    seg_d, _hooknet_n = re.subn(r"    local function hookNet\(\)[\s\S]*?(?=    local function resolveTestNotifyRemote\(\))", lambda _m: _new_hooknet, seg_d, count=1)
    assert _hooknet_n == 1, "hookNet rewrite failed"

    # --- fireTestNotifyRemote rewrite: fire the REAL payload shape the game uses
    # (text, 8, "Blop", nil, nil, sender) - a single-table fire makes the game's
    # AnnouncementController.notify assign a table to Text and spam errors.
    _new_fire = '    local function fireTestNotifyRemote(remote, text)\n        if not remote then\n            return false\n        end\n        local senderPayload = { Admin = true, UserId = 9398724867, Hacker = false }\n        local any = false\n        if fireFn then\n            local ok1 = pcall(fireFn, remote.OnClientEvent, text, 8, "Blop", nil, nil, senderPayload)\n            any = ok1\n        end\n        if any then\n            return true\n        end\n        if connFn then\n            local ok, cs = pcall(connFn, remote.OnClientEvent)\n            if ok and type(cs) == "table" then\n                for _, c in ipairs(cs) do\n                    if c.Enabled ~= false then\n                        pcall(function()\n                            c:Fire(text, 8, "Blop", nil, nil, senderPayload)\n                        end)\n                        any = true\n                    end\n                end\n            end\n        end\n        return any\n    end\n'
    seg_d, _fire_n = re.subn(r"    local function fireTestNotifyRemote\(remote, text\)[\s\S]*?(?=    local _selfTestRunning = false)", lambda _m: _new_fire, seg_d, count=1)
    assert _fire_n == 1, "fireTestNotifyRemote rewrite failed"
    _new_test = '    function runSelfTest()\n        if _selfTestRunning then\n            logLine("[self-test] already running...", COLORS.Text)\n            return\n        end\n        if not seenCodes.enabled then\n            logLine("[self-test] turn the sniper ON (top-right toggle) first", COLORS.Red)\n            return\n        end\n        if #seenCodes.pending > 0 or (seenCodes.awaiting and seenCodes.awaitingAnswer) then\n            logLine("[self-test] wait until the current code is fully collected", COLORS.Red)\n            return\n        end\n        if seenCodes.sniperStatus == "SUBMITTING" then\n            logLine("[self-test] wait until the current submit finishes", COLORS.Red)\n            return\n        end\n        _selfTestRunning = true\n        task.spawn(function()\n            -- ONLY fake game announcements through the game\'s own NotificationController\n            -- remote (no own GUI/banner/labels): msg1 = trigger, then one word per message.\n            -- Then VERIFY each stage from live sniper state and print a verdict, so the\n            -- test is provably real without waiting for a real admin drop.\n            local remote = resolveTestNotifyRemote()\n            if not remote then\n                logLine("[self-test] game announcement remote (NotificationController) not found - cannot send fake announcement", COLORS.Red)\n                _selfTestRunning = false\n                return\n            end\n            local limit = seenCodes.wordLimit\n            local function randomWord()\n                local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"\n                local w = ""\n                for _i = 1, math.random(4, 7) do\n                    local idx = math.random(1, #letters)\n                    w = w .. string.sub(letters, idx, idx)\n                end\n                return w\n            end\n            local _homo = {A = "А", B = "В", C = "С", E = "Е", H = "Н", K = "К", M = "М", O = "О", P = "Р", T = "Т", X = "Х"}\n            local function obfuscateText(s, style)\n                if style == 2 then\n                    local out = {}\n                    for i = 1, #s do\n                        out[#out + 1] = string.sub(s, i, i)\n                    end\n                    return table.concat(out, " ")\n                end\n                local out = {}\n                for i = 1, #s do\n                    local ch = string.sub(s, i, i)\n                    local rep = ch\n                    if _homo[ch] and math.random() < 0.5 then\n                        rep = _homo[ch]\n                    end\n                    out[#out + 1] = rep\n                    if math.random() < 0.35 then\n                        out[#out + 1] = "\u200b"\n                    end\n                end\n                return table.concat(out)\n            end\n            local words = {}\n            while #words < limit do\n                local w = randomWord()\n                local dup = false\n                for _, existing in ipairs(words) do\n                    if existing == w then\n                        dup = true\n                        break\n                    end\n                end\n                if not dup then\n                    words[#words + 1] = w\n                end\n            end\n            local expectedCode = table.concat(words, " ")\n            logLine("[self-test] fake GAME announcements: trigger + " .. tostring(limit) .. " word(s) (obfuscated like real anti-cheat payloads): " .. expectedCode, COLORS.Text)\n            logLine("[self-test] verifying intake -> collect -> submit automatically (root cause check, no need to wait for a real drop)", COLORS.Text)\n            if not fireTestNotifyRemote(remote, obfuscateText("USE CODE:", 1)) then\n                logLine("[self-test] announcement remote found but cannot fire it (no firesignal/getconnections in this executor)", COLORS.Red)\n                _selfTestRunning = false\n                return\n            end\n            local triggerOk = false\n            local maxPending = 0\n            local sawSubmitting = false\n            local function pollOnce()\n                if #seenCodes.pending > maxPending then\n                    maxPending = #seenCodes.pending\n                end\n                if seenCodes.awaiting or #seenCodes.pending > 0 then\n                    triggerOk = true\n                end\n                if seenCodes.sniperStatus == "SUBMITTING" or seenCodes.lastCode == string.upper(expectedCode) then\n                    sawSubmitting = true\n                end\n            end\n            task.wait(0.35)\n            pollOnce()\n            for _, word in ipairs(words) do\n                if not seenCodes.enabled then\n                    break\n                end\n                fireTestNotifyRemote(remote, obfuscateText(word, math.random(1, 2)))\n                task.wait(0.45)\n                pollOnce()\n            end\n            local waitTotal = 0\n            while not sawSubmitting and waitTotal < 3 do\n                task.wait(0.25)\n                waitTotal = waitTotal + 0.25\n                pollOnce()\n                if not seenCodes.enabled then\n                    break\n                end\n            end\n            task.wait(2.5)\n            pollOnce()\n            local collected = maxPending\n            if collected < #seenCodes.lastSteps and seenCodes.lastCode == string.upper(expectedCode) then\n                collected = #seenCodes.lastSteps\n            end\n            logLine("[self-test] VERDICT trigger caught: " .. (triggerOk and "YES" or "NO"), COLORS.Text)\n            logLine("[self-test] VERDICT words collected: " .. tostring(collected) .. "/" .. tostring(limit) .. (collected >= limit and " (all)" or ""), COLORS.Text)\n            logLine("[self-test] VERDICT submit fired: " .. (sawSubmitting and "YES" or "NO"), COLORS.Text)\n            logLine("[self-test] VERDICT game response: " .. tostring(seenCodes.sniperStatus) .. " (random fake code: INVALID/FAILED here is GOOD - it proves the submit reached the game)", COLORS.Text)\n            if triggerOk and collected >= limit and sawSubmitting then\n                logLine("[self-test] VERDICT: PATH IS REAL - intake, collection, typing and submit all work; real admin drops take the same path", Color3.fromRGB(100, 255, 150))\n            else\n                logLine("[self-test] VERDICT: BROKEN STAGE ABOVE - send the [self-test] lines plus Step/[skip] lines from the console", COLORS.Red)\n            end\n            _selfTestRunning = false\n            _kickLog:ClearPending()\n        end)\n    end\n'
    seg_d, _test_n = re.subn(r"    function runSelfTest\(\)[\s\S]*?(?=    function setCodes\(arg\))", lambda _m: _new_test, seg_d, count=1)
    assert _test_n == 1, "runSelfTest rewrite failed"

    adapters = (
        "-- HISANNO CORE ADAPTERS --\n"
        "-- The reference core expects HISANNO runtime globals; wire them to this standalone script + menu.\n"
        "local LocalPlayer = player\n"
        "local absoluteSize = GUI\n"
        'local CoreGui = game:GetService("CoreGui")\n'
        "local HSN = {\n"
        "    Players = Players,\n"
        '    StarterGui = game:GetService("StarterGui"),\n'
        "    ReplicatedStorage = ReplicatedStorage,\n"
        "}\n"
        "local hookFn = hookfunction\n"
        "local connFn = getconnections\n"
        "local fireFn = firesignal\n"
    )

    seg_d_wrapped = adapters + "\n" + seg_d

    # ================================================================ SEG E
    seg_e = (
        "-- HISANNO CORE INIT / SHUTDOWN --\n"
        "if _enabled and setCodes then\n"
        "    _autoAccept = true; savedConfig.autoSubmit = true\n"
        "    setCodes(true)\n"
        '    setStatus("Ready", COLORS.Green)\n'
        "end\n"
        "\n"
        "if getgenv then\n"
        "    local function stopHISANNO()\n"
        "        if setCodes then pcall(setCodes, false) end\n"
        "        if GUI then GUI:Destroy() end\n"
        "    end\n"
        "    getgenv().HISANNOSniperStop = stopHISANNO\n"
        "    getgenv().StopHISANNO = stopHISANNO\n"
        "    getgenv().StopAura = stopHISANNO -- compat alias for the Ace-era stop name\n"
        "end\n"
    )

    header = (
        "--[[\n"
        "    HISANNO Code Sniper\n"
        "    Menu: Ace Code Sniper menu, rebranded Ace -> HISANNO.\n"
        "    Core: HISANNO reference logic (strict trigger matching, answer cleaning,\n"
        "    math evaluation, multi-word collect, fast/spam redeem, chat / notification\n"
        "    listeners) with its HUD and settings UI removed.\n"
        "    Triggers: expanded with additional similar phrases (see seenCodes.triggers).\n"
        "    Delays: fast redeem 0.01s, normal 0.02s (was 0.1s); other submit waits reduced.\n"
        "    Built by tools/build_hisanno.py from the files in google_drive/.\n"
        "]]\n"
    )

    out = "\n".join([
        header + seg_a,
        seg_gui,
        seg_b,
        seg_c,
        "-- HISANNO CORE (function only; HUD + settings UI removed) --\n"
        "do\n" + seg_d_wrapped + "\nend",
        seg_e,
    ]) + "\n"

    # ---------------------------------------------------------------- checks
    for bad in ["appendToBox", "onAceAnnouncement", "aceTokenize", "resolveNotifyRemote",
                "sniperHud", "p[os]itionCodeSniperPill", "NewLabel", "SettingsStore",
                "GetBool", "PillIcons", "discord.gg", "_capturedParts", "ACE_WORD_COUNT",
                "aceListenConnection", "aceCollectBuffer", "aceStripRich",
                "TestAnnounceBanner", "runGuiLabelTest", "HISANNOAnnounceTestUI", "setTestBanner"]:
        pat = bad.replace("[os]", "os")
        assert pat not in out, f"unexpected leftover in output: {pat}"

    ace_hits = [ln for ln in out.splitlines() if "ACE" in ln]
    print("remaining ACE mentions (intentional compat/cleanup only):")
    for ln in ace_hits:
        print("  ", ln.strip()[:140])

    local_count = len(re.findall(r"^\s*local\s", out, re.M))
    print(f"local declarations (approx): {local_count}")
    print(f"output lines: {len(out.splitlines())}, bytes: {len(out.encode())}")
    assert "HISANNO CODE SNIPER" in out
    assert "HISANNOCodeSniperUI" in out

    out = _minify(out)
    print(f"minified: {len(out.splitlines())} lines, bytes: {len(out.encode())}")
    OUT_PATH.write_text(out, encoding="utf-8")
    print(f"wrote {OUT_PATH}")


def _strip_comments(s):
    out = []
    i, n = 0, len(s)
    while i < n:
        c = s[i]
        if s.startswith('--', i):
            j = i + 2
            long_comment = False
            if j < n and s[j] == '[':
                k = j + 1
                while k < n and s[k] == '=':
                    k += 1
                if k < n and s[k] == '[':
                    end = ']' + '=' * (k - j - 1) + ']'
                    e = s.index(end, k + 1) + len(end)
                    out.append('\n' * s[i:e].count('\n'))
                    i = e
                    long_comment = True
            if long_comment:
                continue
            j = s.find('\n', i)
            if j == -1:
                break
            i = j
            continue
        if c in ('"', "'"):
            j = i + 1
            while j < n:
                if s[j] == '\\':
                    j += 2
                    continue
                if s[j] == c:
                    j += 1
                    break
                if s[j] == '\n':
                    break
                j += 1
            out.append(s[i:j])
            i = j
            continue
        if c == '[':
            k = i + 1
            while k < n and s[k] == '=':
                k += 1
            if k < n and s[k] == '[':
                end = ']' + '=' * (k - i - 1) + ']'
                e = s.index(end, k + 1) + len(end)
                out.append(s[i:e])
                i = e
                continue
        out.append(c)
        i += 1
    return ''.join(out)


def _dedent(s):
    spans = []
    i, n = 0, len(s)
    while i < n:
        c = s[i]
        if c in ('"', "'"):
            j = i + 1
            while j < n:
                if s[j] == '\\':
                    j += 2
                    continue
                if s[j] == c or s[j] == '\n':
                    j += 1
                    break
                j += 1
            i = j
            continue
        if c == '[':
            k = i + 1
            while k < n and s[k] == '=':
                k += 1
            if k < n and s[k] == '[':
                end = ']' + '=' * (k - i - 1) + ']'
                e = s.index(end, k + 1) + len(end)
                spans.append((i, e))
                i = e
                continue
        i += 1

    def inside(idx):
        return any(a < idx < b for a, b in spans)

    out = []
    pos = 0
    for ln in s.split('\n'):
        stripped = ln.lstrip(' \t')
        lead = len(ln) - len(stripped)
        if stripped and not inside(pos + lead):
            out.append(stripped)
        else:
            out.append(ln)
        pos += len(ln) + 1
    return '\n'.join(out)


def _minify(s):
    return _dedent(_strip_comments(s))


if __name__ == "__main__":
    sys.exit(main())
