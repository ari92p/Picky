-- Picky / WordsUI.lua : the "Chat filter" window: look at every word the chat detection uses, add your own, switch built-in ones off,
-- and try a sentence. The logic is in Words.lua (LP.GroupWords, LP.AddWord ...).
local ADDON, LP = ...
local L = LP.L

local frame
local current = "rogue"

local function FS(parent, font, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    fs:SetJustifyH("LEFT")
    if text then fs:SetText(text) end
    return fs
end

-- The dialog background of the game lets the scene shine through: a solid dark layer behind the text keeps it readable
local function Solid(f)
    local t = f:CreateTexture(nil, "BACKGROUND")
    t:SetPoint("TOPLEFT", 5, -5)
    t:SetPoint("BOTTOMRIGHT", -5, 5)
    t:SetColorTexture(0.05, 0.05, 0.07, 0.97)
    return t
end

-- Words as small buttons that flow from left to right. onClick(word) is called when one is clicked.
local function Flow(f, pool, list, colorOn, colorOff, onClick, hint)
    for i, e in ipairs(list) do
        local b = pool[i]
        if not b then
            b = CreateFrame("Button", nil, f.child)
            b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            b.fs:SetPoint("LEFT", 2, 0)
            b:SetScript("OnClick", function(self) if self.onClick then self.onClick(self.word) end end)
            b:SetScript("OnEnter", function(self)
                if LP.Game.InCombat() or not self.tip then return end
                LP.Tip():SetOwner(self, "ANCHOR_RIGHT")
                LP.Tip():SetText(self.tip, 1, 1, 1, 1, true)
                LP.Tip():Show()
            end)
            b:SetScript("OnLeave", function(self) if LP.Tip():GetOwner() == self then LP.Tip():Hide() end end)
            pool[i] = b
        end
        b.word, b.onClick, b.tip = e.w, (not e.fixed) and onClick or nil, (not e.fixed) and hint or nil
        local c = e.off and colorOff or colorOn
        b.fs:SetText(e.w .. (e.tag and (" [" .. e.tag .. "]") or "") .. (e.off and " (off)" or ""))
        b.fs:SetTextColor(c[1], c[2], c[3])
        b.entry = e
    end
    return list
end

local function Layout(f, pool, list, x0, y, width)
    local x = x0
    local rowH = 16
    for i, e in ipairs(list) do
        local b = pool[i]
        local w = math.ceil(b.fs:GetStringWidth() or 40) + 10
        if x + w > width and x > x0 then x = x0 y = y - rowH end
        b:ClearAllPoints()
        b:SetSize(w, rowH - 1)
        b:SetPoint("TOPLEFT", f.child, "TOPLEFT", x, y)
        b:Show()
        x = x + w
    end
    for i = #list + 1, #pool do pool[i]:Hide() end
    return y - rowH - 4
end

local WHITE = { 0.9, 0.9, 0.9 }
local GREY = { 0.45, 0.45, 0.45 }
local GREEN = { 0.3, 0.91, 0.54 }

local function GroupTitle(g) return g.title() end

local Tester   -- (below: the click handlers in Refresh try the sentence again)
local function Refresh()
    if not frame or not frame:IsShown() then return end
    local g
    for _, x in ipairs(LP.WORD_GROUPS) do if x.key == current then g = x end end
    for i, b in ipairs(frame.groupBtns) do
        local k = LP.WORD_GROUPS[i]
        b:SetText(GroupTitle(k) .. (k.key == current and "*" or ""))
    end
    frame.help:SetText(g.help())
    if frame.UpdateLangBtn then frame.UpdateLangBtn() end
    local built, own = LP.GroupWords(current)
    local ownEntries = {}
    for i, w in ipairs(own) do ownEntries[i] = { w = w } end
    local y = -4
    frame.builtHead:ClearAllPoints()
    frame.builtHead:SetPoint("TOPLEFT", frame.child, "TOPLEFT", 4, y)
    frame.builtHead:SetText(current == "mats" and L["Built in"] or L["Built in (click a word to switch it off)"])
    y = y - 18
    Flow(frame, frame.builtPool, built, WHITE, GREY, function(word)
        for _, e in ipairs(built) do
            if e.w == word then LP.SetWordOff(current, word, not e.off) end
        end
        Refresh()
        Tester()
    end, L["Click: switch this word off or on again"])
    y = Layout(frame, frame.builtPool, built, 4, y, 360)
    frame.ownHead:ClearAllPoints()
    frame.ownHead:SetPoint("TOPLEFT", frame.child, "TOPLEFT", 4, y - 6)
    frame.ownHead:SetText(L["Your own words (click a word to remove it)"] .. " " .. #own .. "/" .. LP.WORD_MAX)
    y = y - 24
    frame.none:ClearAllPoints()
    frame.none:SetPoint("TOPLEFT", frame.child, "TOPLEFT", 8, y)
    frame.none:SetShown(#own == 0)
    Flow(frame, frame.ownPool, ownEntries, GREEN, GREEN, function(word)
        LP.RemoveWord(current, word)
        Refresh()
        Tester()
    end, L["Click: remove this word"])
    y = Layout(frame, frame.ownPool, ownEntries, 4, y, 360)
    if #own == 0 then y = y - 16 end
    frame.child:SetHeight(math.max(10, -y + 8))
    frame.input:SetText("")
    frame.error:SetText("")
end

function Tester()
    if not frame then return end
    local text = frame.test:GetText() or ""
    if text:gsub("%s", "") == "" then frame.result:SetText(L["Type a chat sentence to see what Picky makes of it."]) return end
    local r = LP.ExplainSentence(text)
    local f = r.flags
    local function Mark(on) return on and "|cff4de88a+|r" or "|cff6c7280-|r" end
    local lines = {}
    -- one verdict; the whisper only gets a word when it differs (a whisper needs less than public chat: one box word is enough)
    if r.public then
        lines[1] = "|cff4de88a" .. L["Request"] .. "|r"
    elseif r.whisper then
        lines[1] = "|cffffd100" .. L["No request in public chat"] .. "|r  /  |cff4de88a" .. L["but as a whisper"] .. "|r"
    else
        lines[1] = "|cffff5959" .. L["No request"] .. "|r"
    end
    if r.skill then lines[#lines + 1] = L["Skill needed: %d"]:format(r.skill) .. (r.label and (" (" .. r.label .. ")") or "") end
    lines[#lines + 1] = ("%s %s  %s %s  %s %s  %s %s  %s %s  %s %s"):format(
        Mark(f.lock), L["box"], Mark(f.rogue), L["rogue"], Mark(f.verb), L["open"], Mark(f.seek), L["request"], Mark(f.excl), L["ignore"], Mark(f.ad), L["ad"])
    local found = {}   -- the words that made the signals, so a word that sits inside another word is easy to spot
    for _, g in ipairs(LP.WORD_GROUPS) do
        local m = r.matched and r.matched[g.key]
        if m and #m > 0 then found[#found + 1] = g.title() .. ": " .. table.concat(m, ", ") end
    end
    if #found > 0 then lines[#lines + 1] = "|cff9aa4b2" .. L["Words found"] .. ": " .. table.concat(found, "; ") .. "|r" end
    if r.why then lines[#lines + 1] = "|cffffd100" .. r.why .. "|r" end
    frame.result:SetText(table.concat(lines, "\n"))
end

local function Add()
    local ok, why = LP.AddWord(current, frame.input:GetText())
    if not ok then
        frame.error:SetText("|cffff5959" .. (why or L["Not added."]) .. "|r")
        return
    end
    Refresh()
    Tester()
end

-- Export: all words of the current group (built in and own) in the copy box (Ctrl+C): to translate them or to share them. Import: a box to paste into (Ctrl+V).
local importBox
local function Export()
    local text = LP.ExportWords(current)
    frame.error:SetText("")
    if LP.ShowCopy then LP.ShowCopy(text) end
end

local function ShowImport()
    if not importBox then
        local d = CreateFrame("Frame", "PickyWordsImportFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        d:SetSize(400, 300)
        d:SetPoint("CENTER", 0, 20)
        d:SetFrameStrata("FULLSCREEN_DIALOG")
        d:EnableMouse(true)
        if d.SetBackdrop then
            d:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                tile = true, tileSize = 32, edgeSize = 16, insets = { left = 5, right = 5, top = 5, bottom = 5 } })
        end
        Solid(d)
        d.hint = FS(d, "GameFontNormalSmall", L["Paste your words here, one per line (commas also work). Materials: the word and the skill, for example bronzo 25. Lines that start with # are ignored."])
        d.hint:SetPoint("TOPLEFT", 16, -14)
        d.hint:SetWidth(368)
        local sf = CreateFrame("ScrollFrame", "PickyWordsImportScroll", d, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 16, -56)
        sf:SetPoint("BOTTOMRIGHT", -34, 44)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject("ChatFontNormal")
        eb:SetWidth(340)
        eb:SetMaxLetters(20000)
        eb.PickyEdit = true
        eb:SetScript("OnEscapePressed", function() d:Hide() end)
        sf:SetScrollChild(eb)
        d.eb = eb
        local ok = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
        ok:SetSize(110, 22)
        ok:SetPoint("BOTTOMLEFT", 16, 14)
        ok:SetText(L["Import"])
        d.okButton = ok
        ok:SetScript("OnClick", function()
            local added, skipped, why = LP.ImportWords(current, eb:GetText())
            d:Hide()
            local msg = L["%d added, %d skipped"]:format(added, skipped)
            if skipped > 0 and why then msg = msg .. " (" .. why .. ")" end
            Refresh()
            frame.error:SetText((skipped > 0 and "|cffffd100" or "|cff4de88a") .. msg .. "|r")
            Tester()
        end)
        local cancel = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
        cancel:SetSize(90, 22)
        cancel:SetPoint("LEFT", ok, "RIGHT", 4, 0)
        cancel:SetText(L["Cancel"])
        cancel:SetScript("OnClick", function() d:Hide() end)
        tinsert(UISpecialFrames, "PickyWordsImportFrame")
        d:Hide()
        importBox = d
    end
    importBox.eb:SetText("")
    importBox:Show()
    importBox.eb:SetFocus()
end

local function Build()
    if frame then return end
    -- The same kind of window as the main window (Blizzard's own template: copper frame, title bar, dark inner area); a plain dialog frame
    -- with a solid layer behind the text when the client does not have it
    local ok, f = pcall(CreateFrame, "Frame", "PickyWordsFrame", UIParent, "ButtonFrameTemplate")
    local templ = ok and f and f.SetTitle ~= nil
    if templ then
        f.onCloseCallback = function() f:Hide() return false end
        if ButtonFrameTemplate_HidePortrait then pcall(ButtonFrameTemplate_HidePortrait, f) end
        pcall(f.SetTitle, f, L["Picky: chat filter"])
        if f.Inset then
            f.Inset:ClearAllPoints()
            f.Inset:SetPoint("TOPLEFT", 4, -24)
            f.Inset:SetPoint("BOTTOMRIGHT", -6, 4)
        end
    else
        f = CreateFrame("Frame", "PickyWordsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        if f.SetBackdrop then
            f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                tile = true, tileSize = 32, edgeSize = 16, insets = { left = 5, right = 5, top = 5, bottom = 5 } })
        end
        Solid(f)
        local title = FS(f, "GameFontNormalLarge", L["Picky: chat filter"])
        title:SetPoint("TOPLEFT", 16, -14)
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
    end
    f:SetSize(430, 596)
    f:SetPoint("CENTER", 0, 20)
    f:SetFrameStrata("FULLSCREEN")   -- above the main window (DIALOG), below the import box (FULLSCREEN_DIALOG): a click on the main window cannot cover it
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "PickyWordsFrame")

    local intro = FS(f, "GameFontHighlightSmall", L["Picky reads chat for these words. A new language needs at least a rogue word, a box word and a request word. Own words are found at the start of a word, in any language (not inside another word)."])
    intro:SetPoint("TOPLEFT", 16, -38)
    intro:SetWidth(396)

    f.groupBtns = {}
    for i, g in ipairs(LP.WORD_GROUPS) do
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(128, 22)
        local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
        b:SetPoint("TOPLEFT", 16 + col * 132, -84 - row * 24)
        b:SetScript("OnClick", function() current = g.key Refresh() end)
        f.groupBtns[i] = b
    end

    f.help = FS(f, "GameFontNormalSmall")
    f.help:SetPoint("TOPLEFT", 16, -160)
    f.help:SetWidth(396)
    f.help:SetHeight(30)
    f.help:SetJustifyV("TOP")

    local sf = CreateFrame("ScrollFrame", "PickyWordsScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 16, -194)
    sf:SetPoint("TOPRIGHT", -34, -194)
    sf:SetHeight(170)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(370, 400)
    sf:SetScrollChild(child)
    f.child = child
    f.builtHead = FS(child, "GameFontNormalSmall")
    f.ownHead = FS(child, "GameFontNormalSmall")
    f.none = FS(child, "GameFontDisableSmall", L["None yet."])
    f.builtPool, f.ownPool = {}, {}

    local add = FS(f, "GameFontNormalSmall", L["Add a word"])
    add:SetPoint("TOPLEFT", 16, -372)
    f.input = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    f.input:SetSize(170, 22)
    f.input:SetPoint("TOPLEFT", 22, -388)
    f.input:SetAutoFocus(false)
    f.input:SetMaxLetters(60)
    f.input.PickyEdit = true
    f.input:SetScript("OnEnterPressed", function() Add() end)
    f.input:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    local addBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    addBtn:SetSize(92, 22)
    addBtn:SetPoint("LEFT", f.input, "RIGHT", 6, 0)
    addBtn:SetText(L["Add"])
    addBtn:SetScript("OnClick", Add)
    local reset = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    reset:SetSize(104, 22)
    reset:SetPoint("LEFT", addBtn, "RIGHT", 4, 0)
    reset:SetText(L["Reset"])
    reset:SetScript("OnClick", function() LP.ResetWords(current) Refresh() Tester() end)
    local exp = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    exp:SetSize(90, 22)
    exp:SetPoint("TOPLEFT", 16, -414)
    exp:SetText(L["Export"])
    exp:SetScript("OnClick", function() Export() end)
    local imp = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    imp:SetSize(90, 22)
    imp:SetPoint("LEFT", exp, "RIGHT", 4, 0)
    imp:SetText(L["Import"])
    imp:SetScript("OnClick", function() ShowImport() end)
    -- Chat languages: which languages of built-in words Picky uses (and this window lists). The ticks are a choice until "Apply".
    -- The list hangs on UIParent, so nothing of this window cuts it off.
    local langBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    langBtn:SetSize(260, 22)
    langBtn:SetPoint("TOPLEFT", 16 + 132, -84 - 2 * 24)   -- the free place beside the last group button (third row)
    local langMenu = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    langMenu:SetClampedToScreen(true)
    langMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    langMenu:SetPoint("TOPLEFT", langBtn, "BOTTOMLEFT", 0, -2)
    langMenu:SetSize(260, 12 + #LP.WORD_LANGS * 22 + 32)
    langMenu:EnableMouse(true)
    langMenu:Hide()
    if langMenu.SetBackdrop then
        langMenu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        langMenu:SetBackdropColor(0.05, 0.05, 0.08, 0.97)
        langMenu:SetBackdropBorderColor(0.4, 0.4, 0.45, 1)
    end
    local pending
    langMenu.rows = {}
    local function FillLangs()
        for i, src in ipairs(LP.LangSources()) do
            local row = langMenu.rows[i]
            if not row then
                row = CreateFrame("CheckButton", nil, langMenu, "UICheckButtonTemplate")
                row:SetSize(22, 22)
                row:SetHitRectInsets(0, -200, 0, 0)
                row:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 22)
                row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.text:SetPoint("LEFT", row, "RIGHT", 2, 0)
                row:SetScript("OnClick", function(self) if pending then pending[self.key] = self:GetChecked() and true or false end end)
                langMenu.rows[i] = row
            end
            row.key = src.key
            row.text:SetText(src.label)
            row:SetChecked(pending and pending[src.key] or false)
        end
    end
    local langApply = CreateFrame("Button", nil, langMenu, "UIPanelButtonTemplate")
    langApply:SetSize(110, 22)
    langApply:SetPoint("BOTTOMLEFT", 8, 6)
    langApply:SetText(L["Apply"])
    langApply:SetScript("OnClick", function()
        if not pending then return end
        local ok, why = LP.ApplyLangs(pending)
        if not ok then LP.Print("|cffff5959" .. why .. "|r") return end
        langMenu:Hide()
        Refresh()
        Tester()
    end)
    langBtn:SetScript("OnClick", function()
        if langMenu:IsShown() then langMenu:Hide() return end
        pending = {}
        for _, c in ipairs(LP.WORD_LANGS) do pending[c] = LP.LangOn(c) and true or false end
        FillLangs()
        langMenu:Show()
    end)
    langMenu:SetScript("OnShow", function(self) self.wasDown = true end)
    langMenu:SetScript("OnUpdate", function(self)   -- a fresh click elsewhere closes it (without applying)
        local down = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
        if down and not self.wasDown and not self:IsMouseOver() and not langBtn:IsMouseOver() then self:Hide() end
        self.wasDown = down
    end)
    langMenu:HookScript("OnHide", function() pending = nil end)
    f:HookScript("OnHide", function() langMenu:Hide() end)
    f.langBtn = langBtn
    function f.UpdateLangBtn()
        local n = 0
        for _, c in ipairs(LP.WORD_LANGS) do if LP.LangOn(c) then n = n + 1 end end
        langBtn:SetText(L["Chat languages (%d/%d)"]:format(n, #LP.WORD_LANGS))
    end

    f.error = FS(f, "GameFontHighlightSmall")
    f.error:SetPoint("TOPLEFT", 16, -442)
    f.error:SetWidth(396)

    local tl = FS(f, "GameFontNormal", L["Try a sentence"])
    tl:SetPoint("TOPLEFT", 16, -464)
    f.test = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    f.test:SetSize(386, 22)
    f.test:SetPoint("TOPLEFT", 22, -482)
    f.test:SetAutoFocus(false)
    f.test:SetMaxLetters(255)
    f.test.PickyEdit = true
    f.test:SetScript("OnTextChanged", function() Tester() end)
    f.test:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    f.result = FS(f, "GameFontHighlightSmall")
    f.result:SetPoint("TOPLEFT", 16, -510)
    f.result:SetWidth(396)
    f.result:SetJustifyV("TOP")

    f:SetScript("OnShow", function() Refresh() Tester() end)
    f:Hide()
    frame = f
end

function LP.ShowWords()
    if LP.SleepsNow() then return end
    Build()
    if frame:IsShown() then frame:Hide() else frame:Show() end
end

-- closed for a fight (Picky sleeps: nothing of it is left to see or click)
function LP.HideWords()
    if frame and frame:IsShown() then frame:Hide() end
    if importBox and importBox:IsShown() then importBox:Hide() end
end

-- seam for the self tests
function LP.WordsFrame() return frame end
function LP.WordsRefresh() Refresh() end
function LP.WordsImportBox() return importBox end
function LP.WordsExport() Export() end
function LP.WordsShowImport() ShowImport() end
function LP.WordsSetGroup(key) current = key end
