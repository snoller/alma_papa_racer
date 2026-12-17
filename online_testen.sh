#!/usr/bin/env bash
# Online-Spiel auf EINEM Mac ausprobieren:
# startet einen Server (ohne Fenster) und zwei Spiel-Fenster, die sich mit ihm verbinden.
# Wenn beide Fenster geschlossen sind, wird der Server wieder beendet.
#
#   ./online_testen.sh               -> Nefertari und Imhotep
#   ./online_testen.sh Nefertari Ramses

set -euo pipefail
cd "$(dirname "$0")/totenreich"

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
PORT="${PORT:-9080}"
NAME1="${1:-Nefertari}"
NAME2="${2:-Imhotep}"

"$GODOT" --headless -- --server --port "$PORT" &
SERVER=$!
trap 'kill $SERVER 2>/dev/null' EXIT
python3 -c "import time; time.sleep(1.5)"   # kurz warten, bis der Server bereit ist

"$GODOT" -- --verbinden "ws://localhost:$PORT" --name "$NAME1" --figur 1 --raum TEST-1 &
FENSTER1=$!
python3 -c "import time; time.sleep(0.5)"
"$GODOT" -- --verbinden "ws://localhost:$PORT" --name "$NAME2" --figur 2 --raum TEST-1 &
FENSTER2=$!

wait $FENSTER1 $FENSTER2
