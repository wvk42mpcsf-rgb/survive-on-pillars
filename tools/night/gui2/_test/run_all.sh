#!/bin/bash
# run_all.sh <Panel> <src> : all 8 devices, one lune at a time
cd /home/user/tab/files/game/night/gui2/_test
P=/home/user/tab/files/game/surviveonpillars-TEST-v239backup.rbxl
for d in ${DEVS:-se iphone15 android ipad ipadpro pc ultrawide console}; do
  for i in $(seq 1 60); do pgrep -x lune >/dev/null || break; sleep 3; done
  timeout 170 /home/user/tab/work/rbx/lune run ${TEST:-test_gui2.luau} $P $d $1 $2 out/$1 > out/$1_$d.log 2>&1
  echo "$d rc=$? pass=$(grep -c '^PASS' out/$1_$d.log) $(grep -E 'ALL PASS|FAILURES' out/$1_$d.log)"
  grep -E '^FAIL|^ERR' out/$1_$d.log | head -5
done
