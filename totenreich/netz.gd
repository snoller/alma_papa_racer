extends Node
# NETZWERK (Autoload namens "Netz")
#
# Drei Modi:
#   "lokal"  – beide spielen an einem Rechner (Split Screen). Kein Netzwerk.
#   "server" – der Chef ohne Grafik. Er hat für jeden RAUM den echten Spielzustand und entscheidet alles.
#   "client" – ein Spieler. Er schickt nur Befehle und zeigt an, was der Server meldet.
#
# Online-Spielen startet man normalerweise im Startbildschirm ("Online spielen").
# Zum Testen geht es auch mit Startparametern (nach dem "--"):
#   Server:  Godot --headless --path totenreich -- --server [--port 9080] [--nur-lokal]
#            (--nur-lokal: nur von diesem Rechner erreichbar, z.B. hinter nginx)
#   Spieler: Godot --path totenreich -- --verbinden ws://localhost:9080 --name Nefertari [--figur 1|2]
#            dazu einer von: --neuer-raum | --beitreten CODE | --raum CODE (beitreten oder anlegen)
#
# Siehe auch docs/netzwerk-plan.md

const ZustandSkript := preload("res://dorf_zustand.gd")
const AblaufSkript := preload("res://gericht_ablauf.gd")
# Die Level nach dem Dorf, in dieser Reihenfolge. Danach kommt das Totengericht.
const LEVEL := {"mumie": preload("res://mumie_zustand.gd"), "duat": preload("res://duat_zustand.gd")}
const LEVEL_FOLGE := ["dorf", "mumie", "duat", "gericht"]
const STANDARD_PORT := 9080
const WEB_SERVER_PFAD := "/netz"   # im Browser: wss://<diese Seite>/netz (nginx leitet weiter)
const MAX_RAEUME := 30            # mehr Räume gleichzeitig lässt der Server nicht zu
const SENDE_TAKT := 0.05           # so oft schickt der Server den Stand (20 Mal pro Sekunde)
const CODE_WOERTER := ["NIL", "RA", "IBIS", "KATZE", "ANKH", "SPHINX", "LOTUS", "HORUS", "MUMIE", "OASE", "TEMPEL", "FALKE"]

signal status_geaendert(text: String)
signal chat_empfangen(platz: int, text: String)

var modus := "lokal"
var status_text := ""
var raum_code := ""

# --- Server ---
# Jeder Raum: {"code", "plaetze": {Verbindung: Platz}, "namen": [2], "zustand", "phase", "gericht_ende", "sende_uhr"}
var raeume := {}
var raum_von := {}   # Verbindungs-Nummer -> Raum-Code

# --- Client ---
var mein_name := ""
var mein_platz := -1
var spiel_zustand = null   # Kopie des Zustands, die dorf.gd anzeigt
var letzter_stand := {}
var drehbuch := []
var punktestand := {}     # online: Zwischenstand pro Spieler-Platz (vom Server)
var dorf_zufall := -1      # welche Begegnungen es im Dorf gibt (schickt der Server)
var letzte_richtung := Vector2.ZERO
var laufen_uhr := 0.0
var _anfrage := {}         # was wir dem Server beim Verbinden sagen (Name, Figur, Raum)


func _ready() -> void:
	multiplayer.peer_connected.connect(_server_jemand_kommt)
	multiplayer.peer_disconnected.connect(_server_jemand_geht)
	multiplayer.connected_to_server.connect(_client_verbunden)
	multiplayer.connection_failed.connect(_client_fehlgeschlagen)
	multiplayer.server_disconnected.connect(_client_getrennt)

	var args := OS.get_cmdline_user_args()
	if "--server" in args:
		_starte_server(int(_wert(args, "--port", str(STANDARD_PORT))), "127.0.0.1" if "--nur-lokal" in args else "*")
	elif "--verbinden" in args:
		var aktion := "neu"
		var code := ""
		if "--beitreten" in args:
			aktion = "beitreten"
			code = _wert(args, "--beitreten", "")
		elif "--raum" in args:
			aktion = "egal"
			code = _wert(args, "--raum", "")
		verbinde(_wert(args, "--verbinden", standard_adresse()), _wert(args, "--name", Spiel.spieler[0]["name"]),
			int(_wert(args, "--figur", "1")) - 1, aktion, code)


func _wert(args: PackedStringArray, schalter: String, standard: String) -> String:
	var stelle := args.find(schalter)
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	return standard


func ist_online() -> bool:
	return modus == "client"


# Wo ist der Server? Im Browser: auf demselben Server wie die Seite. Sonst: dieser Rechner.
func standard_adresse() -> String:
	if OS.has_feature("web"):
		var host = JavaScriptBridge.eval("location.host")
		var sicher = JavaScriptBridge.eval("location.protocol") == "https:"
		return "%s://%s%s" % ["wss" if sicher else "ws", host, WEB_SERVER_PFAD]
	return "ws://localhost:%d" % STANDARD_PORT


func _setze_status(text: String) -> void:
	status_text = text
	status_geaendert.emit(text)
	if modus == "server":
		print("[Server] ", text.replace("\n", " "))


# =================================================================
#  SERVER
# =================================================================

func _starte_server(port: int, adresse := "*") -> void:
	modus = "server"
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_server(port, adresse) != OK:
		_setze_status("Server konnte nicht starten (Port %d belegt?)" % port)
		return
	multiplayer.multiplayer_peer = peer
	_setze_status("Server läuft auf Port %d." % port)


func _neuer_code() -> String:
	while true:
		var code := "%s-%d" % [CODE_WOERTER.pick_random(), randi_range(10, 99)]
		if not raeume.has(code):
			return code
	return ""


func _neuer_raum(code: String) -> Dictionary:
	var raum := {"code": code, "plaetze": {}, "namen": ["", ""], "zustand": null,
		"phase": "warten", "gericht_ende": 0.0, "sende_uhr": 0.0}
	raeume[code] = raum
	_setze_status("Neuer Raum %s (%d Räume offen)" % [code, raeume.size()])
	return raum


func _an_raum(raum: Dictionary, nachricht: Callable) -> void:
	for id in raum["plaetze"]:
		nachricht.call(id)


func _server_jemand_kommt(_id: int) -> void:
	pass  # erst mit "hallo" sagt der Spieler, wer er ist und in welchen Raum er will


func _server_jemand_geht(id: int) -> void:
	if modus != "server" or not raum_von.has(id):
		return
	var raum: Dictionary = raeume[raum_von[id]]
	raum_von.erase(id)
	var name: String = raum["namen"][raum["plaetze"][id]]
	raum["plaetze"].erase(id)
	if raum["plaetze"].is_empty():
		raeume.erase(raum["code"])
		_setze_status("Raum %s ist leer und wird geschlossen (%d Räume offen)" % [raum["code"], raeume.size()])
		return
	raum["zustand"] = null
	raum["phase"] = "warten"
	_setze_status("Raum %s: %s ist weg" % [raum["code"], name])
	_an_raum(raum, func(anderer): zurueck_zum_warten.rpc_id(anderer,
		"%s hat das Spiel verlassen.\n\nRaum-Code: %s\nWarte auf Mitspieler …" % [name, raum["code"]]))


func _physics_process(delta: float) -> void:
	if modus != "server":
		return
	for raum in raeume.values():
		if not raum["phase"] in LEVEL_FOLGE or raum["phase"] == "gericht" or raum["zustand"] == null:
			continue
		raum["zustand"].schritt(delta)
		raum["sende_uhr"] += delta
		if raum["sende_uhr"] >= SENDE_TAKT:
			raum["sende_uhr"] = 0.0
			var daten := _stand_von(raum["zustand"])
			daten["punktestand"] = _server_punktestand(raum)
			_an_raum(raum, func(id): stand.rpc_id(id, daten))


func _server_starte_dorf(raum: Dictionary) -> void:
	var namen: Array = raum["namen"]
	if namen[0] == namen[1]:  # zwei gleiche Namen gehen nicht (Thot würde durcheinanderkommen)
		namen[1] += " 2"
	raum["extras"] = {}   # Punkte-Infos für diesen Durchgang
	var zufall_zahl := randi() % 1000000   # welche Begegnungen es heute gibt (beide Spieler bekommen dieselben)
	var zustand = ZustandSkript.new(namen.duplicate(), zufall_zahl)
	zustand.ereignis.connect(_server_ereignis.bind(raum["code"]))
	raum["zustand"] = zustand
	raum["phase"] = "dorf"
	_setze_status("Raum %s: Spiel beginnt (%s und %s)" % [raum["code"], namen[0], namen[1]])
	for id in raum["plaetze"]:
		starte_dorf.rpc_id(id, namen, raum["plaetze"][id], zufall_zahl)


func _server_ereignis(art: String, daten: Dictionary, code: String) -> void:
	if not raeume.has(code):
		return
	var raum: Dictionary = raeume[code]
	if art == "zum_gericht":   # das Dorf ist vorbei
		raum["buch"] = raum["zustand"].buch
		_server_zeit_dazu(raum, raum["zustand"].zeit)
		_server_naechstes_level(raum)
		return
	if art == "level_fertig":
		for name in raum["zustand"].punkte:   # Punkte-Infos dieses Levels einsammeln
			if not raum["extras"].has(name):
				raum["extras"][name] = {}
			for wert in raum["zustand"].punkte[name]:
				raum["extras"][name][wert] = raum["extras"][name].get(wert, 0) + raum["zustand"].punkte[name][wert]
		_server_zeit_dazu(raum, raum["zustand"].zeit)
		_server_naechstes_level(raum)
		return
	var stand_jetzt := _stand_von(raum["zustand"])  # Stand mitschicken, damit die Anzeige passt
	_an_raum(raum, func(id): ereignis.rpc_id(id, art, daten, stand_jetzt))


# Spielzeit eines Levels für den Zeitbonus merken
func _server_zeit_dazu(raum: Dictionary, sekunden: float) -> void:
	for name in raum["namen"]:
		if not raum["extras"].has(name):
			raum["extras"][name] = {}
		raum["extras"][name]["zeit"] = raum["extras"][name].get("zeit", 0.0) + sekunden


func _server_starte_gericht(raum: Dictionary) -> void:
	raum["phase"] = "gericht"
	raum["zustand"] = null
	var neues_drehbuch: Array = AblaufSkript.new().erstelle(raum.get("buch", {}), raum["namen"], raum.get("extras", {}))
	var dauer := 0.0
	for schritt in neues_drehbuch:
		dauer += float(schritt["dauer"])
	# etwas Puffer, weil die Spieler zusätzlich warten, bis die Stimme fertig vorgelesen hat
	raum["gericht_ende"] = Time.get_ticks_msec() / 1000.0 + dauer * 1.15 + 3.0
	_setze_status("Raum %s: Totengericht (%d Sekunden)" % [raum["code"], int(dauer)])
	_an_raum(raum, func(id): starte_gericht.rpc_id(id, neues_drehbuch))


func _server_naechstes_level(raum: Dictionary) -> void:
	var naechstes: String = LEVEL_FOLGE[LEVEL_FOLGE.find(raum["phase"]) + 1]
	if naechstes == "gericht":
		_server_starte_gericht(raum)
		return
	var zustand = LEVEL[naechstes].new(raum["namen"].duplicate())
	zustand.ereignis.connect(_server_ereignis.bind(raum["code"]))
	raum["zustand"] = zustand
	raum["phase"] = naechstes
	_setze_status("Raum %s: %s" % [raum["code"], naechstes])
	_an_raum(raum, func(id): starte_level.rpc_id(id, naechstes))


# Zwischenstand aller Spieler im Raum (für das Punkte-Abzeichen)
func _server_punktestand(raum: Dictionary) -> Dictionary:
	var rechner = AblaufSkript.new()
	var z = raum["zustand"]
	var ergebnis := {}
	for platz in raum["namen"].size():
		var name: String = raum["namen"][platz]
		var buch: Dictionary = z.buch if "buch" in z else raum.get("buch", {})
		var info: Dictionary = raum.get("extras", {}).get(name, {}).duplicate()
		var level_punkte = z.get("punkte") if "punkte" in z else null
		if level_punkte is Dictionary and level_punkte.has(name):
			for art in level_punkte[name]:
				info[art] = info.get(art, 0) + level_punkte[name][art]
		ergebnis[platz] = rechner.zwischenstand(buch.get(name, []), info, float(info.get("zeit", 0.0)) + float(z.zeit))
	return ergebnis


# Der Stand: alles, was die Anzeige wissen muss
func _stand_von(z) -> Dictionary:
	if z.has_method("stand"):
		return z.stand()
	var spieler := []
	for s in z.spieler:
		spieler.append({
			"position": s["position"], "taumeln": s["taumeln"], "stossen": s["stossen"],
			"schlaeft": s["schlaeft"], "dialog": s["dialog"], "naechste": s["naechste"], "am_haus": s["am_haus"],
		})
	var erledigt := []
	for b in z.begegnungen:
		erledigt.append(b["erledigt_von"])
	return {"zeit": z.zeit, "phase": z.phase, "spieler": spieler, "erledigt": erledigt}


func _raum_des_absenders() -> Dictionary:
	var id := multiplayer.get_remote_sender_id()
	if not raum_von.has(id) or not raeume.has(raum_von[id]):
		return {}
	return raeume[raum_von[id]]


# --- Nachrichten, die beim Server ankommen ---

# aktion: "neu" (neuen Raum), "beitreten" (Code muss es geben), "egal" (beitreten, sonst mit diesem Code anlegen)
@rpc("any_peer", "reliable")
func hallo(name: String, wunsch_figur: int, aktion: String, code: String) -> void:
	if modus != "server":
		return
	var id := multiplayer.get_remote_sender_id()
	if raum_von.has(id):
		return
	code = code.strip_edges().to_upper()
	var raum: Dictionary
	if not raeume.has(code) and raeume.size() >= MAX_RAEUME:
		fehler.rpc_id(id, "Der Server ist gerade voll.\nBitte später nochmal versuchen.")
		return
	if aktion == "neu":
		raum = _neuer_raum(_neuer_code())
	elif raeume.has(code):
		raum = raeume[code]
	elif aktion == "egal" and not code.is_empty():
		raum = _neuer_raum(code)
	else:
		fehler.rpc_id(id, "Den Raum „%s“ gibt es nicht.\nStimmt der Code?" % code)
		return
	if raum["plaetze"].size() >= 2:
		fehler.rpc_id(id, "Der Raum %s ist schon voll." % raum["code"])
		return

	# Wunsch-Figur, wenn sie noch frei ist, sonst die andere
	var platz := clampi(wunsch_figur, 0, 1)
	if raum["plaetze"].values().has(platz):
		platz = 1 - platz
	raum["plaetze"][id] = platz
	raum_von[id] = raum["code"]
	var sauber := name.strip_edges().left(14)
	raum["namen"][platz] = sauber if not sauber.is_empty() else "Spieler %d" % (platz + 1)
	_setze_status("Raum %s: %s ist da (%d/2)" % [raum["code"], raum["namen"][platz], raum["plaetze"].size()])
	im_raum.rpc_id(id, raum["code"], platz)
	if raum["plaetze"].size() < 2:
		status.rpc_id(id, "Raum-Code: %s\n\nSag den Code deinem Mitspieler!\nWarte auf Mitspieler (1/2) …" % raum["code"])
	elif raum["phase"] == "warten":
		_server_starte_dorf(raum)


@rpc("any_peer", "reliable")
func befehl(was: String, wert = null) -> void:
	if modus != "server":
		return
	var raum := _raum_des_absenders()
	if raum.is_empty():
		return
	var platz: int = raum["plaetze"][multiplayer.get_remote_sender_id()]
	if raum["phase"] in ["dorf", "mumie", "duat"] and raum["zustand"] != null:
		raum["zustand"].befehl(platz, was, wert)
	elif raum["phase"] == "gericht" and was == "start" and Time.get_ticks_msec() / 1000.0 >= raum["gericht_ende"]:
		_server_starte_dorf(raum)   # "Nochmal leben"


@rpc("any_peer", "unreliable_ordered")
func laufen(richtung: Vector2) -> void:
	if modus != "server":
		return
	var raum := _raum_des_absenders()
	if raum.is_empty() or not raum["phase"] in ["dorf", "mumie", "duat"] or raum["zustand"] == null:
		return
	raum["zustand"].befehl(raum["plaetze"][multiplayer.get_remote_sender_id()], "laufen", richtung)


# Chat: nur an den Mitspieler im eigenen Raum, höchstens 80 Zeichen
@rpc("any_peer", "reliable")
func chat(text: String) -> void:
	if modus != "server":
		return
	var raum := _raum_des_absenders()
	if raum.is_empty():
		return
	var sauber := ""
	for zeichen in text.strip_edges().left(80):
		if zeichen.unicode_at(0) >= 32:  # keine Steuerzeichen
			sauber += zeichen
	if sauber.is_empty():
		return
	var platz: int = raum["plaetze"][multiplayer.get_remote_sender_id()]
	_an_raum(raum, func(id): chat_nachricht.rpc_id(id, platz, sauber))


# =================================================================
#  CLIENT
# =================================================================

# Verbindet sich mit dem Server und sagt, wer man ist und in welchen Raum man will.
# figur: 0 = Figur 1 (rosa), 1 = Figur 2 (blau, mit Bart)
func verbinde(adresse: String, name: String, figur: int, aktion: String, code: String) -> void:
	trennen()
	modus = "client"
	Spiel.anzahl = 2   # online spielt man immer zu zweit
	mein_name = name
	raum_code = ""
	_anfrage = {"name": name, "figur": figur, "aktion": aktion, "code": code}
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_client(adresse) != OK:
		_setze_status("Verbindung nicht möglich:\n%s" % adresse)
		return
	multiplayer.multiplayer_peer = peer
	_setze_status("Verbinde mit dem Server …\n%s" % adresse)


# Verbindung beenden und zurück zum Spielen an einem Rechner
func trennen() -> void:
	if multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	modus = "lokal"
	spiel_zustand = null
	mein_platz = -1


func _client_verbunden() -> void:
	if modus == "client":
		hallo.rpc_id(1, _anfrage["name"], _anfrage["figur"], _anfrage["aktion"], _anfrage["code"])


func _client_fehlgeschlagen() -> void:
	if modus == "client":
		_setze_status("Keine Verbindung zum Server.\nLäuft der Server?\n\n[Esc] Zurück")


func _client_getrennt() -> void:
	if modus == "client":
		_zurueck("Die Verbindung zum Server ist weg.\n\n[Esc] Zurück")


func sende_chat(text: String) -> void:
	if modus == "client":
		chat.rpc_id(1, text)


func sende_befehl(was: String, wert = null) -> void:
	befehl.rpc_id(1, was, wert)


# Laufen wird oft geschickt, aber nur, wenn sich etwas ändert (oder ab und zu zur Sicherheit)
func sende_laufen(richtung: Vector2, delta: float) -> void:
	laufen_uhr += delta
	if richtung != letzte_richtung or laufen_uhr > 0.25:
		letzte_richtung = richtung
		laufen_uhr = 0.0
		laufen.rpc_id(1, richtung)


func wende_an(z, daten: Dictionary) -> void:
	if z.has_method("wende_an"):
		z.wende_an(daten)
		return
	z.zeit = daten["zeit"]
	z.phase = daten["phase"]
	for i in daten["spieler"].size():
		for schluessel in daten["spieler"][i]:
			z.spieler[i][schluessel] = daten["spieler"][i][schluessel]
	for k in daten["erledigt"].size():
		z.begegnungen[k]["erledigt_von"] = daten["erledigt"][k]


func _zurueck(text: String) -> void:
	spiel_zustand = null
	_setze_status(text)
	get_tree().change_scene_to_file("res://warten.tscn")


# --- Nachrichten, die beim Client ankommen ---

@rpc("authority", "reliable")
func status(text: String) -> void:
	_setze_status(text)


@rpc("authority", "reliable")
func chat_nachricht(platz: int, text: String) -> void:
	chat_empfangen.emit(platz, text)


@rpc("authority", "reliable")
func fehler(text: String) -> void:
	_setze_status(text + "\n\n[Esc] Zurück")
	trennen()


@rpc("authority", "reliable")
func im_raum(code: String, platz: int) -> void:
	raum_code = code
	mein_platz = platz
	print("[Spieler] Raum ", code, ", Figur ", platz + 1)


@rpc("authority", "reliable")
func zurueck_zum_warten(text: String) -> void:
	_zurueck(text)


@rpc("authority", "reliable")
func starte_dorf(alle_namen: Array, platz: int, zufall_zahl: int) -> void:
	dorf_zufall = zufall_zahl
	for i in 2:
		Spiel.spieler[i]["name"] = alle_namen[i]
	mein_platz = platz
	letzter_stand = {}
	spiel_zustand = null
	get_tree().change_scene_to_file("res://dorf.tscn")


@rpc("authority", "unreliable_ordered")
func stand(daten: Dictionary) -> void:
	letzter_stand = daten
	if daten.has("punktestand"):
		punktestand = daten["punktestand"]
	if spiel_zustand != null:
		wende_an(spiel_zustand, daten)


@rpc("authority", "reliable")
func ereignis(art: String, daten: Dictionary, aktueller_stand: Dictionary) -> void:
	if spiel_zustand == null:
		return
	wende_an(spiel_zustand, aktueller_stand)
	spiel_zustand.ereignis.emit(art, daten)


@rpc("authority", "reliable")
func starte_level(name: String) -> void:
	letzter_stand = {}
	spiel_zustand = null
	Spiel.still()
	get_tree().change_scene_to_file("res://%s.tscn" % name)


@rpc("authority", "reliable")
func starte_gericht(neues_drehbuch: Array) -> void:
	drehbuch = neues_drehbuch
	spiel_zustand = null
	get_tree().change_scene_to_file("res://wiegen.tscn")
