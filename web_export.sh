#!/usr/bin/env bash
# Baut die Browser-Version eines Spiels und testet sie auf Wunsch lokal.
#
#   ./web_export.sh                       Totenreich bauen (Ergebnis in build/web/)
#   ./web_export.sh testen                Totenreich bauen und lokal testen (http://localhost:8060)
#   ./web_export.sh racer                 ein anderes Spiel bauen (Ergebnis in build/spiele/racer/)
#   ./web_export.sh racer testen          ... und lokal testen
#   ./web_export.sh [spiel] hochladen     bauen und per rsync hochladen (Ziel in .deploy.env)
#
# Ein Spiel braucht dafür in seinem Ordner eine export_presets.cfg mit einem Preset "Web".
# Auf dem eigenen Server baut web/server-aktualisieren.sh automatisch, das hier ist für den Mac.

set -euo pipefail
cd "$(dirname "$0")"

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
SPIEL="totenreich"
if [ -n "${1:-}" ] && [ -f "${1:-}/project.godot" ]; then
    SPIEL="$1"
    shift
fi
if ! grep -q '^name="Web"' "$SPIEL/export_presets.cfg" 2>/dev/null; then
    echo "$SPIEL hat noch keinen Web-Export (export_presets.cfg mit Preset \"Web\" fehlt)." >&2
    exit 1
fi
AUSGABE="build/web"
if [ "$SPIEL" != "totenreich" ]; then AUSGABE="build/spiele/$SPIEL"; fi

echo "==> Baue Browser-Version von $SPIEL ..."
rm -rf "$AUSGABE"
mkdir -p "$AUSGABE"
# Versionsnummer für den Startbildschirm: Anzahl der Commits + Commit-Kürzel
echo "Version $(git rev-list --count HEAD) · $(git rev-parse --short HEAD)" > "$SPIEL/version.txt"
"$GODOT" --headless --path "$SPIEL" --export-release "Web" "$PWD/$AUSGABE/index.html"

echo "==> Komprimiere (für nginx gzip_static) ..."
for datei in "$AUSGABE"/*.wasm "$AUSGABE"/*.pck "$AUSGABE"/*.js "$AUSGABE"/*.html; do
    gzip -9 -k -f "$datei"
done
ls -lh "$AUSGABE"

case "${1:-}" in
    testen)
        echo "==> Öffne http://localhost:8060 (Beenden mit Strg+C)"
        (sleep 1 && open "http://localhost:8060") &
        python3 -m http.server 8060 --directory "$AUSGABE"
        ;;
    hochladen)
        if [ ! -f .deploy.env ]; then
            echo "Fehlt: .deploy.env mit ZIEL=\"benutzer@server:/pfad/\"" >&2
            exit 1
        fi
        # shellcheck disable=SC1091
        source .deploy.env
        echo "==> Lade hoch nach $ZIEL ..."
        rsync -avz --delete "$AUSGABE/" "$ZIEL"
        echo "==> Fertig!"
        ;;
esac
