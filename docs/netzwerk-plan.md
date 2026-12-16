# Plan: Online zusammen spielen (über den eigenen Server)

Stand: 16.12.2026. Entscheidung: Netzwerk-Multiplayer kommt, und zwar **über unseren eigenen Server**
(nicht nur im gleichen WLAN). Der Modus „zwei Spieler an einem Rechner mit Split Screen“ bleibt erhalten.

## Wie es funktionieren soll

```
 Alma (Browser oder App)  ──wss──┐
                                 ├── nginx (HTTPS) ──► Godot-Server ohne Grafik (Chef)
 Papa (Browser oder App)  ──wss──┘                     - entscheidet, was wirklich passiert
                                                       - mehrere Räume, jeder mit Raum-Code
```

- **Der Server ist der Chef.** Nur er entscheidet über Tageszeit, Begegnungen, Thots Buch, Schubser,
  Schlafen und das Wiegen. Die Spieler schicken nur **Befehle** („laufe nach links“, „wähle Antwort 2“).
- **WebSocket** (`wss://…`), weil Browser nichts anderes können. nginx reicht die Verbindung an den
  Godot-Server weiter (`proxy_pass` mit `Upgrade`-Headern).
- **Raum-Code** im Startbildschirm: „Online spielen“ → Raum erstellen oder Code eingeben (z.B. `NIL-42`).
- Der Godot-Server läuft als Dienst (systemd) aus demselben Projektordner, ohne Grafik (`--headless`).
- Im Netzmodus sieht jeder **seine Figur im Vollbild**, kein Split Screen.

## Regeln für alles, was wir ab jetzt bauen

Damit neue Szenen (Mumifizierung, Duat, …) später ohne großen Umbau online funktionieren:

1. **Spielzustand getrennt von der Anzeige.** Was im Spiel „wahr“ ist (wer ist wo, was ist erledigt,
   was steht in Thots Buch, wie spät ist es), steht an einer Stelle und nicht verstreut in Bildern und Labels.
2. **Eingaben werden zu Befehlen.** Tasten und Controller lösen Befehle aus (`ansprechen`, `waehlen(2)`,
   `schubsen`, `schlafen`). Die Spiellogik reagiert nur auf Befehle, nie direkt auf Tasten.
   Lokal werden Befehle sofort ausgeführt, online gehen sie an den Server.
3. **Keine Zufälle und Zeiten nebenher.** Zufall und Zeitabläufe (Countdown, Sonnenuntergang, Wiegen)
   steuert der Chef. Anzeigen dürfen eigene Animationen haben, aber nichts entscheiden.
4. **Ereignisse statt direkter Änderungen.** Wenn etwas passiert („Papa wurde geschubst“, „Alma hat
   Brot geteilt“), wird ein Ereignis gemeldet, auf das die Anzeige reagiert (Sound, Animation, Zähler).

## Schritte

1. ✅ **Aufräumen ohne Netzwerk** (erledigt 16.12.2026):
   - `dorf_zustand.gd`: Spielzustand vom Dorf. Befehle (`laufen`, `aktion`, `waehlen`, `schubsen`, `start`)
     rein, Ereignisse (`dialog_offen`, `gewaehlt`, `geschubst`, `schlaeft`, `abend`, …) raus.
     `schritt(delta)` lässt die Zeit laufen und wird nur vom Chef aufgerufen.
   - `dorf_karte.gd`: wo Häuser und Hindernisse sind (ohne Grafik, auch für den Server nutzbar).
   - `gericht_ablauf.gd`: schreibt aus Thots Buch das Drehbuch fürs Totengericht; `wiegen.gd` spielt es nur ab.
   - `dorf.gd`, `figur.gd`, `begegnung.gd`, `dorf_welt.gd`: nur noch Anzeige und Eingabe.
2. ✅ **Netzwerk lokal** (erledigt 16.12.2026):
   - `netz.gd` (Autoload „Netz“): Modi `lokal`, `server`, `client`. Der Server hat den echten
     `dorf_zustand`, ruft `schritt()` auf und schickt 20 Mal pro Sekunde den Stand. Ereignisse gehen
     mit aktuellem Stand an beide. Fürs Totengericht schickt der Server das Drehbuch.
     Thots Buch liegt nur auf dem Server.
   - Clients schicken nur Befehle (`befehl`, `laufen`). Online sieht jeder seine Figur im Vollbild,
     die andere Figur gleitet weich zwischen den Nachrichten.
   - `warten.tscn`: „Verbinde …“ / „Warte auf Mitspieler …“. Verlässt jemand das Spiel,
     geht der andere zurück zum Warten.
   - Ausprobieren: `./online_testen.sh` (Server + zwei Fenster auf einem Mac).
   - Start per Parameter: Server `-- --server --port 9080`,
     Spieler `-- --verbinden ws://host:9080 --name Alma`.
3. ✅ **Startbildschirm und Räume** (erledigt 16.12.2026):
   - Nach der Animation: Menü „An einem Rechner spielen“ / „Online spielen“.
   - Online: Name, Figur (1 = rosa, 2 = blau mit Bart), Server-Adresse; „Neuen Raum erstellen“ oder
     Code eingeben und „Beitreten“. Einstellungen werden gespeichert.
   - Im Browser ist die Server-Adresse fest: `wss://<Seite>/netz` (Pfad `WEB_SERVER_PFAD` in `netz.gd`).
   - Server mit Räumen: mehrere Spiele gleichzeitig, Codes wie `IBIS-42`, Wunschfigur (sonst die andere),
     Fehlermeldungen bei vollem Raum oder falschem Code, leere Räume werden geschlossen.
   - Jeder Raum hat sein eigenes Thot-Buch (`dorf_zustand.buch`).
   - Wartebildschirm zeigt den Code, mit Esc zurück ins Menü.
4. ✅ **Auf den Server** (eingerichtet 16.12.2026, Test übers Internet erfolgreich):
   - `web/totenreich-spielserver.service`: systemd-Benutzerdienst, Godot 4.3 ohne Grafik,
     nur auf 127.0.0.1:9080 (`--nur-lokal`), startet bei Absturz neu.
   - `web/nginx-totenreich-site.conf`: `location /netz` leitet den WebSocket weiter.
     Ohne Basic-Auth, weil Browser sie bei WebSockets nicht zuverlässig mitschicken.
     Schutz: Raum-Codes, höchstens 30 Räume, Server nur über nginx erreichbar.
   - `web/setup-spielserver.sh`: einmalig `sudo bash web/setup-spielserver.sh` auf dem Server
     (Dienst einrichten, nginx neu laden, WebSocket-Handshake testen).
   - `web/server-aktualisieren.sh` startet den Spielserver nach einem neuen Build neu,
     wenn sich etwas in `totenreich/` geändert hat.
5. **Feinschliff:** Bewegung der anderen Figur glätten, Verbindungsabbruch und Wiederverbinden.
