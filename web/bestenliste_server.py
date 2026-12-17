#!/usr/bin/env python3
"""Gemeinsame Bestenliste ("Halle der Ewigen") für die Reise ins Totenreich.

Ein kleiner Webdienst ohne Zusatzpakete. Läuft nur auf 127.0.0.1, nginx leitet
https://totenreich.no-net.de/bestenliste hierher weiter (mit Passwortschutz).

  GET  /bestenliste   -> die besten 20 als JSON-Liste
  POST /bestenliste   -> neuen Eintrag speichern: {"name", "punkte", "zeit", "art"}
                         Antwort: {"platz": n, "liste": [...]}

Gespeichert wird in ~/godot/bestenliste.json (die besten 200).
Zum lokalen Ausprobieren:  python3 web/bestenliste_server.py --port 9081 --datei /tmp/liste.json
"""

import argparse
import json
import os
import threading
import time
from datetime import date
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MAX_PUNKTE = 5000          # mehr geht im Spiel nicht (Binsengefilde + alle Taten + voller Zeitbonus)
MAX_EINTRAEGE = 200
ANZEIGE = 20
ARTEN = {"alleine", "zu zweit", "online"}
PRO_ADRESSE = 5            # höchstens so viele Einträge ...
ZEITRAUM = 600             # ... pro 10 Minuten und Adresse

sperre = threading.Lock()
letzte_eintraege: dict[str, list[float]] = {}
datei = os.path.expanduser("~/godot/bestenliste.json")


def laden() -> list:
    try:
        with open(datei, encoding="utf-8") as f:
            daten = json.load(f)
        return daten if isinstance(daten, list) else []
    except (OSError, ValueError):
        return []


def speichern(liste: list) -> None:
    vorlaeufig = datei + ".neu"
    with open(vorlaeufig, "w", encoding="utf-8") as f:
        json.dump(liste, f, ensure_ascii=False, indent=1)
    os.replace(vorlaeufig, datei)   # erst ganz schreiben, dann austauschen: nie eine halbe Datei


def sauberer_name(wert) -> str:
    if not isinstance(wert, str):
        return ""
    name = "".join(z for z in wert.strip() if z.isprintable())
    return name[:14]


class Anfrage(BaseHTTPRequestHandler):
    def _antworte(self, code: int, daten) -> None:
        inhalt = json.dumps(daten, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(inhalt)))
        self.end_headers()
        self.wfile.write(inhalt)

    def _richtiger_pfad(self) -> bool:
        return self.path.split("?")[0].rstrip("/") == "/bestenliste"

    def do_GET(self) -> None:
        if not self._richtiger_pfad():
            return self._antworte(404, {"fehler": "unbekannt"})
        with sperre:
            self._antworte(200, laden()[:ANZEIGE])

    def do_POST(self) -> None:
        if not self._richtiger_pfad():
            return self._antworte(404, {"fehler": "unbekannt"})
        laenge = int(self.headers.get("Content-Length", "0") or 0)
        if laenge <= 0 or laenge > 2000:
            return self._antworte(400, {"fehler": "zu groß"})
        try:
            eingang = json.loads(self.rfile.read(laenge).decode("utf-8"))
            name = sauberer_name(eingang.get("name"))
            punkte = int(eingang.get("punkte"))
            zeit = float(eingang.get("zeit", -1))
            art = str(eingang.get("art", ""))
        except (ValueError, TypeError, AttributeError):
            return self._antworte(400, {"fehler": "kaputt"})
        if not name or not 0 <= punkte <= MAX_PUNKTE or not -1 <= zeit <= 36000 or art not in ARTEN:
            return self._antworte(400, {"fehler": "ungültig"})

        adresse = self.headers.get("X-Real-IP") or self.client_address[0]
        jetzt = time.time()
        with sperre:
            frueher = [t for t in letzte_eintraege.get(adresse, []) if jetzt - t < ZEITRAUM]
            if len(frueher) >= PRO_ADRESSE:
                return self._antworte(429, {"fehler": "zu viele"})
            letzte_eintraege[adresse] = frueher + [jetzt]

            eintrag = {"name": name, "punkte": punkte, "zeit": round(zeit, 1), "art": art,
                       "datum": date.today().strftime("%d.%m.%Y")}
            liste = laden()
            liste.append(eintrag)
            liste.sort(key=lambda e: e["punkte"], reverse=True)
            liste = liste[:MAX_EINTRAEGE]
            speichern(liste)
            platz = liste.index(eintrag) + 1 if eintrag in liste else 0
            self._antworte(200, {"platz": platz, "liste": liste[:ANZEIGE]})

    def log_request(self, code="-", size="-") -> None:
        # Kurzes Protokoll ohne IP-Adressen, z.B. "GET /bestenliste 200" (steht im journalctl)
        print(f"{self.command} {self.path.split('?')[0]} {code}", flush=True)

    def log_message(self, *args) -> None:
        pass   # sonst nichts protokollieren


def main() -> None:
    global datei
    teile = argparse.ArgumentParser(description=__doc__)
    teile.add_argument("--port", type=int, default=9081)
    teile.add_argument("--datei", default=datei)
    argumente = teile.parse_args()
    datei = os.path.expanduser(argumente.datei)
    os.makedirs(os.path.dirname(datei), exist_ok=True)
    server = ThreadingHTTPServer(("127.0.0.1", argumente.port), Anfrage)
    print(f"Bestenliste läuft auf 127.0.0.1:{argumente.port}, Datei: {datei}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
