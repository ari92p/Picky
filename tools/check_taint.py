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


def main():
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
