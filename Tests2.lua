-- Picky / Tests2.lua : more self tests (data, helpers, chat detection, channels, per-character data, upgrade migration).
-- Same rules as Tests.lua: nothing permanent changes, everything that is touched is restored afterwards.
local ADDON, LP = ...
local K = LP.TestKit
local T, eq, truthy, falsy = K.T, K.eq, K.truthy, K.falsy
local Sandbox = K.Sandbox

-- 1) Data -------------------------------------------------------------------------------------------------------------
-- The skill values were read from the item tooltips in WoW Forever (see Data.lua). Pinned here so nobody changes them by accident.
local PINNED = {
    [6712] = 1, [6354] = 1, [16882] = 1, [4632] = 1, [4633] = 25, [4634] = 70, [6355] = 70, [6356] = 1, [16883] = 70,
    [4636] = 125, [4637] = 175, [13875] = 175, [16884] = 175, [4638] = 225, [5758] = 225, [13918] = 250, [5759] = 225,
    [16885] = 250, [5760] = 225,
}
do
    local ids = {}
    for id in pairs(PINNED) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        T(("data: box %d needs lockpicking %d (checked in the game tooltip)"):format(id, PINNED[id]), function()
            local b = LP.BOXES[id]
            truthy(b, "box is in the table")
            eq(b[1], PINNED[id], "required skill")
        end)
    end
end
T("data: the box table has exactly the pinned boxes", function()
    local n = 0
    for id in pairs(LP.BOXES) do
        n = n + 1
        truthy(PINNED[id] ~= nil, "box " .. tostring(id) .. " is not in the pinned list (add it to Tests2.lua when you add a box)")
    end
    eq(n, 19, "number of boxes")
end)
T("data: every box has a plausible skill and an English name", function()
    for id, b in pairs(LP.BOXES) do
        eq(type(id), "number", "item id type")
        eq(type(b[1]), "number", "skill type of " .. id)
        truthy(b[1] >= 1 and b[1] <= 300, "skill of " .. id .. " is 1-300")
        eq(type(b[2]), "string", "name type of " .. id)
        truthy(#b[2] > 0, "name of " .. id .. " is not empty")
    end
end)
T("data: every box has a name (BoxName never returns '?')", function()
    for id in pairs(LP.BOXES) do
        local n = LP.BoxName(id)
        truthy(type(n) == "string" and n ~= "" and n ~= "?", "name of " .. id .. ": " .. tostring(n))
    end
end)
T("data: chat keywords are well formed", function()
    truthy(#LP.BOXKEYS > 0, "there are keywords")
    for i, k in ipairs(LP.BOXKEYS) do
        eq(type(k[1]), "string", "keyword " .. i)
        truthy(#k[1] > 0, "keyword " .. i .. " is not empty")
        eq(type(k[2]), "number", "skill of keyword " .. i)
        truthy(k[2] >= 1 and k[2] <= 300, "skill of keyword " .. k[1] .. " is 1-300")
        eq(type(k[3]), "string", "label of keyword " .. i)
        local ok = pcall(string.find, "test", k[1], 1, not k[4])
        truthy(ok, "keyword " .. k[1] .. " is a valid pattern/plain string")
    end
end)
T("data: keyword estimates are never below the cheapest box of that metal", function()
    -- bronze boxes need 1 and 25, iron 70 and 125, steel 175 and 225, mithril and thorium 225
    local est = {}
    for _, k in ipairs(LP.BOXKEYS) do est[k[1]] = k[2] end
    truthy(est["bronz"] >= 25, "bronze")
    truthy(est["%f[%a]iron%f[%A]"] >= 70, "iron")
    truthy(est["steel"] >= 175, "steel")
    truthy(est["mithril"] >= 225, "mithril")
    truthy(est["thorium"] >= 225, "thorium")
end)
T("data: the guide stages cover skill 1-300 without gaps", function()
    local g = LP.GUIDE
    eq(#g, 5, "number of stages")
    eq(g[1].from, 1, "starts at 1")
    eq(g[#g].to, 300, "ends at 300")
    for i, s in ipairs(g) do
        truthy(s.from < s.to, "stage " .. i .. " is not empty")
        if i > 1 then eq(s.from, g[i - 1].to, "stage " .. i .. " continues the previous one") end
        truthy(#s.spots > 0, "stage " .. i .. " names places")
        if i == 1 then truthy(#s.tips > 0, "stage 1 has tips") end
        for _, t in ipairs(s.tips or {}) do
            truthy(t[1] == "warn" or t[1] == "tip" or t[1] == "info", "tip kind of stage " .. i)
            truthy(type(t[2]) == "string" and t[2] ~= "", "tip text of stage " .. i)
        end
    end
end)
T("data: a guide stage's level requirement is its end skill / 5", function()
    for i, s in ipairs(LP.GUIDE) do eq(s.levelReq, s.to / 5, "level for stage " .. i) end
end)
T("data: every guide spot has a zone, text, boxes and sane coordinates", function()
    for i, s in ipairs(LP.GUIDE) do
        local best = 0
        for j, sp in ipairs(s.spots) do
            local w = "stage " .. i .. " spot " .. j
            truthy(type(sp.zone) == "number", w .. " zone")
            truthy(type(sp.where) == "string" and sp.where ~= "", w .. " name")
            truthy(type(sp.note) == "string" and sp.note ~= "", w .. " note")
            truthy(#sp.boxes > 0, w .. " boxes")
            truthy(sp.faction == nil or sp.faction == "A" or sp.faction == "H", w .. " faction")
            truthy((sp.x == nil) == (sp.y == nil), w .. " x and y go together")
            if sp.x then truthy(sp.x > 0 and sp.x < 100 and sp.y > 0 and sp.y < 100, w .. " coordinates are percent") end
            for _, b in ipairs(sp.boxes) do
                truthy(type(b.name) == "string" and b.name ~= "", w .. " box name")
                truthy(b.item or b.iconItem, w .. " box icon")
                truthy(b.skill == nil or b.skill <= s.to, w .. " box skill is within the stage")
            end
            if sp.best then best = best + 1 end
        end
        truthy(best >= 1, "stage " .. i .. " has a best spot")
    end
end)
T("data: both factions get a spot in every guide stage", function()
    for i, s in ipairs(LP.GUIDE) do
        for _, f in ipairs({ "A", "H" }) do
            local n = 0
            for _, sp in ipairs(s.spots) do if sp.faction == nil or sp.faction == f then n = n + 1 end end
            truthy(n >= 1, "stage " .. i .. " has a spot for " .. f)
        end
    end
end)
T("data: guide spots of stage 1 are split by faction", function()
    local a, h
    for _, sp in ipairs(LP.GUIDE[1].spots) do if sp.faction == "A" then a = sp elseif sp.faction == "H" then h = sp end end
    truthy(a and h, "one spot per faction")
    truthy(a.zone ~= h.zone, "different zones")
end)
T("skill reach: the lower of rank limit and level limit, never below the skill", function()
    eq(LP.SkillReach(300, 33, 100), 165, "level 33 holds a rank-300 skill back")
    eq(LP.SkillReach(150, 60, 100), 150, "the rank holds back a level-60 rogue")
    eq(LP.SkillReach(300, 60, 100), 300, "both open")
    eq(LP.SkillReach(nil, 20, 10), 100, "unknown rank")
    eq(LP.SkillReach(300, 10, 80), 80, "never below what you have")
    eq(LP.SkillReach(300, 100, 10), 300, "capped at 300")
end)
T("self tests: Picky's chat output is muted while they run", function()
    truthy(LP.selfTesting, "flag is set during a run")
end)
T("guide advice: only warns when the level holds the skill back", function()
    local k, text = LP.GuideAdvice(100, 20)
    eq(k, "warn", "skill 100 at level 20 is capped")
    truthy(text:find("21", 1, true), "tells the next level: 21")
    eq(LP.GuideAdvice(99, 20), nil, "below the cap")
    eq(LP.GuideAdvice(150, 29), "warn", "above the cap of level 29")
    eq(LP.GuideAdvice(144, 29), nil, "just below")
    eq(LP.GuideAdvice(300, 60), nil, "maxed")
    eq(LP.GuideAdvice(100, 0), nil, "unknown level")
end)
T("guide: map ids resolve to zone names (log for the dev: check the names in the log)", function()
    if not (C_Map and C_Map.GetMapInfo) then return end   -- only inside the real game
    local bad = {}
    for i, s in ipairs(LP.GUIDE) do
        for _, sp in ipairs(s.spots) do
            local n = LP.Game.MapName(sp.zone)
            LP.Debug("test", "guide %d: map %d = %s (%s)", i, sp.zone, tostring(n), sp.where)
            if not n then bad[#bad + 1] = sp.zone end
        end
    end
    if #bad > 0 then return "warn: unknown map ids: " .. table.concat(bad, ",") end
end)
T("data: guide stage by skill is in range and never goes down", function()
    local last = 1
    for sk = 0, 300 do
        local st = LP.StageForSkill(sk)
        truthy(st >= 1 and st <= #LP.GUIDE, "stage of " .. sk .. " is in range")
        truthy(st >= last, "stage of " .. sk .. " does not go back")
        last = st
    end
end)

-- 2) Helpers ----------------------------------------------------------------------------------------------------------
T("money: more amounts (a 20 silver tip, no copper, only copper, big amounts)", function()
    eq(LP.Money(nil), "0g", "nil")
    eq(LP.Money(99), "99k", "99")
    eq(LP.Money(101), "1s 1k", "101")
    eq(LP.Money(2000), "20s", "20 silver")
    eq(LP.Money(9999), "99s 99k", "9999")
    eq(LP.Money(10001), "1g 1k", "10001")
    eq(LP.Money(150000), "15g", "15 gold")
    eq(LP.Money(1000000), "100g", "100 gold")
end)
T("names: Short removes the realm part", function()
    eq(LP.Short("Anna-Realm"), "Anna", "with realm")
    eq(LP.Short("Anna"), "Anna", "plain")
    eq(LP.Short("Arkanos Spellix-Realm"), "Arkanos Spellix", "two part name")
    eq(LP.Short(nil), nil, "nil")
    eq(LP.Short(""), "", "empty")
end)
T("names: SameName rules", function()
    truthy(LP.SameName("Anna", "anna"), "case")
    truthy(LP.SameName("Anna-Realm", "Anna"), "realm suffix")
    truthy(LP.SameName("Arkanos Spellix", "Arkanos"), "two part against the short form")
    truthy(LP.SameName("Arkanos", "Arkanos Voidwalker"), "short form against a two part name")
    falsy(LP.SameName("Arkanos Spellix", "Arkanos Voidwalker"), "two different second parts")
    falsy(LP.SameName("Anna", "Anne"), "different names")
    falsy(LP.SameName(nil, "x"), "nil")
    falsy(LP.SameName("", ""), "empty")
end)
T("announcement: placeholders and plain text", function()
    local sk = tostring(LP.Skill())
    eq(LP.ExpandAd("{skill}"), sk, "one placeholder")
    eq(LP.ExpandAd("{skill}-{skill}"), sk .. "-" .. sk, "two placeholders")
    eq(LP.ExpandAd("Hello there"), "Hello there", "no placeholder")
end)
T("channels: key is the name without the zone part, lowercase", function()
    eq(LP.ChannelKey("Trade - City"), "trade", "Trade - City")
    eq(LP.ChannelKey("Handel - Deutsch 33"), "handel", "Handel - Deutsch 33")
    eq(LP.ChannelKey("General - Stormwind City"), "general", "General")
    eq(LP.ChannelKey("TradeLocal"), "tradelocal", "TradeLocal")
    eq(LP.ChannelKey("Services"), "services", "Services")
    eq(LP.ChannelKey("Trade-City"), "trade", "no spaces")
end)

-- 3) Chat detection (public chat unless marked as whisper) ---------------------------------------------------------------
-- { text, whisper, is a request }
local CHAT2 = {
    -- requests (English)
    { "LF rogue open my lockbox", false, true },
    { "LF rogue to unlock chest", false, true },
    { "rogue pls unlock this chest", false, true },
    { "any rogue around to open a lockbox", false, true },
    { "rogue needed to open junkbox", false, true },
    { "wtb rogue for lockbox", false, true },
    { "need rogue for ironforge lockbox", false, true },
    -- requests (German)
    { "Suche Schurke fuer Kiste", false, true },
    { "Brauche Schurke fuer meine Truhe", false, true },
    { "Wer kann Kisten aufmachen? Schurke gesucht", false, true },
    { "kann ein Schurke bitte diese Eisenkiste oeffnen", false, true },
    { "LF Schurke Bronzekiste", false, true },
    { "Öffnet jemand meine Truhe?", false, true },                -- a capital Ö at the start was not lowercased: "öffn" was never found
    { "Kann jemand MEINE KISTE ÖFFNEN?", false, true },
    { "Brauche einen Schurkenfreund für meine Kiste", false, true },    -- "schurk" inside a longer word is a rogue word too
    { "Hilfe! Schurke gesucht fuer Plunderkiste", false, true },
    -- not requests
    { "WTS lockbox 5g", false, false },
    { "LFM rogue for BRD", false, false },
    { "rogue lf dps group", false, false },
    { "Looking for rogue guild", false, false },
    { "free hugs", false, false },
    { "box of chocolates for sale", false, false },
    { "can anyone craft a bronze chest", false, false },
    { "anyone want a locked chest quest", false, false },
    { "where is the locked chest in deadmines", false, false },
    { "how do i pick a lock", false, false },
    { "Verkaufe Eisenkiste", false, false },
    { "wo finde ich Truhen", false, false },
    { "Suche Gildenmitglieder fuer Kiste in Org", false, false },
    { "LF rogue in ironforge", false, false },
    -- advertisements of other rogues
    { "Rogue 225 lockpicking, tips appreciated", false, false },
    { "Rogue offering to open lockpicking", false, false },
    { "Rogue lockpicking free", false, false },
    { "Schurke bietet Schlossknacken an", false, false },
    { "Schurke 300 Schlossknacken, Trinkgeld erwuenscht", false, false },
    { "Rogue here to open lockboxes", false, false },
    { "Rogue in Orgrimmar opening boxes", false, false },
    { "Rogue available, lockboxes, /w me", false, false },
    { "Rogue dispo pour vos chests mp", false, false },                 -- a foreign-language ad (a real hit): "rogue" + a box word and nothing that asks
    { "rogue chests", false, false },
    { "rogue chests?", false, true },
    { "rogue lockpicking 300 whisper for chests", false, false },
    -- "LFW" = looking for work: a rogue offering himself (reported on CurseForge: "Rogue LFW Locking!" got invited)
    { "Rogue LFW open Locking!", false, false },
    { "Rogue LFW open lockpicking", false, false },
    { "LFW rogue open lockpicking 300", false, false },
    { "rogue looking for work, lockboxes", false, false },
    { "Rogue for hire: lockpicking", false, false },
    { "Rogue LFW lockboxes, whisper me", true, false },   -- whispered: offers are no requests either
    -- "for free" / "umsonst": the word "free" marks an offer
    { "Rogue lockpicking for free", false, false },
    { "Opening lockboxes for free, rogue here", false, false },
    { "Rogue opens lockboxes 4 free", false, false },
    { "Schurke öffnet Kisten umsonst", false, false },
    { "Schurke knackt Kisten gratis", false, false },
    { "LF rogue to open my lockbox, I will tip", false, true },
    -- each of these has exactly ONE signal, so every word and rule has to carry its own test
    { "Schurke Schlossknacken umsonst", false, false },       -- only "umsonst"
    { "Rogue lockboxes tips welcome", false, false },         -- only "tips welcome"
    { "Rogue open lockboxes pm me", false, false },                -- only "pm me"
    { "WTS rogue lockbox", false, false },                    -- only the sale word
    { "where is a rogue for my chest", false, false },        -- only "where"
    -- customers who use an offer word: the word only marks an ad when nobody is being asked
    { "Kann jemand umsonst Kisten öffnen", false, true },
    { "wer kann mir kostenlos eine Kiste aufmachen?", false, true },
    { "can someone open my lockbox for free pls", false, true },
    { "any rogue available to open a lockbox", false, true },
    { "need a rogue to hire for my chests pls", false, true },
    { "anyone offering lockpicking? I need a chest opened", false, false },   -- 'offering' stays an unconditional ad word   -- whispers are a direct message: still a request
    -- more real-life phrasings (added as a safety net for later changes to the word lists)
    { "need a rogue to pick this lockbox pls", false, true },
    { "rogue wanted for lockbox", false, true },
    { "LF rogue unlock box", false, true },
    { "Schurke zum Kistenöffnen gesucht", false, true },
    { "Suche Schurken für Truhe", false, true },
    { "Schurke bitte Kiste öffnen", false, true },
    { "selling lockboxes 10s each", false, false },
    { "Rogue LFG BRD", false, false },
    { "LFM rogue for lockbox farm run", false, false },
    { "Verkaufe Kisten", false, false },
    { "Rogue pls", false, false },
    { "LF rogue", false, false },
    -- real case: a typo made "schurke in " (an ad phrase) out of a question; the question mark says somebody is asking
    { "schurke in if der mir [Eisenschließkassette] öffnen kann ?", false, true },   -- (the ad phrase "schurke in " is cancelled by "der mir")
    { "Schurke in Orgrimmar, öffne alle Kisten", false, false },
    -- real case: "der mit" (a typo for "der mir"): the place phrase "schurke in " must not make an ad out of a question
    { "schurke in sw der mit 2x [Starke Eisenschließkassette] öffnen kann?", false, true },
    { "Rogue in SW who can open my 2x [Strong Iron Lockbox]?", false, true },
    { "Schurke in SW öffnet alle Kisten für Trinkgeld, Interesse?", false, false },   -- a real ad that ends in a question: still an ad (öffnet, für Trinkgeld)   -- the same phrase as a real ad (no question)
    -- real case (yell): an advertisement that says "Can open all lockboxes"; "can" must not turn it into a request
    { "Nephz' lockpicking services are now available! Can open all lockboxes. Tips are accepted! :)", false, false },
    { "Lockpicking services are up, open lockboxes any time", false, false },        -- only "services are"
    { "Lockbox opening any time, tips accepted", false, false },                -- only "tips accepted"
    { "Lockbox opening now available, any time", false, false },           -- only "now available"
    { "Lockboxes, can open them", false, false },                               -- only "can open": an offer
    { "Lockboxes, can unlock them", false, false },                             -- only "can unlock"
    { "Can open lockboxes if you want", false, false },                         -- an offer, not a request
    { "can someone open my lockboxes", false, true },                           -- a word between "can" and "open": a customer
    { "can you unlock my lockbox", false, true },
    { "rogue that can open lockboxes", false, true },                    -- describes the wanted rogue (no "?")
    { "rogue who can unlock lockboxes", false, true },
    { "Rogue, can open lockboxes?", false, true },                              -- a question: the question mark wins
    -- real case: "öffnet" (an ad word) in a question about a rogue who is present
    { "Schurke anwesend der mir 2 x [Stahlschließkassette] für je 25 s öffnet?", false, true },
    { "Schurke anwesend der mir 2 x [Stahlschließkassette] für je 25 s öffnet", false, true },   -- the same without "?": only "der mir"
    { "Schurke anwesend, öffnet meine Stahlkiste", false, true },                                -- only "meine"
    { "Schurke anwesend, öffnet Kisten", false, false },                                         -- an offer: nobody is asked
    -- real case (trade channel): "any" is a customer word, but this is an offer
    { "LockPicking Any box, in Orgrimar, tip whatever you want or nothing at all", false, false },
    { "Lockpicking any box in Orgrimmar, tip whatever", false, false },                 -- only "tip whatever"
    { "Lockpicking any box in Orgrimmar, or nothing at all", false, false },            -- only "or nothing at all"
    { "Lockpicking any box in Orgrimmar, whatever you want", false, false },            -- only "whatever you want"
    -- the reviewer's cases: a customer who says "can" / "tip whatever" must stay a request, an ad in question form must stay an ad
    { "anyone can open my lockbox", false, true },
    { "rogue can open my junkbox", false, true },                               -- only "my" says that somebody asks
    { "can open my lockbox pls", false, true },
    { "need a rogue, can unlock my box", false, true },
    { "LF rogue for lockbox, i tip whatever you want", false, true },
    { "LF rogue who can unlock my chest, tips accepted", false, true },
    { "WTB rogue who can open lockbox, I can open trade", false, true },
    { "need rogue for lockbox, now available?", false, true },
    { "Got lockboxes? Rogue here, whisper me", false, false },                  -- a question mark does not turn an advertisement into a request
    { "Rogue 300 lockpicking, pm me for lockboxes?", false, false },
    { "Rogue open lockboxes, lockpicking 300", false, false },   -- a rogue naming his own skill
    { "Rogue in Ironforge open lockboxes, free?", false, false },
    { "Kisten? Schurke in Og, einfach anschreiben", false, false },
    -- whispers (a box or an open request is enough)
    { "can you open my box", true, true },
    { "Hi, do you open lockboxes?", true, true },
    { "open pls", true, true },
    { "LF rogue 150 lockpicking", true, true },
    { "hello", true, false },
    { "thanks!", true, false },
    { "lol", true, false },
}
for i, c in ipairs(CHAT2) do
    T(("chat detection 2 #%d: %s%s"):format(i, c[2] and "[whisper] " or "", c[1]:sub(1, 50)), function()
        local ok = LP.Analyze(c[1], c[2])
        eq(ok and true or false, c[3], "recognized as a request")
    end)
end

-- Required skill that is read from a message: { text, whisper, expected skill (nil = none) }
local LINK_IRON = "|cff1eff00|Hitem:4634::::::::41:1482:::::::::|h[Iron Lockbox]|h|r"
local LINK_STEEL = "|cff1eff00|Hitem:4637::::::::41:1482:::::::::|h[Steel Lockbox]|h|r"
local LINK_HBRONZE = "|cff1eff00|Hitem:4633::::::::41:1482:::::::::|h[Heavy Bronze Lockbox]|h|r"
local LINK_BATTERED = "|cff1eff00|Hitem:6356::::::::41:1482:::::::::|h[Battered Chest]|h|r"
local LINK_CLOTH = "|cffffffff|Hitem:2589::::::::41:1482:::::::::|h[Linen Cloth]|h|r"
local REQ2 = {
    { "LF rogue lockpicking 19", false, nil },        -- below 20: an amount, not a skill
    { "LF rogue lockpicking 20", false, 20 },
    { "LF rogue lockpicking 300", false, 300 },
    { "LF rogue lockpicking 301", false, nil },       -- above 300: not a skill
    { "need rogue 150 lockpicking", false, 150 },
    { "need rogue skill 225+ lockbox", false, 225 },
    { "need rogue lockbox skill 200+", false, 200 },
    { "Suche Schurke für 175 Lockbox", false, 175 },              -- real case: the number stands before "lockbox"
    { "LF rogue for 225+ lockboxes", false, 225 },
    { "LF rogue for 150 junkbox", false, 150 },
    { "LF rogue for 3 lockboxes", false, nil },                   -- an amount, below 20
    { "Suche Schurke Schlossknacken 150", false, 150 },
    { "LF rogue iron lockbox lockpick 70", false, 125 },          -- a lower number never wins over the keyword
    { "LF rogue steel lockbox lockpicking 100", false, 225 },
    { "LF rogue bronze lockbox lockpicking 150", false, 150 },    -- a higher number wins
    { "LF rogue bronze and mithril lockbox", false, 225 },        -- several keywords: the highest
    { "LF rogue iron or steel lockbox", false, 225 },
    { "need rogue for thorium lockbox", false, 225 },
    { "LF rogue footlocker", false, 70 },
    { "brauche Schurke fuer Stahlkiste", false, 225 },
    { "LF rogue " .. LINK_IRON, false, 70 },                      -- item link = exact value
    { "LF rogue " .. LINK_STEEL .. " " .. LINK_HBRONZE, false, 175 },   -- several links: the highest
    { "LF rogue " .. LINK_BATTERED, false, 1 },
    { "LF rogue 150 lockpicking, skill 225", false, 225 },       -- two explicit numbers: the higher one
    { "LF rogue skill 225 and 150 lockpicking", false, 225 },
    { "LF rogue " .. LINK_HBRONZE .. " " .. LINK_STEEL, false, 175 },   -- links in the other order: still the highest, not the first
    { "LF rogue " .. LINK_HBRONZE .. " thorium", false, 25 },     -- the link wins over the word
    { "LF rogue " .. LINK_CLOTH, false, nil },                    -- a link to something that is not a box
    { "can you open " .. LINK_IRON, true, 70 },                   -- whispers read links too
}
for i, c in ipairs(REQ2) do
    T(("required skill #%d: %s"):format(i, (c[1]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|H.-|h", ""):gsub("|h", ""):gsub("|r", "")):sub(1, 60)), function()
        local _, req = LP.Analyze(c[1], c[2])
        eq(req, c[3], "required skill")
    end)
end
-- Spanish, French and Russian (the chat words of those languages are built in): { text, whisper, is a request }
local CHAT_LANG = {
    -- Spanish requests
    { "Busco pícaro para abrir un cofre", false, true },
    { "alguien me abre esta caja?", false, true },
    { "Necesito un picaro, tengo un cofre", false, true },
    { "¿Algún pícaro puede abrirme este cofre?", false, true },
    { "PÍCARO POR FAVOR, COFRE DE HIERRO", false, true },
    { "Busco pícaro, ofrezco propina por abrir mi cofre", false, true },
    { "¿Pícaro en Orgrimmar que me abra un cofre?", false, true },
    { "hola, puedes abrirme este cofre?", true, true },
    -- Spanish: not requests
    { "Pícaro aquí, abro cofres por propina", false, false },
    { "Pícaro disponible para abrir cofres", false, false },
    { "Pícaro en Orgrimmar, abro cofres", false, false },
    { "Pícaro, abro cofres, invítame", false, false },
    { "Vendo cofre de hierro", false, false },
    { "Busco grupo para mazmorra, tengo cofre", false, false },
    { "buenas tardes", true, false },
    -- French requests
    { "Cherche voleur pour ouvrir un coffre", false, true },
    { "Quelqu'un peut ouvrir mon coffre svp ?", false, true },
    { "besoin d'un voleur pour crocheter une serrure", false, true },
    { "Qui peut ouvrir ce coffre ?", false, true },
    { "VOLEUR S'IL VOUS PLAÎT, COFFRE", false, true },
    { "Voleur à Orgrimmar pour ouvrir mon coffre ?", false, true },
    { "salut, tu peux ouvrir mon coffre ?", true, true },
    -- French: not requests
    { "Voleur dispo pour ouvrir vos coffres, pourboires bienvenus", false, false },
    { "Voleur ici, j'ouvre tout, mp moi", false, false },
    { "Voleur à Orgrimmar, ouvre les coffres", false, false },
    { "Vends coffre en fer", false, false },
    { "Cherche groupe donjon et voleur pour coffre", false, false },
    { "bonjour", true, false },
    -- Russian requests
    { "Ищу разбойника открыть сундук", false, true },
    { "Нужен рога, открыть сундук", false, true },
    { "кто откроет сундук?", false, true },
    { "РАЗБОЙНИК, ПОЖАЛУЙСТА, СУНДУК", false, true },
    { "Нужен разбойник в Оргриммаре открыть сундук?", false, true },
    { "привет, можешь открыть сундук?", true, true },
    -- Russian: not requests
    { "Разбойник открою сундуки за чаевые", false, false },
    { "Разбойник тут, пишите в лс, открываю сундуки", false, false },
    { "Продам сундук", false, false },
    { "Ищу рейд, нужен разбойник, сундук", false, false },
    { "Разбойник в Оргриммаре, открываю сундуки", false, false },
    { "привет", true, false },
    -- one spoiler each: the message is a request except for ONE signal (so every list is needed by a test on its own)
    { "Busco pícaro para abrir cofre, vendo cosas", false, false },
    { "Cherche voleur pour ouvrir coffre, vends le contenu", false, false },
    { "Cherche voleur pour ouvrir coffre, achète le contenu", false, false },
    { "Voleur dispo pour ouvrir coffres", false, false },
    { "Разбойник открыть сундуки бесплатно", false, false },
    { "Pícaro abrir cofres, invítame", false, false },
    { "Voleur ouvrir coffre, invitez-moi", false, false },
    { "Разбойник открыть сундуки, пригласи меня", false, false },
    { "Pícaro aquí para abrir cofres", false, false },
    { "Разбойник тут открыть сундуки", false, false },
    { "Pícaro abrir cofres, escríbeme", false, false },
    { "Voleur ouvrir coffres, mp moi", false, false },
    { "Разбойник открыть сундуки, шепни", false, false },
    { "Busco un pícaro; puedo abrir mi cofre pero me falta habilidad", false, true },
    { "Cherche un voleur, je peux ouvrir mon coffre mais pas assez de skill", false, true },
    { "Ищу разбойника, могу открыть свой сундук", false, true },
    { "Algún pícaro, puedo abrir un cofre pero me falta habilidad", false, true },
    { "Un voleur s'il vous plaît, je peux ouvrir un coffre mais pas plus", false, true },
    { "Algún abre este cofre", false, true },
    { "Quelqu’un ouvre ce coffre", false, true },
    { "Busco abrir este cofre", false, true },
    { "Cherche quelqu'un pour crocheter cette boîte", false, true },
    { "Cherche quelqu'un pour un crochetage de coffre", false, true },
    -- an offer ("I can open") and a place phrase ("rogue in <city>") say "advertisement" unless somebody asks
    { "Pícaro, puedo abrir cofres", false, false },
    { "Voleur, je peux ouvrir coffres", false, false },
    { "Разбойник, могу открыть сундуки", false, false },
    { "Pícaro en Orgrimmar abrir cofre", false, false },
    { "¿Pícaro en Orgrimmar abrir cofre?", false, true },
    { "Voleur à Orgrimmar ouvrir coffre", false, false },
    { "Voleur à Orgrimmar ouvrir coffre ?", false, true },
    { "Разбойник в Оргриммаре открыть сундуки", false, false },
    { "Разбойник в Оргриммаре открыть сундук?", false, true },
}
for i, c in ipairs(CHAT_LANG) do
    T(("chat detection es/fr/ru #%d: %s%s"):format(i, c[2] and "[whisper] " or "", c[1]), function()   -- (the whole text: a cut inside a Cyrillic letter is no valid UTF-8)
        local ok = LP.Analyze(c[1], c[2])
        eq(ok and true or false, c[3], "recognized as a request")
    end)
end

T("explicit skill: the words for lockpicking and skill in French, Spanish and Russian", function()
    local cases = {
        { "Busco pícaro habilidad 150 cofre", 150 }, { "Busco pícaro 175 habilidad cofre", 175 },
        { "Cherche voleur crochetage 200 coffre", 200 }, { "Cherche voleur 125 crochetage coffre", 125 },
        { "Ищу разбойника взлом 175 сундук", 175 }, { "Ищу разбойника 225 взлом сундук", 225 },
        { "Ищу разбойника навык 250 сундук", 250 }, { "Ищу разбойника 275 навык сундук", 275 },
    }
    for _, c in ipairs(cases) do
        local _, req = LP.Analyze(c[1], false)
        eq(req, c[2], c[1])
    end
end)
-- Runs fn with the chat languages as they are and puts them back afterwards
local function WithLangs(fn)
    local f = LP.db.finder
    local was = f.langOn
    local all = {}
    for _, c in ipairs(LP.WORD_LANGS) do all[c] = true end
    f.langOn = all   -- every language on (the default is only English and the own language)
    LP.RebuildWords()
    local ok, err = pcall(fn)
    f.langOn = was
    LP.RebuildWords()
    if not ok then error(err, 0) end
end
local SENT = { en = "LF rogue open my lockbox", de = "Suche Schurke fuer Kiste", es = "Busco pícaro para abrir un cofre",
    fr = "Cherche voleur pour ouvrir un coffre", ru = "Ищу разбойника открыть сундук" }
T("addon language: every language gives its own texts, the others fall back to English", function()
    local keep = LP.db.lang
    local ok, err = pcall(function()
        local want = { en = "Settings", de = "Einstellungen", es = "Ajustes", fr = "Paramètres", ru = "Настройки" }
        for _, c in ipairs(LP.UI_LANGS) do
            LP.SetLanguage(c)
            eq(LP.lang, c, c .. " is the language now")
            eq(LP.L["Settings"], want[c], c .. ": the text")
            eq(LP.isGerman, c == "de", c .. ": only German counts as German")
            eq(LP.ClientLang(), (c == "en") and "en" or c, c .. ": the words of the window follow the language")
        end
        for loc, want2 in pairs({ deDE = "de", esES = "es", esMX = "es", frFR = "fr", ruRU = "ru", enUS = "en", enGB = "en", koKR = "en" }) do
            eq(LP.LangOfLocale(loc), want2, loc .. " client")
        end
        LP.SetLanguage("es")
        truthy(LP.BuildReport():find("| texts es", 1, true), "the report names the language of the texts")
        LP.SetLanguage(nil)
        local auto = LP.lang
        LP.SetLanguage("xx")
        eq(LP.lang, auto, "an unknown code: the language of the client")
        LP.SetLanguage("es")
        eq(LP.L["a text that nobody translated"], "a text that nobody translated", "a missing text is the key itself")
    end)
    LP.SetLanguage(keep)
    if not ok then error(err, 0) end
end)
T("addon language: a saved default text of any language follows the language", function()
    local keep = LP.db.lang
    local ok, err = pcall(function()
        for _, from in ipairs(LP.UI_LANGS) do
            LP.SetLanguage(from)
            local old = LP.L["default.welcome"]
            for _, to in ipairs(LP.UI_LANGS) do
                if to ~= from then
                    LP.SetLanguage(to)
                    local tbl = { a = old, b = "my own text" }
                    LP.FollowLocale(tbl, "a", "default.welcome")
                    LP.FollowLocale(tbl, "b", "default.welcome")
                    eq(tbl.a, LP.L["default.welcome"], from .. " default becomes the " .. to .. " one")
                    eq(tbl.b, "my own text", "own text stays")
                end
            end
        end
        eq(#LP.AllVersions("default.welcome"), 5, "one text per language")
    end)
    LP.SetLanguage(keep)
    if not ok then error(err, 0) end
end)
T("addon language: the menu lists Automatic and the languages in their own names, Russian included", function()
    local keep = LP.db.lang
    local ok, err = pcall(function()
        LP.db.lang = nil
        local list = LP.UiLangSources()
        local keys = {}
        for _, e in ipairs(list) do keys[#keys + 1] = e.key end
        eq(table.concat(keys, " "), "auto en de es fr ru", "Russian is offered on every client")
        eq(LP.UiLangName("auto"), "Auto", "Automatic is never translated")
        eq(list[1].label, "Auto", "the first entry")
        eq(LP.UiLangName("es"), "Español", "own name")
        eq(LP.UiLangName("fr"), "Français", "own name")
        eq(LP.UiLangName("de"), "Deutsch", "own name")
        eq(LP.UiLangName("ru"), "Русский", "own name")
        LP.db.lang = "ru"
        eq(#LP.UiLangSources(), 6, "Russian stays listed when it is chosen")
    end)
    LP.db.lang = keep
    if not ok then error(err, 0) end
end)
T("chat languages: by default English and the own language are on, the others are off", function()
    local f = LP.db.finder
    local was, keepLang = f.langOn, LP.db.lang
    f.langOn = nil
    local ok, err = pcall(function()
        for _, own in ipairs({ "en", "de", "fr" }) do   -- English is on whatever the own language is
            LP.SetLanguage(own)
            LP.RebuildWords()
            for _, c in ipairs(LP.WORD_LANGS) do
                eq(LP.LangOn(c), c == "en" or c == own, own .. " client, " .. c .. ": on only for English and the language of Picky")
                eq(LP.Analyze(SENT[c], false) and true or false, c == "en" or c == own, own .. " client, " .. c .. ": the sentence is found only then")
            end
        end
    end)
    LP.SetLanguage(keepLang)
    f.langOn = was
    LP.RebuildWords()
    if not ok then error(err, 0) end
end)
T("chat languages: each one can be switched off and on", function()
    WithLangs(function()
        for _, c in ipairs(LP.WORD_LANGS) do
            truthy(LP.LangOn(c), c .. " is on")
            truthy(LP.Analyze(SENT[c], false), c .. ": the sentence is a request")
        end
        for _, off in ipairs(LP.WORD_LANGS) do
            truthy(LP.SetLang(off, false), off .. " switched off")
            falsy(LP.LangOn(off), off .. " reports off")
            for _, c in ipairs(LP.WORD_LANGS) do
                eq(LP.Analyze(SENT[c], false) and true or false, c ~= off, off .. " off: the sentence of " .. c)
            end
            truthy(LP.SetLang(off, true), off .. " switched on")
            truthy(LP.Analyze(SENT[off], false), off .. " is found again")
        end
        eq(type(LP.db.finder.langOn), "table", "the choice is saved")
    end)
end)
T("chat languages: the menu lists every language with a name", function()
    local list = LP.LangSources()
    eq(#list, #LP.WORD_LANGS, "every language")
    for i, e in ipairs(list) do
        eq(e.key, LP.WORD_LANGS[i], "in the order of the list")
        truthy(type(e.label) == "string" and e.label ~= "", e.key .. " has a name")
    end
    eq(list[3].label, "Español", "each language is named in its own language")
    eq(list[5].label, "Русский", "also Russian")
end)
T("chat languages: a whole choice is applied at once (the Apply button of the menu)", function()
    WithLangs(function()
        truthy(LP.ApplyLangs({ en = true, de = true }), "two languages")
        truthy(LP.LangOn("en") and LP.LangOn("de"), "these are on")
        falsy(LP.LangOn("es") or LP.LangOn("fr") or LP.LangOn("ru"), "the others are off")
        truthy(LP.ApplyLangs({ ru = true }), "only Russian: its own switch-off of the others works although Russian was off before")
        truthy(LP.LangOn("ru"), "Russian on")
        falsy(LP.LangOn("en") or LP.LangOn("de"), "English and German off")
        local ok, why = LP.ApplyLangs({})
        falsy(ok, "nothing ticked is refused")
        eq(why, LP.L["At least one language must stay on."], "says why")
        truthy(LP.LangOn("ru"), "and nothing changed")
        truthy(LP.ApplyLangs({ en = true, de = true, es = true, fr = true, ru = true }), "all")
        eq(type(LP.db.finder.langOn), "table", "the choice is saved")
    end)
end)
T("chat languages: the last language that is on cannot be switched off", function()
    WithLangs(function()
        for _, c in ipairs({ "en", "de", "es", "fr" }) do truthy(LP.SetLang(c, false)) end
        local ok, why = LP.SetLang("ru", false)
        falsy(ok, "refused")
        eq(why, LP.L["At least one language must stay on."], "says why")
        truthy(LP.LangOn("ru"), "still on")
        truthy(LP.Analyze(SENT.ru, false), "and it still finds")
        falsy(LP.SetLang("xx", false), "an unknown language")
        falsy(LP.SetLang("xx", true), "an unknown language, on")
    end)
end)
T("chat languages: the settings reset switches them all on, the report names them, the window shows only languages that are on", function()
    WithLangs(function()
        LP.SetLang("de", false)
        LP.SetLang("fr", false)
        truthy(LP.BuildReport():find("chat languages on: en es ru", 1, true), "the report lists the languages that are on")
        falsy(LP.ShowWordLang("de"), "German off: not shown (even on a German client)")
        local keep = LP.isGerman
        LP.isGerman = true
        falsy(LP.ShowWordLang("de"), "German off in a German client")
        LP.SetLang("de", true)
        truthy(LP.ShowWordLang("de"), "German on in a German client")
        LP.isGerman = keep
        LP.SetLang("en", false)
        falsy(LP.ShowWordLang("en"), "English off: not shown")
        LP.SetLang("en", true)
        local function Copy(v) if type(v) ~= "table" then return v end local c = {} for k, x in pairs(v) do c[k] = Copy(x) end return c end
        local keep = {}
        for _, g in ipairs({ "pick", "finder", "ad", "ui" }) do keep[g] = Copy(LP.db[g]) end   -- the reset changes all settings: put them back
        local ok, err = pcall(function()
            LP.ResetSettings()
            eq(LP.db.finder.langOn, nil, "back to the default: nothing saved")
            for _, c in ipairs(LP.WORD_LANGS) do
                eq(LP.LangOn(c), c == "en" or c == LP.lang, c .. ": the default")
                eq(LP.Analyze(SENT[c], false) and true or false, c == "en" or c == LP.lang, c .. ": the words follow the default")
            end
        end)
        for g, v in pairs(keep) do
            for k in pairs(LP.db[g]) do LP.db[g][k] = nil end
            for k, x in pairs(v) do LP.db[g][k] = x end
        end
        LP.RebuildWords()
        if not ok then error(err, 0) end
    end)
end)
T("words: every Spanish, French and Russian word belongs to a built-in list", function()
    local builtIn = {}
    for _, g in ipairs(LP.WORD_GROUPS) do
        if g.key ~= "mats" then
            for line in LP.ExportWords(g.key):gmatch("[^\n]+") do builtIn[line] = true end   -- the export holds the words of every language
        end
    end
    for _, code in ipairs({ "es", "fr", "ru" }) do
        local words = LP.WordsOfLang(code)
        truthy(#words > 20, code .. " has words")
        for _, w in ipairs(words) do truthy(builtIn[w], code .. " word not found in the lists: " .. w) end
    end
end)
T("chat detection: a link to something that is not a box is no request", function()
    local ok = LP.Analyze("LF rogue " .. LINK_CLOTH, false)
    falsy(ok, "linen cloth")
end)
T("chat detection: a Pick Lock spell link marks an advertisement even without other words", function()
    local ok = LP.Analyze("Rogue |cff71d5ff|Hspell:1804|h[Pick Lock]|h|r open lockboxes", false)
    falsy(ok, "spell link in public chat")
end)

-- 4) Channels ---------------------------------------------------------------------------------------------------------
T("channels: an own choice replaces the default rule", function()
    local ad = LP.db.ad
    local was = ad.channels
    ad.channels = { trade = true }
    local function on(name) return LP.AdChannelOn({ name = name, key = LP.ChannelKey(name) }) end
    truthy(on("Trade - City"), "trade ticked")
    falsy(on("TradeLocal"), "tradelocal not ticked")
    falsy(on("Services"), "services not ticked")
    ad.channels = { tradelocal = true }
    truthy(on("TradeLocal"), "an own choice may tick the local channel")
    falsy(on("Trade"), "trade not ticked any more")
    ad.channels = was
end)
T("channels: the first own choice starts from the old filter and can be undone", function()
    local ad = LP.db.ad
    local saved = { ch = ad.channels, seeded = ad.channelsSeeded, match = ad.channelMatch }
    ad.channels, ad.channelsSeeded, ad.channelMatch = nil, nil, "handel,trade"
    LP.SetAdChannel("services", true)
    truthy(type(ad.channels) == "table", "table created")
    eq(ad.channels.services, true, "services ticked")
    eq(ad.channels.trade, true, "trade kept from the old filter")
    eq(ad.channels.handel, true, "handel kept from the old filter")
    LP.SetAdChannel("services", false)
    eq(ad.channels.services, nil, "services unticked")
    ad.channels, ad.channelsSeeded, ad.channelMatch = saved.ch, saved.seeded, saved.match
end)
T("channels: reading switches are stored as exceptions only", function()
    local f = LP.db.finder
    local was = f.readOff
    f.readOff = nil
    LP.SetReadChannel("x", false)
    eq(f.readOff.x, true, "off is stored")
    LP.SetReadChannel("x", true)
    eq(f.readOff.x, nil, "on removes the entry")
    truthy(LP.ReadChannelOn("never-seen"), "a channel that was never touched is read")
    f.readOff = was
end)
T("channels: chat source keys", function()
    eq(LP.ChatSourceKey("CHAT_MSG_CHANNEL", "5. TradeLocal", nil), "tradelocal", "from the channel string")
    eq(LP.ChatSourceKey("CHAT_MSG_CHANNEL", "1. General - Stormwind City", "General"), "general", "base name wins")
    eq(LP.ChatSourceKey("CHAT_MSG_CHANNEL", "2. Trade - German 33", ""), "trade", "empty base name falls back")
    eq(LP.ChatSourceKey("CHAT_MSG_CHANNEL", nil, nil), nil, "no name at all")
    eq(LP.ChatSourceKey("CHAT_MSG_SAY"), "say", "say")
    eq(LP.ChatSourceKey("CHAT_MSG_YELL"), "yell", "yell")
    eq(LP.ChatSourceKey("CHAT_MSG_OFFICER"), nil, "an event Picky does not read (officer chat)")
    eq(LP.ChatSourceKey("CHAT_MSG_GUILD"), "guild", "guild chat")
end)
T("channels: nothing is filtered when nothing is switched off", function()
    local f = LP.db.finder
    local was = f.readOff
    f.readOff = nil
    truthy(LP.ChatAllowed("CHAT_MSG_CHANNEL", "2. Trade - City"), "trade")
    truthy(LP.ChatAllowed("CHAT_MSG_CHANNEL", "1. General - City"), "general")
    truthy(LP.ChatAllowed("CHAT_MSG_SAY"), "say")
    truthy(LP.ChatAllowed("CHAT_MSG_YELL"), "yell")
    truthy(LP.ChatAllowed("CHAT_MSG_WHISPER"), "whisper")
    truthy(LP.ChatAllowed("CHAT_MSG_GUILD"), "guild")
    truthy(LP.ChatAllowed("CHAT_MSG_OFFICER"), "an unknown source is never filtered")
    f.readOff = was
end)

-- 5) Data lives in PickyDB for the whole account (1.0.17 stored it per character; that was taken back and is merged on load) ---------------
local function WithData(setup, fn)   -- prepare the account data, run, restore everything
    local db = LP.db
    local keep = { stats = db.stats, orders = db.orders, base = db.skillBase, chars = db.chars, claimed = db.legacyClaimed, declined = db.legacyDeclined, reqs = LP.requests }
    local ok, err = pcall(function()
        db.stats, db.orders, db.skillBase, db.chars, db.legacyClaimed, db.legacyDeclined = nil, nil, nil, nil, nil, nil
        setup(db)
        LP.MergeChars()
        fn(db)
    end)
    db.stats, db.orders, db.skillBase, db.chars, db.legacyClaimed, db.legacyDeclined = keep.stats, keep.orders, keep.base, keep.chars, keep.claimed, keep.declined
    LP.requests = keep.reqs
    if not ok then error(err, 0) end
end
T("merge back from 1.0.17: the data of all characters is added up on the account, nothing is lost", function()
    WithData(function(db)
        db.stats = { picked = 1, tips = 10, invited = 0, thanked = 0 }
        db.orders = {}
        db.chars = {
            ["Asda-6939"] = { stats = { picked = 3, tips = 5000, invited = 2, thanked = 1 }, orders = { { name = "A", stamp = 100 } }, skillBase = 90 },
            ["Velina-6939"] = { stats = { picked = 59, tips = 5065, invited = 1, thanked = 4 }, orders = { { name = "B", stamp = 300 }, { name = "C", stamp = 200 } }, skillBase = 156 },
        }
    end, function(db)
        eq(db.stats.picked, 63, "picked is summed (1 + 3 + 59)")
        eq(db.stats.tips, 10075, "tips are summed")
        eq(db.stats.invited, 3, "invited")
        eq(db.stats.thanked, 5, "thanked")
        eq(#db.orders, 3, "all orders")
        eq(db.orders[1].name, "B", "newest first")
        eq(db.orders[2].name, "C", "then")
        eq(db.orders[3].name, "A", "oldest last")
        eq(db.skillBase, 156, "the highest stored skill")
        eq(db.chars, nil, "the per-character table is gone")
    end)
end)
T("merge back: running it again changes nothing", function()
    WithData(function(db)
        db.stats = { picked = 0, tips = 0, invited = 0, thanked = 0 }
        db.orders = {}
        db.chars = { ["X-1"] = { stats = { picked = 4, tips = 7, invited = 0, thanked = 0 }, orders = { { name = "Once", stamp = 5 } } } }
    end, function(db)
        LP.MergeChars()
        LP.MergeChars()
        eq(db.stats.picked, 4, "picked is not doubled")
        eq(db.stats.tips, 7, "tips are not doubled")
        eq(#db.orders, 1, "orders are not doubled")
    end)
end)
T("merge back: orders with the same time keep their order, orders without a time go last", function()
    WithData(function(db)
        db.stats = { picked = 0, tips = 0, invited = 0, thanked = 0 }
        db.orders = {}
        db.chars = {
            ["A-1"] = { orders = { { name = "a1", stamp = 50 }, { name = "a2", stamp = 50 }, { name = "none" } } },
            ["B-1"] = { orders = { { name = "b1", stamp = 50 }, { name = "newer", stamp = 90 } } },
        }
    end, function(db)
        eq(#db.orders, 5, "all orders")
        eq(db.orders[1].name, "newer", "newest first")
        eq(db.orders[2].name, "a1", "same time: first character first")
        eq(db.orders[3].name, "a2", "same time: order kept")
        eq(db.orders[4].name, "b1", "same time: second character after the first")
        eq(db.orders[5].name, "none", "no time: last")
    end)
end)
T("merge back: damaged entries are skipped, the rest is kept", function()
    WithData(function(db)
        db.stats = { picked = 2, tips = 0, invited = 0, thanked = 0 }
        db.orders = {}
        db.chars = {
            ["Bad-1"] = "not a table",
            ["Half-1"] = { stats = { picked = "5", tips = "x" }, orders = { "junk", { name = "ok", stamp = 1 } } },
            ["Empty-1"] = {},
        }
    end, function(db)
        eq(db.stats.picked, 7, "a number written as text still counts (2 + 5)")
        eq(db.stats.tips, 0, "text that is no number counts as 0")
        eq(#db.orders, 1, "only the real order is kept")
        eq(db.orders[1].name, "ok", "the order")
    end)
end)
T("merge back: without per-character data nothing changes (accounts that never had 1.0.17)", function()
    WithData(function(db)
        db.stats = { picked = 8, tips = 123, invited = 1, thanked = 1 }
        db.orders = { { name = "Mine", stamp = 7 } }
        db.skillBase = 120
    end, function(db)
        eq(db.stats.picked, 8, "picked")
        eq(db.stats.tips, 123, "tips")
        eq(#db.orders, 1, "orders")
        eq(db.skillBase, 120, "skill")
        eq(db.chars, nil, "no per-character table is created")
    end)
end)
T("merge back: old claim markers are removed", function()
    WithData(function(db)
        db.stats = { picked = 0, tips = 0, invited = 0, thanked = 0 }
        db.orders = {}
        db.legacyClaimed, db.legacyDeclined = "Asda-6939", { ["X-1"] = true }
    end, function(db)
        eq(db.legacyClaimed, nil, "legacyClaimed")
        eq(db.legacyDeclined, nil, "legacyDeclined")
    end)
end)
T("data: statistics and orders are part of the defaults (new installs)", function()
    truthy(type(LP.defaults.stats) == "table", "stats default")
    eq(LP.defaults.stats.picked, 0, "picked starts at 0")
    eq(LP.defaults.stats.tips, 0, "tips start at 0")
    truthy(type(LP.defaults.orders) == "table", "orders default")
    eq(LP.defaults.chars, nil, "there is no per-character default any more")
end)
T("skill: the stored skill belongs to the account and is not used on a character without Pick Lock", function()
    local db = LP.db
    local keep = { known = LP.PickLockKnown, rogue = LP.IsRogue, list = LP.ReadSkillList, base = db.skillBase, ts = LP.Game.TradeSkillInfo }
    local ok, err = pcall(function()
        LP.Game.TradeSkillInfo = function() return nil end
        LP.IsRogue = function() return true end
        LP.ReadSkillList = function() return nil end
        db.skillBase = 160   -- stored by another character (the main)
        LP.PickLockKnown = function() return false end
        LP.RefreshSkill()
        eq(LP.skillBase, 0, "an alt without Pick Lock does not inherit the 160")
        truthy(LP.skillNotLearned, "not learned")
        LP.PickLockKnown = function() return true end
        LP.RefreshSkill()
        eq(LP.skillBase, 160, "with Pick Lock known the stored value is used as a fallback")
        LP.PickLockKnown = function() return nil end
        LP.RefreshSkill()
        eq(LP.skillBase, 160, "when the client cannot tell, the stored value is used too")
    end)
    LP.PickLockKnown, LP.IsRogue, LP.ReadSkillList, db.skillBase, LP.Game.TradeSkillInfo = keep.known, keep.rogue, keep.list, keep.base, keep.ts
    LP.RefreshSkill()
    if not ok then error(err, 0) end
end)
T("non-rogue classes: nothing is stored for them and the statistics stay shared", function()
    truthy(LP.db.stats ~= nil, "account statistics exist")
    eq(LP.db.chars, nil, "no per-character table")
end)
T("settings: default wait before leaving is 5 seconds", function()
    eq(LP.defaults.finder.leaveDelay, 5, "default")
end)
T("non-rogue sayings: all exist in English and German, same placeholders, none empty", function()
    local function count(t) local _, n = t:gsub("%%s", "") return n end
    local DEtext = LP.isGerman
    for i = 1, LP.NONROGUE_QUOTES do
        local key = "nonrogue." .. i
        local en, de = LP.Both(key)
        truthy(type(en) == "string" and en ~= "" and en ~= key, key .. " has an English text")
        truthy(type(de) == "string" and de ~= "" and de ~= key, key .. " has a German text")
        eq(count(en), count(de), key .. " same number of %s in English and German")
        truthy(count(en) <= 1, key .. " uses at most one %s")
    end
end)
T("non-rogue sayings: every saying can be shown (with the class name) and the pick stays the same in a session", function()
    local was = LP.quoteIndex
    for i = 1, LP.NONROGUE_QUOTES do
        LP.quoteIndex = i
        local q = LP.NonRogueQuote()
        truthy(type(q) == "string" and #q > 0, "saying " .. i .. " is a string")
        falsy(q:find("%%s"), "saying " .. i .. " has no raw %s left")
    end
    LP.quoteIndex = nil
    local first = LP.NonRogueQuote()
    eq(LP.NonRogueQuote(), first, "second call gives the same saying")
    truthy(LP.quoteIndex >= 1 and LP.quoteIndex <= LP.NONROGUE_QUOTES, "picked index is in range")
    LP.quoteIndex = was
end)
T("skill: a rogue without Pick Lock has skill 0 (not learned), not a guess from the level", function()
    local keep = { known = LP.PickLockKnown, rogue = LP.IsRogue, list = LP.ReadSkillList, base = LP.db.skillBase, ts = LP.Game.TradeSkillInfo }
    local ok, err = pcall(function()
        LP.Game.TradeSkillInfo = function() return nil end   -- the second source of the skill must not answer for the real character
        LP.IsRogue = function() return true end
        LP.ReadSkillList = function() return nil end     -- no Lockpicking line in the skill list
        LP.db.skillBase = nil   -- nothing stored
        LP.PickLockKnown = function() return false end
        LP.RefreshSkill()
        eq(LP.Skill(), LP.skillBonus or 0, "skill is only the gear bonus")
        eq(LP.skillBase, 0, "base 0")
        truthy(LP.skillNotLearned, "marked as not learned")
        falsy(LP.skillEstimated, "not an estimate")
        -- the game cannot tell: keep the old behaviour (estimate from the level)
        LP.PickLockKnown = function() return nil end
        LP.RefreshSkill()
        truthy(LP.skillEstimated, "estimated when the client cannot answer")
        falsy(LP.skillNotLearned, "not marked as not learned")
        -- the spell is known but the list gave nothing: estimate as before
        LP.PickLockKnown = function() return true end
        LP.RefreshSkill()
        truthy(LP.skillEstimated, "estimated when the spell is known")
        -- a skill from the list always wins
        LP.ReadSkillList = function() return 42, 300, 0, "test list" end
        LP.RefreshSkill()
        eq(LP.skillBase, 42, "skill from the list")
        falsy(LP.skillEstimated, "not estimated")
        falsy(LP.skillNotLearned, "learned")
    end)
    LP.PickLockKnown, LP.IsRogue, LP.ReadSkillList, LP.db.skillBase, LP.Game.TradeSkillInfo = keep.known, keep.rogue, keep.list, keep.base, keep.ts
    LP.RefreshSkill()
    if not ok then error(err, 0) end
end)
T("skill: a character that is not a rogue is never marked as not learned", function()
    local keep = { rogue = LP.IsRogue, list = LP.ReadSkillList, known = LP.PickLockKnown, ts = LP.Game.TradeSkillInfo, base = LP.db.skillBase }
    local ok, err = pcall(function()
        LP.Game.TradeSkillInfo = function() return nil end
        LP.db.skillBase = nil
        LP.IsRogue = function() return false end
        LP.ReadSkillList = function() return nil end
        LP.PickLockKnown = function() return false end
        LP.RefreshSkill()
        eq(LP.skillBase, 0, "base 0")
        falsy(LP.skillNotLearned, "no 'not learned' flag for other classes")
    end)
    LP.IsRogue, LP.ReadSkillList, LP.PickLockKnown, LP.Game.TradeSkillInfo, LP.db.skillBase = keep.rogue, keep.list, keep.known, keep.ts, keep.base
    LP.RefreshSkill()
    if not ok then error(err, 0) end
end)

-- 6) A request split into two messages ("LF rogue for" + the item link a few seconds later) --------------------------------
local LINK_STRONG_DE = "|cff1eff00|Hitem:4636::::::::41:1482:::::::::|h[Starke Eisenschließkassette]|h|r"
T("chat detection: a lone item link of a box is a box (also with the German name)", function()
    local ok1, req1 = LP.Analyze(LINK_STRONG_DE, false)
    falsy(ok1, "alone in public chat it is no request")
    local _, _, _, why = LP.Analyze(LINK_STRONG_DE, false)
    truthy(why.lock, "the link counts as a box")
    local _, req = LP.Analyze(LINK_STRONG_DE, false)
    eq(req, 125, "required skill from the link")
    local _, _, _, why2 = LP.Analyze("[Starke Eisenschließkassette]", false)
    truthy(why2.lock, "the German box name alone counts as a box (word 'schließkass')")
    local _, _, _, why3 = LP.Analyze("Lf Rogue for", false)
    truthy(why3.rogue and why3.seek, "'Lf Rogue for' asks for a rogue")
    falsy(why3.lock, "and names no box")
end)
T("chat detection: 'LF rogue for' + the box link a few seconds later becomes one request", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        LP.OnChat("CHAT_MSG_CHANNEL", "Lf Rogue for", "Splitter", true)
        falsy(LP.FindRequest("Splitter"), "no request yet")
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE, "Splitter", true)
        local r = LP.FindRequest("Splitter")
        truthy(r, "request after the second message")
        eq(r.req, 125, "required skill from the link")
    end)
    LP.recentMsgs = was
end)
T("chat detection: a customer who is already in the group makes no second order, however late he writes", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        local r0 = { name = "Grouped", sender = "Grouped", msg = "first", time = GetTime() - 5000, stamp = time() - 5000, status = "grouped" }
        table.insert(LP.requests, 1, r0)
        LP.OnChat("CHAT_MSG_WHISPER", "ich suche einen Schurken, der meine Kiste öffnen kann", "Grouped", true)
        local n = 0
        for _, r in ipairs(LP.requests) do if r.name == "Grouped" then n = n + 1 end end
        eq(n, 1, "still one order for him")
        eq(r0.status, "grouped", "and he stays grouped")
    end)
    LP.recentMsgs = was
end)
T("chat detection: a box link from someone who did not ask for a rogue is no request", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE, "Seller", true)
        falsy(LP.FindRequest("Seller"), "a lone link is no request")
        LP.OnChat("CHAT_MSG_CHANNEL", "Lf Rogue for", "Asker", true)
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE, "SomeoneElse", true)
        falsy(LP.FindRequest("SomeoneElse"), "another player's link does not use the asker's message")
    end)
    LP.recentMsgs = was
end)
T("chat detection: an advertisement before a box link does not open the follow-up", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        LP.OnChat("CHAT_MSG_CHANNEL", "Rogue offering lockbox opening", "Adder", true)
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE, "Adder", true)
        falsy(LP.FindRequest("Adder"), "no request from an advertiser")
    end)
    LP.recentMsgs = was
end)

T("split messages: the earlier part only counts for 5 seconds", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        LP.recentMsgs["late"] = { { text = "Lf Rogue for", t = GetTime() - 6 } }
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE, "Late", true)
        falsy(LP.FindRequest("Late"), "too late (6 s)")
        LP.recentMsgs["intime"] = { { text = "Lf Rogue for", t = GetTime() - 3 } }
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE, "InTime", true)
        truthy(LP.FindRequest("InTime"), "in time (3 s)")
    end)
    LP.recentMsgs = was
end)
T("split messages: the parts are used up by the request", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        LP.OnChat("CHAT_MSG_CHANNEL", "Lf Rogue for", "Once", true)
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE, "Once", true)
        truthy(LP.recentMsgs["once"] == nil, "nothing is left over after the request")
    end)
    LP.recentMsgs = was
end)
T("split messages: three parts in any order become one request", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        local function Say(who, ...) for _, m in ipairs({ ... }) do LP.OnChat("CHAT_MSG_CHANNEL", m, who, true) end end
        Say("Drei1", "LF rogue", "for", LINK_STRONG_DE)
        truthy(LP.FindRequest("Drei1"), "'LF rogue', 'for', link")
        Say("Drei2", LINK_STRONG_DE, "LF rogue")
        truthy(LP.FindRequest("Drei2"), "the link first, then 'LF rogue'")
        Say("Drei3", "LF", "rogue", LINK_STRONG_DE)
        truthy(LP.FindRequest("Drei3"), "'LF', 'rogue', link: every word on its own line")
        Say("Drei4", "need", "a rogue", "to open", "my lockbox")
        truthy(LP.FindRequest("Drei4"), "four short parts")
        Say("Drei6", "LF", "chest", "open it")
        truthy(LP.FindRequest("Drei6"), "three parts that only work TOGETHER: 'LF' + 'chest' + 'open it'")
        Say("Drei5", "Kann", "ein Schurke", "meine Kiste", "aufmachen?")
        truthy(LP.FindRequest("Drei5"), "four German parts")
        eq(LP.FindRequest("Drei1").req, 125, "the skill comes from the link in the third part")
    end)
    LP.recentMsgs = was
end)
T("split messages: unrelated or vetoed parts do not become a request", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        local function Say(who, ...) for _, m in ipairs({ ... }) do LP.OnChat("CHAT_MSG_CHANNEL", m, who, true) end end
        Say("Veto1", "LF rogue", "WTS", LINK_STRONG_DE)
        falsy(LP.FindRequest("Veto1"), "a sale word between the parts vetoes the combination")
        Say("Veto2", "Rogue offering", LINK_STRONG_DE)
        falsy(LP.FindRequest("Veto2"), "an offer word vetoes it")
        Say("Veto3", "hello everyone", "how are you", "nice weather")
        falsy(LP.FindRequest("Veto3"), "chatter is no request")
        Say("Veto4", "can someone help me", "with this", LINK_STRONG_DE)
        falsy(LP.FindRequest("Veto4"), "a general question and a link is no request")
        Say("Veto5", "LF", "rogue", "lf dps", "for brd")
        falsy(LP.FindRequest("Veto5"), "a group search")
    end)
    LP.recentMsgs = was
end)
T("split messages: only a few parts are kept per player and chatter is not stored", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        for i = 1, 8 do LP.OnChat("CHAT_MSG_CHANNEL", "LF rogue", "Spammer", true) end
        local list = LP.recentMsgs["spammer"]
        truthy(list == nil or #list <= 4, "at most 4 parts are kept (or the repeated question already became a request)")
        LP.OnChat("CHAT_MSG_CHANNEL", "good morning everyone", "Plauderer", true)
        eq(LP.recentMsgs["plauderer"], nil, "a message without any signal is not stored")
    end)
    LP.recentMsgs = was
end)
T("split messages: old parts of players who stopped writing are forgotten", function()
    local was = LP.recentMsgs
    LP.recentMsgs = { alt = { { text = "LF rogue", t = GetTime() - 30 } } }
    Sandbox(nil, function()
        LP.OnChat("CHAT_MSG_CHANNEL", "LF rogue", "Neu", true)
        eq(LP.recentMsgs["alt"], nil, "the old entry is removed")
        truthy(LP.recentMsgs["neu"] ~= nil, "the new one is kept")
    end)
    LP.recentMsgs = was
end)

-- 7) Real chat: switched-off channels and advertisements (moved here from Tests.lua) --------------------------------------------------------
T("real chat: a switched-off channel is ignored (names as the game sends them), whispers never", function()
    local f = LP.db.finder
    local was = f.readOff
    f.readOff = nil
    local TRADE, GENERAL, SERVICES = "2. Trade - German 33", "1. General - Stormwind City", "4. Services"
    truthy(LP.ChatAllowed("CHAT_MSG_CHANNEL", TRADE), "trade on by default")
    LP.SetReadChannel("trade", false)
    falsy(LP.ChatAllowed("CHAT_MSG_CHANNEL", TRADE), "trade switched off (channel string)")
    falsy(LP.ChatAllowed("CHAT_MSG_CHANNEL", TRADE, "Trade"), "trade switched off (base name)")
    truthy(LP.ChatAllowed("CHAT_MSG_CHANNEL", GENERAL), "general still on")
    truthy(LP.ChatAllowed("CHAT_MSG_CHANNEL", SERVICES), "services still on")
    truthy(LP.ChatAllowed("CHAT_MSG_WHISPER"), "whispers are always read")
    LP.SetReadChannel("general", false)
    LP.SetReadChannel("say", false)
    LP.SetReadChannel("yell", false)
    falsy(LP.ChatAllowed("CHAT_MSG_CHANNEL", GENERAL), "general switched off")
    falsy(LP.ChatAllowed("CHAT_MSG_SAY"), "say switched off")
    falsy(LP.ChatAllowed("CHAT_MSG_YELL"), "yell switched off")
    truthy(LP.ChatAllowed("CHAT_MSG_WHISPER"), "whispers still read with everything off")
    f.readOff = was
end)
T("real chat: an advertisement of another rogue creates no request and is logged", function()
    local db = LP.db
    local wasDebug, n = db.debug, #LP.requests
    db.debug = true   -- the log is only written in test mode
    local ok, err = pcall(function()
        local before = #LP.debugLog
        LP.lastDebugKey = nil
        LP.OnChat("CHAT_MSG_CHANNEL", "Rogue 300 lockpicking, PM me for lockboxes", "Adrogue-Realm", true)
        eq(#LP.requests, n, "no request created")
        local found = false
        for i = before + 1, #LP.debugLog do
            if tostring(LP.debugLog[i]):find("ignored as an advertisement of another rogue", 1, true) then found = true end
        end
        truthy(found, "the ignored advertisement is in the log")
    end)
    db.debug = wasDebug
    if not ok then error(err, 0) end
end)

-- 8) Guild chat can be read (listed in the "Listen in" menu, on by default like every other source) ---------------------------------------------
T("guild chat: it is a source with its own key and is read by default", function()
    eq(LP.ChatSourceKey("CHAT_MSG_GUILD"), "guild", "key")
    local f = LP.db.finder
    local was = f.readOff
    f.readOff = nil
    truthy(LP.ReadChannelOn("guild"), "on by default")
    truthy(LP.ChatAllowed("CHAT_MSG_GUILD"), "allowed by default")
    f.readOff = was
end)
T("guild chat: it can be switched off and on without touching the other sources", function()
    local f = LP.db.finder
    local was = f.readOff
    f.readOff = nil
    LP.SetReadChannel("guild", false)
    falsy(LP.ChatAllowed("CHAT_MSG_GUILD"), "guild switched off")
    truthy(LP.ChatAllowed("CHAT_MSG_SAY"), "say still on")
    truthy(LP.ChatAllowed("CHAT_MSG_YELL"), "yell still on")
    truthy(LP.ChatAllowed("CHAT_MSG_CHANNEL", "2. Trade - City"), "channels still on")
    truthy(LP.ChatAllowed("CHAT_MSG_WHISPER"), "whispers still on")
    LP.SetReadChannel("guild", true)
    truthy(LP.ChatAllowed("CHAT_MSG_GUILD"), "guild on again")
    eq(f.readOff.guild, nil, "no leftover entry")
    f.readOff = was
end)
T("guild chat: a request from a guild member becomes a request, an advertisement does not", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        LP.OnChat("CHAT_MSG_GUILD", "LF rogue to open my lockbox", "Gildenfreund", true)
        truthy(LP.FindRequest("Gildenfreund"), "request from the guild")
        LP.OnChat("CHAT_MSG_GUILD", "Rogue here, lockpicking 300, tips welcome", "Gildenwerber", true)
        falsy(LP.FindRequest("Gildenwerber"), "advertisement in guild chat")
    end)
    LP.recentMsgs = was
end)
T("guild chat: the menu lists it next to say and yell", function()
    local en, de = LP.Both("Guild")
    truthy(de == "Gilde", "German name")
    truthy(en == "Guild", "English name")
end)

-- 9) The menus only list what the character really has; announcing in guild chat ----------------------------------------------------
local function WithGame(mocks, fn)   -- replace calls into the game (LP.Game fields) for one call; always restore them. NEVER touch a game global.
    local saved = {}
    for name, v in pairs(mocks) do saved[name] = LP.Game[name] LP.Game[name] = v end
    local ok, err = pcall(fn)
    for name in pairs(mocks) do LP.Game[name] = saved[name] end
    if not ok then error(err, 0) end
end
local function keys(list) local t = {} for _, e in ipairs(list) do t[#t + 1] = e.key end return table.concat(t, ",") end
T("boxes: a recount whose timer got lost does not block the next ones", function()
    local keepBoxes, keepHigh = LP.boxes, LP.boxesTooHigh
    local timers, keepAfter, now = {}, LP.After, 1e9   -- far later than any earlier request, which may still be pending
    LP.After = function(_, fn) timers[#timers + 1] = fn end
    local ok, err = pcall(function()
        WithGame({ Time = function() return now end }, function()
            LP.RefreshBoxes()
            LP.RefreshBoxes()
            assert(#timers == 1, "a second request while one is waiting is not scheduled again (got " .. #timers .. ")")
            now = now + 10   -- the timer never came due
            LP.RefreshBoxes()
            assert(#timers == 2, "a recount that never ran must not block the next one (got " .. #timers .. ")")
        end)
    end)
    LP.After = keepAfter
    for _, fn in ipairs(timers) do pcall(fn) end   -- let the pending ones run so the state is clean
    LP.boxes, LP.boxesTooHigh = keepBoxes, keepHigh
    if not ok then error(err, 0) end
end)
T("guide: Map button data goes through LP.Game and never sends anything", function()
    local opened, pinned
    WithGame({ OpenMap = function(id) opened = id return true end,
               SetWaypoint = function(id, x, y) pinned = { id, x, y } return true end }, function()
        local sp = LP.GUIDE[4].spots[1]
        truthy(LP.Game.OpenMap(sp.zone) and LP.Game.SetWaypoint(sp.zone, sp.x, sp.y), "stubs used")
        eq(opened, 1427, "Searing Gorge map")
        eq(pinned[2], 42.0, "x")
    end)
    eq(LP.Game.SetWaypoint(nil, 1, 1), false, "no zone: no pin")
end)
T("guide: the hint that your level limits your skill shows only on the stage where your skill is", function()
    local before = _G.PickyFrame
    local wasShown = before and before:IsShown()
    local tab = LP.UITab()
    local pos = LP.db.ui and LP.db.ui.winPos
    local keepSkill, keepBase = LP.skill, LP.skillBase
    local function HasHint()
        for _, t in ipairs(LP.GuideCallouts()) do if t == LP.L["Your level limits your skill. Reach level %d to raise it further."]:format(21) then return true end end
        return false
    end
    local ok, err = pcall(function()
        LP.skill, LP.skillBase = 100, 100   -- level 20 allows 100: held back, and 100 is in stage 1 (1 - 110)
        WithGame({ UnitLevel = function() return 20 end }, function()
            LP.OpenGuide(nil)
            truthy(HasHint(), "on the stage of your skill")
            LP.OpenGuide(2)
            falsy(HasHint(), "not on the next stage")
            LP.OpenGuide(5)
            falsy(HasHint(), "not on the list of all boxes")
            LP.OpenGuide(1)
            truthy(HasHint(), "the stage of your skill picked by hand")
        end)
    end)
    LP.skill, LP.skillBase = keepSkill, keepBase
    local win = _G.PickyFrame
    LP.UITab(tab)
    if win and not wasShown then win:Hide() end
    if LP.db.ui then LP.db.ui.winPos = pos end
    if not ok then error(err, 0) end
end)
T("guide: the guide page builds and fills without errors", function()
    -- the window is the user's: leave it open or closed, and on the tab it was on (the self tests run from the Developer tab)
    local before = _G.PickyFrame
    local wasShown = before and before:IsShown()
    local tab = LP.UITab()
    local pos = LP.db.ui and LP.db.ui.winPos
    local ok, err = pcall(function()
        -- every render walks the bags and asks the game for icons, so keep it to the three that matter: places (own faction), all boxes, and
        -- places again with a client that has no icons, no map names and a different faction
        LP.OpenGuide(4)
        LP.OpenGuide(5)
        WithGame({ Faction = function() return "Horde" end, ItemIcon = function() return nil end, MapName = function() return nil end }, function()
            LP.OpenGuide(1)
        end)
    end)
    local win = _G.PickyFrame
    LP.UITab(tab)
    if win and not wasShown then win:Hide() end
    if LP.db.ui then LP.db.ui.winPos = pos end
    if not ok then error(err, 0) end
end)
T("menus: the guild is only listed inside a guild", function()
    WithGame({ IsInGuild = function() return false end, GetChannelList = function() return 1, "General - City", false, 2, "Trade - City", false end }, function()
        eq(keys(LP.ListenSources()), "say,yell,general,trade", "listen list without a guild")
        eq(keys(LP.AdvertiseSources()), "general,trade,yell", "advertise list without a guild (yell is always there)")
    end)
    WithGame({ IsInGuild = function() return true end, GetChannelList = function() return 1, "General - City", false, 2, "Trade - City", false end }, function()
        eq(keys(LP.ListenSources()), "say,yell,guild,general,trade", "listen list in a guild")
        eq(keys(LP.AdvertiseSources()), "general,trade,guild,yell", "advertise list in a guild")
    end)
end)
T("menus: only the channels that are really joined are listed", function()
    WithGame({ IsInGuild = function() return false end, GetChannelList = function() return end }, function()
        eq(keys(LP.ListenSources()), "say,yell", "no channel joined: only say and yell")
        eq(keys(LP.AdvertiseSources()), "yell", "no channel joined: only yelling is left")
    end)
    WithGame({ IsInGuild = function() return false end, GetChannelList = function() return 2, "Trade - City", false, 5, "Services", false end }, function()
        eq(keys(LP.AdvertiseSources()), "trade,services,yell", "exactly the joined channels, and yell")
    end)
end)
T("announce in guild chat: only by own choice, never by default", function()
    local ad = LP.db.ad
    local was, wasSeeded = ad.channels, ad.channelsSeeded
    ad.channels = nil
    falsy(LP.AdGuildOn(), "not part of the default")
    ad.channels = { trade = true }
    falsy(LP.AdGuildOn(), "not ticked")
    LP.SetAdChannel("guild", true)
    truthy(LP.AdGuildOn(), "ticked")
    truthy(LP.AdSourceOn("guild"), "the menu shows it ticked")
    LP.SetAdChannel("guild", false)
    falsy(LP.AdGuildOn(), "unticked")
    ad.channels, ad.channelsSeeded = was, wasSeeded
end)
T("announce by yelling: only by own choice, never by default", function()
    local ad = LP.db.ad
    local was, wasSeeded = ad.channels, ad.channelsSeeded
    ad.channels = nil
    falsy(LP.AdYellOn(), "not part of the default")
    ad.channels = { trade = true }
    falsy(LP.AdYellOn(), "not ticked")
    LP.SetAdChannel("yell", true)
    truthy(LP.AdYellOn(), "ticked")
    truthy(LP.AdSourceOn("yell"), "the menu shows it ticked")
    truthy(ad.channels.trade, "the other choices stay")
    LP.SetAdChannel("yell", false)
    falsy(LP.AdYellOn(), "unticked")
    ad.channels, ad.channelsSeeded = was, wasSeeded
end)
T("announce by yelling: Announce yells (simulated), and not when yell is not ticked", function()
    local db = LP.db
    local ad = db.ad
    local keep = { ch = ad.channels, last = LP.lastAd, debug = db.debug, dry = LP.forceDry, yell = LP.SendYell, chan = LP.SendChannel }
    local yells, posts = 0, 0
    LP.SendYell = function() yells = yells + 1 return true end
    LP.SendChannel = function() posts = posts + 1 return true end
    local ok, err = pcall(function()
        ad.channels = { yell = true }
        LP.lastAd = nil
        db.debug, LP.forceDry = true, true
        WithGame({ IsInGuild = function() return false end, GetChannelList = function() return 2, "Trade - City", false end }, function()
            eq(LP.PostAd(true), "dry", "yell is ticked: counted as an announcement")
            eq(yells, 1, "yell is ticked: yelled")
            eq(posts, 0, "and no channel is used")
            ad.channels = { trade = true }
            LP.lastAd = nil
            LP.PostAd(true)
            eq(yells, 1, "yell is not ticked: not yelled")
            eq(posts, 1, "the trade channel is used")
        end)
    end)
    LP.SendYell, LP.SendChannel = keep.yell, keep.chan
    ad.channels, LP.lastAd, db.debug, LP.forceDry = keep.ch, keep.last, keep.debug, keep.dry
    if not ok then error(err, 0) end
end)
T("announce in guild chat: Announce posts into the guild (simulated) only inside a guild", function()
    local db = LP.db
    local ad = db.ad
    local keep = { ch = ad.channels, last = LP.lastAd, debug = db.debug, dry = LP.forceDry }
    local function posted()
        local before = #LP.debugLog
        LP.lastAd = nil
        LP.lastDebugKey = nil
        LP.PostAd(false)
        for i = before + 1, #LP.debugLog do
            if tostring(LP.debugLog[i]):find("would post to guild chat", 1, true) then return true end
        end
        return false
    end
    local ok, err = pcall(function()
        db.debug, LP.forceDry = true, true   -- nothing is sent, the log shows what would happen
        ad.channels = { guild = true }
        WithGame({ IsInGuild = function() return true end, GetChannelList = function() return end }, function()
            truthy(posted(), "in a guild: would post to guild chat")
        end)
        WithGame({ IsInGuild = function() return false end, GetChannelList = function() return end }, function()
            falsy(posted(), "without a guild: nothing is posted")
        end)
        ad.channels = { trade = true }
        WithGame({ IsInGuild = function() return true end, GetChannelList = function() return end }, function()
            falsy(posted(), "guild not ticked: nothing is posted to the guild")
        end)
    end)
    ad.channels, LP.lastAd, db.debug, LP.forceDry = keep.ch, keep.last, keep.debug, keep.dry
    if not ok then error(err, 0) end
end)

-- 10) Rules that were not pinned down yet (found by the mutation test, tools/mutate.py) ------------------------------------------------------
T("follow-up: a box message that is itself an advertisement does not finish the request", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        LP.OnChat("CHAT_MSG_CHANNEL", "Lf Rogue for", "Mixer", true)
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE .. " tips appreciated", "Mixer", true)
        falsy(LP.FindRequest("Mixer"), "the second message is an advertisement")
    end)
    LP.recentMsgs = was
end)
T("follow-up: only asking for a ROGUE opens the follow-up (not any question)", function()
    local was = LP.recentMsgs
    LP.recentMsgs = {}
    Sandbox(nil, function()
        LP.OnChat("CHAT_MSG_CHANNEL", "can someone help me", "Helper", true)
        LP.OnChat("CHAT_MSG_CHANNEL", LINK_STRONG_DE, "Helper", true)
        falsy(LP.FindRequest("Helper"), "a general question plus a box link is no request")
    end)
    LP.recentMsgs = was
end)
T("announce: not twice within 60 seconds", function()
    local db = LP.db
    local ad = db.ad
    local keep = { ch = ad.channels, seeded = ad.channelsSeeded, last = LP.lastAd, sent = LP.adSent, debug = db.debug, dry = LP.forceDry }
    local function posted()
        local before = #LP.debugLog
        LP.lastDebugKey = nil
        LP.PostAd(false)
        for i = before + 1, #LP.debugLog do
            if tostring(LP.debugLog[i]):find("would post to guild chat", 1, true) then return true end
        end
        return false
    end
    local ok, err = pcall(function()
        db.debug, LP.forceDry = true, true
        ad.channels = { guild = true }
        WithGame({ IsInGuild = function() return true end, GetChannelList = function() return end }, function()
            LP.adSent = { guild = GetTime() - 10 }
            falsy(posted(), "10 seconds after the last announcement: nothing is posted")
            LP.adSent = { guild = GetTime() - 61 }
            truthy(posted(), "61 seconds after: posted (simulated)")
            LP.adSent = {}
            truthy(posted(), "no announcement before: posted (simulated)")
        end)
    end)
    ad.channels, ad.channelsSeeded, LP.lastAd, db.debug, LP.forceDry = keep.ch, keep.seeded, keep.last, keep.debug, keep.dry
    LP.adSent = keep.sent
    if not ok then error(err, 0) end
end)
T("decide: exactly enough skill is enough, one point less is not", function()
    Sandbox(nil, function()
        LP.skill = 225
        local r = LP.SimulateChat("need rogue for thorium lockbox", false)
        truthy(r, "request created")
        eq(r.req, 225, "the box needs 225")
        eq(r.status, "invited", "skill 225 for a box that needs 225")
        LP.pending = nil
        LP.skill = 224
        local r2 = LP.SimulateChat("need rogue for thorium lockbox", false)
        eq(r2.status, "toohigh", "skill 224 for a box that needs 225")
    end)
end)
T("skill: the estimate is level x 5, at most 300", function()
    local db = LP.db
    local keep = { known = LP.PickLockKnown, rogue = LP.IsRogue, list = LP.ReadSkillList, base = db.skillBase, ts = LP.Game.TradeSkillInfo }
    local ok, err = pcall(function()
        LP.Game.TradeSkillInfo = function() return nil end
        LP.IsRogue = function() return true end
        LP.ReadSkillList = function() return nil end
        db.skillBase = nil
        LP.PickLockKnown = function() return true end   -- known, but the list gives nothing: estimate
        WithGame({ UnitLevel = function() return 40 end }, function()
            LP.RefreshSkill()
            eq(LP.skillBase, 200, "level 40")
            truthy(LP.skillEstimated, "marked as an estimate")
        end)
        WithGame({ UnitLevel = function() return 70 end }, function()
            LP.RefreshSkill()
            eq(LP.skillBase, 300, "never more than 300")
        end)
        WithGame({ UnitLevel = function() return 1 end }, function()
            LP.RefreshSkill()
            eq(LP.skillBase, 5, "level 1")
        end)
    end)
    LP.PickLockKnown, LP.IsRogue, LP.ReadSkillList, db.skillBase, LP.Game.TradeSkillInfo = keep.known, keep.rogue, keep.list, keep.base, keep.ts
    LP.RefreshSkill()
    if not ok then error(err, 0) end
end)
T("defaults: the safe starting values of a new installation", function()
    local f = LP.defaults.finder
    eq(f.enabled, false, "duty is off")
    eq(f.autoInvite, false, "no automatic invites")
    eq(f.inviteUnknown, false, "no invites without a named box")
    eq(f.onlyWhenFree, false, "several customers are allowed")
    eq(f.autoLeave, false, "no automatic leaving")
    eq(f.leaveDelay, 5, "wait before leaving")
    eq(f.cooldown, 180, "cooldown for the same player")
    eq(LP.defaults.debug, false, "test mode is off")
    eq(LP.defaults.dev, false, "developer tab is hidden")
end)

-- 11) Statistics and thanks in REAL operation (not a dry run). Everything that would be sent is caught instead. ---------------------------------
local function Real(fn)
    -- real mode: no test mode, no dry run; whispers, invites, channel posts, leaving and timers are replaced, so nothing is ever sent
    local db = LP.db
    local sent = { invites = {}, whispers = {}, posts = 0, leaves = 0 }
    local keep = { Invite = LP.Invite, Whisper = LP.Whisper, SendChannel = LP.SendChannel, SendGuild = LP.SendGuild, Leave = LP.Leave, After = LP.After,
        debug = db.debug, dry = LP.forceDry, sim = LP.partnerSim }
    LP.Invite = function(n) sent.invites[#sent.invites + 1] = n end
    LP.Whisper = function(n, t) sent.whispers[#sent.whispers + 1] = { name = n, text = t } end
    LP.SendChannel = function() sent.posts = sent.posts + 1 return true end
    LP.SendGuild = function() sent.posts = sent.posts + 1 return true end
    LP.Leave = function() sent.leaves = sent.leaves + 1 end
    LP.After = function() end
    db.debug, LP.forceDry, LP.partnerSim = false, false, nil
    local ok, err = pcall(fn, sent)
    LP.Invite, LP.Whisper, LP.SendChannel, LP.SendGuild, LP.Leave, LP.After = keep.Invite, keep.Whisper, keep.SendChannel, keep.SendGuild, keep.Leave, keep.After
    db.debug, LP.forceDry, LP.partnerSim = keep.debug, keep.dry, keep.sim
    if not ok then error(err, 0) end
end
local function Request(name, status, extra)
    local r = { name = name, sender = name, status = status, msg = "x", time = GetTime() }
    if extra then for k, v in pairs(extra) do r[k] = v end end
    return r
end
T("statistics: an invite is counted in real operation, not in a dry run", function()
    Sandbox(nil, function(db)
        local r = Request("Kunde", "new", { req = 1 })
        LP.forceDry = true
        local before = db.stats.invited
        LP.TryInvite(r)
        eq(db.stats.invited, before, "dry run: not counted")
        LP.pending = nil
        Real(function(sent)
            local r2 = Request("Kunde2", "new", { req = 1 })
            LP.TryInvite(r2)
            eq(db.stats.invited, before + 1, "real: counted once")
            eq(#sent.invites, 1, "the invite was 'sent' (caught)")
            eq(sent.invites[1], "Kunde2", "to the right player")
            eq(r2.status, "invited", "status")
        end)
    end)
end)
T("statistics: a picked box is counted in real operation, not in a simulation", function()
    Sandbox(nil, function(db)
        Real(function()
            local before = db.stats.picked
            LP.OnPickSuccess(true)
            eq(db.stats.picked, before, "simulated: not counted")
            LP.OnPickSuccess(false)
            eq(db.stats.picked, before + 1, "real: counted once")
            LP.OnPickSuccess(false)
            eq(db.stats.picked, before + 2, "real: counted again")
        end)
    end)
end)
T("statistics: tips add up and are never counted for a simulation", function()
    Sandbox(nil, function(db)
        Real(function()
            local before = db.stats.tips
            LP.HandleTip("Geber", 2500, true)
            eq(db.stats.tips, before, "simulated: not counted")
            LP.HandleTip("Geber", 2500, false)
            LP.HandleTip("Geber", 100, false)
            eq(db.stats.tips, before + 2600, "real: summed")
        end)
    end)
end)
T("thanks: one thank-you per order, only with a tip, only when switched on; counted in the statistics", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks = true
            local before = db.stats.thanked
            local r = Request("Dankbar", "done", { tipTotal = 500 })
            LP.SendThanks(r)
            eq(db.stats.thanked, before + 1, "counted")
            eq(#sent.whispers, 1, "one whisper")
            truthy(r.thanked, "marked as thanked")
            LP.SendThanks(r)
            eq(#sent.whispers, 1, "never twice")
            eq(db.stats.thanked, before + 1, "not counted twice")
            local noTip = Request("OhneTrinkgeld", "done", { tipTotal = 0 })
            LP.SendThanks(noTip)
            eq(#sent.whispers, 1, "no tip: no thanks")
            db.finder.thanks = false
            local off = Request("Aus", "done", { tipTotal = 900 })
            LP.SendThanks(off)
            eq(#sent.whispers, 1, "thanks switched off: no whisper")
            eq(db.stats.thanked, before + 1, "and not counted")
        end)
    end)
end)
T("thanks: a tip from someone outside the group is thanked at once and counted on the order", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks = true
            local before = db.stats.thanked
            LP.requests[#LP.requests + 1] = Request("Passant", "done", { tipTotal = 0 })
            LP.HandleTip("Passant", 700, false)
            eq(#sent.whispers, 1, "thanked at once")
            eq(db.stats.thanked, before + 1, "counted")
            eq(LP.FindRequest("Passant").tipTotal, 700, "tip is on the order")
        end)
    end)
end)
T("thanks: with thanks switched off the tip still lands on the order and in the statistics", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks = false
            local before = db.stats.tips
            LP.requests[#LP.requests + 1] = Request("Stumm", "done", { tipTotal = 100 })
            LP.HandleTip("Stumm", 400, false)
            eq(#sent.whispers, 0, "no whisper")
            eq(LP.FindRequest("Stumm").tipTotal, 500, "tip added to the order")
            eq(db.stats.tips, before + 400, "and to the statistics")
        end)
    end)
end)
T("state: only waiting requests can be invited, the oldest first", function()
    Sandbox(nil, function()
        LP.requests = {
            Request("neu2", "new"), Request("zuhoch", "toohigh"), Request("fertig", "done"), Request("eingeladen", "invited"),
            Request("zeit", "timeout"), Request("neu1", "manual"),
        }   -- newest first, like the real list
        eq(LP.NextInvitable().name, "neu1", "the oldest waiting request")
        LP.requests = { Request("zuhoch", "toohigh"), Request("fertig", "done"), Request("eingeladen", "invited"), Request("zeit", "timeout") }
        eq(LP.NextInvitable(), nil, "nobody who can be invited")
    end)
end)

-- 12) Toast (the small popup): what it shows, when it goes away, what a click does ----------------------------------------------------------
local TOAST = LP.Toast
local function ToastFrame() return _G.PickyToast end
local function Field(f, k) return rawget(f, k) end
local function ToastText(f) return f.title:GetText(), f.line:GetText(), f.hint:GetText() end
T("toast: a pushed toast shows its texts and is replaced by the next one", function()
    TOAST.Push({ key = "a", title = "One", line = "first", hint = "h1" })
    local f = ToastFrame()
    truthy(f:IsShown(), "shown")
    local ti, li, hi = ToastText(f)
    eq(ti, "One", "title"); eq(li, "first", "line"); eq(hi, "h1", "hint")
    TOAST.Push({ key = "b", title = "Two", line = "second" })
    eq(Field(f, "key"), "b", "the newest wins")
    eq(f.title:GetText(), "Two", "title replaced")
    eq(f.hint:GetText() or "", "", "missing hint is cleared")   -- the game answers nil for an empty text
    TOAST.Dismiss()
    falsy(f:IsShown(), "dismissed")
    eq(Field(f, "key"), nil, "state cleared")
end)
T("toast: DismissKey only closes a toast whose key starts with the prefix", function()
    TOAST.Push({ key = "trade:Anna", title = "t" })
    TOAST.DismissKey("req:")
    truthy(ToastFrame():IsShown(), "other prefix: stays")
    TOAST.DismissKey("trade:")
    falsy(ToastFrame():IsShown(), "same prefix: closed")
end)
T("toast: DismissRequest only closes the toast of that player", function()
    TOAST.Push({ key = "req:Anna", reqName = "Anna", title = "t" })
    TOAST.DismissRequest("Berta")
    truthy(ToastFrame():IsShown(), "another player: stays")
    TOAST.DismissRequest("Anna")
    falsy(ToastFrame():IsShown(), "same player: closed")
end)
T("toast: a toast with maxAge goes away on its own once it is too old", function()
    TOAST.Push({ key = "old", title = "t", maxAge = 10 })
    local f = ToastFrame()
    f.shownAt = GetTime() - 11
    TOAST.OnUpdate()
    falsy(f:IsShown(), "expired")
end)
T("toast: a young toast stays, and an invalid one goes", function()
    TOAST.Push({ key = "young", title = "t", maxAge = 10 })
    local f = ToastFrame()
    f.shownAt = GetTime() - 5
    TOAST.OnUpdate()
    truthy(f:IsShown(), "young: stays")
    TOAST.Dismiss()
    local valid = true
    TOAST.Push({ key = "v", title = "t", valid = function() return valid end })
    valid = false
    TOAST.OnUpdate()
    falsy(f:IsShown(), "no longer valid: closed")
end)
T("toast: a click runs the action once and closes the toast", function()
    local n = 0
    TOAST.Push({ key = "c", title = "t", onClick = function() n = n + 1 end })
    local f = ToastFrame()
    f:GetScript("OnClick")(f)
    eq(n, 1, "action ran")
    falsy(f:IsShown(), "closed")
end)
T("toast: request toasts per status", function()
    Sandbox(nil, function()
        local function Show(status)
            local r = Request("Kunde", status, { req = 70 })
            LP.requests = { r }
            TOAST.Request(r)
            return r
        end
        Show("new")
        local f = ToastFrame()
        eq(f.hint:GetText(), LP.L["Click: invite"], "new: click invites")
        truthy(Field(f, "onClick"), "new: has an action")
        Show("queued")
        eq(f.hint:GetText(), LP.L["Waiting - click: invite now"], "queued")
        Show("invited")
        eq(f.hint:GetText(), LP.L["Will be invited automatically"], "invited")
        eq(Field(f, "onClick"), nil, "invited: no action")
        eq(Field(f, "maxAge"), 60, "invited: limited age")
        Show("grouped")
        eq(Field(f, "maxAge"), 8, "grouped: limited age")
        TOAST.Dismiss()
        Show("toohigh")
        falsy(f:IsShown(), "too high: no popup")
        Show("new")
        eq(Field(f, "reqName"), "Kunde", "knows its player")
        LP.requests = {}
        TOAST.OnUpdate()
        falsy(f:IsShown(), "gone from the list: toast closes")
        TOAST.Dismiss()
    end)
end)
T("toast: the trade pop-up only leaves the group when nobody else is in it", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks = true
            LP.InGroup = function() return true end
            local r = Request("Kunde", "grouped", { tipTotal = 5000 })
            LP.requests = { r }
            LP.partner = "Kunde"
            LP.GroupCount = function() return 2 end
            TOAST.Trade("Kunde", 5000)
            eq(ToastFrame().hint:GetText(), LP.L["Click: thank & leave group"], "alone with the customer: thank and leave")
            TOAST.Dismiss()
            TOAST.Trade("Kunde", 0)
            r.tipTotal = 0
            TOAST.Dismiss()
            TOAST.Trade("Kunde", 0)
            eq(ToastFrame().hint:GetText(), LP.L["Click: leave group"], "no tip: leave")
            TOAST.Dismiss()
            r.tipTotal = 5000
            LP.GroupCount = function() return 3 end
            TOAST.Trade("Kunde", 5000)
            eq(ToastFrame().hint:GetText(), LP.L["Click: thank"], "others in the group: only thank")
            Field(ToastFrame(), "onClick")()
            eq(sent.leaves, 0, "a click does not leave the group")
            eq(#sent.whispers, 1, "but thanks the customer")
            TOAST.Dismiss()
            r.thanked = true
            TOAST.Trade("Kunde", 5000)
            eq(ToastFrame().hint:GetText(), LP.L["Click: close"], "others in the group, already thanked: only close")
            TOAST.Dismiss()
            LP.GroupCount = function() return 2 end
            Field((function() TOAST.Trade("Kunde", 0) return ToastFrame() end)(), "onClick")()
            eq(sent.leaves, 1, "alone with the customer: the click leaves")
            TOAST.Dismiss()
        end)
    end)
end)
T("toast: the trade pop-up offers a thank-you for a trade without a tip when there is a text for it", function()
    local keepNoTip = LP.db.finder.thanksNoTipText
    local ok, err = pcall(Sandbox, nil, function(db)
        db.finder.thanks = true
        db.finder.thanksNoTipText = "NOTIP"
        LP.InGroup = function() return true end
        LP.GroupCount = function() return 3 end   -- others in the group: the hint says what a click does
        local r = Request("Anna", "grouped", { tipTotal = 0, boxes = 1 })
        LP.requests = { r }
        LP.partner = "Anna"
        TOAST.Trade("Anna", 0)
        eq(ToastFrame().hint:GetText(), LP.L["Click: thank"], "a box without a tip: a thank-you is offered")
        TOAST.Dismiss()
        db.finder.thanksNoTipText = ""
        TOAST.Trade("Anna", 0)
        eq(ToastFrame().hint:GetText(), LP.L["Click: close"], "no text for it: nothing to thank")
        TOAST.Dismiss()
        db.finder.thanksNoTipText = "NOTIP"
        r.boxes = 0
        TOAST.Trade("Anna", 0)
        eq(ToastFrame().hint:GetText(), LP.L["Click: close"], "no box either: nothing to thank")
        TOAST.Dismiss()
    end)
    LP.db.finder.thanksNoTipText = keepNoTip
    if not ok then error(err, 0) end
end)
T("toast: a tip from the customer in the group becomes the trade toast", function()
    Sandbox(nil, function()
        local keep = LP.partner
        LP.partner = "Kunde"
        TOAST.Tip("Kunde", 500)
        truthy(Field(ToastFrame(), "key"):find("trade:", 1, true) == 1, "trade toast")
        LP.partner = nil
        TOAST.Tip("Fremder", 500, "later")
        eq(ToastFrame().title:GetText(), LP.L["Tip"], "plain tip toast")
        eq(ToastFrame().hint:GetText(), LP.L["Thank-you follows when you leave"], "hint 'later'")
        LP.partner = keep
        TOAST.Dismiss()
    end)
end)

-- 13) Pick.lua: which box is locked (the click area decision), the grace period after a pick --------------------------------------------------------
-- Everything goes through LP.Game (item id, locked state, clock). Item IDs that are new on every run keep the addon's caches from carrying over.
local function PickWorld(items, locks, fn)   -- items[bag..":"..slot] = id, locks[...] = true/false/nil; returns the clock and a call counter to the test
    local w = { now = 1000, calls = 0 }
    WithGame({
        Time = function() return w.now end,
        ContainerItemID = function(bag, slot) return items[bag .. ":" .. slot] end,
        SlotLocked = function(bag, slot) w.calls = w.calls + 1 return locks[bag .. ":" .. slot] end,
    }, function() fn(w) end)
end
local freshN = 0
local function FreshID() freshN = freshN + 1 return math.floor(GetTime() * 1000) * 1000 + freshN end   -- never repeats, not even within one clock tick
T("pick: a locked known box is reported with its required skill", function()
    PickWorld({ ["90:1"] = 4634 }, { ["90:1"] = true }, function()
        local locked, req = LP.IsLockedItem(90, 1)
        eq(locked, true, "locked")
        eq(req, 70, "Iron Lockbox needs 70")
    end)
end)
T("pick: an open box and an unreadable slot are not locked", function()
    PickWorld({ ["90:1"] = 4634, ["90:2"] = 4634, ["90:3"] = nil }, { ["90:1"] = false, ["90:2"] = nil }, function()
        falsy(LP.IsLockedItem(90, 1), "open box")
        falsy(LP.IsLockedItem(90, 2), "tooltip not readable yet")
        falsy(LP.IsLockedItem(90, 3), "empty slot")
    end)
end)
T("pick: a box just picked counts as open for 3 seconds, then it is looked at again", function()
    PickWorld({ ["90:15"] = 4634 }, { ["90:15"] = true }, function(w)
        LP.MarkPicked(90, 15)
        truthy(LP.RecentlyPicked(90, 15), "just now")
        falsy(LP.IsLockedItem(90, 15), "locked tooltip is ignored right after the pick")
        w.now = w.now + 2.9
        truthy(LP.RecentlyPicked(90, 15), "2.9 s")
        w.now = w.now + 0.2
        falsy(LP.RecentlyPicked(90, 15), "3.1 s: over")
        truthy(LP.IsLockedItem(90, 15), "and the box is checked again")
    end)
end)
T("pick: an unknown item without a lock is not looked at again for 30 seconds", function()
    local id = FreshID()
    PickWorld({ ["90:20"] = id }, { ["90:20"] = false }, function(w)
        falsy(LP.IsLockedItem(90, 20), "first look")
        eq(w.calls, 1, "tooltip read once")
        falsy(LP.IsLockedItem(90, 20), "second look")
        eq(w.calls, 1, "answered from the cache")
        w.now = w.now + 29
        LP.IsLockedItem(90, 20)
        eq(w.calls, 1, "29 s: still cached")
        w.now = w.now + 2
        LP.IsLockedItem(90, 20)
        eq(w.calls, 2, "31 s: read again")
    end)
end)
T("pick: an unknown item that showed 'Locked' once is always read again, and has no skill requirement", function()
    local id = FreshID()
    local locks = { ["90:21"] = true }
    PickWorld({ ["90:21"] = id }, locks, function(w)
        local locked, req = LP.IsLockedItem(90, 21)
        eq(locked, true, "locked")
        eq(req, nil, "no known requirement")
        locks["90:21"] = false
        falsy(LP.IsLockedItem(90, 21), "picked now")
        locks["90:21"] = true
        truthy(LP.IsLockedItem(90, 21), "a second box of the same kind is read at once (no 30 s wait)")
    end)
end)
T("pick: a known box is read every time, never cached as 'no lock'", function()
    local locks = { ["90:22"] = false }
    PickWorld({ ["90:22"] = 4634 }, locks, function(w)
        falsy(LP.IsLockedItem(90, 22), "open")
        locks["90:22"] = true
        truthy(LP.IsLockedItem(90, 22), "locked at once")
    end)
end)
T("pick: an unknown item whose tooltip is not readable yet is not cached as 'no lock'", function()
    local id = FreshID()
    local locks = { ["90:40"] = nil }
    PickWorld({ ["90:40"] = id }, locks, function()
        falsy(LP.IsLockedItem(90, 40), "not readable")
        locks["90:40"] = true
        truthy(LP.IsLockedItem(90, 40), "readable a moment later: seen at once")
    end)
end)

-- 14) The box list (minimap badge) ------------------------------------------------------------------------------------------------------
local function BoxWorld(items, locks, skill, fn, openBoxes)   -- items["bag:slot"] = id, locks["bag:slot"] = true/false/nil
    local keepSkill, keepEst, keepOpen = LP.Skill, LP.skillEstimated, LP.db.pick.openBoxes
    LP.Skill = function() return skill end
    LP.skillEstimated = false
    if openBoxes == nil then openBoxes = true end   -- most box list tests are about the full list: open boxes included
    LP.db.pick.openBoxes = openBoxes
    local ok, err = pcall(function()
        PickWorld(items, locks, function(w)
            WithGame({ BagSlots = function(bag) return bag == 0 and 8 or 0 end }, function() fn(w) end)
        end)
    end)
    LP.Skill, LP.skillEstimated, LP.db.pick.openBoxes = keepSkill, keepEst, keepOpen
    if not ok then error(err, 0) end
end
T("box list: open boxes first, then the highest skill you can pick, boxes that are too high only counted", function()
    BoxWorld({ ["0:1"] = 4634, ["0:2"] = 4637, ["0:3"] = 4636, ["0:4"] = 4638, ["0:5"] = 2589, ["0:6"] = 4633 },
        { ["0:1"] = true, ["0:2"] = true, ["0:3"] = true, ["0:4"] = true, ["0:5"] = true, ["0:6"] = false }, 150, function()
        local list, high = LP.BoxList()
        eq(#list, 3, "the open heavy bronze box, and iron and 125 that can be picked; cloth is no box")
        eq(high, 2, "175 and 225 need more than 150")
        eq(list[1].action, "open", "the open box comes first")
        eq(list[1].slot, 6, "and it is the right one")
        eq(list[2].req, 125, "then the highest skill that can be picked")
        eq(list[3].req, 70, "then lower")
    end)
end)
T("box list: by default the box button only picks, boxes that are already open are left out", function()
    eq(LP.defaults.pick.openBoxes, false, "default: off")
    local items = { ["0:1"] = 4634, ["0:2"] = 4637, ["0:3"] = 4636 }
    local locks = { ["0:1"] = true, ["0:2"] = false, ["0:3"] = true }
    BoxWorld(items, locks, 300, function()
        local list = LP.BoxList()
        eq(#list, 2, "two locked boxes, the open one is not listed")
        for _, e in ipairs(list) do eq(e.action, "pick", "only picking") end
    end, false)
    BoxWorld(items, locks, 300, function()
        local list = LP.BoxList()
        eq(#list, 3, "with the setting on the open box is listed too")
        eq(list[1].action, "open", "first")
    end, true)
end)
T("box list: unreadable tooltips are skipped, and a just-picked box counts as open", function()
    BoxWorld({ ["0:7"] = 4634, ["0:8"] = 4634 }, { ["0:7"] = nil, ["0:8"] = true }, 300, function()
        local list = LP.BoxList()
        eq(#list, 1, "the unreadable slot is skipped")
        LP.MarkPicked(0, 8)
        list = LP.BoxList()
        eq(list[1].action, "open", "just picked: open")
    end)
end)
T("box list: with an estimated skill every locked box is offered", function()
    BoxWorld({ ["0:1"] = 4638 }, { ["0:1"] = true }, 10, function()
        eq(#LP.BoxList(), 0, "skill 10 is not enough for 225")
        local keep = LP.skillEstimated
        LP.skillEstimated = true
        local list = LP.BoxList()
        LP.skillEstimated = keep
        eq(#list, 1, "estimated skill: offered")
    end)
end)
T("box list: a box needing exactly your skill is offered", function()
    BoxWorld({ ["0:3"] = 4636 }, { ["0:3"] = true }, 125, function()
        eq(#LP.BoxList(), 1, "skill 125, box needs 125")
    end)
    BoxWorld({ ["0:3"] = 4636 }, { ["0:3"] = true }, 124, function()
        eq(#LP.BoxList(), 0, "skill 124 is one short")
    end)
end)

-- 15) Floating secure buttons: they hang on UIParent and follow a placeholder in the window ---------------------------------------------------------
local function WithFloater(fn)   -- a secure button and a placeholder frame (as the test slots have); runs fn(button); the button is released afterwards
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(36, 36)
    holder:SetPoint("CENTER")
    local b = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    b:SetSize(36, 36)
    LP.Float(b, holder)
    local ok, err = pcall(fn, b)
    b.wanted = false
    LP.SyncFloaters()
    if not ok then error(err, 0) end
end
-- 15) The box button itself: what one click is set up to do ----------------------------------------------------------------------------------------
local function WithBoxButton(boxes, fn)   -- builds the window if needed (and puts it back as it was), sets LP.boxes, runs fn(button); restores everything
    local before = _G.PickyFrame
    local wasShown = before and before:IsShown()
    local tab = LP.UITab()
    local pos = LP.db.ui and LP.db.ui.winPos
    local keepBoxes, keepHigh, keepTarget = LP.boxes, LP.boxesTooHigh, LP.lastPickTarget
    local ok, err = pcall(function()
        LP.ShowUI()
        LP.boxes, LP.boxesTooHigh = boxes, 0
        LP.ApplyBoxButton()
        fn(_G.PickyBoxButton)
    end)
    LP.boxes, LP.boxesTooHigh, LP.lastPickTarget = keepBoxes, keepHigh, keepTarget
    LP.ApplyBoxButton()
    LP.UITab(tab)
    local win = _G.PickyFrame
    if win and not wasShown then win:Hide() end
    if LP.db.ui then LP.db.ui.winPos = pos end
    if not ok then error(err, 0) end
end
T("box button: a locked box is set up for Pick Lock on exactly that slot", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        eq(b:GetAttribute("type"), "spell", "type")
        eq(b:GetAttribute("spell"), LP.PickName(), "spell")
        eq(b:GetAttribute("target-bag"), 2, "bag")
        eq(b:GetAttribute("target-slot"), 5, "slot")
        eq(b:GetAttribute("macrotext"), nil, "no macro")
        truthy(b.glow:IsShown(), "ring is on")
    end)
end)
T("box button: an open box is set up to be used, and the pick attributes are gone", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        LP.boxes = { { bag = 1, slot = 3, id = 4634, action = "open", req = 70 } }
        LP.ApplyBoxButton()
        eq(b:GetAttribute("type"), "macro", "type")
        eq(b:GetAttribute("macrotext"), "/use 1 3", "macro")
        eq(b:GetAttribute("spell"), nil, "spell cleared")
        eq(b:GetAttribute("target-bag"), nil, "bag cleared")
        eq(b:GetAttribute("target-slot"), nil, "slot cleared")
        LP.boxes = { { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }
        LP.ApplyBoxButton()
        eq(b:GetAttribute("type"), "spell", "and back to picking")
        eq(b:GetAttribute("macrotext"), nil, "macro cleared")
    end)
end)
T("box button: it floats over a placeholder in the window and is not a child of the window", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        truthy(b.holder, "has a placeholder in the window")
        truthy(b.holder ~= b, "placeholder is another frame")
        truthy(b:GetParent() == UIParent, "the secure button hangs on UIParent")
        truthy(b.holder:GetParent() == _G.PickyFrame, "the placeholder is in the window")
    end)
end)
-- Protected (secure) frames must stay out of the window: a protected child makes the window protected, and Blizzard's own code is then
-- blocked in combat ("PickyFrame:Hide()", "SetPassThroughButtons"). These run in the game too, against the real frames.
local function Ancestors(f)
    local list, n = {}, 0
    local p = f.GetParent and f:GetParent()
    while p and n < 20 do list[#list + 1] = p p = p.GetParent and p:GetParent() n = n + 1 end
    return list
end
T("protection: the window itself is not protected, and no secure frame is its descendant", function()
    local before = _G.PickyFrame
    local wasShown = before and before:IsShown()
    local tab = LP.UITab()
    local pos = LP.db.ui and LP.db.ui.winPos
    local ok, err = pcall(function()
        LP.ShowUI()
        local win = _G.PickyFrame
        truthy(win, "window exists")
        falsy(win:IsProtected(), "the window is protected (a secure child hangs in it)")
        local f = _G.PickyOverlay
        if f then
            for _, a in ipairs(Ancestors(f)) do truthy(a ~= win, "the click area is a descendant of the window") end
            truthy(f:GetParent() == UIParent, "the click area does not hang on UIParent")
        end
        local bb = _G.PickyBoxButton
        if bb then
            for _, a in ipairs(Ancestors(bb)) do truthy(a ~= win, "the box button is a descendant of the window") end
            truthy(bb:GetParent() == UIParent, "the box button does not hang on UIParent")
        end
    end)
    LP.UITab(tab)
    local win = _G.PickyFrame
    if win and not wasShown then win:Hide() end
    if LP.db.ui then LP.db.ui.winPos = pos end
    if not ok then error(err, 0) end
end)
-- ===== The click area on a box in the bags (regressions of 1.2.0 - 1.2.3: it came back over picked boxes and swallowed right-clicks) =====
local function FireEvent(event, ...)
    local f = LP.frame
    LP.Dispatch(event, ...)
end
local focusSeq = 987000   -- items that are no known box: the lock decision then only depends on SlotLocked; a new id per test (the lock check remembers ids)
local function FakeFocus(bag, slot)   -- a bag slot button as the game gives it to the hover check (a plain table: the check only calls these methods)
    local f = { visible = true }
    function f:IsVisible() return self.visible end
    function f:GetBagID() return bag end
    function f:GetID() return slot end
    function f:GetName() return "FakeBagButton" .. bag .. "_" .. slot end
    function f:GetParent() return UIParent end
    function f:GetRect() return 100, 200, 37, 37 end
    function f:GetEffectiveScale() return 1 end
    function f:GetFrameLevel() return 3 end
    return f
end
local function WithArea(state, fn)   -- state.locked: what the client says about the slot; runs fn(focus, area); always leaves the area hidden
    local area = LP.Overlay
    local saved = { LP.Game.ContainerItemID, LP.Game.SlotLocked }
    focusSeq = focusSeq + 1
    local id = focusSeq
    LP.ClearRecentPicks()
    LP.Game.ContainerItemID = function() return id end
    LP.Game.SlotLocked = function() return state.locked end
    local ok, err = pcall(function() fn(FakeFocus(2, 5), area) end)
    LP.Game.ContainerItemID, LP.Game.SlotLocked = saved[1], saved[2]
    LP.ClearRecentPicks()
    area:Hide()
    area.bag, area.slot, area.isTrade, area.target = nil, nil, nil, nil
    if not ok then error(err, 0) end
end
local function Tick(area) area:GetScript("OnUpdate")(area, 0.5) end   -- one pass of the area's own check
T("click area: a locked box gets it, set up for Pick Lock on exactly that slot, hanging on UIParent and not on the bag button", function()
    WithArea({ locked = true }, function(focus, area)
        LP.CheckOverlayRaw(focus)
        truthy(area:IsShown(), "shown")
        eq(area:GetAttribute("type"), "spell", "type")
        eq(area:GetAttribute("spell"), LP.PickName(), "spell")
        eq(area:GetAttribute("target-bag"), 2, "bag")
        eq(area:GetAttribute("target-slot"), 5, "slot")
        truthy(area.target == focus, "remembers what it covers")
        truthy(area:GetParent() == UIParent, "parent is UIParent")
    end)
end)
T("scenario: hover a box, the fight starts, move the mouse around, move the box: the area stays on its slot, nothing is asked, afterwards it follows", function()
    WithArea({ locked = true }, function(focus, area)
        LP.CheckOverlayRaw(focus)
        truthy(area:IsShown() and area.bag == 2 and area.slot == 5, "area over slot 2/5 before the fight")
        local asked, other = 0, FakeFocus(3, 7)
        WithGame({ InCombat = function() return true end, MouseFocus = function() asked = asked + 1 return other end }, function()
            -- the mouse enters the area in combat: it still shows its tooltip (the slot below it cannot)
            area:GetScript("OnEnter")(area)
            truthy(LP.Tip():GetOwner() == area, "no tooltip over the area in combat")
            -- an item tooltip elsewhere (the game's hook calls this): nothing is asked, the area does not move
            LP.CheckOverlayAtMouse()
            Tick(area)
            eq(asked, 0, "the mouse focus was asked in combat")
            truthy(area.bag == 2 and area.slot == 5, "the area moved in combat")
            truthy(area:IsShown(), "the area was hidden in combat (impossible)")
        end)
        -- the fight is over: the same call now looks at the mouse again
        WithGame({ MouseFocus = function() asked = asked + 1 return other end }, function() LP.CheckOverlayAtMouse() end)
        truthy(asked >= 1, "the mouse focus is not asked after the fight")
    end)
end)
T("click area: a box that is not locked (already picked, or no box at all) gets none", function()
    WithArea({ locked = false }, function(focus, area)
        LP.CheckOverlayRaw(focus)
        falsy(area:IsShown(), "shown over an open box")
    end)
end)
T("click area: it goes away by itself once the box is no longer locked", function()
    local st = { locked = true }
    WithArea(st, function(focus, area)
        LP.CheckOverlayRaw(focus)
        truthy(area:IsShown(), "shown")
        Tick(area)
        truthy(area:IsShown(), "stays while the box is locked")
        st.locked = false
        Tick(area)
        falsy(area:IsShown(), "gone after the box was picked")
    end)
end)
T("click area: it goes away by itself when the frame under it is hidden (bag closed)", function()
    WithArea({ locked = true }, function(focus, area)
        LP.CheckOverlayRaw(focus)
        focus.visible = false
        Tick(area)
        falsy(area:IsShown(), "still there over a closed bag")
    end)
end)
T("click area: it goes away when the slot is empty", function()
    local area = LP.Overlay
    WithArea({ locked = true }, function(focus)
        LP.CheckOverlayRaw(focus)
        LP.Game.ContainerItemID = function() return nil end
        Tick(area)
        falsy(area:IsShown(), "still there over an empty slot")
    end)
end)
T("click area: in combat nothing is set and nothing is hidden (a protected frame cannot be changed)", function()
    local st = { locked = true }
    WithArea(st, function(focus, area)
        LP.CheckOverlayRaw(focus)
        local keep = LP.Game.InCombat
        LP.Game.InCombat = function() return true end
        local ok, err = pcall(function()
            Sandbox(nil, function() FireEvent("MERCHANT_SHOW") end)   -- an event that hides the area outside combat
            truthy(area:IsShown(), "hidden in combat")
            area:Hide()
            LP.CheckOverlayRaw(focus)
            falsy(area:IsShown(), "shown in combat")
        end)
        LP.Game.InCombat = keep
        if not ok then error(err, 0) end
        area:Show()
        Sandbox(nil, function() FireEvent("MERCHANT_SHOW") end)
        falsy(area:IsShown(), "the event does not hide it outside combat")
    end)
end)
T("click area: a trade slot area goes away when the slot is no longer locked", function()
    WithArea({ locked = true }, function(focus, area)
        area:Show()
        area.isTrade, area.target = true, focus   -- no trade window in the test: the slot counts as not locked
        Tick(area)
        falsy(area:IsShown(), "still there over a trade slot that is not locked")
    end)
end)
T("click area: right after a successful pick it is hidden at once and the box counts as picked", function()
    local keepTarget = LP.lastPickTarget   -- in the game a real click may have left one: put it back
    local ok, err = pcall(function()
        Sandbox(nil, function()
            WithArea({ locked = true }, function(focus, area)
                LP.CheckOverlayRaw(focus)
                truthy(area:IsShown(), "shown")
                LP.lastPickTarget = { bag = 2, slot = 5, t = GetTime() }
                FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", LP.PICK_SPELL_ID)
                falsy(area:IsShown(), "still shown after the success")
                truthy(LP.RecentlyPicked(2, 5), "not marked as picked")
                LP.CheckOverlayRaw(focus)
                falsy(area:IsShown(), "came back during the grace period")
            end)
        end)
    end)
    LP.lastPickTarget = keepTarget
    if not ok then error(err, 0) end
end)
T("click area: the tooltip hint 'Right-click to pick' is only for a box that is still locked", function()
    local keep = LP.db.pick.hint
    local ok, err = pcall(function()
        local st = { locked = true }
        LP.db.pick.hint = true
        WithArea(st, function(focus, area)
            LP.CheckOverlayRaw(focus)
            truthy(LP.OverlayTooltipHint(area), "a locked box gets no hint")
            st.locked = false
            falsy(LP.OverlayTooltipHint(area), "a picked box still gets the hint")
        end)
        LP.db.pick.hint = false
        WithArea({ locked = true }, function(focus, area)
            LP.CheckOverlayRaw(focus)
            falsy(LP.OverlayTooltipHint(area), "the hint setting is ignored")
        end)
    end)
    LP.db.pick.hint = keep
    if not ok then error(err, 0) end
end)

T("floating button: follows its placeholder (hidden placeholder = hidden and invisible button)", function()
    WithFloater(function(b)
        b.holder:Show()
        LP.SyncFloaters()
        truthy(b:IsShown(), "button not shown with its placeholder")
        eq(b:GetAlpha(), 1, "alpha")
        b.holder:Hide()
        LP.SyncFloaters()
        falsy(b:IsShown(), "button still shown with the window closed")
        eq(b:GetAlpha(), 0, "alpha")
        b.holder:Show()
        LP.SyncFloaters()
        truthy(b:IsShown(), "does not come back")
    end)
end)
T("floating button: in combat it cannot be hidden, so it is made invisible; afterwards it is hidden", function()
    WithFloater(function(b)
        b.holder:Show()
        LP.SyncFloaters()
        local keep = LP.Game.InCombat
        LP.Game.InCombat = function() return true end
        local ok, err = pcall(function()
            b.holder:Hide()
            LP.SyncFloaters()
            eq(b:GetAlpha(), 0, "visible in combat although the window is closed")
            truthy(b:IsShown(), "hidden in combat (a protected frame cannot be)")
        end)
        LP.Game.InCombat = keep
        if not ok then error(err, 0) end
        LP.SyncFloaters()
        falsy(b:IsShown(), "after combat it is still shown")
    end)
end)
T("floating button: if the game shows it by itself (OnShow) while nothing wants it, it is hidden again", function()
    WithFloater(function(b)
        b.holder:Hide()
        LP.SyncFloaters()
        b:Show()   -- what the visibility state driver used to do about once a second
        b:GetScript("OnShow")(b)
        falsy(b:IsShown(), "stays shown over a closed window")
        eq(b:GetAlpha(), 0, "alpha")
    end)
end)
T("floating button: it is placed over the placeholder, outside the window", function()
    WithFloater(function(b)
        b.holder:Show()
        b.placed = nil
        LP.SyncFloaters()
        truthy(b.placed and b.placed.w > 0 and math.abs(b.placed.w - b.placed.h) < 0.01, "size of the placeholder")
        truthy(b:GetParent() == UIParent, "parent")
    end)
end)

T("box button: without boxes it does nothing and the ring is off", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        LP.boxes = {}
        LP.ApplyBoxButton()
        eq(b:GetAttribute("type"), nil, "no action")
        falsy(b.glow:IsShown(), "ring is off")
        eq(b.count:GetText() or "", "", "no number")
    end)
end)
T("box button: the number is the count of all boxes, shown from two on", function()
    local one = { bag = 1, slot = 1, id = 4634, action = "pick", req = 70 }
    WithBoxButton({ one }, function(b)
        eq(b.count:GetText() or "", "", "one box: no number")
        LP.boxes = { one, { bag = 1, slot = 2, id = 4634, action = "open", req = 70 }, { bag = 1, slot = 3, id = 4634, action = "pick", req = 70 } }
        LP.ApplyBoxButton()
        eq(b.count:GetText(), "3", "three boxes")
    end)
end)
-- A number the client marks as secret: any comparison or arithmetic on it is an error from tainted code. The metamethods count such attempts.
local function SecretNumbers(hits)   -- one shared metatable: Lua 5.1 only calls __lt/__le when both sides have the same function
    local mt = { __lt = function() hits.n = hits.n + 1 return false end, __le = function() hits.n = hits.n + 1 return false end,
        __sub = function() hits.n = hits.n + 1 return 0 end }
    return setmetatable({}, mt), setmetatable({}, mt)
end
local function CooldownSpy(b, fn)   -- counts what the swipe is told; puts the button's own methods back
    local calls, oldSet, oldClear = { n = 0 }, rawget(b.cd, "SetCooldown"), rawget(b.cd, "Clear")
    b.cd.SetCooldown = function() calls.n = calls.n + 1 end
    b.cd.Clear = function() calls.n = calls.n + 1 end
    local ok, err = pcall(fn, calls)
    b.cd.SetCooldown, b.cd.Clear = oldSet, oldClear
    if not ok then error(err, 0) end
end
T("box button: secret cast times are never compared and leave the swipe alone", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        local hits = { n = 0 }
        local s1, s2 = SecretNumbers(hits)
        CooldownSpy(b, function(calls)
            WithGame({ CastTimes = function() return s1, s2 end, PickCooldown = function() return 0, 0 end,
                IsSecret = function(v) return v == s1 or v == s2 end }, function() LP.ApplyBoxButton() end)
            eq(hits.n, 0, "a secret cast time was compared")
            eq(calls.n, 0, "the swipe was changed from secret values")
        end)
    end)
end)
T("box button: a secret spell cooldown is never compared and leaves the swipe alone", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        local hits = { n = 0 }
        local s1, s2 = SecretNumbers(hits)
        CooldownSpy(b, function(calls)
            -- "number > table" cannot be counted in Lua 5.1 (no shared metamethod), so also check that the value was asked about
            local asked = 0
            WithGame({ CastTimes = function() return nil end, PickCooldown = function() return s1, s2 end,
                IsSecret = function(v) if v == s1 or v == s2 then asked = asked + 1 end return v == s1 or v == s2 end }, function() LP.ApplyBoxButton() end)
            truthy(asked > 0, "the cooldown values were never checked for being secret")
            eq(hits.n, 0, "a secret cooldown was compared")
            eq(calls.n, 0, "the swipe was changed from secret values")
        end)
    end)
end)
T("box button: readable cast times still drive the swipe", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        CooldownSpy(b, function(calls)
            WithGame({ CastTimes = function() return 10, 12 end, PickCooldown = function() return 0, 0 end }, function() LP.ApplyBoxButton() end)
            eq(calls.n, 1, "the swipe is set once")
        end)
    end)
end)
-- ===== In combat Picky does nothing with the mouse or tooltips (no mouse focus query, no tooltip changes). =====
local function CountMouse(inCombat, fn)
    local n = 0
    WithGame({ InCombat = function() return inCombat end, MouseFocus = function() n = n + 1 return nil end }, fn)
    return n
end
T("combat: the tooltip/mouse check does not ask for the mouse focus", function()
    eq(CountMouse(true, function() LP.CheckOverlayAtMouse() end), 0, "mouse focus asked in combat")
end)
T("combat: outside combat the same check asks for the mouse focus (the guard is not always on)", function()
    truthy(CountMouse(false, function() LP.CheckOverlayAtMouse() end) >= 1, "mouse focus not asked outside combat")
end)
T("combat: the tooltip refresh does not ask for the mouse focus", function()
    eq(CountMouse(true, function() LP.RefreshTooltip() end), 0, "mouse focus asked in combat")
end)
T("tooltip refresh never calls the game's UpdateTooltip or OnEnter of a button under the mouse (action bar buttons look like bag slots)", function()
    local called = 0
    local parent = { GetID = function() return 3 end }
    local btn = { GetID = function() return 12 end, GetParent = function() return parent end,
        UpdateTooltip = function() called = called + 1 end,
        GetScript = function() return function() called = called + 1 end end }
    WithGame({ InCombat = function() return false end, MouseFocus = function() return btn end }, function() LP.RefreshTooltip() end)
    eq(called, 0, "the game's own tooltip code was run from Picky")
end)
T("combat: the hover inspection does not ask for the mouse focus", function()
    eq(CountMouse(true, function() LP.InspectHover() end), 0, "mouse focus asked in combat")
end)
T("combat: a click area that is already over a slot keeps its tooltip (the slot below it cannot show one)", function()
    local ov = LP.Overlay
    local keepB, keepS = ov.bag, ov.slot
    ov.bag, ov.slot = 1, 1
    local ok, err = pcall(function()
        WithGame({ InCombat = function() return true end }, function()
            ov:GetScript("OnEnter")(ov)
            truthy(LP.Tip():GetOwner() == ov, "no tooltip over a slot that has a click area")
            ov:GetScript("OnLeave")(ov)
        end)
    end)
    ov.bag, ov.slot = keepB, keepS
    if not ok then error(err, 0) end
end)
T("combat: the box button does not touch the tooltip when entered", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        local before = LP.Tip():GetOwner()
        WithGame({ InCombat = function() return true end }, function() b:GetScript("OnEnter")(b) end)
        truthy(LP.Tip():GetOwner() == before, "the tooltip got a new owner in combat")
    end)
end)
T("combat: no Picky frame of its own builds a tooltip when the mouse enters it (tabs, minimap button, box button)", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        local frames = { b, _G.PickyMinimap }
        for _, t in pairs(LP.TabFrames()) do frames[#frames + 1] = t end
        truthy(#frames >= 3, "frames to check")
        for i, f in ipairs(frames) do
            local fn = f.GetScript and f:GetScript("OnEnter")
            if fn then
                local before = LP.Tip():GetOwner()
                WithGame({ InCombat = function() return true end }, function() fn(f) end)
                truthy(LP.Tip():GetOwner() == before, "frame " .. i .. " built a tooltip in combat")
            end
        end
    end)
end)
T("combat: the game's tab template has its own OnEnter: it does not run in combat, and runs outside", function()
    local called = 0
    local tab = CreateFrame("Frame")
    tab:SetScript("OnEnter", function() called = called + 1 end)   -- stands in for the template's handler
    LP.GuardTabTooltip(tab)
    WithGame({ InCombat = function() return true end }, function() tab:GetScript("OnEnter")(tab) end)
    eq(called, 0, "the template's OnEnter ran in combat")
    tab:GetScript("OnEnter")(tab)
    eq(called, 1, "the template's OnEnter does not run outside combat")
end)
-- Firing a game event into Picky (the same way the game does)
local function FireStart(spellId)
    local f = LP.frame
    LP.Dispatch("UNIT_SPELLCAST_START", "player", "cast-1", spellId)
end
T("pick start: the target is noticed from the Picky button under the mouse, an open box or no mouse over it is not", function()
    local keepTarget, keepAt = LP.lastPickTarget, LP.lastClickAt
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        local over = false
        b.IsMouseOver = function() return over end
        b.IsShown = function() return true end
        LP.lastPickTarget = nil
        FireStart(LP.PICK_SPELL_ID)
        eq(LP.lastPickTarget, nil, "mouse not over the button: something was remembered")
        over = true
        FireStart(LP.PICK_SPELL_ID + 1)
        eq(LP.lastPickTarget, nil, "another spell was remembered")
        FireStart(LP.PICK_SPELL_ID)
        truthy(LP.lastPickTarget and LP.lastPickTarget.bag == 2 and LP.lastPickTarget.slot == 5, "target remembered")
        LP.boxes = { { bag = 1, slot = 3, id = 4634, action = "open", req = 70 } }
        LP.ApplyBoxButton()
        LP.lastPickTarget = nil
        FireStart(LP.PICK_SPELL_ID)
        eq(LP.lastPickTarget, nil, "open: nothing remembered")
        b.IsMouseOver, b.IsShown = nil, nil
    end)
    LP.lastPickTarget, LP.lastClickAt = keepTarget, keepAt
end)
T("pick start: in combat nothing is remembered and the mouse is not asked", function()
    local keepTarget, keepAt = LP.lastPickTarget, LP.lastClickAt
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        local asked = 0
        b.IsMouseOver = function() asked = asked + 1 return true end
        b.IsShown = function() return true end
        LP.lastPickTarget = nil
        WithGame({ InCombat = function() return true end }, function() FireStart(LP.PICK_SPELL_ID) end)
        eq(LP.lastPickTarget, nil, "remembered in combat")
        eq(asked, 0, "the mouse was asked in combat")
        b.IsMouseOver, b.IsShown = nil, nil
    end)
    LP.lastPickTarget, LP.lastClickAt = keepTarget, keepAt
end)
T("pick start: a secret spell id is checked before it is compared", function()
    local keepTarget = LP.lastPickTarget
    LP.lastPickTarget = nil
    local secret, asked = {}, 0
    WithGame({ IsSecret = function(v) if v == secret then asked = asked + 1 return true end return false end }, function() FireStart(secret) end)
    truthy(asked >= 2, "IsSecret was not asked by the pick start handler as well (asked " .. asked .. "x)")
    eq(LP.lastPickTarget, nil, "remembered")
    LP.lastPickTarget = keepTarget
end)
T("click hooks: no protected Picky button runs Picky's code in its click (no PreClick or PostClick)", function()
    WithBoxButton({}, function(b)
        eq(b:GetScript("PreClick"), nil, "box button PreClick")
        eq(b:GetScript("PostClick"), nil, "box button PostClick")
    end)
    local o = _G.PickyOverlay
    truthy(o, "click area exists")
    eq(o:GetScript("PreClick"), nil, "click area PreClick")
    eq(o:GetScript("PostClick"), nil, "click area PostClick")
end)
T("global check: tooltip lines the game creates by itself are no change, anything else is", function()
    local before = { A = 1 }
    eq(#LP.GlobalChanges(before, { A = 1, ShoppingTooltip1TextLeft18 = {}, GameTooltipTextRight7 = {}, PickyThing = {} }), 0, "tooltip lines or Picky names counted")
    eq(table.concat(LP.GlobalChanges(before, { A = 1, SomeNewGlobal = true }), ","), "SomeNewGlobal (added)", "new global not found")
    eq(table.concat(LP.GlobalChanges(before, { A = 2 }), ","), "A (changed)", "changed global not found")
    eq(table.concat(LP.GlobalChanges(before, {}), ","), "A (changed)", "removed global not found")
end)
T("box button: it reacts to both mouse buttons", function()
    WithBoxButton({}, function(b)
        local clicks = rawget(b, "__clicks")   -- only the test runner records this; the real game has no way to read it back
        if clicks then truthy(clicks:find("Any", 1, true), "any mouse button") end
    end)
end)

-- ===== Test switches (Developer tab): parts of Picky that can be switched off to find the cause of blocked actions =====
local function WithOff(name, fn)
    local keep = LP.db.off
    LP.db.off = { [name] = true }
    local ok, err = pcall(fn)
    LP.db.off = keep
    if not ok then error(err, 0) end
end
T("test switches: all off by default, each one is reported by name", function()
    local keep = LP.db.off
    LP.db.off = {}
    local ok, err = pcall(function()
        for _, n in ipairs({ "tooltip", "area", "count", "box" }) do falsy(LP.Off(n), n .. " is off by default") end
        eq(#LP.OffList(), 0, "list")
        LP.db.off = { area = true, box = true }
        truthy(LP.Off("area") and LP.Off("box"), "switched on")
        falsy(LP.Off("count"), "count is not on")
        eq(table.concat(LP.OffList(), ","), "area,box", "list")
    end)
    LP.db.off = keep
    if not ok then error(err, 0) end
end)
T("test switches: area off = no click area on a locked box in the bags", function()
    WithOff("area", function()
        WithArea({ locked = true }, function(focus, area)
            LP.CheckOverlayRaw(focus)
            falsy(area:IsShown(), "shown although switched off")
        end)
    end)
end)
T("test switches: count off = no boxes counted (and counted when on)", function()
    local keepBoxes, keepHigh = LP.boxes, LP.boxesTooHigh
    local ok, err = pcall(function()
        BoxWorld({ ["0:1"] = 4634, ["0:2"] = 4636 }, { ["0:1"] = true, ["0:2"] = true }, 100, function()
            LP.RecountBoxes()
            eq(#LP.boxes, 1, "the pickable box is counted when on")
            eq(LP.boxesTooHigh, 1, "the one that needs more skill is counted when on")
            WithOff("count", function() LP.RecountBoxes() end)
            eq(#LP.boxes, 0, "boxes counted although switched off")
            eq(LP.boxesTooHigh, 0, "too-high boxes counted")
        end)
    end)
    LP.boxes, LP.boxesTooHigh = keepBoxes, keepHigh
    if not ok then error(err, 0) end
end)
T("test switches: box off = the box button is not wanted", function()
    WithBoxButton({ { bag = 2, slot = 5, id = 4634, action = "pick", req = 70 } }, function(b)
        LP.ApplyBoxButton()
        truthy(b.wanted, "not wanted when on")
        WithOff("box", function() LP.ApplyBoxButton() end)
        falsy(b.wanted, "wanted although switched off")
    end)
end)
T("test switches: tooltip off = the mouse watch is not wanted at login", function()
    truthy(LP.AreaWatchWanted(), "not wanted by default")
    WithOff("tooltip", function() falsy(LP.AreaWatchWanted(), "wanted although switched off") end)
end)

T("click area: left click and drag go through to the bag button (a pickable box can be moved), only the right button is ours", function()
    local pass = rawget(LP.Overlay, "__pass")   -- only the test runner records this; the real game has no way to read it back
    if pass then
        truthy(pass:find("LeftButton", 1, true), "left button does not pass through: a box cannot be moved or dragged")
        falsy(pass:find("RightButton", 1, true), "the right button must stay with the click area")
    end
    local clicks = rawget(LP.Overlay, "__clicks")
    if clicks then truthy(clicks:find("RightButton", 1, true), "right button") end
end)

-- ===== Secret values: in some situations the client hands out texts and numbers that tainted code cannot read (error "attempt to index local
-- 'msg' (a secret string value ...)", seen on CHAT_MSG_SKILL in 1.2.4). Every handler that reads event data skips such a value. =====
local function WithSecret(fn, only)   -- only: the one value that counts as secret (nil = everything)
    WithGame({ IsSecret = function(v) return only == nil or v == only end }, fn)
end
T("secret values: a secret skill message is skipped (no error, nothing stored)", function()
    Sandbox(nil, function()
        local keep = LP.db.skillBase
        WithSecret(function() FireEvent("CHAT_MSG_SKILL", "Your skill in Lockpicking has increased to 151.") end)
        eq(LP.db.skillBase, keep, "a secret message changed the stored skill")
        LP.db.skillBase = 100
        FireEvent("CHAT_MSG_SKILL", "Your skill in Lockpicking has increased to 151.")
        eq(LP.db.skillBase, 151, "a normal skill message is no longer read")
        LP.db.skillBase = keep
        LP.RefreshSkill()
    end)
end)
T("secret values: a chat message with a secret text, sender or channel makes no request", function()
    Sandbox(nil, function()
        local text, who, chan, base = "LF rogue to open a bronze lockbox pls", "SecretTest-Realm", "2. Handel", "Handel"
        for _, secret in ipairs({ text, who, chan, base }) do
            local n = #LP.requests
            WithSecret(function() LP.OnChat("CHAT_MSG_CHANNEL", text, who, true, chan, base) end, secret)
            eq(#LP.requests, n, "a message with the secret value '" .. secret .. "' became a request")
        end
        local n = #LP.requests
        LP.OnChat("CHAT_MSG_CHANNEL", text, who, true, chan, base)
        truthy(#LP.requests > n, "a normal message is no longer read")
    end)
end)
T("secret values: a secret trade info text is skipped", function()
    Sandbox(nil, function()
        local calls, keep = 0, LP.HandleTradeComplete
        LP.HandleTradeComplete = function() calls = calls + 1 end
        local ok, err = pcall(function()
            local text = _G.ERR_TRADE_COMPLETE
            WithSecret(function() FireEvent("UI_INFO_MESSAGE", 1, text) end)
            eq(calls, 0, "a secret 'trade complete' was read")
            FireEvent("UI_INFO_MESSAGE", 1, text)
            eq(calls, 1, "the normal 'trade complete' is no longer read")
        end)
        LP.HandleTradeComplete = keep
        if not ok then error(err, 0) end
    end)
end)
T("secret values: a secret game error text after a click is skipped", function()
    Sandbox(nil, function()
        local keepDev, keepAt = LP.db.dev, LP.lastClickAt
        LP.db.dev, LP.lastClickAt = true, GetTime()
        local ok, err = pcall(function()
            local n = #LP.devLog
            WithSecret(function() FireEvent("UI_ERROR_MESSAGE", 1, "Invalid target") end)
            eq(#LP.devLog, n, "a secret error text was logged")
            FireEvent("UI_ERROR_MESSAGE", 1, "Invalid target")
            truthy(#LP.devLog > n, "the normal error text is no longer logged")
        end)
        LP.db.dev, LP.lastClickAt = keepDev, keepAt
        if not ok then error(err, 0) end
    end)
end)
T("secret values: secret spell data is skipped", function()
    Sandbox(nil, function()
        WithSecret(function()
            FireEvent("UNIT_SPELLCAST_FAILED", "player", "guid", LP.PICK_SPELL_ID)
        end)
    end)
end)
T("secret values: a secret pick success does not count as a pick", function()
    local keepTarget = LP.lastPickTarget   -- in the game a real click may have left one: put it back
    local ok, err = pcall(function()
        Sandbox(nil, function()
            LP.lastPickTarget = { bag = 2, slot = 5, t = GetTime() }
            LP.ClearRecentPicks()
            WithSecret(function() FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", LP.PICK_SPELL_ID) end)
            falsy(LP.RecentlyPicked(2, 5), "a secret cast was counted")
        end)
    end)
    LP.lastPickTarget = keepTarget
    if not ok then error(err, 0) end
end)


-- Combat sleep: in combat Picky does nothing at all -------------------------------------------------------------------------------
local function FireOn(event, ...)   -- an event through the event frame, with its combat gate (as the game does)
    local f = LP.frame
    f:GetScript("OnEvent")(f, event, ...)
end
local sleepSpy, fightSpy, replaySpy = 0, 0, 0
LP.On("PICKY_TEST_EVENT", function() sleepSpy = sleepSpy + 1 end)             -- events of Picky's own that only these tests use
LP.On("PICKY_TEST_REPLAY", function() replaySpy = replaySpy + 1 end)
LP.On("PLAYER_REGEN_ENABLED", function() fightSpy = fightSpy + 1 end)
local function InFight(fn) WithGame({ InCombat = function() return true end }, fn) end
-- Runs fn(seen) with a recording event frame (nothing real is registered or switched off). Whatever happens: Picky is awake again afterwards,
-- the event frame is as it was, and nothing is read again after the fight (LP.replay is emptied: no real handler may run from a test).
local function WithSleep(fn)
    local f = LP.frame
    local seen = { unreg = 0, reg = {}, unit = {} }
    local o1, o2, o3 = rawget(f, "UnregisterAllEvents"), rawget(f, "RegisterEvent"), rawget(f, "RegisterUnitEvent")
    local keepReplay, keepDeferred, keepSleeping = LP.replay, LP.deferred, LP.sleeping
    f.UnregisterAllEvents = function() seen.unreg = seen.unreg + 1 end
    f.RegisterEvent = function(_, e) seen.reg[e] = true end
    f.RegisterUnitEvent = function(_, e) seen.unit[e] = true end
    LP.replay, LP.deferred = {}, {}
    LP.sleeping = false   -- (the real player may be stealthed, so Picky may really be asleep: the test starts awake)
    -- the tests do not depend on what the real player is doing: not stealthed unless a test says so (the self tests also run in the game)
    local saveStealth = LP.Game.Stealthed
    LP.Game.Stealthed = function() return false end
    local ok, err = pcall(fn, seen)
    LP.Game.Stealthed = saveStealth
    LP.Wake()
    LP.ResetRecentEvents()
    f.UnregisterAllEvents, f.RegisterEvent, f.RegisterUnitEvent = o1, o2, o3
    LP.replay, LP.deferred, LP.sleeping = keepReplay, keepDeferred, keepSleeping
    if not ok then error(err, 0) end
end
T("combat sleep: the fight switches every event off (only seven stay), the end of the fight registers them all again", function()
    WithSleep(function(seen)
        FireOn("PLAYER_REGEN_DISABLED")
        truthy(LP.sleeping, "sleeping")
        eq(seen.unreg, 1, "all events switched off")
        for _, e in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD" }) do
            truthy(seen.reg[e], e .. " stays registered")   -- (a reload in combat still needs its login events)
        end
        local n = 0 for _ in pairs(seen.reg) do n = n + 1 end
        eq(n, 7, "nothing else is registered while asleep")
        seen.reg = {}
        FireOn("PLAYER_REGEN_ENABLED")
        falsy(LP.sleeping, "awake again")
        for _, e in ipairs({ "BAG_UPDATE_DELAYED", "GROUP_ROSTER_UPDATE", "PARTY_INVITE_REQUEST", "PLAYER_REGEN_DISABLED", "PICKY_TEST_EVENT" }) do
            truthy(seen.reg[e], e .. " registered again")
        end
        truthy(seen.unit.UNIT_SPELLCAST_SUCCEEDED, "own spell events are registered for the player only")
        falsy(seen.reg.UNIT_SPELLCAST_SUCCEEDED, "own spell events were registered for every unit")
    end)
end)
T("combat sleep: an event that arrives in combat is ignored and puts Picky to sleep (also a login or reload in the middle of a fight)", function()
    WithSleep(function()
        local before = sleepSpy
        falsy(LP.sleeping, "asleep before")
        InFight(function() FireOn("PICKY_TEST_EVENT") end)
        eq(sleepSpy, before, "the handler ran in combat")
        truthy(LP.sleeping, "an event in combat did not put Picky to sleep")
        LP.Wake()
        FireOn("PICKY_TEST_EVENT")
        eq(sleepSpy, before + 1, "the handler runs outside combat")
    end)
end)
T("combat sleep: the end of the fight gets through even while the lock is still on", function()
    WithSleep(function()
        local before = fightSpy
        InFight(function() FireOn("PLAYER_REGEN_ENABLED") end)
        eq(fightSpy, before + 1, "the end of the fight was not handled")
    end)
end)
T("combat sleep: after the fight what may have changed is read again once", function()
    WithSleep(function()
        LP.replay = { "PICKY_TEST_REPLAY" }
        local before = replaySpy
        FireOn("PLAYER_REGEN_DISABLED")
        eq(replaySpy, before, "read during the fight")
        FireOn("PLAYER_REGEN_ENABLED")
        eq(replaySpy, before + 1, "not read once after the fight")
    end)
    eq(table.concat(LP.replay, ","), "PLAYER_EQUIPMENT_CHANGED,SKILL_LINES_CHANGED,GROUP_ROSTER_UPDATE,BAG_UPDATE_DELAYED", "what is read again")
end)
T("combat sleep: a timer that comes due in combat waits for the end of the fight (at most 200)", function()
    WithSleep(function()
        local ran = 0
        FireOn("PLAYER_REGEN_DISABLED")
        InFight(function()
            LP.TimerDue(function() ran = ran + 1 end)
            for _ = 1, 250 do LP.TimerDue(function() ran = ran + 1 end) end
        end)
        eq(ran, 0, "a timer ran in combat")
        FireOn("PLAYER_REGEN_ENABLED")
        eq(ran, 200, "the waiting timers run after the fight, at most 200")
        LP.TimerDue(function() ran = ran + 1 end)
        eq(ran, 201, "outside combat a timer runs at once")
    end)
end)
T("combat sleep: timers that waited run after the fight even when Picky was not asleep", function()
    WithSleep(function()
        local ran = 0
        InFight(function() LP.TimerDue(function() ran = ran + 1 end) end)
        eq(ran, 0, "ran in combat")
        FireOn("PLAYER_REGEN_ENABLED")
        eq(ran, 1, "a waiting timer hung until the next fight")
    end)
end)
T("announce in one channel: only that one is posted to, and each target pauses on its own", function()
    local db = LP.db
    local ad = db.ad
    local keep = { ch = ad.channels, last = LP.lastAd, sent = LP.adSent, debug = db.debug, dry = LP.forceDry, chan = LP.SendChannel, yell = LP.SendYell, guild = LP.SendGuild }
    local log = {}
    LP.SendChannel = function(_, id) log[#log + 1] = "c" .. id return true end
    LP.SendYell = function() log[#log + 1] = "yell" return true end
    LP.SendGuild = function() log[#log + 1] = "guild" return true end
    local function took() local r = table.concat(log, " ") log = {} return r end
    local ok, err = pcall(function()
        ad.channels = { trade = true }
        LP.lastAd, LP.adSent = nil, {}
        db.debug, LP.forceDry = false, false   -- the senders are stand-ins, nothing leaves the test
        WithGame({ IsInGuild = function() return true end, GetChannelList = function() return 1, "General - City", false, 2, "Trade - City", false end }, function()
            eq(LP.PostAd(true, "general"), "sent", "an unticked channel can be picked")
            eq(took(), "c1", "only that channel")
            eq(LP.AdWait("general"), 60, "it pauses")
            eq(LP.AdWait("trade"), 0, "the other one does not")
            eq(LP.PostAd(true, "general"), nil, "not again within 60 seconds")
            eq(took(), "", "nothing sent")
            eq(LP.PostAd(true, "guild"), "sent", "guild alone")
            eq(took(), "guild", "only the guild")
            eq(LP.PostAd(true, "yell"), "sent", "yell alone")
            eq(took(), "yell", "only the yell")
            ad.channels = { trade = true, general = true }
            eq(LP.PostAd(true), "sent", "Announce posts to what is not pausing")
            eq(took(), "c2", "general still pauses")
            LP.adSent.general = GetTime() - 61
            eq(LP.AdWait("general"), 0, "the pause ends")
            eq(LP.PostAd(true), "sent", "general again")
            eq(took(), "c1", "trade pauses now")
            db.debug, LP.forceDry = true, true
            LP.adSent = {}
            eq(LP.PostAd(true, "trade"), "dry", "test mode")
            eq(LP.AdWait("trade"), 0, "nothing was sent: no pause")
        end)
    end)
    LP.SendChannel, LP.SendYell, LP.SendGuild = keep.chan, keep.yell, keep.guild
    ad.channels, LP.lastAd, LP.adSent, db.debug, LP.forceDry = keep.ch, keep.last, keep.sent, keep.debug, keep.dry
    if not ok then error(err, 0) end
end)
T("popup position: the saved place is used, a damaged one is not", function()
    local ui = LP.db.ui
    local was = ui.toastPos
    local ok, err = pcall(function()
        local function pos() local a, b, x, y = LP.Toast.Position() return a .. " " .. b .. " " .. x .. " " .. y end
        ui.toastPos = nil
        local default = pos()
        truthy(default:find("^BOTTOM BOTTOM 0 "), "default place")
        LP.Toast.SavePosition("TOPLEFT", "TOPLEFT", 12, -34)
        eq(pos(), "TOPLEFT TOPLEFT 12 -34", "saved place")
        for _, bad in ipairs({ "x", {}, { "TOP" }, { "TOP", "TOP", "1", 2 }, { 1, "TOP", 1, 2 }, { "TOP", "TOP", 1 } }) do
            ui.toastPos = bad
            eq(pos(), default, "damaged: default")
        end
    end)
    ui.toastPos = was
    if not ok then error(err, 0) end
end)
T("combat sleep: the Picky window is neither built nor opened in combat, no announcement is sent", function()
    local win = _G.PickyFrame
    local wasShown = win and win:IsShown()
    if win and wasShown then win:Hide() end
    local keepAd = LP.lastAd
    LP.lastAd = nil
    InFight(function()
        LP.ToggleUI() LP.ShowUI() LP.OpenGuide(2)
        LP.PostAd(true)
    end)
    eq(_G.PickyFrame, win, "the window was built in combat")
    if win then falsy(win:IsShown(), "the window was opened in combat") end
    eq(LP.lastAd, nil, "an announcement was sent in combat")
    LP.lastAd = keepAd
    if win and wasShown then win:Show() end
end)
T("combat sleep: duty cannot be switched on or off in combat (minimap, slash command, window)", function()
    local keep = LP.db.finder.enabled
    LP.db.finder.enabled = false
    InFight(function() LP.ToggleDuty(true) end)
    eq(LP.db.finder.enabled, false, "duty was switched in combat")
    LP.db.finder.enabled = keep
end)
T("combat sleep: it counts as a fight when the lock OR the fight state says so", function()
    local no, yes = function() return false end, function() return true end
    WithGame({ InLockdown = no, Fighting = no }, function() eq(LP.Game.InCombat(), false, "neither") end)
    WithGame({ InLockdown = yes, Fighting = no }, function() eq(LP.Game.InCombat(), true, "only the lock") end)
    WithGame({ InLockdown = no, Fighting = yes }, function() eq(LP.Game.InCombat(), true, "only the fight state") end)
end)
T("combat sleep: a window that is open when the fight starts is closed for the fight and opened again after it", function()
    local win = _G.PickyFrame
    local wasShown = win and win:IsShown()
    LP.ShowUI()
    win = _G.PickyFrame
    WithSleep(function()
        truthy(win:IsShown(), "window open before the fight")
        FireOn("PLAYER_REGEN_DISABLED")
        falsy(win:IsShown(), "the window stayed open in the fight")
        truthy(LP.WindowHiddenForFight(), "not remembered")
        FireOn("PLAYER_REGEN_ENABLED")
        truthy(win:IsShown(), "the window did not come back after the fight")
        falsy(LP.WindowHiddenForFight(), "still remembered")
        win:Hide()
        FireOn("PLAYER_REGEN_DISABLED")
        FireOn("PLAYER_REGEN_ENABLED")
        falsy(win:IsShown(), "a window that was closed came back")
    end)
    if not wasShown then win:Hide() end
end)
T("self tests: the window is put back as it was (also after a simulated fight closed it)", function()
    local was = LP.WindowIsShown()
    LP.ShowUI()
    truthy(LP.WindowIsShown(), "open")
    LP.FightHide()   -- as a simulated fight in another test does and does not always undo
    falsy(LP.WindowIsShown(), "closed by the fight")
    truthy(LP.WindowHiddenForFight(), "remembered as closed for the fight")
    LP.RestoreWindow(true)
    truthy(LP.WindowIsShown(), "open again")
    falsy(LP.WindowHiddenForFight(), "no longer remembered")
    LP.RestoreWindow(false)
    falsy(LP.WindowIsShown(), "closed as before")
    LP.RestoreWindow(was)
end)
T("combat sleep: a toast that is showing is dismissed when the fight starts", function()
    local keep, calls = LP.Toast.Dismiss, 0
    LP.Toast.Dismiss = function() calls = calls + 1 end
    local ok, err = pcall(function() WithSleep(function() FireOn("PLAYER_REGEN_DISABLED") end) end)
    LP.Toast.Dismiss = keep
    if not ok then error(err, 0) end
    eq(calls, 1, "the toast was not dismissed")
end)
T("combat sleep: every secure Picky button is under the combat guard (a secure state driver hides it when the fight starts)", function()
    truthy(#LP.pickButtons >= 1, "no pick buttons")
    local guarded = {}
    for _, b in ipairs(LP.guarded) do guarded[b] = true end
    for i, s in ipairs(LP.pickButtons) do truthy(guarded[s.b], "pick button " .. i .. " is not guarded") end
    truthy(LP.GUARD_SNIPPET:find(":Hide()", 1, true), "the snippet hides nothing")
    truthy(LP.GUARD_SNIPPET:find('newstate == "fight"', 1, true), "the snippet does not wait for the fight")
    falsy(LP.GUARD_SNIPPET:find('"1"', 1, true), "the snippet compares with a text number (the game hands numbers over as numbers)")
    truthy(not LP.GUARD_SNIPPET:find(":Show()", 1, true), "the snippet shows something")
    local n = #LP.guarded
    InFight(function() falsy(LP.GuardSecure({}), "a button was guarded in combat") end)
    eq(#LP.guarded, n, "guarded in combat")
    local drv, made, nb = LP.GuardInfo()
    eq(type(drv), "boolean", "GuardInfo: driver")
    eq(type(made), "boolean", "GuardInfo: frame")
    truthy(nb >= 0, "GuardInfo: count")
end)
T("combat sleep: the tooltip of the minimap button goes when the fight starts, a foreign tooltip stays", function()
    local button = _G.PickyMinimap
    truthy(button, "the minimap button is not built")
    local hidden = 0
    local function Hide() hidden = hidden + 1 end
    WithSleep(function()
        WithGame({ TooltipOwner = function() return button end, HideTooltip = Hide }, function() FireOn("PLAYER_REGEN_DISABLED") end)
        eq(hidden, 1, "the minimap tooltip stayed")
        FireOn("PLAYER_REGEN_ENABLED")
        WithGame({ TooltipOwner = function() return {} end, HideTooltip = Hide }, function() FireOn("PLAYER_REGEN_DISABLED") end)
        eq(hidden, 1, "a foreign tooltip was hidden")
    end)
end)
T("taint scan: lists what Picky tainted, counts other addons separately, and does nothing in combat", function()
    local tainted = { PickyDB = "Picky", SLASH_PICKY1 = "Picky", UnitName = "OtherAddon" }   -- (names that exist as globals)
    local saw
    WithGame({ SecureVar = function(t, k)
        if t == nil and tainted[k] then return false, tainted[k] end
        return true
    end }, function() saw = { LP.TaintScan(false) } end)
    local found, others = saw[1], saw[2]
    truthy(found, "no result")
    local joined = "," .. table.concat(found, ",") .. ","
    truthy(joined:find(",global PickyDB,", 1, true), "a global tainted by Picky is missing")
    truthy(joined:find(",global SLASH_PICKY1,", 1, true), "second global missing")
    falsy(joined:find("UnitName", 1, true), "a variable of another addon is listed as Picky's")
    eq(others.OtherAddon, 1, "the other addon is not counted")
    local inFight
    WithGame({ InCombat = function() return true end }, function() inFight = LP.TaintScan(false) end)
    eq(inFight, nil, "scanned in combat")
end)
T("tooltips: Picky shows its tooltips in its own tooltip, never in the game's GameTooltip (it would own the text lines the game reads)", function()
    truthy(LP.Tip(), "no own tooltip")
    truthy(LP.Tip() ~= GameTooltip, "Picky's tooltip is the game's GameTooltip")
    truthy(LP.Tip() == LP.Tip(), "a new tooltip every time")
end)
T("tooltips: Picky never hides or changes the game's own tooltip (the bag button's OnLeave does that when the click area appears)", function()
    eq(LP.Game.HideGameTooltip, nil, "a function to hide the game's tooltip exists")
    local ov = _G.PickyOverlay
    truthy(ov and ov:GetScript("OnEnter"), "no click area")
    ov:GetScript("OnEnter")(ov)   -- uses Picky's own tooltip only (check_taint.py forbids every write to GameTooltip)
end)
T("click area: Picky's own frame watches the mouse (no hook into the game's tooltips), not in combat and not while asleep", function()
    LP.StartAreaWatch()
    local w = LP.AreaWatchFrame()
    truthy(w, "no watch frame")
    LP.StartAreaWatch()
    truthy(LP.AreaWatchFrame() == w, "a second watch frame was made")
    local tick = w:GetScript("OnUpdate")
    truthy(tick, "no OnUpdate")
    local asked, looked = 0, 0
    local f1, f2 = FakeFocus(2, 1), FakeFocus(2, 2)
    local cur = f1
    local game = { MouseFocus = function() asked = asked + 1 return cur end }
    local keepRaw = LP.CheckOverlayRaw
    local function Run(g, sleeping)
        local keep = LP.sleeping
        LP.sleeping = sleeping
        WithGame(g or game, function() tick(w, 0.2) end)
        LP.sleeping = keep
    end
    local ok, err = pcall(function()
        Run()
        eq(asked, 1, "the mouse was not looked at")
        WithGame(game, function() tick(w, 0.01) end)
        eq(asked, 1, "it looked again after only 0.01 s")
        Run() Run() Run() Run()   -- the same frame under the mouse: only a few looks (a tooltip may need a moment), then it rests
        eq(asked, 5, "ten times a second")
        LP.AreaRecheck()
        Run()
        LP.AreaRecheck()
        cur = f2
        Run()
        Run({ InCombat = function() return true end, MouseFocus = function() asked = asked + 1 return cur end })
        local n = asked
        Run({ InCombat = function() return true end, MouseFocus = function() asked = asked + 1 return cur end })
        eq(asked, n, "looked at the mouse in combat")
        Run(game, true)
        eq(asked, n, "looked at the mouse while asleep")
    end)
    if not ok then error(err, 0) end
end)
T("click area: the watch looks at a resting mouse only a few times; a moved mouse and a bag update make it look again", function()
    local checks = 0
    WithArea({ locked = true }, function(focus, area)
        LP.StartAreaWatch()
        local w = LP.AreaWatchFrame()
        local tick = w:GetScript("OnUpdate")
        local keepIsLocked, keepSleep = LP.IsLockedItem, LP.sleeping
        LP.IsLockedItem = function(...) checks = checks + 1 return keepIsLocked(...) end
        LP.sleeping = false   -- (a stealthed player's Picky sleeps: the watch does nothing then)
        local ok, err = pcall(function()
            local cur = focus
            WithGame({ MouseFocus = function() return cur end }, function()
                for _ = 1, 10 do tick(w, 0.2) end
                truthy(area:IsShown(), "the area was made")
                local rest = checks
                truthy(rest >= 1 and rest <= 6, "the box was examined " .. rest .. " times for a resting mouse (expected a few)")
                for _ = 1, 10 do tick(w, 0.2) end
                eq(checks, rest, "a resting mouse was examined again")
                LP.AreaRecheck()
                tick(w, 0.2)
                truthy(checks > rest, "a bag update did not make it look again")
                for _ = 1, 10 do tick(w, 0.2) end   -- (the looks from the update are used up)
                local before = checks
                cur = FakeFocus(2, 6)
                for _ = 1, 10 do tick(w, 0.2) end
                truthy(checks > before, "a moved mouse was not examined")
            end)
        end)
        LP.IsLockedItem, LP.sleeping = keepIsLocked, keepSleep
        if not ok then error(err, 0) end
    end)
end)
T("click area: the 'skill too low' note is logged once per slot, not on every look of the mouse watch", function()
    WithArea({ locked = true }, function(focus, area)
        local keepIsLocked, keepEst, keepKey, keepDebug = LP.IsLockedItem, LP.skillEstimated, LP.lastTooLowKey, LP.Debug
        local notes = 0
        LP.IsLockedItem = function() return true, 9999 end
        LP.skillEstimated = false
        LP.lastTooLowKey = nil
        LP.Debug = function(_, msg) if tostring(msg):find("too low", 1, true) then notes = notes + 1 end end
        local ok, err = pcall(function()
            LP.CheckOverlayRaw(focus) LP.CheckOverlayRaw(focus) LP.CheckOverlayRaw(focus)
            eq(notes, 1, "the note was logged more than once for one slot")
            LP.CheckOverlayRaw(FakeFocus(3, 4))
            eq(notes, 2, "another slot gets its own note")
        end)
        LP.IsLockedItem, LP.skillEstimated, LP.lastTooLowKey, LP.Debug = keepIsLocked, keepEst, keepKey, keepDebug
        if not ok then error(err, 0) end
    end)
end)
T("combat sleep: a fight closes the window", function()
    local win = _G.PickyFrame
    local wasShown = win and win:IsShown()
    LP.ShowUI()
    win = _G.PickyFrame
    WithSleep(function()
        truthy(win:IsShown(), "the window was closed before the fight")
        FireOn("PLAYER_REGEN_DISABLED")
        falsy(win:IsShown(), "the window stayed open when the fight began")
        FireOn("PLAYER_REGEN_ENABLED")
    end)
    if not wasShown then win:Hide() end
end)
T("combat sleep: stealth does not put Picky to sleep, events are handled", function()
    WithSleep(function()
        local before = sleepSpy
        WithGame({ Stealthed = function() return true end }, function()
            FireOn("PICKY_TEST_EVENT")
            FireOn("UPDATE_STEALTH")
        end)
        falsy(LP.sleeping, "Picky sleeps in stealth")
        eq(sleepSpy, before + 1, "an event in stealth was not handled")
    end)
end)
T("blocked action report: the last events are remembered (names and times, oldest first, at most 20)", function()
    FireOn("PICKY_TEST_EVENT")
    FireOn("PICKY_TEST_REPLAY")
    local r = LP.RecentEvents()
    truthy(r[#r]:find("^PICKY_TEST_REPLAY %-"), "the newest event is not last: " .. tostring(r[#r]))
    truthy(r[#r - 1]:find("^PICKY_TEST_EVENT %-"), "the one before is wrong: " .. tostring(r[#r - 1]))
    for _ = 1, 30 do FireOn("PICKY_TEST_EVENT") end
    eq(#LP.RecentEvents(), 20, "at most 20 events")
    LP.ResetRecentEvents()
    eq(#LP.RecentEvents(), 0, "the list was not emptied")
end)
local function KeepBlockState(fn)   -- runs fn; the block records are always put back (also when fn fails: they are saved data)
    local keepDb, keepLast, keepPending, keepCount = LP.db.lastBlock, LP.lastBlock, LP.pendingBlock, LP.blockCount
    LP.lastBlock, LP.pendingBlock = nil, nil
    local ok, err = pcall(fn)
    LP.db.lastBlock, LP.lastBlock, LP.pendingBlock, LP.blockCount = keepDb, keepLast, keepPending, keepCount
    LP.ResetRecentEvents()
    if not ok then error(err, 0) end
end
T("blocked action report: a blocked Picky action is recorded with the recent events, printed after the fight, other addons are ignored", function()
    KeepBlockState(function()
        FireOn("PICKY_TEST_EVENT")
        InFight(function() LP.Dispatch("ADDON_ACTION_BLOCKED", "SomeOtherAddon", "Foo()") end)
        eq(LP.lastBlock, nil, "another addon's block was recorded")
        InFight(function() LP.Dispatch("ADDON_ACTION_BLOCKED", "Picky", "MainActionBar:SetPointBase()") end)
        truthy(LP.lastBlock, "not recorded")
        eq(LP.lastBlock.func, "MainActionBar:SetPointBase()", "function name")
        eq(LP.lastBlock.fighting, true, "fight state")
        truthy(#LP.lastBlock.recent >= 1, "no recent events")
        truthy(LP.db.lastBlock == LP.lastBlock, "not saved for /picky block")
        truthy(LP.pendingBlock, "nothing waits to be reported after the fight (it was printed in combat?)")
        LP.ReportBlock()
        eq(LP.pendingBlock, nil, "still pending after the report")
    end)
end)
T("blocked action report: after the fight the report is printed (nothing stays pending)", function()
    KeepBlockState(function()
        WithSleep(function()
            FireOn("PLAYER_REGEN_DISABLED")
            InFight(function() LP.Dispatch("ADDON_ACTION_FORBIDDEN", "Picky", "CastSpellByName()") end)
            truthy(LP.pendingBlock, "nothing recorded")
            FireOn("PLAYER_REGEN_ENABLED")
            eq(LP.pendingBlock, nil, "the report was not made after the fight")
        end)
    end)
end)
T("blocked action report: the self tests leave no block record in the saved data", function()
    -- (a real record of the player from a real fight may exist: only one that a test wrote counts)
    local b = LP.db.lastBlock
    local f = b and tostring(b.func) or ""
    falsy(f == "CastSpellByName()" or f == "MainActionBar:SetPointBase()" or f == "SomeButton:SetAttribute()", "a block record is left in the saved data (a test wrote it): " .. f)
end)
T("diagnosis output: goes to the chat and, on request out of combat, into a copyable box; in combat only to the chat", function()
    local keepShow, keepReport, keepPrint = LP.ShowCopy, LP.lastReport, LP.Print
    local shown, printed = {}, {}
    LP.ShowCopy = function(text) shown[#shown + 1] = text end
    LP.Print = function(text) printed[#printed + 1] = text end
    local ok, err = pcall(function()
        LP.Report({ "line one", "line two" }, true)
        eq(table.concat(printed, "|"), "line one|line two", "the lines did not go to the chat")
        eq(LP.lastReport, "line one\nline two", "the report text")
        eq(#shown, 1, "the copy box was not opened")
        eq(shown[1], "line one\nline two", "the copy box text")
        LP.Report({ "quiet" }, false)
        eq(#shown, 1, "the copy box opened without being asked")
        InFight(function() LP.Report({ "fight" }, true) end)
        eq(#shown, 1, "the copy box opened in combat")
        eq(LP.lastReport, "fight", "the report was not kept in combat")
    end)
    LP.ShowCopy, LP.lastReport, LP.Print = keepShow, keepReport, keepPrint
    if not ok then error(err, 0) end
end)
T("key bindings: Picky writes no BINDING_ globals (the game's key binding settings read them as tainted values)", function()
    eq(rawget(_G, "BINDING_NAME_PICKY_TOGGLE"), nil, "toggle name")
    eq(rawget(_G, "BINDING_NAME_PICKY_AD"), nil, "ad name")
    eq(rawget(_G, "BINDING_HEADER_PICKY"), nil, "header")
end)
T("combat sleep: the sleep hint is only shown when asked for", function()
    falsy(LP.SleepsNow(), "no fight, no sleep")
    InFight(function() truthy(LP.SleepsNow(true), "asleep in a fight") end)
end)

-- 4) Words: lowercase of any language, own words, switched-off words --------------------------------------------------------------
T("lowercase: capital letters of other alphabets become small (the game's own lower() only knows ASCII)", function()
    eq(LP.Lower("ÖFFNE Kiste"), "öffne kiste", "German umlaut")
    eq(LP.Lower("ÀÉÎÕÜ"), "àéîõü", "Latin-1")
    eq(LP.Lower("ŁÓDŹ"), "łódź", "Latin Extended-A")
    eq(LP.Lower("ПРИВЕТ Ёж"), "привет ёж", "Cyrillic")
    eq(LP.Lower("ΑΒΓΩ"), "αβγω", "Greek")
    eq(LP.Lower("×"), "×", "the multiplication sign is no letter")
    eq(LP.Lower("Hello World 123"), "hello world 123", "plain ASCII")
    eq(LP.Lower("开锁 Rogue"), "开锁 rogue", "Chinese stays, ASCII is lowered")
    eq(LP.Lower("ĀĆĘŠŸĲŊŴŶ"), "āćęšÿĳŋŵŷ", "Latin Extended-A, capitals at even places")
    eq(LP.Lower("ĹŇŹŽ"), "ĺňźž", "Latin Extended-A, capitals at odd places")
    eq(LP.Lower("āćęšÿ ĺňźž ĳŋŵŷ ıßĸ"), "āćęšÿ ĺňźž ĳŋŵŷ ıßĸ", "small letters are not touched")
    eq(LP.Lower("İ"), "İ", "the dotted capital I is left alone")
    eq(LP.Lower("АЯ ЀЏ"), "ая ѐџ", "first and last Cyrillic capitals")
    eq(LP.Lower("ÞÝ"), "þý", "last Latin-1 capitals")
    eq(LP.Lower("ΑΣΩ"), "ασω", "Greek first, middle, last")
end)

local function WithWords(fn)   -- own words and switched-off words for one test; the live lists and the saved data are put back afterwards
    local db = LP.db
    local keep = db.words
    db.words = {}
    LP.RebuildWords()
    local ok, err = pcall(fn)
    db.words = keep
    LP.RebuildWords()
    if not ok then error(err, 0) end
end
-- a customer in public chat asks (here: a question mark): "rogue + box" alone says nothing about wanting something, see Analyze
local function Req(msg, whisper) return (LP.Analyze(whisper and msg or (msg .. "?"), whisper or false)) and true or false end

T("own words: a word of two letters (uc, tb) is found as a whole word only", function()
    local function At(str, w) return LP.FindOwn(str, w) end
    truthy(At("rogue in uc pls", "uc"), "a whole word")
    truthy(At("uc", "uc"), "the whole message")
    truthy(At("lf rogue, tb?", "tb"), "before a punctuation mark")
    falsy(At("tbc dungeon", "tb"), "not the start of another word")
    falsy(At("ucky", "uc"), "not the start of a longer word")
    falsy(At("rogue in ucü", "uc"), "a letter after it (also a non-ASCII one)")
    truthy(At("lockbox", "lock"), "a longer word still matches at the start of a word")
end)
T("words: damaged saved words do not break anything", function()
    WithWords(function()
        LP.db.words = { rogue = { add = { "zorro", 5, "", {} }, off = { 7, "rog" } }, seek = "damaged", mats = { { w = "zinn", skill = 40 }, { w = "kaputt" }, "x", 5 } }
        LP.RebuildWords()
        truthy(Req("zorro kiste"), "the good word works")
        falsy(Req("rog kiste"), "the good switched-off word is off")
        local _, own = LP.GroupWords("rogue")
        eq(#own, 1, "only the good word is listed")
        local _, ownM = LP.GroupWords("mats")
        eq(#ownM, 1, "only the good material is listed")
        local _, reqZ = LP.Analyze("suche schurke zinnkiste", false)
        eq(reqZ, 40, "the good material works")
        truthy(LP.AddWord("seek", "vorp"), "a damaged group is made new")
        truthy(LP.AddWord("mats", "kupfer 30"), "a material is added next to damaged ones")
        falsy(LP.RemoveWord("mats", "kaputt"), "a damaged entry cannot be removed by name")
    end)
end)
T("words: built-in words belong to a language; the window shows every language that is on, foreign ones tagged", function()
    local keepDe, keepLang = LP.isGerman, LP.db.lang
    local ok, err = pcall(function()
        LP.SetLanguage("en")
        for _, w in ipairs({ "kiste", "schurke", "öffn", "der mir", "schurke hier", "trinkgeld willkommen", "suche", "bitte" }) do eq(LP.WordLang(w), "de", w .. " is German") end
        for _, w in ipairs({ "rogue", "chest", "lf", "please", "rogue here", "tips welcome", "pm me", "open" }) do eq(LP.WordLang(w), "en", w .. " is English") end
        local function Shown(group)
            local set = {}
            for _, e in ipairs((LP.GroupWords(group))) do set[e.w] = true end
            return set
        end
        LP.isGerman = false
        local function Entry(group, w)
            for _, e in ipairs((LP.GroupWords(group))) do if e.w == w then return e end end
        end
        truthy(LP.ShowWordLang("en"), "English shown")
        truthy(LP.ShowWordLang("de"), "German shown while on, also in an English client")
        truthy(LP.ShowWordLang("fr"), "French shown while on")
        truthy(Shown("rogue").rogue, "English word shown")
        truthy(Shown("rogue").schurke, "German word shown in an English client")
        eq(Entry("rogue", "schurke").tag, "de", "a foreign word carries its language")
        eq(Entry("rogue", "rogue").tag, nil, "an English word has no tag")
        LP.isGerman = true
        eq(Entry("rogue", "schurke").tag, nil, "the client's own words have no tag")
        eq(Entry("rogue", "rogue").tag, nil, "English words have no tag in a German client either")
        truthy(Shown("rogue").rogue, "English words are still shown in a German client")
        LP.isGerman = false
        WithLangs(function()
            LP.SetLang("de", false)
            falsy(LP.ShowWordLang("de"), "German off: not shown")
            falsy(Shown("rogue").schurke, "German word hidden while German is off ...")
            falsy(Shown("lock").kiste, "... in every group")
            falsy(Req("schurke kiste"), "... and the detection does not use it")
        end)
    end)
    LP.SetLanguage(keepLang)
    LP.isGerman = keepDe
    if not ok then error(err, 0) end
end)
T("words: every German word is a built-in word, and no other built-in word has a German letter", function()
    local builtIn = {}
    for _, g in ipairs(LP.WORD_GROUPS) do
        if g.key ~= "mats" then
            local keepDe = LP.isGerman
            LP.isGerman = true
            local b = LP.GroupWords(g.key)
            LP.isGerman = keepDe
            for _, e in ipairs(b) do builtIn[e.w] = true end
        end
    end
    for _, w in ipairs(LP.WordsOfLang("de")) do truthy(builtIn[w], "German word not found in the lists: " .. w) end
    for w in pairs(builtIn) do
        if LP.WordLang(w) == "en" then falsy(w:find("[äöüßÄÖÜ]"), "not marked German: " .. w) end
    end
end)
T("words: the box materials group lists every known box and chest", function()
    WithWords(function()
        local built = LP.GroupWords("mats")
        local names = {}
        for _, e in ipairs(built) do truthy(e.fixed, "built-in rows cannot be changed") names[e.w] = true end
        local n = 0
        local function Shown(id) return LP.isGerman and LP.BoxName(id) or LP.BOXES[id][2] end   -- the language of Picky, see LP.GroupWords
        for id, b in pairs(LP.BOXES) do
            n = n + 1
            truthy(names[Shown(id) .. " " .. b[1]], "listed: " .. Shown(id))
        end
        eq(n, 19, "the addon knows 19 boxes")
        truthy(names[Shown(6354) .. " 1"] and names[Shown(13918) .. " 250"], "chests are in it")
        truthy(names[LP.L["Bronze box"] .. " 25"], "the material words are still there")
    end)
end)
T("requests: the simulated requests of the Test tab are not in the lists", function()
    local keep = LP.requests
    LP.requests = {
        { name = "Real", status = "new" }, { name = "RealDone", status = "done" },
        { name = "Testplayer1", status = "new", sim = true }, { name = "Testplayer2", status = "done", sim = true },
    }
    local ok, err = pcall(function()
        local open, done = LP.OrderLists()
        eq(#open, 1, "one open request")
        eq(open[1].name, "Real", "the real one")
        eq(#done, 1, "one finished request")
        eq(done[1].name, "RealDone", "the real finished one")
    end)
    LP.requests = keep
    if not ok then error(err, 0) end
end)
T("words: the box names follow Picky's language, not the language of the game's item names", function()
    local keep = LP.db.lang
    WithWords(function()
        local function Names()
            local t = {}
            for _, e in ipairs((LP.GroupWords("mats"))) do t[e.w] = true end
            return t
        end
        local ok, err = pcall(function()
            WithGame({}, function()
                LP.SetLanguage("en")
                truthy(Names()["Heavy Junkbox 250"], "English: the English name, whatever the game says")
                LP.SetLanguage("de")
                truthy(Names()[LP.BoxName(16885) .. " 250"], "German: the name of the game (or the German fallback)")
            end)
        end)
        LP.SetLanguage(keep)
        if not ok then error(err, 0) end
    end)
end)
T("announcement: {city} and {area} in saved texts become {zone}", function()
    local db = { ad = { text = "Rogue in {city}! {pick} {city}", channelMatch = "trade" }, finder = { welcomeText = "Welcome to {area} {area}", thanksText = "Thanks", enabled = true, leaveDelay = 5 }, areaMigrated = true }
    LP.MigrateZoneName(db)
    eq(db.ad.text, "Rogue in {zone}! {pick} {zone}", "ad text, both old names, every place")
    eq(db.finder.welcomeText, "Welcome to {zone} {zone}", "another text, {area} in every place")
    eq(db.finder.thanksText, "Thanks", "a text without it stays")
    eq(db.ad.channelMatch, "trade", "other fields stay")
    eq(db.finder.leaveDelay, 5, "numbers stay")
    LP.MigrateZoneName(db)
    eq(db.zoneMigrated, true, "remembered")
    db.ad.text = "again {city} {area}"
    LP.MigrateZoneName(db)
    eq(db.ad.text, "again {city} {area}", "it runs only once (an old name typed later is left alone, it still works)")
    LP.MigrateZoneName({})   -- damaged data does not break it
    LP.MigrateZoneName({ ad = "damaged", finder = 5 })
end)
T("greeting: group members are listed by name", function()
    local keepIn = LP.InGroup
    LP.InGroup = function() return true end
    WithGame({ UnitName = function(u) if u == "party1" then return "Anna" elseif u == "party2" then return "Bob" end end, IsLeader = function() return true end }, function()
        local m = LP.GroupMembers()
        eq(#m, 2, "two members")
        eq(m[1], "Anna", "first")
        eq(m[2], "Bob", "second")
    end)
    LP.InGroup = function() return false end
    eq(#LP.GroupMembers(), 0, "not in a group: nobody")
    LP.InGroup = keepIn
end)
T("greeting: everyone who joins is greeted once", function()
    local keepIn, keepGreeted = LP.InGroup, LP.greeted
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.enabled, db.finder.welcome = true, true
            LP.partner, LP.pending = nil, nil
            LP.greeted = {}
            LP.InGroup = function() return true end
            WithGame({ UnitName = function(u) if u == "party1" then return "Anna" elseif u == "party2" then return "Bob" end end, IsLeader = function() return true end }, function()
                LP.GreetNewMembers()
                eq(#sent.whispers, 2, "both at once")
                eq(sent.whispers[1].name, "Anna", "by name")
                eq(sent.whispers[2].name, "Bob", "the second one too")
                eq(sent.whispers[1].text, db.finder.welcomeText, "the greeting text")
                LP.GreetNewMembers()
                eq(#sent.whispers, 2, "nobody is greeted twice")
            end)
            LP.InGroup = function() return false end
            LP.GreetNewMembers()
            eq(next(LP.greeted), nil, "group gone: the list is emptied")
        end)
    end)
    LP.InGroup, LP.greeted = keepIn, keepGreeted
end)
T("greeting: in a group I was invited into (I am not the leader) nobody is greeted", function()
    local keepIn, keepGreeted = LP.InGroup, LP.greeted
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.enabled, db.finder.welcome = true, true
            LP.partner, LP.pending = nil, nil
            LP.greeted = {}
            LP.InGroup = function() return true end
            local leader = false
            WithGame({ UnitName = function(u) if u == "party1" then return "Anna" end end, IsLeader = function() return leader end }, function()
                LP.GreetNewMembers()
                eq(#sent.whispers, 0, "a guest greets nobody")
                leader = true
                LP.GreetNewMembers()
                eq(#sent.whispers, 0, "and they count as greeted when the lead comes to me")
                LP.greeted = {}
                LP.GreetNewMembers()
                eq(#sent.whispers, 1, "my own group: greeted")
            end)
        end)
    end)
    LP.InGroup, LP.greeted = keepIn, keepGreeted
end)
T("greeting: after a reload the members of the group count as greeted, also the customer of an order", function()
    local keepIn, keepGreeted, keepPartner = LP.InGroup, LP.greeted, LP.partner
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.enabled, db.finder.welcome = true, true
            LP.partner, LP.pending = nil, nil
            LP.greeted = {}
            LP.InGroup = function() return true end
            WithGame({ UnitName = function(u) if u == "party1" then return "Anna" end end, IsLeader = function() return true end }, function()
                LP.MarkGroupGreeted()
                LP.GreetNewMembers()
                eq(#sent.whispers, 0, "Anna was greeted before the reload")
                local r = { name = "Anna", sender = "Anna", msg = "x", time = GetTime(), stamp = time(), status = "new" }
                LP.HandleJoin(r)
                eq(#sent.whispers, 0, "and her order is not greeted again")
            end)
            LP.partner = nil
        end)
    end)
    LP.InGroup, LP.greeted, LP.partner = keepIn, keepGreeted, keepPartner
end)
T("greeting: needs duty mode and the greeting, skips the customer of an order", function()
    local keepIn, keepGreeted = LP.InGroup, LP.greeted
    Sandbox(nil, function(db)
        Real(function(sent)
            LP.InGroup = function() return true end
            WithGame({ UnitName = function(u) if u == "party1" then return "Anna" end end, IsLeader = function() return true end }, function()
                local function Count(enabled, welcome)
                    db.finder.enabled, db.finder.welcome = enabled, welcome
                    LP.greeted, LP.partner, LP.pending = {}, nil, nil
                    sent.whispers = {}
                    LP.GreetNewMembers()
                    return #sent.whispers
                end
                eq(Count(false, true), 0, "duty off")
                eq(Count(true, false), 0, "greeting off")
                eq(Count(true, true), 1, "both on")
                db.finder.enabled, db.finder.welcome = true, true
                LP.greeted, LP.partner, LP.pending = {}, "Anna", nil
                sent.whispers = {}
                LP.GreetNewMembers()
                eq(#sent.whispers, 0, "the customer of an order is greeted by the order, not here")
                LP.partner = nil
            end)
        end)
    end)
    LP.InGroup, LP.greeted = keepIn, keepGreeted
end)
T("greeting: a roster change checks for new members two seconds later", function()
    Sandbox(nil, function()
        local keepAfter, seen = LP.After, false
        LP.After = function(d, fn) if fn == LP.GreetNewMembers and d == 2 then seen = true end end
        FireEvent("GROUP_ROSTER_UPDATE")
        LP.After = keepAfter
        truthy(seen, "new members are looked for two seconds after a roster change")
    end)
end)
T("simulation: a trade without a tip plans the leave, only with a customer in the group", function()
    Sandbox(nil, function(db)
        db.finder.autoLeave = true
        LP.partner, LP.leaveAt = nil, nil
        LP.SimulateNoTip()
        eq(LP.leaveAt, nil, "nobody in the group: nothing planned")
        local r = Request("Anna", "grouped")
        LP.requests = { r }
        LP.partner = "Anna"
        LP.simGroup, LP.simTarget = { "Anna" }, "Anna"
        LP.SimulateNoTip()
        truthy(LP.leaveAt and LP.leaveAt > GetTime(), "the customer is in the group: the leave is planned")
        LP.CancelLeave()
    end)
end)
T("leaving: in the test mode you count as one, as outside of a group the game reports 0", function()
    Sandbox(nil, function()
        LP.InGroup = function() return false end
        LP.GroupCount = function() return 0 end   -- the real client says 0 when you are not in a group
        LP.simGroup = {}
        falsy(LP.OthersInGroup(), "nobody")
        LP.simGroup = { "Anna" }
        falsy(LP.OthersInGroup(), "you and one simulated customer: nobody else")
        LP.simGroup = { "Anna", "Bert" }
        truthy(LP.OthersInGroup(), "you and two simulated customers: others are in the group")
        LP.InGroup = function() return true end
        LP.simGroup = {}
        LP.GroupCount = function() return 2 end
        falsy(LP.OthersInGroup(), "a real group of two")
        LP.GroupCount = function() return 3 end
        truthy(LP.OthersInGroup(), "a real group of three")
    end)
end)
T("leaving: the planned leave happens only when nobody but the customer is in the group", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks = true
            local r = Request("Anna", "grouped", { tipTotal = 5000 })
            LP.requests = { r }
            LP.partner = "Anna"
            LP.GroupCount = function() return 2 end
            falsy(LP.OthersInGroup(), "you and the customer: nobody else")
            LP.AutoLeave()
            eq(sent.leaves, 1, "only the customer: leaves")
            sent.leaves = 0
            sent.whispers = {}
            r.thanked = false
            LP.InGroup = function() return true end
            LP.GroupCount = function() return 3 end
            truthy(LP.OthersInGroup(), "a third person")
            LP.leaveAt = GetTime() + 5
            LP.AutoLeave()
            eq(sent.leaves, 0, "others in the group: stays")
            eq(#sent.whispers, 1, "but the customer is thanked")
            eq(LP.leaveAt, nil, "and no leave is planned any more")
        end)
    end)
end)
T("leaving: the timer after a trade also keeps Picky in a group with others", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.autoLeave = true
            LP.InGroup = function() return true end
            local timers = {}
            LP.After = function(d, fn) timers[#timers + 1] = { d = d, fn = fn } end   -- (Real puts the old one back)
            LP.requests = { Request("Anna", "grouped") }
            LP.partner = "Anna"
            LP.GroupCount = function() return 4 end
            LP.ScheduleLeave(5)
            timers[#timers].fn()
            eq(sent.leaves, 0, "after a trade, others in the group: stays")
            LP.GroupCount = function() return 2 end
            LP.ScheduleLeave(5)
            timers[#timers].fn()
            eq(sent.leaves, 1, "after a trade, only the customer: leaves")
        end)
    end)
end)
T("invite: with 'one customer at a time' a click on invite waits while a customer is in the group", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            local r = Request("Anna", "queued")
            LP.requests = { r }
            db.finder.onlyWhenFree = true
            LP.partner, LP.pending = "Bert", nil
            eq(LP.ManualInvite(r), false, "a customer is in the group: refused")
            eq(#sent.invites, 0, "nobody was invited")
            eq(r.status, "queued", "she keeps waiting")
            LP.partner = nil
            LP.pending = Request("Cora", "invited")
            eq(LP.ManualInvite(r), false, "an invited player is awaited: refused")
            eq(#sent.invites, 0, "nobody was invited")
            LP.pending = nil
            eq(LP.ManualInvite(r), true, "nobody there: invited")
            eq(sent.invites[1], "Anna", "Anna was invited")
            LP.pending = nil
            -- the setting is off: several customers are allowed
            local b = Request("Dan", "queued")
            db.finder.onlyWhenFree = false
            LP.partner = "Bert"
            eq(LP.ManualInvite(b), true, "setting off: invited although a customer is in the group")
            eq(sent.invites[2], "Dan", "Dan was invited")
            LP.pending = nil
            eq(LP.ManualInvite(nil), nil, "nothing to invite")
        end)
    end)
end)
T("invite: the pop-up of a waiting or new request invites only when no customer is in the group", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.ui.toast = true
            db.finder.onlyWhenFree = true
            for _, status in ipairs({ "new", "queued" }) do
                local r = Request("Anna", status, { req = 70 })
                LP.requests = { r }
                LP.pending, LP.partner = nil, "Bert"
                TOAST.Request(r)
                Field(ToastFrame(), "onClick")()
                eq(#sent.invites, 0, status .. ": a customer is in the group: not invited")
                LP.partner = nil
                TOAST.Request(r)
                Field(ToastFrame(), "onClick")()
                eq(sent.invites[#sent.invites], "Anna", status .. ": nobody there: invited")
                LP.pending = nil
                sent.invites = {}
                TOAST.Dismiss()
            end
        end)
    end)
end)
T("tips: gold from a trade is no tip while duty is off", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks = true
            LP.requests = {}
            LP.partner = nil
            local before = db.stats.tips
            db.finder.enabled = false
            LP.HandleTradeGold("Mage", 50000)
            eq(db.stats.tips, before, "duty off: not counted")
            eq(#sent.whispers, 0, "duty off: no thank-you")
            db.finder.enabled = true
            LP.HandleTradeGold("Mage", 50000)
            eq(db.stats.tips, before + 50000, "duty on: counted")
            eq(#sent.whispers, 1, "duty on: thanked")
        end)
    end)
end)
T("tips: the pop-up for gold comes only on duty (real events)", function()
    Sandbox(nil, function(db)
        local money, offer = 1000000, 0
        db.ui.toast = true
        WithGame({ UnitName = function(u) if u == "NPC" then return "Mage" end return "Me" end,
                   GetMoney = function() return money end, GetTargetTradeMoney = function() return offer end }, function()
            for _, duty in ipairs({ false, true }) do
                db.finder.enabled = duty
                TOAST.Dismiss()
                LP.Dispatch("TRADE_SHOW")
                offer = 7000
                LP.Dispatch("TRADE_MONEY_CHANGED")
                LP.Dispatch("UI_INFO_MESSAGE", 0, _G.ERR_TRADE_COMPLETE)
                LP.Dispatch("TRADE_CLOSED")
                local shown = ToastFrame() and ToastFrame():IsShown()
                if duty then truthy(shown, "duty on: the tip pop-up comes") else falsy(shown, "duty off: no pop-up") end
                offer = 0
                -- the window closes first, the money and the completion message come afterwards
                TOAST.Dismiss()
                money = 1000000
                LP.Dispatch("TRADE_SHOW")
                offer = 7000
                LP.Dispatch("TRADE_MONEY_CHANGED")
                LP.Dispatch("TRADE_CLOSED")
                money = 1007000
                LP.Dispatch("UI_INFO_MESSAGE", 0, _G.ERR_TRADE_COMPLETE)
                shown = ToastFrame() and ToastFrame():IsShown()
                if duty then truthy(shown, "duty on, money after closing: the tip pop-up comes") else falsy(shown, "duty off, money after closing: no pop-up") end
                offer = 0
            end
            TOAST.Dismiss()
        end)
    end)
end)
T("thanks: after the trade, whether or not Picky leaves; a new trade starts the wait again", function()
    local keepAfter, keepDelay, keepThanksDelay = LP.After, LP.db.finder.leaveDelay, LP.db.finder.thanksDelay
    local keepTipText, keepNoTipText = LP.db.finder.thanksText, LP.db.finder.thanksNoTipText   -- the player's own texts
    local ok, err = pcall(Sandbox, nil, function(db)
        Real(function(sent)
            db.finder.thanks, db.finder.autoLeave, db.finder.leaveDelay = true, false, 5
            db.finder.thanksText, db.finder.thanksNoTipText = "TIP", "NOTIP"
            local timers = {}
            LP.After = function(d, fn) timers[#timers + 1] = { d = d, fn = fn } end   -- (Real puts the old one back)
            local function Run() local t = timers timers = {} for _, x in ipairs(t) do x.fn() end end
            local a = Request("Anna", "grouped", { tipTotal = 500, boxes = 1 })
            LP.requests = { a }
            LP.partner = "Anna"
            LP.HandleTradeComplete("Anna")
            eq(#timers >= 1 and timers[#timers].d, 5, "a thank-you is planned, though Picky does not leave")
            Run()
            eq(sent.whispers[1] and sent.whispers[1].text, "TIP", "the thank-you for the tip is sent")
            -- a trade without a tip
            local b = Request("Bert", "grouped", { tipTotal = 0, boxes = 1 })
            LP.requests = { b, a }
            LP.HandleTradeComplete("Bert")
            Run()
            eq(sent.whispers[2] and sent.whispers[2].text, "NOTIP", "the trade without a tip is thanked after the wait")
            -- another trade in the meantime starts the wait again
            local c = Request("Cora", "grouped", { tipTotal = 300, boxes = 1 })
            LP.requests = { c, b, a }
            LP.HandleTradeComplete("Cora")
            LP.CancelThanks("Cora")
            Run()
            eq(#sent.whispers, 2, "cancelled: nothing is sent")
            LP.HandleTradeComplete("Cora")
            Run()
            eq(sent.whispers[3] and sent.whispers[3].text, "TIP", "after the next trade it comes")
            -- he has left meanwhile: nothing
            local d = Request("Dan", "grouped", { tipTotal = 300, boxes = 1 })
            LP.requests = { d, c, b, a }
            LP.HandleTradeComplete("Dan")
            d.status = "done"
            Run()
            eq(#sent.whispers, 3, "he is gone: nothing")
            eq(LP.ScheduleThanks("Fremder"), nil, "a stranger: nothing planned")
            local n = #timers
            local z = Request("Zed", "done", { tipTotal = 300, boxes = 1 })
            LP.requests = { z }
            LP.ScheduleThanks("Zed")
            eq(#timers, n, "a customer who is not in the group (any more): nothing planned")
            -- the wait is the setting "thanksDelay" (5 by default), at least 5 seconds (the money of the trade must have arrived); the leave delay does not matter
            local e = Request("Eli", "grouped", { tipTotal = 300, boxes = 1 })
            LP.requests = { e }
            db.finder.thanksDelay = 2
            LP.ScheduleThanks("Eli")
            eq(timers[#timers].d, 5, "a short delay is lifted to 5 seconds")
            db.finder.thanksDelay = 40
            LP.ScheduleThanks("Eli")
            eq(timers[#timers].d, 40, "the setting is used")
            db.finder.thanksDelay, db.finder.leaveDelay = nil, 99
            LP.ScheduleThanks("Eli")
            eq(timers[#timers].d, 5, "no setting: 5 seconds, the leave delay does not count")
            eq(LP.defaults.finder.thanksDelay, 5, "the default is 5")
        end)
    end)
    LP.After, LP.db.finder.leaveDelay = keepAfter, keepDelay
    LP.db.finder.thanksDelay = keepThanksDelay
    LP.db.finder.thanksText = keepTipText
    LP.db.finder.thanksNoTipText = keepNoTipText
    if not ok then error(err, 0) end
end)
T("thanks: a new trade window of the customer starts the wait again (real events)", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks, db.finder.autoLeave = true, false
            local timers = {}
            LP.After = function(d, fn) timers[#timers + 1] = { d = d, fn = fn } end
            local a = Request("Anna", "grouped", { tipTotal = 500, boxes = 1 })
            LP.requests = { a }
            LP.partner = "Anna"
            LP.HandleTradeComplete("Anna")
            WithGame({ UnitName = function(u) if u == "NPC" then return "Anna" end end,
                       GetMoney = function() return 1000 end, GetTargetTradeMoney = function() return 0 end }, function()
                LP.Dispatch("TRADE_SHOW")
                LP.Dispatch("TRADE_CLOSED")
            end)
            for _, x in ipairs(timers) do x.fn() end
            eq(#sent.whispers, 0, "she opened another trade: the planned thank-you does not come")
        end)
    end)
end)
T("trade: the 'trade complete' pop-up closes when the customer opens the next trade", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            local a = Request("Anna", "grouped", { tipTotal = 0, boxes = 1 })
            LP.requests = { a }
            LP.partner = "Anna"
            TOAST.Push({ key = "trade:Anna", title = "Trade complete" })
            truthy(ToastFrame():IsShown(), "the pop-up is up")
            WithGame({ UnitName = function(u) if u == "NPC" then return "Anna" end end,
                       GetMoney = function() return 1000 end, GetTargetTradeMoney = function() return 0 end }, function()
                LP.Dispatch("TRADE_SHOW")
                falsy(ToastFrame():IsShown(), "a new trade opens: the pop-up of the last one is gone")
                LP.Dispatch("TRADE_CLOSED")
            end)
            TOAST.Dismiss()
        end)
    end)
end)
T("thanks without a tip: the text, who gets it, when", function()
    eq(LP.defaults.finder.thanksNoTipText, LP.L["default.thanksNoTip"], "the default text of the language")
    local keepTip, keepNoTip = LP.db.finder.thanksText, LP.db.finder.thanksNoTipText
    local ok, err = pcall(Sandbox, nil, function(db)
        Real(function(sent)
            db.finder.thanks = true
            db.finder.thanksText, db.finder.thanksNoTipText = "TIP", "NOTIP"
            eq(LP.ThanksText(nil), nil, "nobody")
            eq(LP.ThanksText({ tipTotal = 500, boxes = 1 }), "TIP", "with a tip: the text for tips")
            eq(LP.ThanksText({ tipTotal = 500 }), "TIP", "a tip without a counted box: the text for tips")
            eq(LP.ThanksText({ tipTotal = 0, boxes = 2 }), "NOTIP", "a box without a tip: the text without a tip")
            eq(LP.ThanksText({ tipTotal = 0, boxes = 0 }), nil, "nothing happened: no thank-you")
            eq(LP.ThanksText({}), nil, "a new order: no thank-you")
            db.finder.thanksNoTipText = ""
            eq(LP.ThanksText({ tipTotal = 0, boxes = 2 }), nil, "an empty text: none")
            eq(LP.ThanksText({ tipTotal = 500, boxes = 2 }), "TIP", "the text for tips does not depend on it")
            db.finder.thanksNoTipText = "NOTIP"
            -- sending
            local r = Request("Anna", "grouped", { tipTotal = 0, boxes = 1 })
            LP.SendThanks(r)
            eq(sent.whispers[1] and sent.whispers[1].text, "NOTIP", "the trade without a tip is thanked with that text")
            truthy(r.thanked, "once")
            LP.SendThanks(r)
            eq(#sent.whispers, 1, "not twice")
            local r2 = Request("Bert", "grouped", { tipTotal = 0, boxes = 0 })
            LP.SendThanks(r2)
            eq(#sent.whispers, 1, "no box, no tip: nothing")
            db.finder.thanks = false
            local r3 = Request("Cora", "grouped", { tipTotal = 0, boxes = 1 })
            LP.SendThanks(r3)
            eq(#sent.whispers, 1, "thank-yous switched off: nothing")
        end)
    end)
    LP.db.finder.thanksText, LP.db.finder.thanksNoTipText = keepTip, keepNoTip
    if not ok then error(err, 0) end
end)
local function CopyTable(v)
    if type(v) ~= "table" then return v end
    local c = {}
    for k, x in pairs(v) do c[k] = CopyTable(x) end
    return c
end
T("reset: the settings of the settings window go back to the defaults, everything else stays; the statistics reset on their own", function()
    local db = LP.db
    local keep = { pick = CopyTable(db.pick), finder = CopyTable(db.finder), ad = CopyTable(db.ad), ui = CopyTable(db.ui),
        stats = CopyTable(db.stats), orders = db.orders, words = db.words, ignore = db.ignore }
    local function Same(a, b)
        if type(a) ~= "table" or type(b) ~= "table" then return a == b end
        for k, v in pairs(a) do if not Same(v, b[k]) then return false end end
        for k in pairs(b) do if a[k] == nil then return false end end
        return true
    end
    local ok, err = pcall(function()
        -- every setting of the window changed
        local changed = {
            pick = { hint = false, openBoxes = true },
            finder = { autoInvite = true, onlyWhenFree = true, inviteUnknown = true, autoAccept = false, tooHighReply = false, welcome = false,
                thanks = false, autoLeave = true, leaveDelay = 9, sound = false, readOff = { say = true }, welcomeText = "A", thanksText = "B",
                thanksNoTipText = "C", tooHighText = "D", langOn = { en = true } },
            ad = { text = "E", channels = { trade = true }, channelMatch = "x", channelsSeeded = true },
            ui = { toast = false, chatLine = true, flash = false, minimap = false, scale = 80, alertSound = "S", toastPos = { "TOP", "TOP", 1, 2 } },
        }
        for group, keys in pairs(changed) do for k, v in pairs(keys) do db[group][k] = v end end
        -- and what must stay
        db.finder.enabled, db.finder.cooldown, db.finder.maxAge = true, 7, 8
        db.ui.winPos, db.ui.angle = { point = "CENTER", x = 1, y = 2 }, 99
        db.stats.picked, db.stats.tips = 7, 9
        local before = { orders = db.orders, words = db.words, ignore = db.ignore }
        LP.ResetSettings()
        for group, keys in pairs(changed) do
            for k in pairs(keys) do
                truthy(Same(db[group][k], LP.defaults[group][k]), "back to the default: " .. group .. "." .. k)
            end
        end
        eq(db.finder.enabled, true, "duty stays")
        eq(db.finder.cooldown, 7, "a value that no window shows stays")
        eq(db.finder.maxAge, 8, "another one")
        eq(db.ui.winPos and db.ui.winPos.x, 1, "the position of the window stays")
        eq(db.ui.angle, 99, "the position of the minimap button stays")
        eq(db.stats.picked, 7, "the statistics stay")
        truthy(db.orders == before.orders and db.words == before.words and db.ignore == before.ignore, "orders, own words and the ignore list stay")
        db.finder.thanksText = "changed later"
        truthy(LP.defaults.finder.thanksText ~= "changed later", "changing a setting later does not change the defaults")
        db.ad.channels = { trade = true }
        eq(LP.defaults.ad.channels, nil, "nor the defaults of the announcement")
        -- statistics
        db.ad.text = "Z"
        LP.ResetStats()
        eq(db.stats.picked, 0, "the statistics are zero")
        eq(db.stats.tips, 0, "tips too")
        eq(db.ad.text, "Z", "the settings stay")
    end)
    db.pick, db.finder, db.ad, db.ui, db.stats = keep.pick, keep.finder, keep.ad, keep.ui, keep.stats
    LP.RebuildWords()   -- (the chat languages are part of the settings)
    if not ok then error(err, 0) end
end)
T("greeting text: a saved old default becomes the new default, an own text stays", function()
    local keep = LP.db.finder.welcomeText
    local ok, err = pcall(function()
        local db = { finder = { welcomeText = "Hallo! Ich bin bereit. Bitte öffne den Handel und lege die Kiste in den untersten Slot (\"Wird nicht getauscht\"). Trinkgeld ist willkommen :)" } }
        LP.MigrateWelcomeText(db)
        eq(db.finder.welcomeText, LP.defaults.finder.welcomeText, "the old German default is replaced")
        db.finder.welcomeText = "Hello! I'm ready. Please open a trade and put the box in the bottom slot (\"Will not be traded\"). Tips are welcome :)"
        LP.MigrateWelcomeText(db)
        eq(db.finder.welcomeText, LP.defaults.finder.welcomeText, "the old English default is replaced")
        db.finder.welcomeText = "Moin! Kiste rein."
        LP.MigrateWelcomeText(db)
        eq(db.finder.welcomeText, "Moin! Kiste rein.", "an own text stays")
        LP.MigrateWelcomeText({})
        LP.MigrateWelcomeText({ finder = "damaged" })
        LP.MigrateWelcomeText(nil)
        falsy(LP.L["default.welcome"]:find("ready", 1, true) or LP.L["default.welcome"]:find("bereit", 1, true), "the new default has no 'ready'")
        falsy(LP.L["default.welcome"]:find("Wird nicht getauscht", 1, true) or LP.L["default.welcome"]:find("Will not be traded", 1, true), "and no hint about the slot name")
    end)
    LP.db.finder.welcomeText = keep
    if not ok then error(err, 0) end
end)
T("no-tip text: an earlier default becomes the new default, an own text stays", function()
    local db = { finder = { thanksNoTipText = "Gerne jederzeit! Viel Spaß mit dem Inhalt :)" } }
    LP.MigrateNoTipText(db)
    eq(db.finder.thanksNoTipText, LP.defaults.finder.thanksNoTipText, "an earlier German default is replaced")
    for _, old in ipairs({ "Thanks for trading! Enjoy the contents :)", "Danke fürs Handeln! Viel Spaß mit dem Inhalt :)", "Anytime! Enjoy the contents :)",
        "Enjoy the contents! Have a nice day :)", "Viel Spaß mit dem Inhalt! Schönen Tag noch :)" }) do
        db.finder.thanksNoTipText = old
        LP.MigrateNoTipText(db)
        eq(db.finder.thanksNoTipText, LP.defaults.finder.thanksNoTipText, "replaced: " .. old)
    end
    db.finder.thanksNoTipText = "Tschüss!"
    LP.MigrateNoTipText(db)
    eq(db.finder.thanksNoTipText, "Tschüss!", "an own text stays")
    LP.MigrateNoTipText({})
    LP.MigrateNoTipText(nil)
end)
T("timers: a timer started by a self test does nothing when it comes due after the run", function()
    local keep = LP.selfTesting
    local ran = 0
    local fn = function() ran = ran + 1 end
    LP.selfTesting = true
    LP.TimerDue(fn, true)
    eq(ran, 1, "during the run it runs")
    LP.selfTesting = false
    LP.TimerDue(fn, true)
    eq(ran, 1, "after the run: nothing (it would send for real)")
    LP.TimerDue(fn, false)
    eq(ran, 2, "a timer of normal operation always runs")
    LP.TimerDue(fn)
    eq(ran, 3, "also without the flag")
    LP.selfTesting = keep
end)
T("news: the texts are complete and the newest entry is not older than the version of the addon", function()
    truthy(#LP.NEWS >= 1, "there is an entry")
    local last
    for _, e in ipairs(LP.NEWS) do
        truthy(LP.VersionNumber(e.version), "a version: " .. tostring(e.version))
        local total = 0
        for _, cat in ipairs({ "new", "changed", "fixed" }) do
            local en, de = e.en[cat] or {}, e.de and (e.de[cat] or {}) or nil   -- (from 1.5.7 on an entry has English only)
            if de then eq(#de, #en, e.version .. ": " .. cat .. ": as many German points as English ones") end
            total = total + #en
            for i, item in ipairs(en) do
                truthy(type(item) == "string" and #item > 10 and #item <= 240, e.version .. ": " .. cat .. " English point " .. i)
                if de then truthy(type(de[i]) == "string" and #de[i] > 10 and #de[i] <= 260, e.version .. ": " .. cat .. " German point " .. i) end
            end
        end
        truthy(total >= 1 and total <= 14, e.version .. ": not too many points in all (it should be read), not " .. total)
        if last then truthy(LP.VersionNumber(e.version) < last, "newest first: " .. e.version) end
        last = LP.VersionNumber(e.version)
    end
    local now = LP.VersionNumber(LP.version)
    truthy(not now or LP.VersionNumber(LP.NEWS[1].version) >= now, "News.lua has no entry for version " .. tostring(LP.version) .. " yet: add it before the release")
end)
T("news: version numbers and the lines in the language of the game", function()
    eq(LP.VersionNumber("1.4.1"), 1004001, "1.4.1")
    eq(LP.VersionNumber("1.5.0"), 1005000, "1.5.0")
    eq(LP.VersionNumber("2.0"), 2000000, "no third part")
    truthy(LP.VersionNumber("1.10.0") > LP.VersionNumber("1.9.9"), "numbers, not text")
    eq(LP.VersionNumber("?"), nil, "not a version")
    eq(LP.VersionNumber(nil), nil, "nothing")
    local e = LP.NEWS[1]
    local withFixed = e   -- the newest entry that has a "Fixed" list (the newest one may have none)
    for _, x in ipairs(LP.NEWS) do if x.de and #(x.en.fixed or {}) > 0 then withFixed = x break end end   -- (one with both languages)
    eq(LP.NewsEntry(e.version), e, "found by version")
    eq(LP.NewsEntry("0.0.1"), nil, "unknown version")
    eq(LP.NewsEntryToShow(e.version), e, "this version has an entry")
    eq(LP.NewsEntryToShow("0.0.1"), e, "a build older than the newest entry shows the newest one (the entry is written before the number is raised)")
    eq(LP.NewsEntryToShow("99.0.0"), nil, "a version that is newer than every entry: nothing")
    eq(LP.NewsEntryToShow("?"), e, "no version number: the newest entry")
    eq(#LP.NewsLines(nil), 0, "no entry: no lines")
    local keep = LP.db.lang
    LP.SetLanguage("de")
    eq(LP.NewsLines(withFixed), withFixed.de, "German")
    eq(LP.NewsLines(e), e.de or e.en, "an entry without German texts shows the English ones")
    table.insert(LP.NEWS, 1, { version = "9.0.1", en = { new = { "English only point that is long enough." }, changed = {}, fixed = {} } })
    truthy(LP.NewsText():find("English only point that is long enough.", 1, true), "an English-only entry in the German window")
    table.remove(LP.NEWS, 1)
    table.insert(LP.NEWS, 1, withFixed)
    truthy(LP.NewsText():find(withFixed.de.fixed[1], 1, true), "the window text has the German point")
    table.remove(LP.NEWS, 1)
    truthy(LP.NewsText():find(LP.L["Fixed"], 1, true), "and the heading of the list")
    LP.SetLanguage("en")
    eq(LP.NewsLines(e), e.en, "English")
    truthy(LP.NewsText():find(e.en.new[1] or e.en.fixed[1], 1, true), "the window text has the English point")
    local lastPoint = e.en.fixed[#e.en.fixed] or e.en.changed[#e.en.changed] or e.en.new[#e.en.new]   -- (the last point of the newest entry)
    truthy(LP.NewsText():find(lastPoint .. "\n\n", 1, true), "with a blank line after it")
    local text = LP.NewsText()
    truthy(text:find("Neu", 1, true) == nil, "English: no German heading")
    local noFixed = { version = "9.0.0", en = { new = { "A sentence that is long enough." }, changed = {}, fixed = {} }, de = {} }
    table.insert(LP.NEWS, 1, noFixed)
    local text2 = LP.NewsText()
    table.remove(LP.NEWS, 1)
    truthy(text2:find("9.0.0", 1, true) and text2:find("A sentence that is long enough.", 1, true), "a version with only one list")
    truthy(select(2, text2:gsub(LP.L["Changed"], "")) == select(2, text:gsub(LP.L["Changed"], "")), "an empty list has no heading")
    truthy(LP.NewsText():find(e.version, 1, true), "and the version")
    LP.SetLanguage(keep)
end)
T("news: the window lists every version that is newer than the last one seen (skipped versions are not lost)", function()
    local all = LP.NewsSince(nil)
    eq(#all, #LP.NEWS, "never seen one: every entry")
    eq(#LP.NewsSince("0.0.1"), #LP.NEWS, "older than every entry: all of them")
    eq(#LP.NewsSince(LP.NEWS[1].version), 0, "the newest one seen: nothing")
    local from = LP.NEWS[3].version
    local some = LP.NewsSince(from)
    eq(#some, 2, "two newer than the third entry")
    eq(some[1], LP.NEWS[1], "newest first")
    eq(some[2], LP.NEWS[2], "and the one in between")
    local text = LP.NewsText(from)
    truthy(text:find(LP.NEWS[1].version, 1, true) and text:find(LP.NEWS[2].version, 1, true), "the text has both versions")
    truthy(text:find("Version " .. from, 1, true) == nil and text:find("Version " .. LP.NEWS[4].version, 1, true) == nil, "but not the older ones")
    truthy(LP.NewsText(nil):find("Version 1.0.0", 1, true) or LP.NewsText(nil):find(LP.L["Version"] .. " 1.0.0", 1, true), "without a last version the list goes back to the first one")
    -- a version that is older than 1.0.0 in the list, and a new window text for every opening
    local keepSeen, keepVersion, keepSelf, keepNever = LP.db.newsSeen, LP.version, LP.selfTesting, LP.db.newsNever
    local keepPrev = LP.db.newsPrev
    local ok, err = pcall(function()
        LP.selfTesting, LP.db.newsNever = false, false
        LP.version = LP.NEWS[1].version
        LP.db.newsSeen = LP.NEWS[3].version
        LP.ShowNewsOnce()
        local f = LP.NewsFrame()
        truthy(f:IsShown(), "shown")
        eq(f.since, LP.NEWS[3].version, "only what is newer than the version seen last")
        f:GetScript("OnShow")(f)   -- (the fake frame does not call it itself)
        local shown = LP.NewsShownText()
        truthy(shown:find(LP.NEWS[2].version, 1, true), "the window text has the version in between")
        truthy(shown:find(LP.L["Version"] .. " " .. LP.NEWS[3].version, 1, true) == nil, "and not the one seen last")
        LP.HideNews()
        LP.ShowNews()
        eq(f.since, nil, "the button of the settings: the whole list")
        LP.HideNews()
    end)
    LP.db.newsSeen, LP.version, LP.selfTesting, LP.db.newsNever = keepSeen, keepVersion, keepSelf, keepNever
    LP.db.newsPrev = keepPrev
    if not ok then error(err, 0) end
end)
T("news: a note comes last in the window text of a version", function()
    local e = LP.NewsEntry("1.5.1")
    truthy(e and e.en.note and #e.en.note == 1 and #e.de.note == 1, "1.5.1 has a note in both languages")
    local keep = LP.db.lang
    LP.SetLanguage("en")
    local body = LP.NewsBody(e)
    local note = body:find(LP.L["Note"], 1, true)
    truthy(note, "the heading of the note")
    truthy(note > body:find(LP.L["Fixed"], 1, true), "after the fixed list")
    truthy(body:find(e.en.note[1], 1, true) > note, "the sentence follows its heading")
    LP.SetLanguage(keep)
end)
T("news: every version has its own bar colour, and they repeat", function()
    local function col(i) local r, g, b = LP.NewsBarColor(i) return r .. "," .. g .. "," .. b end
    for i = 1, 4 do truthy(col(i) ~= col(i + 1), "version " .. i .. " and the next one have the same colour") end
    local n = 1
    while col(n + 1) ~= col(1) and n < 50 do n = n + 1 end
    truthy(n < 50 and n >= 3, "the colours repeat after a few versions, not " .. n)
    eq(col(n + 1), col(1), "and then start again")
end)
T("news: the versions of the last update are marked New", function()
    local db = LP.db
    local keep = db.newsPrev
    local ok, err = pcall(function()
        db.newsPrev = nil
        truthy(LP.NewsIsNew(LP.NEWS[1].version), "no earlier version known: the newest one is marked")
        falsy(LP.NewsIsNew(LP.NEWS[2].version), "and only that one")
        db.newsPrev = LP.NEWS[3].version
        truthy(LP.NewsIsNew(LP.NEWS[1].version) and LP.NewsIsNew(LP.NEWS[2].version), "newer than the version seen before: marked")
        falsy(LP.NewsIsNew(LP.NEWS[3].version), "the version seen before: not marked")
        falsy(LP.NewsIsNew(LP.NEWS[4].version), "older ones: not marked")
        LP.ShowNews()
        local f = LP.NewsFrame()
        f:GetScript("OnShow")(f)
        local shown = LP.NewsShownText()
        truthy(shown:find(LP.NEWS[1].version .. "  |cff4de88a* " .. LP.L["New"], 1, true), "the heading of a new version has the mark")
        falsy(shown:find(LP.NEWS[4].version .. "  |cff4de88a", 1, true), "an old one has none")
        LP.HideNews()
    end)
    db.newsPrev = keep
    if not ok then error(err, 0) end
end)
T("news: the window opens once after an update, not in a fight, not on a new installation", function()
    local db = LP.db
    local keepPrev = db.newsPrev
    local keep = { seen = db.newsSeen, never = db.newsNever, version = LP.version, selfTesting = LP.selfTesting, sleeps = LP.SleepsNow }
    local ok, err = pcall(function()
        LP.version = LP.NEWS[1].version   -- a version that has an entry
        LP.selfTesting = false
        local f
        db.newsSeen = "0.0.1"
        LP.ShowNewsOnce()
        f = LP.NewsFrame()
        truthy(f and f:IsShown(), "after an update: shown")
        eq(db.newsSeen, LP.version, "and remembered")
        eq(db.newsPrev, "0.0.1", "the version seen before is kept for the New marks")
        LP.HideNews()
        falsy(f:IsShown(), "closed")
        LP.ShowNewsOnce()
        falsy(f:IsShown(), "the second time: not shown")
        -- a development build (older than the newest entry) shows the newest entry
        LP.HideNews()
        LP.version = "1.2.5"   -- (no entry: that version had no change for players)
        db.newsSeen = "0.0.1"
        LP.ShowNewsOnce()
        truthy(f:IsShown(), "a build older than the newest entry: the newest entry is shown")
        LP.HideNews()
        LP.version = LP.NEWS[1].version
        -- a fight: it stays for the next time
        db.newsSeen = "0.0.1"
        LP.SleepsNow = function() return true end
        LP.ShowNewsOnce()
        falsy(f:IsShown(), "in a fight: not shown")
        eq(db.newsSeen, "0.0.1", "and not remembered")
        LP.SleepsNow = keep.sleeps
        -- the self tests never open it
        LP.selfTesting = true
        LP.ShowNewsOnce()
        falsy(f:IsShown(), "while the self tests run: not shown")
        LP.selfTesting = false
        -- a version without an entry (and newer than all of them): remembered, nothing to show
        LP.version = "99.9.9"
        db.newsSeen = "0.0.1"
        LP.ShowNewsOnce()
        falsy(f:IsShown(), "no entry for this version: nothing shown")
        eq(db.newsSeen, "99.9.9", "but remembered")
        -- a new installation: the current version counts as seen
        local fresh = {}
        LP.InitNews(fresh, true)
        eq(fresh.newsSeen, LP.version, "new installation: seen")
        local old = {}
        LP.InitNews(old, false)
        eq(old.newsSeen, nil, "data of an older version: not seen")
        local set = { newsSeen = "1.0.0" }
        LP.InitNews(set, true)
        eq(set.newsSeen, "1.0.0", "an existing value stays")
        LP.InitNews(nil, true)
        -- the button of the settings and the combat close
        LP.ShowNews()
        truthy(f:IsShown(), "shown by the button")
        LP.HideNews()
        falsy(f:IsShown(), "closed for a fight")
        -- "Never show this again"
        LP.version = LP.NEWS[1].version
        db.newsNever = false
        LP.ShowNews()
        falsy(f.never:GetChecked(), "the box is not ticked")
        f.never:SetChecked(true)
        f.never:GetScript("OnClick")(f.never)
        eq(db.newsNever, true, "ticked: remembered")
        LP.HideNews()
        db.newsSeen = "0.0.1"
        LP.ShowNewsOnce()
        falsy(f:IsShown(), "never again: it does not open by itself")
        eq(db.newsSeen, LP.version, "but this version counts as seen")
        f.never:SetChecked(false)
        LP.ShowNews()
        f:GetScript("OnShow")(f)   -- (the game calls it when the window is shown; the stand-in frames do not)
        truthy(f:IsShown(), "the button of the settings still opens it")
        truthy(f.never:GetChecked(), "and the box shows that it is ticked")
        f.never:SetChecked(false)
        f.never:GetScript("OnClick")(f.never)
        eq(db.newsNever, false, "unticked: remembered")
        LP.HideNews()
    end)
    db.newsSeen, db.newsNever, LP.version, LP.selfTesting, LP.SleepsNow = keep.seen, keep.never, keep.version, keep.selfTesting, keep.sleeps
    db.newsPrev = keepPrev
    if LP.NewsFrame() then LP.HideNews() end
    if not ok then error(err, 0) end
end)
T("whole names: group members come with both parts of their name", function()
    local keepIn = LP.InGroup
    LP.InGroup = function() return true end
    WithGame({ UnitName = function(u) if u == "party1" then return "Anna", "Silver" elseif u == "party2" then return "Bob", "" elseif u == "party3" then return "Cy" end end }, function()
        local m = LP.GroupMembers()
        eq(#m, 3, "three members")
        eq(m[1], "Anna-Silver", "both parts")
        eq(m[2], "Bob", "an empty second part: the plain name")
        eq(m[3], "Cy", "no second part: the plain name")
    end)
    LP.InGroup = function() return false end
    eq(#LP.GroupMembers(), 0, "not in a group: nobody")
    LP.InGroup = keepIn
end)
T("whole names: the whole name is found for a short one", function()
    local keepTrade = LP.tradeFull
    Sandbox(nil, function()
        LP.requests = { { name = "Eve", sender = "Eve-Stone", status = "done", time = 0 }, { name = "Fay", sender = "Fay", status = "done", time = 0 } }
        eq(LP.FullName("Eve"), "Eve-Stone", "from the order")
        LP.InGroup = function() return true end
        WithGame({ UnitName = function(u) if u == "party1" then return "Eve", "Other" end end }, function()
            eq(LP.FullName("Eve"), "Eve-Stone", "the order comes before the group")
        end)
        WithGame({ UnitName = function(u) if u == "party1" then return "Anna", "Silver" end end, IsLeader = function() return true end }, function()
            eq(LP.FullName("Anna"), "Anna-Silver", "from the group")
            eq(LP.FullName("Fay"), "Fay", "an order without a second part: as it is")
        end)
        LP.InGroup = function() return false end
        LP.tradeFull = "Cora-Moon"
        eq(LP.FullName("Cora"), "Cora-Moon", "from the trade window")
        eq(LP.FullName("Dan"), "Dan", "another player does not get her second part")
        eq(LP.FullName(nil), nil, "nobody")
    end)
    LP.tradeFull = keepTrade
end)
T("whole names: inviting uses the whole name", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            local r = Request("Anna", "new", { sender = "Anna-Silver" })
            LP.requests = { r }
            LP.pending = nil
            LP.TryInvite(r)
            eq(sent.invites[1], "Anna-Silver", "the whole name is invited, not the short one")
            LP.pending = nil
        end)
    end)
end)
T("whole names: the thank-you for a trade partner without an order goes to the whole name", function()
    local keepTrade = LP.tradeFull
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks, db.finder.enabled = true, true
            LP.requests = {}
            LP.partner = nil
            LP.tradeFull = "Cora-Moon"
            LP.HandleTip("Cora", 5000)
            eq(sent.whispers[1].name, "Cora-Moon", "the whole name")
        end)
    end)
    LP.tradeFull = keepTrade
end)
T("whole names: the trade window gives the whole name of the partner", function()
    local keepTrade = LP.tradeFull
    Sandbox(nil, function()
        WithGame({ UnitName = function(u) if u == "NPC" then return "Cora", "Moon" end end,
                   GetMoney = function() return 1000 end, GetTargetTradeMoney = function() return 0 end }, function()
            LP.Dispatch("TRADE_SHOW")
            eq(LP.tradeFull, "Cora-Moon", "both parts")
            LP.Dispatch("TRADE_CLOSED")
        end)
        WithGame({ UnitName = function(u) if u == "NPC" then return "Dan" end end,
                   GetMoney = function() return 1000 end, GetTargetTradeMoney = function() return 0 end }, function()
            LP.Dispatch("TRADE_SHOW")
            eq(LP.tradeFull, nil, "a partner without a second part: nothing to remember")
            LP.Dispatch("TRADE_CLOSED")
        end)
    end)
    LP.tradeFull = keepTrade
end)
T("whole names: the greeting goes to the whole name", function()
    local keepIn, keepGreeted = LP.InGroup, LP.greeted
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.enabled, db.finder.welcome = true, true
            LP.partner, LP.pending = nil, nil
            LP.greeted = {}
            LP.InGroup = function() return true end
            WithGame({ UnitName = function(u) if u == "party1" then return "Anna", "Silver" end end, IsLeader = function() return true end }, function()
                LP.GreetNewMembers()
                eq(sent.whispers[1].name, "Anna-Silver", "the whole name")
            end)
        end)
    end)
    LP.InGroup, LP.greeted = keepIn, keepGreeted
end)
T("invite: a player who does not join in time is given up, the next request is invited", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            eq(LP.INVITE_WAIT, 20, "20 seconds to join")
            local timers = {}
            LP.After = function(d, fn) timers[#timers + 1] = { d = d, fn = fn } end   -- (Real puts the old one back)
            local a, b = Request("Anna", "queued"), Request("Bert", "queued")
            LP.requests = { b, a }   -- Anna asked first
            db.finder.enabled = true
            LP.pending = nil
            LP.TryInvite(a)
            eq(a.status, "invited", "Anna is invited")
            eq(LP.pending, a, "and awaited")
            local t20
            for _, t in ipairs(timers) do if t.d == LP.INVITE_WAIT then t20 = t end end
            truthy(t20, "the wait is planned with this time")
            t20.fn()
            eq(a.status, "timeout", "Anna did not join: given up")
            eq(sent.invites[#sent.invites], "Bert", "the next request is invited")
            eq(LP.pending, b, "and now he is the one who is awaited")
            LP.pending = nil
        end)
    end)
end)
T("log: 'also print to chat' prints nothing while the self tests run", function()
    local db = LP.db
    local keepChat, keepDebug, keepSelf, keepKey = db.debugChat, db.debug, LP.selfTesting, LP.lastDebugKey
    local lines = 0
    db.debugChat, db.debug = true, true
    local ok, err = pcall(function()
        WithGame({ AddChatLine = function() lines = lines + 1 end }, function()
            LP.selfTesting = false
            LP.lastDebugKey = nil
            LP.Debug("test", "chat line check A")
            eq(lines, 1, "normal operation: the line goes to chat")
            LP.selfTesting = true
            LP.lastDebugKey = nil
            LP.Debug("test", "chat line check B")
            eq(lines, 1, "self test running: nothing goes to chat")
        end)
    end)
    db.debugChat, db.debug, LP.selfTesting, LP.lastDebugKey = keepChat, keepDebug, keepSelf, keepKey
    if not ok then error(err, 0) end
end)
T("test mode end to end: two customers, pick, tip, thanks, one leaves, the other is served and leaves, reset", function()
    local keepWhisper, keepAfter = LP.Whisper, LP.After
    local ok, err = pcall(Sandbox, nil, function(db)
        local whispers, timers = {}, {}
        LP.Whisper = function(n) whispers[#whispers + 1] = n end
        LP.After = function(d, fn) timers[#timers + 1] = { d = d, fn = fn } end
        local function Run(delay) for _, t in ipairs(timers) do if t.d == delay then t.fn() end end end
        db.finder.autoLeave, db.finder.thanks, db.finder.welcome, db.finder.leaveDelay = true, true, true, 5
        LP.SimulateReset()   -- the numbering starts at 1
        local r1 = LP.SimulateChat("LF rogue to open a bronze lockbox pls", false)
        local r2 = LP.SimulateChat("LF rogue to open an iron lockbox pls", false)
        eq(r1.name, "Testplayer1", "numbered from 1")
        eq(r2.name, "Testplayer2", "the second request")
        -- both join, one after the other; the oldest request is served first
        LP.SimulateJoin()
        eq(LP.partner, r1.name, "the oldest request joins first")
        LP.SimulateJoin()
        eq(LP.partner, r1.name, "and stays the customer who is served first")
        eq(r2.status, "grouped", "the second one is in the group too")
        eq(#LP.simGroup, 2, "two simulated players")
        eq(LP.simTarget, r1.name, "the first one is the target")
        truthy(LP.OthersInGroup(), "there are others in the group")
        eq(whispers[#whispers - 1], r1.sender, "the first one was greeted, by his whole name")
        eq(whispers[#whispers], r2.sender, "and the second one too")
        -- a trade with the first one: box, tip
        eq(r1.boxes, 0, "no box yet")
        LP.SimulateTip(12500)
        eq(r1.boxes, 1, "the box is on his order")
        eq(r2.boxes, 0, "not on the other one")
        eq(r1.tipTotal, 12500, "the tip too")
        eq(r1.thanked, false, "the thank-you waits while he is in the group")
        truthy(LP.leaveAt, "a leave is planned")
        Run(5)
        eq(LP.partner, r1.name, "others are in the group: Picky stays")
        truthy(r1.thanked, "but he is thanked")
        eq(r2.thanked, nil, "the other one has not tipped yet: nothing to thank")
        -- a trade with the second one
        LP.SimTargetCycle()
        eq(LP.simTarget, r2.name, "the target moved to the second customer")
        LP.SimulateNoTip()
        eq(r2.boxes, 1, "a trade without a tip counts a box for him")
        eq(r1.boxes, 1, "and none for the first")
        LP.SimulateTip(500)
        eq(r2.tipTotal, 500, "his tip is on his order")
        eq(r2.thanked, false, "his thank-you waits for the end of the trade")
        timers = {}
        LP.ScheduleLeave(5)
        Run(5)
        truthy(r2.thanked, "the leave timer thanks him too: others are in the group, but he tipped")
        eq(LP.partner, r1.name, "and Picky stays")
        -- the first one leaves: the second is served next
        LP.SimTargetCycle()
        eq(LP.simTarget, r1.name, "target: the first one")
        truthy(LP.greeted[LP.Short(r1.name):lower()], "he was greeted")
        timers = {}
        LP.SimulateLeave()
        falsy(LP.greeted[LP.Short(r1.name):lower()], "after leaving he would be greeted again")
        eq(LP.simTarget, r2.name, "the target is the one who is left")
        eq(r1.status, "done", "his order is done")
        eq(LP.partner, r2.name, "the second one is the customer now")
        eq(#LP.simGroup, 1, "one player is left")
        truthy(LP.pickedForPartner, "he was served already")
        truthy(LP.leaveAt, "so the leave is planned")
        Run(5)
        eq(LP.partner, nil, "alone with the last customer: Picky left")
        eq(r2.status, "done", "his order is done")
        truthy(r2.thanked, "he was thanked")
        eq(#LP.simGroup, 0, "the simulated group is gone")
        -- reset
        LP.SimulateChat("LF rogue to open a bronze lockbox pls", false)
        LP.SimulateJoin()
        eq(#LP.simGroup, 1, "a customer is in the group")
        LP.SimulateReset()
        eq(LP.partner, nil, "reset: no customer")
        eq(#LP.simGroup, 0, "reset: nobody in the group")
        for _, r in ipairs(LP.requests) do falsy(r.sim, "reset: no simulated request is left") end
        eq(LP.SimulateChat("LF rogue to open a bronze lockbox pls", false).name, "Testplayer1", "reset: numbered from 1 again")
        LP.SimulateReset()
    end)
    LP.Whisper, LP.After = keepWhisper, keepAfter
    if not ok then error(err, 0) end
end)
T("customers: the second customer joins by roster, boxes and tips go to the trade partner, the next one takes over", function()
    local keepWith = LP.InGroupWith
    local ok, err = pcall(Sandbox, nil, function(db)
        Real(function(sent)
            db.finder.enabled, db.finder.thanks, db.finder.autoLeave = true, true, false
            local a, b = Request("Anna", "new"), Request("Bert", "new")
            LP.requests = { b, a }   -- newest first
            local here = { Anna = true }
            LP.InGroup = function() return true end
            LP.GroupCount = function() return 1 + (here.Anna and 1 or 0) + (here.Bert and 1 or 0) end
            LP.InGroupWith = function(n) return here[LP.Short(n)] or false end
            truthy(LP.CheckRoster(), "Anna is in the group")
            eq(LP.partner, "Anna", "she is the customer")
            here.Bert = true
            truthy(LP.CheckRoster(), "Bert joins later")
            eq(LP.partner, "Anna", "Anna is still served first")
            eq(b.status, "grouped", "Bert is a customer too")
            falsy(LP.CheckRoster(), "nothing new")
            eq(#sent.whispers, 2, "both were greeted")
            -- Bert trades: the box and the tip are his
            LP.tradePartner = "Bert"
            LP.OnPickSuccess(true)
            LP.tradePartner = nil
            eq(b.boxes, 1, "the box is on Bert's order")
            eq(a.boxes, 0, "not on Anna's")
            falsy(LP.pickedForPartner, "Anna was not served")
            LP.HandleTip("Bert", 700, true)
            eq(b.tipTotal, 700, "Bert's tip")
            eq(b.thanked, false, "his thank-you waits while he is in the group")
            -- Anna leaves: Bert is next, he was served already
            here.Anna = nil
            LP.HandleLeave()
            eq(a.status, "done", "Anna is done")
            eq(LP.partner, "Bert", "Bert is the customer now")
            truthy(LP.pickedForPartner, "Bert was served")
            -- Bert's group is gone: he is done and thanked
            LP.EndAllCustomers()
            LP.HandleLeave()
            eq(b.status, "done", "Bert is done")
            truthy(b.thanked, "and thanked")
            eq(LP.partner, nil, "nobody is left")
            -- three customers who are all there at once: the oldest is served first, all are customers, the next one is the oldest left
            local c1, c2, c3 = Request("Cora", "new"), Request("Dan", "new"), Request("Eva", "new")
            LP.requests = { c3, c2, c1 }
            here = { Cora = true, Dan = true, Eva = true }
            truthy(LP.CheckRoster(), "all three are there")
            eq(LP.partner, "Cora", "the oldest request is served first")
            eq(c2.status, "grouped", "the second is a customer")
            eq(c3.status, "grouped", "the third is a customer")
            here.Cora = nil
            LP.HandleLeave()
            eq(LP.partner, "Dan", "the oldest of the others is next")
            -- a trade partner who is no customer of the group does not take the box
            local d = Request("Gone", "done")
            LP.requests = { d, c3, c2, c1 }
            LP.tradePartner = "Gone"
            LP.OnPickSuccess(true)
            LP.tradePartner = nil
            eq(d.boxes, nil, "the box is not on a finished order")
            eq(c2.boxes, 1, "but on the customer who is served")
            -- a member of the group who is no customer trades with me: no box for the served customer, nobody is served, no leave
            local keepGroupWith = LP.InGroupWith
            LP.InGroupWith = function(n) return LP.Short(n) == "Stranger" or keepGroupWith(n) end
            local before = c2.boxes
            LP.pickedForPartner = false
            LP.tradePartner = "Stranger"
            LP.OnPickSuccess(true)
            LP.tradePartner = nil
            LP.InGroupWith = keepGroupWith
            eq(c2.boxes, before, "the served customer gets no box for a stranger's trade")
            falsy(LP.pickedForPartner, "and is not marked as served")
            -- a trade with a waiting customer plans the leave (leaving is checked later: others in the group)
            db.finder.autoLeave = true
            LP.leaveAt = nil
            LP.HandleTradeComplete("Eva")
            truthy(LP.leaveAt, "the trade of a waiting customer plans the leave too")
            LP.CancelLeave()
        end)
    end)
    LP.InGroupWith = keepWith
    if not ok then error(err, 0) end
end)
T("customers: a customer who left the group is noticed by the roster, the first one or a waiting one", function()
    local keepWith, keepAfter = LP.InGroupWith, LP.After
    local ok, err = pcall(Sandbox, nil, function(db)
        Real(function(sent)
            db.finder.thanks, db.finder.autoLeave = true, false
            local a, b, c = Request("Anna", "grouped"), Request("Bert", "grouped"), Request("Cora", "grouped")
            LP.requests = { c, b, a }
            LP.partner = "Anna"
            local here = { Anna = true, Bert = true, Cora = true }
            LP.InGroup = function() return true end
            LP.InGroupWith = function(n) return here[LP.Short(n)] or false end
            local timers = {}
            LP.After = function(d, fn) timers[#timers + 1] = { d = d, fn = fn } end
            local function Roster()
                timers = {}
                FireEvent("GROUP_ROSTER_UPDATE")
                for _, t in ipairs(timers) do if t.d == 2 and t.fn ~= LP.GreetNewMembers then t.fn() end end
            end
            here.Bert = nil
            Roster()
            eq(b.status, "done", "Bert left the group: his order is done")
            eq(LP.partner, "Anna", "Anna is still the customer")
            here.Anna = nil
            Roster()
            eq(a.status, "done", "Anna left: done")
            eq(LP.partner, "Cora", "Cora is the customer now")
            eq(c.status, "grouped", "and still in the group")
        end)
    end)
    LP.InGroupWith, LP.After = keepWith, keepAfter
    if not ok then error(err, 0) end
end)
T("customers: a waiting customer who leaves is thanked and done, the first one stays", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks = true
            local a, b = Request("Anna", "grouped", { tipTotal = 0 }), Request("Bert", "grouped", { tipTotal = 800 })
            LP.requests = { b, a }
            LP.partner = "Anna"
            LP.HandleCoLeave(b)
            eq(b.status, "done", "Bert is done")
            truthy(b.thanked, "Bert was thanked")
            eq(LP.partner, "Anna", "Anna is still the customer")
            eq(a.status, "grouped", "and in the group")
            LP.HandleCoLeave(nil)   -- nobody: no error
            local c = Request("Cora", "grouped")
            LP.requests = { c, a }
            LP.EndAllCustomers()
            eq(c.status, "done", "everyone but the first is ended")
            eq(a.status, "grouped", "the first is ended by HandleLeave")
        end)
    end)
end)
T("customers: the pop-up of a waiting customer is valid while he is in the group and thanks only", function()
    Sandbox(nil, function(db)
        Real(function(sent)
            db.finder.thanks = true
            local a, b = Request("Anna", "grouped"), Request("Bert", "grouped", { tipTotal = 800 })
            LP.requests = { b, a }
            LP.partner = "Anna"
            LP.InGroup = function() return true end
            LP.GroupCount = function() return 3 end
            truthy(LP.IsGroupedCustomer("Bert"), "Bert is a customer in the group")
            falsy(LP.IsGroupedCustomer("Fremder"), "a stranger is not")
            TOAST.Trade("Bert", 800)
            truthy(Field(ToastFrame(), "valid")(), "the pop-up of a waiting customer is valid")
            Field(ToastFrame(), "onClick")()
            eq(sent.leaves, 0, "others in the group: no leave")
            eq(#sent.whispers, 1, "but Bert is thanked")
            truthy(b.thanked, "his order says so")
            eq(a.thanked, nil, "not Anna")
            b.status = "done"
            falsy(Field(ToastFrame(), "valid")(), "after he left it is not valid any more")
            TOAST.Dismiss()
        end)
    end)
end)
T("simulation: the simulated players have a whole name, inviting and the log use it", function()
    local keepInvite, keepDebug = LP.Invite, LP.Debug
    local ok, err = pcall(Sandbox, nil, function(db)
        local invited, status = {}, nil
        LP.Invite = function(n) invited[#invited + 1] = n end
        LP.Debug = function(cat, fmt, ...) if cat == "sim" and fmt:find("^group:") then status = fmt:format(...) end end
        db.finder.autoInvite, db.finder.inviteUnknown, db.finder.onlyWhenFree = true, true, false
        LP.SimulateReset()
        local r = LP.SimulateChat("LF rogue to open a bronze lockbox pls", false)
        eq(r.sender, "Testplayer1-Moon", "the sender has both parts")
        eq(r.name, "Testplayer1", "the short name stays for the lists")
        eq(invited[1], "Testplayer1-Moon", "the invite uses the whole name")
        LP.SimulateJoin()
        truthy(status and status:find("Testplayer1-Moon", 1, true), "the group line names the whole name")
        local r2 = LP.SimulateChat("LF rogue to open a bronze lockbox pls", false)
        eq(r2.sender, "Testplayer2-Stone", "the next one has another second part")
        LP.SimulateReset()
    end)
    LP.Invite, LP.Debug = keepInvite, keepDebug
    if not ok then error(err, 0) end
end)
T("simulation: a waiting customer leaves, the first one stays; a trade shows the pop-up", function()
    local keepAfter = LP.After
    local ok, err = pcall(Sandbox, nil, function(db)
        LP.After = function() end
        db.finder.autoLeave, db.finder.thanks = false, true
        db.ui.toast = true
        LP.SimulateReset()
        local r1 = LP.SimulateChat("LF rogue to open a bronze lockbox pls", false)
        local r2 = LP.SimulateChat("LF rogue to open an iron lockbox pls", false)
        LP.SimulateJoin()
        LP.SimulateJoin()
        eq(#LP.simGroup, 2, "two customers")
        LP.SimTargetCycle()
        eq(LP.simTarget, r2.name, "target: the second")
        LP.SimulateNoTip()
        eq(Field(ToastFrame(), "key"), "trade:" .. r2.name, "the trade ends with the pop-up of that customer")
        TOAST.Dismiss()
        LP.SimulateLeave()
        eq(r2.status, "done", "the waiting customer is done")
        eq(LP.partner, r1.name, "the first one is still the customer")
        eq(#LP.simGroup, 1, "one is left")
        eq(LP.simTarget, r1.name, "the target is the first one")
        LP.SimulateReset()
    end)
    LP.After = keepAfter
    if not ok then error(err, 0) end
end)
T("simulation: leaving the test mode empties the simulated group", function()
    local keepDebug = LP.db.debug
    Sandbox(nil, function()
        LP.simGroup, LP.simTarget = { "A", "B" }, "A"
        LP.SetTestMode(false)
        eq(#LP.simGroup, 0, "emptied")
        eq(LP.simTarget, nil, "no target")
    end)
    LP.db.debug = keepDebug
end)
T("simulation: the target button text names the target", function()
    Sandbox(nil, function()
        LP.simGroup, LP.simTarget = {}, nil
        truthy(LP.SimTargetText():find("-", 1, true), "nobody: a dash")
        LP.SimAdd("Guest7")
        truthy(LP.SimTargetText():find("Guest7", 1, true), "the target's name")
        LP.SimClear()
    end)
end)
T("live checks: the result is handed back (one chat message with the test result)", function()
    local keepAfter = LP.After
    local function Fake(shown) return setmetatable({ Hide = function() end, IsShown = function() return shown end }, { __index = function() return function() end end }) end
    local ok, err = pcall(function()
        local got, calls = "unset", 0
        LP.After = function(_, fn) fn() end   -- no waiting
        eq(LP.LiveChecks(function(bad) got = bad calls = calls + 1 end, false), false, "no click area: nothing started")
        eq(got, nil, "told at once that nothing ran")
        eq(calls, 1, "exactly once")
        got, calls = "unset", 0
        eq(LP.LiveChecks(function(bad) got = bad calls = calls + 1 end, Fake(false)), true, "started")
        eq(type(got), "table", "the list of problems")
        eq(#got, 0, "no problems")
        eq(calls, 1, "exactly once")
        got = nil
        LP.LiveChecks(function(bad) got = bad end, Fake(true))
        eq(#got, 1, "a click area that came back is a problem")
        LP.LiveChecks(nil, Fake(false))   -- no callback is fine
    end)
    LP.After = keepAfter
    if not ok then error(err, 0) end
end)
T("words: a name is cleaned and checked", function()
    eq(LP.NormalizeWord("  Zorro   BOX "), "zorro box", "trimmed, lowercase, one space")
    eq(LP.NormalizeWord("ПРИВЕТ"), "привет", "Cyrillic is lowercased")
    eq(LP.NormalizeWord("ищ"), "ищ", "two letters of another alphabet are enough")
    eq(LP.NormalizeWord("abc"), "abc", "three letters")
    eq(LP.NormalizeWord("uc"), "uc", "two ASCII letters are enough (the cities UC and TB)")
    eq((LP.NormalizeWord("a")), nil, "one ASCII letter is too short")
    eq((LP.NormalizeWord("")), nil, "empty")
    eq((LP.NormalizeWord("   ")), nil, "only spaces")
    eq((LP.NormalizeWord(("x"):rep(40))), ("x"):rep(40), "the longest word")
    eq((LP.NormalizeWord(("x"):rep(41))), nil, "one letter too long")
    eq((LP.NormalizeWord(("я"):rep(40))), ("я"):rep(40), "letters are counted, not bytes")
    eq((LP.NormalizeWord("a|cff")), nil, "no color codes")
    eq((LP.NormalizeWord("ab\1cd")), nil, "no control characters")
    eq((LP.NormalizeWord("ab,cd")), nil, "no commas (the import splits there)")
    eq((LP.NormalizeWord("ab;cd")), nil, "no semicolons (the import splits there)")
    eq((LP.NormalizeWord("я")), nil, "one letter is too short in every alphabet")
    eq((LP.NormalizeWord(nil)), nil, "not a text")
end)

T("words: an own word of every group changes the decision (one signal each)", function()
    WithWords(function()
        -- rogue word
        falsy(Req("zorro kiste"), "unknown rogue word: no request")
        truthy(LP.AddWord("rogue", "zorro"), "added")
        truthy(Req("zorro kiste"), "rogue word")
        -- box word
        falsy(Req("schurke plork"), "unknown box word")
        truthy(LP.AddWord("lock", "plork"))
        truthy(Req("schurke plork"), "box word")
        -- open word
        falsy(Req("schurke fnord"), "unknown open word")
        truthy(LP.AddWord("open", "fnord"))
        truthy(Req("schurke fnord"), "open word (with a rogue word)")
        -- request word (the rogue is not named: a request word and an open word are needed)
        falsy(Req("kiste vorp öffnen"), "unknown request word")
        truthy(LP.AddWord("seek", "vorp"))
        truthy(Req("kiste vorp öffnen"), "request word")
        -- ignore word
        truthy(Req("schurke kiste blarg"), "nothing wrong yet")
        truthy(LP.AddWord("excl", "blarg"))
        falsy(Req("schurke kiste blarg"), "ignore word for groups")
        -- ad word
        truthy(Req("schurke kiste quux"), "nothing wrong yet")
        truthy(LP.AddWord("ad", "quux"))
        falsy(Req("schurke kiste quux"), "ad word")
    end)
    truthy(Req("schurke kiste"), "the live lists are back to the built-in words")
    falsy(Req("zorro kiste"), "own words are gone after the test")
end)

T("own words: found at the start of a word, not in the middle of one", function()
    local function At(str, w) return LP.FindOwn(str, w) end
    eq(At("lock", "lock"), 1, "the whole message")
    eq(At("a lock", "lock"), 3, "after a space")
    eq(At("a lock.", "lock"), 3, "before a full stop")
    eq(At("a lockbox", "lock"), 3, "a word may go on (endings, compounds)")
    eq(At("a (lock)", "lock"), 4, "after a bracket")
    eq(At("clock", "lock"), nil, "inside a word")
    eq(At("unlocked", "lock"), nil, "after a prefix")
    eq(At("clock lock", "lock"), 7, "the second place is the right one")
    eq(At("a1lock", "lock"), nil, "after a digit")
    eq(At("a2b lock", "lock"), 5, "digits elsewhere do not matter")
    eq(At("clock", "/w"), nil, "(sanity: other word)")
    eq(At("hi /w me", "/w"), 4, "a word that starts with a symbol is found anywhere")
    eq(At("hi/w me", "/w"), 3, "also behind a letter")
    eq(At("мойсундук", "сундук"), nil, "Cyrillic: inside a word")
    eq(At("мой сундук", "сундук"), 8, "Cyrillic: after a space")
    eq(At("сундуки", "сундук"), 1, "Cyrillic: an ending is fine")
    eq(At("«сундук»", "сундук"), 3, "Cyrillic: after a quotation mark (C2 xx is no letter)")
    eq(At("— сундук", "сундук"), 5, "Cyrillic: after a dash (E2 xx is no letter)")
    eq(At("\240\159\152\128сундук", "сундук"), 5, "Cyrillic: after an emoji")
    eq(At("éclock", "clock"), nil, "an accented letter in front is a letter")
    eq(At("日本語の箱があります", "箱"), 13, "Chinese and Japanese: found anywhere")
    eq(At("3x lock", "lock"), 4, "a digit before a space")
    for _, c in ipairs({ "0", "9", "a", "z", "A", "Z" }) do eq(At(c .. "lock", "lock"), nil, "the character " .. c .. " in front is a letter or digit") end
    for _, c in ipairs({ "/", "@", "[", "`", "{", ":" }) do eq(At(c .. "lock", "lock"), 2, "the character " .. c .. " in front is no letter") end
    eq(At("—сундук", "сундук"), 4, "Cyrillic: straight behind a dash (E2 xx is no letter)")
    eq(At("日сундук", "сундук"), nil, "Cyrillic: behind a 3-byte letter (the walk goes back to its first byte)")
end)

T("own words: a stem inside a word is no hit (lock in clock), but a word beginning with it is", function()
    WithWords(function()
        truthy(LP.AddWord("lock", "plork"))
        truthy(Req("schurke plork"), "the word")
        truthy(Req("schurke plorks"), "an ending")
        falsy(Req("schurke xplork"), "inside another word")
        truthy(LP.AddWord("rogue", "zorro"))
        falsy(Req("unzorro plork"), "a rogue word inside a word")
        truthy(LP.AddWord("open", "fnord"))
        falsy(Req("schurke abcfnord"), "an open word inside a word: nothing found")
    end)
end)

T("own words: the built-in words are still found inside words", function()
    truthy(Req("schurke kisteaufknacken"), "built-in substring words are unchanged")
    WithWords(function()
        falsy((LP.AddWord("lock", "kiste")), "a built-in word cannot be added again")
        LP.db.words.lock = { add = { "kiste" }, off = {} }   -- but saved data could hold one: it keeps its meaning (found anywhere)
        LP.RebuildWords()
        truthy(Req("schurke schatzkiste"), "a built-in word that is also in the saved own words")
    end)
end)

T("own words: an own box material is found at the start of a word only", function()
    WithWords(function()
        truthy(LP.AddWord("mats", "Zinn 40"))
        local _, req = LP.Analyze("suche schurke zinnkiste", false)
        eq(req, 40, "at the start")
        local _, req2 = LP.Analyze("suche schurke kiste abczinn", false)
        eq(req2, nil, "inside a word")
        LP.SetLanguage(LP.db.lang)
    end)
end)

T("sentence tester: names the words that made each signal", function()
    WithWords(function()
        truthy(LP.AddWord("rogue", "zorro"))
        local r = LP.ExplainSentence("zorro kiste")
        truthy(r.matched and r.matched.rogue, "a rogue entry")
        eq(r.matched.rogue[1], "zorro", "the word")
        truthy(r.matched.lock and #r.matched.lock >= 1, "a box word")
        eq(r.matched.lock[1], "kiste", "the box word that matched")
        falsy(r.matched.excl, "no ignore word")
        local r2 = LP.ExplainSentence("zorro kiste kiste")
        eq(#r2.matched.lock, 1, "a word is named once")
        eq(#LP.ExplainSentence("rogue").matched.rogue, 1, "a word that is looked up twice in a row is named once")
    end)
    eq(LP.ExplainSentence("hallo").matched.lock, nil, "nothing found, nothing named")
end)

T("words: a request word is also a word that says somebody is ASKING (so an offer phrase is no ad)", function()
    WithWords(function()
        falsy((LP.Analyze("plorp schurke kiste tip whatever", false)), "offer phrase and nobody asks: an ad")
        truthy(LP.AddWord("seek", "plorp"))
        truthy((LP.Analyze("plorp schurke kiste tip whatever", false)), "somebody asks: a request")
    end)
end)

T("words: a whole language by own words (Polish), also in capital letters", function()
    WithWords(function()
        falsy(Req("szukam łotrzyka skrzynia"), "unknown language")
        truthy(LP.AddWord("rogue", "łotrzyk"))
        truthy(LP.AddWord("lock", "skrzyni"))
        truthy(Req("szukam łotrzyka skrzynia"), "rogue and box")
        truthy(Req("SZUKAM ŁOTRZYKA SKRZYNIA"), "the same in capital letters")
        truthy(Req("Szukam ŁOTRZYKA SKRZYNIA"), "capital letters inside")
    end)
end)

T("words: an own box material gives the skill estimate", function()
    WithWords(function()
        local _, req0 = LP.Analyze("suche schurke zinnkiste", false)
        eq(req0, nil, "no estimate before")
        truthy(LP.AddWord("mats", "Zinn 40"))
        local ok, req, label = LP.Analyze("suche schurke zinnkiste", false)
        truthy(ok, "still a request")
        eq(req, 40, "estimated skill")
        eq(label, "zinn", "label")
        local _, reqB = LP.Analyze("suche schurke bronzekiste", false)
        eq(reqB, 25, "the built-in material still works")
        LP.SetLanguage(LP.db.lang)   -- the box keys are made again: own materials must come back
        local _, reqL = LP.Analyze("suche schurke zinnkiste", false)
        eq(reqL, 40, "after a language change")
        truthy(LP.RemoveWord("mats", "zinn 40"), "removed")
        local _, reqR = LP.Analyze("suche schurke zinnkiste", false)
        eq(reqR, nil, "gone again")
    end)
end)

T("words: a built-in word can be switched off and on again", function()
    WithWords(function()
        truthy(Req("kiste rogue"), "rogue is a built-in rogue word")
        truthy(LP.SetWordOff("rogue", "rogue", true), "switched off")
        falsy(Req("kiste rogue"), "no rogue word left")
        eq(LP.db.words.rogue.off[1], "rogue", "only the difference is saved")
        local built = LP.GroupWords("rogue")
        local found
        for _, e in ipairs(built) do if e.w == "rogue" then found = e end end
        truthy(found and found.off, "the list shows it as off")
        truthy(LP.SetWordOff("rogue", "rogue", false), "switched on again")
        truthy(Req("kiste rogue"), "back")
        eq(#LP.db.words.rogue.off, 0, "nothing saved any more")
        falsy(LP.SetWordOff("rogue", "no such word", true), "a word that is not built in")
        falsy(LP.SetWordOff("mats", "bronz", true), "materials cannot be switched off")
    end)
end)

T("words: adding fails with a reason", function()
    WithWords(function()
        local ok, why = LP.AddWord("rogue", "rogue")
        falsy(ok, "built-in word")
        truthy(why and why ~= "", "a reason")
        truthy(LP.AddWord("rogue", "zorro"))
        local ok2, why2 = LP.AddWord("rogue", "ZORRO")
        falsy(ok2, "twice")
        truthy(why2 and why2 ~= "", "a reason")
        LP.SetWordOff("rogue", "rogue", true)
        local ok3, why3 = LP.AddWord("rogue", "rogue")
        falsy(ok3, "built-in but switched off")
        eq(why3, LP.L["This word is built in. Click it to switch it on again."], "tells to switch it on again (in the language of Picky)")
        falsy((LP.AddWord("nonsense", "zorro")), "unknown group")
        falsy((LP.AddWord("rogue", "")), "empty")
        falsy((LP.AddWord("mats", "bronzo")), "no skill")
        falsy((LP.AddWord("mats", "bronzo 0")), "skill 0")
        falsy((LP.AddWord("mats", "bronzo 301")), "skill 301")
        truthy(LP.AddWord("mats", "bronzo 300"), "skill 300")
        falsy((LP.AddWord("mats", "bronzo 5")), "the same material twice")
        for i = 1, 199 do truthy(LP.AddWord("lock", "wort" .. string.char(97 + math.floor(i / 26), 97 + i % 26)), "filling " .. i) end
        truthy(LP.AddWord("lock", "wortlast"), "the last free place")
        local ok4, why4 = LP.AddWord("lock", "wortzuviel")
        falsy(ok4, "the group is full")
        truthy(why4 and why4 ~= "", "a reason")
        eq(#LP.db.words.lock.add, 200, "exactly the maximum is kept")
        for i = 1, 199 do truthy(LP.AddWord("mats", "stoff" .. string.char(97 + math.floor(i / 26), 97 + i % 26) .. " 10"), "filling materials " .. i) end
        local okM, whyM = LP.AddWord("mats", "stoffzuviel 10")   -- 199 here + "bronzo" from above = 200
        falsy(okM, "the material group is full")
        truthy(whyM and whyM ~= "", "a reason")
    end)
end)

T("words: export of a group holds all built-in words and the own words; import adds the own ones", function()
    WithWords(function()
        local function OwnPart(t) return t:match("# Your own words\n(.*)$") end
        local empty = LP.ExportWords("rogue")
        truthy(empty:find('# Picky chat filter, group "rogue"', 1, true), "a header")
        truthy(empty:find("Lines that start with #", 1, true), "says that comments are ignored")
        truthy(empty:find("\nrogue\n", 1, true), "built-in English word")
        truthy(empty:find("\nschurke\n", 1, true), "built-in German word: all languages are exported")
        eq(OwnPart(empty), nil, "no own words, no own section")
        local a, s = LP.ImportWords("rogue", "zorro\nbandit, x, rogue; Zorro\n\n   \n  neu wort \r\n")
        eq(a, 3, "added: zorro, bandit, neu wort")
        eq(s, 3, "skipped: too short, built in, twice")
        local _, _, why = LP.ImportWords("rogue", "x\nrogue")
        eq(why, LP.L["This word is too short."], "the first reason is given (not the last)")
        local text = LP.ExportWords("rogue")
        eq(OwnPart(text), "zorro\nbandit\nneu wort", "the own words, one per line, in the order they were added")
        truthy(Req("zorro kiste"), "imported words work")
        LP.SetWordOff("rogue", "rogue", true)
        truthy(LP.ExportWords("rogue"):find("\nrogue\n", 1, true), "a built-in word that is switched off is exported too")
        LP.SetWordOff("rogue", "rogue", false)
        LP.ResetWords("rogue")
        falsy(Req("zorro kiste"), "reset")
        local back, skipped = LP.ImportWords("rogue", text)
        eq(back, 3, "the whole export can be imported again: only the own words are new")
        truthy(skipped >= 5, "the built-in words are skipped (not added again)")
        eq(LP.ExportWords("rogue"), text, "the same list")
        -- comment lines are ignored, also when they contain commas
        eq(LP.ImportWords("rogue", "# one, two, three\n  # four; five\nfreund"), 1, "only the word")
        -- materials: one per line, "word skill"; a comma does not separate them
        local am, sm = LP.ImportWords("mats", "zinn 40\nkupfer 30\nkaputt\nblei, 20")
        eq(am, 2, "two materials")
        eq(sm, 2, "one without a skill, one with a comma in the word")
        local mats = LP.ExportWords("mats")
        eq(OwnPart(mats), "zinn 40\nkupfer 30", "materials with their skill")
        truthy(mats:find("for example: bronzo 25", 1, true), "the materials header explains the form")
        local row = (LP.GroupWords("mats"))[1].w
        truthy(mats:find("\n" .. row .. "\n", 1, true), "the built-in rows are in the export")
        local am2, sm2 = LP.ImportWords("mats", row)
        eq(am2, 0, "an untouched built-in row is not added as an own material")
        eq(sm2, 1, "it is skipped")
        eq(select(1, LP.ImportWords("mats", row:upper())), 0, "also in capital letters")
        eq(select(1, LP.ImportWords("nonsense", "zorro")), 0, "unknown group")
        eq(LP.ExportWords("nonsense"), "", "unknown group: nothing")
        eq(select(1, LP.ImportWords("rogue", nil)), 0, "no text")
        local many = {}
        for i = 1, 450 do many[i] = "wort" .. string.char(97 + math.floor(i / 26) % 26, 97 + i % 26) .. string.char(97 + math.floor(i / 676)) end
        local ad = LP.ImportWords("lock", table.concat(many, "\n"))
        eq(ad, 200, "a group takes 200 words; the rest is skipped")
    end)
end)
T("words: the window exports and imports the own words of a group", function()
    WithWords(function()
        local keepShow = LP.ShowCopy
        local shown = {}
        LP.ShowCopy = function(t) shown[#shown + 1] = t end
        local was = _G.PickyWordsFrame and _G.PickyWordsFrame:IsShown()
        local ok, err = pcall(function()
            LP.ShowWords()
            local f = LP.WordsFrame()
            if not f:IsShown() then LP.ShowWords() end
            LP.WordsSetGroup("rogue")
            LP.WordsRefresh()
            LP.WordsExport()
            eq(#shown, 1, "the export always opens the copy box (the built-in words are in it)")
            truthy(shown[1]:find("\nrogue\n", 1, true), "built-in words in the copy box")
            falsy(shown[1]:find("# Your own words", 1, true), "no own words yet")
            LP.AddWord("rogue", "zorro")
            LP.WordsExport()
            truthy(shown[2]:find("# Your own words\nzorro", 1, true), "the own words at the end of the copy box")
            LP.WordsShowImport()
            local d = LP.WordsImportBox()
            truthy(d:IsShown(), "the import box is open")
            d.eb:SetText("bandit\nx")
            -- the OK button is the second child that was made; find it through the box's scripts instead of the order
            local clicked
            for _, b in ipairs({ d.okButton }) do clicked = b end
            truthy(clicked, "the import button")
            clicked:GetScript("OnClick")(clicked)
            falsy(d:IsShown(), "closed")
            truthy(LP.ExportWords("rogue"):find("bandit", 1, true), "imported")
            truthy(f.error:GetText():find("1", 1, true), "the result is reported")
            LP.WordsShowImport()
            LP.HideWords()
            falsy(d:IsShown(), "the import box closes for a fight too")
        end)
        LP.ShowCopy = keepShow
        if not was and LP.WordsFrame() then LP.HideWords() end
        if not ok then error(err, 0) end
    end)
end)
T("words: remove and reset", function()
    WithWords(function()
        LP.AddWord("rogue", "zorro")
        LP.AddWord("rogue", "bandit")
        LP.SetWordOff("rogue", "rog", true)
        truthy(LP.RemoveWord("rogue", "zorro"), "removed")
        falsy(LP.RemoveWord("rogue", "zorro"), "twice")
        falsy(Req("zorro kiste"), "no longer a rogue word")
        truthy(Req("bandit kiste"), "the other stays")
        LP.ResetWords("rogue")
        falsy(Req("bandit kiste"), "reset removes own words")
        eq(LP.db.words.rogue, nil, "nothing saved for the group")
        local sig = LP.WordsSignature()
        LP.RebuildWords() LP.RebuildWords()
        eq(LP.WordsSignature(), sig, "rebuilding twice changes nothing")
    end)
end)

T("words: the sentence check names the reason", function()
    WithWords(function()
        local r = LP.ExplainSentence("LF rogue open my lockbox")
        truthy(r.public and r.whisper, "a request")
        eq(r.why, nil, "no reason needed")
        local x = LP.ExplainSentence("wts rogue lockbox")
        falsy(x.public, "sale")
        truthy(x.flags.excl, "ignore word")
        eq(x.why, LP.L["An ignore word for groups and sales is in it."], "reason: ignore word")
        local a = LP.ExplainSentence("rogue tips welcome lockbox")
        truthy(a.flags.ad, "ad")
        eq(a.why, LP.L["It looks like an offer of another rogue."], "reason: ad")
        local n = LP.ExplainSentence("hello there")
        falsy(n.flags.lock, "no box")
        eq(n.why, LP.L["No box word (or open word and rogue word) found."], "reason: nothing found")
        local w = LP.ExplainSentence("open pls")
        falsy(w.public, "not in public chat")
        truthy(w.whisper, "but as a whisper")
        local nr = LP.ExplainSentence("kiste")
        truthy(nr.flags.lock and not nr.flags.rogue, "a box but nobody to ask")
        eq(nr.why, LP.L["It needs a rogue word, or a request word and an open word."], "reason: no rogue")
        local s = LP.ExplainSentence("LF rogue iron lockbox")
        eq(s.skill, 125, "skill")
    end)
end)

T("words: the chat words window closes for a fight (Picky sleeps)", function()
    WithWords(function()
        local main = _G.PickyFrame
        local mainWasShown = main and main:IsShown()
        LP.ShowWords()
        local f = LP.WordsFrame()
        if not f:IsShown() then LP.ShowWords() end
        truthy(f:IsShown(), "open")
        LP.FightHide()
        falsy(f:IsShown(), "closed for the fight")
        LP.FightShow()   -- brings the main window back if it was open
        falsy(f:IsShown(), "it does not come back by itself")
        if main then
            if mainWasShown and not main:IsShown() then main:Show() end   -- the test leaves the window as it found it
            eq(main:IsShown() and true or false, mainWasShown and true or false, "the main window is as before")
        end
    end)
end)
T("words: the window shows the lists, adds a word and tries a sentence", function()
    WithWords(function()
        local was = _G.PickyWordsFrame and _G.PickyWordsFrame:IsShown()
        LP.ShowWords()
        local f = LP.WordsFrame()
        truthy(f, "the window exists")
        if not f:IsShown() then LP.ShowWords() end
        truthy(f:IsShown(), "shown")
        LP.WordsSetGroup("rogue")
        LP.WordsRefresh()
        truthy(f.builtPool[1] and f.builtPool[1]:IsShown(), "built-in words are listed")
        f.input:SetText("zorro")
        f.input:GetScript("OnEnterPressed")(f.input)
        eq(LP.db.words.rogue.add[1], "zorro", "added through the window")
        f.input:SetText("rogue")
        f.input:GetScript("OnEnterPressed")(f.input)
        truthy(f.error:GetText() ~= "", "an error is shown")
        f.test:SetText("zorro kiste")
        f.test:GetScript("OnTextChanged")(f.test)
        truthy(f.result:GetText():find("|cff4de88a", 1, true), "the result shows a request")
        f.test:SetText("")
        f.test:GetScript("OnTextChanged")(f.test)
        truthy(f.result:GetText() ~= "", "an empty sentence has a hint")
        for _, key in ipairs({ "lock", "open", "seek", "excl", "ad", "mats" }) do LP.WordsSetGroup(key) LP.WordsRefresh() end
        LP.WordsSetGroup("rogue")
        if not was then f:Hide() end
    end)
end)
T("words: removing an own word or switching a built-in word off tries the sentence again", function()
    WithWords(function()
        local was = _G.PickyWordsFrame and _G.PickyWordsFrame:IsShown()
        LP.ShowWords()
        local f = LP.WordsFrame()
        if not f:IsShown() then LP.ShowWords() end
        local function IsRequest() return f.result:GetText():find("|cff4de88a" .. LP.L["Request"] .. "|r", 1, true) ~= nil end
        LP.WordsSetGroup("rogue")
        LP.WordsRefresh()
        f.input:SetText("zorro")
        f.input:GetScript("OnEnterPressed")(f.input)
        f.test:SetText("zorro kiste?")
        f.test:GetScript("OnTextChanged")(f.test)
        truthy(IsRequest(), "a request while the word is there")
        local b = f.ownPool[1]
        b:GetScript("OnClick")(b)
        eq(LP.db.words.rogue.add[1], nil, "the word is removed")
        falsy(IsRequest(), "removed: the sentence is tried again and is no request any more")
        f.test:SetText("rogue kiste?")
        f.test:GetScript("OnTextChanged")(f.test)
        truthy(IsRequest(), "a request with the built-in word")
        -- switch the built-in word "rogue" off through its button in the list
        for _, btn in ipairs(f.builtPool) do
            if btn:IsShown() and btn.word == "rogue" then btn:GetScript("OnClick")(btn) end
        end
        falsy(IsRequest(), "switched off: the sentence is tried again and is no request any more")
        LP.WordsSetGroup("rogue")
        if not was then f:Hide() end
    end)
end)
T("taint scan: the action bar tables are found by name and scanned too, and the list of names does not grow", function()
    local bar = rawget(_G, "ActionButton1")
    if not bar then return end   -- (the test runner makes one; in the game the main bar has it)
    local tables = {}
    WithGame({ SecureVar = function(t, k) if t ~= nil then tables[t] = (tables[t] or 0) + 1 end return true end }, function() LP.TaintScan(false) end)
    truthy(tables[bar], "the action button table was not scanned")
    local first = tables[bar]
    tables = {}
    WithGame({ SecureVar = function(t, k) if t ~= nil then tables[t] = (tables[t] or 0) + 1 end return true end }, function() LP.TaintScan(false) LP.TaintScan(false) end)
    eq(tables[bar], first * 2, "a second scan looks at the bar a different number of times (the name list grew)")
end)
T("blocked action report: the report names what Picky tainted, without any command", function()
    KeepBlockState(function()
        local printed = {}
        local keepPrint, keepReport = LP.Print, LP.Report
        LP.Report = function(lines) for _, l in ipairs(lines) do printed[#printed + 1] = l end end
        local ok, err = pcall(function()
            WithGame({ SecureVar = function(t, k)
                if t == nil and (k == "PickyDB" or k == "SLASH_PICKY1") then return false, "Picky" end
                if t == nil and k == "UnitName" then return false, "OtherAddon" end
                return true
            end }, function()
                InFight(function() LP.Dispatch("ADDON_ACTION_BLOCKED", "Picky", "SomeButton:SetAttribute()") end)
                LP.ReportBlock()
            end)
            local all = table.concat(printed, "\n")
            truthy(all:find("taint scan right after the fight: 2 value(s) tainted by Picky", 1, true), "the count is missing: " .. all)
            truthy(all:find("global PickyDB", 1, true), "the value is not named")
            truthy(all:find("OtherAddon=1", 1, true), "other addons are not named")
            truthy(LP.db.lastBlock.taint and LP.db.lastBlock.taint:find("2 value", 1, true), "not kept for /picky block")
        end)
        LP.Report, LP.Print = keepReport, keepPrint
        if not ok then error(err, 0) end
    end)
end)
T("blocked action report: a long list of tainted values is cut after 12 names", function()
    KeepBlockState(function()
        local printed = {}
        local keepReport = LP.Report
        LP.Report = function(lines) for _, l in ipairs(lines) do printed[#printed + 1] = l end end
        local ok, err = pcall(function()
            WithGame({ SecureVar = function(t, k) if t == nil then return false, "Picky" end return true end }, function()
                InFight(function() LP.Dispatch("ADDON_ACTION_BLOCKED", "Picky", "SomeButton:SetAttribute()") end)
                LP.ReportBlock()
            end)
            local line
            for _, l in ipairs(printed) do if l:find("taint scan right after the fight", 1, true) then line = l end end
            truthy(line, "no taint line")
            truthy(line:find(", ...", 1, true), "the cut is not shown")
            local _, commas = line:gsub(", ", "")
            truthy(commas <= 13, "more than 12 names are listed")
        end)
        LP.Report = keepReport
        if not ok then error(err, 0) end
    end)
end)

-- /picky report: the black box, the anonymised text -----------------------------------------------------------------------------------------
local function WithBox(fn)   -- a fresh black box that the test may fill; the real one and the flags come back afterwards
    local keepBox, keepSelf, keepNames = LP.blackbox, LP.selfTesting, LP.reportNames
    local keepKey, keepT = LP.lastDebugKey, LP.lastDebugT
    LP.blackbox, LP.reportNames, LP.selfTesting = {}, {}, false
    local ok, err = pcall(fn)
    LP.blackbox, LP.reportNames, LP.selfTesting = keepBox, keepNames, keepSelf
    LP.lastDebugKey, LP.lastDebugT = keepKey, keepT
    if not ok then error(err, 0) end
end
T("black box: Picky always remembers its log lines (test mode and live log off), without colour codes", function()
    WithBox(function()
        local d1, d2 = LP.db.debug, LP.db.logLive
        LP.db.debug, LP.db.logLive = false, false
        LP.Debug("chat", "request from %s: |cff00ff00need|r", "Bobby")
        LP.db.debug, LP.db.logLive = d1, d2
        eq(#LP.blackbox, 1, "the line was not kept")
        truthy(LP.blackbox[1]:find("[chat] request from Bobby: need", 1, true), "the line: " .. tostring(LP.blackbox[1]))
        truthy(LP.blackbox[1]:match("^%d%d:%d%d:%d%d "), "the time is missing")
    end)
end)
T("black box: nothing is written while the self tests run", function()
    WithBox(function()
        LP.selfTesting = true
        LP.Debug("chat", "request from %s", "Bobby")
        eq(#LP.blackbox, 0, "a line was kept during a self test")
    end)
end)
T("black box: developer lines stay out, except the chat near misses and the blocked actions", function()
    WithBox(function()
        LP.DevDebug("skill", "gear scan %d", 1)
        eq(#LP.blackbox, 0, "a developer-only line was kept")
        LP.DevDebug("chat", "no request from %s", "Bobby")
        LP.DevDebug("blocked", "something %d", 2)
        eq(#LP.blackbox, 2, "the chat near miss and the block are wanted")
    end)
end)
T("black box: the lines of the self tests themselves stay out (they are no events of real use)", function()
    WithBox(function()
        LP.Debug("test", "%d/%d tests passed", 580, 580)
        eq(#LP.blackbox, 0, "a self test line was kept")
    end)
end)
T("black box: keeps the last 400 lines only", function()
    WithBox(function()
        for i = 1, 450 do LP.Debug("group", "line number %d", i) end
        eq(#LP.blackbox, 400, "the size")
        truthy(LP.blackbox[1]:find("line number 51", 1, true), "the oldest lines are not dropped: " .. LP.blackbox[1])
        truthy(LP.blackbox[400]:find("line number 450", 1, true), "the newest line is missing")
    end)
end)
T("black box: the end of it is saved on logout and starts the next session behind a marker", function()
    WithBox(function()
        local keepSaved = LP.db.savedBlackbox
        for i = 1, 200 do LP.blackbox[i] = "line " .. i end
        LP.Dispatch("PLAYER_LOGOUT")
        eq(#LP.db.savedBlackbox, 150, "the last 150 lines are saved")
        eq(LP.db.savedBlackbox[150], "line 200", "the newest line")
        eq(LP.db.savedBlackbox[1], "line 51", "the oldest saved line")
        LP.blackbox = {}
        LP.SeedBlackbox(LP.db)
        eq(#LP.blackbox, 151, "150 lines and a marker")
        truthy(LP.blackbox[151]:find("reload or new login", 1, true), "the marker")
        LP.blackbox = {}
        LP.db.savedBlackbox = nil
        LP.SeedBlackbox(LP.db)
        eq(#LP.blackbox, 0, "nothing saved, nothing seeded")
        LP.db.savedBlackbox = {}
        LP.SeedBlackbox(LP.db)
        eq(#LP.blackbox, 0, "an empty saved list gives no marker")
        LP.db.savedBlackbox = keepSaved
    end)
end)
T("report: names become P1, P2 (the same player the same one), whole words only, your own name ME", function()
    local names = { { text = "Bobby", key = "bobby" }, { text = "Bobby-Mirage", key = "bobby" }, { text = "Alice", key = "alice" }, { text = "Bob", key = "bob" } }
    local out = LP.Anonymize("Bobby-Mirage wrote, Bobby asked, Alice and Bob, Bobsled, " .. UnitName("player") .. ", xAlice", names)
    local a, b = out:match("^(P%d+) wrote, (P%d+) asked")
    truthy(a and a == b, "the same player has two labels: " .. out)
    truthy(out:find("and P%d+, Bobsled, ME, xAlice"), "whole words only, own name: " .. out)
    local alice, bob = out:match("(P%d+) and (P%d+),")
    truthy(alice ~= bob and alice ~= a and bob ~= a, "different players must have different labels: " .. out)
    falsy(out:find("Bobby", 1, true), "a name is left: " .. out)
end)
T("report: the text has version, settings, state, orders, history and the black box; no names, no own message texts", function()
    WithBox(function()
        local keepOrders, keepRequests, keepWelcome = LP.db.orders, LP.requests, LP.db.finder.welcomeText
        LP.db.finder.welcomeText = "SECRETWELCOME"
        LP.requests = {}
        LP.db.orders = { { name = "Zelda", status = "done", req = 50, label = "Box", stamp = 1700000000 } }
        LP.Debug("chat", "request from %s (%s): need=%s", "Zelda", "CHAT_MSG_SAY", 50)
        LP.NoteName("Yorick")
        LP.Debug("chat", "ignored sender %s", "Yorick")
        local ok, text = pcall(LP.BuildReport)
        LP.db.finder.welcomeText, LP.db.orders, LP.requests = keepWelcome, keepOrders, keepRequests
        if not ok then error(text, 0) end
        for _, part in ipairs({ "Picky " .. tostring(LP.version), "-- settings", "finder:", "-- state", "-- last orders", "-- history", "-- black box",
                "request from P", "ignored sender P", "welcomeText=own text" }) do
            truthy(text:find(part, 1, true), "the report lacks '" .. part .. "'")
        end
        falsy(text:find("Zelda", 1, true), "a name from the orders is in it")
        falsy(text:find("Yorick", 1, true), "a name from the chat is in it")
        falsy(text:find("SECRETWELCOME", 1, true), "an own message text is in it")
    end)
end)
T("report: an empty black box says what to do", function()
    WithBox(function()
        truthy(LP.BuildReport():find("repeat the problem", 1, true) or LP.BuildReport():find("Repeat the problem", 1, true), "no hint")
    end)
end)
T("report: /picky report opens the copy box out of combat, and only tells in combat", function()
    local keepShow, keepReport, keepPrint = LP.ShowCopy, LP.lastReport, LP.Print
    local shown, printed = {}, {}
    LP.ShowCopy = function(text) shown[#shown + 1] = text end
    LP.Print = function(text) printed[#printed + 1] = text end
    local ok, err = pcall(function()
        SlashCmdList["PICKY"]("report")
        eq(#shown, 1, "the copy box was not opened")
        truthy(shown[1]:find("Picky report", 1, true), "the text")
        eq(LP.lastReport, shown[1], "/picky copy shows the same text again")
        InFight(function() SlashCmdList["PICKY"]("report") end)
        eq(#shown, 1, "the box opened in combat")
        truthy(printed[#printed]:find("in combat", 1, true), "no hint in combat")
    end)
    LP.ShowCopy, LP.lastReport, LP.Print = keepShow, keepReport, keepPrint
    if not ok then error(err, 0) end
end)
T("report: lists the loaded addons, rounds decimals, says how old the last block is, estimated is yes/no", function()
    WithBox(function()
        local keepBlock, keepAngle, keepEst = LP.db.lastBlock, LP.db.ui.angle, LP.skillEstimated
        LP.db.ui.angle = -28.159373744957
        LP.skillEstimated = nil
        LP.db.lastBlock = { at = date("%Y-%m-%d %H:%M:%S", time() - 3 * 86400 - 60), event = "EV", func = "FN", recent = {} }
        local text
        local ok, err = pcall(function()
            WithGame({ LoadedAddons = function() return { "Bagnon", "Picky" } end }, function() text = LP.BuildReport() end)
            truthy(text:find("loaded addons: 2 | Bagnon, Picky", 1, true), "the addon list")
            falsy(text:find("-28.159", 1, true), "decimals are not rounded")
            truthy(text:find("angle=-28.2", 1, true), "the rounded number")
            truthy(text:find("(3 day(s) ago)", 1, true), "the age of the block")
            truthy(text:find("estimated no)", 1, true), "estimated is yes/no")
            truthy(LP.BuildReport():find("loaded addons: %d+ | .*Picky"), "the real list names the loaded addons (Picky itself is one)")
            if C_AddOns.GetAddOnInfo(1) == "Zeta" then   -- (the test runner's addon list: Zeta is not loaded, Picky and Beta are)
                truthy(LP.BuildReport():find("loaded addons: 2 | Beta, Picky", 1, true), "sorted, and only the loaded ones")
            end
            WithGame({ LoadedAddons = function() return nil end }, function() text = LP.BuildReport() end)
            truthy(text:find("loaded addons: unknown", 1, true), "an unknown list")
        end)
        LP.db.lastBlock, LP.db.ui.angle, LP.skillEstimated = keepBlock, keepAngle, keepEst
        if not ok then error(err, 0) end
    end)
end)
T("trade slot click area: the macro has no /run or /script (the game warns about a custom script), it clicks the slot button", function()
    local m = LP.TradePickMacro()
    falsy(m:find("/run", 1, true) or m:find("/script", 1, true), "a script command in the macro: " .. m)
    truthy(m:find("^/cast " .. LP.PickName():gsub("%p", "%%%0") .. "\n/click TradeRecipientItem7ItemButton$"), "the macro: " .. m)
end)
T("default texts: they follow the language when it changes (the language override of the Developer tab)", function()
    local keep = LP.db.lang
    local ok, err = pcall(function()
        LP.SetLanguage("en")
        eq(LP.defaults.finder.thanksNoTipText, "Enjoy the contents! :)", "English")
        eq(LP.defaults.finder.welcomeText, LP.L["default.welcome"], "the greeting")
        LP.SetLanguage("de")
        eq(LP.defaults.finder.thanksNoTipText, "Viel Spaß mit dem Inhalt! :)", "German")
        eq(LP.defaults.finder.thanksText, LP.L["default.thanks"], "the thank-you")
        eq(LP.defaults.finder.tooHighText, LP.L["default.toohigh"], "the reply for a box that is too high")
        eq(LP.defaults.ad.text, LP.L["default.ad"], "the announcement")
    end)
    LP.SetLanguage(keep)
    if not ok then error(err, 0) end
end)
