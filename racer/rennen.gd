extends Node3D
# DAS RENNEN: Steuerung, Kameras, alle Autos, Überraschungen und Anzeigen.
# Wie ein Auto fährt, steht in fahrer.gd, die Strecken in strecke.gd, die Landschaft in welt.gd.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Rekordtafel := preload("res://rekordtafel.gd")
const StreckeSkript := preload("res://strecke.gd")
const WeltSkript := preload("res://welt.gd")
const AutoSkript := preload("res://auto.gd")
const FahrerSkript := preload("res://fahrer.gd")
const BotSkript := preload("res://bot.gd")
const Bau := preload("res://bau.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var dinge_vorne := ["oel", "oel", "schutz", "turbo"]             # was der Erste aus der Kiste bekommt
var dinge_hinten := ["turbo", "turbo", "ball", "ball", "schutz"]   # hinten gibt es Besseres
var kamera_hoch := 3.3
var kamera_weg := 7.2         # wie weit die Kamera hinter dem Auto ist
var ball_flug := 0.9          # so lange fliegt der Wasserball
# Tasten: Spieler 1 und 2 an einer Tastatur. Alleine gehen beide.
var tasten := [
	{"gas": KEY_W, "bremse": KEY_S, "links": KEY_A, "rechts": KEY_D, "ding": KEY_E},
	{"gas": KEY_UP, "bremse": KEY_DOWN, "links": KEY_LEFT, "rechts": KEY_RIGHT, "ding": KEY_ENTER}]
# ================================================================

const VORLAUF := 4.0
const M := 0.05

var strecke
var welt
var klasse := 1
var hoechst_klasse := 640.0
var fotos := {}              # kleine Bilder der Fahrzeuge für Tabelle und Siegerehrung: Nummer -> Textur
var weiter_knopf: Button     # wer im Ziel ist, muss nicht auf die Computer warten
var uhr := -VORLAUF          # die eigene Rennuhr (0 = Start)
var bild_uhr := 0.0
var ich := 1
var ich_dabei := true
var runden := 3
var autos := {}              # Nummer -> siehe _neues_auto()
var sichten := []            # {"nr", "kamera", "tasten", "wackel", "ansage", "ansage_uhr", "farbe", "bestzeit"}
var oelflecken := []         # {"p", "von", "ab", "knoten"}
var baelle := []             # {"von", "an", "ab", "knoten", "start"}
var finger := {}             # Nummer -> "links"/"rechts"/"bremse"/"ding"
var hat_touch := false
var melde_uhr := 0.0
var letzte_zahl := 9
var knall_uhr := 0.0
var mess_uhr := 0.0
var mess_bilder := 0
var mess_vorher := 0.0
var motor: AudioStreamPlayer
var reifen: AudioStreamPlayer

var tabelle := []
var tabelle_uhr := 0.0
var ehrung := {}
var pause_offen := false
var liste := ""              # welche Bestenliste: "-1", "-2" oder "-3"
static var antworten := []   # was die Bestenliste zu meinen Rundenzeiten gesagt hat, eine pro Rennen
var hud: Control
var knoepfe: Control


func _ready() -> void:
	var d: Dictionary = Spiel.runde_daten
	ich = Spiel.meine_nr()
	hat_touch = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	runden = d["fahr_runden"]
	klasse = d.get("klasse", 1)
	hoechst_klasse = 640.0 * float(StreckeSkript.KLASSEN[klasse]["tempo"])
	strecke = StreckeSkript.new(d["strecke"], klasse)
	liste = "-%d" % (strecke.nr + 1)
	Bestenliste.hole(liste)
	if d["runde"] == 1:
		antworten.clear()
	ich_dabei = d["spieler"].has(ich)
	welt = WeltSkript.new()
	var nummern: Array = d["spieler"].keys()
	nummern.sort_custom(func(a, b): return _startreihe(a, d["spieler"][a]) < _startreihe(b, d["spieler"][b]))
	_baue_sichten()
	if Spiel.grafik < 0:   # erste Schätzung: Handys und das geteilte Bild fangen ohne Schatten an
		Spiel.grafik = 2 if hat_touch or Spiel.zu_zweit else 3
	welt.baue(strecke, Spiel.grafik >= 3)
	_wende_grafik_an()
	for i in nummern.size():
		_neues_auto(nummern[i], d["spieler"][nummern[i]], i)
	for s in sichten:
		_kamera(s, 1.0, true)

	var ebene := CanvasLayer.new()
	ebene.layer = 2
	add_child(ebene)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_male_hud)
	ebene.add_child(hud)
	knoepfe = Control.new()
	knoepfe.size = Vector2(1280, 720)
	knoepfe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(knoepfe)
	Spiel.turnier_ereignis.connect(_bei_turnier)
	Netz.effekt_da.connect(_effekt)
	Netz.raum_neu.connect(_raum_neu)
	for p in 4:   # jeder Pokal hat seine Musik
		if strecke.nr in StreckeSkript.POKALE[p]["strecken"]:
			Spiel.musik(["musik_rennen", "musik_abenteuer", "musik_grusel", "musik_sterne"][p])
	motor = _dauerton("motor")
	reifen = _dauerton("reifen")
	for nr in Spiel.finger_orte:   # Daumen, die schon auf dem Bildschirm liegen
		finger[nr] = _zone(Spiel.finger_orte[nr])


# Wer mehr Punkte hat, startet weiter hinten. So bleibt es spannend.
func _startreihe(nr: int, s: Dictionary) -> float:
	return s["punkte"] * 1000.0 - (0.0 if Spiel.bots.has(nr) else 1.0) + hash(nr) % 7 * 0.01


# So fein wird die 3D-Welt gemalt. Schrift und Knöpfe bleiben immer scharf.
func _stelle_feinheit(hoechstens: float) -> void:
	var fenster: Array = [get_viewport()] if sichten.size() == 1 else sichten.map(func(s): return s["kamera"].get_viewport())
	var fein := clampf(hoechstens / get_window().size.y, 0.35, 1.0)
	for f in fenster:
		f.scaling_3d_scale = fein


# Ruckelt es? Dann erst die Schatten weg, danach gröber malen. Das merkt man kaum, das Tempo schon.
func _passe_an(delta: float) -> void:
	if uhr < 1.0 or Spiel.pause:
		return
	mess_uhr += delta
	mess_bilder += 1
	if mess_uhr < 2.0:
		return
	var tempo := mess_bilder / mess_uhr
	mess_uhr = 0.0
	mess_bilder = 0
	if mess_vorher > 0.0:   # hat die letzte Stufe etwas gebracht?
		if tempo < mess_vorher * 1.12:   # nein: Der Browser bremst selbst (z.B. Stromsparmodus). Zurück und Schluss.
			Spiel.grafik += 1
			Spiel.grafik_fest = true
			_wende_grafik_an()
		mess_vorher = 0.0
	elif tempo < 42.0 and Spiel.grafik > 0 and not Spiel.grafik_fest:
		mess_vorher = tempo
		Spiel.grafik -= 1
		_wende_grafik_an()


# Spiel.grafik: 3 = alles, 2 = ohne Schatten, 1 = gröber, 0 = ganz grob (bleibt fürs nächste Rennen gemerkt)
func _wende_grafik_an() -> void:
	welt.sonne.shadow_enabled = Spiel.grafik >= 3
	_stelle_feinheit([430.0, 600.0, 800.0, 1000.0][Spiel.grafik])


func _dauerton(name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var klang: AudioStreamWAV = load("res://sounds/%s.wav" % name)
	klang.loop_mode = AudioStreamWAV.LOOP_FORWARD
	klang.loop_begin = 0
	klang.loop_end = int(klang.get_length() * klang.mix_rate)
	p.stream = klang
	p.volume_db = -60.0
	add_child(p)
	if Spiel.toene_an:
		p.play()
	return p


# Ein Bild für alle, oder geteilt: links Spieler 1, rechts Spieler 2
func _baue_sichten() -> void:
	var wer := [ich, 2] if Spiel.zu_zweit else [ich]
	if not Spiel.zu_zweit:
		add_child(welt)
		var k := Camera3D.new()
		add_child(k)
		k.make_current()
		sichten.append(_neue_sicht(ich, k))
		return
	var ebene := CanvasLayer.new()
	add_child(ebene)
	var reihe := HBoxContainer.new()
	reihe.set_anchors_preset(Control.PRESET_FULL_RECT)
	reihe.add_theme_constant_override("separation", 6)
	ebene.add_child(reihe)
	var erste: SubViewport = null
	for nr in wer:
		var rahmen := SubViewportContainer.new()
		rahmen.stretch = true
		rahmen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rahmen.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rahmen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reihe.add_child(rahmen)
		var fenster := SubViewport.new()
		fenster.msaa_3d = Viewport.MSAA_2X
		rahmen.add_child(fenster)
		if erste == null:   # die Welt wohnt im ersten Fenster, das zweite schaut mit hinein
			erste = fenster
			fenster.own_world_3d = true
			fenster.add_child(welt)
		else:
			fenster.world_3d = erste.find_world_3d()
		var k := Camera3D.new()
		fenster.add_child(k)
		k.make_current()
		sichten.append(_neue_sicht(nr, k))


func _neue_sicht(nr: int, kamera: Camera3D) -> Dictionary:
	kamera.far = 650.0
	kamera.near = 0.2
	return {"nr": nr, "kamera": kamera, "wackel": 0.0, "ansage": "", "ansage_uhr": 9.0, "farbe": Color("ffe45c"), "blick": 0.0, "fov": 68.0}


func _neues_auto(nr: int, s: Dictionary, platz: int) -> void:
	var start: Dictionary = strecke.startplatz(platz)
	var knoten = AutoSkript.new()
	welt.add_child(knoten)
	var eigenes: bool = sichten.any(func(x): return x["nr"] == nr) and not Spiel.zu_zweit
	knoten.baue(s["farbe"], s["name"], not eigenes, s.get("wagen", 0))
	var a := {"name": s["name"], "farbe": s["farbe"], "knoten": knoten, "k": null, "bot": null, "pos": start["p"], "winkel": start["winkel"], "v": Vector2.ZERO,
		"tempo": 0.0, "lenk": 0.0, "weg": start["weg"], "z": 0, "gemeldet": false, "letzter_ort": null, "ding_uhr": 0.0, "platz": platz + 1, "start": -start["weg"]}
	fotos[nr] = AutoSkript.foto(self, s["farbe"], s.get("wagen", 0))
	a["hoch"] = strecke.hoehe[start["index"]]
	a["neig"] = 0.0
	a["i"] = start["index"]
	a["b"] = 0
	if nr == ich or Spiel.bots.has(nr) or (Spiel.zu_zweit and nr == 2):
		var k = FahrerSkript.new()
		k.setze_klasse(StreckeSkript.KLASSEN[klasse]["tempo"])
		k.setze(start)
		a["k"] = k
	if Spiel.bots.has(nr):
		a["bot"] = BotSkript.new()
		a["bot"].koennen = Spiel.bots[nr]
	autos[nr] = a


# =================================================================
#  EINGABE
# =================================================================

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		hat_touch = true
		if event.pressed:
			if pause_offen or not ehrung.is_empty():
				return
			var zone := _zone(event.position)
			if zone == "pause":
				_oeffne_pause()
				return
			finger[event.index] = zone
			if zone == "ding" and uhr > 0.0 and ich_dabei:
				_benutze_ding(ich)
		else:
			finger.erase(event.index)
	elif event is InputEventScreenDrag and finger.get(event.index, "") in ["links", "rechts"]:
		finger[event.index] = "links" if event.position.x < _lenk_mitte() else "rechts"
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if pause_offen:
				_schliesse_pause()
			elif ehrung.is_empty():
				_oeffne_pause()
		if weiter_knopf != null and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_E]:
			_nicht_warten()
			return
		for i in 2:
			if (event.keycode == tasten[i]["ding"] or (i == 0 and event.keycode == KEY_SPACE)) and uhr > 0.0:
				var nr: int = 2 if Spiel.zu_zweit and i == 1 else ich
				if autos.has(nr):
					_benutze_ding(nr)
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X and uhr > 0.0:
		var nr := 2 if Spiel.zu_zweit and event.device == 1 else ich
		if autos.has(nr):
			_benutze_ding(nr)


func _lenk_mitte() -> float:
	return 200.0


func _brems_ort() -> Vector2:
	var g := get_viewport().get_visible_rect().size
	return Vector2(g.x - 140.0, g.y - 140.0)


func _ding_ort() -> Vector2:
	var g := get_viewport().get_visible_rect().size
	return Vector2(g.x - 330.0, g.y - 105.0)


func _zone(p: Vector2) -> String:
	var g := get_viewport().get_visible_rect().size
	if p.x > g.x - 130.0 and p.y < 110.0:
		return "pause"
	if p.distance_to(_ding_ort()) < 90.0:
		return "ding"
	if p.x < g.x * 0.45:
		return "links" if p.x < _lenk_mitte() else "rechts"
	return "bremse"


# welche: 0 oder 1 (Spieler an diesem Bildschirm)
func _eingabe(welche: int) -> Dictionary:
	var e := {"lenk": 0.0, "gas": false, "bremse": false}
	for i in 2:
		if Spiel.zu_zweit and i != welche:
			continue
		var t: Dictionary = tasten[i]
		e["lenk"] += float(Input.is_key_pressed(t["rechts"])) - float(Input.is_key_pressed(t["links"]))
		e["gas"] = e["gas"] or Input.is_key_pressed(t["gas"])
		e["bremse"] = e["bremse"] or Input.is_key_pressed(t["bremse"])
	var stick := Input.get_joy_axis(welche, JOY_AXIS_LEFT_X)
	if absf(stick) > 0.2:
		e["lenk"] = stick
	e["gas"] = e["gas"] or Input.is_joy_button_pressed(welche, JOY_BUTTON_A) or Input.get_joy_axis(welche, JOY_AXIS_TRIGGER_RIGHT) > 0.3
	e["bremse"] = e["bremse"] or Input.is_joy_button_pressed(welche, JOY_BUTTON_B) or Input.get_joy_axis(welche, JOY_AXIS_TRIGGER_LEFT) > 0.3
	if welche == 0 and hat_touch:   # auf dem Handy gibt das Auto von alleine Gas
		var f := finger.values()
		e["lenk"] += float("rechts" in f) - float("links" in f)
		e["bremse"] = e["bremse"] or "bremse" in f
		e["gas"] = true
	e["lenk"] = clampf(e["lenk"], -1.0, 1.0)
	return e


# =================================================================
#  ABLAUF
# =================================================================

func _physics_process(delta: float) -> void:
	if Spiel.pause:
		return
	uhr += delta
	_zaehle_an()
	if uhr < 0.0:
		return
	var bester_mensch := -INF
	for nr in autos:
		if autos[nr]["bot"] == null:
			bester_mensch = maxf(bester_mensch, autos[nr]["weg"])
	for nr in autos:
		var a: Dictionary = autos[nr]
		var k = a["k"]
		if k == null:
			continue
		var e := {}
		if a["bot"] != null:
			e = a["bot"].denke(k, strecke, delta, k.weg - bester_mensch)
			a["ding_uhr"] -= delta
			if not k.ding.is_empty() and a["ding_uhr"] < 0.0:
				_benutze_ding(nr)
		else:
			e = _eingabe(1 if Spiel.zu_zweit and nr == 2 else 0)
		k.schritt(delta, e, strecke, uhr, runden)
		if k.pruefe_gefahren(strecke, uhr):
			_schleudert(nr)
		for f in oelflecken:
			if absf(f["h"] - k.hoch) < 2.0 and (f["von"] != nr or uhr - f["ab"] > 1.2) and k.pos.distance_squared_to(f["p"]) < 48.0 * 48.0 and k.schleudere():
				_schleudert(nr)
		_uebernimm(nr)
		_werte_aus(nr)
	_rempeln()
	_fliegende_baelle()
	if Spiel.ist_online() and ich_dabei:
		melde_uhr += delta
		if melde_uhr >= Netz.TAKT:
			melde_uhr = 0.0
			var a: Dictionary = autos[ich]
			Netz.hier_bin_ich.rpc_id(1, PackedFloat32Array([a["weg"], a["pos"].x, a["pos"].y, a["winkel"], a["tempo"], a["lenk"], a["z"] + int(clampf(a["hoch"] + 60.0, 0.0, 250.0) * 4.0) * 256]))   # die Höhe reist im Zustand mit


func _zaehle_an() -> void:
	var zahl := int(ceil(-uhr))
	if zahl != letzte_zahl and zahl >= 0:
		letzte_zahl = zahl
		if zahl > 0 and zahl <= 3:
			Spiel.ton("zaehlen")
		elif zahl == 0:
			Spiel.ton("los")
			Spiel.brumm(80)


func _uebernimm(nr: int) -> void:
	var a: Dictionary = autos[nr]
	var k = a["k"]
	a["pos"] = k.pos
	a["winkel"] = k.winkel
	a["v"] = k.v
	a["tempo"] = k.tempo()
	a["lenk"] = k.lenk
	a["weg"] = k.weg
	a["hoch"] = k.hoch
	a["b"] = k.bahn
	a["i"] = k.punkt
	a["luft"] = k.luft
	a["z"] = (1 if k.turbo > 0 else 0) | (2 if k.driftet else 0) | (4 if k.dreht > 0 else 0) | (8 if k.schutz > 1.5 else 0) | (16 if k.fertig else 0) | (32 if k.gas else 0) | (64 if k.auf_gras else 0) | (128 if k.luft > 0.05 else 0)


func _sicht_von(nr: int) -> Dictionary:
	for s in sichten:
		if s["nr"] == nr:
			return s
	return {}


func _sage_an(s: Dictionary, t: String, farbe := Color("ffe45c")) -> void:
	if not s.is_empty():
		s["ansage"] = t
		s["ansage_uhr"] = 0.0
		s["farbe"] = farbe


func _werte_aus(nr: int) -> void:
	var a: Dictionary = autos[nr]
	var k = a["k"]
	var s := _sicht_von(nr)
	var meins := not s.is_empty()
	for was in k.ereignisse:
		match was:
			"kiste":
				k.ding = (dinge_vorne if a["platz"] <= ceili(autos.size() / 3.0) else dinge_hinten).pick_random()
				if autos.size() == 1:
					k.ding = "turbo"
				a["ding_uhr"] = randf_range(0.8, 5.0)
				if meins:
					Spiel.ton("kiste")
			"turbo", "driftturbo":
				if meins:
					Spiel.ton("turbo", 1.0 if was == "turbo" else 1.3)
					if was == "driftturbo":
						_sage_an(s, "Super-Drift!", Color("5ff0ff"))
			"sprung":
				if meins:
					Spiel.ton("sprung")
			"landung":
				if meins:
					s["wackel"] = 0.14
					Spiel.ton("rempler", 0.75)
					if k.flugzeit > 0.45 and k.turbo > 0.0:
						_sage_an(s, "Super-Sprung!", Color("9dff8a"))
			"sturz":
				if meins:
					_sage_an(s, "Hoppla!", Color("ff9a4a"))
					Spiel.ton("sturz")
					Spiel.brumm(150)
			"gerettet":
				if meins:
					Spiel.ton("schutz")
			"bande":
				if meins:
					s["wackel"] = 0.35
					Spiel.ton("rumms")
					Spiel.brumm(80)
			"runde":
				if meins:
					_sage_an(s, "Runde %d!" % (k.weiteste + 1))
					Spiel.ton("runde")
					_pruefe_rekord(s, k)
			"letzte":
				if meins:
					_sage_an(s, "LETZTE RUNDE!", Color("ff6a4a"))
					Spiel.ton("letzte")
					if sichten.size() == 1:
						Spiel.musik_tempo(1.12)
					_pruefe_rekord(s, k)
			"ziel":
				if meins:
					_sage_an(s, "ZIEL! Platz %d" % a["platz"], Color("8fff6a"))
					Spiel.ton("ziel")
					_pruefe_rekord(s, k)
				_melde_fertig(nr)   # erst nach der Rekordprüfung, sonst steht meine Zeit schon in der Liste


func _melde_fertig(nr: int) -> void:
	var a: Dictionary = autos[nr]
	if a["gemeldet"]:
		return
	a["gemeldet"] = true
	var k = a["k"]
	var zeit: float = uhr - (a["start"] - 90.0) / hoechst_klasse   # wer weiter hinten starten musste, bekommt das gutgeschrieben
	if Spiel.ist_online():
		Netz.melde.rpc_id(1, "fertig", {"zeit": zeit, "beste": k.beste_runde})
	else:
		Spiel.turnier.spieler[nr]["x"] = k.weg
		Spiel.turnier.fertig(nr, zeit, k.beste_runde)
	if a["bot"] == null and k.beste_runde < 600.0 and klasse == StreckeSkript.REKORD_KLASSE:   # schnellste Runde in die Bestenliste
		var punkte := int(k.beste_runde * 100.0)
		Bestenliste.melde(Spiel.mein_name if nr == ich else a["name"], punkte, _rekord_da.bind(punkte, strecke.name) if nr == ich else Callable(), liste)


static func _rekord_da(antwort: Dictionary, punkte: int, wo: String) -> void:
	if antwort.has("platz"):
		antworten.append({"antwort": antwort, "punkte": punkte, "wo": wo})


# Eine Runde ist geschafft: War das schneller als der Streckenrekord?
func _pruefe_rekord(s: Dictionary, k) -> void:
	if klasse == StreckeSkript.REKORD_KLASSE and not s.has("rekord") and Bestenliste.schlaegt_rekord(int(k.beste_runde * 100.0), liste):
		s["rekord"] = true
		_sage_an(s, "STRECKENREKORD!", Color("ffd21f"))
		Spiel.ton("sieg")
		Spiel.brumm(200)


func _rempeln() -> void:
	knall_uhr -= get_physics_process_delta_time()
	for nr in autos:
		var a: Dictionary = autos[nr]
		if a["k"] == null or a["k"].fertig:
			continue
		for anderer in autos:
			if anderer != nr and not autos[anderer]["z"] & 16 and absf(autos[anderer]["hoch"] - a["hoch"]) < 1.6 and a["k"].stuerzt <= 0.0 and a["k"].remple(autos[anderer]["pos"], autos[anderer]["v"]):
				var s := _sicht_von(nr)
				if not s.is_empty() and knall_uhr <= 0.0:
					knall_uhr = 0.35
					s["wackel"] = 0.18
					Spiel.ton("rempler", randf_range(0.9, 1.15))


# ---------- Überraschungen ----------

func _benutze_ding(nr: int) -> void:
	var a: Dictionary = autos[nr]
	var k = a["k"]
	if k == null or k.ding.is_empty() or k.dreht > 0.0 or k.fertig or k.stuerzt > 0.0:
		return
	var was: String = k.ding
	k.ding = ""
	match was:
		"turbo":
			k.gib_turbo(k.turbo_dauer)
			if not _sicht_von(nr).is_empty():
				Spiel.ton("turbo")
		"schutz":
			k.schutz = 6.0
			if not _sicht_von(nr).is_empty():
				Spiel.ton("schutz")
		"oel":
			var p: Vector2 = k.pos - Vector2.from_angle(k.winkel) * 75.0
			_sende_effekt(nr, "oel", {"x": p.x, "y": p.y, "h": k.hoch - k.luft})
		"ball":
			var ziel := _direkt_vor(nr)
			if ziel != 0:
				_sende_effekt(nr, "ball", {"an": ziel})
			else:
				k.gib_turbo(1.0)   # niemand vorne: dann eben selber schneller


func _direkt_vor(nr: int) -> int:
	var wer := 0
	var naechster := INF
	for a in autos:
		var vor: float = autos[a]["weg"] - autos[nr]["weg"]
		if a != nr and vor > 0.0 and vor < naechster and not autos[a]["z"] & 16:
			naechster = vor
			wer = a
	return wer


func _sende_effekt(von: int, art: String, daten: Dictionary) -> void:
	_effekt(von, art, daten)
	if Spiel.ist_online():
		Netz.melde.rpc_id(1, art, daten)


# Etwas ist passiert: bei mir, bei einem Computer oder (übers Netz) bei jemand anderem
func _effekt(von: int, art: String, daten: Dictionary) -> void:
	if not is_inside_tree():
		return
	match art:
		"oel":
			var p := Vector2(float(daten.get("x", 0)), float(daten.get("y", 0)))
			var h := float(daten.get("h", 0.0))
			var b = Bau.new()
			for k in 3:
				b.saeule(Vector3(k * 0.9 - 0.9, 0.0, sin(k * 2.0) * 0.5), 1.25 - k * 0.2, 1.2 - k * 0.2, 0.03, Color("2a1f3a"), 12)
			b.saeule(Vector3(-0.2, 0.03, -0.2), 0.5, 0.5, 0.01, Color("8a6ad0"), 10)
			oelflecken.append({"p": p, "h": h, "von": von, "ab": uhr, "knoten": Bau.knoten(b.fertig(), welt, welt.ort(p, h + 0.09))})
			if oelflecken.size() > 14:
				oelflecken.pop_front()["knoten"].queue_free()
			if _nah(p):
				Spiel.ton("platsch")
		"ball":
			var an: int = int(daten.get("an", 0))
			if not autos.has(an) or not autos.has(von):
				return
			var b = Bau.new()
			b.kugel(Vector3.ZERO, Vector3(0.75, 0.75, 0.75), Color("4fc3ff"), 7, 10, 0.05)
			b.kugel(Vector3(0.2, 0.35, 0.2), Vector3(0.28, 0.25, 0.28), Color("e4f8ff"), 4, 6)
			baelle.append({"von": von, "an": an, "ab": uhr, "start": autos[von]["pos"], "start_h": autos[von]["hoch"], "knoten": Bau.knoten(b.fertig(), welt, welt.ort(autos[von]["pos"], autos[von]["hoch"] + 1.5))})
			var s := _sicht_von(an)
			if not s.is_empty():
				_sage_an(s, "ACHTUNG, WASSERBALL!", Color("4fc3ff"))
				Spiel.ton("alarm")
			elif _nah(autos[von]["pos"]):
				Spiel.ton("wurf")
		"treffer":   # bei jemand anderem hat etwas getroffen
			if autos.has(von) and _nah(autos[von]["pos"]):
				Spiel.ton("quietsch")


func _nah(p: Vector2) -> bool:
	return sichten.any(func(s): return autos.has(s["nr"]) and autos[s["nr"]]["pos"].distance_to(p) < 900.0)


func _fliegende_baelle() -> void:
	for b in baelle.duplicate():
		var t: float = (uhr - b["ab"]) / ball_flug
		if t < 1.0 and autos.has(b["an"]):
			var p: Vector2 = b["start"].lerp(autos[b["an"]]["pos"], t)
			b["knoten"].position = welt.ort(p, lerpf(b["start_h"], autos[b["an"]]["hoch"], t) + 1.2 + sin(t * PI) * 5.0)
			b["knoten"].rotation.z += 0.3
			continue
		baelle.erase(b)
		b["knoten"].queue_free()
		if autos.has(b["an"]):
			var k = autos[b["an"]]["k"]
			if _nah(autos[b["an"]]["pos"]):
				Spiel.ton("platsch")
			if k != null and k.schleudere():
				_schleudert(b["an"])


func _schleudert(nr: int) -> void:
	var s := _sicht_von(nr)
	if not s.is_empty():
		s["wackel"] = 0.4
		Spiel.ton("quietsch")
		Spiel.brumm(200)
	elif _nah(autos[nr]["pos"]):
		Spiel.ton("quietsch", 1.2)
	if Spiel.ist_online():
		Netz.melde.rpc_id(1, "treffer", {})


# =================================================================
#  JEDES BILD
# =================================================================

func _process(delta: float) -> void:
	bild_uhr += delta
	_passe_an(delta)
	if not tabelle.is_empty():
		tabelle_uhr += delta
	var reihe := autos.keys()
	reihe.sort_custom(func(a, b): return autos[a]["weg"] > autos[b]["weg"])
	for i in reihe.size():
		if not autos[reihe[i]]["z"] & 16:
			autos[reihe[i]]["platz"] = i + 1
	for nr in autos:
		var a: Dictionary = autos[nr]
		if a["k"] == null:
			_folge_netz(a, nr, delta)
		var n = a["knoten"]
		n.position = welt.ort(a["pos"], a["hoch"])
		# Bergauf hebt sich die Schnauze, im Flug auch ein bisschen
		var steil: float = strecke.steigung(a["b"], a["i"]) * strecke.bahnen[a["b"]].richtung[a["i"]].dot(Vector2.from_angle(a["winkel"]))
		a["neig"] = lerpf(a["neig"], atan(steil) if not a["z"] & 128 else 0.12, 1.0 - exp(-9.0 * delta))
		n.basis = Basis(Vector3.UP, -a["winkel"]) * Basis(Vector3.BACK, a["neig"])
		var z: int = a["z"]
		n.bewege(delta, {"tempo": a["tempo"], "lenk": a["lenk"], "turbo": z & 1 != 0, "driftet": z & 2 != 0, "dreht": z & 4 != 0, "schutz": z & 8 != 0, "gras": z & 64 != 0, "gas": z & 32 != 0})
	# Kisten, die ich gerade geholt habe, sind für mich kurz weg
	var mk = autos[ich]["k"] if ich_dabei else null
	for i in welt.kisten.size():
		welt.kisten[i].visible = mk == null or Spiel.zu_zweit or not mk.kiste_weg(i, uhr)
	welt.bewege_gefahren(uhr)
	for s in sichten:
		s["ansage_uhr"] += delta
		_kamera(s, delta)
	if welt.luft != null:
		welt.luft.position = sichten[0]["kamera"].position - sichten[0]["kamera"].global_basis.z * 14.0
	_pruefe_weiter()
	_motorton(delta)
	hud.size = get_viewport().get_visible_rect().size
	knoepfe.position = (hud.size - Vector2(1280, 720)) / 2.0
	hud.queue_redraw()


# Die anderen kommen 15 Mal pro Sekunde übers Netz. Dazwischen fahren sie weiter und gleiten weich.
func _folge_netz(a: Dictionary, nr: int, delta: float) -> void:
	var neu = Netz.orte.get(nr)
	if neu != null and (a["letzter_ort"] == null or neu != a["letzter_ort"]):
		a["letzter_ort"] = neu
		a["weg"] = neu[0]
		a["ziel_pos"] = Vector2(neu[1], neu[2])
		a["ziel_winkel"] = neu[3]
		a["tempo"] = neu[4]
		a["lenk"] = neu[5]
		a["z"] = int(neu[6]) & 255
		a["ziel_hoch"] = (int(neu[6]) >> 8) / 4.0 - 60.0
	if not a.has("ziel_pos"):
		return
	a["v"] = Vector2.from_angle(a["ziel_winkel"]) * a["tempo"]
	a["ziel_pos"] += a["v"] * delta
	a["pos"] = a["ziel_pos"] if a["pos"].distance_to(a["ziel_pos"]) > 500.0 else a["pos"].lerp(a["ziel_pos"], 1.0 - exp(-12.0 * delta))
	a["winkel"] = lerp_angle(a["winkel"], a["ziel_winkel"], 1.0 - exp(-12.0 * delta))
	a["hoch"] = lerpf(a["hoch"], a["ziel_hoch"], 1.0 - exp(-14.0 * delta))
	var wo: Vector2i = strecke.finde(a["pos"], a["b"], a["i"])
	a["b"] = wo.x
	a["i"] = wo.y


func _kamera(s: Dictionary, delta: float, sofort := false) -> void:
	var nr: int = s["nr"]
	if not autos.has(nr) or (autos[nr]["z"] & 16 and tabelle.is_empty() and uhr > 0.0 and s["ansage_uhr"] > 2.5):
		# Zuschauen: der Beste, der noch fährt
		var bester := -INF
		for a in autos:
			if not autos[a]["z"] & 16 and autos[a]["weg"] > bester:
				bester = autos[a]["weg"]
				nr = a
	if not autos.has(nr):
		return
	var a: Dictionary = autos[nr]
	var k: Camera3D = s["kamera"]
	var weich := 1.0 if sofort else 1.0 - exp(-6.5 * delta)
	# Im Drift schaut die Kamera ein bisschen in die Kurve
	s["blick"] = lerp_angle(s["blick"], a["winkel"], weich)
	var r := Vector2.from_angle(s["blick"])
	var schnell := clampf(a["tempo"] / hoechst_klasse, 0.0, 1.5)
	var hinten := kamera_weg + schnell * 1.1
	var hoch := kamera_hoch
	if uhr < -1.0 and tabelle.is_empty():   # vor dem Start einmal um das Auto herum
		var t := clampf((-uhr - 1.0) / (VORLAUF - 1.0), 0.0, 1.0)
		r = r.rotated(t * t * 2.6)
		hoch += t * 2.0
	# Die Höhe folgt weicher, sonst hüpft das Bild auf jeder Kuppe
	s["hoch"] = lerpf(s.get("hoch", a["hoch"]), maxf(a["hoch"], strecke.bahnen[a["b"]].hoehe[a["i"]] - 1.5), 1.0 if sofort else 1.0 - exp(-7.0 * delta))
	var p: Vector3 = welt.ort(a["pos"], s["hoch"])
	var bergab: float = clampf(-a["neig"] * 6.0, -0.5, 1.6)   # bergab etwas höher, damit man sieht, was kommt
	k.position = p - Vector3(r.x, 0, r.y) * hinten + Vector3(0, hoch + maxf(bergab, 0.0) + maxf(a["neig"], 0.0) * -2.0, 0)
	var boden_kamera: float = strecke.hoehe_bei(Vector2(k.position.x, k.position.z) / M, a["b"], a["i"]) + 1.3
	k.position.y = maxf(k.position.y, boden_kamera)
	s["wackel"] = maxf(s["wackel"] - delta, 0.0)
	var w: float = s["wackel"] + (0.03 if a["z"] & 1 else 0.0)
	k.position += Vector3(randf_range(-w, w), randf_range(-w, w), randf_range(-w, w))
	k.look_at(p + Vector3(r.x, 0, r.y) * 4.5 + Vector3(0, 1.0 + clampf(a["neig"], -0.3, 0.3) * 5.0, 0))
	s["fov"] = lerpf(s["fov"], 66.0 + schnell * 9.0 + (12.0 if a["z"] & 1 else 0.0), 1.0 - exp(-5.0 * delta))
	k.fov = s["fov"] if sichten.size() == 1 else s["fov"] * 1.05


func _motorton(delta: float) -> void:
	if not Spiel.toene_an or not autos.has(ich) or Spiel.pause or not tabelle.is_empty():
		motor.volume_db = move_toward(motor.volume_db, -60.0, delta * 120.0)
		reifen.volume_db = -60.0
		return
	if not motor.playing:
		motor.play()
		reifen.play()
	var a: Dictionary = autos[ich]
	var schnell := clampf(absf(a["tempo"]) / hoechst_klasse, 0.0, 1.6)
	motor.pitch_scale = lerpf(motor.pitch_scale, 0.55 + schnell * 1.15 + (0.2 if a["z"] & 1 else 0.0), 1.0 - exp(-8.0 * delta))
	motor.volume_db = -19.0 + schnell * 3.0
	reifen.volume_db = move_toward(reifen.volume_db, -15.0 if a["z"] & (2 | 4) else -60.0, delta * 260.0)


# =================================================================
#  ANZEIGEN
# =================================================================

func _male_hud() -> void:
	var g := hud.size
	if tabelle.is_empty() and ehrung.is_empty():
		for i in sichten.size():
			var b := g.x / sichten.size()
			_male_sicht(sichten[i], Rect2(i * b, 0, b, g.y))
		if sichten.size() > 1:
			hud.draw_rect(Rect2(g.x / 2.0 - 3, 0, 6, g.y), Color("1c1a24"))
		_male_karte(g)
		if hat_touch and ich_dabei and sichten.size() == 1:
			_male_touch(g)
	if ehrung.is_empty():
		var m := Vector2(g.x - 64, 58) if sichten.size() == 1 else Vector2(g.x / 2.0, g.y - 48)
		hud.draw_circle(m, 34, Color(0.1, 0.08, 0.2, 0.6))
		for dx in [-12.0, 4.0]:
			hud.draw_rect(Rect2(m + Vector2(dx, -15), Vector2(8, 30)), Color.WHITE)
	if not ehrung.is_empty():
		_male_ehrung(g)
	elif not tabelle.is_empty():
		_male_tabelle(g)
	if pause_offen:
		hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.08, 0.06, 0.18, 0.75))
		Maler.text(hud, Vector2(g.x / 2.0, g.y / 2.0 - 230.0), "Pause" if not Spiel.ist_online() else "Menü", 76, Color("ffe45c"), 700)


func _male_sicht(s: Dictionary, r: Rect2) -> void:
	var m := r.get_center()
	if autos.has(s["nr"]):
		var a: Dictionary = autos[s["nr"]]
		var k = a["k"]
		var platz: int = a["platz"]
		var ecke := r.position + (Vector2(122, 0) if r.position.x > 0.0 else Vector2.ZERO)   # rechts neben der Karte
		if a["z"] & 1:   # Turbo: die Luft saust vorbei
			for i in 16:
				var w := i * TAU / 16.0 + floorf(bild_uhr * 14.0) * 0.7
				var v := Vector2.from_angle(w)
				hud.draw_line(m + v * r.size.y * 0.52, m + v * r.size.y * 0.8, Color(1, 1, 1, 0.35), 4.0)
		Maler.text(hud, ecke + Vector2(26, 84), "%d." % platz, 84, [Color("ffd21f"), Color("e4ecff"), Color("ffa04f")][platz - 1] if platz <= 3 else Color.WHITE)
		Maler.text(hud, ecke + Vector2(30 + (72 if platz < 10 else 118), 82), "von %d" % autos.size(), 24)
		if k != null:
			Maler.text(hud, ecke + Vector2(28, 124), "Runde %d/%d" % [clampi(k.weiteste + 1, 1, runden), runden], 30, Color("ffe45c"))
			Maler.text(hud, ecke + Vector2(28, 156), Spiel.zeit_text(maxf(uhr, 0.0)), 24)
			if k.beste_runde < 999.0:
				Maler.text(hud, ecke + Vector2(28, 184), "Beste: " + Spiel.zeit_text(k.beste_runde), 20, Color("8fff6a"))
			Maler.text(hud, ecke + Vector2(28, 210), Bestenliste.rekord_text(liste) if klasse == StreckeSkript.REKORD_KLASSE else StreckeSkript.KLASSEN[klasse]["name"], 20, Color("ffd21f"))
			if not k.fertig:
				_male_tacho(Vector2(m.x, r.end.y - 34), a, k)
			if not k.fertig and not (hat_touch and sichten.size() == 1):
				_male_ding_feld(Vector2(r.end.x - 84, r.end.y - 84), 58.0, k.ding, "E" if s["nr"] == ich else "Enter")
			if k.falsch_herum > 1.0 and not k.fertig:
				Maler.text(hud, Vector2(m.x, r.size.y * 0.32), "Falsche Richtung!", 56, Color("ff5a4a") if fmod(bild_uhr, 0.4) < 0.2 else Color.WHITE, r.size.x)
	elif sichten.size() == 1:
		Maler.text(hud, Vector2(m.x, 150), "Du schaust zu. Beim nächsten Rennen bist du dabei!", 36, Color("ffe45c"), r.size.x)
	# Countdown und Ansagen
	var o := Vector2(m.x, r.size.y * 0.42)
	if uhr < 0.0:
		var zahl := int(ceil(-uhr))
		if zahl > 3:
			Maler.text(hud, o, strecke.name, 88 if sichten.size() == 1 else 62, Color("ffe45c"), r.size.x)
			Maler.text(hud, o + Vector2(0, 62), "%s, Rennen %d von %d, %d Runden" % [StreckeSkript.KLASSEN[klasse]["name"], Spiel.runde_daten["runde"], Spiel.runde_daten["runden"], runden], 34, Color.WHITE, r.size.x)
			var rekord: Dictionary = Bestenliste.rekord(liste)
			if not rekord.is_empty() and klasse == StreckeSkript.REKORD_KLASSE:
				Maler.text(hud, o + Vector2(0, 112), "Streckenrekord: %s von %s" % [Bestenliste.zeige(rekord["punkte"]), rekord["name"]], 28, Color("ffd21f"), r.size.x)
		else:   # Ampel
			hud.draw_style_box(UI.kasten(Color("1c1a24"), 26, Color.WHITE, 4), Rect2(o + Vector2(-170, -70), Vector2(340, 120)))
			for i in 3:
				var an := i < 4 - zahl
				hud.draw_circle(o + Vector2(-105 + i * 105, -10), 42, Color("ff3a2a") if an else Color("3a3444"))
				if an:
					hud.draw_circle(o + Vector2(-115 + i * 105, -22), 11, Color(1, 0.8, 0.75, 0.8))
	elif uhr < 1.0:
		hud.draw_style_box(UI.kasten(Color("1c1a24"), 26, Color.WHITE, 4), Rect2(o + Vector2(-170, -70), Vector2(340, 120)))
		for i in 3:
			hud.draw_circle(o + Vector2(-105 + i * 105, -10), 42, Color("4fe05a"))
		Maler.text(hud, o + Vector2(0, 130), "LOS!", int(90 + 40 * uhr), Color("8fff6a"), r.size.x)
	elif s["ansage_uhr"] < 1.8:
		var t: float = s["ansage_uhr"]
		Maler.text(hud, o - Vector2(0, 60), s["ansage"], int((70 if sichten.size() == 1 else 46) * minf(0.6 + t * 4.0, 1.0)), Color(s["farbe"], minf((1.8 - t) * 3.0, 1.0)), r.size.x)


func _male_tacho(m: Vector2, a: Dictionary, k) -> void:
	var b := 260.0
	var schnell := clampf(absf(a["tempo"]) / (hoechst_klasse * 1.42), 0.0, 1.0)
	hud.draw_style_box(UI.kasten(Color(0.1, 0.08, 0.2, 0.65), 14, Color(1, 1, 1, 0.5), 2), Rect2(m - Vector2(b / 2.0, 12), Vector2(b, 24)))
	hud.draw_rect(Rect2(m - Vector2(b / 2.0 - 5, 7), Vector2((b - 10) * schnell, 14)), Color("ff7a1f") if a["z"] & 1 else Color("5fd0ff"))
	if k.driftet:   # wie viel Turbo der Drift schon bringt
		hud.draw_rect(Rect2(m - Vector2(b / 2.0 - 5, 24), Vector2((b - 10) * clampf(k.drift_zeit / 1.5, 0.0, 1.0), 8)), Color("ffe45c") if k.drift_zeit > 0.75 else Color(1, 1, 1, 0.6))
	Maler.text(hud, m + Vector2(0, -22 - (14 if k.driftet else 0)), "%d km/h" % int(absf(a["tempo"]) * 0.3), 22, Color.WHITE, b)


# Kleine Karte: die ganze Strecke und wo alle sind
func _male_karte(g: Vector2) -> void:
	var b := 220.0
	var o := Vector2(g.x - b - 118, 14) if sichten.size() == 1 else Vector2(g.x / 2.0 - b / 2.0, 10)
	var f: float = b / strecke.groesse.x
	hud.draw_style_box(UI.kasten(Color(0.1, 0.08, 0.2, 0.62), 14, Color(1, 1, 1, 0.5), 2), Rect2(o, Vector2(b, strecke.groesse.y * f)))
	var linie := PackedVector2Array()
	for i in range(0, strecke.mitte.size(), 6):
		linie.append(o + strecke.mitte[i] * f)
	linie.append(linie[0])
	for k in range(1, strecke.bahnen.size()):   # die Abzweige
		var ast := PackedVector2Array()
		for p in range(0, strecke.bahnen[k].mitte.size(), 4):
			ast.append(o + strecke.bahnen[k].mitte[p] * f)
		hud.draw_polyline(ast, Color(0.6, 0.95, 1.0, 0.85), 4.0, true)
	hud.draw_polyline(linie, Color(1, 1, 1, 0.9), 5.0, true)
	hud.draw_circle(linie[0], 5, Color("ffe45c"))
	for nr in autos:
		var p: Vector2 = o + autos[nr]["pos"] * f
		var meins := not _sicht_von(nr).is_empty()
		hud.draw_circle(p, 7.5 if meins else 5.5, Color.WHITE if meins else Color("1c1a24"))
		hud.draw_circle(p, 5.5 if meins else 4.0, AutoSkript.FARBEN[posmod(autos[nr]["farbe"], 10)])


func _male_ding_feld(m: Vector2, r: float, was: String, taste: String) -> void:
	var puls := 1.0 + (0.08 * sin(bild_uhr * 9.0) if not was.is_empty() else 0.0)
	hud.draw_circle(m, r * puls, Color("a35cff") if not was.is_empty() else Color(0.1, 0.08, 0.2, 0.45))
	hud.draw_arc(m, r * puls, 0, TAU, 40, Color.WHITE if not was.is_empty() else Color(1, 1, 1, 0.4), 6)
	if not was.is_empty():
		Maler.ding(hud, m, r / 34.0, was)
		if not hat_touch:
			Maler.text(hud, m + Vector2(0, r + 22), taste, 24, Color.WHITE, 120)


func _male_touch(g: Vector2) -> void:
	for seite in ["links", "rechts"]:
		var m := Vector2(110.0 if seite == "links" else 290.0, g.y - 115.0)
		var an: bool = seite in finger.values()
		hud.draw_circle(m, 82, Color(1, 1, 1, 0.55 if an else 0.25))
		hud.draw_arc(m, 82, 0, TAU, 40, Color(1, 1, 1, 0.7), 4)
		var d := -1.0 if seite == "links" else 1.0
		hud.draw_colored_polygon(PackedVector2Array([m + Vector2(d * 42, 0), m + Vector2(-d * 24, -40), m + Vector2(-d * 24, 40)]), Color(1, 1, 1, 0.95))
	var s := _brems_ort()
	var k = autos[ich]["k"]
	hud.draw_circle(s, 104, Color(Color("ff4f3a"), 0.85 if "bremse" in finger.values() else 0.5))
	hud.draw_arc(s, 104, 0, TAU, 48, Color(1, 1, 1, 0.9), 6)
	Maler.text(hud, s + Vector2(0, -2), "Bremse", 34, Color.WHITE, 200)
	Maler.text(hud, s + Vector2(0, 32), "+ lenken = Drift", 18, Color("ffe45c"), 200)
	_male_ding_feld(_ding_ort(), 64.0, k.ding, "")
	if uhr < 1.5 and Spiel.runde_daten["runde"] == 1:
		Maler.text(hud, Vector2(200, g.y - 214), "lenken", 32, Color.WHITE, 260)
		Maler.text(hud, _ding_ort() - Vector2(0, 84), "Überraschung", 24, Color.WHITE, 260)
		Maler.text(hud, Vector2(g.x / 2.0, g.y - 78), "Gas gibt das Auto von alleine", 26, Color("ffe45c"), 700)


func _male_tabelle(g: Vector2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.08, 0.06, 0.18, minf(tabelle_uhr * 2.0, 0.76)))
	var hoch := minf(56.0, 540.0 / tabelle.size())
	var oben := (g.y - hoch * tabelle.size()) / 2.0 + 24.0
	Maler.text(hud, Vector2(g.x / 2.0, oben - 40.0), "%s, Rennen %d" % [strecke.name, Spiel.runde_daten["runde"]], 50, Color("ffe45c"), g.x)
	if not antworten.is_empty() and antworten[-1]["wo"] == strecke.name:
		var b: Dictionary = antworten[-1]["antwort"]
		Maler.text(hud, Vector2(g.x / 2.0, g.y - 24), ("Neue Bestzeit! Platz %d in der Bestenliste" if b["verbessert"] else "Bestenliste: Platz %d") % b["platz"], 28, Color("8fff6a"), g.x)
	var links := g.x / 2.0 - 520.0
	for i in tabelle.size():
		var t: Dictionary = tabelle[i]
		var da := clampf(tabelle_uhr * 4.0 - (tabelle.size() - 1 - i) * 0.4, 0.0, 1.0)
		if da <= 0.0:
			continue
		var o := Vector2(links + (1.0 - da) * 500.0, oben + i * hoch)
		var farbe: Color = AutoSkript.FARBEN[posmod(t["farbe"], 10)]
		var meins := not _sicht_von(t["nr"]).is_empty()
		hud.draw_style_box(UI.kasten(Color(farbe.darkened(0.45), 0.94), 16, Color("ffe45c") if meins else Color(1, 1, 1, 0.3), 4 if meins else 2), Rect2(o, Vector2(1040, hoch - 6)))
		var y := o.y + hoch / 2.0 + 8.0
		Maler.text(hud, Vector2(o.x + 22, y), "%d." % (i + 1), 32)
		_male_foto(t["nr"], Vector2(o.x + 122, y - 12), hoch * 1.02, farbe)
		Maler.text(hud, Vector2(o.x + 180, y), t["name"], 30)
		Maler.text(hud, Vector2(o.x + 480, y), Spiel.zeit_text(t["zeit"]) if t["zeit"] > 0.0 else "nicht im Ziel", 26, Color(1, 1, 1, 0.92))
		if t["beste"] > 0.0 and t["beste"] < 999.0:
			Maler.text(hud, Vector2(o.x + 640, y), "Runde " + Spiel.zeit_text(t["beste"]), 20, Color(0.7, 1, 0.6, 0.9))
		Maler.text(hud, Vector2(o.x + 850, y), "+%d" % t["plus"], 30, Color("9dff8a"))
		Maler.text(hud, Vector2(o.x + 950, y), str(t["punkte"]), 34, Color("ffe45c"))


# Das Fahrzeug von der Seite, m = Mitte
func _male_foto(nr: int, m: Vector2, hoch: float, farbe: Color) -> void:
	if fotos.has(nr):
		var k := Vector2(hoch * 220.0 / 150.0, hoch)
		hud.draw_texture_rect(fotos[nr], Rect2(m - k / 2.0, k), false)
	else:   # jemand, der erst später dazugekommen ist
		Maler.auto(hud, m + Vector2(0, 4), hoch / 60.0, farbe)


func _male_ehrung(g: Vector2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.12, 0.1, 0.32, 0.93))
	for i in 40:
		var o := Vector2(fposmod(i * 197.0 + sin(bild_uhr + i) * 30.0, g.x), fposmod(bild_uhr * (90.0 + i * 5.0) + i * 83.0, g.y + 40.0) - 20.0)
		hud.draw_rect(Rect2(o, Vector2(12, 4.0 + 8.0 * absf(sin(bild_uhr * 5.0 + i)))), AutoSkript.FARBEN[i % 10])
	var beste: Array = ehrung["reihe"]
	var titel: String = "%s gewinnt den %s!" % [beste[0]["name"], StreckeSkript.POKALE[Spiel.pokal_nr]["name"] if Spiel.pokal_nr >= 0 and not Spiel.ist_online() else "Pokal"]
	Maler.text(hud, Vector2(g.x / 2.0, 96), titel, Maler.passend(titel, 66, g.x - 120.0), Color("ffe45c"), g.x)
	var stufen := [[0.0, 210.0], [-250.0, 145.0], [250.0, 100.0]]
	var unten := g.y / 2.0 + 175.0
	var mitte := g.x / 2.0 - (190.0 if beste.size() > 3 else 0.0)
	if ehrung.has("neu"):
		Maler.text(hud, Vector2(mitte, unten + 48), ehrung["neu"], 40, Color("9dff8a") if fmod(bild_uhr, 0.8) < 0.5 else Color.WHITE, 800)
	Maler.pokal(hud, Vector2(mitte, unten - 372 + sin(bild_uhr * 3.0) * 6.0), 1.0)
	for i in mini(beste.size(), 3):
		var o := Vector2(mitte + stufen[i][0], unten - stufen[i][1])
		hud.draw_rect(Rect2(o.x - 115, o.y, 230, stufen[i][1]), [Color("ffc21f"), Color("c9d3e6"), Color("e8955a")][i])
		hud.draw_rect(Rect2(o.x - 115, o.y, 230, 12), Color(1, 1, 1, 0.6))
		_male_foto(beste[i]["nr"], o - Vector2(0, 50 - i * 5 + absf(sin(bild_uhr * 5.0 + i)) * 8.0), 122.0 - i * 13.0, AutoSkript.FARBEN[posmod(beste[i]["farbe"], 10)])
		Maler.text(hud, o + Vector2(0, 48), beste[i]["name"], 29, Color.WHITE, 226)
		Maler.text(hud, o + Vector2(0, 86), "%d Punkte" % beste[i]["punkte"], 26, Color("3a2a6a"), 226, Color.WHITE)
	for i in range(3, beste.size()):
		var o := Vector2(mitte + 420.0, 190.0 + (i - 3) * 52.0)
		_male_foto(beste[i]["nr"], o + Vector2(16, -2), 50.0, AutoSkript.FARBEN[posmod(beste[i]["farbe"], 10)])
		Maler.text(hud, o + Vector2(62, 10), "%d. %s  %d" % [i + 1, beste[i]["name"], beste[i]["punkte"]], 26)


# =================================================================
#  TURNIER, PAUSE, SIEGEREHRUNG
# =================================================================

func _bei_turnier(art: String, daten: Dictionary) -> void:
	if not is_inside_tree():
		return
	if art == "ergebnis":
		tabelle = daten["tabelle"]
		tabelle_uhr = 0.0
		_leere_knoepfe()
		weiter_knopf = null
		pause_offen = false
		for i in tabelle.size():
			if tabelle[i]["nr"] == ich:
				Spiel.merke_rennen(strecke.nr, klasse, i + 1, tabelle[i]["beste"])
		Spiel.ton("sieg" if not tabelle.is_empty() and not _sicht_von(tabelle[0]["nr"]).is_empty() else "ziel")
	elif art == "ehrung":
		var reihe := []
		for nr in daten["spieler"]:
			var s: Dictionary = daten["spieler"][nr]
			reihe.append({"nr": nr, "name": s["name"], "farbe": s["farbe"], "punkte": s["punkte"]})
		reihe.sort_custom(func(a, b): return a["punkte"] > b["punkte"])
		_schliesse_pause()
		ehrung = {"reihe": reihe}
		for i in reihe.size():
			if reihe[i]["nr"] == ich and Spiel.pokal_nr >= 0 and not Spiel.ist_online():
				var war_zu: Array = range(4).filter(func(p): return not Spiel.pokal_offen(p))
				var spiegel_zu := not Spiel.klasse_offen(3)
				Spiel.merke_pokal(Spiel.pokal_nr, klasse, i + 1)
				for p in war_zu:
					if Spiel.pokal_offen(p):
						ehrung["neu"] = "%s freigeschaltet!" % StreckeSkript.POKALE[p]["name"]
				if spiegel_zu and Spiel.klasse_offen(3):
					ehrung["neu"] = "Spiegel-Klasse freigeschaltet!"
		Spiel.ton("sieg")
		_ehrung_knoepfe()
		get_tree().create_timer(3.5).timeout.connect(_zeige_rekorde)


# Die Rekord-Tafel: vom ganzen Pokal die Strecke, auf der ich am weitesten vorne stehe
func _zeige_rekorde() -> void:
	if antworten.is_empty() or not is_inside_tree() or ehrung.is_empty():
		return
	var wert := func(b): return b["antwort"]["platz"] - (1000 if b["antwort"]["verbessert"] else 0)
	antworten.sort_custom(func(a, b): return wert.call(a) < wert.call(b))
	Rekordtafel.oeffne(knoepfe, antworten[0]["antwort"], Spiel.mein_name, antworten[0]["punkte"], antworten[0]["wo"])


# Im Ziel? Dann muss niemand auf die Computer warten
func _pruefe_weiter() -> void:
	if weiter_knopf != null or Spiel.ist_online() or not tabelle.is_empty() or not ehrung.is_empty() or pause_offen:
		return
	for s in sichten:
		if autos[s["nr"]]["k"] == null or not autos[s["nr"]]["k"].fertig or s["ansage_uhr"] < 0.9:
			return
	weiter_knopf = UI.knopf(knoepfe, "Weiter", Rect2(440, 560, 400, 100), Color("ff4f3a"), 48, _nicht_warten)


# Wie lange hätten die anderen noch gebraucht? Aus ihrem bisherigen Tempo hochgerechnet
func _nicht_warten() -> void:
	var zeiten := {}
	for nr in autos:
		var a: Dictionary = autos[nr]
		if a["gemeldet"]:
			continue
		var fehlt: float = strecke.laenge * runden - a["weg"]
		zeiten[nr] = uhr + maxf(fehlt, 0.0) / clampf(a["weg"] / maxf(uhr, 1.0), 200.0, 900.0)
		a["gemeldet"] = true
	Spiel.turnier.beende_rennen(zeiten)


func _leere_knoepfe() -> void:
	for k in knoepfe.get_children():
		k.queue_free()


func _ehrung_knoepfe() -> void:
	_leere_knoepfe()
	if Spiel.ist_online():
		if Netz.bin_chef():
			UI.knopf(knoepfe, "Zur Lobby", Rect2(300, 606, 300, 92), Color("2f8fe0"), 38, func(): Netz.wuensche("lobby"))
			UI.knopf(knoepfe, "Nochmal!", Rect2(630, 606, 350, 92), Color("ff4f3a"), 46, func(): Netz.wuensche("start"))
		else:
			UI.knopf(knoepfe, "Raus", Rect2(990, 610, 220, 84), Color("2f8fe0"), 34, _raus)
			UI.schild(knoepfe, "Gleich geht es weiter ...", Rect2(240, 606, 720, 92), 40)
	else:
		UI.knopf(knoepfe, "Zum Start", Rect2(300, 606, 300, 92), Color("2f8fe0"), 38, _raus)
		UI.knopf(knoepfe, "Nochmal!", Rect2(630, 606, 350, 92), Color("ff4f3a"), 46, func(): Spiel.turnier.start())


func _raum_neu() -> void:
	if Netz.raum.is_empty() or not is_inside_tree():
		return
	for nr in autos.keys():
		if nr != ich and not Netz.raum["spieler"].has(nr):
			autos[nr]["knoten"].queue_free()
			autos.erase(nr)
	if not ehrung.is_empty():
		_ehrung_knoepfe()


func _oeffne_pause() -> void:
	if pause_offen:
		return
	if weiter_knopf != null:
		weiter_knopf.queue_free()
		weiter_knopf = null
	pause_offen = true
	finger.clear()
	if not Spiel.ist_online():
		Spiel.pause = true
	UI.knopf(knoepfe, "Weiter", Rect2(440, 200, 400, 104), Color("ff4f3a"), 46, _schliesse_pause)
	var m := UI.knopf(knoepfe, "", Rect2(440, 326, 192, 96), Color("5a4fd0"), 28, func(): Spiel.setze_musik(not Spiel.musik_an))
	var t := UI.knopf(knoepfe, "", Rect2(648, 326, 192, 96), Color("5a4fd0"), 28, func(): Spiel.setze_toene(not Spiel.toene_an))
	var beschrifte := func():
		m.text = "Musik an" if Spiel.musik_an else "Musik aus"
		t.text = "Töne an" if Spiel.toene_an else "Töne aus"
	m.pressed.connect(beschrifte)
	t.pressed.connect(beschrifte)
	beschrifte.call()
	UI.knopf(knoepfe, "Raus hier", Rect2(440, 444, 400, 96), Color("2f8fe0"), 40, _raus)


func _schliesse_pause() -> void:
	if pause_offen:
		pause_offen = false
		Spiel.pause = false
		_leere_knoepfe()


func _raus() -> void:
	Spiel.pause = false
	if Spiel.ist_online():
		Netz.trenne()
	else:
		Spiel.beende_alleine()
	get_tree().change_scene_to_file("res://menu.tscn")
