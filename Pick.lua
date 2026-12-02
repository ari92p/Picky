-- Picky / Pick.lua : right-click picking (inventory + trade window)
local ADDON, LP = ...
local L = LP.L

-- 1) Detect "locked" ------------------------------------------------------------
local LOCKED_SET = { ["locked"] = true, ["verschlossen"] = true, ["abgeschlossen"] = true }
local function IsTextLocked(t)
    if not t then return false end
    if _G.LOCKED and t == _G.LOCKED then return true end
    return LOCKED_SET[t:lower()] == true
end
LP.IsLockedText = IsTextLocked

local function DataLocked(data)
    if not data or not data.lines then return false end
    for _, line in ipairs(data.lines) do
        if IsTextLocked(line.leftText) then return true end
    end
    return false
end

local function ContainerItemID(bag, slot)
    if C_Container and C_Container.GetContainerItemID then return C_Container.GetContainerItemID(bag, slot) end
    return GetContainerItemID(bag, slot)
end

local scan = CreateFrame("GameTooltip", "PickyScanTip", nil, "GameTooltipTemplate")

-- Is exactly THIS box (bag/slot) currently locked? The state belongs to the individual item,
-- not to the item ID: a picked box no longer shows "Locked" and must be opened normally.
local function SlotLocked(bag, slot)
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local data = C_TooltipInfo.GetBagItem(bag, slot)
        if not data then return nil end
        return DataLocked(data)
    end
    scan:SetOwner(UIParent, "ANCHOR_NONE")
    scan:SetBagItem(bag, slot)
    local locked = false
    for i = 2, scan:NumLines() do
        local fs = _G["PickyScanTipTextLeft" .. i]
        if fs and IsTextLocked(fs:GetText()) then locked = true end
    end
    scan:Hide()
    return locked
end

-- Diagnosis: the text lines the client gives for a bag slot (what the lock check reads)
function LP.SlotLines(bag, slot)
    if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return "no C_TooltipInfo" end
    local d = C_TooltipInfo.GetBagItem(bag, slot)
    if not d or not d.lines then return "no data" end
    local t = {}
    for _, line in ipairs(d.lines) do t[#t + 1] = tostring(line.leftText) end
    return table.concat(t, " | ")
end

-- Seams for the self tests (see LP.Game in Core.lua): tests replace these fields, never a game function
LP.Game.ContainerItemID = ContainerItemID
LP.Game.SlotLocked = SlotLocked
LP.Game.Time = function() return GetTime() end

-- Boxes just picked: the client needs a moment until the tooltip no longer shows "Locked".
-- During this grace period the slot counts as open, so "Pick Lock" is never cast again on an open box.
local recentPick = {}
local PICK_GRACE = 3
function LP.MarkPicked(bag, slot)
    recentPick[bag .. ":" .. slot] = LP.Game.Time()
end
function LP.ClearRecentPicks() for k in pairs(recentPick) do recentPick[k] = nil end end   -- for the self tests
function LP.RecentlyPicked(bag, slot)
    local t = recentPick[bag .. ":" .. slot]
    return t ~= nil and (LP.Game.Time() - t) < PICK_GRACE
end

local lockableID = {}      -- item IDs that have shown "Locked" at least once
local notLockableUntil = {} -- unknown items without a lock: do not check again for 30 seconds
function LP.IsLockedItem(bag, slot)
    local id = LP.Game.ContainerItemID(bag, slot)
    if not id then return false end
    if LP.RecentlyPicked(bag, slot) then return false end   -- just picked: counts as open (see above)
    local box = LP.BOXES[id]
    local req = box and box[1]
    if not box and not lockableID[id] then
        local untilT = notLockableUntil[id]
        if untilT and LP.Game.Time() < untilT then return false end
    end
    local locked = LP.Game.SlotLocked(bag, slot)
    if locked == nil then return false end
    if locked then
        lockableID[id] = true
        notLockableUntil[id] = nil
        return true, req
    end
    if not box and not lockableID[id] then notLockableUntil[id] = LP.Game.Time() + 30 end
    return false
end

local function TradeSlotLocked()
    if not GetTradeTargetItemLink or not GetTradeTargetItemLink(7) then return false end
    if LP.tradePickedAt and (GetTime() - LP.tradePickedAt) < PICK_GRACE then return false end   -- eben geknackt
    if C_TooltipInfo and C_TooltipInfo.GetTradeTargetItem then
        return DataLocked(C_TooltipInfo.GetTradeTargetItem(7))
    end
    scan:SetOwner(UIParent, "ANCHOR_NONE")
    scan:SetTradeTargetItem(7)
    local locked = false
    for i = 2, scan:NumLines() do
        local fs = _G["PickyScanTipTextLeft" .. i]
        if fs and IsTextLocked(fs:GetText()) then locked = true end
    end
    scan:Hide()
    return locked
end

LP.TradeBoxLocked = TradeSlotLocked   -- the box button picks the box in the trade window (and a seam for the self tests)

-- 2) Click area: right-click on the box = pick ----------------------------------------------
-- Secure buttons must not be changed in combat -> only outside combat.
local overlay = CreateFrame("Button", "PickyOverlay", UIParent, "SecureActionButtonTemplate")
overlay:RegisterForClicks("RightButtonUp", "RightButtonDown")   -- trigger depends on client setting (down/up)
overlay:SetFrameStrata("DIALOG")
overlay:EnableMouse(true)
-- Only the right button belongs to this frame. Left click (pick up, move, drag the box), middle and the side buttons go through to the bag button
-- underneath; before, the area swallowed them and a pickable box could not be moved in the bags. Set once here, out of combat.
if overlay.SetPassThroughButtons then overlay:SetPassThroughButtons("LeftButton", "MiddleButton", "Button4", "Button5") end
overlay:Hide()
-- The click area hangs on UIParent (see PlaceOverlay), not on a bag button, so it needs no state driver. (A "visibility" state driver
-- showed it again about once a second after our own Hide(): the area came back over boxes that were already picked and swallowed
-- every right-click on them.)

-- No click hooks on Picky's secure buttons (click area, box button, test slots): PreClick/PostClick would run Picky's code inside the
-- click of a protected button. Instead the pick target is noticed when the cast STARTS: a click on one of these buttons has the mouse over it.
LP.pickButtons = {}
-- Combat: addon code cannot hide a secure button once the fight has started, so a button that was shown stays clickable (and shows its tooltip)
-- for the whole fight. A secure STATE DRIVER can: when the fight starts it runs a small restricted snippet that hides all of Picky's secure
-- buttons (and does nothing else, so unlike a visibility driver it never shows them again by itself). Out of combat only (frame refs).
LP.GUARD_SNIPPET = [[ self:SetAttribute("last", newstate) if newstate == "fight" then local n = self:GetAttribute("count") or 0 local hid = 0 for i = 1, n do local f = self:GetFrameRef("b" .. i) if f then f:Hide() hid = hid + 1 end end self:SetAttribute("hid", hid) end ]]
LP.guarded = {}
local guard, guardCount = nil, 0
function LP.GuardSecure(b)
    if LP.Game.InCombat() then return false end
    LP.guarded[#LP.guarded + 1] = b
    if not RegisterStateDriver then return false end
    return (pcall(function()
        if not guard then
            guard = CreateFrame("Frame", "PickyCombatGuard", UIParent, "SecureHandlerStateTemplate")
            guard:SetAttribute("_onstate-combat", LP.GUARD_SNIPPET)
            RegisterStateDriver(guard, "combat", "[combat] fight; calm")
        end
        guardCount = guardCount + 1
        guard:SetFrameRef("b" .. guardCount, b)
        guard:SetAttribute("count", guardCount)
    end))
end
-- What the guard looks like (for "/picky guard" and the state dump): is the driver function there, was the guard frame made, how many buttons
function LP.GuardInfo()
    local state, last, hid
    if guard then state, last, hid = guard:GetAttribute("state-combat"), guard:GetAttribute("last"), guard:GetAttribute("hid") end
    return RegisterStateDriver ~= nil, guard ~= nil, guardCount, state, last, hid   -- (the last three are written by the driver itself: did its code run?)
end
function LP.RegisterPickButton(b, target)
    LP.pickButtons[#LP.pickButtons + 1] = { b = b, target = target }
    LP.GuardSecure(b)
end
-- What the mouse is over, among the registered buttons: { bag =, slot =, trade = } or nil
function LP.ClickedPickTarget()
    for _, s in ipairs(LP.pickButtons) do
        if s.b:IsShown() and s.b:IsMouseOver() then
            local bag, slot, trade = s.target(s.b)
            if bag or trade then return { bag = bag, slot = slot, trade = trade } end
        end
    end
end
-- Remember WHAT is being picked (for the grace period after success) and when (for the diagnosis below)
LP.On("UNIT_SPELLCAST_START", function(_, unit, _, spellId)
    if unit ~= "player" or LP.Game.InCombat() or LP.Game.IsSecret(spellId) or spellId ~= LP.PICK_SPELL_ID then return end
    local t = LP.ClickedPickTarget()
    if not t then return end
    t.t = GetTime()
    LP.lastPickTarget, LP.lastClickAt = t, t.t
    LP.DevDebug("pick", "pick started on %s", t.trade and "trade slot" or ("bag " .. tostring(t.bag) .. " slot " .. tostring(t.slot)))
end)
LP.RegisterPickButton(overlay, function(self) return self.bag, self.slot, self.isTrade end)

-- Diagnosis: red game errors and failed casts right after a pick are logged too, so "nothing happens" can be explained.
LP.On("UI_ERROR_MESSAGE", function(_, _, msg)
    if LP.Game.IsSecret(msg) then return end
    if LP.lastClickAt and GetTime() - LP.lastClickAt < 2 then LP.DevDebug("pick", "game message right after the click: %s", tostring(msg)) end
end)
for _, ev in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_START" }) do
    LP.On(ev, function(e, unit, _, spellId)
        if unit == "player" and not LP.Game.IsSecret(spellId) and LP.lastClickAt and GetTime() - LP.lastClickAt < 5 then
            LP.DevDebug("pick", "%s spell=%s", e, tostring(spellId))
        end
    end)
end

-- Put the click area over a frame WITHOUT parenting or anchoring it to that frame: a protected frame that hangs on a Blizzard bag
-- button makes the button protected, and in combat Blizzard's own bag code is then blocked ("SetPassThroughButtons").
-- So the area stays on UIParent and is placed by screen position and scale. Returns false when the frame has no position yet.
local function PlaceOverlay(focus)
    local l, b, w, h = focus:GetRect()
    if not (l and b and w and h) then return false end
    local fs, ps = focus:GetEffectiveScale(), UIParent:GetEffectiveScale()
    overlay.target = focus
    overlay:SetParent(UIParent)
    overlay:SetScale((fs and ps and ps > 0) and fs / ps or 1)
    overlay:ClearAllPoints()
    overlay:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    overlay:SetSize(w, h)
    return true
end

local function HideOverlay()
    if not LP.Game.InCombat() and overlay:IsShown() then
        local from = debugstack and debugstack(2, 1, 0) or ""   -- who hid it (file and line of the caller)
        LP.DevDebug("pick", "click area hidden (bag %s slot %s) by %s", tostring(overlay.bag), tostring(overlay.slot), (function() local f, n = tostring(from):match("Picky[/\\]([%w_]+%.lua)[\"%]]*:(%d+)") return f and (f .. ":" .. n) or "?" end)())
        overlay:Hide()
    end
    if not LP.Game.InCombat() then overlay.target = nil end
end

-- Is the thing under the click area still a box that needs picking? (false for an empty slot, an item that is not a box, a picked box)
local function StillLocked(self)
    if self.isTrade then return TradeSlotLocked() and true or false end
    if not (self.bag and self.slot) then return false end
    if LP.Game.ContainerItemID(self.bag, self.slot) == nil then return false end
    return LP.IsLockedItem(self.bag, self.slot) and true or false
end
LP.OverlayStillLocked = StillLocked
-- The tooltip hint "Right-click to pick": only while this very box is still locked (a picked box must not say it)
-- Returns the hint text for the tooltip, or nil.
local function TooltipHint(self)
    if StillLocked(self) and LP.db and LP.db.pick.hint then
        return "|cff00ccffPicky|r  |cff4de88a" .. L["Right-click to pick"] .. "|r"
    end
end
LP.OverlayTooltipHint = TooltipHint

-- The area no longer hangs on the bag button, so it does not disappear with it any more: while it is shown, check a few times a second
-- that the frame under it is still visible and that this very box is still locked; otherwise hide it (a right-click on a box that is
-- already picked would do nothing at all).
do
    local acc = 0
    overlay:HookScript("OnUpdate", function(self, dt)
        acc = acc + dt
        if acc < 0.2 then return end
        acc = 0
        if LP.Game.InCombat() or not self:IsShown() then return end
        local t = self.target
        if not t or not t:IsVisible() or not StillLocked(self) then HideOverlay() end
    end)
end

local function GetMouseFocusCompat() return LP.Game.MouseFocus() end

local function GetBagAndSlot(frame)
    if not frame then return nil, nil end
    local bag, slot
    local via = "api"   -- where we got the bag slot from: "api" = the button tells us itself, "parent" = guessed via the parent frame
    if type(frame.GetBagID) == "function" then
        bag = frame:GetBagID()
    elseif frame.bag then
        bag = frame.bag
    elseif frame.bagID then
        bag = frame.bagID
    elseif frame.GetParent and frame:GetParent() and frame:GetParent().GetID then
        bag = frame:GetParent():GetID()
        via = "parent"
    end
    if type(frame.GetID) == "function" then slot = frame:GetID() end
    if type(bag) == "number" and type(slot) == "number" and slot > 0 then return bag, slot, via end
    return nil, nil
end

-- Safety for the guessed bag slot (parent ID): the game's tooltip must show exactly the item of this slot, on this frame; otherwise it is
-- a foreign window (action bar, chat link ...) and gets no click area. (The modern client tells the bag slot itself: GetBagID, no guess.)
local function TooltipItemMismatch(bag, slot, focus)
    local want = ContainerItemID(bag, slot)
    if not want then return true end
    -- Picky only READS the game's tooltip. No tooltip (yet) or no readable item = unsure = not rejected; a tooltip that shows
    -- another item is rejected, and so is one that belongs to another frame than the one under the mouse.
    if not GameTooltip:IsShown() then return false end
    local ok, _, link = pcall(GameTooltip.GetItem, GameTooltip)
    local have = ok and type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
    if have == nil then return false end
    if have ~= want then return true end
    local owner = GameTooltip:GetOwner()
    return owner ~= nil and owner ~= focus and owner ~= (focus.GetParent and focus:GetParent())
end

-- Windows where a right-click on a bag item already means something else (sell, deposit, attach, auction):
-- there the click area must not cover the box, otherwise the item cannot be sold or stored.
local BUSY_FRAMES = { "MerchantFrame", "BankFrame", "MailFrame", "AuctionHouseFrame", "AuctionFrame", "GuildBankFrame" }
local function RightClickBusy()
    for _, name in ipairs(BUSY_FRAMES) do
        local f = _G[name]
        if f and f.IsShown and f:IsShown() then return true end
    end
    return false
end

local function CheckOverlayRaw(focus)
    if LP.Game.InCombat() or not LP.db or not LP.IsRogue() then return end
    if LP.Off("area") then HideOverlay() return end
    if not focus or not focus:IsVisible() then HideOverlay() return end
    if focus == overlay or (focus.GetParent and focus:GetParent() == overlay) then return end
    if IsShiftKeyDown() then HideOverlay() return end   -- Shift held = move the box normally

    -- Trade window, slot 7 ("Wird nicht getauscht" / "Will not be traded")
    -- Foreign frames sometimes return no text from GetName() (e.g. the damage meter): only use strings
    local function SafeName(f)
        if not f or type(f.GetName) ~= "function" then return "" end
        local ok, n = pcall(f.GetName, f)
        return (ok and type(n) == "string") and n or ""
    end
    local fname = SafeName(focus)
    local parent = type(focus.GetParent) == "function" and focus:GetParent() or nil
    local pname = SafeName(parent)
    if fname:find("TradeRecipientItem7") or pname:find("TradeRecipientItem7") then
        if TradeSlotLocked() then
            if overlay:IsShown() and overlay.isTrade and overlay.target == focus then return end   -- already there, do not set anything again
            overlay.isTrade, overlay.bag, overlay.slot = true, nil, nil
            if not PlaceOverlay(focus) then HideOverlay() return end
            overlay:SetFrameLevel(focus:GetFrameLevel() + 5)
            overlay:SetAttribute("type", "macro")
            overlay:SetAttribute("macrotext", "/cast " .. LP.PickName() .. "\n/run ClickTargetTradeButton(7)")
            overlay:SetAttribute("spell", nil)
            overlay:SetAttribute("target-bag", nil)
            overlay:SetAttribute("target-slot", nil)
            overlay:Show()
            LP.DevDebug("pick", "click area on the trade slot (item is locked)")
            return
        end
    end

    if RightClickBusy() then HideOverlay() return end   -- vendor, bank, mail, auction house: normal right-click

    -- Inventar
    local bag, slot, via = GetBagAndSlot(focus)
    if bag and slot and via == "parent" and TooltipItemMismatch(bag, slot, focus) then
        -- this fires for every item tooltip of foreign frames: log each guessed slot only once in a row
        local key = bag .. ":" .. slot
        if key ~= LP.lastForeignKey then
            LP.lastForeignKey = key
            LP.DevDebug("pick", "ignored a foreign frame (guessed bag %d slot %d, tooltip shows another item)", bag, slot)
        end
        HideOverlay()
        return
    end
    if bag and slot then
        local locked, req = LP.IsLockedItem(bag, slot)
        if locked then
            local ok = (not req) or LP.skillEstimated or LP.Skill() >= req
            if ok then
                if overlay:IsShown() and overlay.bag == bag and overlay.slot == slot and overlay.target == focus then return end   -- already there
                overlay.isTrade, overlay.bag, overlay.slot = nil, bag, slot
                if not PlaceOverlay(focus) then HideOverlay() return end
                overlay:SetFrameLevel(focus:GetFrameLevel() + 5)
                overlay:SetAttribute("type", "spell")
                overlay:SetAttribute("spell", LP.PickName())
                overlay:SetAttribute("target-bag", bag)
                overlay:SetAttribute("target-slot", slot)
                overlay:SetAttribute("macrotext", nil)
                overlay:Show()
                LP.DevDebug("pick", "click area on bag %d slot %d (needs %s, skill %d, item %s) tooltip lines: %s", bag, slot, req, LP.Skill(),
                    tostring(LP.Game.ContainerItemID(bag, slot)), LP.SlotLines and LP.SlotLines(bag, slot) or "?")
                return
            else
                local key = bag .. ":" .. slot   -- the mouse watch asks again and again: say it once per slot
                if key ~= LP.lastTooLowKey then
                    LP.lastTooLowKey = key
                    LP.Debug("pick", "bag %d slot %d is locked but your skill is too low (needs %s, skill %d)", bag, slot, req, LP.Skill())
                end
            end
        end
    end
    HideOverlay()
end

-- Seams for the self tests (the frame and the decision functions; nothing here changes behaviour)
LP.Overlay = overlay
LP.CheckOverlayRaw = CheckOverlayRaw

-- The tooltip hook runs for EVERY item tooltip in the whole game (including other addons, damage meters, ...):
-- an error must never escape here; when in doubt the click area is simply hidden.
local function CheckOverlay(focus)
    local ok, err = pcall(CheckOverlayRaw, focus)
    if not ok then
        HideOverlay()
        err = tostring(err)
        if err ~= LP.lastCheckError then   -- say each error once: the watch asks again and again
            LP.lastCheckError = err
            LP.DevDebug("pick", "the click area check failed: %s", err)
        end
    end
end

-- In combat Picky looks at neither the mouse nor the tooltip: no mouse focus query, no click area, no tooltip changes. Everything that
-- reacts to a tooltip or the mouse goes through here, so the check happens before the game is asked anything.
local function CheckOverlayAtMouse()
    if LP.Game.InCombat() then return end
    CheckOverlay(GetMouseFocusCompat())
end
LP.CheckOverlayAtMouse = CheckOverlayAtMouse

-- The click area cannot be hidden in combat, so a slot that has one keeps it for the whole fight and the mouse never reaches Blizzard's own
-- slot button below it. It must therefore keep showing its tooltip in combat: with no handler the slot would have no tooltip at all.
-- (New click areas are not made in combat, see CheckOverlayAtMouse: other slots show the game's own tooltip then.)
overlay:SetScript("OnEnter", function(self)
    LP.Tip():SetOwner(self, "ANCHOR_RIGHT")
    if self.isTrade then
        if LP.Tip().SetTradeTargetItem then LP.Tip():SetTradeTargetItem(7) end
    elseif self.bag and self.slot then
        LP.Tip():SetBagItem(self.bag, self.slot)
    end
    local hint = TooltipHint(self)
    if hint then
        LP.Tip():AddLine(" ")
        LP.Tip():AddLine(hint)
    end
    LP.Tip():Show()
end)
overlay:SetScript("OnLeave", function(self)
    HideOverlay()
    if LP.Tip():GetOwner() == self then LP.Tip():Hide() end
end)

-- Test switches (Developer tab, saved in LP.db.off): parts of Picky that are switched off to find the cause of blocked actions.
-- tooltip = no mouse watch for the click area (takes effect at the next /reload), area = no click area, count = no box counting, box = no box button.
function LP.Off(name) return LP.db ~= nil and type(LP.db.off) == "table" and LP.db.off[name] == true end
function LP.OffList()
    local t = {}
    for _, n in ipairs({ "tooltip", "area", "count", "box" }) do if LP.Off(n) then t[#t + 1] = n end end
    return t
end

-- Watching the mouse. The click area used to be made from a function that Picky put into the game's tooltip handling
-- (TooltipDataProcessor.AddTooltipPostCall): it then ran inside the game's code for EVERY item tooltip, also the tooltips of the action bars,
-- and the game's own code that went on afterwards counted as tainted ("ADDON_ACTION_BLOCKED ... ActionButton:SetAttribute" in a fight).
-- Now Picky's own frame looks at what is under the mouse ten times a second instead; nothing of the game's code ever calls Picky.
local watch
local lastFocus, pending = nil, 0   -- what was under the mouse at the last look, and how many more looks it gets
function LP.AreaWatchWanted() return not LP.Off("tooltip") end
function LP.StartAreaWatch()
    if watch or not LP.AreaWatchWanted() then return end
    watch = CreateFrame("Frame")
    local acc = 0
    watch:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 0.1 then return end
        acc = 0
        if LP.sleeping or LP.Game.InCombat() then return end
        local focus = LP.Game.MouseFocus()
        if focus ~= lastFocus then lastFocus, pending = focus, 3 end   -- the mouse moved on: look at what is there (a few times: a tooltip may need a moment)
        if pending > 0 then
            pending = pending - 1
            CheckOverlay(focus)
        end
    end)
end
function LP.AreaRecheck() pending = 3 end   -- something changed under a resting mouse (a bag update): look again
function LP.AreaWatchFrame() return watch end   -- seam for the self tests

LP.On("MODIFIER_STATE_CHANGED", function()
    if LP.Game.InCombat() then return end
    if IsShiftKeyDown() then HideOverlay() else CheckOverlayAtMouse() end
end)
LP.On("BAG_UPDATE_DELAYED", function() LP.AreaRecheck() end)
LP.On("TRADE_CLOSED", HideOverlay)
-- the box button follows the trade window: the box in slot 7 comes first, and it goes back to the bags when the trade ends
for _, ev in ipairs({ "TRADE_SHOW", "TRADE_CLOSED", "TRADE_TARGET_ITEM_CHANGED" }) do
    LP.On(ev, function() LP.After(0.2, function() if LP.ApplyBoxButton then LP.ApplyBoxButton() end end) end)
end
LP.On("PLAYER_ENTERING_WORLD", HideOverlay)   -- the state driver shows the area once at login: nothing to click yet
-- A vendor/bank/mail/auction window just opened: the click area must not stay on a box under the mouse
for _, ev in ipairs({ "MERCHANT_SHOW", "BANKFRAME_OPENED", "MAIL_SHOW", "AUCTION_HOUSE_SHOW", "GUILDBANKFRAME_OPENED" }) do
    LP.On(ev, HideOverlay)
end

-- After picking (or any change to bags/trade) re-check the state:
-- click area gone, then decide again with the box's current state.
-- If the box is open now, the area stays gone and the normal right-click opens it.
-- After combat: the click area cannot be hidden in combat. Clean up now and decide again,
-- so it does not hang on a reused button with stale bag/slot values.
LP.On("PLAYER_REGEN_ENABLED", function()
    HideOverlay()
    LP.After(0.1, CheckOverlayAtMouse)
end)

-- Refresh the tooltip without mouse movement: only Picky's OWN click area (it shows Picky's own tooltip) is asked to show it again.
-- Picky never calls the game's OnEnter or UpdateTooltip of a button under the mouse: what Picky's code calls and writes there belongs to
-- Picky ("tainted"), and a guessed bag slot also matches action bar buttons (MultiBarRightButton12.UpdateTooltip was found tainted that way).
-- The game's own tooltip of a bag slot is therefore rebuilt only when the mouse enters the slot again.
local function RefreshTooltip()
    if LP.Game.InCombat() then return end
    pcall(function()
        if overlay:IsShown() and overlay:IsMouseOver() then
            local fn = overlay:GetScript("OnEnter")
            if fn then fn(overlay) end
        end
    end)
end

LP.RefreshTooltip = RefreshTooltip   -- seam for the self tests

local function Recheck(refreshTip)
    if LP.Game.InCombat() then return end
    HideOverlay()
    LP.After(0.15, function()
        CheckOverlayAtMouse()
        if refreshTip then RefreshTooltip() end
    end)
end
LP.On("BAG_UPDATE_DELAYED", function() Recheck(true) end)
LP.On("ITEM_LOCK_CHANGED", function() Recheck(false) end)
LP.On("TRADE_TARGET_ITEM_CHANGED", function() Recheck(true) end)
LP.On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, a, b)
    if unit ~= "player" or LP.Game.IsSecret(a) or LP.Game.IsSecret(b) then return end   -- secret in combat: cannot be compared
    local id = (type(b) == "number" and b) or (type(a) == "number" and a)
    local name = (type(a) == "string" and a)
    -- only re-check after "Pick Lock" (not after every spell)
    if id == LP.PICK_SPELL_ID or (name and name == LP.PickName()) then Recheck(true) end
end)

-- Hover check (debug): explains why a click area appears under the mouse or not ----------------------
function LP.InspectHover()
    if LP.Game.InCombat() then return end   -- no mouse or tooltip work in combat
    local focus = GetMouseFocusCompat()
    if not focus then LP.Print(L["Nothing under the mouse."]) return end
    local function SafeName(f)
        if not f or type(f.GetName) ~= "function" then return "?" end
        local ok, n = pcall(f.GetName, f)
        return (ok and type(n) == "string") and n or "(unnamed)"
    end
    local lines = {}
    lines[#lines + 1] = "frame: " .. SafeName(focus)
    local parent = type(focus.GetParent) == "function" and focus:GetParent() or nil
    lines[#lines + 1] = "parent: " .. SafeName(parent)
    local bag, slot = GetBagAndSlot(focus)
    lines[#lines + 1] = ("bag/slot: %s / %s"):format(tostring(bag), tostring(slot))
    if bag and slot then
        local id = (C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemID(bag, slot)) or nil
        local locked, req = LP.IsLockedItem(bag, slot)
        lines[#lines + 1] = ("item id: %s, locked: %s, needs skill: %s"):format(tostring(id), tostring(locked), tostring(req))
        lines[#lines + 1] = ("your skill: %d (estimated: %s) -> %s"):format(LP.Skill(), tostring(LP.skillEstimated),
            (not locked) and "no click area (not locked)" or ((not req) or LP.skillEstimated or LP.Skill() >= req) and "click area expected" or "no click area (skill too low)")
    end
    local nm = SafeName(focus) .. SafeName(parent)
    if nm:find("TradeRecipientItem7", 1, true) then
        lines[#lines + 1] = "trade slot 7: locked = " .. tostring(TradeSlotLocked())
    end
    lines[#lines + 1] = ("click area shown: %s | combat lockdown: %s | shift held: %s"):format(
        tostring(overlay:IsShown()), tostring(LP.Game.InCombat()), tostring(IsShiftKeyDown()))
    for _, l in ipairs(lines) do
        LP.Print("hover> " .. l)
        LP.DevDebug("pick", "hover> %s", l)
    end
end

-- 4) Detect success (-> statistics, auto-leave) -------------------------------------
LP.On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, a, b)
    if unit ~= "player" or LP.Game.IsSecret(a) or LP.Game.IsSecret(b) then return end   -- secret in combat: cannot be compared
    local id = (type(b) == "number" and b) or (type(a) == "number" and a)
    local name = (type(a) == "string" and a)
    if id == LP.PICK_SPELL_ID or (name and name == LP.PickName()) then
        -- treat the picked box as open for a short time (no second "Pick Lock" on an open box)
        local t = LP.lastPickTarget
        if t and (GetTime() - t.t) < 15 then
            if t.bag and t.slot then LP.MarkPicked(t.bag, t.slot) end
            if t.trade then LP.tradePickedAt = GetTime() end
            LP.DevDebug("pick", "marked as picked: %s (no click area for %ds)", t.trade and "trade slot" or ("bag " .. tostring(t.bag) .. " slot " .. tostring(t.slot)), PICK_GRACE)
            LP.lastPickTarget = nil
            LP.After(0.3, function() if RefreshTooltip then RefreshTooltip() end end)
        end
        if LP.OnPickSuccess then LP.OnPickSuccess() end
    end
end)

-- 5) The box list: which boxes are in the bags, and what comes next --------------------------------------------------------------
-- One entry per known box: action "open" (already picked, a normal use opens it) or "pick" (locked and your skill is enough).
-- Boxes that need more skill are only counted. Open boxes come first, then the highest skill you can pick (the best chance to rise).
LP.Game.BagSlots = function(bag)
    if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
    return (GetContainerNumSlots and GetContainerNumSlots(bag)) or 0
end
function LP.BoxList()
    local list, tooHigh = {}, 0
    local skill = LP.Skill()
    local withOpen = LP.db and LP.db.pick and LP.db.pick.openBoxes   -- off by default: Picky picks, the player opens (people trade boxes back)
    for bag = 0, 5 do
        for slot = 1, LP.Game.BagSlots(bag) do
            local id = LP.Game.ContainerItemID(bag, slot)
            local box = id and LP.BOXES[id]
            if box then
                local locked
                if LP.RecentlyPicked(bag, slot) then locked = false else locked = LP.Game.SlotLocked(bag, slot) end
                if locked == false then
                    if withOpen then list[#list + 1] = { bag = bag, slot = slot, id = id, action = "open", req = box[1] } end
                elseif locked then
                    if LP.skillEstimated or skill >= box[1] then
                        list[#list + 1] = { bag = bag, slot = slot, id = id, action = "pick", req = box[1] }
                    else
                        tooHigh = tooHigh + 1
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.action ~= b.action then return a.action == "open" end
        if a.req ~= b.req then return a.req > b.req end
        if a.bag ~= b.bag then return a.bag < b.bag end
        return a.slot < b.slot
    end)
    return list, tooHigh
end

-- Refresh the stored list (LP.boxes, LP.boxesTooHigh) a moment after anything in the bags or the cast changed, then tell the UI.
function LP.RecountBoxes()
    if not LP.db or not LP.IsRogue() or LP.Off("count") then LP.boxes, LP.boxesTooHigh = {}, 0 else LP.boxes, LP.boxesTooHigh = LP.BoxList() end
end
local boxPending, boxPendingAt = false, 0
local BOX_PENDING_MAX = 3   -- a recount that never ran (its timer got lost) must not block all later ones
function LP.RefreshBoxes()
    local now = LP.Game.Time()
    if boxPending and now - boxPendingAt < BOX_PENDING_MAX then return end
    boxPending, boxPendingAt = true, now
    LP.After(0.2, function()
        boxPending = false
        LP.RecountBoxes()
        if LP.ApplyBoxButton then LP.ApplyBoxButton() end
        if LP.UpdateMinimapState then LP.UpdateMinimapState() end
    end)
end
LP.boxes, LP.boxesTooHigh = {}, 0
-- (not ITEM_LOCK_CHANGED: it fires for every item picked up or dragged and changes nothing about a box)
for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED" }) do
    LP.On(ev, function() LP.RefreshBoxes() end)
end
LP.On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit) if unit == "player" then LP.RefreshBoxes() end end)

function LP.OnLogin()
    LP.StartAreaWatch()
    local off = LP.OffList()
    if #off > 0 then LP.Print("|cffff5959TEST SWITCHES ON|r (Developer tab): " .. table.concat(off, ", ")) end
    if LP.BuildMinimap then LP.BuildMinimap() end
end
