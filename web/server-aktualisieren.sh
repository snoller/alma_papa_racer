#!/usr/bin/env bash
# Läuft auf dem Server alle 3 Minuten per Cronjob:
#   */3 * * * * /home/snoller/projects/alma_papa_racer/web/server-aktualisieren.sh
# Gibt es auf GitHub (main) etwas Neues, wird gepullt und die Browser-Version neu gebaut.
# Schlägt der Build fehl, bleibt die alte Version online. Log: ~/godot/totenreich-deploy.log
# Hat sich das Spiel geändert, wird danach auch der Spielserver (Online-Spielen) neu gestartet,
# damit Browser-Version und Server zusammenpassen. Laufende Online-Spiele werden dabei beendet.
#
# Alles steht in einem { }-Block: bash liest ihn komplett ein, bevor er läuft.
# So stört es nicht, wenn "git pull" dieses Skript selbst verändert.
{
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
GODOT="${GODOT:-$HOME/godot/Godot_v4.3-stable_linux.x86_64}"
LOG="$HOME/godot/totenreich-deploy.log"
ZIEL="$REPO/build/web"
NEU="$REPO/build/web.neu"
ALT="$REPO/build/web.alt"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

# Nie zwei Läufe gleichzeitig.
exec 9>"$HOME/godot/totenreich-deploy.lock"
flock -n 9 || exit 0

cd "$REPO"
git fetch -q origin main
if [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] && [ -f "$ZIEL/index.html" ]; then
    exit 0
fi

VORHER=$(git rev-parse HEAD)
if ! git merge -q --ff-only origin/main; then
    log "FEHLER: git merge --ff-only nicht möglich (lokale Änderungen auf dem Server?)"
    exit 1
fi
VERSION=$(git log -1 --format='%h %s')
log "Baue $VERSION"

rm -rf "$NEU"
mkdir -p "$NEU"
# Versionsnummer für den Startbildschirm: Anzahl der Commits + Commit-Kürzel (nicht im Git)
echo "Version $(git rev-list --count HEAD) · $(git rev-parse --short HEAD)" > totenreich/version.txt
if ! "$GODOT" --headless --path totenreich --export-release "Web" "$NEU/index.html" > "$HOME/godot/totenreich-build.log" 2>&1 \
    || [ ! -s "$NEU/index.pck" ] || [ ! -s "$NEU/index.wasm" ]; then
    log "FEHLER: Build fehlgeschlagen, alte Version bleibt online (Details: ~/godot/totenreich-build.log)"
    rm -rf "$NEU"
    exit 1
fi

for datei in "$NEU"/*.wasm "$NEU"/*.pck "$NEU"/*.js "$NEU"/*.html; do
    gzip -9 -k -f "$datei"
done

# Umschalten: nur ganz kurz gibt es keinen build/web-Ordner.
rm -rf "$ALT"
[ -d "$ZIEL" ] && mv "$ZIEL" "$ALT"
mv "$NEU" "$ZIEL"
rm -rf "$ALT"
log "Online: $VERSION"

export XDG_RUNTIME_DIR="/run/user/$(id -u)"   # nötig für systemctl --user aus dem Cronjob
if git diff --name-only "$VORHER" HEAD -- web/bestenliste_server.py | grep -q . \
    && systemctl --user cat totenreich-bestenliste > /dev/null 2>&1; then
    systemctl --user restart totenreich-bestenliste && log "Bestenliste neu gestartet"
fi
if git diff --name-only "$VORHER" HEAD -- totenreich | grep -q . \
    && systemctl --user cat totenreich-spielserver > /dev/null 2>&1; then
    if systemctl --user restart totenreich-spielserver; then
        log "Spielserver neu gestartet"
    else
        log "FEHLER: Spielserver-Neustart fehlgeschlagen"
    fi
fi
exit 0
}
