-- Picky / NewsUI.lua : the window "What's new". It opens once, when the Picky window is opened for the first time after an update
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

-- The text of the window: every version (newest first) with its lines as bullets
function LP.NewsText()
    local parts = {}
    for _, e in ipairs(LP.NEWS) do
        parts[#parts + 1] = "|cffffd100" .. L["Version"] .. " " .. e.version .. "|r"
        for _, line in ipairs(LP.NewsLines(e)) do parts[#parts + 1] = "- " .. line end
        parts[#parts + 1] = ""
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
        pcall(f.SetTitle, f, L["Picky: what's new"])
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
        local title = FS(f, "GameFontNormalLarge", L["Picky: what's new"])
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
    sf:SetPoint("BOTTOMRIGHT", -34, 16)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(370, 400)
    sf:SetScrollChild(child)
    f.text = FS(child, "GameFontHighlight")
    f.text:SetPoint("TOPLEFT", 0, 0)
    f.text:SetWidth(366)
    f.text:SetJustifyV("TOP")
    f.child = child
    f:SetScript("OnShow", function(self)
        self.text:SetText(LP.NewsText())
        local h = self.text:GetStringHeight()
        self.child:SetHeight((type(h) == "number" and h or 400) + 8)
    end)
    f:Hide()
    frame = f
end

function LP.ShowNews()
    if LP.SleepsNow() then return end
    Build()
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
    db.newsSeen = LP.version
    if LP.NewsEntry(LP.version) then LP.ShowNews() end
end

-- A new installation has nothing "new": the current version counts as seen. Everyone else (data from an older version) sees the news once.
function LP.InitNews(db, fresh)
    if db and fresh and db.newsSeen == nil then db.newsSeen = LP.version end
end

-- seam for the self tests
function LP.NewsFrame() return frame end
