#!/usr/bin/env python3
"""Gemeinsame Bestenlisten: "Halle der Ewigen" (Totenreich) und "Haus des Tages" (Mäuse-Alarm).

Ein kleiner Webdienst ohne Zusatzpakete. Läuft nur auf 127.0.0.1, nginx leitet
https://totenreich.no-net.de/bestenliste hierher weiter (mit Passwortschutz).

  GET  /bestenliste   -> die besten 20 als JSON-Liste
  POST /bestenliste   -> neuen Eintrag speichern: {"name", "punkte", "zeit", "art"}
                         Antwort: {"platz": n, "liste": [...]}

  GET  /bestenliste/maeuse?tag=2026-12-29  -> alle Familien dieses Tages, beste zuerst: {"tag", "liste": [...]}
  POST /bestenliste/maeuse                 -> {"tag", "name", "leute", "schnell", "dauerhaft", "nett", "schoen", "kurve"}
                                              Pro Familie und Tag zählt der beste Versuch.
                                              Antwort: {"platz": n, "verbessert": ja/nein, "liste": [...]}

  GET  /bestenliste/spiel?spiel=glibber    -> {"spiel", "liste": [{"name", "punkte", "datum"}, ...]}
  POST /bestenliste/spiel                  -> {"spiel", "name", "punkte"}. Pro Name zählt das beste Ergebnis.
                                              Antwort: {"platz", "verbessert", "vorher", "gesamt", "liste", "woche": {dasselbe}}
  GET  /bestenliste/alles                  -> alles für die Startseite der Spielekiste
                                              Beim Racer sind die "punkte" Hundertstelsekunden, da ist weniger besser.

  GET/POST /bestenliste/tier               -> das Familien-Tier, siehe tier.py
  POST /bestenliste/atelier                -> Ateliers auf mehreren Geräten, siehe ateliers.py
  POST /bestenliste/pinnwand               -> die Pinnwand der Startseite, siehe pinnwand.py

Gespeichert wird in ~/godot/bestenliste.json (die besten 200), maeuse-tage.json (die letzten 30 Tage)
und spiele-bestenlisten.json, spiele-wochen.json, spiele-neuigkeiten.json daneben.
Zum lokalen Ausprobieren:  python3 web/bestenliste_server.py --port 9081 --datei /tmp/liste.json
"""

import argparse
import json
import os
import threading
import time
from datetime import date, datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

import ateliers            # Ateliers auf mehreren Geräten (ateliers.py, liegt daneben)
import pinnwand            # die Pinnwand auf der Startseite (pinnwand.py, liegt daneben)
import tier                # das Familien-Tier (tier.py)

MAX_PUNKTE = 5000          # mehr geht im Spiel nicht (Binsengefilde + alle Taten + voller Zeitbonus)
MAX_EINTRAEGE = 200
ANZEIGE = 20
ARTEN = {"alleine", "zu zweit", "online"}
ANZEIGE_SPIELE = 50
WOCHEN = 12                # so viele Wochenlisten werden aufgehoben
PRO_ADRESSE = 60           # höchstens so viele Einträge (die ganze Familie teilt sich eine Adresse) ...
ZEITRAUM = 600             # ... pro 10 Minuten und Adresse

MAEUSE_WERTE = ("schnell", "dauerhaft", "nett", "schoen")   # je 0 bis 100 Punkte
MAEUSE_TAGE = 30
MAEUSE_FAMILIEN = 50       # pro Tag

# Spiele mit einfacher Bestenliste: kleinstes und größtes mögliches Ergebnis, ist weniger besser?
SPIELE = {
    "glibber": {"von": 0, "bis": 2000, "weniger": False},
    "maeuse": {"von": 0, "bis": 400, "weniger": False},
    "tisch": {"von": 0, "bis": 6000, "weniger": False},
    "tier": {"von": 1, "bis": 840, "weniger": False},         # Pflegepunkte in einer Woche
    "flitzer": {"von": 0, "bis": 9000000, "weniger": False},
    "atelier": {"von": 1, "bis": 120000, "weniger": False},   # Nahtpunkte
    "racer-1": {"von": 800, "bis": 60000, "weniger": True},   # je Strecke eine Liste, schnellste Runde
    "racer-2": {"von": 1000, "bis": 60000, "weniger": True},
    "racer-3": {"von": 1000, "bis": 60000, "weniger": True},
}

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


# ---------- Bestenlisten der Spiele: "für immer" und "diese Woche" ----------

def json_laden(name: str, leer):
    """Liest eine Datei neben der Bestenliste. Fehlt sie oder ist sie kaputt, gibt es den leeren Wert."""
    try:
        with open(os.path.join(os.path.dirname(datei), name), encoding="utf-8") as f:
            daten = json.load(f)
        return daten if isinstance(daten, type(leer)) else leer
    except (OSError, ValueError):
        return leer


def json_speichern(name: str, daten) -> None:
    ziel = os.path.join(os.path.dirname(datei), name)
    with open(ziel + ".neu", "w", encoding="utf-8") as f:
        json.dump(daten, f, ensure_ascii=False, indent=1)
    os.replace(ziel + ".neu", ziel)


def diese_woche() -> str:
    jahr, woche, _ = date.today().isocalendar()
    return f"{jahr}-{woche:02d}"


def in_liste(liste: list, name: str, punkte: int, weniger: bool) -> dict:
    """Trägt ein Ergebnis in eine Liste ein. Pro Name bleibt das beste stehen."""
    alt = next((e for e in liste if e["name"].casefold() == name.casefold()), None)
    vorher = alt["punkte"] if alt else None
    besser = alt is None or (punkte < alt["punkte"] if weniger else punkte > alt["punkte"])
    meiner = alt
    if besser:
        if alt is not None:
            liste.remove(alt)
        meiner = {"name": name, "punkte": punkte, "datum": date.today().strftime("%d.%m.%Y")}
        liste.append(meiner)
        liste.sort(key=lambda e: e["punkte"], reverse=not weniger)
        del liste[MAX_EINTRAEGE:]
    return {"platz": liste.index(meiner) + 1 if meiner in liste else 0, "verbessert": besser, "vorher": vorher,
            "gesamt": len(liste), "liste": liste[:ANZEIGE_SPIELE]}


def spiel_eintragen(eingang: dict) -> dict:
    """Trägt ein Ergebnis ein. Wirft ValueError, wenn etwas nicht stimmt."""
    spiel, name, punkte = str(eingang.get("spiel")), sauberer_name(eingang.get("name")), int(eingang.get("punkte"))
    regel = SPIELE.get(spiel)
    if regel is None or not name or not regel["von"] <= punkte <= regel["bis"]:
        raise ValueError("ungültig")
    alle = json_laden("spiele-bestenlisten.json", {})
    liste = alle.setdefault(spiel, [])
    erster = dict(liste[0]) if liste else None
    antwort = in_liste(liste, name, punkte, regel["weniger"])
    json_speichern("spiele-bestenlisten.json", alle)

    wochen = json_laden("spiele-wochen.json", {})
    antwort["woche"] = in_liste(wochen.setdefault(diese_woche(), {}).setdefault(spiel, []), name, punkte, regel["weniger"])
    json_speichern("spiele-wochen.json", dict(sorted(wochen.items())[-WOCHEN:]))

    # Beim Familien-Tier wächst das Ergebnis mit jedem Füttern: Eine Neuigkeit ist es nur, wenn man jemanden überholt
    nur_weiter = spiel == "tier" and (erster is None or erster["name"].casefold() == name.casefold())
    if antwort["platz"] == 1 and antwort["verbessert"] and not nur_weiter:   # neuer Rekord: für die Neuigkeiten auf der Startseite
        neues = json_laden("spiele-neuigkeiten.json", [])
        neues.insert(0, {"zeit": int(time.time()), "spiel": spiel, "name": name, "punkte": punkte,
                         "vor": erster["name"] if erster and erster["name"].casefold() != name.casefold() else ""})
        json_speichern("spiele-neuigkeiten.json", neues[:30])
    return antwort


def woche_nachtragen() -> None:
    """Beim Start: Ergebnisse von dieser Woche, die nur in der Liste "für immer" stehen, kommen auch in die Wochenliste."""
    wochen, neu = json_laden("spiele-wochen.json", {}), False
    diese = wochen.setdefault(diese_woche(), {})
    for spiel, liste in json_laden("spiele-bestenlisten.json", {}).items():
        for e in liste:
            jahr, woche, _ = datetime.strptime(e["datum"], "%d.%m.%Y").isocalendar()
            if spiel in SPIELE and f"{jahr}-{woche:02d}" == diese_woche():
                neu = in_liste(diese.setdefault(spiel, []), e["name"], e["punkte"], SPIELE[spiel]["weniger"])["verbessert"] or neu
    if neu:
        json_speichern("spiele-wochen.json", wochen)


def spiel_listen(spiel: str) -> dict:
    immer = json_laden("spiele-bestenlisten.json", {}).get(spiel, [])
    woche = json_laden("spiele-wochen.json", {}).get(diese_woche(), {}).get(spiel, [])
    return {"spiel": spiel, "liste": immer[:ANZEIGE_SPIELE], "woche": {"liste": woche[:ANZEIGE_SPIELE]}}


def alles() -> dict:
    """Für die Startseite der Spielekiste: alle Listen auf einmal, je die besten zehn."""
    immer, woche = json_laden("spiele-bestenlisten.json", {}), json_laden("spiele-wochen.json", {}).get(diese_woche(), {})
    spiele = {s: {"immer": immer.get(s, [])[:10], "woche": woche.get(s, [])[:10], "weniger": SPIELE[s]["weniger"]} for s in SPIELE}
    spiele["totenreich"] = {"immer": [{k: e.get(k) for k in ("name", "punkte", "datum")} for e in laden()[:10]], "woche": [], "weniger": False}
    heute = maeuse_laden().get(datetime.now(timezone.utc).date().isoformat(), [])
    return {"spiele": spiele, "neues": json_laden("spiele-neuigkeiten.json", [])[:6],
            "tageshaus": [{k: e.get(k) for k in ("name", "punkte")} for e in heute[:5]]}


# ---------- Haus des Tages (Mäuse-Alarm) ----------

def maeuse_datei() -> str:
    return os.path.join(os.path.dirname(datei), "maeuse-tage.json")


def maeuse_laden() -> dict:
    try:
        with open(maeuse_datei(), encoding="utf-8") as f:
            daten = json.load(f)
        return daten if isinstance(daten, dict) else {}
    except (OSError, ValueError):
        return {}


def maeuse_speichern(tage: dict) -> None:
    with open(maeuse_datei() + ".neu", "w", encoding="utf-8") as f:
        json.dump(tage, f, ensure_ascii=False)
    os.replace(maeuse_datei() + ".neu", maeuse_datei())


def gueltiger_tag(tag) -> bool:
    """Nur heute (mit einem Tag Spielraum für Zeitzonen und Partien um Mitternacht)."""
    try:
        abstand = datetime.strptime(str(tag), "%Y-%m-%d").date() - datetime.now(timezone.utc).date()
    except ValueError:
        return False
    return abs(abstand) <= timedelta(days=1)


def maeuse_eintrag(eingang: dict) -> dict:
    """Prüft einen neuen Eintrag. Wirft ValueError, wenn etwas nicht stimmt."""
    eintrag = {"name": sauberer_name(eingang.get("name")), "leute": int(eingang.get("leute", 1))}
    for wert in MAEUSE_WERTE:
        eintrag[wert] = int(eingang.get(wert))
        if not 0 <= eintrag[wert] <= 100:
            raise ValueError(wert)
    eintrag["punkte"] = sum(eintrag[wert] for wert in MAEUSE_WERTE)
    kurve = eingang.get("kurve", [])
    if not isinstance(kurve, list) or len(kurve) > 60:
        raise ValueError("kurve")
    eintrag["kurve"] = [min(max(int(k), 0), 100) for k in kurve]
    if not eintrag["name"] or not 1 <= eintrag["leute"] <= 10 or not gueltiger_tag(eingang.get("tag")):
        raise ValueError("ungültig")
    return eintrag


def maeuse_eintragen(tag: str, eintrag: dict) -> dict:
    tage = maeuse_laden()
    liste = tage.get(tag, [])
    alt = next((e for e in liste if e["name"].casefold() == eintrag["name"].casefold()), None)
    verbessert = alt is None or eintrag["punkte"] > alt["punkte"]
    if verbessert:
        if alt is not None:
            liste.remove(alt)
        liste.append(eintrag)
        liste.sort(key=lambda e: e["punkte"], reverse=True)
        tage[tag] = liste[:MAEUSE_FAMILIEN]
        maeuse_speichern(dict(sorted(tage.items())[-MAEUSE_TAGE:]))
    meiner = eintrag if verbessert else alt
    liste = tage.get(tag, [])
    return {"platz": liste.index(meiner) + 1 if meiner in liste else 0, "verbessert": verbessert, "liste": liste[:ANZEIGE]}


class Anfrage(BaseHTTPRequestHandler):
    def _antworte(self, code: int, daten, cookie="") -> None:
        inhalt = json.dumps(daten, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        # nginx soll die Antwort nicht packen: Der Browser packt sie schon aus, und Godot versucht es dann noch einmal und scheitert
        self.send_header("Content-Encoding", "identity")
        if cookie:
            self.send_header("Set-Cookie", cookie)
        self.send_header("Content-Length", str(len(inhalt)))
        self.end_headers()
        self.wfile.write(inhalt)

    def _richtiger_pfad(self) -> bool:
        return self.path.split("?")[0].rstrip("/") == "/bestenliste"

    def _fuer_spiel(self) -> bool:
        return self.path.split("?")[0].rstrip("/") == "/bestenliste/spiel"

    def _fuer_maeuse(self) -> bool:
        return self.path.split("?")[0].rstrip("/") == "/bestenliste/maeuse"

    def _fuer_tier(self) -> bool:
        return self.path.split("?")[0].rstrip("/") == "/bestenliste/tier"

    def _dienst_post(self, dienst) -> None:   # Pinnwand und Ateliers: beide haben lade() und bearbeite()
        laenge = int(self.headers.get("Content-Length", "0") or 0)
        if laenge <= 0 or laenge > 4000:
            return self._antworte(400, {"fehler": "zu groß"})
        rohdaten = self.rfile.read(laenge)
        with sperre:
            tier.lade(os.path.dirname(datei))
            dienst.lade(os.path.dirname(datei))
            try:
                antwort = dienst.bearbeite(json.loads(rohdaten.decode("utf-8")), self.headers.get("X-Real-IP") or self.client_address[0])
            except (ValueError, TypeError, AttributeError, KeyError) as fehler:
                return self._antworte(400, {"fehler": str(fehler) if type(fehler) is ValueError else "ungültig"})
        self._antworte(200, antwort)

    def _pinnwand_bild(self) -> None:
        with sperre:
            pinnwand.lade(os.path.dirname(datei))
            inhalt = pinnwand.bild(parse_qs(urlsplit(self.path).query).get("id", [""])[0])
        if inhalt is None:
            return self._antworte(404, {"fehler": "unbekannt"})
        self.send_response(200)
        self.send_header("Content-Type", "image/jpeg")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Cache-Control", "private, max-age=86400")
        self.send_header("Content-Length", str(len(inhalt)))
        self.end_headers()
        self.wfile.write(inhalt)

    def _tier_post(self) -> None:
        laenge = int(self.headers.get("Content-Length", "0") or 0)
        if laenge <= 0 or laenge > 3000:
            return self._antworte(400, {"fehler": "zu groß"})
        rohdaten, cookie = self.rfile.read(laenge), ""
        with sperre:
            tier.lade(os.path.dirname(datei))
            try:
                eingang = json.loads(rohdaten.decode("utf-8"))
                adresse, meine = self.headers.get("X-Real-IP") or self.client_address[0], tier.ausweis_lesen(self.headers.get("Cookie"))
                if eingang.get("tu") == "meine":     # beim Start: Welche Tiere kennt dieses Gerät schon?
                    return self._antworte(200, {"meine": tier.meine_tiere(meine)})
                if eingang.get("tu") == "ausweis":   # Code auf der Startseite eingegeben
                    antwort = tier.pruefe_code(str(eingang.get("code", "")), adresse)
                    return self._antworte(200, antwort, tier.ausweis_mit(meine, antwort["code"]) if "code" in antwort else "")
                antwort, eintrag = tier.bearbeite(eingang, adresse)
                if "code" in antwort and meine[:1] != [antwort["code"]]:
                    cookie = tier.ausweis_mit(meine, antwort["code"])
                if eintrag:
                    spiel_eintragen(eintrag)
            except (ValueError, TypeError, AttributeError, KeyError) as fehler:
                return self._antworte(400, {"fehler": str(fehler) if type(fehler) is ValueError else "ungültig"})
        self._antworte(200, antwort, cookie)

    def _zu_viele(self) -> bool:
        """Bremse pro Adresse. Nur mit gehaltener Sperre aufrufen."""
        adresse = self.headers.get("X-Real-IP") or self.client_address[0]
        jetzt = time.time()
        frueher = [t for t in letzte_eintraege.get(adresse, []) if jetzt - t < ZEITRAUM]
        if len(frueher) >= PRO_ADRESSE:
            return True
        letzte_eintraege[adresse] = frueher + [jetzt]
        return False

    def do_GET(self) -> None:
        if self.path.split("?")[0] == "/bestenliste/pinnwand/bild":
            return self._pinnwand_bild()
        if self.path.split("?")[0].rstrip("/") == "/bestenliste/tiere":
            with sperre:
                tier.lade(os.path.dirname(datei))
                code, meine = parse_qs(urlsplit(self.path).query).get("code", [""])[0], tier.ausweis_lesen(self.headers.get("Cookie"))
                if code in tier.tiere and code not in meine:   # kennt den Code schon aus dem Spiel: Ausweis nachreichen
                    return self._antworte(200, tier.wiese(meine + [code]), tier.ausweis_mit(meine, code))
                return self._antworte(200, tier.wiese(meine))
        if self._fuer_tier():
            with sperre:
                tier.lade(os.path.dirname(datei))
                return self._antworte(200, tier.kurz(parse_qs(urlsplit(self.path).query).get("code", [""])[0]))
        if self._fuer_maeuse():
            tag = parse_qs(urlsplit(self.path).query).get("tag", [""])[0]
            with sperre:
                return self._antworte(200, {"tag": tag, "liste": maeuse_laden().get(tag, [])[:ANZEIGE]})
        if self._fuer_spiel():
            spiel = parse_qs(urlsplit(self.path).query).get("spiel", [""])[0]
            if spiel not in SPIELE:
                return self._antworte(404, {"fehler": "unbekannt"})
            with sperre:
                return self._antworte(200, spiel_listen(spiel))
        if self.path.split("?")[0].rstrip("/") == "/bestenliste/alles":
            with sperre:
                return self._antworte(200, alles())
        if not self._richtiger_pfad():
            return self._antworte(404, {"fehler": "unbekannt"})
        with sperre:
            self._antworte(200, laden()[:ANZEIGE])

    def _spiel_post(self) -> None:
        laenge = int(self.headers.get("Content-Length", "0") or 0)
        if laenge <= 0 or laenge > 500:
            return self._antworte(400, {"fehler": "zu groß"})
        rohdaten = self.rfile.read(laenge)
        with sperre:
            if self._zu_viele():
                return self._antworte(429, {"fehler": "zu viele"})
            try:
                antwort = spiel_eintragen(json.loads(rohdaten.decode("utf-8")))
            except (ValueError, TypeError, AttributeError):
                return self._antworte(400, {"fehler": "ungültig"})
        self._antworte(200, antwort)

    def _maeuse_post(self) -> None:
        laenge = int(self.headers.get("Content-Length", "0") or 0)
        if laenge <= 0 or laenge > 2000:
            return self._antworte(400, {"fehler": "zu groß"})
        try:
            eingang = json.loads(self.rfile.read(laenge).decode("utf-8"))
            eintrag = maeuse_eintrag(eingang)
        except (ValueError, TypeError, AttributeError):
            return self._antworte(400, {"fehler": "ungültig"})
        with sperre:
            if self._zu_viele():
                return self._antworte(429, {"fehler": "zu viele"})
            self._antworte(200, maeuse_eintragen(str(eingang["tag"]), eintrag))

    def do_POST(self) -> None:
        if self.path.split("?")[0].rstrip("/") == "/bestenliste/pinnwand":
            return self._dienst_post(pinnwand)
        if self.path.split("?")[0].rstrip("/") == "/bestenliste/atelier":
            return self._dienst_post(ateliers)
        if self._fuer_tier():
            return self._tier_post()
        if self._fuer_maeuse():
            return self._maeuse_post()
        if self._fuer_spiel():
            return self._spiel_post()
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

        with sperre:
            if self._zu_viele():
                return self._antworte(429, {"fehler": "zu viele"})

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
        if self.path.startswith("/bestenliste/tier") and str(code) in ("200", "HTTPStatus.OK"):
            return   # das Familien-Tier fragt alle paar Sekunden nach, das würde das Protokoll fluten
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
    woche_nachtragen()
    server = ThreadingHTTPServer(("127.0.0.1", argumente.port), Anfrage)
    print(f"Bestenliste läuft auf 127.0.0.1:{argumente.port}, Datei: {datei}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
