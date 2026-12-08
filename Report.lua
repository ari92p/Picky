local ADDON, LP = ...
local L = LP.L
-- /picky report: one text that a player with a problem can copy and paste to the author. It has the facts that matter for bug fixing (version, client,
-- settings, state, the last events from the black box in Core.lua, the last orders, the last blocked action). Nothing that is private:
-- player names become P1, P2 ... (the same player always gets the same one), your own name becomes ME, and your own message texts are not included.

local LOG_LINES = 200   -- lines of the black box in the report
local FEED_LINES = 25
local ORDER_LINES = 12

-- Names that the text must not show: everyone Picky met (chat senders, orders, group, trade) and yourself
local function CollectNames()
    local names, seen = {}, {}
    local function Add(n)
        if type(n) ~= "string" or n == "" then return end
        local short = LP.Short(n)
        if not short or #short < 3 then return end
        local key = short:lower()
        if seen[key] then
            if n ~= short then names[#names + 1] = { text = n, key = key } end   -- the form with the realm too
            return
        end
        seen[key] = true
        names[#names + 1] = { text = short, key = key }
        if n ~= short then names[#names + 1] = { text = n, key = key } end
        if short:lower() ~= short then names[#names + 1] = { text = short:lower(), key = key } end   -- some lines write the name in lower case
    end
    for n in pairs(LP.reportNames or {}) do Add(n) end
    for _, r in ipairs(LP.requests or {}) do Add(r.name) Add(r.sender) end
    for _, r in ipairs(LP.db and LP.db.orders or {}) do Add(r.name) Add(r.sender) end
    for _, n in ipairs(LP.GroupMembers and LP.GroupMembers() or {}) do Add(n) end
    Add(LP.partner)
    Add(LP.tradePartner)
    Add(LP.lastPickTarget)
    if LP.lastInviter then Add(LP.lastInviter.name) end
    if type(LP.db and LP.db.ignore) == "table" then
        for k, v in pairs(LP.db.ignore) do Add(type(k) == "string" and k or v) end
    end
    return names
end

-- Replaces the names in a text (whole words only, longest first)
function LP.Anonymize(text, names)
    names = names or CollectNames()
    local own = UnitName and UnitName("player")
    local labels, count = {}, 0
    local function Label(key)
        if not labels[key] then count = count + 1 labels[key] = "P" .. count end
        return labels[key]
    end
    local list = {}
    for i, e in ipairs(names) do list[i] = e end
    if own and #own >= 2 then list[#list + 1] = { text = own, key = "\0own", fixed = "ME" } end
    table.sort(list, function(a, b)
        if #a.text ~= #b.text then return #a.text > #b.text end
        return a.text < b.text
    end)
    local function Letter(c) return c ~= "" and (c:find("[%w_\128-\255]") ~= nil) end
    for _, e in ipairs(list) do
        local esc = e.text:gsub("%p", "%%%0")
        text = text:gsub("()" .. esc .. "()", function(a, b)
            if Letter(text:sub(a - 1, a - 1)) or Letter(text:sub(b, b)) then return nil end
            return e.fixed or Label(e.key)
        end)
    end
    return text
end

local function Plain(s) return (tostring(s):gsub("|cn[^:|]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")) end
local function YesNo(v) return v and "yes" or "no" end

local function Settings(lines)
    local db, def = LP.db, LP.defaults
    local function Flat(title, t, d)
        local parts = {}
        local keys = {}
        for k in pairs(t) do keys[#keys + 1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do
            local v = t[k]
            if type(v) == "boolean" or type(v) == "number" then
                parts[#parts + 1] = k .. "=" .. (type(v) == "number" and tostring(math.floor(v * 10 + 0.5) / 10) or tostring(v))   -- one decimal at most
            elseif type(v) == "string" and k:find("Text$") or k == "text" then
                parts[#parts + 1] = k .. "=" .. ((d and d[k] == v) and "default" or "own text")   -- the text itself stays private
            elseif type(v) == "string" then
                parts[#parts + 1] = k .. "=" .. v
            end
        end
        lines[#lines + 1] = title .. ": " .. table.concat(parts, ", ")
    end
    Flat("finder", db.finder or {}, def.finder)
    Flat("ad", db.ad or {}, def.ad)
    Flat("pick", db.pick or {}, def.pick)
    Flat("ui", db.ui or {}, def.ui)
    local words = {}
    for group, g in pairs(db.words or {}) do
        if type(g) == "table" then
            words[#words + 1] = ("%s +%d/-%d"):format(group, #(g.add or {}), #(g.off or {}))
        end
    end
    table.sort(words)
    local langs = {}
    for _, c in ipairs(LP.WORD_LANGS) do if LP.LangOn(c) then langs[#langs + 1] = c end end
    lines[#lines + 1] = "chat languages on: " .. table.concat(langs, " ")
    lines[#lines + 1] = "own words (added/switched off): " .. (#words > 0 and table.concat(words, ", ") or "none")
    lines[#lines + 1] = ("test mode %s | live log %s | developer tab %s | ignored players: %d"):format(
        tostring(db.debug), tostring(db.logLive), tostring(db.dev), (function() local n = 0 for _ in pairs(db.ignore or {}) do n = n + 1 end return n end)())
end

function LP.BuildReport()
    local lines = {}
    local function Add(s) lines[#lines + 1] = s end
    local gv, gb, gd, gt = "?", "?", "?", "?"
    if GetBuildInfo then gv, gb, gd, gt = GetBuildInfo() end
    local _, class = UnitClass("player")
    Add("Picky report (names are replaced by P1, P2 ... and ME; your own message texts are not in it)")
    Add(("Picky %s | client %s build %s (%s) interface %s | locale %s | german texts %s"):format(
        tostring(LP.version), tostring(gv), tostring(gb), tostring(gd), tostring(gt), tostring(GetLocale()), tostring(LP.isGerman)))
    Add(("class %s | level %s | rogue %s | Pick Lock known %s | skill %s (source %s, estimated %s)"):format(
        tostring(class), tostring(UnitLevel("player")), YesNo(LP.IsRogue()), tostring(LP.PickLockKnown()), tostring(LP.Skill and LP.Skill()),
        tostring(LP.skillSource), YesNo(LP.skillEstimated)))
    local addons = LP.Game.LoadedAddons()
    Add("loaded addons: " .. (addons and (#addons .. " | " .. table.concat(addons, ", ")) or "unknown"))
    Add("")
    Add("-- settings")
    Settings(lines)
    Add("")
    Add("-- state")
    local st = LP.GetState()
    Add(("duty %s | phase %s | waiting %d | open %d | partner %s | trade partner %s | sleeping %s"):format(
        tostring(st.on), tostring(st.phase), st.waiting, st.open, tostring(LP.partner), tostring(LP.tradePartner), tostring(LP.sleeping)))
    Add(("group %s (%d members) | leader %s | combat %s | stealthed %s | requests %d"):format(
        YesNo(LP.InGroup()), LP.GroupCount(), YesNo(LP.Game.IsLeader()), YesNo(LP.Game.InCombat()), YesNo(LP.Game.Stealthed()), #LP.requests))
    local s = LP.db.stats or {}
    Add(("stats: picked %s | tips %s | invited %s | thanked %s"):format(tostring(s.picked), LP.Money(s.tips or 0), tostring(s.invited), tostring(s.thanked)))
    local drv, made, nb = LP.GuardInfo()
    Add(("combat guard: driver %s | frame %s | %d secure buttons"):format(tostring(drv), tostring(made), nb))
    local b = LP.db.lastBlock
    if b then
        local y, mo, d, h, mi, sec = tostring(b.at):match("^(%d+)-(%d+)-(%d+) (%d+):(%d+):(%d+)$")
        local age = ""
        if y and time then
            local days = math.floor((time() - time({ year = y, month = mo, day = d, hour = h, min = mi, sec = sec })) / 86400)
            age = days >= 1 and (" (%d day(s) ago)"):format(days) or " (today)"
        end
        Add(("last blocked action: %s%s | %s | %s"):format(tostring(b.at), age, tostring(b.event), tostring(b.func)))
        if b.taint then Add("  " .. tostring(b.taint)) end
    else
        Add("last blocked action: none")
    end
    Add("")
    Add("-- last orders (newest first)")
    local orders = LP.db.orders or {}
    for i = 1, math.min(ORDER_LINES, #orders) do
        local r = orders[i]
        Add(("%s %s | %s | need %s | box %s"):format(r.stamp and date("%d.%m. %H:%M", r.stamp) or "?", tostring(r.name), tostring(r.status), tostring(r.req), tostring(r.label)))
    end
    if #orders == 0 then Add("none") end
    Add("")
    Add("-- history (feed)")
    local feed = LP.feed or {}
    for i = math.max(1, #feed - FEED_LINES + 1), #feed do Add(Plain(feed[i].clock .. " [" .. feed[i].kind .. "] " .. feed[i].text)) end
    if #feed == 0 then Add("empty") end
    Add("")
    local box = LP.blackbox or {}
    Add(("-- black box (last %d of %d lines; oldest first)"):format(math.min(LOG_LINES, #box), #box))
    for i = math.max(1, #box - LOG_LINES + 1), #box do Add(Plain(box[i])) end
    if #box == 0 then Add("empty: Picky has not noticed anything yet. Repeat the problem and type /picky report again.") end
    return LP.Anonymize(table.concat(lines, "\n"))
end

function LP.ShowReport()
    local text = LP.BuildReport()
    LP.lastReport = text
    if LP.Game.InCombat() then
        LP.Print("Picky: in combat. After the fight type /picky copy to see the report.")
    elseif LP.ShowCopy then
        LP.ShowCopy(text)
        LP.Print(L["The report is in the box. Press Ctrl+C to copy it."])
    end
end
