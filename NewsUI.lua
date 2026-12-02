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
}
function LP.NewsText(seen)   -- seen: the version that was seen last (only newer ones are listed); nil = all
    local parts = {}
    for _, e in ipairs(LP.NewsSince(seen)) do
        parts[#parts + 1] = "|cffffffff" .. L["Version"] .. " " .. e.version .. "|r\n"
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
    end
    return table.concat(parts, "\n")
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
    f.text = FS(child, "GameFontHighlight")
    f.text:SetPoint("TOPLEFT", 4, -4)
    f.text:SetWidth(358)
    f.text:SetJustifyV("TOP")
    if f.text.SetSpacing then f.text:SetSpacing(3) end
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
        self.text:SetText(LP.NewsText(self.since))
        local h = self.text:GetStringHeight()
        self.child:SetHeight((type(h) == "number" and h or 400) + 8)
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
