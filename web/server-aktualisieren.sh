#!/usr/bin/env bash
# Läuft auf dem Server alle 3 Minuten per Cronjob:
#   */3 * * * * /home/snoller/projects/alma_papa_racer/web/server-aktualisieren.sh
# Gibt es auf GitHub (main) etwas Neues, wird gepullt. Danach wird jedes Spiel mit Web-Export
# (Ordner mit export_presets.cfg, die ein Preset "Web" hat) neu gebaut, aber NUR, wenn sich
# in seinem Ordner etwas geändert hat (oder die Browser-Version noch fehlt):
#   totenreich/      -> build/web/              (https://totenreich.no-net.de/spiele/totenreich/)
#   <anderes spiel>/ -> build/spiele/<spiel>/   (https://totenreich.no-net.de/spiele/<spiel>/)
# Schlägt ein Build fehl, bleibt die alte Version online. Log: ~/godot/totenreich-deploy.log
# Hat ein geändertes Spiel einen Spielserver (Online-Spielen), wird auch der neu gestartet,
# damit Browser-Version und Server zusammenpassen. Laufende Online-Spiele werden dabei beendet.
#
# Alles steht in einem { }-Block: bash liest ihn komplett ein, bevor er läuft.
# So stört es nicht, wenn "git pull" dieses Skript selbst verändert.
{
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
GODOT="${GODOT:-$HOME/godot/Godot_v4.3-stable_linux.x86_64}"
LOG="$HOME/godot/totenreich-deploy.log"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

# Nie zwei Läufe gleichzeitig.
exec 9>"$HOME/godot/totenreich-deploy.lock"
flock -n 9 || exit 0

cd "$REPO"

# Welche Spiele haben eine Browser-Version?
web_spiele() {
    for preset in */export_presets.cfg; do
        if grep -q '^name="Web"' "$preset"; then dirname "$preset"; fi
    done
}

# Wohin kommt die Browser-Version eines Spiels?
ziel_von() {
    if [ "$1" = "totenreich" ]; then echo "$REPO/build/web"; else echo "$REPO/build/spiele/$1"; fi
}

git fetch -q origin main
NEU_AUF_GITHUB=0
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || NEU_AUF_GITHUB=1
FEHLT=0
for spiel in $(web_spiele); do
    [ -f "$(ziel_von "$spiel")/index.html" ] || FEHLT=1
done
[ "$NEU_AUF_GITHUB" = 1 ] || [ "$FEHLT" = 1 ] || exit 0

VORHER=$(git rev-parse HEAD)
# Godot 4.3 schreibt beim Bauen .import-Dateien um. Zurücksetzen, sonst könnte der Merge scheitern.
git checkout -q -- '*.import' || true
if [ "$NEU_AUF_GITHUB" = 1 ] && ! git merge -q --ff-only origin/main; then
    log "FEHLER: git merge --ff-only nicht möglich (lokale Änderungen auf dem Server?)"
    exit 1
fi
VERSION=$(git log -1 --format='%h %s')

# Baut ein Spiel nach build/... (erst in einen neuen Ordner, dann umschalten)
bauen() {
    local spiel="$1" ziel neu alt
    ziel=$(ziel_von "$spiel")
    neu="$ziel.neu"
    alt="$ziel.alt"
    log "Baue $spiel: $VERSION"
    rm -rf "$neu"
    mkdir -p "$neu"
    # Versionsnummer für den Startbildschirm: Anzahl der Commits + Commit-Kürzel (nicht im Git)
    echo "Version $(git rev-list --count HEAD) · $(git rev-parse --short HEAD)" > "$spiel/version.txt"
    if ! "$GODOT" --headless --path "$spiel" --export-release "Web" "$neu/index.html" > "$HOME/godot/$spiel-build.log" 2>&1 \
        || [ ! -s "$neu/index.pck" ] || [ ! -s "$neu/index.wasm" ]; then
        log "FEHLER: Build von $spiel fehlgeschlagen, alte Version bleibt online (Details: ~/godot/$spiel-build.log)"
        rm -rf "$neu"
        return 1
    fi
    for datei in "$neu"/*.wasm "$neu"/*.pck "$neu"/*.js "$neu"/*.html; do
        gzip -9 -k -f "$datei"
    done
    # Umschalten: nur ganz kurz gibt es keinen Ordner.
    rm -rf "$alt"
    if [ -d "$ziel" ]; then mv "$ziel" "$alt"; fi
    mv "$neu" "$ziel"
    rm -rf "$alt"
    log "Online: $spiel: $VERSION"
}

GEAENDERT=""
for spiel in $(web_spiele); do
    if git diff --name-only "$VORHER" HEAD -- "$spiel" | grep -q . || [ ! -f "$(ziel_von "$spiel")/index.html" ]; then
        if bauen "$spiel"; then GEAENDERT="$GEAENDERT $spiel"; fi
    fi
done

export XDG_RUNTIME_DIR="/run/user/$(id -u)"   # nötig für systemctl --user aus dem Cronjob
if git diff --name-only "$VORHER" HEAD -- web/bestenliste_server.py web/tier.py web/pinnwand.py web/ateliers.py | grep -q . \
    && systemctl --user cat totenreich-bestenliste > /dev/null 2>&1; then
    systemctl --user restart totenreich-bestenliste && log "Bestenliste neu gestartet"
fi
if git diff --name-only "$VORHER" HEAD -- web/anmeldung_server.py | grep -q . \
    && systemctl --user cat spiele-anmeldung > /dev/null 2>&1; then
    systemctl --user restart spiele-anmeldung && log "Anmeldung neu gestartet"
fi
# Neue Spielserver (web/<spiel>-spielserver.service) richten sich selbst ein. Das geht ohne root,
# weil es Dienste des eigenen Benutzers sind. Nur ein neuer nginx-Pfad braucht einmal sudo.
for datei in web/*-spielserver.service; do
    dienst=$(basename "$datei" .service)
    ziel="$HOME/.config/systemd/user/$dienst.service"
    if [ -d "${dienst%-spielserver}" ] && ! cmp -s "$datei" "$ziel"; then
        mkdir -p "$(dirname "$ziel")"
        cp "$datei" "$ziel"
        if systemctl --user daemon-reload && systemctl --user enable --now "$dienst" 2>> "$LOG"; then
            log "Dienst $dienst eingerichtet"
        else
            log "FEHLER: Dienst $dienst lässt sich nicht einrichten"
        fi
    fi
done
# Hat ein neu gebautes Spiel einen eigenen Spielserver (<spiel>-spielserver), dann neu starten.
for spiel in $GEAENDERT; do
    if systemctl --user cat "$spiel-spielserver" > /dev/null 2>&1; then
        if systemctl --user restart "$spiel-spielserver"; then
            log "Spielserver von $spiel neu gestartet"
        else
            log "FEHLER: Spielserver-Neustart von $spiel fehlgeschlagen"
        fi
    fi
done
exit 0
}
