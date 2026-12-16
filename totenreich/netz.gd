extends Node
# NETZWERK (Autoload namens "Netz")
#
# Drei Modi:
#   "lokal"  – beide spielen an einem Rechner (Split Screen). Kein Netzwerk.
#   "server" – der Chef ohne Grafik. Er hat den echten Spielzustand und entscheidet alles.
#   "client" – ein Spieler. Er schickt nur Befehle und zeigt an, was der Server meldet.
#
# Starten (vorläufig über Startparameter, nach dem "--"):
#   Server:  Godot --headless --path totenreich -- --server [--port 9080]
#   Spieler: Godot --path totenreich -- --verbinden ws://localhost:9080 --name Alma
#
# Siehe auch docs/netzwerk-plan.md

const ZustandSkript := preload("res://dorf_zustand.gd")
const AblaufSkript := preload("res://gericht_ablauf.gd")
const STANDARD_PORT := 9080
const SENDE_TAKT := 0.05   # so oft schickt der Server den Stand (20 Mal pro Sekunde)

signal status_geaendert(text: String)

var modus := "lokal"
var status_text := ""

# --- Server ---
var plaetze := {}          # Verbindungs-Nummer -> Spieler-Platz (0 oder 1)
var namen := ["", ""]
var server_zustand = null  # der ECHTE Spielzustand
var server_phase := "warten"   # warten -> dorf -> gericht
var gericht_ende := 0.0
var sende_uhr := 0.0

# --- Client ---
var mein_name := ""
var mein_platz := -1
var spiel_zustand = null   # Kopie des Zustands, die dorf.gd anzeigt
var letzter_stand := {}
var drehbuch := []
var letzte_richtung := Vector2.ZERO
var laufen_uhr := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--server" in args:
		_starte_server(int(_wert(args, "--port", str(STANDARD_PORT))))
	elif "--verbinden" in args:
		mein_name = _wert(args, "--name", Spiel.spieler[0]["name"])
		_starte_client(_wert(args, "--verbinden", "ws://localhost:%d" % STANDARD_PORT))


func _wert(args: PackedStringArray, schalter: String, standard: String) -> String:
	var stelle := args.find(schalter)
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	return standard


func ist_online() -> bool:
	return modus == "client"


func _setze_status(text: String) -> void:
	status_text = text
	status_geaendert.emit(text)
	if modus == "server":
		print("[Server] ", text)


# =================================================================
#  SERVER
# =================================================================

func _starte_server(port: int) -> void:
	modus = "server"
	var peer := WebSocketMultiplayerPeer.new()
	var fehler := peer.create_server(port)
	if fehler != OK:
		_setze_status("Server konnte nicht starten (Port %d belegt?)" % port)
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_server_jemand_kommt)
	multiplayer.peer_disconnected.connect(_server_jemand_geht)
	_setze_status("Server läuft auf Port %d. Warte auf Spieler …" % port)


func _server_jemand_kommt(id: int) -> void:
	if plaetze.size() >= 2:
		status.rpc_id(id, "Das Spiel ist schon voll.")
		multiplayer.multiplayer_peer.disconnect_peer(id)


func _server_jemand_geht(id: int) -> void:
	if not plaetze.has(id):
		return
	var name: String = namen[plaetze[id]]
	plaetze.erase(id)
	server_zustand = null
	server_phase = "warten"
	_setze_status("%s ist weg. Warte auf Spieler (%d/2) …" % [name, plaetze.size()])
	for anderer in plaetze:
		zurueck_zum_warten.rpc_id(anderer, "%s hat das Spiel verlassen.\nWarte auf Mitspieler …" % name)


func _physics_process(delta: float) -> void:
	if modus == "server" and server_phase == "dorf" and server_zustand != null:
		server_zustand.schritt(delta)
		sende_uhr += delta
		if sende_uhr >= SENDE_TAKT:
			sende_uhr = 0.0
			stand.rpc(_stand_von(server_zustand))


func _server_starte_dorf() -> void:
	# Zwei gleiche Namen gehen nicht (Thot würde durcheinanderkommen)
	if namen[0] == namen[1]:
		namen[1] += " 2"
	for i in 2:
		Spiel.spieler[i]["name"] = namen[i]
	server_zustand = ZustandSkript.new()
	server_zustand.ereignis.connect(_server_ereignis)
	server_phase = "dorf"
	_setze_status("Das Spiel beginnt: %s und %s" % [namen[0], namen[1]])
	for id in plaetze:
		starte_dorf.rpc_id(id, namen, plaetze[id])


func _server_ereignis(art: String, daten: Dictionary) -> void:
	if art == "zum_gericht":
		_server_starte_gericht()
		return
	# Den Stand gleich mitschicken, damit die Anzeige zum Ereignis passt
	ereignis.rpc(art, daten, _stand_von(server_zustand))


func _server_starte_gericht() -> void:
	server_phase = "gericht"
	var buch_drehbuch: Array = AblaufSkript.new().erstelle(Spiel.buch, namen)
	var dauer := 0.0
	for schritt in buch_drehbuch:
		dauer += float(schritt["dauer"])
	gericht_ende = Time.get_ticks_msec() / 1000.0 + dauer
	_setze_status("Totengericht (%d Sekunden)" % int(dauer))
	starte_gericht.rpc(buch_drehbuch)


# Der Stand: alles, was die Anzeige wissen muss
func _stand_von(z) -> Dictionary:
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


# --- Nachrichten, die beim Server ankommen ---

@rpc("any_peer", "reliable")
func hallo(name: String) -> void:
	if modus != "server":
		return
	var id := multiplayer.get_remote_sender_id()
	if plaetze.has(id) or plaetze.size() >= 2:
		return
	var platz := 1 if plaetze.values().has(0) else 0
	plaetze[id] = platz
	var sauber := name.strip_edges().left(14)
	namen[platz] = sauber if not sauber.is_empty() else "Spieler %d" % (platz + 1)
	_setze_status("%s ist da (%d/2)" % [namen[platz], plaetze.size()])
	if plaetze.size() < 2:
		status.rpc_id(id, "Hallo %s!\nWarte auf Mitspieler (1/2) …" % namen[platz])
	elif server_phase == "warten":
		_server_starte_dorf()


@rpc("any_peer", "reliable")
func befehl(was: String, wert = null) -> void:
	if modus != "server":
		return
	var id := multiplayer.get_remote_sender_id()
	if not plaetze.has(id):
		return
	if server_phase == "dorf":
		server_zustand.befehl(plaetze[id], was, wert)
	elif server_phase == "gericht" and was == "start" and Time.get_ticks_msec() / 1000.0 >= gericht_ende:
		_server_starte_dorf()   # "Nochmal leben"


@rpc("any_peer", "unreliable_ordered")
func laufen(richtung: Vector2) -> void:
	if modus != "server" or server_phase != "dorf":
		return
	var id := multiplayer.get_remote_sender_id()
	if plaetze.has(id):
		server_zustand.befehl(plaetze[id], "laufen", richtung)


# =================================================================
#  CLIENT
# =================================================================

func _starte_client(adresse: String) -> void:
	modus = "client"
	var peer := WebSocketMultiplayerPeer.new()
	var fehler := peer.create_client(adresse)
	if fehler != OK:
		_setze_status("Verbindung nicht möglich:\n%s" % adresse)
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.connected_to_server.connect(func(): hallo.rpc_id(1, mein_name))
	multiplayer.connection_failed.connect(func(): _setze_status("Keine Verbindung zum Server:\n%s" % adresse))
	multiplayer.server_disconnected.connect(func(): _zurueck("Die Verbindung zum Server ist weg."))
	_setze_status("Verbinde mit dem Server …\n%s" % adresse)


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
func zurueck_zum_warten(text: String) -> void:
	_zurueck(text)


@rpc("authority", "reliable")
func starte_dorf(alle_namen: Array, platz: int) -> void:
	for i in 2:
		Spiel.spieler[i]["name"] = alle_namen[i]
	mein_platz = platz
	letzter_stand = {}
	spiel_zustand = null
	get_tree().change_scene_to_file("res://dorf.tscn")


@rpc("authority", "unreliable_ordered")
func stand(daten: Dictionary) -> void:
	letzter_stand = daten
	if spiel_zustand != null:
		wende_an(spiel_zustand, daten)


@rpc("authority", "reliable")
func ereignis(art: String, daten: Dictionary, aktueller_stand: Dictionary) -> void:
	if spiel_zustand == null:
		return
	wende_an(spiel_zustand, aktueller_stand)
	spiel_zustand.ereignis.emit(art, daten)


@rpc("authority", "reliable")
func starte_gericht(neues_drehbuch: Array) -> void:
	drehbuch = neues_drehbuch
	spiel_zustand = null
	get_tree().change_scene_to_file("res://wiegen.tscn")
