#!/bin/bash
# Throwaway: draws Mac screens offscreen, one process each.
A="$1/Build/Products/Debug/$(ls "$1/Build/Products/Debug" | grep '\.app$' | head -1)"
BIN="$A/Contents/MacOS/$(ls "$A/Contents/MacOS" | grep -v dylib | head -1)"
mkdir -p shots; echo "$BIN"
snap() { # name tab w h dark select date
  ETV_SNAP="$PWD/shots/$1.png" ETV_SNAP_W=$3 ETV_SNAP_H=$4 ETV_SNAP_DARK=$5 ${6:+env ETV_SNAP_SELECT=$6} "$BIN" -ETVDemo YES -ETVDate ${7:-2026-12-21} -ETVTab $2 > "shots/$1.log" 2>&1 &
  P=$!; for i in $(seq 60); do kill -0 $P 2>/dev/null || break; sleep 1; done; kill -9 $P 2>/dev/null; wait $P; echo "$1 exit $?"
}
snap checkin checkin 890 1600 0
snap checkin-hist checkin 890 1700 0 "" 2027-03-14
