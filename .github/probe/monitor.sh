#!/bin/bash
# usage: monitor.sh cpu|stacks <outdir> <sim-udid>
#  cpu:    every 10 s the app's CPU time and share, load, busiest processes (cheap, never blocks)
#  stacks: every 45 s a 3 s stack sample (killed after 100 s, so it cannot hold the app for long) and a screenshot
MODE="$1"; OUT="$2"; SIM="$3"; mkdir -p "$OUT/samples" "$OUT/screens"
while true; do
  ts=$(date -u +%H%M%S)
  PID=$(pgrep -f '/EarnTheView\.app/EarnTheView( |$)' | head -1)
  if [ "$MODE" = cpu ]; then
    {
      echo "== $ts pid=${PID:-none} load=$(sysctl -n vm.loadavg)"
      [ -n "$PID" ] && ps -o pid=,%cpu=,time=,rss=,state= -p "$PID" | sed 's/^/APP /'
      ps -Ao pid,%cpu,time,comm -r | head -7 | sed -E 's#/.*/##'
    } >> "$OUT/cpu.log"
    sleep 10
  else
    if [ -n "$PID" ]; then
      echo "$ts sample start pid=$PID" >> "$OUT/stacks.log"
      sudo perl -e 'alarm 100; exec @ARGV' sample "$PID" 3 -mayDie -file "$OUT/samples/s-$ts.txt" > /dev/null 2>&1
      echo "$(date -u +%H%M%S) sample end rc=$?" >> "$OUT/stacks.log"
    fi
    perl -e 'alarm 30; exec @ARGV' xcrun simctl io "$SIM" screenshot --type=jpeg "$OUT/screens/$ts.jpg" > /dev/null 2>&1
    sleep 45
  fi
done
