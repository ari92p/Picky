-- Picky / NewsUI.lua : the Changelog window. It opens once, when the Picky window is opened for the first time after an update
-- (not at login), and from the button in the settings. News.lua has the texts.
local ADDON, LP = ...
local L = LP.L

local frame

local function FS(parent, font, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    fs:SetJustifyH("LEFT")
    if text then fs:SetText(text) end
    return fs
end

local function Solid(f)
    local t = f:CreateTexture(nil, "BACKGROUND")
    t:SetPoint("TOPLEFT", 5, -5)
    t:SetPoint("BOTTOMRIGHT", -5, 5)
    t:SetColorTexture(0.05, 0.05, 0.07, 0.97)
    return t
end

-- The text of the window: every version (newest first) with the three lists "New", "Changed", "Fixed" (a list without points is left out).
-- Every point is a sentence with a bullet, a blank line between the points.
local CATEGORIES = {
    { key = "new", label = function() return L["New"] end, color = "|cff4de88a" },
    { key = "changed", label = function() return L["Changed"] end, color = "|cff5cb8ff" },
    { key = "fixed", label = function() return L["Fixed"] end, color = "|cffff9d00" },
    { key = "note", label = function() return L["Note"] end, color = "|cffb0b0b8" },
}
-- The list of one version: the lists with their points (without the version line)
function LP.NewsBody(e)
    local parts = {}
    local lists = LP.NewsLines(e)
    for _, cat in ipairs(CATEGORIES) do
        local list = lists[cat.key]
        if list and #list > 0 then
            parts[#parts + 1] = cat.color .. cat.label() .. "|r"
            for _, item in ipairs(list) do
                parts[#parts + 1] = "|cffffd100-|r " .. item
                parts[#parts + 1] = ""
            end
        end
    end
    return table.concat(parts, "\n")
end
function LP.NewsText(seen)   -- seen: the version that was seen last (only newer ones are listed); nil = all
    local parts = {}
    for _, e in ipairs(LP.NewsSince(seen)) do
        parts[#parts + 1] = "|cffffffff" .. L["Version"] .. " " .. e.version .. "|r\n"
        parts[#parts + 1] = LP.NewsBody(e)
    end
    return table.concat(parts, "\n")
end

-- A version is marked "New" when it came with the last update: it is newer than the version that was seen before (db.newsPrev, set when the
-- window counts the new version as seen). Without a known earlier version only the newest entry is marked.
function LP.NewsIsNew(version)
    local prev = LP.db and LP.db.newsPrev
    if prev == nil then return LP.NEWS[1] ~= nil and LP.NEWS[1].version == version end
    local from, v = LP.VersionNumber(prev), LP.VersionNumber(version)
    return from ~= nil and v ~= nil and v > from
end

-- Every version has its own bar colour (they repeat after the last one), so the start of the next version stands out
local BAR_COLORS = {
    { 0.45, 0.30, 0.05 },   -- bronze
    { 0.12, 0.35, 0.55 },   -- blue
    { 0.15, 0.45, 0.22 },   -- green
    { 0.50, 0.18, 0.18 },   -- red
    { 0.38, 0.22, 0.55 },   -- violet
}
function LP.NewsBarColor(i)
    local c = BAR_COLORS[(i - 1) % #BAR_COLORS + 1]
    return c[1], c[2], c[3], 0.9
end

-- The window shows every version as a block: a big gold heading on a coloured bar, then its lists, so that it is easy to see where the next
-- version starts. The blocks are pooled (header bar, heading, body).
local function Layout(self)
    local pool = self.pool
    local y = 4
    local list = LP.NewsSince(self.since)
    for i, e in ipairs(list) do
        local b = pool[i]
        if not b then
            b = {}
            b.bar = self.child:CreateTexture(nil, "BACKGROUND")
            local okH, head = pcall(FS, self.child, "GameFontNormalHuge")   -- (a client without that font gets the large one)
            b.head = okH and head or FS(self.child, "GameFontNormalLarge")
            b.body = FS(self.child, "GameFontHighlight")
            b.body:SetWidth(350)
            b.body:SetJustifyV("TOP")
            if b.body.SetSpacing then b.body:SetSpacing(3) end
            pool[i] = b
        end
        b.bar:SetColorTexture(LP.NewsBarColor(i))
        b.bar:ClearAllPoints()
        b.bar:SetPoint("TOPLEFT", self.child, "TOPLEFT", 0, -y)
        b.bar:SetSize(364, 34)
        b.head:ClearAllPoints()
        b.head:SetPoint("LEFT", b.bar, "LEFT", 10, 0)
        b.head:SetText(L["Version"] .. " " .. e.version .. (LP.NewsIsNew(e.version) and ("  |cff4de88a* " .. L["New"] .. "|r") or ""))
        b.body:ClearAllPoints()
        b.body:SetPoint("TOPLEFT", self.child, "TOPLEFT", 8, -(y + 42))
        b.body:SetText(LP.NewsBody(e))
        b.bar:Show() b.head:Show() b.body:Show()
        local h = b.body:GetStringHeight()
        y = y + 42 + (type(h) == "number" and h or 120) + 14
    end
    for i = #list + 1, #pool do pool[i].bar:Hide() pool[i].head:Hide() pool[i].body:Hide() end
    self.child:SetHeight(y + 4)
end
-- what the window shows now, as one text (a seam for the self tests)
function LP.NewsShownText()
    local f = frame
    if not f then return "" end
    local t = {}
    for _, b in ipairs(f.pool) do
        if b.head:IsShown() then t[#t + 1] = b.head:GetText() .. "\n" .. (b.body:GetText() or "") end
    end
    return table.concat(t, "\n")
end

local function Build()
    if frame then return end
    local ok, f = pcall(CreateFrame, "Frame", "PickyNewsFrame", UIParent, "ButtonFrameTemplate")
    local templ = ok and f and f.SetTitle ~= nil
    if templ then
        f.onCloseCallback = function() f:Hide() return false end
        if ButtonFrameTemplate_HidePortrait then pcall(ButtonFrameTemplate_HidePortrait, f) end
        pcall(f.SetTitle, f, L["Picky: Changelog"])
        if f.Inset then
            f.Inset:ClearAllPoints()
            f.Inset:SetPoint("TOPLEFT", 4, -24)
            f.Inset:SetPoint("BOTTOMRIGHT", -6, 4)
        end
    else
        f = CreateFrame("Frame", "PickyNewsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        if f.SetBackdrop then
            f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                tile = true, tileSize = 32, edgeSize = 16, insets = { left = 5, right = 5, top = 5, bottom = 5 } })
        end
        Solid(f)
        local title = FS(f, "GameFontNormalLarge", L["Picky: Changelog"])
        title:SetPoint("TOPLEFT", 16, -14)
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
    end
    f:SetSize(430, 460)
    f:SetPoint("CENTER", 0, 20)
    f:SetFrameStrata("FULLSCREEN")   -- above the main window
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "PickyNewsFrame")

    local sf = CreateFrame("ScrollFrame", "PickyNewsScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 16, -40)
    sf:SetPoint("BOTTOMRIGHT", -34, 44)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(370, 400)
    sf:SetScrollChild(child)
    f.pool = {}
    f.child = child
    -- "Never show this again": the window then does not open by itself any more (the button in the settings still opens it)
    local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("BOTTOMLEFT", 14, 12)
    cb:SetScript("OnClick", function(self) LP.db.newsNever = self:GetChecked() and true or false end)
    local cbText = FS(f, "GameFontHighlight", L["Never show this again"])
    cbText:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    f.never = cb
    f:SetScript("OnShow", function(self)
        self.never:SetChecked(LP.db and LP.db.newsNever and true or false)
        Layout(self)
    end)
    f:Hide()
    frame = f
end

function LP.ShowNews(seen)   -- seen: only the versions newer than this one (nil = the whole list)
    if LP.SleepsNow() then return end
    Build()
    frame.since = seen
    if frame:IsShown() then frame:Hide() end   -- (so that OnShow builds the text again)
    frame:Show()
end

-- closed for a fight (Picky sleeps)
function LP.HideNews()
    if frame and frame:IsShown() then frame:Hide() end
end

-- After an update the window opens once, when the Picky window is opened. Not at login, not in a fight (then it stays for the next time),
-- not while the self tests run, and not when this version has nothing to show.
function LP.ShowNewsOnce()
    local db = LP.db
    if not db or LP.selfTesting or db.newsSeen == LP.version then return end
    if LP.SleepsNow(true) then return end
    local seen = db.newsSeen
    db.newsPrev = seen   -- what came with this update is marked "New" in the window
    db.newsSeen = LP.version
    if db.newsNever then return end   -- "Never show this again"
    if not LP.NewsEntryToShow(LP.version) then return end
    -- everything that is newer than the version seen last; a build that is older than the newest entry shows that one
    if #LP.NewsSince(seen) == 0 then seen = LP.NEWS[2] and LP.NEWS[2].version end   -- nothing newer (a development build): the newest entry
    LP.ShowNews(seen)
end

-- A new installation has nothing "new": the current version counts as seen. Everyone else (data from an older version) sees the news once.
function LP.InitNews(db, fresh)
    if db and fresh and db.newsSeen == nil then db.newsSeen = LP.version end
end

-- seam for the self tests
function LP.NewsFrame() return frame end
