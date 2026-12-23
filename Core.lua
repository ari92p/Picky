-- Picky / Core.lua : namespace, settings, helper functions, slash commands
local ADDON, LP = ...
_G.Picky = LP
local L = LP.L
-- Version comes from the TOC (## Version), so it can never go stale
do
    local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ok, v = pcall(function() return getMeta and getMeta(ADDON, "Version") end)
    LP.version = (ok and v and v ~= "") and v or "?"
end
LP.PICK_SPELL_ID = 1804

-- Calls into the game that the self tests have to replace. The tests replace the fields of THIS table and never assign to a game global:
-- an addon that writes a game function (even to restore it) taints it, and Blizzard's own code that reads it afterwards fails with
-- "execution tainted by 'Picky'" (seen in the nameplates). Production code calls the game through here where tests need a stand-in.
LP.Game = {
    -- The client hands out "secret" values (chat texts, numbers) in some situations; code that is tainted cannot read them
    -- ("attempt to index local 'msg' (a secret string value ...)"). Everything that reads event texts asks this first and skips a secret one.
    IsSecret = function(v) return issecretvalue and issecretvalue(v) and true or false end,
    LoadedAddons = function()   -- the names of the loaded addons (for /picky report); nil when the client cannot tell
        local num = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
        local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
        local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
        if not (num and info and loaded) then return nil end
        local list = {}
        for i = 1, num() do
            local name = info(i)
            if type(name) == "table" then name = name.name end
            if name and loaded(i) then list[#list + 1] = tostring(name) end
        end
        table.sort(list)
        return list
    end,
    Stealthed = function() return IsStealthed and IsStealthed() and true or false end,   -- (only for the diagnosis of blocked actions)
    InLockdown = function() return InCombatLockdown and InCombatLockdown() and true or false end,   -- protected frames are locked
    Fighting = function() return UnitAffectingCombat and UnitAffectingCombat("player") and true or false end,   -- simply "in a fight"
    TooltipOwner = function() local t = LP.Tip() return t and t.GetOwner and t:GetOwner() or nil end,
    HideTooltip = function() local t = LP.Tip() if t then t:Hide() end end,
    SecureVar = function(t, k)   -- (is it untainted?, who tainted it): the game's own check (issecurevariable)
        if not issecurevariable then return true end
        if t == nil then return issecurevariable(k) end
        return issecurevariable(t, k)
    end,
    InCombat = function() return (LP.Game.InLockdown() or LP.Game.Fighting()) and true or false end,   -- either one (they can differ for a moment)

    -- What is under the mouse (modern client: GetMouseFoci, older: GetMouseFocus). Picky never asks in combat (see CheckOverlayAtMouse).
    MouseFocus = function()
        if GetMouseFoci then
            local f = GetMouseFoci()
            return f and f[1]
        end
        return GetMouseFocus and GetMouseFocus()
    end,
    IsInGuild = function() return IsInGuild and IsInGuild() end,
    GetChannelList = function() if GetChannelList then return GetChannelList() end end,
    UnitLevel = function() return (UnitLevel and UnitLevel("player")) or 1 end,
    UnitName = function(unit) if UnitName then return UnitName(unit) end end,   -- name AND the second part of the full name
    AddChatLine = function(text) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(text) end end,
    GetMoney = function() return (GetMoney and GetMoney()) or 0 end,
    GetTargetTradeMoney = function() return GetTargetTradeMoney and GetTargetTradeMoney() or nil end,
    TradeSkillInfo = function(id)
        if C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID then
            local ok, info = pcall(C_TradeSkillUI.GetProfessionInfoBySkillLineID, id)
            if ok then return info end
        end
    end,
    -- Guide: faction, icons, zone names, map and pin. Everything is guarded: a client without a function simply returns nothing.
    -- Box button: the cooldown of Pick Lock (GCD) and the current cast, for the swipe
    PickCooldown = function()
        local name = LP.PickName()
        if C_Spell and C_Spell.GetSpellCooldown then
            local ok, info = pcall(C_Spell.GetSpellCooldown, name)
            if ok and type(info) == "table" then return info.startTime, info.duration end
        end
        if GetSpellCooldown then
            local ok, start, dur = pcall(GetSpellCooldown, name)
            if ok then return start, dur end
        end
    end,
    CastTimes = function()
        if not UnitCastingInfo then return end
        local ok, _, _, _, st, en = pcall(UnitCastingInfo, "player")
        if ok and type(st) == "number" and type(en) == "number" then return st / 1000, en / 1000 end
    end,
    Faction = function() return UnitFactionGroup and (UnitFactionGroup("player")) or nil end,
    IsLeader = function() if UnitIsGroupLeader then return UnitIsGroupLeader("player") and true or false end return true end,   -- unknown: as before
    ItemIcon = function(id)
        if C_Item and C_Item.GetItemIconByID then
            local ok, icon = pcall(C_Item.GetItemIconByID, id)
            if ok and icon then return icon end
        end
        if GetItemIcon then
            local ok, icon = pcall(GetItemIcon, id)
            if ok then return icon end
        end
    end,
    MapName = function(mapID)
        if C_Map and C_Map.GetMapInfo then
            local ok, info = pcall(C_Map.GetMapInfo, mapID)
            if ok and type(info) == "table" then return info.name end
        end
    end,
    OpenMap = function(mapID)   -- only calls Blizzard's function, never writes to it
        if InCombatLockdown and InCombatLockdown() then return false end
        if OpenWorldMap then return pcall(OpenWorldMap, mapID) end
        if WorldMapFrame and WorldMapFrame.SetMapID and ShowUIPanel then
            return pcall(function() ShowUIPanel(WorldMapFrame) WorldMapFrame:SetMapID(mapID) end)
        end
        return false
    end,
    SetWaypoint = function(mapID, x, y, title)   -- x, y in percent; TomTom if present, otherwise the game's own map pin
        if not (mapID and x and y) then return false end
        if TomTom and TomTom.AddWaypoint then
            return pcall(function() TomTom:AddWaypoint(mapID, x / 100, y / 100, { title = title, persistent = false, minimap = true, world = true }) end)
        end
        if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
            return pcall(function()
                if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(mapID) then error("no pin on this map") end
                C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100))
                if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
            end)
        end
        return false
    end,
}

-- No BINDING_HEADER_PICKY / BINDING_NAME_PICKY_* globals: the game's key binding settings read them, and a value that Picky wrote there
-- made that code run as tainted code (taint.log: "Execution tainted by Picky while reading global BINDING_NAME_PICKY_TOGGLE"). The keys
-- (Bindings.xml) still work; the key binding list shows their plain names PICKY_TOGGLE and PICKY_AD.

LP.defaults = {
    pick = { hint = true, openBoxes = false },   -- openBoxes: the box button also opens (loots) the picked boxes; off = it only picks
    finder = {
        enabled = false,
        autoInvite = false,
        onlyWhenFree = false,   -- off: several customers can be in the group; on: never more than one (the others wait)
        inviteUnknown = false,
        autoAccept = true,
        welcome = true,
        thanks = true,
        autoLeave = false,   -- off: Picky does not leave by itself (with it on, only when nobody but the customer is in the group)
        leaveDelay = 5,        -- seconds to wait after the last trade, then Picky leaves the group
        thanksDelay = 5,       -- seconds after a trade until the thank-you is sent (at least 5; a new trade of the customer starts the wait again)
        sound = true,
        cooldown = 180,
        maxAge = 120,
        welcomeText = L["default.welcome"],
        thanksText = L["default.thanks"],
        thanksNoTipText = L["default.thanksNoTip"],   -- the thank-you for a trade without a tip (empty = none)
        tooHighReply = true,
        tooHighText = L["default.toohigh"],
    },
    ad = {
        channelMatch = "handel,trade",
        text = L["default.ad"],
    },
    ui = {
        minimap = true, angle = 215,
        toast = true,        -- notification on requests / join / tip
        chatLine = false,    -- additionally a line in chat
        flash = true,        -- flash the taskbar
        scale = 100,         -- window size in percent
    },
    stats = { picked = 0, tips = 0, invited = 0, thanked = 0 },
    ignore = {},
    words = {},          -- own chat words and switched-off built-in words (Words.lua)
    orders = {},         -- all orders/requests, stored permanently (newest first); only you delete them
    debug = false,       -- TEST MODE: log runs, inviting/whispering/leaving/announcing are only simulated
    debugChat = false,   -- also write log lines to chat
    dev = false,         -- Developer tab (only visible via /picky dev)
    logLive = false,     -- keep the log in normal operation too (Developer tab)
    off = {},            -- test switches (Developer tab): parts of Picky that are switched off to find the cause of blocked actions (tooltip, area, count, box)
}

-- The default texts are made when the file loads; the language override of the Developer tab changes the language later: they follow it
LP.OnLanguage(function()
    local f, ad = LP.defaults.finder, LP.defaults.ad
    f.welcomeText, f.thanksText, f.thanksNoTipText, f.tooHighText = L["default.welcome"], L["default.thanks"], L["default.thanksNoTip"], L["default.toohigh"]
    ad.text = L["default.ad"]
end)

local function Merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            Merge(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

-- Reset (Settings page): the settings that the Settings window shows go back to the defaults, or the statistics to zero. Everything else
-- stays: duty on/off, the statistics, the orders, the own chat words, the ignore list, the saved skill, the positions of the window
-- and of the minimap button, and the values that no window shows.
local RESET_KEYS = {
    pick = { "hint", "openBoxes" },
    finder = { "autoInvite", "onlyWhenFree", "inviteUnknown", "autoAccept", "tooHighReply", "welcome", "thanks", "thanksDelay", "autoLeave", "leaveDelay",
        "sound", "readOff", "langOn", "welcomeText", "thanksText", "thanksNoTipText", "tooHighText" },
    ad = { "text", "channels", "channelMatch", "channelsSeeded" },
    ui = { "toast", "chatLine", "flash", "minimap", "scale", "alertSound", "toastPos" },
}
local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end
function LP.ResetSettings()
    for group, keys in pairs(RESET_KEYS) do
        local dst, def = LP.db[group], LP.defaults[group]
        if type(dst) ~= "table" then dst = {} LP.db[group] = dst end
        for _, k in ipairs(keys) do dst[k] = Copy(def[k]) end
    end
    if LP.RebuildWords then LP.RebuildWords() end   -- (the languages of the chat words are on again)
    if LP.OnSettingsReset then LP.OnSettingsReset() end
    if LP.UpdateMinimap then LP.UpdateMinimap() end
    if LP.RefreshAll then LP.RefreshAll() end
    LP.Print(L["The settings of this window are back to the defaults (duty, statistics, orders, chat words and the positions stay)."])
end
function LP.ResetStats()
    LP.db.stats = Copy(LP.defaults.stats)
    if LP.RefreshAll then LP.RefreshAll() end
    LP.Print(L["The statistics are back to zero."])
end

-- Picky's OWN tooltip. Everything Picky shows in a tooltip goes through it, never through the game's GameTooltip: a tooltip creates its text lines
-- (GameTooltipTextLeft3 ...) the first time it needs that many, and a line that Picky's code created belongs to Picky ("tainted"). The game reads
-- those lines for EVERY tooltip, so its code was then running as tainted code (/picky taint listed 14 of them: lines 3-9).
local ownTip
function LP.Tip()
    if not ownTip then ownTip = CreateFrame("GameTooltip", "PickyTooltip", UIParent, "GameTooltipTemplate") end
    return ownTip
end

-- Event-System ------------------------------------------------------------
local frame = CreateFrame("Frame")
LP.frame = frame
local handlers = {}
local function Register(event)
    if event:find("^UNIT_SPELLCAST_") and frame.RegisterUnitEvent then
        pcall(frame.RegisterUnitEvent, frame, event, "player")   -- only own spells, not those of every unit the client reports (raid, party, nameplates)
    else
        pcall(frame.RegisterEvent, frame, event)
    end
end
function LP.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        if not LP.sleeping then Register(event) end
    end
    table.insert(handlers[event], fn)
end

-- Combat sleep: while you fight, Picky does NOTHING. All its events are switched off (only the end of the fight stays), timers wait,
-- and the few things that run on every frame are idle. Nothing Picky does can then touch Blizzard's UI in combat (blocked or hidden action bars).
-- After the fight Picky wakes up, registers everything again and catches up once (box list, skill, group). Chat requests during a fight are not seen.
LP.sleeping = false
LP.deferred = {}   -- timers that came due in combat: they run after it
-- Events that are still handled in combat: logging in (not a fight action), the saving at logout, the diagnosis of blocked actions (passive: it only logs)
local KEEP = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_LOGOUT = true, PLAYER_REGEN_ENABLED = true,
    PLAYER_REGEN_DISABLED = true, ADDON_ACTION_BLOCKED = true, ADDON_ACTION_FORBIDDEN = true }
local STAY = { "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
    "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD" }   -- stay registered while asleep (a reload in combat still needs its login events)
local ALWAYS = { "PLAYER_REGEN_DISABLED" }   -- registered whether a handler exists or not
LP.replay = { "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED", "GROUP_ROSTER_UPDATE", "BAG_UPDATE_DELAYED" }   -- read again once after a fight
function LP.Dispatch(event, ...)   -- hands an event to Picky's handlers (without the combat gate of the event frame; the tests of single handlers use it)
    local list = handlers[event]
    if list then
        for i = 1, #list do list[i](event, ...) end
    end
end
-- The last 20 events that reached Picky (names and times only, no values): when the game reports a blocked action it shows what Picky was doing
local ringE, ringT, ringN = {}, {}, 0
local function NoteEvent(event)
    ringN = ringN % 20 + 1
    ringE[ringN], ringT[ringN] = event, GetTime()
end
function LP.RecentEvents()
    local now, out = GetTime(), {}
    for i = 1, 20 do
        local at = (ringN + i - 1) % 20 + 1   -- oldest first
        if ringE[at] then out[#out + 1] = ("%s -%.2fs"):format(ringE[at], now - ringT[at]) end
    end
    return out
end
function LP.ResetRecentEvents() ringE, ringT, ringN = {}, {}, 0 end   -- (the self tests fire many events: they must not stay in the list)
-- Picky sleeps only in a fight (not in stealth: it does not touch Blizzard's UI any more, /picky taint shows that). Window and toast go away for it.
function LP.Sleep()
    if not LP.sleeping then
        LP.sleeping = true
        frame:UnregisterAllEvents()
        for _, e in ipairs(STAY) do pcall(frame.RegisterEvent, frame, e) end
    end
    if LP.FightHide then pcall(LP.FightHide) end   -- the window and the toast go away for the fight (nothing to click)
end
function LP.Wake()
    if LP.sleeping then
        LP.sleeping = false
        for event in pairs(handlers) do
            if event ~= "PLAYER_REGEN_DISABLED" then Register(event) end
        end
        for _, e in ipairs(ALWAYS) do pcall(frame.RegisterEvent, frame, e) end
        -- what may have changed during the fight: read it again once
        for _, event in ipairs(LP.replay) do pcall(LP.Dispatch, event) end
        if LP.FightShow then pcall(LP.FightShow) end   -- the window that was open comes back
        if LP.ReportBlock then pcall(LP.ReportBlock) end   -- a blocked action during the fight: say what Picky had been doing
    end
    local todo = LP.deferred
    LP.deferred = {}
    for _, fn in ipairs(todo) do pcall(fn) end
end
-- true (and a hint to the player) when something that the player asked for must wait for the end of the fight
function LP.SleepsNow(quiet)
    if not LP.Game.InCombat() then return false end
    if not quiet then LP.Print(L["Picky sleeps while you fight. Try again after the fight."]) end
    return true
end
frame:SetScript("OnEvent", function(_, event, ...)
    NoteEvent(event)
    if event == "PLAYER_REGEN_DISABLED" then LP.Sleep() return end
    if event == "PLAYER_REGEN_ENABLED" then LP.Wake() end
    local fighting = LP.Game.InCombat()
    -- a login or reload in the middle of a fight, or an event that arrives before the start of the fight was announced: asleep from now on
    if fighting and not LP.sleeping and event ~= "PLAYER_REGEN_ENABLED" then LP.Sleep() end
    if fighting and not KEEP[event] then return end   -- an event that was already on its way: ignored
    LP.Dispatch(event, ...)
end)
for _, e in ipairs(ALWAYS) do pcall(frame.RegisterEvent, frame, e) end

-- Helper functions -----------------------------------------------------------
function LP.Print(msg)
    if LP.selfTesting then return end   -- the self tests must not fill the chat ("Tip from ...", "New request from ..."); their result is printed after the run
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffPicky|r: " .. tostring(msg))
end

-- A timer came due: in combat it waits until the fight is over (combat sleep), otherwise it runs
-- fromTest: the timer was started while the self tests ran. When it comes due after the run, it does nothing: the state of the test is
-- gone (the dry run is over), and a thank-you or a leave of a test would otherwise be sent for real.
function LP.TimerDue(fn, fromTest)
    if fromTest and not LP.selfTesting then return end
    if LP.Game.InCombat() then
        if #LP.deferred < 200 then LP.deferred[#LP.deferred + 1] = fn end
        return
    end
    fn()
end
function LP.After(sec, fn)
    local fromTest = LP.selfTesting and true or false
    C_Timer.After(sec, function() LP.TimerDue(fn, fromTest) end)
end

-- Debug mode ----------------------------------------------------------------------
-- LP.Debug(area, format, ...) only writes when debug mode is on (otherwise costs almost nothing).
-- Areas: chat, invite, group, trade, pick, skill, ui, test, sim
LP.debugLog = {}
local DEBUG_MAX = 3000   -- a full self test writes several hundred lines
-- Two separate logs:
--  * LP.debugLog: for the USER (Test tab log): what Picky does and why. Written while test mode (or "live log") is on.
--  * LP.devLog: for the DEVELOPER (Developer tab only): internals like skill/gear scans, hover checks, roster polling.
--    Written only while the Developer tab is on (/picky dev), and never shown in the Test tab.
LP.devLog = {}
local DEV_CATS = { skill = true, ui = true, blocked = true }
-- The black box: the last BOX_MAX lines are ALWAYS kept (also with test mode and the live log off), so that "/picky report" has something to show
-- when a player reports a problem afterwards. Plain text without colour codes. Developer-only categories stay out, except the chat near misses
-- and the blocked actions. Not written while the self tests run. The tail is saved on /reload and logout (PickyDB.savedBlackbox).
LP.blackbox = {}
local BOX_MAX = 400
local BOX_DEV_CATS = { chat = true, blocked = true }
-- Names the player met (chat senders): "/picky report" replaces them with P1, P2 ... (short names, bounded)
LP.reportNames = {}
local reportNameCount = 0
function LP.NoteName(name)
    if type(name) ~= "string" or name == "" or LP.reportNames[name] then return end
    if reportNameCount >= 500 then LP.reportNames, reportNameCount = {}, 0 end
    LP.reportNames[name] = true
    reportNameCount = reportNameCount + 1
end
-- The black box of the session before (saved on reload or logout) starts the new one, with a marker line between the two
function LP.SeedBlackbox(db)
    if type(db.savedBlackbox) ~= "table" or #db.savedBlackbox == 0 then return end
    for _, l in ipairs(db.savedBlackbox) do LP.blackbox[#LP.blackbox + 1] = tostring(l) end
    LP.blackbox[#LP.blackbox + 1] = "-------- reload or new login --------"
end
local function Log(dev, cat, fmt, ...)
    local keep = not LP.selfTesting and cat ~= "test" and (not dev or BOX_DEV_CATS[cat])
    local wanted
    if dev then wanted = LP.db and LP.db.dev else wanted = LP.db and (LP.db.debug or LP.db.logLive) end
    if not wanted and not keep then return end
    local n = select("#", ...)
    local args = { ... }
    for i = 1, n do
        if type(args[i]) ~= "number" then args[i] = tostring(args[i]) end   -- show nil/tables/booleans safely
    end
    local ok, msg = pcall(string.format, tostring(fmt), unpack(args, 1, n))
    if not ok then msg = tostring(fmt) .. " (format error)" end
    -- do not repeat the same line within a second (otherwise the log fills up with repeats)
    local key = (dev and "d|" or "u|") .. cat .. "|" .. msg
    local nowT = GetTime()
    if key == LP.lastDebugKey and nowT - (LP.lastDebugT or 0) < 1 then return end
    LP.lastDebugKey, LP.lastDebugT = key, nowT
    if keep then
        local box = LP.blackbox
        box[#box + 1] = ("%s [%s] %s"):format(date("%H:%M:%S"), cat, (msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
        if #box > BOX_MAX then table.remove(box, 1) end
    end
    if not wanted then return end
    local line = ("%s |cff9aa0ad[%s]|r %s"):format(date("%H:%M:%S"), cat, msg)
    local log = dev and LP.devLog or LP.debugLog
    log[#log + 1] = line
    if #log > DEBUG_MAX then table.remove(log, 1) end
    if dev then
        if LP.OnDevLine then LP.OnDevLine(line) end
    else
        if LP.db.debugChat and not LP.selfTesting then LP.Game.AddChatLine("|cff00ccffPicky|r " .. line) end   -- not during the self tests: hundreds of lines
        if LP.OnDebugLine and not LP.selfTesting then LP.OnDebugLine(line) end   -- the self tests do not write into the Test tab log window
    end
end
function LP.DevDebug(cat, fmt, ...) Log(true, cat, fmt, ...) end
function LP.Debug(cat, fmt, ...) Log(DEV_CATS[cat] and true or false, cat, fmt, ...) end

-- Dry run: inviting/whispering/leaving/announcing are only logged.
-- LP.forceDry is set by the simulations so they never trigger real actions.
-- Test mode on/off: log + everything is only simulated (inviting, whispering, leaving, announcing)
function LP.SetTestMode(on)
    on = on and true or false
    LP.db.debug = on
    if not on and LP.SimClear then LP.SimClear() end   -- simulated players must not linger in real operation
    if not on and LP.partnerSim then
        -- a simulated customer must not linger in real operation (it would silence inviting/whispering/announcing)
        LP.partner, LP.partnerSim, LP.pickedForPartner, LP.leaveAt = nil, nil, false, nil
        LP.leaveToken = (LP.leaveToken or 0) + 1
    end
    LP.Print(L["Test mode: "] .. (on and ("|cff4de88a" .. L["ON"] .. "|r") or ("|cffff5959" .. L["OFF"] .. "|r")))
    if on then
        LP.Print(L["Test mode is on: a log is kept and invites, whispers and announcements are only simulated. The Test tab has the tools."])
        LP.Debug("ui", "test mode switched on")
    end
    if LP.RefreshDebugTab then LP.RefreshDebugTab() end
    if LP.RefreshAll then LP.RefreshAll() end
end

function LP.IsDry()
    return LP.forceDry or LP.partnerSim or (LP.db and LP.db.debug) or false
end

function LP.Short(name)
    return name and (name:match("^[^%-]+") or name) or name
end

-- Same player? In this client names have two parts ("Arkanos Spellix"): chat reports the full name,
-- UnitName() and trade only "Arkanos". The first part (without realm suffix, lowercase) must match;
-- if BOTH names have a second part, it must match too ("Arkanos Spellix" is not "Arkanos Voidwalker").
local function NameParts(n)
    if not n then return "", "" end
    n = tostring(n):lower():gsub("%-.*$", "")
    local first, rest = n:match("^%s*(%S+)%s*(.-)%s*$")
    return first or "", rest or ""
end
function LP.SameName(a, b)
    if a == nil or b == nil then return false end
    local fa, ra = NameParts(a)
    local fb, rb = NameParts(b)
    if fa == "" or fa ~= fb then return false end
    if ra ~= "" and rb ~= "" then return ra == rb end
    return true
end

-- Is the player on your ignore list? (same name comparison as everywhere)
function LP.IsIgnored(name)
    if not name or not LP.db then return false end
    for k in pairs(LP.db.ignore) do
        if LP.SameName(k, name) then return true end
    end
    return false
end

function LP.Money(c)
    c = c or 0
    local g, s, k = math.floor(c / 10000), math.floor((c % 10000) / 100), c % 100
    local t = {}
    if g > 0 then t[#t + 1] = g .. "g" end
    if s > 0 then t[#t + 1] = s .. "s" end
    if k > 0 then t[#t + 1] = k .. "k" end
    if #t == 0 then t[1] = "0g" end   -- nothing at all: "0g" (gold is the unit players think in)
    return table.concat(t, " ")
end

function LP.SpellName(id)
    if C_Spell and C_Spell.GetSpellInfo then
        local i = C_Spell.GetSpellInfo(id)
        return i and i.name
    end
    return (GetSpellInfo(id))
end
function LP.PickName() return LP.SpellName(LP.PICK_SPELL_ID) or "Pick Lock" end

-- Clickable spell link as it looks in chat: [Pick Lock] or [Schloss knacken]
function LP.PickLink()
    local id = LP.PICK_SPELL_ID
    local link = (C_Spell and C_Spell.GetSpellLink and C_Spell.GetSpellLink(id)) or (GetSpellLink and GetSpellLink(id))
    return link or ("[" .. LP.PickName() .. "]")
end

-- Finish the announcement text: {skill} = skill, {pick} = spell link, {zone} = the zone you are in right now (a city, but also a zone),
-- ({city} and {area} were older names: saved texts are changed to {zone} at load, see LP.MigrateZoneName; typed by hand they still work),
-- a plain [Spell name] without a link also becomes a link.
function LP.ExpandAd(text)
    local link = LP.PickLink()
    text = text:gsub("{skill}", function() return tostring(LP.Skill()) end)
    text = text:gsub("{pick}", function() return link end)
    local function Zone() return (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "" end
    text = text:gsub("{zone}", Zone):gsub("{area}", Zone):gsub("{city}", Zone)
    if not text:find("|Hspell", 1, true) then
        local plain = "[" .. LP.PickName() .. "]"
        local a, b = text:find(plain, 1, true)
        if a then text = text:sub(1, a - 1) .. link .. text:sub(b + 1) end
    end
    return text
end

-- Empty requests list on a character that is not a rogue: a little saying (picked once per session)
LP.NONROGUE_QUOTES = 6
function LP.NonRogueQuote()
    if not LP.quoteIndex then LP.quoteIndex = math.random(1, LP.NONROGUE_QUOTES) end
    local className = UnitClass and UnitClass("player") or "?"
    return (L["nonrogue." .. LP.quoteIndex]:format(className or "?"))
end

function LP.IsRogue()
    local _, class = UnitClass("player")
    return class == "ROGUE"
end

-- Group wrappers (old/new API)
function LP.InGroup()
    if IsInGroup then return IsInGroup() end
    return GetNumPartyMembers() > 0
end
function LP.GroupCount()
    if GetNumGroupMembers then return GetNumGroupMembers() end
    return GetNumPartyMembers() + 1
end
function LP.Invite(name)
    if LP.IsDry() then LP.Debug("invite", "[dry run] would invite %s", name) return end
    if C_PartyInfo and C_PartyInfo.InviteUnit then C_PartyInfo.InviteUnit(name) else InviteUnit(name) end
end
function LP.Leave()
    if LP.IsDry() then LP.Debug("group", "[dry run] would leave the group") return end
    if C_PartyInfo and C_PartyInfo.LeaveParty then C_PartyInfo.LeaveParty() else LeaveParty() end
end
function LP.InGroupWith(name)
    if IsInRaid and IsInRaid() then   -- raid group: raid1..raidN instead of party1..4
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
            local n = UnitName("raid" .. i)
            if n and LP.SameName(n, name) then return true end
        end
        return false
    end
    for i = 1, 4 do
        local n = UnitName("party" .. i)
        if n and LP.SameName(n, name) then return true end
    end
    return false
end
-- Players on WoW Forever have a full name in two parts ("Name-Second"): the game answers UnitName with the first part and the second part
-- separately. Inviting and whispering need the WHOLE name, with the short form the game says the player is not online.
local function FullOf(unit)
    local n, second = LP.Game.UnitName(unit)
    if not n then return nil end
    if second and second ~= "" then return n .. "-" .. second end
    return n
end
-- The full names of everyone in the group except you
function LP.GroupMembers()
    local list = {}
    if not LP.InGroup() then return list end
    if IsInRaid and IsInRaid() then
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
            local n = FullOf("raid" .. i)
            if n and not (UnitIsUnit and UnitIsUnit("raid" .. i, "player")) then list[#list + 1] = n end
        end
    else
        for i = 1, 4 do
            local n = FullOf("party" .. i)
            if n then list[#list + 1] = n end
        end
    end
    return list
end
-- The whole name of a player known by his short name: the sender of his order, a member of the group, the partner of the last trade
-- (the trade window gives the second part too). Without any of them the name as it is.
function LP.FullName(name)
    if not name then return name end
    local req = LP.FindRequest and LP.FindRequest(name)
    if req and req.sender and req.sender:find("-", 1, true) then return req.sender end
    for _, n in ipairs(LP.GroupMembers()) do
        if LP.SameName(n, name) then return n end
    end
    if LP.tradeFull and LP.SameName(LP.tradeFull, name) then return LP.tradeFull end
    return (req and req.sender) or name
end
function LP.Whisper(name, text)
    if LP.IsDry() then LP.Debug("invite", "[dry run] would whisper %s: %s", name, text) return end
    -- newer clients only have SendChatMessage under C_ChatInfo; errors are logged instead of swallowed
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    local ok, err = pcall(send, text, "WHISPER", nil, name)
    LP.Debug("invite", "whisper to %s: %s", name, ok and "sent" or ("FAILED: " .. tostring(err)))
    if not ok then LP.Print("|cffff5959" .. L["Whisper to %s failed: %s"]:format(tostring(name), tostring(err)) .. "|r") end
end
function LP.SendChannel(text, id)
    if LP.IsDry() then LP.Debug("chat", "[dry run] would post to channel %s: %s", id, text) return true end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    local before = LP.blockCount or 0
    local ok, err = pcall(send, text, "CHANNEL", nil, id)
    if not ok then LP.Debug("chat", "channel post failed: %s", err) end
    -- a blocked protected call does not raise an error: it only fires ADDON_ACTION_BLOCKED (counted in Finder.lua)
    if (LP.blockCount or 0) ~= before then
        LP.Debug("chat", "channel post to %s was BLOCKED by the game (needs a click)", id)
        return false, "blocked"
    end
    return ok
end

-- Guild chat: only available when the character is in a guild
function LP.InGuild()
    return LP.Game.IsInGuild() and true or false
end
function LP.SendGuild(text)
    if LP.IsDry() then LP.Debug("chat", "[dry run] would post to guild chat: %s", text) return true end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    local before = LP.blockCount or 0
    local ok, err = pcall(send, text, "GUILD")
    if not ok then LP.Debug("chat", "guild post failed: %s", err) end
    if (LP.blockCount or 0) ~= before then
        LP.Debug("chat", "guild post was BLOCKED by the game (needs a click)")
        return false, "blocked"
    end
    return ok
end

-- Yell: advertising to everyone nearby (only by own choice)
function LP.SendYell(text)
    if LP.IsDry() then LP.Debug("chat", "[dry run] would yell: %s", text) return true end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    local before = LP.blockCount or 0
    local ok, err = pcall(send, text, "YELL")
    if not ok then LP.Debug("chat", "yell failed: %s", err) end
    if (LP.blockCount or 0) ~= before then
        LP.Debug("chat", "yell was BLOCKED by the game (needs a click)")
        return false, "blocked"
    end
    return ok
end

-- Skill --------------------------------------------------------------------
-- WoW Forever has no skill list (GetNumSkillLines/GetSkillLineInfo are missing). Sources in order:
--  1. skill list (if the client has one)
--  2. C_TradeSkillUI (skill line 633 = Lockpicking)
--  3. last known value: from the skill message in chat
--  4. estimate level x 5 (last resort, marked "estimated" in the display)
-- The bonus from equipment ("Equip: Lockpicking +4" / "Anlegen: Schlossknacken +4") comes from the tooltips
-- of the equipped items (English and German).
local SKILL_NAMES = { "lockpick", "schlossknack", "schlösser", "schloss", "crochetage" }
local LOCKPICKING_SKILL_LINE = 633

local function IsLockWord(l)
    return l:find("lockpick", 1, true) or l:find("schloss", 1, true) or l:find("schlö", 1, true)
end

-- Reads the lockpicking line from the client's skill list. Two API generations:
--  * C_SkillInfo.GetNumSkillLines / GetSkillLineInfo(index) -> table (newer clients, WoW Forever)
--  * GetNumSkillLines / GetSkillLineInfo(index) -> multiple values (classic clients)
-- Returns rank, max, bonus, sourceText or nil. Field names are tried in several spellings on purpose.
local function IsLockSkillName(name)
    if type(name) ~= "string" then return false end
    local l = name:lower()
    for _, w in ipairs(SKILL_NAMES) do
        if l:find(w, 1, true) then return true end
    end
    return false
end

function LP.ReadSkillList()
    local CS = C_SkillInfo
    if CS and CS.GetNumSkillLines and CS.GetSkillLineInfo then
        if CS.ExpandSkillHeader then
            local okn, n = pcall(CS.GetNumSkillLines)
            if okn and type(n) == "number" then
                for i = n, 1, -1 do
                    local okl, t = pcall(CS.GetSkillLineInfo, i)
                    if okl and type(t) == "table" and t.isHeader and t.isCollapsed then pcall(CS.ExpandSkillHeader, i) end
                end
            end
        end
        local okn, n = pcall(CS.GetNumSkillLines)
        if okn and type(n) == "number" then
            for i = 1, n do
                local okl, t = pcall(CS.GetSkillLineInfo, i)
                if okl and type(t) == "table" and not t.isHeader then
                    local id = t.skillLineID or t.skillID or t.skillLine
                    if id == LOCKPICKING_SKILL_LINE or IsLockSkillName(t.skillName or t.name) then
                        local r = t.skillRank or t.rank or t.skillLevel or 0
                        local m = t.maxRank or t.skillMaxRank or t.maxSkillLevel or 300
                        local mod = (t.skillModifier or t.modifier or t.skillBonus or 0) + (t.numTempPoints or t.tempPoints or 0)
                        if r > 0 then return r, m, mod, L["Skill list"] end
                    end
                end
            end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        if ExpandSkillHeader then pcall(ExpandSkillHeader, 0) end
        for i = 1, GetNumSkillLines() do
            local name, header, _, r, temp, mod, m = GetSkillLineInfo(i)
            if name and not header and IsLockSkillName(name) and (r or 0) > 0 then
                return r, m, (mod or 0) + (temp or 0), L["Skill list"]
            end
        end
    end
    return nil
end

-- Bonus from ONE tooltip line: "Equip: Lockpicking +4." / "Anlegen: Schlossknacken +4." -> 4, otherwise 0
function LP.ParseBonus(text)
    if type(text) ~= "string" then return 0 end
    local l = text:lower()
    if IsLockWord(l) then
        local n = l:match("%+%s*(%d+)")
        if n then return tonumber(n) end
    end
    return 0
end

-- Fallback for clients without C_TooltipInfo (or when it returns nothing): read the equipped item through a hidden tooltip
local scanTip
local function ScanSlotLines(slot)
    if not (CreateFrame and UIParent) then return {} end
    if not scanTip then
        scanTip = CreateFrame("GameTooltip", "PickyGearScanTip", UIParent, "GameTooltipTemplate")
    end
    scanTip:SetOwner(UIParent, "ANCHOR_NONE")
    scanTip:ClearLines()
    local ok = pcall(scanTip.SetInventoryItem, scanTip, "player", slot)
    local lines = {}
    if ok then
        for i = 1, scanTip:NumLines() do
            local fs = _G["PickyGearScanTipTextLeft" .. i]
            local t = fs and fs:GetText()
            if t then lines[#lines + 1] = t end
        end
    end
    return lines
end

-- Returns the total bonus and a list of log lines (the caller logs them only when something changed)
function LP.GearBonus()
    local total, notes = 0, {}
    local function Add(slot, text)
        local b = LP.ParseBonus(text)
        if b > 0 then
            total = total + b
            notes[#notes + 1] = ("gear bonus +%d from slot %d: %s"):format(b, slot, tostring(text))
        end
    end
    if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
        for slot = 1, 19 do
            local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slot)
            if ok and type(data) == "table" and data.lines then
                for _, line in ipairs(data.lines) do Add(slot, line.leftText) end
            end
        end
    end
    if total == 0 then
        for slot = 1, 19 do
            for _, text in ipairs(ScanSlotLines(slot)) do Add(slot, text) end
        end
    end
    return total, notes
end

-- Is Pick Lock in the spellbook? true / false, or nil when the client offers no way to ask
function LP.PickLockKnown()
    local id = LP.PICK_SPELL_ID
    if IsPlayerSpell then return IsPlayerSpell(id) and true or false end
    if IsSpellKnown then return IsSpellKnown(id) and true or false end
    return nil
end

function LP.RefreshSkill()
    local base, max, apiBonus, source, estimated
    base, max, apiBonus, source = LP.ReadSkillList()
    if not base then
        local info = LP.Game.TradeSkillInfo(LOCKPICKING_SKILL_LINE)
        if type(info) == "table" and (info.skillLevel or 0) > 0 then
            base, max, apiBonus, source = info.skillLevel, info.maxSkillLevel, info.skillModifier or 0, "C_TradeSkillUI"
        end
    end
    -- The stored value belongs to the account, not to this character: it is only used when Pick Lock is not known to be missing
    if not base and LP.db and (LP.db.skillBase or 0) > 0 and LP.PickLockKnown() ~= false then
        base, max, source = LP.db.skillBase, 300, L["stored"]
    end
    local notLearned
    if not base and LP.IsRogue() then
        if LP.PickLockKnown() == false then
            -- Pick Lock is not in the spellbook yet (a new rogue): there is no skill at all, so it is 0, not a guess from the level
            base, max, notLearned, source = 0, 300, true, L["not learned"]
        else
            base, max, estimated, source = math.min(300, LP.Game.UnitLevel() * 5), 300, true, L["estimated"]
        end
    end
    base = base or 0
    local gear, notes = LP.GearBonus()
    local bonus = math.max(apiBonus or 0, gear)
    LP.skillBase, LP.skillBonus, LP.skillMax = base, bonus, max or 0
    LP.skill = base + bonus
    LP.skillEstimated, LP.skillSource, LP.skillNotLearned = estimated, source, notLearned
    -- This runs often (window opened, equipment/skill events): log only when the result changed
    local summary = ("skill %d = base %d + bonus %d (source: %s%s)"):format(LP.skill, base, bonus, tostring(source), estimated and ", ESTIMATED" or (notLearned and ", NOT LEARNED" or ""))
    local key = summary .. "|" .. table.concat(notes, ";")
    if key ~= LP.lastSkillLog then
        LP.lastSkillLog = key
        for _, n in ipairs(notes) do LP.Debug("skill", "%s", n) end
        LP.Debug("skill", "%s", summary)
    end
    return LP.skill
end
function LP.Skill() return LP.skill or LP.RefreshSkill() end

-- Start ----------------------------------------------------------------------
-- Saved default texts follow the game language: if the text still matches one of the bundled
-- default texts (any language), it is replaced by the one for the current language.
-- Custom-written texts are left untouched.
local function FollowLocale(tbl, key, id)
    local v = tbl[key]
    for _, text in ipairs(LP.AllVersions(id)) do
        if v == text then tbl[key] = L[id] return end
    end
end
LP.FollowLocale = FollowLocale

-- The default greeting was shortened (1.4.2): a saved text that is still exactly the old default becomes the new default.
-- (A text the player changed stays.)
local OLD_WELCOME = {
    "Hello! I'm ready. Please open a trade and put the box in the bottom slot (\"Will not be traded\"). Tips are welcome :)",
    "Hallo! Ich bin bereit. Bitte öffne den Handel und lege die Kiste in den untersten Slot (\"Wird nicht getauscht\"). Trinkgeld ist willkommen :)",
}
function LP.MigrateWelcomeText(db)
    local f = db and db.finder
    if type(f) ~= "table" then return end
    for _, old in ipairs(OLD_WELCOME) do
        if f.welcomeText == old then f.welcomeText = LP.defaults.finder.welcomeText end
    end
end

-- The default text for a trade without a tip changed several times: whoever saved one of those earlier defaults gets the new one.
local OLD_NOTIP = {
    "Thanks for trading! Enjoy the contents :)", "Danke fürs Handeln! Viel Spaß mit dem Inhalt :)",
    "Anytime! Enjoy the contents :)", "Gerne jederzeit! Viel Spaß mit dem Inhalt :)",
    "Enjoy the contents! Have a nice day :)", "Viel Spaß mit dem Inhalt! Schönen Tag noch :)",   -- the default of 1.5.0/1.5.1: it sounded like a goodbye
}
function LP.MigrateNoTipText(db)
    local f = db and db.finder
    if type(f) ~= "table" then return end
    for _, old in ipairs(OLD_NOTIP) do
        if f.thanksNoTipText == old then f.thanksNoTipText = LP.defaults.finder.thanksNoTipText end
    end
end

-- The placeholder {city} was renamed {area} (1.4.0) and then {zone}. Saved texts with either old name are changed once (db.zoneMigrated).
function LP.MigrateZoneName(db)
    if db.zoneMigrated then return end
    db.zoneMigrated = true
    for _, t in ipairs({ db.ad, db.finder }) do
        if type(t) == "table" then
            for k, v in pairs(t) do
                if type(v) == "string" and (v:find("{city}", 1, true) or v:find("{area}", 1, true)) then t[k] = v:gsub("{city}", "{zone}"):gsub("{area}", "{zone}") end
            end
        end
    end
end

-- Version 1.0.17 stored statistics, orders and the stored skill per character (PickyDB.chars). That was taken back: everything lives
-- directly in PickyDB again, for the whole account. What the characters collected is merged back here (the characters in a fixed
-- order, orders newest first); PickyDB.chars is removed afterwards, so this runs only once.
function LP.MergeChars()
    local db = PickyDB
    if not db then return end
    local chars = db.chars
    if type(chars) == "table" then
        if type(db.stats) ~= "table" then db.stats = {} end
        if type(db.orders) ~= "table" then db.orders = {} end
        local keys = {}
        for k in pairs(chars) do keys[#keys + 1] = k end
        table.sort(keys, function(x, y) return tostring(x) < tostring(y) end)
        for _, k in ipairs(keys) do
            local c = chars[k]
            if type(c) == "table" then
                if type(c.stats) == "table" then
                    for _, name in ipairs({ "picked", "tips", "invited", "thanked" }) do
                        db.stats[name] = (tonumber(db.stats[name]) or 0) + (tonumber(c.stats[name]) or 0)
                    end
                end
                if type(c.orders) == "table" then
                    for _, o in ipairs(c.orders) do
                        if type(o) == "table" then db.orders[#db.orders + 1] = o end
                    end
                end
                if (tonumber(c.skillBase) or 0) > (tonumber(db.skillBase) or 0) then db.skillBase = c.skillBase end
            end
        end
        -- newest first again (stable: orders with the same time keep their order)
        local list = {}
        for i, o in ipairs(db.orders) do list[i] = { o = o, i = i } end
        table.sort(list, function(x, y)
            local sx, sy = tonumber(x.o.stamp) or 0, tonumber(y.o.stamp) or 0
            if sx ~= sy then return sx > sy end
            return x.i < y.i
        end)
        local sorted = {}
        for i, e in ipairs(list) do sorted[i] = e.o end
        db.orders = sorted
        db.chars = nil
    end
    db.legacyClaimed, db.legacyDeclined = nil, nil
end

LP.On("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    PickyDB = PickyDB or {}
    local freshInstall = next(PickyDB) == nil   -- nothing saved yet: a new installation
    Merge(PickyDB, LP.defaults)
    LP.db = PickyDB
    LP.SetLanguage(PickyDB.lang)   -- Developer-tab language override (nil = automatic); rebuilds the texts made at load time
    -- old default text (without spell link) -> current default text
    if LP.db.ad.text == "Schurke knackt Schlösser/Kisten (Skill {skill})! Schreib mir die Kiste ins Flüstern - Trinkgeld willkommen :)" then
        LP.db.ad.text = LP.defaults.ad.text
    end
    LP.InitNews(LP.db, freshInstall)
    LP.MigrateWelcomeText(LP.db)
    LP.MigrateNoTipText(LP.db)
    FollowLocale(LP.db.finder, "welcomeText", "default.welcome")
    FollowLocale(LP.db.finder, "thanksText", "default.thanks")
    FollowLocale(LP.db.finder, "thanksNoTipText", "default.thanksNoTip")
    FollowLocale(LP.db.finder, "tooHighText", "default.toohigh")
    FollowLocale(LP.db.ad, "text", "default.ad")
    LP.MigrateZoneName(LP.db)
    -- Test mode replaces "debug mode + dry run": if debug mode was on WITHOUT dry run, it is turned off
    -- (test mode always simulates); the old setting is removed
    if PickyDB.dryRun ~= nil then
        if PickyDB.dryRun == false then PickyDB.debug = false end
        PickyDB.dryRun = nil
    end
    -- the mini display no longer exists: remove old settings for it
    PickyDB.ui.tracker, PickyDB.ui.trackerCollapsed, PickyDB.ui.trackerPos = nil, nil, nil
    PickyDB.feedMigrated = nil
    PickyDB.ui.feed, PickyDB.ui.feedExpand, PickyDB.ui.feedPos = nil, nil, nil   -- the history field on screen no longer exists
    -- remove leftovers from earlier versions
    PickyDB.ui.lastDisplay = nil
    if PickyDB.pick then PickyDB.pick.outline, PickyDB.pick.cursor, PickyDB.pick.cursorIcon = nil, nil, nil end
    PickyDB.finder.declineText, PickyDB.finder.declineTooHigh = nil, nil
    -- wait before leaving: old default 2 s -> 15 s (several boxes in a row); once
    if not PickyDB.leaveDelayMigrated then
        PickyDB.leaveDelayMigrated = true
        if PickyDB.finder.leaveDelay == 2 then PickyDB.finder.leaveDelay = 15 end
    end
    -- 15 s was too long (the customer did not know whether more was coming): new default 10 s, once
    if not PickyDB.leaveDelay10 then
        PickyDB.leaveDelay10 = true
        if PickyDB.finder.leaveDelay == 15 then PickyDB.finder.leaveDelay = 10 end
    end
    -- 10 s was still too long: new default 5 s, once (only for whoever still has the old default)
    if not PickyDB.leaveDelay5 then
        PickyDB.leaveDelay5 = true
        if PickyDB.finder.leaveDelay == 10 then PickyDB.finder.leaveDelay = 5 end
    end
    LP.db = PickyDB
    LP.SeedBlackbox(PickyDB)
    LP.MergeChars()   -- 1.0.17 stored data per character: merge it back
    if LP.LoadOrders then LP.LoadOrders() end   -- load the saved orders (Finder.lua)
    if LP.RebuildWords then LP.RebuildWords() end   -- own chat words (Words.lua; the language hook above has done it already, this does not depend on that)
end)
LP.On("PLAYER_LOGIN", function()
    LP.RefreshSkill()
    if LP.db.debug then
        LP.Print("|cffff9d00" .. L["Test mode is ON: invites, whispers and announcements are only simulated. Turn it off in the Test tab."] .. "|r")
    end
    local easy = (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("EasyLockpick")) or (IsAddOnLoaded and IsAddOnLoaded("EasyLockpick"))
    if easy then
        LP.Print("|cffff9d00" .. L["EasyLockpick is also active: two lockpicking addons on the same slots can disturb each other. Disable one of them."] .. "|r")
    end
    if not LP.IsRogue() then
        LP.Print(L["You are not a rogue - most features are inactive."])
    else
        LP.Print(L["v%s loaded. /picky opens the window. Right-click a locked box to pick it."]:format(LP.version))
    end
    if LP.OnLogin then LP.OnLogin() end
end)
LP.On("SPELLS_CHANGED", function()   -- learning Pick Lock changes the skill from "not learned" to a real value
    LP.RefreshSkill()
    if LP.RefreshUI then LP.RefreshUI() end
end)
LP.On("SKILL_LINES_CHANGED", function()
    LP.RefreshSkill()
    if LP.RefreshUI then LP.RefreshUI() end
end)
-- Skill message in chat ("Your skill in Lockpicking has increased to 151" / German) -> remember value
LP.On("CHAT_MSG_SKILL", function(_, msg)
    if type(msg) == "string" and not LP.Game.IsSecret(msg) and LP.db and IsLockWord(msg:lower()) then
        local n = tonumber(msg:match("(%d+)%D*$"))
        if n and n > 0 and n <= 300 then LP.db.skillBase = n end
    end
    LP.RefreshSkill()
    if LP.RefreshUI then LP.RefreshUI() end
end)
-- Equipment changed -> re-read bonus (wait briefly until the tooltips are current)
LP.On("PLAYER_EQUIPMENT_CHANGED", function()
    LP.After(0.3, function()
        LP.RefreshSkill()
        if LP.RefreshUI then LP.RefreshUI() end
    end)
end)

-- Also save the log + history on /reload or logout (without color codes) so they are readable afterwards
LP.On("PLAYER_LOGOUT", function()
    if not LP.db then return end
    local function Clean(s) return (tostring(s):gsub("|cn[^:|]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local log = {}
    for i, line in ipairs(LP.debugLog) do log[i] = Clean(line) end
    LP.db.savedLog = log
    local dev = {}   -- the Developer log too, so it can be read from the saved file after a /reload
    for i, line in ipairs(LP.devLog or {}) do dev[i] = Clean(line) end
    LP.db.savedDevLog = dev
    -- do not save simulated orders
    local orders = LP.db.orders
    if type(orders) == "table" then
        for i = #orders, 1, -1 do if orders[i].sim then table.remove(orders, i) end end
    end
    local feed = {}
    for i, e in ipairs(LP.feed or {}) do feed[i] = Clean(e.clock .. " [" .. e.kind .. "] " .. e.text) end
    LP.db.savedFeed = feed
    local box, from = {}, math.max(1, #LP.blackbox - 149)
    for i = from, #LP.blackbox do box[#box + 1] = LP.blackbox[i] end
    LP.db.savedBlackbox = box
end)
-- Slash ---------------------------------------------------------------------------
-- Skill diagnostics (Developer tab button)
function LP.SkillDiagnostics()
    LP.RefreshSkill()
    if LP.RefreshUI then LP.RefreshUI() end
    LP.Print(L["Skill list in client: %s | C_TradeSkillUI: %s"]:format(
        tostring(GetNumSkillLines ~= nil), tostring(C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID ~= nil)))
    LP.Print(L["Source: %s | Base %d + bonus %d = |cffffd100%d|r"]:format(
        tostring(LP.skillSource), LP.skillBase or 0, LP.skillBonus or 0, LP.skill or 0))
    if LP.skillEstimated then
        LP.Print(L["The value is only estimated."])
    end
    -- raw view for debugging: what the client's skill API really returns
    local CS = C_SkillInfo
    LP.Print("C_SkillInfo: " .. tostring(CS ~= nil and CS.GetSkillLineInfo ~= nil) .. ", C_TooltipInfo: " .. tostring(C_TooltipInfo ~= nil))
    if CS and CS.GetNumSkillLines and CS.GetSkillLineInfo then
        local ok, n = pcall(CS.GetNumSkillLines)
        for i = 1, (ok and tonumber(n)) or 0 do
            local okl, t = pcall(CS.GetSkillLineInfo, i)
            if okl and type(t) == "table" and not t.isHeader then
                local parts = {}
                for k, v in pairs(t) do parts[#parts + 1] = tostring(k) .. "=" .. tostring(v) end
                table.sort(parts)
                LP.Print(("skill %d: %s"):format(i, table.concat(parts, ", ")))
            end
        end
    end
    local _, notes = LP.GearBonus()
    for _, line in ipairs(notes) do LP.Print(line) end
    if #notes == 0 then LP.Print("gear bonus: no equipped item with a lockpicking line found") end
end

-- Slash commands: only /picky (window), /picky duty and /picky stats are meant for users. "dev" is a hidden switch for the Developer tab.
-- Output of the diagnosis commands: to the chat, and (on request, out of combat) into a box whose text can be copied (the chat cannot be copied).
-- In combat only the chat gets it (Picky shows no window in combat); "/picky copy" opens the last report afterwards.
LP.lastReport = ""
function LP.Report(lines, show)
    LP.lastReport = table.concat(lines, "\n")
    for _, l in ipairs(lines) do LP.Print(l) end
    if show and not LP.Game.InCombat() and LP.ShowCopy then LP.ShowCopy(LP.lastReport) end
end

-- Which of the game's variables does Picky (or another addon) have tainted? The game answers this itself (issecurevariable gives the name of
-- the addon that last wrote the value). Read-only; out of combat. A value that Picky wrote into a Blizzard table taints the secure code that
-- reads it later (the blocked action bars). Picky's own globals (PickyDB, SLASH_PICKY1 ...) show up as well: they are expected.
local SCAN_TABLES = { "UIParent", "Minimap", "MinimapCluster", "GameTooltip", "ShoppingTooltip1", "MainActionBar", "StanceBar", "MultiBarBottomLeft",
    "MultiBarBottomRight", "EditModeManagerFrame", "ActionBarController", "UISpecialFrames", "StaticPopupDialogs", "SlashCmdList", "ChatFrameUtil",
    "BackpackTokenFrame", "ContainerFrameCombinedBags", "BankFrame", "TradeFrame", "PlayerFrame", "TargetFrame", "PartyFrame",
    "GamepadMainActionBarFrame", "GamepadMainActionBarFramePageUnitTopCenteredAnchorTopBarActionButton1" }   -- the gamepad bars (a 1.3.4 player was blocked there)
function LP.TaintScan(show)
    if LP.Game.InCombat() then if show then LP.Print("taint scan: not in combat") end return nil end
    local lines = {}
    local found, others = {}, {}
    local function Check(tbl, label, key)
        local ok, who = LP.Game.SecureVar(tbl, key)
        if ok then return end
        if who == "Picky" or who == ADDON then
            found[#found + 1] = label .. tostring(key)
        elseif who then
            others[who] = (others[who] or 0) + 1
        end
    end
    for k in pairs(_G) do
        if type(k) == "string" then Check(nil, "global ", k) end
    end
    local extra = {}   -- the action bars and their buttons: the blocked actions always came from there (names found in the globals)
    for k in pairs(_G) do
        if type(k) == "string" and (k:find("^Gamepad") or k:find("^ActionButton%d") or k:find("^MultiBar") or k:find("^MainActionBar")) then extra[#extra + 1] = k end
    end
    table.sort(extra)
    local names = {}
    for _, name in ipairs(SCAN_TABLES) do names[#names + 1] = name end
    for _, name in ipairs(extra) do names[#names + 1] = name end
    for _, name in ipairs(names) do
        local t = rawget(_G, name)
        if type(t) == "table" then
            for k in pairs(t) do Check(t, name .. ".", k) end
        end
    end
    table.sort(found)
    if show then
        lines[#lines + 1] = ("taint scan: %d value(s) tainted by Picky"):format(#found)
        for i = 1, #found do lines[#lines + 1] = "  " .. found[i] end
        local parts = {}
        for who, n in pairs(others) do parts[#parts + 1] = who .. "=" .. n end
        table.sort(parts)
        lines[#lines + 1] = "taint scan, other addons: " .. (#parts > 0 and table.concat(parts, ", ") or "none")
        LP.Report(lines, true)
    end
    return found, others
end

SLASH_PICKY1 = "/picky"
SlashCmdList["PICKY"] = function(msg)
    local cmd = ((msg or ""):match("^(%S*)") or ""):lower()
    if cmd == "" or cmd == "show" then
        LP.ToggleUI()
    elseif cmd == "duty" or cmd == "dienst" then
        LP.ToggleDuty()
    elseif cmd == "stats" then
        local s = LP.db.stats
        LP.Print(L["Picked: %d | Invites: %d | Total tips: %s | Thanks sent: %d"]:format(s.picked, s.invited, LP.Money(s.tips), s.thanked))
    elseif cmd == "copy" then   -- the last diagnosis text again, in a box that can be copied
        if LP.SleepsNow() then return end
        if LP.ShowCopy and LP.lastReport ~= "" then LP.ShowCopy(LP.lastReport) else LP.Print("nothing to copy yet: try /picky guard, /picky taint or /picky block") end
    elseif cmd == "block" then   -- the last blocked Picky action that the game reported, with what Picky had been doing
        if (msg or ""):lower():find("clear", 1, true) then
            if LP.db then LP.db.lastBlock = nil end
            LP.lastBlock, LP.pendingBlock = nil, nil
            LP.Print("blocked action record cleared")
            return
        end
        local b = LP.db and LP.db.lastBlock
        if not b then LP.Print("no blocked action recorded") else
            LP.pendingBlock = b
            LP.Print("last block: " .. tostring(b.at))
            LP.ReportBlock(true)
        end
    elseif cmd == "taint" then
        LP.TaintScan(true)
    elseif cmd == "guard" then   -- diagnosis: works in combat too (it only prints)
        local drv, made, nb, state, last, hid = LP.GuardInfo()
        local ov = _G.PickyOverlay
        LP.Report({
            ("guard: driver function %s | frame made %s | %d secure buttons | click area shown %s | lock %s | fight %s"):format(
                tostring(drv), tostring(made), nb, tostring(ov and ov:IsShown()), tostring(LP.Game.InLockdown()), tostring(LP.Game.Fighting())),
            ("guard driver: state-combat %s | its code last saw %s | hid %s button(s) at the last fight start"):format(tostring(state), tostring(last), tostring(hid)),
            ("Picky asleep %s | stealthed %s"):format(tostring(LP.sleeping), tostring(LP.Game.Stealthed())) }, true)
    elseif cmd == "filter" or cmd == "words" or cmd == "wörter" then   -- the words the chat detection looks for
        if LP.SleepsNow() then return end
        if LP.ShowWords then LP.ShowWords() end
    elseif cmd == "report" or cmd == "bug" or cmd == "debug" or cmd == "log" then   -- for players with a problem: one text to copy and send
        if LP.ShowReport then LP.ShowReport() end
    elseif cmd == "dev" then
        LP.db.dev = not LP.db.dev
        LP.Print("Developer tab: " .. (LP.db.dev and "ON" or "OFF"))
        if LP.RefreshDevTab then LP.RefreshDevTab() end
    else
        LP.Print("/picky | /picky duty | /picky stats | /picky filter | /picky report")
    end
end
