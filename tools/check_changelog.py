#!/usr/bin/env python3
"""The two changelogs must agree: News.lua (window for players) and CHANGELOG.md (developer list).

Checks: every version in News.lua has a "## version" block in CHANGELOG.md, the newest entry of both is the version in Picky.toc,
and CHANGELOG.md is sorted newest first. (CHANGELOG.md may have more versions: archived ones that never had a news entry.)
Usage: python3 tools/check_changelog.py       exit code 1 on a mismatch
"""
import os, re, sys

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
def read(name):
    with open(os.path.join(root, name), encoding="utf-8") as f:
        return f.read()

def num(v): return tuple(int(x) for x in v.split("."))

toc = re.search(r"^## Version:\s*([\d.]+)", read("Picky.toc"), re.M).group(1)
news = re.findall(r'^    \{ version = "([\d.]+)"', read("News.lua"), re.M)
log = re.findall(r"^## ([\d.]+)\s*$", read("CHANGELOG.md"), re.M)
errors = []
for v in news:
    if v not in log: errors.append("News.lua has %s, CHANGELOG.md has no block for it" % v)
if not news or news[0] != toc: errors.append("newest News.lua entry is %s, Picky.toc says %s" % (news[0] if news else "none", toc))
if not log or log[0] != toc: errors.append("newest CHANGELOG.md block is %s, Picky.toc says %s" % (log[0] if log else "none", toc))
if log != sorted(log, key=num, reverse=True): errors.append("CHANGELOG.md is not sorted newest first")
if errors:
    print("changelogs differ")
    for e in errors: print("  " + e)
    sys.exit(1)
print("ok (%d News entries, %d CHANGELOG blocks, version %s)" % (len(news), len(log), toc))
