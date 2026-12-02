#!/usr/bin/env python3
"""Static taint check: the addon (and above all its tests) must not write to game globals.

An addon that assigns to a game global or a Blizzard table (even to put the original value back) taints it. When Blizzard's own code reads it
afterwards, it runs "tainted by 'Picky'" and fails with errors like "attempt to compare ... a secret number value" (nameplates, unit frames).

Allowed writes: PickyDB (saved variables), SLASH_PICKY1, SlashCmdList["PICKY"], _G.Picky, _G.BINDING_*_PICKY*, and adding frame names to UISpecialFrames.
Tests may write nothing at all (they replace the fields of LP.Game instead).
Usage: python3 tools/check_taint.py       exit code 1 on a violation
"""
import glob, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALLOWED_GSET = {"PickyDB", "SLASH_PICKY1"}
ALLOWED_G = re.compile(r'^_G\.(Picky|BINDING_(HEADER|NAME)_PICKY\w*)$')
BLIZZARD_TABLE_WRITE = re.compile(r'\b(SlashCmdList|StaticPopupDialogs|UISpecialFrames|C_[A-Za-z]+|[A-Z][A-Za-z]*Frame|[A-Z_]{4,})\s*(\[[^\]]+\]|\.\w+)\s*=[^=]')
ALLOWED_TABLE_WRITE = re.compile(r'SlashCmdList\["PICKY"\]')


def strip(src):
    src = re.sub(r'--\[=*\[.*?\]=*\]', '', src, flags=re.S)
    src = re.sub(r'--[^\n]*', '', src)
    return src


# Events at which the game rebuilds its action bars (stealth, forms, bar pages). Picky does not listen to them: reacting there once ended in
# blocked action bars ("ADDON_ACTION_BLOCKED ... MultiBarBottomRight"), and it needs nothing from them.
BAR_EVENTS = r'(UPDATE_STEALTH|UPDATE_SHAPESHIFT_FORM|UPDATE_SHAPESHIFT_FORMS|UPDATE_BONUS_ACTIONBAR|ACTIONBAR_\w+|UPDATE_MULTI_CAST_ACTIONBAR|UPDATE_OVERRIDE_ACTIONBAR|UPDATE_VEHICLE_ACTIONBAR|UPDATE_POSSESS_BAR|PET_BAR_\w+)'
# Hooks into the game's code that Picky already has (a secure hook runs after the game's function and does not taint it): nothing new without a decision
ALLOWED_HOOKS = ('hooksecurefunc(ChatFrameUtil, "InsertLink", InsertIntoPickyEdit)', 'hooksecurefunc("ChatEdit_InsertLink", InsertIntoPickyEdit)')
# Blizzard's own frames: Picky never puts a script on them or hooks one
BLIZZARD_FRAME = r'(UIParent|WorldFrame|Minimap\w*|TradeFrame|ContainerFrame\w*|Bank\w*Frame|MerchantFrame|MailFrame|AuctionHouseFrame|PlayerFrame|TargetFrame|PartyFrame|ChatFrame\d|ActionButton\d+|MultiBar\w+|MainActionBar|StanceBar|PetActionBar\w*|GameTooltip|EditModeManagerFrame)'


def extra_rules(line):
    """Rules for the addon code (not the tests). Returns the problems found in one line (comments already removed)."""
    out = []
    bare = re.sub(r'"[^"\n]*"', '""', line)   # the text inside quotes is no code
    if re.search(r'\bLP\.On\(\s*"' + BAR_EVENTS + r'"', line) or re.search(r'RegisterEvent\(\s*"' + BAR_EVENTS + r'"', line):
        out.append("do not listen to the events at which the game rebuilds its action bars (stealth, forms, bar pages)")
    if "hooksecurefunc" in bare and not any(h in line for h in ALLOWED_HOOKS):
        out.append("a new hooksecurefunc: Picky hooks only the two chat link functions; a new hook needs a decision (and a test)")
    if re.search(r'\b' + BLIZZARD_FRAME + r'\s*[:.]\s*(HookScript|SetScript|SetAttribute|RegisterEvent|UnregisterEvent|Hide|Show|SetParent|ClearAllPoints|SetPoint)\b', bare):
        out.append("do not call a script, attribute, event or layout function on one of Blizzard's frames")
    if re.search(r'\b(MultiBar\w+|ActionButton\d+|MainActionBar|StanceBar|PetActionBar\w*|GamepadMainActionBar\w*)\b', bare) and "SCAN_TABLES" not in bare:
        out.append("Picky's code does not use the action bar frames by name (the taint scan names them in strings only)")
    return out


def selftest():
    """The rules must catch what they are for: every sample line has to be flagged, every allowed line must pass."""
    must = [
        'LP.On("UPDATE_STEALTH", function() end)', 'LP.On("ACTIONBAR_SLOT_CHANGED", f)', 'frame:RegisterEvent("UPDATE_SHAPESHIFT_FORM")',
        'hooksecurefunc("ActionButton_Update", f)', 'hooksecurefunc(GameTooltip, "Show", f)', 'TradeFrame:HookScript("OnShow", f)',
        'UIParent:SetScript("OnUpdate", f)', 'MultiBarBottomLeft:Hide()', 'local b = ActionButton1', 'MerchantFrame:SetPoint("TOP")',
    ]
    ok = [
        'hooksecurefunc(ChatFrameUtil, "InsertLink", InsertIntoPickyEdit)', 'hooksecurefunc("ChatEdit_InsertLink", InsertIntoPickyEdit)',
        'LP.On("PLAYER_REGEN_ENABLED", f)', 'local x = "MultiBarBottomLeft"', 'if TradeFrame and TradeFrame:IsShown() then', 'win:HookScript("OnShow", f)',
        'local SCAN_TABLES = { "MainActionBar", "StanceBar" }',
    ]
    bad = [l for l in must if not extra_rules(l)] 
    wrong = [l for l in ok if extra_rules(l)]
    for l in bad: print("selftest: NOT flagged: " + l)
    for l in wrong: print("selftest: flagged but allowed: " + l)
    return 1 if bad or wrong else 0


def main():
    if "--selftest" in sys.argv:
        return selftest()
    problems = []
    for path in sorted(glob.glob(os.path.join(ROOT, "*.lua"))):
        name = os.path.basename(path)
        is_test = name.startswith("Tests")
        out = subprocess.run(["luajit", "-bl", path], capture_output=True).stdout.decode("utf-8", errors="replace")   # bytecode listings can hold any bytes
        for g in sorted(set(re.findall(r'GSET.*?;\s*"([^"]+)"', out))):
            if is_test or g not in ALLOWED_GSET:
                problems.append(f"{name}: assigns the global {g}")
        src = strip(open(path, encoding="utf-8").read())
        for lineno, line in enumerate(src.split("\n"), 1):
            if not is_test:
                # A state driver showed our own click area again about once a second, over boxes that were already picked.
                # Allowed: the combat guard (Pick.lua), a "combat" driver whose snippet only HIDES (it never shows anything again by itself).
                if re.search(r'\bRegister(State|Attribute)Driver\b', line) and 'RegisterStateDriver(guard, "combat", "[combat] fight; calm")' not in line and "if not RegisterStateDriver then return false end" not in line and "function LP.GuardInfo()" not in line and "return RegisterStateDriver ~= nil, guard ~= nil" not in line:
                    problems.append(f"{name}:{lineno}: state drivers are not allowed (they show frames again by themselves)")
                # Picky's tooltips go through LP.Tip(): the game's GameTooltip creates its text lines for whoever needs them first, and lines that Picky's
                # code created are tainted for good (the game reads them for every tooltip). Reading (GetOwner, GetItem, IsShown) is fine.
                if re.search(r'\bGameTooltip:(SetOwner|SetText|AddLine|AddDoubleLine|SetBagItem|SetHyperlink|SetTradeTargetItem|ClearLines|Show|Hide)\b', line):
                    problems.append(f"{name}:{lineno}: use LP.Tip() for Picky's tooltips, not GameTooltip (even hiding it runs the game's OnHide code as tainted code)")
                # A function that Picky puts into the game's tooltip handling runs inside the game's code for every tooltip (also the action bars'),
                # and the code that goes on after it counts as tainted.
                if re.search(r'\bAddTooltipPostCall\b|\bTooltipDataProcessor\.|\bTooltipDataProcessor:|GameTooltip:HookScript|GameTooltip\.HookScript|GameTooltip:SetScript|GameTooltip\.SetScript', line):
                    problems.append(f"{name}:{lineno}: no hook into the game's tooltips (it makes the game's own code run tainted)")
                # Calling the game's OnEnter / UpdateTooltip of a button from Picky's code makes what it writes tainted
                # (MultiBarRightButton12.UpdateTooltip was found tainted by Picky that way). Picky's own click area may run its own OnEnter.
                if re.search(r'\bUpdateTooltip\b|\bfocus[.:]GetScript\b', line):
                    problems.append(f"{name}:{lineno}: do not run the game's UpdateTooltip/OnEnter from Picky's code")
                # A protected child makes its parent protected: Blizzard's own code is then blocked in combat ("PickyFrame:Hide()").
                m2 = re.search(r'CreateFrame\(\s*"[^"]*"\s*,\s*[^,]+,\s*([^,]+),\s*"[^"]*Secure\w*Template', line)
                if m2 and m2.group(1).strip() != "UIParent":
                    problems.append(f"{name}:{lineno}: a secure frame must be created on UIParent, not on {m2.group(1).strip()}")
            if not is_test:
                for msg in extra_rules(line):
                    problems.append(f"{name}:{lineno}: {msg}")
            for m in re.finditer(r'\b_G(\.\w+|\[[^\]]+\])\s*=[^=]', line):
                target = "_G" + m.group(1)
                if is_test or not ALLOWED_G.match(target):
                    problems.append(f"{name}:{lineno}: writes {target}")
            m = BLIZZARD_TABLE_WRITE.search(line)
            if m and not ALLOWED_TABLE_WRITE.search(line) and not re.match(r'\s*(local|function)\b', line) and "LP." not in line[:m.start()]:
                if is_test or True:
                    problems.append(f"{name}:{lineno}: writes into a game table: {m.group(0).strip()[:50]}")
    if problems:
        print("TAINT RISK:")
        for p in problems:
            print("  " + p)
        return 1
    print("ok: no game global is written")
    return 0


if __name__ == "__main__":
    sys.exit(main())
