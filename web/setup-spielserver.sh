#!/usr/bin/env bash
# Einmalig auf dem Server ausführen, um das Online-Spielen einzurichten:
#   sudo bash web/setup-spielserver.sh            (Totenreich)
#   sudo bash web/setup-spielserver.sh glibber    (Glibber-Galopp)
#
# Was passiert:
#  1. Der Spielserver wird ein systemd-Dienst des Benutzers snoller (startet auch nach einem Neustart).
#  2. nginx bekommt die Weiterleitung wss://totenreich.no-net.de/netz -> 127.0.0.1:9080.
#  3. Test: Der WebSocket-Handshake über nginx muss mit "101 Switching Protocols" antworten.
#
# Danach startet server-aktualisieren.sh den Spielserver automatisch neu, wenn sich das Spiel ändert.
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Bitte mit sudo ausführen." >&2; exit 1; }
WEB_DIR=$(cd "$(dirname "$0")" && pwd)
NUTZER=snoller
NUTZER_ID=$(id -u "$NUTZER")
DOMAIN=totenreich.no-net.de
SITE_CONF=/etc/nginx/conf.d/totenreich.conf
GODOT=/home/$NUTZER/godot/Godot_v4.3-stable_linux.x86_64
SPIEL="${1:-totenreich}"
DIENST="$SPIEL-spielserver"
PFAD=/netz
if [ "$SPIEL" != totenreich ]; then PFAD="/netz/$SPIEL"; fi
[ -f "$WEB_DIR/$DIENST.service" ] || { echo "Für $SPIEL gibt es keinen Spielserver ($DIENST.service fehlt)." >&2; exit 1; }

[ -x "$GODOT" ] || { echo "Godot fehlt: $GODOT" >&2; exit 1; }

als_nutzer() { sudo -u "$NUTZER" XDG_RUNTIME_DIR="/run/user/$NUTZER_ID" "$@"; }

echo "==> Spielserver als Dienst von $NUTZER"
loginctl enable-linger "$NUTZER"   # Benutzer-Dienste laufen auch ohne Login
for _ in {1..10}; do [ -d "/run/user/$NUTZER_ID" ] && break; sleep 1; done
als_nutzer mkdir -p "/home/$NUTZER/.config/systemd/user"
install -m 644 -o "$NUTZER" -g "$NUTZER" "$WEB_DIR/$DIENST.service" "/home/$NUTZER/.config/systemd/user/$DIENST.service"
als_nutzer systemctl --user daemon-reload
als_nutzer systemctl --user enable "$DIENST"
als_nutzer systemctl --user restart "$DIENST"
sleep 3
als_nutzer systemctl --user is-active --quiet "$DIENST" || {
    echo "FEHLER: Spielserver läuft nicht. Log:" >&2
    als_nutzer journalctl --user -u "$DIENST" -n 30 --no-pager >&2
    exit 1
}
echo "Spielserver läuft."

echo "==> nginx mit $PFAD-Weiterleitung"
cp "$SITE_CONF" "$SITE_CONF.bak-spielserver"
cp "$WEB_DIR/nginx-totenreich-site.conf" "$SITE_CONF"
if ! nginx -t; then
    echo "FEHLER in der nginx-Konfiguration, alte Version wird zurückgeholt." >&2
    cp "$SITE_CONF.bak-spielserver" "$SITE_CONF"
    exit 1
fi
systemctl reload nginx

echo "==> Test: WebSocket über nginx"
for versuch in {1..10}; do
    antwort=$(curl -s -o /dev/null -w "%{http_code}" --http1.1 --max-time 3 \
        -H "Connection: Upgrade" -H "Upgrade: websocket" \
        -H "Sec-WebSocket-Version: 13" -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" \
        "https://$DOMAIN$PFAD" || true)
    [ "$antwort" = 101 ] && { echo "wss://$DOMAIN$PFAD -> 101 (WebSocket funktioniert)"; break; }
    [ "$versuch" -eq 10 ] && { echo "FEHLER: wss://$DOMAIN$PFAD antwortet mit $antwort statt 101" >&2; exit 1; }
    sleep 1
done
echo "==> fertig"
