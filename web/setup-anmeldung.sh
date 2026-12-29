#!/usr/bin/env bash
# Einmalig auf dem Server ausführen:
#   sudo bash web/setup-anmeldung.sh
#
#  1. Der Anmeldedienst wird ein systemd-Dienst des Benutzers snoller (nur 127.0.0.1:9083).
#  2. nginx: eigene Anmeldeseite statt Browser-Fenster, Spiele-Übersicht als Startseite,
#     das Totenreich zieht um nach /spiele/totenreich/.
#  3. Tests. Klappt etwas nicht, kommt automatisch die alte nginx-Konfiguration zurück.
#
# Das Passwort bleibt dasselbe (~/godot/totenreich.htpasswd).
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Bitte mit sudo ausführen." >&2; exit 1; }
WEB_DIR=$(cd "$(dirname "$0")" && pwd)
NUTZER=snoller
NUTZER_ID=$(id -u "$NUTZER")
DOMAIN=totenreich.no-net.de
SITE_CONF=/etc/nginx/conf.d/totenreich.conf
DIENST=spiele-anmeldung

als_nutzer() { sudo -u "$NUTZER" XDG_RUNTIME_DIR="/run/user/$NUTZER_ID" "$@"; }

echo "==> Anmeldung als Dienst von $NUTZER"
loginctl enable-linger "$NUTZER"
als_nutzer mkdir -p "/home/$NUTZER/.config/systemd/user"
install -m 644 -o "$NUTZER" -g "$NUTZER" "$WEB_DIR/$DIENST.service" "/home/$NUTZER/.config/systemd/user/$DIENST.service"
als_nutzer systemctl --user daemon-reload
als_nutzer systemctl --user enable "$DIENST"
als_nutzer systemctl --user restart "$DIENST"
sleep 2
code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 3 http://127.0.0.1:9083/pruefen || true)
[ "$code" = 401 ] || {
    echo "FEHLER: Der Anmeldedienst antwortet mit $code statt 401. nginx bleibt unverändert. Log:" >&2
    als_nutzer journalctl --user -u "$DIENST" -n 20 --no-pager >&2
    exit 1
}
echo "Anmeldedienst läuft."

echo "==> nginx"
SICHERUNG="$SITE_CONF.bak-anmeldung"
cp "$SITE_CONF" "$SICHERUNG"
zurueck() {
    echo "FEHLER: $1. Die alte nginx-Konfiguration wird zurückgeholt." >&2
    cp "$SICHERUNG" "$SITE_CONF"
    nginx -t -q && systemctl reload nginx
    exit 1
}
cp "$WEB_DIR/nginx-totenreich-site.conf" "$SITE_CONF"
nginx -t || zurueck "nginx-Konfiguration fehlerhaft"
systemctl reload nginx
sleep 2

echo "==> Tests"
pruefe() {   # Adresse, erwarteter Code
    local code
    code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "https://$DOMAIN$1" || true)
    echo "$1 -> $code"
    [ "$code" = "$2" ] || zurueck "$1 antwortet mit $code statt $2"
}
for pfad in / /spiele/totenreich/ /spiele/glibber/ /spiele/glibber/index.pck /spiele/racer/ /bestenliste; do pruefe "$pfad" 401; done
curl -s --max-time 5 "https://$DOMAIN/" | grep -q 'id="passwort"' || zurueck "Die Anmeldeseite erscheint nicht"
if curl -s -D - -o /dev/null --max-time 5 "https://$DOMAIN/" | grep -qi '^www-authenticate'; then zurueck "Das Browser-Fenster käme immer noch"; fi
for pfad in /netz /netz/glibber /netz/maeuse /netz/tisch /netz/port9086; do
    code=$(curl -s -o /dev/null -w "%{http_code}" --http1.1 --max-time 3 -H "Connection: Upgrade" -H "Upgrade: websocket" \
        -H "Sec-WebSocket-Version: 13" -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" "https://$DOMAIN$pfad" || true)
    echo "$pfad -> $code"
    [ "$code" = 101 ] || zurueck "$pfad antwortet mit $code statt 101"
done
echo "==> fertig: https://$DOMAIN/"
