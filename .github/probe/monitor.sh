#!/bin/bash
# Every ~20 s: the app's CPU use, the busiest processes on the host, a 3 s stack sample and a screenshot.
# usage: monitor.sh <outdir> <sim-udid>
OUT="$1"; SIM="$2"; mkdir -p "$OUT/samples" "$OUT/screens"
while true; do
  ts=$(date -u +%H%M%S)
  PID=$(pgrep -f '/EarnTheView\.app/EarnTheView( |$)' | head -1)
  {
    echo "== $ts pid=${PID:-none} load=$(sysctl -n vm.loadavg)"
    [ -n "$PID" ] && ps -o pid=,%cpu=,time=,rss=,state= -p "$PID" | sed 's/^/APP /'
    ps -Ao pid,%cpu,time,comm -r | head -9 | sed -E 's#/.*/##'
  } >> "$OUT/cpu.log"
  if [ -n "$PID" ]; then
    sudo sample "$PID" 3 -file "$OUT/samples/s-$ts.txt" > /dev/null 2>&1
    ps -o pid=,%cpu=,time= -p "$PID" | sed 's/^/APP-AFTER /' >> "$OUT/cpu.log"
  fi
  xcrun simctl io "$SIM" screenshot --type=jpeg "$OUT/screens/$ts.jpg" > /dev/null 2>&1
  sleep 15
done
