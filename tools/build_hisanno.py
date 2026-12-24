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


# ---------------------------------------------------------------- triggers
def expanded_triggers(existing):
    seen = list(existing)
    seen_set = set(seen)

    def add(t):
        t = t.strip()
        if t and t not in seen_set:
            seen_set.add(t)
            seen.append(t)

    nouns = [
        "code", "riddle", "math", "answer", "password", "passcode", "pass code",
        "secret", "secret code", "promo code", "bonus code", "keyword",
        "key code", "code word", "codeword", "code-word", "anagram",
        "scramble", "scrambled", "puzzle", "hint",
    ]
    forms = [
        "{n} is", "{n} is:", "{n} is :", "{n}:", "{n} :", "{n};", "{n} =",
        "{n}=", "{n}-", "{n} -", "{n} is...", "{n}...", "{n}!",
        "the {n} is", "the {n} is:", "the {n} is :", "the {n}",
        "use {n}", "use {n}:", "use {n} :", "use the {n}", "use the {n} is",
        "your {n} is", "your {n} is:", "your {n} is :",
        "new {n} is", "new {n} is:", "next {n} is", "next {n} is:",
        "the new {n} is", "the new {n} is:",
        "final {n} is", "the final {n} is", "the final {n} is:",
        "last {n} is", "the last {n} is", "the last {n} is:",
        "last {n}", "the last {n}",
        "todays {n} is", "todays {n} is:", "today {n} is",
        "the {n} of today is", "the {n} of today is:",
        "the final {n} of today is", "the final {n} of today is:",
        "{n} drop", "{n} drop is", "{n} to use", "{n} to use is",
        "the {n} to use is",
    ]
    for noun in nouns:
        for form in forms:
            add(form.format(n= noun))

    prefix_nouns = ["code", "riddle", "math", "anagram", "scramble", "puzzle",
                    "answer", "password", "secret code", "code word"]
    prefix_forms = [
        "og {n} is", "og {n} is:", "og {n}:", "the og {n} is",
        "celestial {n} is", "celestial {n} is:", "celestial {n}:",
        "the celestial {n} is",
        "omega {n} is", "omega {n} is:", "omega {n}:", "the omega {n} is",
        "og use {n} is", "celestial use {n} is", "omega use {n} is",
        "og {n}...", "celestial {n}...", "omega {n}...",
        "og {n} of today is", "celestial {n} of today is", "omega {n} of today is",
    ]
    for noun in prefix_nouns:
        for form in prefix_forms:
            add(form.format(n=noun))

    for noun in ["riddle", "math", "anagram", "scramble", "puzzle"]:
        for form in ["solve {n}", "solve {n}:", "solve the {n}", "solve this {n}"]:
            add(form.format(n=noun))
    return seen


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
                "local typeAndSubmitCode, sendChat, setCodes, MatchTrigger, CleanAnswer, MentionTrigger\n",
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
    seg_gui = rep(seg_gui,
        'makeLabel(Header, "Title", "ACE CODE SNIPER", UDim2.fromOffset(180, 25)',
        'makeLabel(Header, "Title", "HISANNO CODE SNIPER", UDim2.fromOffset(220, 25)',
        label="title")

    seg_gui = rep(seg_gui,
        "    savedConfig.codeSniper = autoWriteEnabled\n    saveConfig()\n",
        "    savedConfig.codeSniper = autoWriteEnabled\n    saveConfig()\n"
        "    if setCodes then setCodes(autoWriteEnabled) end\n",
        label="toggle->setCodes")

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

    # ================================================================ SEG B
    seg_b = "\n".join(ace_lines[939:964])  # col3ToRich, setStatus, flashCode
    seg_b += (
        "\n\n-- HISANNO core logger: same menu console as setStatus, also usable while turning off.\n"
        "local function logLine(msg, col)\n"
        "    if not ConsoleOutput then return end\n"
        "    col = col or COLORS.Dim\n"
        '    local line = \'<font color="\' .. col3ToRich(col) .. \'">\' .. tostring(msg) .. "</font>"\n'
        '    if ConsoleOutput.Text == "" then ConsoleOutput.Text = line\n'
        '    else ConsoleOutput.Text = ConsoleOutput.Text .. "\\n\\n" .. line end\n'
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
        "        triggers = {\n"
        f"{trig_lines},\n"
        "        },\n"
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
    seg_d = rep(seg_d, "    local triggerReady = nil",
                "    local triggerReady = nil\n    local triggerReadyByFirst = nil", label="bucket-decl-1")
    seg_d = rep(seg_d,
        "        triggerReady = {\n        }\n",
        "        triggerReady = {\n        }\n        triggerReadyByFirst = {\n        }\n",
        label="bucket-init-1")
    seg_d = rep(seg_d,
        "        local function add(value)\n"
        "            if value ~= \"\" and not seen[value] then\n"
        "                seen[value] = true\n"
        "                triggerReady[#triggerReady + 1] = value\n"
        "            end\n"
        "        end",
        "        local function add(value)\n"
        "            if value ~= \"\" and not seen[value] then\n"
        "                seen[value] = true\n"
        "                triggerReady[#triggerReady + 1] = value\n"
        "                local firstChar = string.sub(value, 1, 1)\n"
        "                local bucket = triggerReadyByFirst[firstChar]\n"
        "                if not bucket then\n"
        "                    bucket = {}\n"
        "                    triggerReadyByFirst[firstChar] = bucket\n"
        "                end\n"
        "                bucket[#bucket + 1] = value\n"
        "            end\n"
        "        end",
        label="bucket-add")
    seg_d = rep(seg_d, "    local collapsedPhrases = nil",
                "    local collapsedPhrases = nil\n    local collapsedByFirst = nil", label="bucket-decl-2")
    seg_d = rep(seg_d,
        "        collapsedPhrases = {\n        }\n",
        "        collapsedPhrases = {\n        }\n        collapsedByFirst = {\n        }\n",
        label="bucket-init-2")
    seg_d = rep(seg_d,
        "                    collapsedPhrases[#collapsedPhrases + 1] = collapsed\n",
        "                    collapsedPhrases[#collapsedPhrases + 1] = collapsed\n"
        "                    local firstChar = string.sub(collapsed, 1, 1)\n"
        "                    local bucket = collapsedByFirst[firstChar]\n"
        "                    if not bucket then\n"
        "                        bucket = {}\n"
        "                        collapsedByFirst[firstChar] = bucket\n"
        "                    end\n"
        "                    bucket[#bucket + 1] = collapsed\n",
        label="bucket-collapsed-add")
    seg_d = rep(seg_d,
        "        for _, phrase in ipairs(buildReadyPhrases()) do",
        "        buildReadyPhrases()\n"
        "        for _, phrase in ipairs(triggerReadyByFirst[string.sub(lowered, 1, 1)] or {}) do",
        label="bucket-loop-1")
    seg_d = rep(seg_d,
        "        for _, collapsed in ipairs(buildCollapsedPhrases()) do",
        "        buildCollapsedPhrases()\n"
        "        for _, collapsed in ipairs(collapsedByFirst[string.sub(lowered, 1, 1)] or {}) do",
        label="bucket-loop-2")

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

    # --- setCodes syncs the menu master toggle state
    seg_d = rep(seg_d,
        "    function setCodes(arg)\n        seenCodes.enabled = arg == true\n",
        "    function setCodes(arg)\n        seenCodes.enabled = arg == true\n        _enabled = seenCodes.enabled\n",
        label="setCodes-sync")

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
                "aceListenConnection", "aceCollectBuffer", "aceStripRich"]:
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

    OUT_PATH.write_text(out, encoding="utf-8")
    print(f"wrote {OUT_PATH}")


if __name__ == "__main__":
    sys.exit(main())
