#!/usr/bin/env python3
"""Mutation test for Picky: puts one deliberate bug at a time into a COPY of the addon and checks that the self tests catch it.

    python3 tools/mutate.py            run every mutation
    python3 tools/mutate.py -v         also show which test caught each one
    python3 tools/mutate.py NAME ...   run only mutations whose name contains one of the words

A mutation that is not caught ("SURVIVED") means: the tests do not notice this bug. Add a test (or, if the change does not change
the behaviour at all, remove or rephrase the mutation). A mutation whose text is no longer in the source ("STALE") must be updated.
Needs luajit (brew install luajit). The real files are never touched.
"""
import os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILES = [f for f in os.listdir(ROOT) if f.endswith(".lua") or f == "Picky.toc"]

# (name, file, old text (must exist exactly once), new text)
M = [
    # --- chat detection: the decision itself
    ("public: an advertisement is no request", "Finder.lua", "and not excl and not isAd", "and not excl"),
    ("public: a sale / group search is no request", "Finder.lua", "and not excl and not isAd", "and not isAd"),
    ("public: asking needs an open/pick word", "Finder.lua", "(rogue or (seek and act))", "(rogue or seek)"),
    ("public: a box or an open word is needed", "Finder.lua", "(lock or (verb and rogue)) and", "(lock or verb or rogue) and"),
    ("whisper: a box is enough", "Finder.lua", "ok = lock or (verb and (rogue or seek)) or (rogue and seek)", "ok = (verb and (rogue or seek)) or (rogue and seek)"),
    ("whisper: open + request", "Finder.lua", "(verb and (rogue or seek)) or (rogue and seek)", "(verb and rogue) or (rogue and seek)"),
    ("explicit skill: number before lockbox", "Finder.lua", '"(%d+)%+?%s*lockbox", ', ""),
    ("explicit skill: number before junkbox", "Finder.lua", ', "(%d+)%+?%s*junkbox"', ""),
    ("explicit skill: lower bound", "Finder.lua", "n >= 20 and n <= 300", "n >= 1 and n <= 300"),
    ("explicit skill: upper bound", "Finder.lua", "n >= 20 and n <= 300", "n >= 20 and n <= 9999"),
    ("explicit skill: higher number wins", "Finder.lua", "(not best or n > best)", "(not best or n < best)"),
    ("ad: spell link", "Finder.lua", 'msg:find("|Hspell:" .. tostring(LP.PICK_SPELL_ID), 1, true) ~= nil or ', ""),
    ("ad: unconditional offer words", "Finder.lua", "or HasTok(s, AD_TOK) or HasSub(s, AD_SUB)", "or HasSub(s, AD_SUB)"),
    ("ad: phrases", "Finder.lua", "or HasTok(s, AD_TOK) or HasSub(s, AD_SUB)", "or HasTok(s, AD_TOK)"),
    ("ad: contact phrases need 'nobody asked'", "Finder.lua", "(not seek and (HasSub(s, CONTACT_SUB)", "((HasSub(s, CONTACT_SUB)"),
    ("ad: soft words only when nobody asked", "Finder.lua", "or HasTok(s, AD_SOFT_TOK) or HasSub(s, AD_SOFT_SUB)))", "))"),
    ("ad: soft words count when somebody asks", "Finder.lua", "(not seek and (HasSub(s, CONTACT_SUB) or HasSub(s, AD_NOSEEK) or HasTok(s, AD_SOFT_TOK)", "((HasSub(s, CONTACT_SUB) or HasSub(s, AD_NOSEEK) or HasTok(s, AD_SOFT_TOK)"),
    ("ad: a rogue naming his own skill", "Finder.lua", "or (not seek and rogue and ExplicitSkill(s) ~= nil)", ""),
    ("ad: his own skill needs 'nobody asked'", "Finder.lua", "(not seek and rogue and ExplicitSkill(s) ~= nil)", "(rogue and ExplicitSkill(s) ~= nil)"),
    ("ad word: lfw", "Finder.lua", '"anbieten", "lfw" }', '"anbieten" }'),
    ("ad word: umsonst", "Finder.lua", '"kostenlos", "gratis", "umsonst" }', '"kostenlos", "gratis" }'),
    ("ad word: free", "Finder.lua", '{ "free", "available", "service", "services", "hire" }', '{ "available", "service", "services", "hire" }'),
    ("ad phrase: tips welcome", "Finder.lua", '"tips welcome", ', ""),
    ("ad phrase: rogue here", "Finder.lua", '"rogue here", ', ""),
    ("ad phrase: pm me", "Finder.lua", '"pm me", ', ""),
    ("ad phrase: looking for work", "Finder.lua", '"looking for work", "for hire"', '"for hire"'),
    ("seek word: any", "Finder.lua", '"wanted", "any",', '"wanted",'),
    ("asked: a question mark counts", "Finder.lua", 'or s:find("?", 1, true) ~= nil', ""),
    ("asked: lf", "Finder.lua", 'local ASKER = { "lf", "lf1",', 'local ASKER = { "lf1",'),
    ("asked: my", "Finder.lua", '"wanted", "my", "mir",', '"wanted", "mir",'),
    ("asked: wtb", "Finder.lua", '"anybody",\n    "someone", "wtb", "pls", "plz", "bitte", "please", "help", "hilfe", "looking", "wanted", "my"', '"anybody",\n    "someone", "pls", "plz", "bitte", "please", "help", "hilfe", "looking", "wanted", "my"'),
    ("offer phrases need 'nobody asked'", "Finder.lua", "local offerPhrase = not asked and HasSub(s, AD_NOASK)", "local offerPhrase = HasSub(s, AD_NOASK)"),
    ("offer phrases are advertisements", "Finder.lua", "or offersCan or offerPhrase", "or offersCan"),
    ("ad phrase: services are", "Finder.lua", '"services are", ', ""),
    ("ad phrase: now available", "Finder.lua", '"now available", ', ""),
    ("ad phrase: tips are accepted", "Finder.lua", '"tips are accepted", "tips accepted",', ''),
    ("ad: 'can open' is an offer", "Finder.lua", '"can open", "can unlock" }', '"can unlock" }'),
    ("ad: 'can unlock' is an offer", "Finder.lua", '"can open", "can unlock" }', '"can open" }'),
    ("ad: 'can open' needs 'nobody asked'", "Finder.lua", "local offersCan = not asked and HasSub(", "local offersCan = HasSub("),
    ("ad: 'that can open' describes the wanted rogue", "Finder.lua", ':gsub("that can", "that")', ""),
    ("ad: 'who can unlock' describes the wanted rogue", "Finder.lua", ':gsub("who can", "who")', ""),
    ("seek phrase: der mir", "Finder.lua", '"der mir", "die mir", ', ""),
    ("seek word: meine", "Finder.lua", '"die mir", "meine", "meinen", "meiner", "meinem" }', '"die mir", "meinen", "meiner", "meinem" }'),
    ("ad phrase: tip whatever", "Finder.lua", '"tip whatever", ', ""),
    ("ad phrase: or nothing at all", "Finder.lua", '"or nothing at all", ', ""),
    ("ad phrase: whatever you want", "Finder.lua", ', "whatever you want" }', " }"),
    ("sleep: the fight switches events off", "Core.lua", "    frame:UnregisterAllEvents()\n", ""),
    ("sleep: the end of the fight stays registered", "Core.lua", 'local STAY = { "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT", ', 'local STAY = { "PLAYER_LOGOUT", '),
    ("sleep: waking registers the events again", "Core.lua", '"UPDATE_STEALTH") then Register(event) end', '"UPDATE_STEALTH") then end'),
    ("sleep: waking registers the start of the fight again", "Core.lua", '        for _, e in ipairs(ALWAYS) do pcall(frame.RegisterEvent, frame, e) end\n        -- what may', "        -- what may"),
    ("sleep: the start of the fight puts Picky to sleep", "Core.lua", 'if event == "PLAYER_REGEN_DISABLED" then LP.Sleep() return end', ""),
    ("sleep: an event in combat is ignored", "Core.lua", "if still and not KEEP[event] then return end", "if false then return end"),
    ("sleep: logout stays registered", "Core.lua", 'local STAY = { "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT", ', 'local STAY = { "PLAYER_REGEN_ENABLED", '),
    ("sleep: blocked-action report stays registered", "Core.lua", '"ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",\n    "ADDON_LOADED"', '"ADDON_ACTION_FORBIDDEN",\n    "ADDON_LOADED"'),
    ("sleep: the login events stay registered", "Core.lua", '"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "UPDATE_SHAPESHIFT_FORM"', '"ADDON_LOADED", "UPDATE_SHAPESHIFT_FORM"'),
    ("sleep: duty is not switched in combat", "State.lua", "function LP.ToggleDuty(silent)\n    if LP.SleepsNow() then return end", "function LP.ToggleDuty(silent)"),
    ("sleep: a fight also by the fight state", "Core.lua", "(LP.Game.InLockdown() or LP.Game.Fighting())", "LP.Game.InLockdown()"),
    ("sleep: a fight also by the lock", "Core.lua", "(LP.Game.InLockdown() or LP.Game.Fighting())", "LP.Game.Fighting()"),
    ("sleep: the open window closes for the fight", "UI.lua", "        hiddenForFight = true\n        win:Hide()", "        hiddenForFight = true"),
    ("sleep: the window comes back after the fight", "UI.lua", "    hiddenForFight = false\n    if win then win:Show() end", "    hiddenForFight = false"),
    ("sleep: a closed window stays closed", "UI.lua", "    if not hiddenForFight then return end\n    hiddenForFight = false", "    hiddenForFight = false"),
    ("sleep: the chat words window closes for the fight", "UI.lua", "    if LP.HideWords then LP.HideWords() end\n", ""),
    ("sleep: the toast goes for the fight", "UI.lua", "    if LP.Toast and LP.Toast.Dismiss then LP.Toast.Dismiss() end\n", ""),
    ("guard: pick buttons are guarded", "Pick.lua", "    LP.pickButtons[#LP.pickButtons + 1] = { b = b, target = target }\n    LP.GuardSecure(b)", "    LP.pickButtons[#LP.pickButtons + 1] = { b = b, target = target }"),
    ("guard: not in combat", "Pick.lua", "function LP.GuardSecure(b)\n    if LP.Game.InCombat() then return false end", "function LP.GuardSecure(b)"),
    ("guard: the snippet hides", "Pick.lua", 'if f then f:Hide() hid = hid + 1 end end', 'if f then f:Show() hid = hid + 1 end end'),
    ("guard: the snippet waits for the fight", "Pick.lua", 'if newstate == "fight" then local n = self', 'if true then local n = self'),
    ("tooltip: the minimap tooltip goes", "UI.lua", "if mmButton and LP.Game.TooltipOwner() == mmButton then LP.Game.HideTooltip() end", ""),
    ("tooltip: only the minimap tooltip goes", "UI.lua", "if mmButton and LP.Game.TooltipOwner() == mmButton then", "if mmButton then"),
    ("taint scan: only Picky's own values", "Core.lua", 'if who == "Picky" or who == ADDON then', "if who then"),
    ("taint scan: other addons are counted", "Core.lua", "others[who] = (others[who] or 0) + 1", ""),
    ("taint scan: not in combat", "Core.lua", 'if LP.Game.InCombat() then if show then LP.Print("taint scan: not in combat") end return nil end', ""),
    ("taint scan: globals are checked", "Core.lua", 'if type(k) == "string" then Check(nil, "global ", k) end', ""),
    ("tooltip: Picky has its own tooltip", "Core.lua", 'ownTip = CreateFrame("GameTooltip", "PickyTooltip", UIParent, "GameTooltipTemplate")', "ownTip = GameTooltip"),
    ("tooltip: the click area hides the game's tooltip", "Pick.lua", "    LP.Game.HideGameTooltip()   -- the game's item tooltip", "    -- the game's item tooltip"),
    ("stealth: stealth puts Picky to sleep", "Core.lua", "if fighting or LP.Game.Stealthed() then LP.Sleep(not fighting) else LP.Wake() end", "if fighting then LP.Sleep(not fighting) else LP.Wake() end"),
    ("stealth: the end of the stealth wakes Picky", "Core.lua", "LP.Sleep(not fighting) else LP.Wake() end", "LP.Sleep(not fighting) end"),
    ("stealth: events in stealth are ignored", "Core.lua", "local still = fighting or LP.Game.Stealthed()", "local still = fighting"),
    ("stealth: a fight end in stealth does not wake", "Core.lua", 'if event == "PLAYER_REGEN_ENABLED" and not LP.Game.Stealthed() then LP.Wake() end', 'if event == "PLAYER_REGEN_ENABLED" then LP.Wake() end'),
    ("stealth: the window stays for stealth", "Core.lua", "if not quiet and LP.FightHide then", "if LP.FightHide then"),
    ("stealth: the fight still closes the window", "Core.lua", "if not quiet and LP.FightHide then", "if false then"),
    ("stealth: the stealth events stay registered", "Core.lua", '"UPDATE_SHAPESHIFT_FORM", "UPDATE_STEALTH" }   -- stay', '"UPDATE_SHAPESHIFT_FORM" }   -- stay'),
    ("stealth: the stealth events are registered again", "Core.lua", 'local ALWAYS = { "PLAYER_REGEN_DISABLED", "UPDATE_SHAPESHIFT_FORM", "UPDATE_STEALTH" }', 'local ALWAYS = { "PLAYER_REGEN_DISABLED", "UPDATE_SHAPESHIFT_FORM" }'),
    ("report: at most 20 events", "Core.lua", "ringN = ringN % 20 + 1", "ringN = ringN % 2 + 1"),
    ("report: oldest first", "Core.lua", "local at = (ringN + i - 1) % 20 + 1", "local at = (20 - i + ringN) % 20 + 1"),
    ("report: only Picky's blocks", "Finder.lua", 'if addon == "Picky" or addon == ADDON then\n            LP.blockCount', 'if true then\n            LP.blockCount'),
    ("report: not printed in combat", "Finder.lua", "if not b.fighting and LP.db then LP.Debug", "if LP.db then LP.Debug"),
    ("report: saved for /picky block", "Finder.lua", "if LP.db then LP.db.lastBlock = b end", ""),
    ("report: printed after the fight", "Core.lua", "if LP.ReportBlock then pcall(LP.ReportBlock) end", ""),
    ("bindings: no BINDING globals", "Core.lua", "-- No BINDING_HEADER_PICKY / BINDING_NAME_PICKY_* globals:", '_G.BINDING_NAME_PICKY_TOGGLE = "Picky window"\n-- No BINDING_HEADER_PICKY / BINDING_NAME_PICKY_* globals:'),
    ("report: kept for /picky copy", "Core.lua", 'LP.lastReport = table.concat(lines, "\\n")', ""),
    ("report: the copy box on request", "Core.lua", "if show and not LP.Game.InCombat() and LP.ShowCopy then", "if not LP.Game.InCombat() and LP.ShowCopy then"),
    ("report: no copy box in combat", "Core.lua", "if show and not LP.Game.InCombat() and LP.ShowCopy then", "if show and LP.ShowCopy then"),
    ("report: every line goes to the chat", "Core.lua", "for _, l in ipairs(lines) do LP.Print(l) end", ""),
    ("report: the list can be emptied", "Core.lua", "function LP.ResetRecentEvents() ringE, ringT, ringN = {}, {}, 0 end", "function LP.ResetRecentEvents() end"),
    ("sleep: what changed is read again", "Core.lua", "for _, event in ipairs(LP.replay) do pcall(LP.Dispatch, event) end", ""),
    ("sleep: what is read again (equipment)", "Core.lua", 'LP.replay = { "PLAYER_EQUIPMENT_CHANGED", ', 'LP.replay = { '),
    ("sleep: an event in combat puts Picky to sleep", "Core.lua", 'if still and not LP.sleeping and event ~= "PLAYER_REGEN_ENABLED" then LP.Sleep(not fighting) end', ""),
    ("sleep: own spell events for the player only", "Core.lua", 'if event:find("^UNIT_SPELLCAST_") and frame.RegisterUnitEvent then', "if false then"),
    ("sleep: the timer cap", "Core.lua", "#LP.deferred < 200", "#LP.deferred < 2000"),
    ("sleep: the end of the fight gets through", "Core.lua", "PLAYER_REGEN_ENABLED = true,\n    PLAYER_REGEN_DISABLED = true", "PLAYER_REGEN_DISABLED = true"),
    ("sleep: a timer in combat waits", "Core.lua", "function LP.TimerDue(fn)\n    if LP.Game.InCombat() then", "function LP.TimerDue(fn)\n    if false then"),
    ("sleep: waiting timers run after the fight", "Core.lua", "for _, fn in ipairs(todo) do pcall(fn) end", ""),
    ("sleep: asleep only in combat", "Core.lua", "if not LP.Game.InCombat() then return false end", "if true then return false end"),
    ("sleep: the window is not opened in combat (show)", "UI.lua", "if LP.SleepsNow() then return end   -- the window", "-- the window"),
    ("sleep: the window is not opened in combat (guide)", "UI.lua", "function LP.OpenGuide(stage)\n    if LP.SleepsNow() then return end", "function LP.OpenGuide(stage)"),
    ("sleep: the window is not opened in combat (toggle)", "UI.lua", "function LP.ToggleUI()\n    if LP.SleepsNow() then return end", "function LP.ToggleUI()"),
    ("sleep: no announcement in combat", "Finder.lua", "    if LP.SleepsNow(not manual) then return end   -- no chat message in combat\n", ""),
    ("seek word: jemand", "Finder.lua", '"braucht", "wer", "jemand",\n    "anyone"', '"braucht", "wer",\n    "anyone"'),
    ("exclude word: wts", "Finder.lua", '"wts", ', ""),
    ("exclude word: where", "Finder.lua", '"where", "wo",', '"wo",'),
    ("keyword hint: chest typos", "Finder.lua", "or ChestLike(s)", ""),
    ("keyword estimates are used", "Finder.lua", "if not req and hint then", "if false then"),
    ("item links give the exact value", "Finder.lua", "if b and (not req or b[1] > req) then req, label = b[1], LP.BoxName(id) end", "if b and not req then req, label = b[1], LP.BoxName(id) end"),
    ("several item links: the highest", "Finder.lua", "(not req or b[1] > req)", "(not req or b[1] < req)"),
    ("keywords: the highest estimate", "Finder.lua", "(not req or k[2] > req)", "(not req or k[2] < req)"),
    # --- a request split into several messages
    ("split: window too long", "Finder.lua", "local MSG_WINDOW = 5", "local MSG_WINDOW = 60"),
    ("split: window too short", "Finder.lua", "local MSG_WINDOW = 5", "local MSG_WINDOW = 1"),
    ("split: too few parts are kept", "Finder.lua", "local MSG_MAX = 4", "local MSG_MAX = 1"),
    ("split: too many parts are kept", "Finder.lua", "local MSG_MAX = 4", "local MSG_MAX = 100"),
    ("split: parts are used up by the request", "Finder.lua", "                kept = {}\n                LP.Debug", "                LP.Debug"),
    ("split: only the same player", "Finder.lua", "local k = (LP.Short(name) or name):lower()\n        local t0", 'local k = "everyone"\n        local t0'),
    ("split: the combination uses the strict rules", "Finder.lua", "Analyze(table.concat(parts, \" \"), false)", "Analyze(table.concat(parts, \" \"), true)"),
    ("split: sale and advertisement words are kept as vetoes", "Finder.lua", "why.seek or why.excl or why.ad) then\n            -- keep fragments", "why.seek) then\n            -- keep fragments"),
    ("split: chatter is not stored", "Finder.lua", "if not ok and (why.lock or why.verb or why.rogue or why.seek or why.excl or why.ad) then", "if not ok then"),
    ("split: old players are forgotten", "Finder.lua", "if t0 - list[#list].t > MSG_WINDOW then LP.recentMsgs[key] = nil end", ""),
    ("split: old parts are dropped", "Finder.lua", "if t0 - e.t <= MSG_WINDOW then kept[#kept + 1] = e end", "kept[#kept + 1] = e"),
    # (not listed: the order of the parts does not matter, the rules look at the words, so a different order is not a different behaviour)
    # --- reading and advertising channels
    ("channels: new channels are read by default", "Finder.lua", "return not (off and off[key])", "return off ~= nil and off[key] == nil"),
    ("channels: a switched-off channel stays off", "Finder.lua", "f.readOff[key] = (not on) and true or nil", "f.readOff[key] = nil"),
    # (not listed: the early "whispers are always read" return in ChatAllowed is a second safeguard; without it a whisper has no key and is read anyway)
    ("channels: say key", "Finder.lua", 'if event == "CHAT_MSG_SAY" then return "say" end', ""),
    ("channels: guild key", "Finder.lua", 'if event == "CHAT_MSG_GUILD" then return "guild" end', ""),
    ("channels: the local trade channel is not a default", "Finder.lua", 'if l:find("lokal", 1, true) or l:find("local", 1, true) then return false end', ""),
    ("channels: key without the zone part", "Finder.lua", '"%s*%-.*$"', '"%s*X.*$"'),
    ("announce: 60 second pause", "Finder.lua", "now - LP.lastAd < 60", "now - LP.lastAd < 0"),
    ("announce: guild is opt-in", "Finder.lua", 'return type(ad.channels) == "table" and ad.channels.guild == true', "return true"),
    ("menus: the guild only inside a guild", "Finder.lua", "if LP.InGuild() then list[#list + 1] = { key = \"guild\", label = L[\"Guild\"] } end\n    for _, ch in ipairs(LP.ChannelList()) do list[#list + 1] = { key = ch.key, label = ch.id", "list[#list + 1] = { key = \"guild\", label = L[\"Guild\"] }\n    for _, ch in ipairs(LP.ChannelList()) do list[#list + 1] = { key = ch.key, label = ch.id"),
    # --- decisions about a request
    ("decide: too high a skill is refused", "Finder.lua", "if req.req and req.req > skill then", "if false then"),
    ("decide: exactly enough skill is fine", "Finder.lua", "if req.req and req.req > skill then", "if req.req and req.req >= skill then"),
    ("decide: unknown box waits", "Finder.lua", "if not req.req and not f.inviteUnknown then", "if false then"),
    ("decide: auto invite off waits for a click", "Finder.lua", "if not f.autoInvite then", "if false then"),
    ("decide: busy group queues", "Finder.lua", "if (LP.InGroup() or LP.pending) and f.onlyWhenFree then", "if false then"),
    ("invite: a full group queues", "Finder.lua", "if LP.GroupCount() >= 5 then", "if LP.GroupCount() >= 50 then"),
    ("orders: open requests expire", "Finder.lua", "local OPEN_EXPIRE = 900", "local OPEN_EXPIRE = 900000"),
    ("pick: grace period", "Pick.lua", "local PICK_GRACE = 3", "local PICK_GRACE = 0"),
    # --- state, invites, thanks, orders
    ("state: oldest waiting request first", "State.lua", "function LP.NextInvitable()\n    for i = #LP.requests, 1, -1 do   -- oldest first", "function LP.NextInvitable()\n    for i = 1, #LP.requests do   -- oldest first"),
    ("state: only waiting requests can be invited", "State.lua", "local INVITABLE = { new = true, manual = true, queued = true }", "local INVITABLE = { new = true, manual = true, queued = true, toohigh = true }"),
    ("auto accept: needs the setting", "Finder.lua", "if not f or not f.enabled or not f.autoAccept then return false", "if not f or not f.enabled then return false"),
    ("auto accept: duty has to be on", "Finder.lua", "if not f or not f.enabled or not f.autoAccept then return false", "if not f or not f.autoAccept then return false"),
    ("auto accept: not while in a group", "Finder.lua", "if LP.InGroup() then return false, \"already in a group\" end", ""),
    ("auto accept: ignored players are refused", "Finder.lua", "if LP.IsIgnored(short) then return false, \"ignored player\" end", ""),
    ("thanks: only once", "Finder.lua", "if not r or r.thanked or not f.thanks or (r.tipTotal or 0) <= 0 then return end", "if not r or not f.thanks or (r.tipTotal or 0) <= 0 then return end"),
    ("thanks: only with a tip", "Finder.lua", "if not r or r.thanked or not f.thanks or (r.tipTotal or 0) <= 0 then return end", "if not r or r.thanked or not f.thanks then return end"),
    ("thanks: only when switched on", "Finder.lua", "if not r or r.thanked or not f.thanks or (r.tipTotal or 0) <= 0 then return end", "if not r or r.thanked or (r.tipTotal or 0) <= 0 then return end"),
    ("thanks: thanked count", "Finder.lua", "if not LP.IsDry() then LP.db.stats.thanked = LP.db.stats.thanked + 1 end\nend", "end"),
    ("tips: counted in the statistics", "Finder.lua", "if not simulated then LP.db.stats.tips = LP.db.stats.tips + tip end", ""),
    ("tips: a tip in the group is collected, not thanked at once", "Finder.lua", "req.tipTotal = (req.tipTotal or 0) + tip\n            req.thanked = false", "req.tipTotal = (req.tipTotal or 0)\n            req.thanked = false"),
    ("tips: still counted on the order when thanks is off", "Finder.lua", "req.tipTotal = (req.tipTotal or 0) + tip   -- thanks is off: still count the tip on the order", ""),
    ("orders: open requests that are old move to done", "Finder.lua", 'if (r.status == "new" or r.status == "manual" or r.status == "queued") and now - r.time > OPEN_EXPIRE then', 'if false then'),
    ("orders: a trade without joining is accepted", "Finder.lua", 'r.status = "done"\n    r.endStamp = time()\n    r.tradedWithoutGroup = true', 'r.endStamp = time()\n    r.tradedWithoutGroup = true'),
    ("invites: counted in the statistics", "Finder.lua", "if not LP.IsDry() then LP.db.stats.invited = LP.db.stats.invited + 1 end", ""),
    ("picked: counted in the statistics", "Finder.lua", "if not simulated then LP.db.stats.picked = LP.db.stats.picked + 1 end", ""),
    # --- helpers
    ("money: gold part", "Core.lua", 'if g > 0 then t[#t + 1] = g .. "g" end', ""),
    ("money: nothing is 0g", "Core.lua", 't[1] = "0g"', 't[1] = "0k"'),
    ("names: two part names must match", "Core.lua", "if ra ~= \"\" and rb ~= \"\" then return ra == rb end", ""),
    ("names: first names must match", "Core.lua", 'if fa == "" or fa ~= fb then return false end', ""),
    ("skill: estimate from the level", "Core.lua", 'math.min(300, LP.Game.UnitLevel() * 5)', 'math.min(300, LP.Game.UnitLevel() * 4)'),
    ("skill: stored skill not for a character without Pick Lock", "Core.lua", "and LP.PickLockKnown() ~= false then", "then"),
    ("skill: not learned means 0", "Core.lua", "if LP.PickLockKnown() == false then", "if false then"),
    ("merge: stats are summed", "Core.lua", "(tonumber(db.stats[name]) or 0) + (tonumber(c.stats[name]) or 0)", "(tonumber(c.stats[name]) or 0)"),
    ("merge: orders newest first", "Core.lua", "if sx ~= sy then return sx > sy end", "if sx ~= sy then return sx < sy end"),
    ("merge: the per-character table is removed", "Core.lua", "db.chars = nil\n", "\n"),
    ("merge: the highest skill", "Core.lua", "if (tonumber(c.skillBase) or 0) > (tonumber(db.skillBase) or 0) then db.skillBase = c.skillBase end", ""),
    ("defaults: wait before leaving", "Core.lua", "leaveDelay = 5,", "leaveDelay = 10,"),
    ("defaults: auto invite is off", "Core.lua", "autoInvite = false,", "autoInvite = true,"),
    ("defaults: invite unknown is off", "Core.lua", "inviteUnknown = false,", "inviteUnknown = true,"),
    # --- data
    ("data: thorium lockbox", "Data.lua", '[5759]  = { 225,', '[5759]  = { 250,'),
    ("data: battered chest has no requirement", "Data.lua", '[6356]  = { 1, ', '[6356]  = { 70,'),
    ("data: ornate bronze lockbox", "Data.lua", '[4632]  = { 1, ', '[4632]  = { 25,'),
    ("data: iron keyword is a whole word", "Data.lua", '{ "%f[%a]iron%f[%A]", 125, L["Iron box"], true }', '{ "iron", 125, L["Iron box"] }'),
    ("data: thorium keyword", "Data.lua", '{ "thorium", 225,', '{ "thorium", 250,'),
    ("data: stage 2 level requirement", "Data.lua", "from = 110, to = 150, title = \"110 - 150\", levelReq = 30", "from = 110, to = 150, title = \"110 - 150\", levelReq = 25"),
    ("data: Alliance start spot", "Data.lua", 'faction = "A", best = true, where = L["Alther\'s Mill"]', 'faction = "H", best = true, where = L["Alther\'s Mill"]'),
    ("data: level cap advice threshold", "Data.lua", "if skill >= level * 5 then", "if skill > level * 5 then"),
    ("data: level cap advice next level", "Data.lua", "math.ceil((skill + 1) / 5)", "math.ceil(skill / 5)"),
    ("data: reach uses 5 x level", "Data.lua", "(tonumber(level) or 1) * 5)", "(tonumber(level) or 1) * 4)"),
    ("data: reach is limited by the rank", "Data.lua", "math.min(rank, cap)", "cap"),
    ("tests: chat output muted during the self tests", "Tests.lua", "LP.selfTesting = true    --", "LP.selfTesting = false    --"),
    ("data: guide stage borders", "Data.lua", "from = 110, to = 150", "from = 110, to = 160"),
    # --- toast (the small popup)
    ("toast: a new toast is checked at once", "Toast.lua", "    lastCheck = 0   -- a new toast", "    -- a new toast"),
    ("toast: too old closes it", "Toast.lua", "now - frame.shownAt > frame.maxAge", "now - frame.shownAt < frame.maxAge"),
    ("toast: invalid closes it", "Toast.lua", "if ok and not res then Finish() end", "if false then Finish() end"),
    ("toast: DismissKey checks the prefix", "Toast.lua", 'frame.key:find(prefix, 1, true) == 1', "true"),
    ("toast: DismissRequest checks the player", "Toast.lua", "frame.reqName and name and LP.SameName(frame.reqName, name)", "frame.reqName"),
    ("toast: a click closes before it acts", "Toast.lua", "        T.Dismiss()\n        if fn then fn() end", "        if fn then fn() end"),
    ("toast: too-high requests get no popup", "Toast.lua", "        return   -- nothing to do about it: no popup", "        item.hint = \"\""),
    ("toast: invited toast age", "Toast.lua", "item.maxAge = 60", "item.maxAge = 600"),
    ("toast: grouped toast age", "Toast.lua", "item.maxAge = 8", "item.maxAge = 80"),
    ("toast: tip of the customer in the group", "Toast.lua", "if LP.partner and LP.SameName(name, LP.partner) then return T.Trade(name, copper) end", ""),
    # --- Pick.lua: the click-area decision
    ("pick: grace period length", "Pick.lua", "local PICK_GRACE = 3", "local PICK_GRACE = 30"),
    ("pick: grace period is checked", "Pick.lua", "(LP.Game.Time() - t) < PICK_GRACE", "true"),
    ("pick: a just-picked box counts as open", "Pick.lua", "if LP.RecentlyPicked(bag, slot) then return false end", ""),
    ("pick: no-lock cache lasts 30 s", "Pick.lua", "LP.Game.Time() + 30", "LP.Game.Time() + 3000"),
    ("pick: no-lock cache is used", "Pick.lua", "if untilT and LP.Game.Time() < untilT then return false end", ""),
    ("pick: a locked unknown item is remembered", "Pick.lua", "        lockableID[id] = true\n", ""),
    ("pick: the requirement comes from the table", "Pick.lua", "local req = box and box[1]", "local req = nil"),
    ("pick: an unreadable slot is not locked", "Pick.lua", "if locked == nil then return false end", ""),
    # --- the box list
    ("boxes: open ones first", "Pick.lua", "if a.action ~= b.action then return a.action == \"open\" end", "if a.action ~= b.action then return a.action ~= \"open\" end"),
    ("boxes: highest skill first", "Pick.lua", "if a.req ~= b.req then return a.req > b.req end", "if a.req ~= b.req then return a.req < b.req end"),
    ("boxes: too high are not offered", "Pick.lua", "if LP.skillEstimated or skill >= box[1] then", "if true then"),
    ("boxes: estimated skill offers all", "Pick.lua", "if LP.skillEstimated or skill >= box[1] then", "if skill >= box[1] then"),
    ("boxes: skill equal is enough", "Pick.lua", "skill >= box[1] then", "skill > box[1] then"),
    ("boxes: just picked counts as open", "Pick.lua", "if LP.RecentlyPicked(bag, slot) then locked = false else", "if false then locked = false else"),
    ("boxes: unreadable slots are skipped", "Pick.lua", "if locked == false then\n                    list", "if not locked then\n                    list"),
    ("boxes: too-high count", "Pick.lua", "tooHigh = tooHigh + 1", "tooHigh = tooHigh"),
    # --- secret values (1.2.4: "attempt to index local 'msg' (a secret string value")
    ("secret: skill message", "Core.lua", 'if type(msg) == "string" and not LP.Game.IsSecret(msg) and LP.db', 'if type(msg) == "string" and LP.db'),
    ("secret: chat message", "Finder.lua", "if LP.Game.IsSecret(msg) or LP.Game.IsSecret(sender) or LP.Game.IsSecret(chanString) or LP.Game.IsSecret(baseName) then return end", "if false then return end"),
    ("secret: chat sender", "Finder.lua", "if LP.Game.IsSecret(msg) or LP.Game.IsSecret(sender) or", "if LP.Game.IsSecret(msg) or"),
    ("secret: trade info", "Finder.lua", "if not msg or LP.Game.IsSecret(msg) then return end", "if not msg then return end"),
    ("secret: error text", "Pick.lua", "    if LP.Game.IsSecret(msg) then return end\n    if LP.lastClickAt", "    if LP.lastClickAt"),
    ("secret: cast success", "Pick.lua", 'if unit ~= "player" or LP.Game.IsSecret(a) or LP.Game.IsSecret(b) then return end   -- secret in combat: cannot be compared\n    local id = (type(b) == "number" and b) or (type(a) == "number" and a)\n    local name = (type(a) == "string" and a)\n    if id == LP.PICK_SPELL_ID or (name and name == LP.PickName()) then\n        -- treat', 'if unit ~= "player" then return end\n    local id = (type(b) == "number" and b) or (type(a) == "number" and a)\n    local name = (type(a) == "string" and a)\n    if id == LP.PICK_SPELL_ID or (name and name == LP.PickName()) then\n        -- treat'),
    # --- the click area on a box (regressions of 1.2.0 - 1.2.3)
    ("area: self-check ignores a picked box", "Pick.lua", "if not t or not t:IsVisible() or not StillLocked(self) then HideOverlay() end", "if not t or not t:IsVisible() then HideOverlay() end"),
    ("area: self-check ignores a closed bag", "Pick.lua", "if not t or not t:IsVisible() or not StillLocked(self) then HideOverlay() end", "if not StillLocked(self) then HideOverlay() end"),
    ("area: self-check never runs", "Pick.lua", "        if acc < 0.2 then return end\n        acc = 0\n        if LP.Game.InCombat()", "        if true then return end\n        acc = 0\n        if LP.Game.InCombat()"),
    ("area: empty slot counts as locked", "Pick.lua", "if LP.Game.ContainerItemID(self.bag, self.slot) == nil then return false end", "if LP.Game.ContainerItemID(self.bag, self.slot) == nil then return true end"),
    ("area: trade slot check dropped", "Pick.lua", "if self.isTrade then return TradeSlotLocked() and true or false end", "if self.isTrade then return true end"),
    ("area: hint also for a picked box", "Pick.lua", "if StillLocked(self) and LP.db and LP.db.pick.hint then", "if LP.db and LP.db.pick.hint then"),
    ("area: hint ignores the setting", "Pick.lua", "if StillLocked(self) and LP.db and LP.db.pick.hint then", "if StillLocked(self) then"),
    ("area: hangs on the bag button again", "Pick.lua", "    overlay:SetParent(UIParent)\n", "    overlay:SetParent(focus)\n"),
    ("area: set up in combat", "Pick.lua", "if LP.Game.InCombat() or not LP.db or not LP.IsRogue() then return end\n    if LP.Off(\"area\")", "if not LP.db or not LP.IsRogue() then return end\n    if LP.Off(\"area\")"),
    ("area: hidden in combat (impossible)", "Pick.lua", "    if not LP.Game.InCombat() and overlay:IsShown() then\n        LP.DevDebug", "    if overlay:IsShown() then\n        LP.DevDebug"),
    ("area: grace period ignored", "Pick.lua", "    if LP.RecentlyPicked(bag, slot) then return false end   -- just picked: counts as open (see above)\n    local box", "    local box"),
    # --- test switches
    ("switch: off list misses one", "Pick.lua", 'for _, n in ipairs({ "tooltip", "area", "count", "box" })', 'for _, n in ipairs({ "tooltip", "area", "count" })'),
    ("switch: area ignored", "Pick.lua", '    if LP.Off("area") then HideOverlay() return end\n', ''),
    ("switch: count ignored", "Pick.lua", 'or LP.Off("count") then LP.boxes', 'then LP.boxes'),
    ("switch: box ignored", "UI.lua", 'LP.IsRogue() and not LP.Off("box") and true or false', 'LP.IsRogue() and true or false'),
    ("switch: tooltip ignored", "Pick.lua", 'function LP.TooltipHookWanted() return not LP.Off("tooltip") end', 'function LP.TooltipHookWanted() return true end'),
    ("area: left click does not pass through", "Pick.lua", 'overlay:SetPassThroughButtons("LeftButton", "MiddleButton", "Button4", "Button5")', 'overlay:SetPassThroughButtons("MiddleButton", "Button4", "Button5")'),
    ("area: right button passes through", "Pick.lua", 'overlay:SetPassThroughButtons("LeftButton", "MiddleButton", "Button4", "Button5")', 'overlay:SetPassThroughButtons("LeftButton", "RightButton")'),
    # --- floating secure buttons
    ("floater: stays visible over a closed window", "UI.lua", "if want and PlaceFloater(b) then b:Show() else b:SetAlpha(0) b:Hide() end", "if PlaceFloater(b) then b:Show() end"),
    ("floater: alpha not set", "UI.lua", "b:SetAlpha(want and 1 or 0)", "b:SetAlpha(1)"),
    ("floater: the game's own Show is not undone", "UI.lua", "    b:HookScript(\"OnShow\", function() SyncFloater(b) end)", "    -- no OnShow hook"),
    ("floater: wants nothing but follows the window", "UI.lua", "local want = b.wanted and b.holder:IsVisible() and true or false", "local want = b.wanted and true or false"),
    ("floater: hidden in combat (impossible)", "UI.lua", "    if LP.Game.InCombat() then return end\n    if want", "    if want"),
    # --- the box button
    ("button: not a child of the window", "UI.lua", 'CreateFrame("Button", "PickyBoxButton", UIParent,', 'CreateFrame("Button", "PickyBoxButton", parent,'),
    ("button: right click works", "UI.lua", 'b:RegisterForClicks("AnyUp", "AnyDown")', 'b:RegisterForClicks("LeftButtonUp", "LeftButtonDown")'),
    ("button: pick uses the spell", "UI.lua", 'b:SetAttribute("type", "spell")\n            b:SetAttribute("spell", LP.PickName())', 'b:SetAttribute("type", "macro")\n            b:SetAttribute("spell", LP.PickName())'),
    ("button: pick targets the slot", "UI.lua", 'b:SetAttribute("target-slot", e.slot)', 'b:SetAttribute("target-slot", e.bag)'),
    ("button: pick targets the bag", "UI.lua", 'b:SetAttribute("target-bag", e.bag)', 'b:SetAttribute("target-bag", e.slot)'),
    ("button: open uses bag and slot", "UI.lua", '"/use " .. e.bag .. " " .. e.slot', '"/use " .. e.slot .. " " .. e.bag'),
    ("button: open clears the pick target", "UI.lua", '            b:SetAttribute("target-bag", nil)\n            b:SetAttribute("target-slot", nil)\n        end', '        end'),
    ("button: pick clears the item", "UI.lua", 'b:SetAttribute("macrotext", nil)\n        else', 'else'),
    ("button: no box, no action", "UI.lua", '        b:SetAttribute("type", nil)\n        b.count:SetText("")', '        b.count:SetText("")'),
    ("button: no box, ring off", "UI.lua", '        b.count:SetText("")\n        b.glow:Hide()', '        b.count:SetText("")'),
    ("button: the number needs two boxes", "UI.lua", '#LP.boxes > 1 and #LP.boxes or ""', '#LP.boxes > 0 and #LP.boxes or ""'),
    ("button: secret cast times are compared", "UI.lua", "if LP.Game.IsSecret(cs) or LP.Game.IsSecret(ce) then return end", "-- no secret check"),
    ("button: secret spell cooldown is compared", "UI.lua", "if LP.Game.IsSecret(start) or LP.Game.IsSecret(dur) then return end", "-- no secret check"),
    ("combat: tooltip check asks the mouse in combat", "Pick.lua", "local function CheckOverlayAtMouse()\n    if LP.Game.InCombat() then return end\n", "local function CheckOverlayAtMouse()\n"),
    ("combat: tooltip refresh runs in combat", "Pick.lua", "local function RefreshTooltip()\n    if LP.Game.InCombat() then return end\n", "local function RefreshTooltip()\n"),
    ("combat: hover inspection runs in combat", "Pick.lua", "    if LP.Game.InCombat() then return end   -- no mouse or tooltip work in combat\n", ""),
    ("combat: click area has no tooltip in combat", "Pick.lua", 'overlay:SetScript("OnEnter", function(self)\n    LP.Game.HideGameTooltip()', 'overlay:SetScript("OnEnter", function(self)\n    if LP.Game.InCombat() then return end\n    LP.Game.HideGameTooltip()'),
    ("combat: box button builds a tooltip in combat", "UI.lua", "        if LP.Game.InCombat() then return end   -- no tooltip work in combat\n", ""),
    ("combat: minimap tooltip in combat", "UI.lua", "mm:SetScript(\"OnEnter\", NoCombat(MinimapTooltip))", "mm:SetScript(\"OnEnter\", MinimapTooltip)"),
    ("pick start: the mouse is not checked", "Pick.lua", "if s.b:IsShown() and s.b:IsMouseOver() then", "if s.b:IsShown() then"),
    ("pick start: any spell counts", "Pick.lua", "or spellId ~= LP.PICK_SPELL_ID then return end\n    local t = LP.ClickedPickTarget()", "then return end\n    local t = LP.ClickedPickTarget()"),
    ("pick start: remembered in combat", "Pick.lua", 'if unit ~= "player" or LP.Game.InCombat() or LP.Game.IsSecret(spellId)', 'if unit ~= "player" or LP.Game.IsSecret(spellId)'),
    ("pick start: secret spell id is compared", "Pick.lua", 'or LP.Game.IsSecret(spellId) or spellId ~= LP.PICK_SPELL_ID', 'or spellId ~= LP.PICK_SPELL_ID'),
    ("pick start: an open box is remembered as picked", "UI.lua", 'if e and e.action == "pick" then return e.bag, e.slot end end)', 'if e then return e.bag, e.slot end end)'),
    ("click hooks: a hook on the box button click", "UI.lua", '    b:RegisterForClicks("AnyUp", "AnyDown")', '    b:HookScript("PreClick", function() end)\n    b:RegisterForClicks("AnyUp", "AnyDown")'),
    ("click hooks: a hook on the click area", "Pick.lua", 'overlay:EnableMouse(true)\n', 'overlay:EnableMouse(true)\noverlay:HookScript("PostClick", function() end)\n'),
    ("global check: game tooltip lines count as a change", "Tests.lua", 'and not IsTooltipLine(name) then', 'then'),
    ("global check: Picky names count as a change", "Tests.lua", 'not name:find("^Picky") and not IsTooltipLine(name)', 'not IsTooltipLine(name)'),
    ("global check: a new global is ignored", "Tests.lua", 'if before[k] == nil and not name:find("^Picky")', 'if false and not name:find("^Picky")'),
    ("combat: tab template tooltip in combat", "UI.lua", "    tab:SetScript(\"OnEnter\", function(self, ...)\n        if LP.Game.InCombat() then return end\n", "    tab:SetScript(\"OnEnter\", function(self, ...)\n"),
    ("tab template: its own OnEnter is dropped", "UI.lua", "        if orig then return orig(self, ...) end", "        return"),
    # --- chat words: lowercase of other alphabets, own words, switched-off words (Words.lua)
    ("lower: the chat text is lowered with the UTF-8 lowercase", "Finder.lua", "local s = LP.Lower(clean)", "local s = clean:lower()"),
    ("lower: the multiplication sign is no letter", "Words.lua", "and cp ~= 0xD7 then", "then"),
    ("lower: Latin-1 capitals", "Words.lua", "cp >= 0xC0 and cp <= 0xDE", "cp >= 0xC1 and cp <= 0xDE"),
    ("lower: Latin-1 capitals end", "Words.lua", "cp >= 0xC0 and cp <= 0xDE", "cp >= 0xC0 and cp <= 0xDD"),
    ("lower: Latin Extended-A, even capitals", "Words.lua", "cp >= 0x100 and cp <= 0x137 and cp ~= 0x130 and cp % 2 == 0", "cp >= 0x102 and cp <= 0x137 and cp ~= 0x130 and cp % 2 == 0"),
    ("lower: the dotted capital I stays", "Words.lua", "cp <= 0x137 and cp ~= 0x130 and", "cp <= 0x137 and"),
    ("lower: Latin Extended-A, odd capitals", "Words.lua", "cp >= 0x139 and cp <= 0x148 and cp % 2 == 1", "cp >= 0x13B and cp <= 0x148 and cp % 2 == 1"),
    ("lower: Latin Extended-A, odd capitals end", "Words.lua", "cp >= 0x139 and cp <= 0x148 and cp % 2 == 1", "cp >= 0x139 and cp <= 0x146 and cp % 2 == 1"),
    ("lower: Latin Extended-A, second even block", "Words.lua", "cp >= 0x14A and cp <= 0x177 and cp % 2 == 0", "cp >= 0x14C and cp <= 0x177 and cp % 2 == 0"),
    ("lower: Latin Extended-A, second even block end", "Words.lua", "cp >= 0x14A and cp <= 0x177 and cp % 2 == 0", "cp >= 0x14A and cp <= 0x175 and cp % 2 == 0"),
    ("lower: Y with diaeresis", "Words.lua", "elseif cp == 0x178 then n = 0xFF", "elseif cp == 0x178 then n = 0x178"),
    ("lower: Latin Extended-A, last block", "Words.lua", "cp >= 0x179 and cp <= 0x17E and cp % 2 == 1", "cp >= 0x17B and cp <= 0x17E and cp % 2 == 1"),
    ("lower: Latin Extended-A, last block end", "Words.lua", "cp >= 0x179 and cp <= 0x17E and cp % 2 == 1", "cp >= 0x179 and cp <= 0x17C and cp % 2 == 1"),
    ("lower: Greek capitals", "Words.lua", "cp >= 0x391 and cp <= 0x3A9", "cp >= 0x392 and cp <= 0x3A9"),
    ("lower: Greek capitals end", "Words.lua", "cp >= 0x391 and cp <= 0x3A9", "cp >= 0x391 and cp <= 0x3A8"),
    ("lower: Cyrillic capitals", "Words.lua", "cp >= 0x410 and cp <= 0x42F", "cp >= 0x411 and cp <= 0x42F"),
    ("lower: Cyrillic capitals end", "Words.lua", "cp >= 0x410 and cp <= 0x42F", "cp >= 0x410 and cp <= 0x42E"),
    ("lower: Cyrillic Ё and others", "Words.lua", "cp >= 0x400 and cp <= 0x40F then n = cp + 80", "cp >= 0x401 and cp <= 0x40F then n = cp + 80"),
    ("lower: Cyrillic Ё and others end", "Words.lua", "cp >= 0x400 and cp <= 0x40F then n = cp + 80", "cp >= 0x400 and cp <= 0x40E then n = cp + 80"),
    ("words: the client's own language words are shown", "Words.lua", 'return code == "en" or code == LP.ClientLang()', 'return code == "en"'),
    ("words: English is always shown", "Words.lua", 'return code == "en" or code == LP.ClientLang()', 'return code == LP.ClientLang()'),
    ("words: other languages are hidden in the list", "Words.lua", "if LP.ShowWordLang(LP.WordLang(w)) then built[#built + 1]", "if true then built[#built + 1]"),
    ("words: German word kiste", "Words.lua", "kiste,kisten,truhe", "kisten,truhe"),
    ("words: German phrase der mir", "Words.lua", "der mir,die mir,", ""),
    ("words: German phrase trinkgeld willkommen", "Words.lua", "trinkgeld gern,trinkgeld willkommen,", "trinkgeld gern,"),
    ("words: the box list shows every box", "Words.lua", "for _, id in ipairs(ids) do built[#built + 1] =", "for _, id in ipairs({}) do built[#built + 1] ="),
    ("words: the box list shows the skill", "Words.lua", 'LP.BoxName(id) .. " " .. LP.BOXES[id][1], off = false', 'LP.BoxName(id), off = false'),
    ("words: an import takes line breaks as separators", "Words.lua", '"[^\\r\\n,;]+"', '"[^,;]+"'),
    ("words: an import takes commas as separators", "Words.lua", '"[^\\r\\n,;]+"', '"[^\\r\\n;]+"'),
    ("words: an import takes semicolons as separators", "Words.lua", '"[^\\r\\n,;]+"', '"[^\\r\\n,]+"'),
    ("words: a material is a whole line (no comma split)", "Words.lua", 'group == "mats" and "[^\\r\\n]+"', 'group == "mats" and "[^\\r\\n,;]+"'),
    ("words: an import counts what it skipped", "Words.lua", "else skipped = skipped + 1 first = first or why end", "else first = first or why end"),
    ("words: an import names the first reason", "Words.lua", "first = first or why end", "first = why end"),
    ("words: an import skips empty lines", "Words.lua", 'if entry:find("%S") then', "if true then"),
    ("words: export lists one word per line", "Words.lua", 'return table.concat(own, "\\n")', 'return table.concat(own, ",")'),
    ("words: the import box closes for a fight", "WordsUI.lua", "    if importBox and importBox:IsShown() then importBox:Hide() end\n", ""),
    ("words: nothing to export gives a hint", "WordsUI.lua", 'if text == "" then frame.error:SetText(', 'if false then frame.error:SetText('),
    ("words: export opens the copy box", "WordsUI.lua", "if LP.ShowCopy then LP.ShowCopy(text) end", ""),
    ("area: {area} is replaced", "Core.lua", 'text = text:gsub("{area}", Area):gsub("{city}", Area)', 'text = text:gsub("{city}", Area)'),
    ("area: the old {city} still works", "Core.lua", 'text = text:gsub("{area}", Area):gsub("{city}", Area)', 'text = text:gsub("{area}", Area)'),
    ("area: saved texts of the ad are migrated", "Core.lua", "for _, t in ipairs({ db.ad, db.finder }) do", "for _, t in ipairs({ db.finder }) do"),
    ("area: saved texts of the finder are migrated", "Core.lua", "for _, t in ipairs({ db.ad, db.finder }) do", "for _, t in ipairs({ db.ad }) do"),
    ("area: every place in a text is migrated", "Core.lua", 't[k] = v:gsub("{city}", "{area}")', 't[k] = v:gsub("{city}", "{area}", 1)'),
    ("area: the migration runs only once", "Core.lua", "    if db.areaMigrated then return end\n", ""),
    ("area: the migration is remembered", "Core.lua", "    db.areaMigrated = true\n", ""),
    ("area: migrating happens at load", "Core.lua", "    LP.MigrateAreaName(LP.db)\n", ""),
    ("live checks: the result is handed back", "Tests.lua", "        if done then done(bad) end\n    end)\n    return true", "    end)\n    return true"),
    ("live checks: a missing click area is reported at once", "Tests.lua", "if not overlay then if done then done(nil) end return false end", "if not overlay then return false end"),
    ("live checks: a click area that came back is a problem", "Tests.lua", 'if overlay:IsShown() then bad[#bad + 1] = "the click area came back', 'if false then bad[#bad + 1] = "the click area came back'),
    ("words: own words are cleaned (lowercase)", "Words.lua", 'local w = LP.Lower(raw):gsub(', 'local w = raw:gsub('),
    ("words: own words are trimmed at the end", "Words.lua", ':gsub("^ ", ""):gsub(" $", "")', ':gsub("^ ", "")'),
    ("words: own words are trimmed at the start", "Words.lua", ':gsub("^ ", ""):gsub(" $", "")', ':gsub(" $", "")'),
    ("words: own words have one space", "Words.lua", ':gsub("%s+", " ")', ""),
    ("words: no color codes in own words", "Words.lua", 'if w:find("[%c|,;]") then', 'if w:find("[%c,;]") then'),
    ("words: no control characters in own words", "Words.lua", 'if w:find("[%c|,;]") then', 'if w:find("[|,;]") then'),
    ("words: no commas in own words (an export would fall apart)", "Words.lua", 'if w:find("[%c|,;]") then', 'if w:find("[%c|;]") then'),
    ("words: no semicolons in own words (an export would fall apart)", "Words.lua", 'if w:find("[%c|,;]") then', 'if w:find("[%c|,]") then'),
    ("words: longest own word", "Words.lua", "LP.WORD_MAX_LEN = 40", "LP.WORD_MAX_LEN = 41"),
    ("words: own words are counted in letters", "Words.lua", 'return #(s:gsub("[\\128-\\191]", ""))', "return #s"),
    ("words: shortest ASCII word", "Words.lua", "LP.WORD_MIN_ASCII = 3", "LP.WORD_MIN_ASCII = 2"),
    ("words: shortest ASCII word is not longer", "Words.lua", "LP.WORD_MIN_ASCII = 3", "LP.WORD_MIN_ASCII = 4"),
    ("words: shortest word of another alphabet", "Words.lua", "LP.WORD_MIN_OTHER = 2", "LP.WORD_MIN_OTHER = 1"),
    ("words: shortest word of another alphabet is not longer", "Words.lua", "LP.WORD_MIN_OTHER = 2", "LP.WORD_MIN_OTHER = 3"),
    ("words: other alphabets get the shorter minimum", "Words.lua", 'local min = w:find("[\\128-\\255]") and LP.WORD_MIN_OTHER or LP.WORD_MIN_ASCII', "local min = LP.WORD_MIN_ASCII"),
    ("words: most own words per group", "Words.lua", "LP.WORD_MAX = 200", "LP.WORD_MAX = 201"),
    ("words: a full group is checked", "Words.lua", "if #g.add >= LP.WORD_MAX then", "if false then"),
    ("words: a full material group is checked", "Words.lua", "if #m >= LP.WORD_MAX then", "if false then"),
    ("words: an own word twice", "Words.lua", "for _, x in ipairs(g.add) do if x == w then", "for _, x in ipairs(g.add) do if false then"),
    ("words: an own material twice", "Words.lua", "if ValidMat(e) and e.w == w then", "if false then"),
    ("words: a built-in word is not added again", "Words.lua", "    for _, x in ipairs(BuiltIn(group)) do\n        if x == w then", "    for _, x in ipairs(BuiltIn(group)) do\n        if false then"),
    ("words: skill of a material, lower bound", "Words.lua", "if not skill or skill < 1 or skill > 300 then", "if not skill or skill < 0 or skill > 300 then"),
    ("words: skill of a material, upper bound", "Words.lua", "if not skill or skill < 1 or skill > 300 then", "if not skill or skill < 1 or skill > 301 then"),
    ("words: a switched-off word is gone", "Words.lua", "                if not off[w] then e.live[#e.live + 1] = w end", "                e.live[#e.live + 1] = w"),
    ("words: own words go into the live lists", "Words.lua", "if e.user and g and type(g.add) == \"table\" then", "if false then"),
    ("words: own words must be texts", "Words.lua", 'if type(w) == "string" and w ~= "" then e.live[#e.live + 1] = w end', 'e.live[#e.live + 1] = w'),
    ("words: the live lists are emptied before they are filled", "Words.lua", "for i = #e.live, 1, -1 do e.live[i] = nil end", ""),
    ("words: own materials are replaced, not piled up", "Words.lua", "for i = #keys, 1, -1 do if keys[i].user then table.remove(keys, i) end end", ""),
    ("words: own materials are added", "Words.lua", "if ValidMat(e) then keys[#keys + 1] =", "if false then keys[#keys + 1] ="),
    ("words: own materials are made again after a language change", "Words.lua", "LP.OnLanguage(function() if LP.BOXKEYS and LP.db then LP.RebuildWords() end end)", "LP.OnLanguage(function() end)"),
    ("words: switching off keeps one entry", "Words.lua", "for i = #g.off, 1, -1 do if g.off[i] == word then table.remove(g.off, i) end end", ""),
    ("words: switching on again", "Words.lua", "    if off then g.off[#g.off + 1] = word end", "    g.off[#g.off + 1] = word"),
    ("words: only built-in words can be switched off", "Words.lua", "    if not known then return false end", ""),
    ("words: a reset forgets everything of the group", "Words.lua", "LP.db.words[group] = nil", ""),
    ("words: the list shows switched-off words as off", "Words.lua", "off = off[w] and true or false }", "off = false }"),
    ("words: the sentence check says why (ignore word)", "Words.lua", 'if f.excl then why = L["An ignore word for groups and sales is in it."]', 'if false then why = L["An ignore word for groups and sales is in it."]'),
    ("words: the sentence check says why (ad)", "Words.lua", 'elseif f.ad then why = L["It looks like an offer of another rogue."]', 'elseif false then why = L["It looks like an offer of another rogue."]'),
    ("words: the sentence check says why (no box)", "Words.lua", "elseif not (f.lock or (f.verb and f.rogue)) then", "elseif false then"),
    ("words: the sentence check says why (no rogue)", "Words.lua", "elseif not (f.rogue or (f.seek and f.act)) then", "elseif false then"),
    ("words: the sentence check tries the whisper too", "Words.lua", "local whisper = LP.Analyze(msg, true)", "local whisper = pub"),
    ("words: own rogue words are checked", "Finder.lua", "local rogue = HasTok(s, ROGUE) or HasSub(s, ROGUE_SUB)", "local rogue = HasTok(s, ROGUE)"),
    ("words: own open words are checked", "Finder.lua", "local verb = HasTok(s, VERB) or HasSub(s, VERB_SUB)", "local verb = HasTok(s, VERB)"),
    ("words: own request words are checked", "Finder.lua", "local seek = HasTok(s, SEEK) or HasSub(s, SEEK_SUB)", "local seek = HasTok(s, SEEK)"),
    ("words: own request words say somebody asks", "Finder.lua", "local asked = HasTok(s, ASKER) or HasSub(s, ASKER_SUB) or", "local asked = HasTok(s, ASKER) or"),
    ("words: own ignore words are checked", "Finder.lua", "local excl = HasTok(s, EXCL) or HasSub(s, EXCL_SUB)", "local excl = HasTok(s, EXCL)"),
    ("words: own box words go to the box list", "Finder.lua", 'LP.WordList("lock", LOCKSUB, true)', 'LP.WordList("lock", LOCKSUB)'),
    ("words: own rogue words go to the rogue list", "Finder.lua", 'LP.WordList("rogue", ROGUE_SUB, true)', 'LP.WordList("rogue", ROGUE_SUB)'),
    ("words: own open words go to the open list", "Finder.lua", 'LP.WordList("open", VERB_SUB, true)', 'LP.WordList("open", VERB_SUB)'),
    ("words: own request words go to the request list", "Finder.lua", 'LP.WordList("seek", SEEK_SUB, true)', 'LP.WordList("seek", SEEK_SUB)'),
    ("words: own request words go to the asking list", "Finder.lua", 'LP.WordList("seek", ASKER_SUB, true)', 'LP.WordList("seek", ASKER_SUB)'),
    ("words: own ignore words go to the ignore list", "Finder.lua", 'LP.WordList("excl", EXCL_SUB, true)', 'LP.WordList("excl", EXCL_SUB)'),
    ("words: own ad words go to the ad list", "Finder.lua", 'LP.WordList("ad", AD_SUB, true)', 'LP.WordList("ad", AD_SUB)'),
    ("words: the German rogue word schurk stays", "Finder.lua", 'local ROGUE_SUB = { "schurk" }', "local ROGUE_SUB = {}"),
]


def run(tmp, verbose):
    p = subprocess.run(["luajit", "tools/run_tests.lua"], cwd=tmp, capture_output=True, text=True, timeout=120)
    out = (p.stdout or "") + (p.stderr or "")
    return p.returncode, out


def main():
    verbose = "-v" in sys.argv
    words = [a for a in sys.argv[1:] if not a.startswith("-")]
    if shutil.which("luajit") is None:
        print("luajit is missing: brew install luajit")
        return 2
    code, out = run(ROOT, verbose)
    if code != 0:
        print("The unchanged addon does not pass its own tests. Fix that first:\n" + out[:1500])
        return 2
    sources = {f: open(os.path.join(ROOT, f), encoding="utf-8").read() for f in FILES}
    survived, stale, killed = [], [], 0
    todo = [m for m in M if not words or any(w.lower() in m[0].lower() for w in words)]
    for name, fname, old, new in todo:
        src = sources.get(fname)
        n = src.count(old) if src is not None else 0
        if n != 1:
            stale.append((name, fname, n))
            continue
        tmp = tempfile.mkdtemp(prefix="picky-mut-")
        try:
            for f in FILES:
                shutil.copy(os.path.join(ROOT, f), tmp)
            shutil.copytree(os.path.join(ROOT, "tools"), os.path.join(tmp, "tools"))
            with open(os.path.join(tmp, fname), "w", encoding="utf-8") as fh:
                fh.write(src.replace(old, new, 1))
            code, out = run(tmp, verbose)
            if code == 0:   # the self tests did not notice: the saved-data check (tools/testdata) may still
                q = subprocess.run(["python3", "tools/check_testdata.py"], cwd=tmp, capture_output=True, text=True, timeout=600)
                if q.returncode != 0:
                    code, out = 1, "FAIL (tools/testdata) " + (q.stdout or "").strip().splitlines()[-1:][0] if (q.stdout or "").strip() else "FAIL (tools/testdata)"
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
        if code == 0:
            survived.append(name)
            print("SURVIVED  " + name)
        else:
            killed += 1
            if verbose:
                first = next((l for l in out.splitlines() if l.startswith(("FAIL", "ERROR", "SYNTAX"))), out.splitlines()[0] if out else "")
                print("killed    %s  <- %s" % (name, first[:110]))
    for name, fname, n in stale:
        print("STALE     %s  (%s: text found %d times, must be exactly once)" % (name, fname, n))
    print("\n%d mutations: %d caught, %d survived, %d stale" % (len(todo), killed, len(survived), len(stale)))
    return 0 if not survived and not stale else 1


if __name__ == "__main__":
    sys.exit(main())
