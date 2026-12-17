#!/usr/bin/env bash
# Einmalig auf dem Server ausführen, um die gemeinsame Bestenliste einzurichten:
#   sudo bash web/setup-bestenliste.sh
#
#  1. Der Bestenlisten-Dienst wird ein systemd-Dienst des Benutzers snoller.
#  2. nginx bekommt die Weiterleitung https://totenreich.no-net.de/bestenliste -> 127.0.0.1:9081
#     (hinter dem Passwortschutz).
#  3. Test: ohne Passwort muss 401 kommen, direkt am Dienst eine Liste.
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Bitte mit sudo ausführen." >&2; exit 1; }
WEB_DIR=$(cd "$(dirname "$0")" && pwd)
NUTZER=snoller
NUTZER_ID=$(id -u "$NUTZER")
DOMAIN=totenreich.no-net.de
SITE_CONF=/etc/nginx/conf.d/totenreich.conf
DIENST=totenreich-bestenliste

als_nutzer() { sudo -u "$NUTZER" XDG_RUNTIME_DIR="/run/user/$NUTZER_ID" "$@"; }

echo "==> Bestenliste als Dienst von $NUTZER"
loginctl enable-linger "$NUTZER"
als_nutzer mkdir -p "/home/$NUTZER/.config/systemd/user"
install -m 644 -o "$NUTZER" -g "$NUTZER" "$WEB_DIR/$DIENST.service" "/home/$NUTZER/.config/systemd/user/$DIENST.service"
als_nutzer systemctl --user daemon-reload
als_nutzer systemctl --user enable "$DIENST"
als_nutzer systemctl --user restart "$DIENST"
sleep 2
als_nutzer systemctl --user is-active --quiet "$DIENST" || {
    echo "FEHLER: Bestenliste läuft nicht. Log:" >&2
    als_nutzer journalctl --user -u "$DIENST" -n 30 --no-pager >&2
    exit 1
}
echo "Dienst direkt: $(curl -s --max-time 3 http://127.0.0.1:9081/bestenliste | head -c 80)"

echo "==> nginx mit /bestenliste"
cp "$SITE_CONF" "$SITE_CONF.bak-bestenliste"
cp "$WEB_DIR/nginx-totenreich-site.conf" "$SITE_CONF"
if ! nginx -t; then
    echo "FEHLER in der nginx-Konfiguration, alte Version wird zurückgeholt." >&2
    cp "$SITE_CONF.bak-bestenliste" "$SITE_CONF"
    exit 1
fi
systemctl reload nginx

echo "==> Test: ohne Passwort muss 401 kommen"
for versuch in {1..10}; do
    antwort=$(curl -s -o /dev/null -w "%{http_code}" --max-time 3 "https://$DOMAIN/bestenliste" || true)
    [ "$antwort" = 401 ] && { echo "https://$DOMAIN/bestenliste -> 401 (Passwortschutz greift)"; break; }
    [ "$versuch" -eq 10 ] && { echo "FEHLER: https://$DOMAIN/bestenliste antwortet mit $antwort statt 401" >&2; exit 1; }
    sleep 1
done
echo "==> fertig"
