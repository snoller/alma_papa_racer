#!/usr/bin/env bash
# Einmalig nach der DNS-Schaltung ausführen:
#   sudo bash web/setup-server.sh
# Richtet nginx, Passwortschutz und HTTPS für totenreich.no-net.de ein.
# Vorher muss das Spiel gebaut sein (./web_export.sh) und das Passwort in
# ~snoller/godot/totenreich.htpasswd liegen.
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Bitte mit sudo ausführen." >&2; exit 1; }
WEB_DIR=$(cd "$(dirname "$0")" && pwd)
DOMAIN=totenreich.no-net.de
SERVER_IP=87.106.217.40
SITE_CONF=/etc/nginx/conf.d/totenreich.conf

ipv4=$(dig +short A "$DOMAIN" @1.1.1.1 | grep -E '^[0-9.]+$' | tail -1)
ipv6=$(dig +short AAAA "$DOMAIN" @1.1.1.1 | grep : || true)
if [ "$ipv4" != "$SERVER_IP" ] || [ -n "$ipv6" ]; then
    echo "DNS noch nicht bereit: A muss $SERVER_IP sein (ist: ${ipv4:-leer}), kein AAAA-Eintrag (ist: ${ipv6:-leer})." >&2
    exit 1
fi

[ -f "$WEB_DIR/../build/web/index.html" ] || { echo "Spiel noch nicht gebaut (build/web fehlt)." >&2; exit 1; }

echo "==> Passwort"
install -m 640 -o root -g www-data /home/snoller/godot/totenreich.htpasswd /etc/nginx/totenreich.htpasswd

echo "==> nginx (HTTP) und Zertifikat"
cp "$WEB_DIR/nginx-totenreich-site-acme.conf" "$SITE_CONF"
# nginx.conf bindet conf.d nicht per Wildcard ein, sondern jede Site einzeln.
if ! grep -q "include $SITE_CONF;" /etc/nginx/nginx.conf; then
    cp /etc/nginx/nginx.conf /etc/nginx/nginx.conf.bak-totenreich
    sed -i "\|include /etc/nginx/conf.d/kulturhilfe.conf;|a\       include $SITE_CONF;" /etc/nginx/nginx.conf
fi
grep -q "include $SITE_CONF;" /etc/nginx/nginx.conf || { echo "include konnte nicht eingetragen werden." >&2; exit 1; }
nginx -t && systemctl reload nginx
certbot certonly --webroot -w /var/www/html --non-interactive \
    --cert-name "$DOMAIN" -d "$DOMAIN" \
    --deploy-hook "systemctl reload nginx"

echo "==> nginx (HTTPS)"
cp "$WEB_DIR/nginx-totenreich-site.conf" "$SITE_CONF"
nginx -t && systemctl reload nginx

# Nach dem Reload können kurz noch alte Worker antworten. 401 = Passwortschutz greift.
for attempt in {1..10}; do
    code=$(curl -s -o /dev/null -w "%{http_code}" "https://$DOMAIN/" || true)
    [ "$code" = 401 ] && { echo "https://$DOMAIN/ -> HTTP 401 (Passwort aktiv)"; break; }
    [ "$attempt" -eq 10 ] && { echo "FEHLER: https://$DOMAIN/ antwortet mit $code statt 401" >&2; exit 1; }
    sleep 1
done
echo "==> fertig"
