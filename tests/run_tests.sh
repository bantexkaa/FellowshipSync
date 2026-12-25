#!/bin/sh
# FellowshipSync tests. Usage: ./run_tests.sh [quick|full|all]   (default: all)
# Needs texlua (comes with TeX Live / MiKTeX) or any Lua 5.3+ named texlua.
cd "$(dirname "$0")"
what="${1:-all}"
fail=0

if [ "$what" = "quick" ] || [ "$what" = "all" ]; then
  echo "== quick tests (light mock, all 5 games)"
  cd quick
  for g in forever retail era tbc mists; do
    for t in smoke logout logout2 people quietchat whatsnew fixes livemap altmap legacy tooltip review forever_realm questie forget meter; do
      out=$(GAME=$g texlua $t.lua 2>&1 | tail -1)
      case "$out" in
        *FAIL*|*failed=[1-9]*|*errors=[1-9]*|*Error*|*attempt\ to*|*traceback*) echo "  $g $t: $out"; fail=1 ;;
      esac
    done
  done
  out=$(texlua lint.lua 2>&1 | tail -1); case "$out" in *OK*) ;; *) echo "  lint: $out"; fail=1 ;; esac
  out=$(GAME=forever texlua fuzz.lua 2>&1 | tail -1); case "$out" in *"reached the real code"*) ;; *) echo "  fuzz: $out"; fail=1 ;; esac
  cd ..
  [ $fail -eq 0 ] && echo "  all quick tests passed"
fi

if [ "$what" = "full" ] || [ "$what" = "all" ]; then
  echo "== full tests (fake game with real Ace3, Forever)"
  for t in t_smoke.lua t_layout.lua t_features.lua t_audit.lua; do
    echo "-- $t"
    texlua "$t" > /tmp/fs_test_out.txt 2>&1 || fail=1
    grep -v "^  ok " /tmp/fs_test_out.txt | grep -v "^\s*\(stack traceback\|\[C\]\|.*in function\|.*in upvalue\|.*in field\|.*in main chunk\|.*in method\)" || true
  done
fi

if [ $fail -eq 0 ]; then echo "ALL TESTS PASSED"; else echo "SOME TESTS FAILED"; fi
exit $fail
