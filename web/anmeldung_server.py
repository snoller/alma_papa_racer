#!/usr/bin/env python3
"""Anmeldung für die Spiele-Seite (statt des Passwort-Fensters vom Browser).

Ein kleiner Dienst ohne Zusatzpakete, nur auf 127.0.0.1 erreichbar. nginx fragt ihn bei jedem Aufruf:

  GET  /pruefen    -> 204, wenn der Browser ein gültiges Anmelde-Cookie hat, sonst 401
  POST /anmelden   -> {"passwort": "..."}; stimmt es, gibt es das Cookie (180 Tage gültig)

Das Passwort steht wie bisher (verschlüsselt) in ~/godot/totenreich.htpasswd.
Wer das Passwort ändert, meldet damit automatisch alle Geräte ab.
"""

import argparse
import hashlib
import hmac
import json
import os
import secrets
import subprocess
import time
from http.cookies import CookieError, SimpleCookie
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

COOKIE = "spiele"
GUELTIG = 180 * 24 * 3600
VERSUCHE = 10          # so viele falsche Passwörter ...
ZEITRAUM = 600         # ... in 10 Minuten pro Adresse
ORDNER = os.path.expanduser("~/godot")

einstellung = {}
fehlversuche: dict[str, list[float]] = {}


def passwort_zeilen() -> list[str]:
    with open(einstellung["htpasswd"], encoding="utf-8") as f:
        return [z.strip().split(":", 1)[1] for z in f if ":" in z]


def geheimnis() -> bytes:
    """Zufallsschlüssel für die Cookies, wird beim ersten Start angelegt."""
    pfad = einstellung["schluessel"]
    if not os.path.exists(pfad):
        with os.fdopen(os.open(pfad, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as f:
            f.write(secrets.token_hex(32))
    with open(pfad, encoding="utf-8") as f:
        return f.read().strip().encode()


def unterschrift(ablauf: str) -> str:
    # Die Passwort-Datei geht mit ein: neues Passwort = alte Cookies ungültig
    return hmac.new(einstellung["geheimnis"], (ablauf + "|" + "|".join(passwort_zeilen())).encode(), hashlib.sha256).hexdigest()


def cookie_gueltig(kopf: str) -> bool:
    try:
        wert = SimpleCookie(kopf or "")[COOKIE].value
        ablauf, zeichen = wert.split(".", 1)
        return int(ablauf) > time.time() and hmac.compare_digest(zeichen, unterschrift(ablauf))
    except (KeyError, ValueError, CookieError, TypeError):
        return False


def passwort_stimmt(passwort: str) -> bool:
    for hash_ in passwort_zeilen():
        teile = hash_.split("$")
        if len(teile) != 4 or teile[1] != "apr1":
            continue   # htpasswd legt normalerweise apr1 an
        p = subprocess.run(["openssl", "passwd", "-apr1", "-salt", teile[2], "-stdin"],
                           input=passwort + "\n", capture_output=True, text=True, timeout=5)
        if p.returncode == 0 and hmac.compare_digest(p.stdout.strip(), hash_):
            return True
    return False


class Anfrage(BaseHTTPRequestHandler):
    def _antworte(self, code: int, cookie: str = "") -> None:
        self.send_response(code)
        if cookie:
            self.send_header("Set-Cookie", cookie)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self) -> None:
        if self.path != "/pruefen":
            return self._antworte(404)
        self._antworte(204 if cookie_gueltig(self.headers.get("Cookie", "")) else 401)

    def do_POST(self) -> None:
        if self.path != "/anmelden":
            return self._antworte(404)
        adresse = self.headers.get("X-Real-IP") or self.client_address[0]
        jetzt = time.time()
        falsch = [t for t in fehlversuche.get(adresse, []) if jetzt - t < ZEITRAUM]
        if len(falsch) >= VERSUCHE:
            return self._antworte(429)
        try:
            laenge = int(self.headers.get("Content-Length", "0"))
            if not 0 < laenge <= 1000:
                raise ValueError
            passwort = json.loads(self.rfile.read(laenge))["passwort"]
            if not isinstance(passwort, str) or "\n" in passwort or not passwort:
                raise ValueError
        except (ValueError, KeyError, TypeError):
            return self._antworte(400)
        # Handys hängen beim Tippen gern ein Leerzeichen an
        if not (passwort_stimmt(passwort) or passwort_stimmt(passwort.strip() or " ")):
            fehlversuche[adresse] = falsch + [jetzt]
            print("Falsches Passwort", flush=True)
            return self._antworte(403)
        fehlversuche.pop(adresse, None)
        ablauf = str(int(jetzt) + GUELTIG)
        sicher = "" if einstellung["ohne_https"] else " Secure;"
        print("Anmeldung ok", flush=True)
        self._antworte(204, f"{COOKIE}={ablauf}.{unterschrift(ablauf)}; Path=/; Max-Age={GUELTIG}; HttpOnly;{sicher} SameSite=Lax")

    def log_message(self, *args) -> None:
        pass


def main() -> None:
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("--port", type=int, default=9083)
    a.add_argument("--htpasswd", default=f"{ORDNER}/totenreich.htpasswd")
    a.add_argument("--schluessel", default=f"{ORDNER}/spiele-anmeldung.schluessel")
    a.add_argument("--ohne-https", action="store_true", help="nur zum Testen")
    einstellung.update(vars(a.parse_args()))
    einstellung["geheimnis"] = geheimnis()
    passwort_zeilen()   # gleich merken, wenn die Datei fehlt
    print(f"Anmeldung läuft auf 127.0.0.1:{einstellung['port']}", flush=True)
    ThreadingHTTPServer(("127.0.0.1", einstellung["port"]), Anfrage).serve_forever()


if __name__ == "__main__":
    main()
