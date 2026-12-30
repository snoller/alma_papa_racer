extends Node
# NETZWERK (Autoload namens "Netz")
#
# Der Server (Godot ohne Grafik) hat für jeden RAUM ein Turnier (turnier.gd). Er bestimmt, wann eine
# Runde startet, wer gewonnen hat und wie viele Punkte es gibt.
# Wie sich die EIGENE Figur bewegt, rechnet jedes Handy selbst aus und meldet dem Server nur,
# wo sie gerade ist. So reagiert das Spiel sofort, auch wenn das Netz mal langsam ist.
#
# Starten:  Godot --headless --path racer -- --server [--port 9086] [--nur-lokal]
# Testen:   Godot --path racer -- --server-adresse ws://localhost:9086 [--raum 1234]

const TurnierSkript := preload("res://turnier.gd")
const PORT := 9086
const WEB_PFAD := "/netz/port9086"    # im Browser: wss://<diese Seite>/netz/port9086
const HEIMAT := "wss://totenreich.no-net.de/netz/port9086"
const HOECHSTENS := 10               # Spieler pro Raum
const MAX_RAEUME := 30
const TAKT := 1.0 / 15.0             # so oft wird gemeldet, wo alle sind
const LEER_BEHALTEN := 90.0          # so lange wartet ein leerer Raum auf Rückkehrer

signal raum_neu                      # im Raum hat sich etwas geändert
signal fehler_da(text: String)
signal effekt_da(von: int, art: String, daten: Dictionary)

var ist_server := false

# --- Server ---
# Raum: {"code", "turnier", "leute": {id: kennung}, "gemerkt": {kennung: punkte}, "chef", "leer", "orte"}
var raeume := {}
var raum_von := {}
var _takt_uhr := 0.0
var _bremse := {}                    # gegen zu viele Meldungen: id -> Guthaben

# --- Handy ---
var raum := {}                       # {"code", "chef", "phase", "runden", "spieler"}; leer = in keinem Raum
var orte := {}                       # wo die anderen sind: Nummer -> [weg, x, y, winkel, tempo, lenkung, zustand]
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


# Raum-Code aus dem Einladungslink (…/racer/?raum=1234)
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
	print("[Server] Alma & Papa Racer läuft auf Port %d." % port)


func _process(delta: float) -> void:
	if ist_server:
		_server_schritt(delta)
	elif _verbindet_seit >= 0.0:
		_verbindet_seit += delta
		if _verbindet_seit > 8.0:
			_abbruch("Der Server antwortet nicht.\nLade die Seite bitte einmal neu.")


func _server_schritt(delta: float) -> void:
	for id in _bremse:
		_bremse[id] = minf(_bremse[id] + delta * 8.0, 20.0)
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
		r["turnier"].schritt(delta)
		if senden and r["turnier"].phase == "rennen" and not r["orte"].is_empty():
			for id in r["leute"]:
				stand.rpc_id(id, r["orte"])


func _neuer_raum() -> Dictionary:
	var code := ""
	while code.is_empty() or raeume.has(code):
		code = "%04d" % randi_range(1000, 9999)
	var t = TurnierSkript.new()
	var r := {"code": code, "turnier": t, "leute": {}, "gemerkt": {}, "chef": 0, "leer": 0.0, "orte": {}}
	t.ereignis.connect(_turnier_meldet.bind(code))
	raeume[code] = r
	print("[Server] Neuer Raum %s (%d offen)" % [code, raeume.size()])
	return r


func _turnier_meldet(art: String, daten: Dictionary, code: String) -> void:
	var r: Dictionary = raeume[code]
	if art == "runde":
		r["orte"] = {}
		if daten["runde"] == 1:
			r["gemerkt"].clear()
	for id in r["leute"]:
		turnier.rpc_id(id, art, daten)
	_raum_an_alle(r)


func _raum_an_alle(r: Dictionary) -> void:
	var t = r["turnier"]
	var info := {"code": r["code"], "chef": r["chef"], "phase": t.phase, "runden": t.runden, "strecke": t.strecke_wunsch, "klasse": t.klasse, "spieler": t.liste()}
	for id in r["leute"]:
		raum_info.rpc_id(id, info)


func _jemand_geht(id: int) -> void:
	_bremse.erase(id)
	if not ist_server or not raum_von.has(id):
		return
	var r: Dictionary = raeume[raum_von[id]]
	raum_von.erase(id)
	var t = r["turnier"]
	r["gemerkt"][r["leute"][id]] = t.spieler[id]["punkte"]
	r["leute"].erase(id)
	r["orte"].erase(id)
	t.weg(id)
	r["leer"] = 0.0
	if r["chef"] == id and not r["leute"].is_empty():
		r["chef"] = r["leute"].keys()[0]
	if r["leute"].is_empty():
		t.zur_lobby()
	_raum_an_alle(r)


func _absender_raum() -> Dictionary:
	var id := multiplayer.get_remote_sender_id()
	return raeume[raum_von[id]] if ist_server and raum_von.has(id) else {}


# Farbe, die noch keiner im Raum hat
func _freie_farbe(t, wunsch: int, ausser := -1) -> int:
	var vergeben := []
	for nr in t.spieler:
		if nr != ausser:
			vergeben.append(t.spieler[nr]["farbe"])
	for i in 10:
		var f := posmod(wunsch + i, 10)
		if not f in vergeben:
			return f
	return posmod(wunsch, 10)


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
	var t = r["turnier"]
	if r["leute"].size() >= HOECHSTENS:
		fehler.rpc_id(id, "Der Raum ist voll (10 Autos).")
		return
	var sauber := ""
	for z in name.strip_edges().left(12):
		if z.unicode_at(0) >= 32:
			sauber += z
	if sauber.is_empty():
		sauber = "Raser"
	var alle_namen := []
	for s in t.spieler.values():
		alle_namen.append(s["name"])
	var eindeutig := sauber
	var n := 2
	while eindeutig in alle_namen:
		eindeutig = "%s %d" % [sauber, n]
		n += 1
	kennung = kennung.left(32)
	raum_von[id] = r["code"]
	_bremse[id] = 20.0
	r["leute"][id] = kennung
	t.dazu(id, eindeutig, _freie_farbe(t, farbe), r["gemerkt"].get(kennung, 0))
	if r["leute"].size() == 1:
		r["chef"] = id
	print("[Server] Raum %s: jetzt %d Spieler" % [r["code"], r["leute"].size()])
	_raum_an_alle(r)


# Wünsche in der Lobby: "start", "runden", "farbe", "wagen", "lobby"
@rpc("any_peer", "reliable")
func wunsch(was: String, wert: int) -> void:
	var r := _absender_raum()
	if r.is_empty():
		return
	var id := multiplayer.get_remote_sender_id()
	var t = r["turnier"]
	match was:
		"farbe":
			t.spieler[id]["farbe"] = _freie_farbe(t, wert, id)
		"wagen":
			t.spieler[id]["wagen"] = clampi(wert, 0, 99)
		"runden":
			if id == r["chef"] and t.phase == "lobby":
				t.runden = clampi(wert, 1, 9)
		"strecke":
			if id == r["chef"] and t.phase == "lobby":
				t.strecke_wunsch = clampi(wert, -1, t.Strecke.STRECKEN.size() - 1)
		"klasse":
			if id == r["chef"] and t.phase == "lobby":
				t.klasse = clampi(wert, 0, 3)
		"start":
			if id == r["chef"]:
				t.start()
				return
		"lobby":
			if id == r["chef"] and t.phase == "ehrung":
				t.zur_lobby()
				return
	_raum_an_alle(r)


@rpc("any_peer", "unreliable_ordered")
func hier_bin_ich(z: PackedFloat32Array) -> void:
	var r := _absender_raum()
	if r.is_empty() or z.size() != 7:
		return
	for wert in z:
		if not is_finite(wert):
			return
	var id := multiplayer.get_remote_sender_id()
	r["orte"][id] = z
	r["turnier"].spieler[id]["x"] = z[0]


@rpc("any_peer", "reliable")
func melde(art: String, daten: Dictionary) -> void:
	var r := _absender_raum()
	var id := multiplayer.get_remote_sender_id()
	if r.is_empty() or _bremse.get(id, 0.0) < 1.0:
		return
	_bremse[id] -= 1.0
	if art == "fertig":
		r["turnier"].fertig(id, float(daten.get("zeit", -1.0)), float(daten.get("beste", -1.0)))
	elif art in ["oel", "ball", "treffer"] and daten.size() <= 3:
		for anderer in r["leute"]:
			if anderer != id:
				effekt.rpc_id(anderer, id, art, daten)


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
	wunsch.rpc_id(1, "wagen", Spiel.mein_wagen)


func trenne() -> void:
	if multiplayer.multiplayer_peer is WebSocketMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	raum = {}
	orte = {}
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


var letzter_raum := ""     # nach einem Abbruch: hierhin kann man zurück
var letzter_fehler := ""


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
func turnier(art: String, daten: Dictionary) -> void:
	if art == "runde":
		orte = {}
	Spiel.bei_turnier(art, daten)


@rpc("authority", "unreliable_ordered")
func stand(neu: Dictionary) -> void:
	orte = neu


@rpc("authority", "reliable")
func effekt(von: int, art: String, daten: Dictionary) -> void:
	effekt_da.emit(von, art, daten)
