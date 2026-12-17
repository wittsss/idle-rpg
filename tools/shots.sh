#!/bin/bash
# Render screenshots of each zone headlessly (software Vulkan under Xvfb).
# Usage: tools/shots.sh OUT_DIR [zones...]   e.g. tools/shots.sh /tmp/shots woodcutting combat:caldera event
set -e
OUT=${1:-shots}; shift || true
ZONES=${@:-woodcutting mining fishing combat}
mkdir -p "$OUT"
cd "$(dirname "$0")/.."
for z in $ZONES; do
  EXTRA=""
  NAME=${z//:/_}
  [ "$z" = "event" ] && { z=combat; EXTRA="--event"; NAME=event; }
  [[ "$z" == combat:* && "$z" != combat:crypt ]] && EXTRA="$EXTRA --unlock-all"
  timeout 300 xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver vulkan --resolution 1600x900 --path . \
    -- --fresh --demo --zone=$z $EXTRA --wait=${WAIT:-7} --shot="$(realpath "$OUT")/$NAME.png" 2>&1 \
    | grep -E "SCRIPT ERROR|ERROR: .*res://|at: .*res://" || true
done
