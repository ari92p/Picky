-- Picky / Words.lua : the words the chat detection looks for (Finder.lua), and the player's own changes to them.
-- The built-in lists stay in Finder.lua. This file keeps the live lists in step with what the player saved in LP.db.words:
--   LP.db.words[group] = { add = { "word", ... }, off = { "built-in word", ... } }   (only the DIFFERENCE to the built-in lists is saved,
--   so new built-in words from an update still arrive), and LP.db.words.mats = { { w = "bronzo", skill = 25 }, ... } for box materials.
-- Own words are always checked as plain substrings of the lowercase message (not as whole words): that works for every language.
local ADDON, LP = ...
local L = LP.L

-- Lowercase for chat text. The game's string.lower only knows ASCII, so "Öffne" or "Привет" stayed capitalized and missed the words.
-- This also lowers the two-byte letters of Latin-1/Latin Extended-A, Greek and Cyrillic (only when the message has such bytes).
local function LowerSeq(seq)
    local b1, b2 = seq:byte(1, 2)
    local cp = (b1 - 192) * 64 + (b2 - 128)
    local n = cp
    if cp >= 0xC0 and cp <= 0xDE and cp ~= 0xD7 then n = cp + 32                                   -- À-Þ (not ×)
    elseif cp >= 0x100 and cp <= 0x137 and cp ~= 0x130 and cp % 2 == 0 then n = cp + 1            -- Ā ... Ķ
    elseif cp >= 0x139 and cp <= 0x148 and cp % 2 == 1 then n = cp + 1                              -- Ĺ ... Ň
    elseif cp >= 0x14A and cp <= 0x177 and cp % 2 == 0 then n = cp + 1                              -- Ŋ ... Ŷ
    elseif cp == 0x178 then n = 0xFF                                                                -- Ÿ
    elseif cp >= 0x179 and cp <= 0x17E and cp % 2 == 1 then n = cp + 1                              -- Ź ... Ž
    elseif cp >= 0x391 and cp <= 0x3A9 then n = cp + 32                                                 -- Greek capitals
    elseif cp >= 0x410 and cp <= 0x42F then n = cp + 32                                             -- А-Я
    elseif cp >= 0x400 and cp <= 0x40F then n = cp + 80 end                                         -- Ѐ-Џ
    if n == cp then return seq end
    return string.char(192 + math.floor(n / 64), 128 + n % 64)
end
local function LowerAscii(c) return string.char(c:byte() + 32) end
function LP.Lower(s)
    if not s:find("[\128-\255]") then return s:lower() end   -- plain ASCII (the usual chat): the game's lower() is right
    -- Other bytes: the game's own lower() may change them in ways of its own (in the game "×" came back as "÷"), so only A-Z is lowered
    -- here and the two-byte letters are done below
    s = s:gsub("[A-Z]", LowerAscii)
    return (s:gsub("[\192-\223][\128-\191]", LowerSeq))
end

-- Groups (what the player sees) ---------------------------------------------------------------------------
-- The keys are the English texts (translated in Locale.lua). "seek" is two lists in Finder.lua (SEEK and ASKER): an own word goes into both.
LP.WORD_GROUPS = {
    { key = "rogue", title = function() return L["Rogue words"] end, help = function() return L["Words for the rogue you are looking for: rogue, rogues ..."] end },
    { key = "lock", title = function() return L["Box words"] end, help = function() return L["Words for the box or the lock: chest, lockbox, junkbox ..."] end },
    { key = "open", title = function() return L["Open words"] end, help = function() return L["Words for opening it: open, unlock, lockpick ..."] end },
    { key = "seek", title = function() return L["Request words"] end, help = function() return L["Words that show somebody is asking: lf, need, please, anyone ..."] end },
    { key = "excl", title = function() return L["Ignore: Words"] end, help = function() return L["A message with one of these is never a request: lfm, dps, wts, raid ..."] end },
    { key = "ad", title = function() return L["Ignore: Ads"] end, help = function() return L["A message with one of these is an offer of another rogue: tips welcome, invite me, offering ..."] end },
    { key = "mats", title = function() return L["Boxes"] end, help = function() return L["Material words in a box name and the skill they need, for a guess when the message has no item link, then every box and chest Picky knows. Add a material word and its skill: bronzo 25"] end },
}
local groupByKey = {}
for _, g in ipairs(LP.WORD_GROUPS) do groupByKey[g.key] = g end

-- Language of the built-in words, by ISO 639-1 code ("de", "fr" ...). A word that is not listed here is English ("en").
-- The window shows English words plus those of the client's language, or every language when the player asks for it;
-- the detection always uses all of them (German is often written on English clients too). A new language: add its words here.
local wordLang = {}
local function Tag(code, text)
    for w in text:gmatch("[^,]+") do wordLang[(w:gsub("^%s+", ""))] = code end   -- (line breaks and indentation between the words are dropped)
end
Tag("de", [[schurke,schurken,schurkin,schurk,kiste,kisten,truhe,truhen,schloss,schlösser,schlüssel,schlossknack,knack,aufschlie,schließkass,
    schliesskass,öffnen,aufmachen,aufbrechen,kassette,plunder,öffn,aufmach,aufbrech,aufsperr,suche,suchen,sucht,gesucht,brauche,braucht,wer,jemand,
    bitte,hilfe,meine,meinen,meiner,meinem,mir,biete,bietet,bieten,verkaufe,wo,wie,anbieten,kostenlos,gratis,umsonst,anflüstern,
    der mir,die mir,schurke hier,schurke in ,für trinkgeld,gegen trinkgeld,trinkgeld erwünscht,trinkgeld gern,trinkgeld willkommen,
    öffnet,knackt,öffne alle,öffne eure,knacke alle,knacke eure,flüster mir,flüstert mir,pn an mich,einfach einladen,lade mich ein,
    ich öffne,ich knacke]])
Tag("es", [[picaro,picara,picaros,picaras,pícar,cofre,cofres,caja,cajas,cerradura,cerraduras,cerrojo,cerrojos,abrir,abre,abra,abrirme,abrirla,abrirlo,abrirlas,abrirlos,forzar,desbloquear,busco,buscamos,buscando,necesito,necesitamos,alguien,quien,por favor,porfa,porfavor,pf,pfv,ayuda,puede,puedes,podria,podrias,quién,algún,podría,podrías,mi,mis,vendo,vendemos,compro,mazmorra,mazmorras,tanque,sanador,sanadora,gratuito,disponible,servicio,servicios,ofrezco,ofrece,ofreciendo,ofrecemos,invítame,invitame,abro cofre,abro cajas,abro todo,abro tus,abro los,abro vuestros,propinas bienvenidas,propina bienvenida,se aceptan propinas,aceptamos propinas,por propina,con propina,a cambio de propina,pícaro aquí,picaro aqui,pícaro en ,picaro en ,susúrrame,susurrame,escríbeme,escribeme,háblame,hablame,por privado,al privado]])
Tag("fr", [[voleur,voleuse,voleurs,voleuses,coffre,coffres,coffret,coffrets,serrure,serrures,verrou,verrous,cadenas,boite,boites,crochetage,boîte,ouvrir,ouvre,ouvrez,crocheter,crochetez,crochete,deverrouiller,forcer,crochet,déverrouill,cherche,cherchons,recherche,besoin,qqn,qqun,quelqu'un,quelquun,svp,stp,aide,aidez,pouvez,peut,qui,plait,quelqu’un,plaît,mes,mon,ma,vends,vendons,achete,donjon,donjons,soigneur,achète,recrut,propose,proposons,dispo,gratuit,gratuitement,gratos,invitez-moi,invite-moi,invitez moi,invite moi,j'ouvre,j’ouvre,je crochète,je crochete,pourboires bienvenus,pourboire bienvenu,pourboires acceptés,pourboire accepté,contre pourboire,pour un pourboire,pour pourboire,voleur ici,voleur à ,voleur a ,voleur en ,mp moi,mp-moi,mp pour,mp si,chuchote moi,chuchote-moi,chuchotez moi,chuchotez-moi,contactez moi,contactez-moi]])
Tag("ru", [[разбойник,разбойниц,рога,роги,рогу,сундук,ларец,ларц,замок,замк,шкатулк,ящик,взлом,отмыч,откр,вскр,разблокир,ищу,ищем,нужен,нужна,нужно,нужны,помог,помощ,кто,пожалуйста,плиз,пжлст,может,можете,сможет,сможете,продам,продаю,куплю,рейд,танк,хил,дпс,лфм,подземель,данж,бесплатн,безвозмезд,свободен,свободна,доступен,доступна,услуг,предлагаю,предлагаем,чаевые приветств,принимаю чаевые,принимаем чаевые,пригласи меня,приглашай меня,приглашайте меня,открою,вскрою,открываю,вскрываю,взломаю,за чаевые,за чаевых,за чай,разбойник тут,разбойник здесь,разбойница тут,разбойница здесь,разбойник в ,разбойница в ,шепни,шепните,шепчи,в лс,в личку,в пм,пишите мне,пиши мне,пишите в,пиши в]])
function LP.WordLang(w) return wordLang[w] or "en" end
function LP.WordsOfLang(code) local t = {} for w, c in pairs(wordLang) do if c == code then t[#t + 1] = w end end table.sort(t) return t end
-- The language code of the client: "de" (the texts of the window exist in German and English), or "es", "fr", "ru" by the client locale
-- (those have built-in words for the chat detection only), else "en"
local UI_WORD_LANG = { es = "es", fr = "fr", ru = "ru" }
function LP.ClientLang() return LP.isGerman and "de" or UI_WORD_LANG[LP.lang] or "en" end
-- The window lists the English words and those of the client's language, nothing else (the detection still uses all of them)
-- The languages of the chat detection. By default English and the language of Picky's texts (the player's own) are on; once the player
-- chooses, finder.langOn = { code = true, ... } says which are on (nothing saved = the default).
LP.WORD_LANGS = { "en", "de", "es", "fr", "ru" }
function LP.LangOn(code)
    local f = LP.db and LP.db.finder
    if not f then return true end
    if type(f.langOn) == "table" then return f.langOn[code] and true or false end
    return code == "en" or code == LP.lang
end
-- Puts a whole choice into effect ({ code = true/false }, the menu "Apply"). At least one language must be on. Returns true, or false and why.
function LP.ApplyLangs(choice)
    local on = 0
    for _, c in ipairs(LP.WORD_LANGS) do if choice[c] then on = on + 1 end end
    if on == 0 then return false, L["At least one language must stay on."] end
    for _, c in ipairs(LP.WORD_LANGS) do if choice[c] then LP.SetLang(c, true) end end    -- (first on, then off: the last one that is on stays)
    for _, c in ipairs(LP.WORD_LANGS) do if not choice[c] then LP.SetLang(c, false) end end
    return true
end
-- The entries of the language menu in the settings
function LP.LangSources()
    local names = { en = L["English"], de = L["German"], es = L["Spanish"], fr = L["French"], ru = L["Russian"] }
    local t = {}
    for _, c in ipairs(LP.WORD_LANGS) do t[#t + 1] = { key = c, label = names[c] } end
    return t
end
-- Switches a language on or off. The last language that is on cannot be switched off (then nothing would be found). Returns true, or false and why.
function LP.SetLang(code, on)
    local f = LP.db and LP.db.finder
    if not f then return false end
    local isLang = false
    for _, c in ipairs(LP.WORD_LANGS) do if c == code then isLang = true end end
    if not isLang then return false end
    if not on then
        local others = 0
        for _, c in ipairs(LP.WORD_LANGS) do if c ~= code and LP.LangOn(c) then others = others + 1 end end
        if others == 0 then return false, L["At least one language must stay on."] end
    end
    local set = {}
    for _, c in ipairs(LP.WORD_LANGS) do if LP.LangOn(c) then set[c] = true end end
    set[code] = on and true or nil
    f.langOn = set
    LP.RebuildWords()
    return true
end
-- The window lists the words of every language that is on (the detection uses the same ones). Words of a language that is neither
-- English nor the client's get a short tag in the list (see GroupWords)
function LP.ShowWordLang(code) return LP.LangOn(code) end

LP.WORD_MAX = 200        -- own words per group
LP.WORD_MIN_ASCII = 2    -- characters ("uc", "tb": cities). A word of two ASCII letters is only found as a whole word (see LP.FindOwn)
LP.WORD_MIN_OTHER = 2
LP.WORD_MAX_LEN = 40

-- Live lists --------------------------------------------------------------------------------------------------
local wordLists = {}   -- group -> { { live = table, def = { built-in words }, user = true if own words go into it } }
function LP.WordList(group, live, user)
    wordLists[group] = wordLists[group] or {}
    local def = {}
    for i, w in ipairs(live) do def[i] = w end
    table.insert(wordLists[group], { live = live, def = def, user = user and true or false })
end

local function Store(group, create)
    local db = LP.db
    if not db then return nil end
    if type(db.words) ~= "table" then
        if not create then return nil end
        db.words = {}
    end
    local g = db.words[group]
    if type(g) ~= "table" then
        if not create then return nil end
        g = {}
        db.words[group] = g
    end
    if group ~= "mats" then
        if type(g.add) ~= "table" and create then g.add = {} end
        if type(g.off) ~= "table" and create then g.off = {} end
    end
    return g
end

local function Set(list)
    local set = {}
    for _, w in ipairs(list or {}) do set[w] = true end
    return set
end

local function ValidMat(e) return type(e) == "table" and type(e.w) == "string" and e.w ~= "" and tonumber(e.skill) ~= nil end   -- saved data may be damaged

local function Count(s)   -- letters, not bytes
    return #(s:gsub("[\128-\191]", ""))
end

-- Own words are found when they START a word (not in the middle of one: "lock" is not found in "clock" or "unlocked"), but may go on
-- ("lock" is found in "locks", a Russian stem in its endings). A non-letter or a message start in front is a start. Non-ASCII letters
-- count as letters, except the punctuation of Latin-1 and General Punctuation (C2 xx, E2 xx) and emoji. Words with characters from
-- scripts without spaces (Chinese, Japanese, Korean, Thai: lead byte E0 and up) are found anywhere.
local function LetterBefore(str, i)
    local b = str:byte(i - 1)
    if not b then return false end
    if b < 0x80 then return (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) end
    local j = i - 1
    while j > 1 and str:byte(j) >= 0x80 and str:byte(j) < 0xC0 do j = j - 1 end   -- back to the first byte of that character
    local lead = str:byte(j)
    return lead >= 0xC3 and lead ~= 0xE2 and lead < 0xF0
end
function LP.FindOwn(str, w)
    local first = w:byte(1)
    local plain = (first < 0x80 and not ((first >= 48 and first <= 57) or (first >= 97 and first <= 122)))   -- starts with a symbol: nothing to check
        or w:find("[\224-\255]") ~= nil
    local init = 1
    while true do
        local i = str:find(w, init, true)
        if not i then return nil end
        if plain or not LetterBefore(str, i) then
            -- a very short word ("uc", "tb") is a word of its own: "tbc" or "ucky" do not count
            if #w > 2 or w:find("[\128-\255]") or not LetterBefore(str, i + #w + 1) then return i end
        end
        init = i + 1
    end
end

LP.ownWords = {}   -- live list -> { own word = true } (only own words that are not also built in; see LP.FindOwn)

-- Fills the live lists again from the built-in words, the switched-off ones and the player's own words. Called at load and after every change.
function LP.RebuildWords()
    for key, lists in pairs(wordLists) do
        local g = Store(key)
        local off = Set(g and g.off)
        for _, e in ipairs(lists) do
            for i = #e.live, 1, -1 do e.live[i] = nil end
            LP.ownWords[e.live] = nil
            for _, w in ipairs(e.def) do
                if not off[w] and LP.LangOn(LP.WordLang(w)) then e.live[#e.live + 1] = w end
            end
            if e.user and g and type(g.add) == "table" then
                for _, w in ipairs(g.add) do
                    if type(w) == "string" and w ~= "" then
                        e.live[#e.live + 1] = w
                        local builtIn = false
                        for _, d in ipairs(e.def) do if d == w then builtIn = true end end
                        if not builtIn then
                            LP.ownWords[e.live] = LP.ownWords[e.live] or {}
                            LP.ownWords[e.live][w] = true
                        end
                    end
                end
            end
        end
    end
    -- own box materials (after the built-in ones, so the highest skill still wins)
    local keys = LP.BOXKEYS
    if keys then
        for i = #keys, 1, -1 do if keys[i].user then table.remove(keys, i) end end
        local m = Store("mats")
        for _, e in ipairs(m or {}) do
            if ValidMat(e) then keys[#keys + 1] = { e.w, tonumber(e.skill), e.w, nil, user = true } end
        end
    end
end
LP.OnLanguage(function() if LP.BOXKEYS and LP.db then LP.RebuildWords() end end)   -- Data.lua makes BOXKEYS again when the language changes

-- A string of every live list (the leak check of the self tests compares it before and after a test)
function LP.WordsSignature()
    local parts = {}
    for key, lists in pairs(wordLists) do
        for i, e in ipairs(lists) do parts[#parts + 1] = key .. i .. ":" .. table.concat(e.live, "\1") end
    end
    table.sort(parts)
    local keys = {}
    for _, k in ipairs(LP.BOXKEYS or {}) do keys[#keys + 1] = tostring(k[1]) .. "=" .. tostring(k[2]) end
    return table.concat(parts, "\2") .. "\3" .. table.concat(keys, ",")
end

-- Changing the words ---------------------------------------------------------------------------------------------
-- Returns the cleaned word, or nil and the reason (an English text for the UI).
function LP.NormalizeWord(raw)
    if type(raw) ~= "string" then return nil, L["Write a word first."] end
    local w = LP.Lower(raw):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    if w == "" then return nil, L["Write a word first."] end
    if w:find("[%c|,;]") then return nil, L["This word has characters that are not allowed."] end
    local n = Count(w)
    if n > LP.WORD_MAX_LEN then return nil, L["This word is too long."] end
    local min = w:find("[\128-\255]") and LP.WORD_MIN_OTHER or LP.WORD_MIN_ASCII
    if n < min then return nil, L["This word is too short."] end
    return w
end

local function BuiltIn(group)
    local seen, out = {}, {}
    for _, e in ipairs(wordLists[group] or {}) do
        for _, w in ipairs(e.def) do
            if not seen[w] then seen[w] = true out[#out + 1] = w end
        end
    end
    return out
end

-- Everything the Words window shows for a group: built-in words (with off flag) and own words
function LP.GroupWords(group)
    local g = Store(group)
    local off = Set(g and g.off)
    local built = {}
    if group == "mats" then
        local seenRow = {}   -- "Iron box 125" is two words (iron, eisen): one row
        for _, k in ipairs(LP.BOXKEYS or {}) do
            local row = k[3] .. " " .. k[2]
            if not k.user and not seenRow[row] then seenRow[row] = true built[#built + 1] = { w = row, off = false, fixed = true } end
        end
        -- every box and chest that the addon knows (with the exact skill; an item link in chat gives the same), lowest skill first
        local ids = {}
        for id in pairs(LP.BOXES or {}) do ids[#ids + 1] = id end
        table.sort(ids, function(a, b)
            if LP.BOXES[a][1] ~= LP.BOXES[b][1] then return LP.BOXES[a][1] < LP.BOXES[b][1] end
            return a < b
        end)
        -- the names follow Picky's language like the other groups (the game gives item names in ITS language, which may be another one)
        for _, id in ipairs(ids) do
            local name = LP.isGerman and LP.BoxName(id) or LP.BOXES[id][2]
            built[#built + 1] = { w = name .. " " .. LP.BOXES[id][1], off = false, fixed = true }
        end
        local own = {}
        for _, e in ipairs(g or {}) do if ValidMat(e) then own[#own + 1] = e.w .. " " .. tonumber(e.skill) end end
        return built, own
    end
    for _, w in ipairs(BuiltIn(group)) do
        local code = LP.WordLang(w)
        if LP.ShowWordLang(code) then
            built[#built + 1] = { w = w, off = off[w] and true or false, tag = (code ~= "en" and code ~= LP.ClientLang()) and code or nil }
        end
    end
    local own = {}
    for _, w in ipairs(g and g.add or {}) do if type(w) == "string" and w ~= "" then own[#own + 1] = w end end
    return built, own
end

-- Adds an own word (or, for materials, "word skill"). Returns true, or false and the reason.
function LP.AddWord(group, raw)
    if not groupByKey[group] then return false, L["Unknown group."] end
    if not LP.db then return false, L["Not loaded yet."] end
    if group == "mats" then
        local word, skill = tostring(raw or ""):match("^(.-)%s+(%d+)$")
        local w, why = LP.NormalizeWord(word or "")
        if not w then return false, why or L["Write the word and the skill, for example: bronzo 25"] end
        skill = tonumber(skill)
        if not skill or skill < 1 or skill > 300 then return false, L["The skill must be between 1 and 300."] end
        local m = Store("mats", true)
        if #m >= LP.WORD_MAX then return false, L["This group is full."] end
        for _, e in ipairs(m) do if ValidMat(e) and e.w == w then return false, L["You added this word already."] end end
        m[#m + 1] = { w = w, skill = skill }
        LP.RebuildWords()
        return true
    end
    local w, why = LP.NormalizeWord(raw)
    if not w then return false, why end
    local g = Store(group, true)
    if #g.add >= LP.WORD_MAX then return false, L["This group is full."] end
    for _, x in ipairs(g.add) do if x == w then return false, L["You added this word already."] end end
    for _, x in ipairs(BuiltIn(group)) do
        if x == w then
            if g.off and Set(g.off)[w] then return false, L["This word is built in. Click it to switch it on again."] end
            return false, L["This word is built in already."]
        end
    end
    g.add[#g.add + 1] = w
    LP.RebuildWords()
    return true
end

-- Export / import of ONE group, as plain text (one word per line; materials: "word skill") --------------------------------------
-- The export holds ALL built-in words of the group (every language, also the switched-off ones) and then the own words, so a player can
-- translate the whole list into another language and import it again: the built-in words are skipped, the translated ones become own
-- words. Lines that start with # are comments (the export begins with some); the import ignores them.
function LP.ExportWords(group)
    if not groupByKey[group] then return "" end
    local built, own = LP.GroupWords(group)
    local lines = {
        ('# Picky chat filter, group "%s" (Picky %s)'):format(group, tostring(LP.version)),
        "# Built in (all languages). Translate them or write your own words, then use Import. Lines that start with # are ignored.",
    }
    if group == "mats" then
        lines[#lines + 1] = "# One entry per line: the material word and its skill, for example: bronzo 25"
        for _, e in ipairs(built) do lines[#lines + 1] = e.w end
    else
        for _, w in ipairs(BuiltIn(group)) do lines[#lines + 1] = w end
    end
    if #own > 0 then
        lines[#lines + 1] = "# Your own words"
        for _, w in ipairs(own) do lines[#lines + 1] = w end
    end
    return table.concat(lines, "\n")
end

-- Adds every word of a text as an own word. Words are separated by line breaks (and, except for materials, by commas and semicolons).
-- Lines that start with # are comments. Returns the number added, the number skipped and the first reason for a skipped one.
function LP.ImportWords(group, text)
    if not groupByKey[group] or type(text) ~= "string" then return 0, 0 end
    local added, skipped, first = 0, 0, nil
    local builtRows
    if group == "mats" then   -- an untouched built-in row of the export is not added again as an own material
        builtRows = {}
        for _, e in ipairs((LP.GroupWords("mats"))) do builtRows[LP.Lower(e.w)] = true end
    end
    local function One(entry)
        if not entry:find("%S") then return end
        local ok, why
        if builtRows and builtRows[LP.Lower((entry:gsub("^%s+", ""):gsub("%s+$", "")))] then
            ok, why = false, L["This word is built in already."]
        else
            ok, why = LP.AddWord(group, entry)
        end
        if ok then added = added + 1 else skipped = skipped + 1 first = first or why end
    end
    for line in text:gmatch("[^\r\n]+") do
        if not line:match("^%s*#") then
            if group == "mats" then One(line) else for entry in line:gmatch("[^,;]+") do One(entry) end end
        end
    end
    return added, skipped, first
end

function LP.RemoveWord(group, word)
    local g = Store(group)
    if not g then return false end
    if group == "mats" then
        for i, e in ipairs(g) do
            if ValidMat(e) and (e.w .. " " .. tonumber(e.skill)) == word then table.remove(g, i) LP.RebuildWords() return true end
        end
        return false
    end
    for i, x in ipairs(g.add or {}) do
        if x == word then table.remove(g.add, i) LP.RebuildWords() return true end
    end
    return false
end

-- Switches a built-in word off (or on again). Nothing is deleted from the built-in lists.
function LP.SetWordOff(group, word, off)
    if group == "mats" or not groupByKey[group] or not LP.db then return false end
    local known = false
    for _, w in ipairs(BuiltIn(group)) do if w == word then known = true end end
    if not known then return false end
    local g = Store(group, true)
    for i = #g.off, 1, -1 do if g.off[i] == word then table.remove(g.off, i) end end
    if off then g.off[#g.off + 1] = word end
    LP.RebuildWords()
    return true
end

function LP.ResetWords(group)
    if not groupByKey[group] or not LP.db or type(LP.db.words) ~= "table" then return end
    LP.db.words[group] = nil
    LP.RebuildWords()
end

-- "Try a sentence": what the detection says about a message, and which kind of word was found ------------------------------
-- Returns { public = bool, whisper = bool, skill, label, flags = {...}, why = English reason or nil }
function LP.ExplainSentence(msg)
    local hits = {}
    LP.CollectHits(hits)   -- the words that made the signals (the group each one belongs to is looked up below)
    local pub, skill, label, f = LP.Analyze(msg, false)
    LP.CollectHits(nil)
    local whisper = LP.Analyze(msg, true)
    local matched = {}   -- group -> list of words
    for _, h in ipairs(hits) do
        for key, lists in pairs(wordLists) do
            for _, e in ipairs(lists) do
                if e.live == h[1] then
                    matched[key] = matched[key] or {}
                    local dup = false
                    for _, x in ipairs(matched[key]) do if x == h[2] then dup = true end end
                    if not dup then matched[key][#matched[key] + 1] = h[2] end
                end
            end
        end
    end
    local why
    if not pub then
        if f.excl then why = L["An ignore word for groups and sales is in it."]
        elseif f.ad then why = L["It looks like an offer of another rogue."]
        elseif not (f.lock or (f.verb and f.rogue)) then why = L["No box word (or open word and rogue word) found."]
        elseif not (f.rogue or (f.seek and f.act)) then why = L["It needs a rogue word, or a request word and an open word."] end
    end
    return { public = pub and true or false, whisper = whisper and true or false, skill = skill, label = label, flags = f, why = why, matched = matched }
end
