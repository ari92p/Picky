#!/bin/bash
# Check everything that can be checked without the game.
#   tools/check_all.sh          everything
#   tools/check_all.sh --fast   without the mutation test
# 1. syntax of every Lua file   2. no write to a game global (taint)   3. all tests   4. old saved data (tools/testdata) loads and the tests pass on it
# 5. three runs in a row (must be identical)   6. random orders (no test may depend on another one)   7. mutation test (every deliberate bug must be noticed)
cd "$(dirname "$0")/.." || exit 2
command -v luajit >/dev/null || { echo "luajit is missing: brew install luajit"; exit 2; }
fail=0
step() { printf "%-42s" "$1"; }

step "1. Syntax of all files"
bad=0
for f in *.lua; do
  luajit -e "assert(loadfile('$f'))" 2>/tmp/picky-syntax.txt || { echo; echo "   $f: $(cat /tmp/picky-syntax.txt)"; bad=1; }
done
[ $bad = 0 ] && echo "ok" || fail=1

step "2. No game global is written (taint)"
out=$(python3 tools/check_taint.py 2>&1); code=$?
echo "$out" | head -1
[ $code = 0 ] || { echo "$out" | tail -n +2 | sed 's/^/   /'; fail=1; }
# the taint rules themselves: each one must flag what it is for (a rule that flags nothing would pass every run)
out=$(python3 tools/check_taint.py --selftest 2>&1) || { echo "   rules: $out"; fail=1; }

step "3. All tests"
out=$(luajit tools/run_tests.lua 2>&1); code=$?
echo "$out" | head -1
[ $code = 0 ] || { echo "$out" | tail -n +2 | sed 's/^/   /'; fail=1; }

step "4. Old saved data loads (tools/testdata)"
out=$(python3 tools/check_testdata.py 2>&1); code=$?
echo "$out" | tail -1
[ $code = 0 ] || { echo "$out" | grep -v "loads ok" | sed 's/^/   /'; fail=1; }

step "5. Three runs in a row (identical)"
out=$(luajit tools/run_tests.lua --repeat 3 2>&1); code=$?
echo "$out" | head -1
[ $code = 0 ] || { echo "$out" | tail -n +2 | sed 's/^/   /'; fail=1; }

step "6. Random order (10 runs)"
bad=0
for seed in 1 2 3 4 5 6 7 8 9 10; do
  out=$(luajit tools/run_tests.lua --seed $seed 2>&1) || { echo; echo "   seed $seed:"; echo "$out" | sed 's/^/   /'; bad=1; }
done
# ... and once with each other game client (a test that looks for English words in a text fails there: the author plays German)
for loc in deDE esES frFR ruRU; do
  out=$(luajit tools/run_tests.lua --locale $loc 2>&1) || { echo; echo "   --locale $loc:"; echo "$out" | sed 's/^/   /'; bad=1; }
done
[ $bad = 0 ] && echo "ok (10 different orders, once with a German, Spanish, French and Russian client)" || fail=1

if [ "$1" != "--fast" ]; then
  step "7. Mutation test"
  out=$(python3 tools/mutate.py 2>&1); code=$?
  echo "$out" | tail -1
  [ $code = 0 ] || { echo "$out" | grep -E "SURVIVED|STALE" | sed 's/^/   /'; fail=1; }
fi

step "8. Changelogs agree (News.lua, CHANGELOG.md)"
out=$(python3 tools/check_changelog.py 2>&1); code=$?
echo "$out" | head -1
[ $code = 0 ] || { echo "$out" | tail -n +2 | sed 's/^/   /'; fail=1; }

echo
echo "Line coverage (information only, not a pass/fail check):"
luajit tools/run_tests.lua --coverage 2>&1 | sed -n '/^Line coverage/,$p' | tail -n +2

echo
[ $fail = 0 ] && echo "ALL GREEN" || echo "FAILURES (see above)"
exit $fail
