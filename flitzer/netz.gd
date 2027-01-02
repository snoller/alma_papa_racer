extends Node
# NETZWERK (Autoload namens "Netz")
#
# Der Server (Godot ohne Grafik) hat für jeden RAUM eine Partie (partie.gd). Nur die Partie kennt die
# Spielregeln, hier geht es nur darum, wer in welchem Raum ist und wer welche Nachricht bekommt.
# Darum kann diese Datei für neue Spiele fast unverändert kopiert werden: nur die Werte hier oben anpassen.
#
# Starten:  Godot --headless --path flitzer -- --server [--port 9087] [--nur-lokal]
# Testen:   Godot --path flitzer -- --server-adresse ws://localhost:9087 [--raum 1234]

const SPIEL_NAME := "Sternenflitzer"
const PORT := 9087
const WEB_PFAD := "/netz/port9087"     # im Browser: wss://<diese Seite>/netz/port9087
const HEIMAT := "wss://totenreich.no-net.de/netz/port9087"
const SEITE := "https://totenreich.no-net.de/spiele/flitzer/"
# -----------------------------------------------------------------------------------------------

const PartieSkript := preload("res://partie.gd")
const MAX_RAEUME := 30
const TAKT := 1.0 / 15.0             # so oft wird gemeldet, was sich bewegt
const LEER_BEHALTEN := 90.0          # so lange wartet ein leerer Raum auf Rückkehrer

signal raum_neu                      # im Raum hat sich etwas geändert
signal fehler_da(text: String)

var ist_server := false

# --- Server ---
# Raum: {"code", "partie", "leute": {id: kennung}, "gemerkt": {kennung: ...}, "chef", "leer"}
var raeume := {}
var raum_von := {}
var _takt_uhr := 0.0
var _bremse := {}                    # gegen zu viele Meldungen: id -> Guthaben

# --- Handy ---
var raum := {}                       # {"code", "chef", "phase", "spieler", ...}; leer = in keinem Raum
var bewegung := PackedFloat32Array() # das Neueste, was sich bewegt
var letzter_raum := ""               # nach einem Abbruch: hierhin kann man zurück
var letzter_fehler := ""
var _anfrage := {}
var _verbindet_seit := -1.0


func _ready() -> void:
	multiplayer.server_relay = false
	multiplayer.peer_disconnected.connect(_jemand_geht)
	multiplayer.connected_to_server.connect(_verbunden)
	multiplayer.connection_failed.connect(func(): _abbruch("Keine Verbindung zum Server."))
	multiplayer.server_disconnected.connect(func(): _abbruch("Die Verbindung ist abgerissen."))
	var args := OS.get_cmdline_user_args()
	if "--server" in args:
		_starte_server(int(_wert("--port", str(PORT))), "127.0.0.1" if "--nur-lokal" in args else "*")


func _wert(schalter: String, standard: String) -> String:
	var args := OS.get_cmdline_user_args()
	var stelle := args.find(schalter)
	return args[stelle + 1] if stelle >= 0 and stelle + 1 < args.size() else standard


func adresse() -> String:
	if OS.has_feature("web"):
		var sicher: bool = JavaScriptBridge.eval("location.protocol") == "https:"
		return "%s://%s%s" % ["wss" if sicher else "ws", JavaScriptBridge.eval("location.host"), WEB_PFAD]
	return _wert("--server-adresse", HEIMAT)


# Raum-Code aus dem Einladungslink (…/flitzer/?raum=1234)
func eingeladen_nach() -> String:
	var code := _wert("--raum", "")
	if OS.has_feature("web"):
		code = str(JavaScriptBridge.eval("(new URLSearchParams(location.search)).get('raum') || ''"))
	return code if code.length() == 4 and code.is_valid_int() else ""


# =================================================================
#  SERVER
# =================================================================

func _starte_server(port: int, nur_von: String) -> void:
	ist_server = true
	Engine.max_fps = 60
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_server(port, nur_von) != OK:
		print("[Server] Port %d ist belegt." % port)
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = peer
	print("[Server] %s läuft auf Port %d." % [SPIEL_NAME, port])


func _process(delta: float) -> void:
	if ist_server:
		_server_schritt(delta)
	elif _verbindet_seit >= 0.0:
		_verbindet_seit += delta
		if _verbindet_seit > 8.0:
			_abbruch("Der Server antwortet nicht.\nLade die Seite bitte einmal neu.")


func _server_schritt(delta: float) -> void:
	for id in _bremse:
		_bremse[id] = minf(_bremse[id] + delta * 15.0, 30.0)
	_takt_uhr += delta
	var senden := _takt_uhr >= TAKT
	if senden:
		_takt_uhr = 0.0
	for code in raeume.keys():
		var r: Dictionary = raeume[code]
		if r["leute"].is_empty():
			r["leer"] += delta
			if r["leer"] > LEER_BEHALTEN:
				raeume.erase(code)
				print("[Server] Raum %s geschlossen (%d offen)" % [code, raeume.size()])
			continue
		r["partie"].schritt(delta)
		if senden:
			for id in r["leute"]:
				var z: PackedFloat32Array = r["partie"].schnell(id)
				if not z.is_empty():
					bewegt.rpc_id(id, z)


func _neuer_raum() -> Dictionary:
	var code := ""
	while code.is_empty() or raeume.has(code):
		code = "%04d" % randi_range(1000, 9999)
	var p = PartieSkript.new()
	var r := {"code": code, "partie": p, "leute": {}, "gemerkt": {}, "chef": 0, "leer": 0.0}
	p.sende.connect(_partie_meldet.bind(code))
	raeume[code] = r
	print("[Server] Neuer Raum %s (%d offen)" % [code, raeume.size()])
	return r


func _partie_meldet(an: int, art: String, daten: Dictionary, code: String) -> void:
	for id in raeume[code]["leute"]:
		if an == 0 or an == id:
			nachricht.rpc_id(id, art, daten)


func _raum_an_alle(r: Dictionary) -> void:
	var info: Dictionary = r["partie"].info()
	info["code"] = r["code"]
	info["chef"] = r["chef"]
	for id in r["leute"]:
		raum_info.rpc_id(id, info)


func _jemand_geht(id: int) -> void:
	_bremse.erase(id)
	if not ist_server or not raum_von.has(id):
		return
	var r: Dictionary = raeume[raum_von[id]]
	raum_von.erase(id)
	var kennung: String = r["leute"][id]
	r["leute"].erase(id)
	r["gemerkt"][kennung] = r["partie"].weg(id)
	r["leer"] = 0.0
	if r["chef"] == id and not r["leute"].is_empty():
		r["chef"] = r["leute"].keys()[0]
	if r["leute"].is_empty():
		r["partie"].zur_lobby()
	_raum_an_alle(r)


func _absender_raum() -> Dictionary:
	var id := multiplayer.get_remote_sender_id()
	if not ist_server or not raum_von.has(id) or _bremse.get(id, 0.0) < 1.0:
		return {}
	_bremse[id] -= 1.0
	return raeume[raum_von[id]]


# --- Nachrichten an den Server ---

# code leer = neuen Raum aufmachen
@rpc("any_peer", "reliable")
func hallo(name: String, farbe: int, kennung: String, code: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not ist_server or raum_von.has(id):
		return
	if code.is_empty() and raeume.size() >= MAX_RAEUME:
		fehler.rpc_id(id, "Der Server ist gerade voll.\nVersuch es später nochmal.")
		return
	if not code.is_empty() and not raeume.has(code):
		fehler.rpc_id(id, "Den Raum %s gibt es nicht.\nStimmt der Code?" % code.left(4))
		return
	var r: Dictionary = _neuer_raum() if code.is_empty() else raeume[code]
	var p = r["partie"]
	if r["leute"].size() >= p.HOECHSTENS:
		fehler.rpc_id(id, "Der Raum ist voll (%d Leute)." % p.HOECHSTENS)
		return
	var sauber := saubere(name, 12)
	if sauber.is_empty():
		sauber = "Gast"
	var alle_namen := []
	for s in p.spieler.values():
		alle_namen.append(s["name"])
	var eindeutig := sauber
	var n := 2
	while eindeutig in alle_namen:
		eindeutig = "%s %d" % [sauber, n]
		n += 1
	kennung = kennung.left(32)
	raum_von[id] = r["code"]
	_bremse[id] = 30.0
	r["leute"][id] = kennung
	if r["leute"].size() == 1:
		r["chef"] = id
	raum_info.rpc_id(id, {"code": r["code"], "chef": r["chef"], "phase": p.phase, "schwer": p.schwer, "spieler": {}})
	p.dazu(id, eindeutig, posmod(farbe, 10), r["gemerkt"].get(kennung))
	print("[Server] Raum %s: jetzt %d Leute" % [r["code"], r["leute"].size()])
	_raum_an_alle(r)


# Nur druckbare Zeichen, höchstens so lang
static func saubere(text: String, laenge: int) -> String:
	var aus := ""
	for z in text.strip_edges().left(laenge):
		if z.unicode_at(0) >= 32:
			aus += z
	return aus


# Wünsche in der Lobby, z.B. "start"
@rpc("any_peer", "reliable")
func wunsch(was: String, wert: int) -> void:
	var r := _absender_raum()
	if r.is_empty():
		return
	var id := multiplayer.get_remote_sender_id()
	r["partie"].wunsch(id, was, wert, id == r["chef"])
	_raum_an_alle(r)


# Etwas, das man im Spiel tut
@rpc("any_peer", "reliable")
func befehl(art: String, daten: Dictionary) -> void:
	var r := _absender_raum()
	if not r.is_empty() and daten.size() <= 4:
		r["partie"].befehl(multiplayer.get_remote_sender_id(), art, daten)


# Wo mein Schiff ist: ganz oft, darf auch mal verloren gehen
@rpc("any_peer", "unreliable_ordered")
func standort(wo: PackedFloat32Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if ist_server and raum_von.has(id):
		raeume[raum_von[id]]["partie"].standort(id, wo)


# =================================================================
#  HANDY
# =================================================================

func verbinde(code: String) -> void:
	trenne()
	_anfrage = {"code": code}
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_client(adresse()) != OK:
		_abbruch("Keine Verbindung zum Server.")
		return
	multiplayer.multiplayer_peer = peer
	_verbindet_seit = 0.0


func _verbunden() -> void:
	hallo.rpc_id(1, Spiel.mein_name, Spiel.meine_farbe, Spiel.kennung, _anfrage["code"])
	wunsch.rpc_id(1, "schiff", Spiel.mein_schiff)


func trenne() -> void:
	if multiplayer.multiplayer_peer is WebSocketMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	raum = {}
	bewegung = PackedFloat32Array()
	_verbindet_seit = -1.0


func _abbruch(text: String) -> void:
	if ist_server:
		return
	var war_im_raum: String = raum.get("code", "")
	trenne()
	if not war_im_raum.is_empty():
		letzter_raum = war_im_raum
		letzter_fehler = text
		get_tree().change_scene_to_file("res://menu.tscn")
	else:
		fehler_da.emit(text)


func wuensche(was: String, wert := 0) -> void:
	if not raum.is_empty():
		wunsch.rpc_id(1, was, wert)


func bin_chef() -> bool:
	return raum.get("chef", 0) == multiplayer.get_unique_id()


# --- Nachrichten vom Server ---

@rpc("authority", "reliable")
func raum_info(info: Dictionary) -> void:
	_verbindet_seit = -1.0
	raum = info
	raum_neu.emit()


@rpc("authority", "reliable")
func fehler(text: String) -> void:
	trenne()
	fehler_da.emit(text)


@rpc("authority", "reliable")
func nachricht(art: String, daten: Dictionary) -> void:
	Spiel.bei_nachricht(art, daten)


@rpc("authority", "unreliable_ordered")
func bewegt(z: PackedFloat32Array) -> void:
	bewegung = z
