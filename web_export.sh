#!/usr/bin/env bash
# Baut die Browser-Version vom Totenreich und lädt sie auf Wunsch auf den Server.
#
#   ./web_export.sh           nur bauen (Ergebnis in build/web/)
#   ./web_export.sh testen    bauen und lokal im Browser testen (http://localhost:8060)
#   ./web_export.sh hochladen bauen und per rsync auf den Server schieben
#
# Für "hochladen" eine Datei .deploy.env neben diesem Skript anlegen
# (die kommt NICHT ins Git), z.B. mit diesem Inhalt:
#   ZIEL="benutzer@mein-server.de:/var/www/totenreich/"

set -euo pipefail
cd "$(dirname "$0")"

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
AUSGABE="build/web"

echo "==> Baue Browser-Version ..."
rm -rf build/web
mkdir -p "$AUSGABE"
# Versionsnummer für den Startbildschirm: Anzahl der Commits + Commit-Kürzel
echo "Version $(git rev-list --count HEAD) · $(git rev-parse --short HEAD)" > totenreich/version.txt
"$GODOT" --headless --path totenreich --export-release "Web" "../$AUSGABE/index.html"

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
