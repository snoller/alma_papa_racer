extends Node2D
# DAS SPIEL: Hier fliegt das eigene Schiff, schießt, sammelt Kapseln und weicht aus.
# Welche Gegner wann kommen, steht in level.gd. Punkte und Leben zählt partie.gd.
# Jedes Gerät rechnet sein eigenes Schiff und die Kugeln der Gegner selbst aus. So reagiert alles sofort.

const Schiffe := preload("res://schiffe.gd")
const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Kino := preload("res://kino.gd")
const Bilder := preload("res://bilder.gd")
const LevelSkript := preload("res://level.gd")
const Partie := preload("res://partie.gd")
const Rekordtafel := preload("res://rekordtafel.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const TEMPO := [330.0, 420.0, 510.0, 600.0, 680.0]   # so schnell ist das Schiff, je nach Extra
const FEUERPAUSE := 0.135        # Sekunden zwischen zwei Schüssen
const LASERPAUSE := 0.30
const RAKETENPAUSE := 0.85
const TREFFER_KREIS := 9.0       # nur die Mitte vom Schiff ist verwundbar, das ist fair
const KUGEL_TEMPO := 235.0       # so schnell fliegen Kugeln der Gegner
const LEISTE := ["Tempo", "Rakete", "Doppel", "Laser", "Begleiter", "Schild"]
# ================================================================

var bilder
var level
var level_nr := 0
var schwer := 1
var uhr := 0.0
var bild_uhr := 0.0
var g := Vector2(1280, 720)
var rand := Vector2.ZERO         # das Spielfeld (1280 x 720) liegt in der Mitte
var himmel: SubViewport

# Mein Schiff
var ich_dabei := true
var pos := Vector2(200, 360)
var ziel := Vector2(200, 360)
var neig := 0.0
var lebt := true
var leben := 3
var tot_uhr := 0.0
var sicher := 3.0                # so lange noch unverwundbar
var spur := []                   # wo ich war: dort fliegen die Begleiter
var w := {"tempo": 0, "rakete": 0, "doppel": 0, "laser": 0, "begleiter": 0, "schild": 0}
var leiste := 0                  # welches Extra ist dran? 0 = keins
var _feuer := 0.0
var _rakete := 0.0
var lose := []                   # Begleiter, die nach einem Absturz herumtreiben: [Ort, Uhr]

var schuesse := []               # [Ort, Richtung, Art, Schaden, getroffen, fremd, Platz]   Art: 0 Schuss, 1 Laser, 2 Rakete
var kugeln := []                 # [Ort, Richtung, Art]   Art: 0 Kugel, 1 Ring (kann man abschießen)
var kapseln := []                # [Ort, blau, Uhr]
var teile := []                  # Funken und Explosionen
var sprueche := []

var aktiv := []                  # Gegner, die gerade da sind
var wo := {}                     # Gegner -> Ort in diesem Bild
var naechster := 0
var tot := {}
var schaden := {}
var blinkt := {}                 # Gegner, die gerade getroffen wurden
var _melden := {}                # mein Schaden, der noch nicht beim Server ist
var _melde_uhr := 0.0
var _wo_uhr := 0.0
var _schussnr := {}              # Gegner -> wie oft er schon geschossen hat
var boss_weg := -1.0

var andere := {}                 # Platz -> {"pos", "ziel", "name", ...}
var stand := {}
var leute := 1
var wackeln := 0.0
var ansage := ""
var ansage2 := ""
var ansage_uhr := 9.0
var warnung := false
var rekord_gebrochen := false
var letzte_zahl := 9

var hinter: Node2D
var landschaft: Node2D
var welt: Node2D
var hud: Control
var knoepfe: Control
var pause_offen := false
var tabelle := []
var tabelle_uhr := 0.0

var hat_touch := false
var finger := {}                 # Finger -> "schiff" oder "nehmen"


func _ready() -> void:
	hat_touch = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	bilder = Bilder.new()
	add_child(bilder)
	hinter = Node2D.new()
	hinter.draw.connect(_male_hinten)
	add_child(hinter)
	var sterne := Node2D.new()
	sterne.material = Bilder.klebstoff()
	sterne.draw.connect(_male_sterne.bind(sterne))
	add_child(sterne)
	landschaft = Node2D.new()
	landschaft.draw.connect(_male_landschaft)
	add_child(landschaft)
	welt = Node2D.new()
	welt.material = Bilder.klebstoff()
	welt.draw.connect(_male_welt)
	add_child(welt)
	var ebene := CanvasLayer.new()
	add_child(ebene)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_male_hud)
	ebene.add_child(hud)
	knoepfe = Control.new()
	knoepfe.size = Vector2(1280, 720)
	knoepfe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(knoepfe)
	Bestenliste.hole()
	Spiel.nachricht_da.connect(_nachricht)
	Netz.raum_neu.connect(func():
		if is_inside_tree() and not tabelle.is_empty():
			_ergebnis_knoepfe())
	_neues_level(Spiel.spiel_daten)
	if stand.is_empty():
		_nimm_stand(Spiel.spiel_daten["spieler"])


func _neues_level(d: Dictionary) -> void:
	level_nr = d["level"]
	schwer = d["schwer"]
	leute = d["leute"]
	uhr = d["uhr"]
	level = LevelSkript.new(level_nr % 3, int(level_nr / 3.0))
	level.hart = Partie.SCHWER[schwer]["hart"]
	aktiv.clear()
	naechster = 0
	tot.clear()
	for id in d["tot"]:
		tot[id] = true
	schaden = d["schaden"].duplicate()
	_schussnr.clear()
	_melden.clear()
	kugeln.clear()
	kapseln.clear()
	boss_weg = -1.0
	warnung = false
	sicher = 4.0
	ansage = ""
	Spiel.musik("musik_%d" % (level.nr + 1))
	_male_himmel_neu()


func _nimm_stand(l: Dictionary) -> void:
	stand = l
	var da := {}
	for nr in l:
		var s: Dictionary = l[nr]
		bilder.setze_schiff(s["platz"], s.get("schiff", 0), s["farbe"])
		if nr == Spiel.meine_nr():
			leben = s.get("leben", leben)
			continue
		if s.get("dabei", true) and s.get("leben", 1) > 0:
			da[s["platz"]] = true
			if not andere.has(s["platz"]):
				andere[s["platz"]] = {"pos": Vector2(120, 360), "ziel": Vector2(120, 360), "name": s["name"], "zustand": 0, "waffen": 0, "spur": [], "feuer": 0.0, "rakete": 0.0, "neig": 0.0}
	for p in andere.keys():
		if not da.has(p):
			andere.erase(p)


# =================================================================
#  NACHRICHTEN VON DER PARTIE
# =================================================================

func _nachricht(art: String, d: Dictionary) -> void:
	if not is_inside_tree():
		return
	match art:
		"stand":
			_nimm_stand(d["spieler"])
		"schaden":
			for id in d["s"]:
				schaden[id] = maxf(schaden.get(id, 0.0), d["s"][id])
		"tot":
			_gegner_weg(d["id"], d["kapsel"], d["nr"] == Spiel.meine_nr(), d["punkte"])
		"hin":
			if d["nr"] != Spiel.meine_nr():
				for n in stand:
					if n == d["nr"] and andere.has(stand[n]["platz"]):
						_explosion(andere[stand[n]["platz"]]["pos"], 1.6)
						_sage_an("%s ist abgestürzt!" % stand[n]["name"], "" if d["leben"] > 0 else "Beim nächsten Level geht es weiter.")
						Spiel.ton("knall_gross")
			else:
				leben = d["leben"]
		"boss_weg":
			boss_weg = 0.0
			kugeln.clear()
			Spiel.musik("")
			Spiel.ton("boss_weg")
			Spiel.brumm(400)
			wackeln = 24.0
		"level":
			_neues_level(d)
			if leben > 0 and not lebt and tot_uhr > 2.0:
				_neu_starten()
		"ergebnis":
			_schliesse_pause()
			tabelle = d["tabelle"]
			tabelle_uhr = 0.0
			Spiel.musik("musik_menu")
			for t in tabelle:
				if t["nr"] == Spiel.meine_nr():
					Bestenliste.melde(Spiel.mein_name, t["punkte"], _rekord_da.bind(t["punkte"]))
			get_tree().create_timer(2.5).timeout.connect(_ergebnis_knoepfe)


func _rekord_da(antwort: Dictionary, punkte: int) -> void:
	if antwort.has("platz") and is_inside_tree():
		get_tree().create_timer(maxf(4.0 - tabelle_uhr, 0.5)).timeout.connect(func():
			if is_inside_tree() and not tabelle.is_empty():
				Rekordtafel.oeffne(knoepfe, antwort, Spiel.mein_name, punkte))


# Ein Gegner ist kaputt (von mir oder jemand anderem)
func _gegner_weg(id: int, kapsel: bool, von_mir: bool, punkte: int) -> void:
	var e: Dictionary = level.gegner[id]
	var o: Vector2 = wo.get(id, level.ort(e, uhr))
	if not tot.get(id, false):
		tot[id] = true
		_platzt(e, o)
	if o.x == INF:
		return
	if kapsel:
		kapseln.append([o, id % 7 == 3, 0.0])
	if von_mir and punkte >= 500:
		_spruch(o, str(punkte), Color("ffe45c"), 30)


func _platzt(e: Dictionary, o: Vector2) -> void:
	if o.x == INF:
		return
	var art: String = e["art"]
	var gross: float = {"zwerg": 2.0, "luke": 1.5, "arm": 1.3, "kugel": 1.3, "stein": 1.2, "tentakel": 1.8, "brocken": 0.6, "zelle": 0.7, "motte": 0.7}.get(art, 1.0)
	if art.begins_with("boss"):
		for i in 9:
			_explosion(o + Vector2(randf_range(-150, 150), randf_range(-120, 120)), randf_range(1.4, 2.8), i * 0.16)
		return
	_explosion(o, gross, 0.0, Color("ff7ab0") if art in ["zelle", "arm", "tentakel"] else Color("ffb040"))
	Spiel.ton("knall" if gross < 1.4 else "knall_gross", randf_range(0.85, 1.25))
	if gross >= 1.5:
		wackeln = maxf(wackeln, 8.0)
	if (level.stufe > 0 or schwer == 2) and art in ["faecher", "pfeil", "qualle", "kaefer"] and lebt and o.x > 200.0:   # Rache-Kugel
		_kugel(o, (pos - o).normalized())


# =================================================================
#  TUN: FLIEGEN, SCHIESSEN, EXTRAS
# =================================================================

func _input(event: InputEvent) -> void:
	if pause_offen or not tabelle.is_empty():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(_pause_ort()) < 52.0:
				_oeffne_pause()
			elif event.position.distance_to(_nehmen_ort()) < 118.0:
				finger[event.index] = "nehmen"
				_nimm()
			else:
				finger[event.index] = "schiff"
				ziel = pos
		else:
			finger.erase(event.index)
	elif event is InputEventScreenDrag:
		if finger.get(event.index, "schiff") == "schiff":
			finger[event.index] = "schiff"
			ziel += event.relative * 1.4
	elif event is InputEventMouseButton and event.pressed and not hat_touch:
		if event.position.distance_to(_pause_ort()) < 44.0:
			_oeffne_pause()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_E, KEY_SHIFT, KEY_KP_ENTER]:
			_nimm()
		elif event.keycode in [KEY_ESCAPE, KEY_P]:
			_oeffne_pause()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X]:
			_nimm()
		elif event.button_index == JOY_BUTTON_START:
			_oeffne_pause()


func _pause_ort() -> Vector2:
	return Vector2(g.x - 54, 48)


func _nehmen_ort() -> Vector2:
	return Vector2(g.x - 112, g.y - 118)


func _richtung() -> Vector2:
	var r := Vector2.ZERO
	r.x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	r.y = float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if r == Vector2.ZERO:
		r = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if r.length() < 0.25:
			r = Vector2(float(Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT)),
				float(Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP)))
	return r.limit_length(1.0)


# Kann ich dieses Extra (1 bis 6) noch gebrauchen?
func _geht_noch(nr: int) -> bool:
	return [false, w["tempo"] < 4, w["rakete"] < 2, w["doppel"] < 1, w["laser"] < 2, w["begleiter"] < 3, w["schild"] < 3][nr]


# Das Extra einlösen, das in der Leiste gerade leuchtet
func _nimm() -> void:
	if not lebt or leiste == 0:
		return
	if not _geht_noch(leiste):
		Spiel.ton("nix")
		return
	match leiste:
		1:
			w["tempo"] += 1
		2:
			w["rakete"] += 1
		3:
			w["doppel"] = 1
			w["laser"] = 0
		4:
			w["laser"] += 1
			w["doppel"] = 0
		5:
			w["begleiter"] += 1
		6:
			w["schild"] = 5
	_spruch(pos - Vector2(0, 50), LEISTE[leiste - 1] + "!", Color("9dff8a"), 32)
	for i in 14:
		_funke(pos, Vector2.from_angle(i * TAU / 14.0) * 240.0, Color(0.5, 1, 0.7), 0.45, 0.5)
	leiste = 0
	Spiel.ton("extra")
	Spiel.brumm(40)


# Wer nicht selbst wählen mag: die Automatik nimmt, was am meisten bringt
func _automatik() -> void:
	var wunsch := 0
	if w["tempo"] < 1:
		wunsch = 1
	elif w["rakete"] < 1:
		wunsch = 2
	elif w["begleiter"] < 1:
		wunsch = 5
	elif w["laser"] < 1:
		wunsch = 4
	elif w["schild"] < 2:
		wunsch = 6
	elif w["begleiter"] < 3:
		wunsch = 5
	elif w["tempo"] < 2:
		wunsch = 1
	elif w["laser"] < 2:
		wunsch = 4
	elif w["rakete"] < 2:
		wunsch = 2
	if wunsch > 0 and leiste == wunsch:
		_nimm()


func _sammle(k: Array) -> void:
	Spiel.tue("kapsel")
	if k[1]:   # die blaue räumt auf
		_sage_an("WALGESANG!", "")
		Spiel.ton("gesang")
		wackeln = 14.0
		teile.append([pos, Vector2.ZERO, 0.9, 0.9, "welle", Color(0.5, 0.8, 1), 14.0])
		kugeln.clear()
		for e in aktiv:
			var o: Vector2 = wo.get(e["id"], Vector2(INF, 0))
			if o.x < 1300.0 and not e["art"] in ["tor", "vulkan"] and not e["art"].begins_with("boss"):
				_triff(e, 12.0)
		return
	leiste = leiste % 6 + 1
	Spiel.ton("kapsel", 0.9 + leiste * 0.06)
	for i in 8:
		_funke(k[0], Vector2.from_angle(i * TAU / 8.0) * 160.0, Color(1, 0.6, 0.4), 0.35, 0.4)
	if Spiel.automatik:
		_automatik()


func _bewege(delta: float) -> void:
	var tempo: float = TEMPO[w["tempo"]]
	var alt := pos
	var r := _richtung()
	if r != Vector2.ZERO:
		pos += r * tempo * delta
		ziel = pos
	else:
		ziel = ziel.clamp(Vector2(40, 30), Vector2(1240, 690))
		pos = pos.move_toward(ziel, tempo * 1.25 * delta)
	pos = pos.clamp(Vector2(40, 30), Vector2(1240, 690))
	var vy := (pos.y - alt.y) / maxf(delta, 0.001)
	neig = lerpf(neig, clampf(vy / 260.0, -1.0, 1.0), minf(delta * 9.0, 1.0))
	if pos.distance_to(alt) > 0.6:
		spur.push_front(alt)
		if spur.size() > 90:
			spur.pop_back()


func _begleiter_ort(nr: int, von: Vector2, die_spur: Array) -> Vector2:
	var schritt := (nr + 1) * 14
	if die_spur.size() > schritt:
		return die_spur[schritt]
	return von - Vector2((nr + 1) * 52.0, 0)


# Schüsse von mir (fremd = false) oder einem Mitspieler (fremd = true, die tun nur so)
func _mein_platz() -> int:
	return stand.get(Spiel.meine_nr(), {}).get("platz", 0)


func _feuere(von: Vector2, was: Dictionary, fremd: bool, platz: int) -> void:
	if was["laser"] > 0:
		schuesse.append([von + Vector2(70, 5), Vector2(1500, 0), 1, 1.0 if was["laser"] == 1 else 2.0, {}, fremd, platz])
	else:
		schuesse.append([von + Vector2(58, 5), Vector2(1150, 0), 0, 1.0, null, fremd, platz])
		if was["doppel"] > 0:
			schuesse.append([von + Vector2(36, -12), Vector2(820, -820), 0, 1.0, null, fremd, platz])


func _schiesse(delta: float) -> void:
	_feuer -= delta
	_rakete -= delta
	var orte := [pos]
	for i in w["begleiter"]:
		orte.append(_begleiter_ort(i, pos, spur))
	if _feuer <= 0.0:
		_feuer = LASERPAUSE if w["laser"] > 0 else FEUERPAUSE
		for o in orte:
			_feuere(o, w, false, _mein_platz())
		if w["laser"] > 0:
			Spiel.ton("laser", 1.0, -16.0)
	if w["rakete"] > 0 and _rakete <= 0.0:
		_rakete = RAKETENPAUSE
		for o in orte:
			schuesse.append([o + Vector2(0, 12), Vector2(240, 330), 2, 2.0, null, false])
			if w["rakete"] > 1:
				schuesse.append([o - Vector2(0, 12), Vector2(240, -330), 2, 2.0, null, false])


func _kugel(von: Vector2, richtung: Vector2, art := 0, tempo := 1.0) -> void:
	if kugeln.size() < 220:
		kugeln.append([von, richtung * KUGEL_TEMPO * tempo * lerpf(1.0, float(Partie.SCHWER[schwer]["schuss"]), 0.5) * (1.0 + 0.12 * level.stufe), art])


# Getroffen? Das meldet mein Gerät gesammelt an die Partie
func _triff(e: Dictionary, wie_viel: float) -> void:
	var id: int = e["id"]
	if tot.has(id):
		return
	_melden[id] = _melden.get(id, 0.0) + wie_viel
	schaden[id] = schaden.get(id, 0.0) + wie_viel
	blinkt[id] = 0.07
	var hp: float = level.hp_von(e, leute)
	if hp > 0.0 and schaden[id] >= hp:
		tot[id] = true
		_platzt(e, wo.get(id, Vector2(INF, INF)))


func _stirb() -> void:
	if not lebt or sicher > 0.0 or boss_weg >= 0.0:
		return
	if w["schild"] > 0:
		w["schild"] -= 1
		sicher = 0.5
		Spiel.ton("schild")
		Spiel.brumm(80)
		wackeln = maxf(wackeln, 6.0)
		if w["schild"] == 0:
			_sage_an("Schild kaputt!", "")
		return
	lebt = false
	tot_uhr = 0.0
	finger.clear()
	_explosion(pos, 2.2)
	_explosion(pos + Vector2(20, -10), 1.4, 0.15)
	Spiel.ton("absturz")
	Spiel.brumm(300)
	wackeln = 20.0
	for i in w["begleiter"]:
		lose.append([_begleiter_ort(i, pos, spur), 0.0])
	if schwer == 0:   # Leicht: fast alles bleibt
		w["begleiter"] = 0
	else:
		w = {"tempo": mini(w["tempo"], 1), "rakete": 0, "doppel": 0, "laser": 0, "begleiter": 0, "schild": 0}
		leiste = mini(leiste, 1)
	Spiel.tue("hin")


func _neu_starten() -> void:
	lebt = true
	pos = Vector2(160, 360)
	var h: Vector2 = level.wand(level.weg(uhr) + 160.0, uhr)
	pos.y = clampf(360.0, h.x + 60.0, h.y - 60.0)
	ziel = pos
	spur.clear()
	sicher = 3.2
	if schwer > 0:   # kleine Hilfe für den Neuanfang
		for i in 2:
			kapseln.append([Vector2(900 + i * 130, pos.y + (i * 2 - 1) * 60.0), false, 0.0])


# =================================================================
#  JEDES BILD
# =================================================================

func _process(delta: float) -> void:
	bild_uhr += delta
	g = get_viewport_rect().size
	rand = (g - Vector2(1280, 720)) / 2.0
	hud.size = g
	knoepfe.position = rand
	tabelle_uhr += delta
	if Spiel.pause or not tabelle.is_empty():
		hud.queue_redraw()
		return
	_stelle_uhr(delta)
	if boss_weg >= 0.0:
		boss_weg += delta
	_gegner(delta)
	if lebt and leben > 0:
		sicher -= delta
		if boss_weg < 0.0 or boss_weg < 1.5:
			_bewege(delta)
		else:   # nach dem Boss fliegt es von allein weiter
			pos = pos.move_toward(Vector2(420, 360), 260.0 * delta)
			ziel = pos
		if uhr > 0.0 and boss_weg < 0.0:
			_schiesse(delta)
		_pruefe_schiff()
	else:
		tot_uhr += delta
		if tot_uhr > 1.7 and leben > 0:
			_neu_starten()
	_andere_schiffe(delta)
	_schuesse(delta)
	_kugeln(delta)
	_dinge(delta)
	_sende(delta)
	_ansagen()
	wackeln = maxf(wackeln - delta * 34.0, 0.0)
	var schub := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * wackeln * 0.5
	welt.position = rand + schub
	landschaft.position = rand + schub
	hinter.queue_redraw()
	for k in get_children():
		if k is Node2D:
			k.queue_redraw()
	hud.queue_redraw()


func _stelle_uhr(delta: float) -> void:
	uhr += delta
	var soll := uhr
	if not Spiel.ist_online():
		soll = Spiel.partie.uhr
		uhr = soll
	else:
		var z := Netz.bewegung
		if z.size() > 0:
			var weit := z[0] + 0.05 - uhr
			Netz.bewegung[0] += delta   # bis zur nächsten Meldung selbst weiterzählen
			uhr += weit if absf(weit) > 0.6 else weit * minf(delta * 2.0, 1.0)
	var zahl := int(ceil(-uhr))
	if uhr < 0.0 and zahl != letzte_zahl and zahl <= 3:
		letzte_zahl = zahl
		Spiel.ton("zaehlen")
	elif uhr >= 0.0 and letzte_zahl != 9:
		letzte_zahl = 9
		Spiel.ton("los")


func _ansagen() -> void:
	ansage_uhr += get_process_delta_time()
	if not warnung and uhr > level.boss_zeit - 3.5 and boss_weg < 0.0:
		warnung = true
		Spiel.ton("alarm")
		Spiel.musik("musik_boss")
	if not rekord_gebrochen and Bestenliste.schlaegt_rekord(_meine_punkte()):
		rekord_gebrochen = true
		_sage_an("NEUER REKORD!", "Du bist auf Platz 1!")
		Spiel.ton("jubel")


func _meine_punkte() -> int:
	return stand.get(Spiel.meine_nr(), {}).get("punkte", 0)


func _sage_an(t: String, u: String) -> void:
	ansage = t
	ansage2 = u
	ansage_uhr = 0.0


# ---------- Gegner ----------

func _gegner(delta: float) -> void:
	while naechster < level.reihe.size() and level.reihe[naechster]["t"] <= uhr:
		var e: Dictionary = level.reihe[naechster]
		naechster += 1
		if not tot.has(e["id"]) and not (e.has("aus") and tot.has(e["aus"])) and not level.vorbei(e, uhr):
			aktiv.append(e)
	for id in blinkt.keys():
		blinkt[id] -= delta
		if blinkt[id] <= 0.0:
			blinkt.erase(id)
	wo.clear()
	var bleiben := []
	for e in aktiv:
		if tot.has(e["id"]) or level.vorbei(e, uhr):
			continue
		var o: Vector2 = level.ort(e, uhr)
		wo[e["id"]] = o
		bleiben.append(e)
		if uhr > 0.0 and boss_weg < 0.0:
			_gegner_schiesst(e, o)
	aktiv = bleiben


func _gegner_schiesst(e: Dictionary, o: Vector2) -> void:
	var dt: float = uhr - e["t"]
	var art: String = e["art"]
	if art.begins_with("boss"):
		_boss_schiesst(e, o, dt)
		return
	var alle: float = level.GEGNER.get(art, {"schuss": 0.0})["schuss"]
	if alle <= 0.0 or o.x > 1290.0 or o.x < 90.0:
		return
	alle /= float(Partie.SCHWER[schwer]["schuss"]) * (1.0 + 0.2 * level.stufe)
	var n := int((dt + fposmod(e["id"] * 0.37, 1.0) * alle) / alle)
	if n == _schussnr.get(e["id"], -1):
		return
	var erster: bool = not _schussnr.has(e["id"])
	_schussnr[e["id"]] = n
	if erster:   # gleich beim Auftauchen schießt keiner
		return
	var hin := (pos - o).normalized()
	match art:
		"kugel":
			for i in 8 + level.stufe * 2:
				_kugel(o, Vector2.from_angle(i * TAU / (8.0 + level.stufe * 2) + n), 0, 0.85)
		"zwerg":
			for i in 3:
				_kugel(o + Vector2(-22, 34), hin.rotated((i - 1) * 0.3), 1, 0.85)
			Spiel.ton("ring")
		"qualle":
			_kugel(o, hin, 0, 0.8)
		_:
			_kugel(o + hin * 24.0, hin)


# Bosse haben eigene Muster
func _boss_schiesst(e: Dictionary, o: Vector2, dt: float) -> void:
	if dt < 3.2:
		return
	var f: float = float(Partie.SCHWER[schwer]["schuss"]) * (1.0 + 0.2 * level.stufe)
	var rest: float = 1.0 - schaden.get(e["id"], 0.0) / level.hp_von(e, leute)
	var hin := (pos - o).normalized()
	match level.nr:
		0:
			if _takt(e, "a", dt, 1.7 / f):
				for y in [-88.0, -34.0, 34.0, 88.0]:
					_kugel(o + Vector2(-150, y), Vector2.LEFT, 0, 1.9)
				Spiel.ton("boss_schuss")
			if _takt(e, "b", dt, (3.4 if rest > 0.5 else 2.2) / f):
				for i in 5:
					_kugel(o + Vector2(-60, 0), hin.rotated((i - 2) * 0.24), 0, 1.0)
		1:
			var auf := LevelSkript.auge_offen(dt)
			if auf > 0.6 and _takt(e, "a", dt, (1.15 if rest > 0.5 else 0.8) / f):
				for i in 9:
					_kugel(o + Vector2(-60, 0), Vector2.from_angle(i * TAU / 9.0 + dt), 0, 0.8)
				Spiel.ton("boss_schuss", 0.8)
			if _takt(e, "b", dt, 2.1 / f):
				for i in 3:
					_kugel(o + Vector2(-70, 60), hin.rotated((i - 1) * 0.3), 1, 1.0)
		_:
			if _takt(e, "a", dt, (0.27 if rest > 0.5 else 0.2) / f):   # Spirale
				for i in 2 if rest > 0.5 else 3:
					_kugel(o, Vector2.from_angle(dt * 1.9 + i * TAU / (2.0 if rest > 0.5 else 3.0)), 0, 0.85)
			if _takt(e, "b", dt, 2.4 / f):
				for i in 3:
					_kugel(o, hin.rotated((i - 1) * 0.16), 0, 1.5)
				Spiel.ton("boss_schuss", 1.2)


func _takt(e: Dictionary, was: String, dt: float, alle: float) -> bool:
	var name := "%d%s" % [e["id"], was]
	if dt - _schussnr.get(name, 0.0) < alle:
		return false
	_schussnr[name] = dt
	return true


# Welcher Gegner ist an dieser Stelle? Gibt true zurück, wenn der Schuss dort endet
func _schuss_trifft(s: Array, o: Vector2, dick: float) -> bool:
	for e in aktiv:
		var id: int = e["id"]
		if tot.has(id) or not wo.has(id):
			continue
		var m: Vector2 = wo[id]
		var art: String = e["art"]
		if absf(m.x - o.x) > 230.0 or art in ["tor", "vulkan"]:
			continue
		if art.begins_with("boss"):
			var d := o - m
			if level.nr == 0:
				if d.x > -44.0 and d.x < 170.0 and absf(d.y) < 62.0:
					if absf(d.y) < 34.0 and _riegel_weg(e):
						_wirkt(s, e)
					else:
						_prallt(o)
					return true
				if d.x > -170.0 and d.x < 60.0 and absf(d.y) > 62.0 and absf(d.y) < 112.0:   # die Scheren
					_prallt(o)
					return true
			elif d.length() < (132.0 if level.nr == 1 else 78.0):
				if level.nr == 2 or (LevelSkript.auge_offen(uhr - e["t"]) > 0.5 and absf(d.y) < 62.0 and d.x < 0.0):
					_wirkt(s, e)
				else:
					_prallt(o)
				return true
			continue
		var r: float = LevelSkript.GEGNER[art]["r"] + dick
		var nah := absf(m.x - o.x) < r + (56.0 if s[2] == 1 else 0.0) and absf(m.y - o.y) < r
		if art == "riegel" and level.nr == 0:
			nah = absf(m.x - o.x) < 20.0 + (56.0 if s[2] == 1 else 0.0) and absf(m.y - o.y) < 38.0
		if nah:
			if s[2] == 1:   # der Laser geht durch, trifft jeden aber nur einmal
				if not s[4].has(id):
					s[4][id] = true
					_wirkt(s, e)
				if art in ["zwerg", "riegel", "luke", "stein"]:
					return true
				continue
			_wirkt(s, e)
			return true
	return false


func _riegel_weg(boss: Dictionary) -> bool:
	for e in aktiv:
		if e["art"] == "riegel" and e.get("teil", 0) == boss["id"] and not tot.has(e["id"]):
			return false
	return true


func _wirkt(s: Array, e: Dictionary) -> void:
	if not s[5]:
		_triff(e, s[3])
	if randf() < 0.6:
		_funke(s[0] + Vector2(20, 0), Vector2(randf_range(-220, -40), randf_range(-160, 160)), Color(1, 0.9, 0.5), 0.25, 0.35)


func _prallt(o: Vector2) -> void:
	if randf() < 0.5:
		_funke(o, Vector2(randf_range(-300, -100), randf_range(-200, 200)), Color(0.7, 0.8, 1), 0.2, 0.3)


# ---------- Schüsse, Kugeln, Kapseln, Funken ----------

func _schuesse(delta: float) -> void:
	var weg: float = level.weg(uhr)
	var bleiben := []
	for s in schuesse:
		var o: Vector2 = s[0] + s[1] * delta
		var h: Vector2 = level.wand(weg + o.x, uhr)
		if s[2] == 2:   # Raketen gleiten am Boden (oder an der Decke) entlang
			var nah := h.y - 12.0 if s[1].y >= 0.0 else h.x + 12.0
			if (s[1].y >= 0.0 and o.y > nah) or (s[1].y < 0.0 and o.y < nah):
				if absf(o.y - nah) > 70.0:   # gegen eine Wand
					_funke(o, Vector2(-100, 0), Color(1, 0.7, 0.3), 0.3, 0.6)
					continue
				o.y = nah
				s[1].x = 470.0
		elif o.y < h.x or o.y > h.y:
			_prallt(s[0])
			continue
		s[0] = o
		if o.x > 1330.0 + rand.x or o.x < -60.0 or o.y < -40.0 or o.y > 760.0:
			continue
		if not _schuss_trifft(s, o, 7.0 if s[2] != 2 else 10.0) and not _schuss_ring(o):
			bleiben.append(s)
	schuesse = bleiben


func _schuss_ring(o: Vector2) -> bool:
	for k in kugeln:
		if k[2] == 1 and k[0].distance_squared_to(o) < 900.0:
			k[2] = -1
			_funke(k[0], Vector2(-60, 0), Color(1, 0.5, 0.9), 0.3, 0.8)
			return true
	return false


func _kugeln(delta: float) -> void:
	var weg: float = level.weg(uhr)
	var bleiben := []
	for k in kugeln:
		if k[2] < 0:
			continue
		var o: Vector2 = k[0] + k[1] * delta
		k[0] = o
		if o.x < -40.0 - rand.x or o.x > 1340.0 + rand.x or o.y < -40.0 or o.y > 760.0:
			continue
		var h: Vector2 = level.wand(weg + o.x, uhr)
		if o.y < h.x - 4.0 or o.y > h.y + 4.0:
			continue
		if lebt and o.distance_to(pos) < (TREFFER_KREIS + (8.0 if k[2] == 0 else 15.0)) * (3.2 if w["schild"] > 0 else 1.0) and sicher <= 0.0:
			_stirb()
			continue
		bleiben.append(k)
	kugeln = bleiben


func _dinge(delta: float) -> void:
	var scroll := 110.0 if uhr < level.boss_zeit else 60.0
	for k in kapseln:
		k[0].x -= scroll * delta
		k[2] += delta
		if lebt and k[0].distance_to(pos) < 150.0:   # kleine Anziehung
			k[0] = k[0].move_toward(pos, 260.0 * delta)
		if lebt and k[0].distance_to(pos) < 50.0:
			k[2] = 999.0
			_sammle(k)
	kapseln = kapseln.filter(func(k): return k[0].x > -60.0 - rand.x and k[2] < 900.0)
	for l in lose:
		l[1] += delta
		l[0] += Vector2(-34.0, sin(l[1] * 2.0 + l[0].x) * 26.0) * delta
		if lebt and l[0].distance_to(pos) < 46.0 and w["begleiter"] < 3:
			l[1] = 99.0
			w["begleiter"] += 1
			Spiel.ton("extra", 1.2)
			_spruch(pos - Vector2(0, 50), "Wieder da!", Color("ffc04a"), 28)
	lose = lose.filter(func(l): return l[1] < 9.0 and l[0].x > -40.0)
	for t in teile:
		t[2] -= delta
		t[0] += t[1] * delta
		if t[4] == "funke":
			t[1] *= 1.0 - minf(delta * 3.0, 1.0)
	teile = teile.filter(func(t): return t[2] > 0.0)
	for s in sprueche:
		s["uhr"] += delta
	sprueche = sprueche.filter(func(s): return s["uhr"] < 1.1)


# Stößt mein Schiff irgendwo an?
func _pruefe_schiff() -> void:
	if sicher > 0.0 or uhr < 0.0 or boss_weg >= 0.0:
		return
	var weg: float = level.weg(uhr)
	for dx in [-30.0, 6.0, 40.0]:
		var h: Vector2 = level.wand(weg + pos.x + dx, uhr)
		if pos.y - 8.0 < h.x or pos.y + 9.0 > h.y:
			if w["schild"] > 0:   # der Schild schiebt weg von der Wand
				pos.y = clampf(pos.y, h.x + 30.0, h.y - 30.0)
				ziel = pos
			_stirb()
			return
	for e in aktiv:
		var id: int = e["id"]
		if tot.has(id) or not wo.has(id):
			continue
		var o: Vector2 = wo[id]
		var art: String = e["art"]
		var treffer := false
		match art:
			"tor":
				treffer = absf(o.x - pos.x) < 34.0 and LevelSkript.tor_an(e, uhr)
			"vulkan":
				treffer = pos.y > o.y - 150.0 and absf(o.x - pos.x) < 40.0 + (pos.y - (o.y - 150.0)) * 0.75
			"arm", "tentakel":
				for i in 7:
					var p: Vector2 = level.arm_punkt(e, uhr, (i + 1) / 7.0) if art == "arm" else level.tentakel_punkt(e, uhr, (i + 1) / 7.0)
					if p.distance_to(pos) < 22.0 + (8.0 if i == 6 else 0.0):
						treffer = true
			"boss1":
				treffer = Rect2(o + Vector2(-60, -62), Vector2(230, 124)).has_point(pos) or (absf(absf(pos.y - o.y) - 88.0) < 26.0 and pos.x > o.x - 176.0 and pos.x < o.x + 60.0)
			"boss2":
				treffer = o.distance_to(pos) < 150.0
			"boss3":
				treffer = o.distance_to(pos) < 96.0
			_:
				treffer = o.distance_to(pos) < float(LevelSkript.GEGNER[art]["r"]) + TREFFER_KREIS
		if treffer:
			if w["schild"] > 0 and not art.begins_with("boss") and not art in ["tor", "vulkan"]:
				_triff(e, 3.0)
			_stirb()
			return


func _explosion(o: Vector2, gross: float, spaeter := 0.0, farbe := Color("ffb040")) -> void:
	if teile.size() > 500:
		return
	teile.append([o, Vector2.ZERO, 0.22 + spaeter, 0.22, "blitz", Color.WHITE, gross * 2.2])
	teile.append([o, Vector2.ZERO, 0.5 + spaeter, 0.5, "schein", farbe, gross * 1.5])
	teile.append([o, Vector2.ZERO, 0.42 + spaeter, 0.42, "welle", farbe.lightened(0.4), gross * 1.2])
	for i in int(5 * gross):
		teile.append([o + Vector2(randf_range(-20, 20), randf_range(-20, 20)) * gross, Vector2(randf_range(-90, 40), randf_range(-60, 60)), randf_range(0.45, 0.9) + spaeter, 0.8, "rauch", Color(0.35, 0.3, 0.42), gross * randf_range(0.5, 0.9)])
	for i in int(12 * gross):
		_funke(o, Vector2.from_angle(randf() * TAU) * randf_range(90, 430) * sqrt(gross), farbe.lerp(Color.WHITE, randf() * 0.6), randf_range(0.3, 0.75) + spaeter, randf_range(0.3, 0.8))


func _funke(o: Vector2, v: Vector2, farbe: Color, zeit: float, gross: float) -> void:
	if teile.size() < 600:
		teile.append([o, v, zeit, zeit, "funke", farbe, gross])


func _spruch(o: Vector2, t: String, farbe: Color, gross: int) -> void:
	sprueche.append({"p": o, "text": t, "farbe": farbe, "gross": gross, "uhr": 0.0})


# ---------- Mitspieler ----------

func _waffen_zahl() -> int:
	return w["rakete"] | w["doppel"] << 2 | w["laser"] << 3 | w["begleiter"] << 5 | (1 if w["schild"] > 0 else 0) << 7


func _sende(delta: float) -> void:
	_melde_uhr -= delta
	if _melde_uhr <= 0.0 and not _melden.is_empty():
		_melde_uhr = 0.12 if Spiel.ist_online() else 0.0
		Spiel.tue("treffer", {"t": _melden.duplicate()})
		_melden.clear()
	_wo_uhr -= delta
	if _wo_uhr <= 0.0 and Spiel.ist_online() and not Netz.raum.is_empty():
		_wo_uhr = 1.0 / 15.0
		Netz.standort.rpc_id(1, PackedFloat32Array([pos.x, pos.y, (1 if lebt and leben > 0 else 0) | (2 if sicher > 0.0 else 0), _waffen_zahl()]))


func _andere_schiffe(delta: float) -> void:
	var z := Netz.bewegung
	if Spiel.ist_online():
		var i := 1
		while i + 4 < z.size():
			var a = andere.get(int(z[i]))
			if a != null:
				a["ziel"] = Vector2(z[i + 1], z[i + 2])
				a["zustand"] = int(z[i + 3])
				a["waffen"] = int(z[i + 4])
			i += 5
	for p in andere:
		var a: Dictionary = andere[p]
		var alt: Vector2 = a["pos"]
		a["pos"] = alt.lerp(a["ziel"], minf(delta * 14.0, 1.0))
		a["neig"] = lerpf(a["neig"], clampf((a["pos"].y - alt.y) / maxf(delta, 0.001) / 260.0, -1.0, 1.0), minf(delta * 8.0, 1.0))
		if a["pos"].distance_to(alt) > 0.6:
			a["spur"].push_front(alt)
			if a["spur"].size() > 90:
				a["spur"].pop_back()
		var n: int = a["waffen"]
		var was := {"rakete": n & 3, "doppel": n >> 2 & 1, "laser": n >> 3 & 3, "begleiter": n >> 5 & 3, "schild": n >> 7 & 1}
		a["was"] = was
		if a["zustand"] & 1 and uhr > 0.0 and boss_weg < 0.0:   # seine Schüsse zeigen (Schaden meldet sein eigenes Gerät)
			a["feuer"] -= delta
			if a["feuer"] <= 0.0:
				a["feuer"] = LASERPAUSE if was["laser"] > 0 else FEUERPAUSE
				_feuere(a["pos"], was, true, p)
				for k in was["begleiter"]:
					_feuere(_begleiter_ort(k, a["pos"], a["spur"]), was, true, p)


# =================================================================
#  MALEN: Himmel und Landschaft
# =================================================================

const FARBWELT := [   # Landschaft: Kante, oben, Mitte, tief
	[Color("d8c0ff"), Color("8a6ab8"), Color("4a3a78"), Color("1a1438")],
	[Color("ffc8d8"), Color("e0587c"), Color("8a2450"), Color("380a2a")],
	[Color("a8d8ff"), Color("5a7098"), Color("33425f"), Color("121a2e")]]


# Der ferne Hintergrund wird pro Level einmal gemalt und dann doppelt (gespiegelt) vorbeigezogen
func _male_himmel_neu() -> void:
	var alt := himmel
	var nr: int = level.nr
	himmel = Kino.leinwand(self, Vector2(1600, 900), 0.8, func(c):
		_male_himmel(c, nr))
	if alt != null:
		alt.queue_free()


static func _male_himmel(c: Node2D, nr: int) -> void:
	var b := Vector2(1600, 900)
	var farben: Array = [[Color("0a0a26"), Color("241a58")], [Color("2a0a24"), Color("5a1238")], [Color("060c1c"), Color("12284a")]][nr]
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(b.x, 0), b, Vector2(0, b.y)]), PackedColorArray([farben[0], farben[0], farben[1], farben[1]]))
	match nr:
		0:   # bunte Nebel
			for i in 26:
				var p := Vector2(fposmod(i * 0.7549, 1.0) * b.x, 150 + fposmod(i * 0.5698, 1.0) * 620)
				Maler.weich(c, p, Vector2(260 + i % 5 * 60, 130 + i % 3 * 50), Color([Color("7a3ad8"), Color("d83a9a"), Color("2a6ae8"), Color("e87a3a")][i % 4], 0.17))
		1:   # Rippen und Adern
			for i in 9:
				var x := 90.0 + i * 178.0
				for d in 2:
					Maler.bogen(c, Vector2(x, 450), Vector2(120, 500), -PI * 0.42, PI * 0.42, Color(0.95, 0.72, 0.78, 0.13 - d * 0.03), 44.0 - d * 20.0)
			for i in 30:
				var p := Vector2(fposmod(i * 0.7549, 1.0) * b.x, fposmod(i * 0.5698, 1.0) * b.y)
				Maler.weich(c, p, Vector2(170, 110), Color(1, 0.25 + 0.1 * (i % 3), 0.45, 0.14))
			for i in 14:
				var a := []
				for k in 9:
					a.append(Vector2(i * 120.0 + sin(k * 0.8 + i * 1.7) * 60.0, k * 115.0))
				Maler.linie(c, a, Color(0.75, 0.15, 0.4, 0.28), 7.0 - i % 3)
		_:   # Maschinenhalle
			for x in 11:
				for y in 6:
					var r := Rect2(x * 150 + 6, y * 150 + 6, 138, 138)
					c.draw_rect(r, Color(0.2, 0.32, 0.5, 0.16 + 0.05 * ((x * 7 + y * 3) % 3)))
					c.draw_rect(r, Color(0.4, 0.6, 0.9, 0.12), false, 3)
					if (x * 5 + y * 3) % 4 == 0:
						Maler.weich(c, r.get_center(), Vector2(70, 70), Color(0.2, 0.8, 1, 0.3))
						c.draw_rect(Rect2(r.get_center() - Vector2(34, 8), Vector2(68, 16)), Color(0.4, 0.9, 1, 0.55))
			for i in 5:
				c.draw_rect(Rect2(i * 330 + 60, 0, 64, 900), Color(0.03, 0.06, 0.13, 0.6))
				for k in 9:
					c.draw_rect(Rect2(i * 330 + 70, k * 104 + 20, 44, 60), Color(0.3, 0.45, 0.7, 0.14))


func _male_hinten() -> void:
	hinter.draw_rect(Rect2(Vector2.ZERO, g), Color("0a0a20"))
	if himmel == null:
		return
	var s := maxf(g.y / 900.0, 0.8)
	var b := 1600.0 * s
	var weg: float = level.weg(maxf(uhr, 0.0)) * 0.16 + bild_uhr * 5.0
	var n := floori(weg / b)
	var x := -fposmod(weg, b)
	while x < g.x:
		if n % 2 == 0:
			hinter.draw_texture_rect(himmel.get_texture(), Rect2(x, 0, b + 1.0, 900.0 * s), false)
		else:   # gespiegelt, damit man keine Naht sieht
			hinter.draw_set_transform(Vector2(x + b, 0), 0.0, Vector2(-1, 1))
			hinter.draw_texture_rect(himmel.get_texture(), Rect2(0, 0, b + 1.0, 900.0 * s), false)
			hinter.draw_set_transform(Vector2.ZERO)
		x += b
		n += 1


func _male_sterne(c: Node2D) -> void:
	var weg: float = level.weg(maxf(uhr, 0.0)) + bild_uhr * 30.0
	if level.nr == 0:   # ein Planet, und ganz in der Ferne schon der Wal
		bilder.zeige(c, "planet", 0, Vector2(g.x * 0.8 - weg * 0.05, g.y * 0.3))
		bilder.zeige(c, "wal", 0, Vector2(g.x * 1.02 - weg * 0.075, g.y * 0.52 + sin(bild_uhr * 0.6) * 12.0), 0.0, Vector2.ONE, Color(0.75, 0.8, 1, 0.9))
	var schnell: bool = level.nr == 2 and uhr > 52.0 and uhr < 68.0
	for i in 70 if level.nr != 1 else 34:
		var tief := 0.25 + fposmod(i * i * 0.0713 + i * 0.31, 1.0) * 0.75
		var o := Vector2(fposmod(i * 0.7549 * (g.x + 60.0) - weg * tief * 0.9, g.x + 60.0) - 30.0, fposmod(i * 0.5698, 1.0) * g.y)
		if level.nr == 1:   # schwebende Bläschen
			bilder.licht(c, "welle", o + Vector2(0, sin(bild_uhr + i) * 20.0), Vector2.ONE * tief * 0.13, Color(1, 0.6, 0.7, 0.5 * tief))
		else:
			bilder.licht(c, "schein", o, Vector2((0.6 if schnell else 0.1) * tief * (1.0 + 3.0 * float(schnell)), 0.1 * tief), Color(0.8, 0.9, 1, tief))


func _male_landschaft() -> void:
	var weg: float = level.weg(maxf(uhr, 0.0))
	var links := -rand.x - 40.0
	var erste := floori((weg + links) / 32.0)
	var n := ceili((g.x + 80.0) / 32.0) + 2
	var f: Array = FARBWELT[level.nr]
	var hoch := 720.0 + rand.y + 30.0
	for seite in 2:
		var punkte := PackedVector2Array()
		var farben := PackedColorArray()
		var ecken := PackedInt32Array()
		var kante := PackedVector2Array()
		for i in n:
			var wx := (erste + i) * 32.0
			var h: Vector2 = level.wand(wx, uhr)
			var y := h.x if seite == 0 else h.y
			var d := -1.0 if seite == 0 else 1.0
			var x := wx - weg
			var hell := 1.0 + 0.12 * sin((erste + i) * 2.4)
			for t in [[0.0, f[1]], [16.0, f[1].lerp(f[2], 0.35)], [74.0, f[2]], [(hoch - y) if seite == 1 else (y + rand.y + 30.0), f[3]]]:
				punkte.append(Vector2(x, y + d * maxf(t[0], 0.0)))
				farben.append(Color(t[1].r * hell, t[1].g * hell, t[1].b * hell))
			kante.append(Vector2(x, y))
			if i > 0:
				for k in 3:
					var a := (i - 1) * 4 + k
					ecken.append_array([a, a + 4, a + 1, a + 1, a + 4, a + 5])
		RenderingServer.canvas_item_add_triangle_array(landschaft.get_canvas_item(), ecken, punkte, farben)
		landschaft.draw_polyline(kante, f[0], 6.0, true)
		_male_schmuck(seite, erste, n, weg)


# Krater, Falten und Lämpchen auf der Landschaft
func _male_schmuck(seite: int, erste: int, n: int, weg: float) -> void:
	var c := landschaft
	var d := -1.0 if seite == 0 else 1.0
	for i in n:
		var nr: int = erste + i
		var z := posmod(nr * 7919 + seite * 31, 97)
		var h: Vector2 = level.wand(nr * 32.0, uhr)
		var y := h.x if seite == 0 else h.y
		if y < -60.0 or y > 780.0:
			continue
		var o := Vector2(nr * 32.0 - weg, y)
		match level.nr:
			0:
				if z % 5 == 0:
					var r := 9.0 + z % 13
					Maler.oval(c, o + Vector2(0, d * (32 + z % 40)), Vector2(r * 1.4, r * 0.7), Color("352858"))
					Maler.oval(c, o + Vector2(2, d * (32 + z % 40) + 3), Vector2(r * 1.2, r * 0.5), Color("6a5298"))
				elif z % 11 == 3:   # Kristalle
					for k in 3:
						var e := Vector2((k - 1) * 9.0, -d * (22.0 - absf(k - 1) * 9.0))
						c.draw_colored_polygon(PackedVector2Array([o + Vector2((k - 1) * 8 - 5, d * 4), o + e, o + Vector2((k - 1) * 8 + 5, d * 4)]), Color("7ff0ff") if k == 1 else Color("4fb8e8"))
			1:
				if z % 3 == 0:
					var r := 10.0 + z % 11
					Maler.ovalflaeche(c, o + Vector2(0, d * 5), Vector2(r, r * 0.8), Color("e8688a"), 2.0, 0.24)
					Maler.scheibe(c, o + Vector2(-r * 0.3, d * 5 - r * 0.3), r * 0.25, Color(1, 0.9, 0.95, 0.85))
				elif z % 7 == 1:
					Maler.linie(c, [o + Vector2(0, d * 24), o + Vector2(12, d * 48), o + Vector2(-6, d * 78), o + Vector2(8, d * 110)], Color(0.55, 0.08, 0.3, 0.7), 6.0)
			_:
				if posmod(nr, 4) == 0:
					c.draw_line(o + Vector2(0, d * 3), o + Vector2(0, d * 170), Color(0.05, 0.08, 0.16, 0.7), 3.0)
					Maler.scheibe(c, o + Vector2(10, d * 12), 3.4, Color("a8c0e0"))
				if posmod(nr, 8) == 2:
					var an := sin(bild_uhr * 3.0 + nr) > 0.0
					c.draw_rect(Rect2(o + Vector2(-12, d * 34 - 5), Vector2(56, 10)), Color("ff5a4a") if an else Color("5a2030"))
				if posmod(nr, 8) == 6:
					for k in 3:
						c.draw_line(o + Vector2(-10 + k * 16, d * 26), o + Vector2(0 + k * 16, d * 50), Color("ffc82a"), 6.0)


# =================================================================
#  MALEN: alles, was fliegt
# =================================================================

func _male_welt() -> void:
	var c := welt
	var b = bilder
	if b.bild == null:
		return
	for k in kapseln:
		b.zeige(c, "blaukapsel" if k[1] else "kapsel", int(bild_uhr * 8.0), k[0], sin(k[2] * 3.0) * 0.12)
	for e in aktiv:
		if not tot.has(e["id"]) and wo.has(e["id"]) and wo[e["id"]].x < 1800.0:
			_male_gegner(c, e, wo[e["id"]])
	for p in andere:
		var a: Dictionary = andere[p]
		if a["zustand"] & 1:
			_male_schiff(c, a["pos"], a["neig"], p, a.get("was", {"begleiter": 0, "schild": 0}), a["spur"], a["zustand"] & 2 != 0, 0.8)
	if lebt and leben > 0:
		_male_schiff(c, pos, neig, _mein_platz(), w, spur, sicher > 0.0, 1.0)
	for l in lose:
		if l[1] < 6.0 or fmod(l[1], 0.2) < 0.1:
			b.zeige(c, "begleiter", int(bild_uhr * 8.0), l[0])
	for s in schuesse:
		var blass := 0.55 if s[5] else 1.0
		match s[2]:
			0:
				b.zeige(c, "schuss%d" % s[6], 0, s[0], s[1].angle(), Vector2.ONE, Color(1, 1, 1, blass))
			1:
				var farbe := Color(0.4, 0.8, 1) if s[3] < 1.5 else Color(1, 0.5, 0.9)
				b.licht(c, "strahl", s[0], Vector2(2.0, 1.3 if s[3] < 1.5 else 1.9), Color(farbe, blass))
				b.licht(c, "strahl", s[0], Vector2(1.9, 0.5), Color(1, 1, 1, blass))
			2:
				b.zeige(c, "rakete", 0, s[0], s[1].angle() if absf(s[1].x) < 400.0 else 0.0, Vector2.ONE, Color(1, 1, 1, blass))
	for k in kugeln:
		b.zeige(c, "feind" if k[2] == 0 else "ring", int(bild_uhr * 10.0) % 2, k[0], 0.0, Vector2.ONE * 1.12)
	for t in teile:
		if t[2] > t[3]:   # kommt erst noch
			continue
		var a := clampf(t[2] / t[3], 0.0, 1.0)
		var gross: float = t[6]
		match t[4]:
			"funke":
				b.licht(c, "schein", t[0], Vector2(maxf(t[1].length() / 420.0, 0.16), 0.13) * gross * 1.4, Color(t[5], a), t[1].angle())
			"blitz":
				b.licht(c, "blitz", t[0], Vector2.ONE * gross * (1.4 - a * 0.5), Color(1, 1, 0.9, a), t[0].x)
			"schein":
				b.licht(c, "schein", t[0], Vector2.ONE * gross * (1.5 - a * 0.6), Color(t[5], a))
			"welle":
				b.licht(c, "welle", t[0], Vector2.ONE * gross * (1.15 - a), Color(t[5], a * 0.8))
			"rauch":
				b.zeige(c, "rauch", 0, t[0], t[0].x, Vector2.ONE * gross * (1.6 - a * 0.7), Color(t[5], a * 0.55))
	c.draw_set_transform(Vector2.ZERO)


func _male_schiff(c: Node2D, o: Vector2, n: float, platz: int, was: Dictionary, die_spur: Array, blinkt_es: bool, hell: float) -> void:
	for i in was["begleiter"]:
		bilder.zeige(c, "begleiter", int(bild_uhr * 8.0) + i, _begleiter_ort(i, o, die_spur), 0.0, Vector2.ONE, Color(1, 1, 1, hell))
	_male_spur(c, o, Schiffe.wie(bilder.schiffe[platz].x)["spur"], hell)
	if not blinkt_es or fmod(bild_uhr, 0.16) < 0.1:
		bilder.zeige(c, "schiff%d" % platz, clampi(roundi(n) + 1, 0, 2), o + Vector2(4, -4), n * 0.12, Vector2.ONE, Color(1, 1, 1, hell))
	if was["schild"] > 0:
		var stark: int = was["schild"] if o == pos else 3
		bilder.zeige(c, "schild", int(bild_uhr * 12.0), o + Vector2(6, 0), 0.0, Vector2.ONE, Color(1, 1, 1, 0.4 + 0.12 * stark))


# Was hinten aus dem Schiff kommt
func _male_spur(c: Node2D, o: Vector2, art: String, hell: float) -> void:
	match art:
		"dampf":
			for i in 6:
				var t := fposmod(bild_uhr * 1.5 + i / 6.0, 1.0)
				bilder.zeige(c, "rauch", 0, o + Vector2(-52 - t * 66, -3 - t * 10 + sin(i * 2.0) * 5.0), i + t, Vector2.ONE * (0.16 + t * 0.26), Color(0.95, 0.97, 1, 0.75 * (1.0 - t) * hell))
		"regenbogen":
			for k in 5:
				for i in 6:
					var y := -7.5 + i * 3.0 + sin(bild_uhr * 8.0 - k * 0.9) * k * 1.1
					bilder.zeige(c, "punkt", 0, o + Vector2(-54 - k * 14, y), 0.0, Vector2(1.1, 0.23), Color(Schiffe.BUNT[i], hell * (1.0 - k * 0.17)))
		"funken":
			for i in 8:
				var t := fposmod(bild_uhr * 1.6 + i / 8.0, 1.0)
				bilder.licht(c, "blitz", o + Vector2(-50 - t * 70, sin(i * 2.4) * 15.0 * (0.4 + t)), Vector2.ONE * 0.42 * (1.1 - t), Color(Schiffe.BUNT[i % 6].lightened(0.2), (1.0 - t) * hell), t * 4.0 + i)
		_:
			bilder.licht(c, "schein", o + Vector2(-62, 0), Vector2(0.62 + 0.14 * sin(bild_uhr * 40.0), 0.2), Color(1, 0.6, 0.2, 0.95 * hell))
			bilder.licht(c, "schein", o + Vector2(-54, 0), Vector2(0.3, 0.12), Color(1, 1, 0.8, hell))


func _male_gegner(c: Node2D, e: Dictionary, o: Vector2) -> void:
	var b = bilder
	var dt: float = uhr - e["t"]
	var n := int(bild_uhr * 9.0) + int(e["id"])
	var art: String = e["art"]
	var oben: bool = e.get("oben", false)
	var kopf := Vector2(1, -1) if oben else Vector2.ONE
	var hell: bool = blinkt.has(e["id"])
	match art:
		"stein", "brocken":
			b.zeige(c, art, e["id"], o, dt * (1.0 + e["id"] % 3) * (1.0 if e["id"] % 2 else -1.0))
		"pfeil":
			b.zeige(c, art, n, o, 0.0, Vector2(1 if o.x > 700.0 or e.get("bahn", "") != "bogen" or dt < 2.6 else -1, 1))
		"kugel":
			var voll := fposmod(dt, 2.8 / float(Partie.SCHWER[schwer]["schuss"])) / 2.8
			b.zeige(c, art, int(clampf(voll * 4.0, 0.0, 3.0)), o)
		"geschuetz":
			var hin := (pos - o).angle() if lebt else PI
			b.zeige(c, "rohr", 0, o + Vector2.from_angle(hin) * 17.0, hin)
			b.zeige(c, art, 0, o + Vector2(0, 8 if not oben else -8), 0.0, kopf)
		"luke":
			b.zeige(c, art, clampi(int((dt - 1.0) * 3.0), 0, 2), o + Vector2(0, -4 if not oben else 4), 0.0, kopf)
		"zwerg":
			var auf := int(clampf(2.0 - fposmod(dt * 0.9, 2.0) * 1.6, 0.0, 2.0))
			b.zeige(c, art, auf, o, 0.0, Vector2(1, 1))
		"tor":
			var h: Vector2 = level.wand(e["wx"], uhr)
			var an := LevelSkript.tor_an(e, uhr)
			var warnt := not an and fposmod(uhr + e["takt"], 2.6) > 0.95
			b.zeige(c, "tor", 0, Vector2(o.x, h.y - 14))
			b.zeige(c, "tor", 0, Vector2(o.x, h.x + 14), 0.0, Vector2(1, -1))
			if an or warnt:
				var lang := (h.y - h.x - 60.0) / 72.0
				b.licht(c, "strahl", Vector2(o.x, (h.x + h.y) / 2.0), Vector2(lang, 2.6 if an else 0.3), Color(1, 0.25, 0.4, 0.95 if an else 0.6), PI / 2.0)
				if an:
					b.licht(c, "strahl", Vector2(o.x, (h.x + h.y) / 2.0), Vector2(lang, 0.9 + 0.3 * sin(bild_uhr * 40.0)), Color(1, 1, 1, 1), PI / 2.0)
		"vulkan":
			b.zeige(c, art, 0, o + Vector2(0, -90))
			b.licht(c, "schein", o + Vector2(0, -160), Vector2(1.6, 1.0) * (1.0 + 0.2 * sin(bild_uhr * 9.0)), Color(1, 0.45, 0.1, 0.7))
		"arm", "tentakel":
			for i in 8:
				var u := i / 8.0
				var p: Vector2 = level.arm_punkt(e, uhr, u) if art == "arm" else level.tentakel_punkt(e, uhr, u)
				b.zeige(c, "glied", 0, p, 0.0, Vector2.ONE * (1.25 - u * 0.45))
			var vor: Vector2 = level.arm_punkt(e, uhr, 0.85) if art == "arm" else level.tentakel_punkt(e, uhr, 0.85)
			b.zeige(c, "klaue", int(absf(sin(dt * 3.0)) * 2.9), o, (o - vor).angle())
		"riegel":
			var was: float = 1.0 - 0.5 * schaden.get(e["id"], 0.0) / level.hp_von(e, leute)
			b.zeige(c, art, 0, o, e["winkel"] + dt * 1.1 if e.has("winkel") else 0.0, Vector2(1, 1), Color(1, was, was))
		"boss1":
			b.zeige(c, art, 0, o)
			b.zeige(c, "kern", int(bild_uhr * 6.0), o + Vector2(10, 0), 0.0, Vector2.ONE * 0.95)
		"boss2":
			var auf := LevelSkript.auge_offen(dt)
			b.zeige(c, art, clampi(roundi(auf * 3.0), 0, 3) * 2 + int(bild_uhr * 2.0) % 2, o)
		"boss3":
			b.zeige(c, art, int(bild_uhr * 6.0), o)
			b.zeige(c, "kern", int(bild_uhr * 8.0), o, 0.0, Vector2.ONE * 1.25)
		_:
			b.zeige(c, art, n, o, 0.0, kopf)
	if hell:   # getroffen: kurz aufleuchten
		b.licht(c, "schein", o, Vector2.ONE * float(LevelSkript.GEGNER.get(art, {"r": 30.0})["r"]) / 34.0, Color(1, 0.9, 0.7, 0.8))


# =================================================================
#  ANZEIGEN
# =================================================================

func _male_hud() -> void:
	if not tabelle.is_empty():
		_male_ergebnis()
		return
	var ich: Dictionary = stand.get(Spiel.meine_nr(), {})
	Maler.text(hud, Vector2(28, 52), str(_meine_punkte()), 44, Color("ffe45c"))
	for i in mini(leben - 1 if lebt else leben, 8):   # Ersatzschiffe
		_mini_schiff(Vector2(48 + i * 42, 78), ich, 0.34)
	var y := 118.0
	for nr in stand:   # die anderen
		if nr != Spiel.meine_nr():
			var s: Dictionary = stand[nr]
			_mini_schiff(Vector2(44, y - 6), s, 0.3)
			Maler.text(hud, Vector2(70, y), "%s  %d" % [s["name"], s.get("punkte", 0)] if s.get("leben", 1) > 0 else "%s  wartet" % s["name"], 20, Color(1, 1, 1, 0.9))
			y += 28.0
	var n: Dictionary = Bestenliste.naechster(_meine_punkte())
	if not n.is_empty() and uhr > 0.0:
		Maler.text(hud, Vector2(g.x / 2.0, 34), "%s: %s  %d" % ["Rekord" if n["platz"] == 1 else "Platz %d" % n["platz"], n["name"], int(n["punkte"])], 22, Color("ffd21f"), 420)
	elif n.is_empty() and not Bestenliste.rekord().is_empty():
		Maler.text(hud, Vector2(g.x / 2.0, 34), "NEUER REKORD!", 26, Color("9dff8a"), 420)
	# Pause
	hud.draw_circle(_pause_ort(), 32, Color(0.08, 0.08, 0.2, 0.6))
	for d in [-11.0, 4.0]:
		hud.draw_rect(Rect2(_pause_ort() + Vector2(d, -14), Vector2(7, 28)), Color.WHITE)
	_male_boss_balken()
	_male_leiste()
	if hat_touch:
		_male_nehmen()
	for s in sprueche:
		Maler.text(hud, rand + s["p"] - Vector2(0, s["uhr"] * 46.0), s["text"], s["gross"], Color(s["farbe"], minf((1.1 - s["uhr"]) * 3.0, 1.0)), 400)
	for p in andere:
		if andere[p]["zustand"] & 1:
			Maler.text(hud, rand + andere[p]["pos"] - Vector2(0, 42), andere[p]["name"], 17, Color(1, 1, 1, 0.75), 200)
	_male_ansage()
	if pause_offen:
		hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.04, 0.04, 0.14, 0.76))
		Maler.text(hud, Vector2(g.x / 2.0, g.y / 2.0 - 230.0), "Pause" if not Spiel.ist_online() else "Menü", 76, Color("ffe45c"), 700)


func _mini_schiff(o: Vector2, wer: Dictionary, s: float) -> void:
	Schiffe.male(hud, wer.get("schiff", 0), o, s, Maler.FARBEN[posmod(wer.get("farbe", 0), 10)])


func _male_boss_balken() -> void:
	if uhr < level.boss_zeit + 2.0 or boss_weg >= 0.0 or not level.gegner.has(level.boss):
		return
	var e: Dictionary = level.gegner[level.boss]
	var rest := clampf(1.0 - schaden.get(level.boss, 0.0) / level.hp_von(e, leute), 0.0, 1.0)
	var b := 460.0
	var o := Vector2(g.x / 2.0 - b / 2.0, 50)
	hud.draw_style_box(UI.kasten(Color(0, 0, 0, 0.5), 11, Color(1, 1, 1, 0.7), 2), Rect2(o, Vector2(b, 22)))
	if rest > 0.02:
		hud.draw_style_box(UI.kasten(Color("ff4f5f").lerp(Color("ffb02a"), rest), 9, Color(1, 1, 1, 0.5), 1), Rect2(o + Vector2(3, 3), Vector2(maxf((b - 6) * rest, 16), 16)))
	Maler.text(hud, Vector2(g.x / 2.0, 92), LevelSkript.BOSS_NAMEN[level.nr], 20, Color.WHITE, 400)


# Die Kapsel-Leiste unten: Was leuchtet, kann man nehmen
func _male_leiste() -> void:
	var b := 122.0
	var o := Vector2(g.x / 2.0 - b * 3.0, g.y - 44)
	for i in 6:
		var r := Rect2(o + Vector2(i * b + 3, 0), Vector2(b - 6, 36))
		var dran := leiste == i + 1
		var geht := _geht_noch(i + 1)
		var farbe := Color("ffb02a") if dran and geht else (Color("8a4a3a") if dran else Color(0.1, 0.14, 0.34, 0.75))
		if dran and geht and fmod(bild_uhr, 0.4) < 0.2:
			farbe = Color("ff7a1a")
		hud.draw_style_box(UI.kasten(farbe, 10, Color.WHITE if dran else Color(0.6, 0.75, 1, 0.5), 3 if dran else 2), r)
		var stufe: int = [w["tempo"], w["rakete"], w["doppel"], w["laser"], w["begleiter"], w["schild"]][i]
		Maler.text(hud, Vector2(r.get_center().x, r.position.y + (22 if stufe > 0 else 26)), LEISTE[i], 20, Color.WHITE if geht or dran else Color(1, 1, 1, 0.45), b - 8)
		for k in stufe:
			hud.draw_circle(Vector2(r.get_center().x + (k - (stufe - 1) / 2.0) * 11.0, r.end.y - 7), 3.4, Color("9dff8a"))


func _male_nehmen() -> void:
	var m := _nehmen_ort()
	var geht := leiste > 0 and _geht_noch(leiste)
	var r := 84.0 + (5.0 * sin(bild_uhr * 9.0) if geht else 0.0)
	hud.draw_circle(m, r, Color("ff7a2a") if geht else Color(0.12, 0.14, 0.32, 0.5))
	hud.draw_arc(m, r, 0, TAU, 48, Color(1, 1, 1, 0.95 if geht else 0.4), 6, true)
	Maler.text(hud, m + Vector2(0, 0 if geht else 10), "NEHMEN" if geht else "Extra", 30 if geht else 26, Color.WHITE if geht else Color(1, 1, 1, 0.5), 160)
	if geht:
		Maler.text(hud, m + Vector2(0, 32), LEISTE[leiste - 1], 24, Color("ffe45c"), 150)
	if uhr < 2.0 and level_nr == 0:
		Maler.text(hud, Vector2(230, g.y - 150), "Finger auflegen und ziehen", 28, Color("ffe45c"), 420)


func _male_ansage() -> void:
	var m := Vector2(g.x / 2.0, g.y * 0.4)
	if boss_weg >= 0.0:
		_male_zwischenspiel()
	elif uhr < 0.0:
		Maler.text(hud, m - Vector2(0, 60), "Level %d%s" % [level_nr + 1, "" if level.stufe == 0 else "  (schwerer!)"], 34, Color.WHITE, g.x)
		Maler.text(hud, m, LevelSkript.NAMEN[level.nr], 74, Color("ffe45c"), g.x)
		Maler.text(hud, m + Vector2(0, 52), LevelSkript.SPRUECHE[level.nr], 30, Color.WHITE, g.x)
		if level_nr == 0:
			Maler.text(hud, m + Vector2(0, 98), Bestenliste.rekord_text(), 27, Color("ffd21f"), g.x)
	elif warnung and uhr < level.boss_zeit + 1.0:
		if fmod(uhr, 0.5) < 0.3:
			Maler.text(hud, m, "ACHTUNG!", 92, Color("ff4a4a"), g.x)
		Maler.text(hud, m + Vector2(0, 54), "%s kommt!" % LevelSkript.BOSS_NAMEN[level.nr], 36, Color.WHITE, g.x)
	elif ansage_uhr < 2.2:
		var a := minf((2.2 - ansage_uhr) * 3.0, 1.0)
		Maler.text(hud, m, ansage, int(64 * minf(0.6 + ansage_uhr * 4.0, 1.0)), Color(Color("ffe45c"), a), g.x)
		Maler.text(hud, m + Vector2(0, 46), ansage2, 28, Color(1, 1, 1, a), g.x)
	elif leben <= 0 and tot_uhr > 1.5:
		Maler.text(hud, m, "Du schaust zu", 50, Color("ffe45c"), g.x)
		Maler.text(hud, m + Vector2(0, 44), "Schaffen die anderen den Boss, bist du wieder dabei!", 26, Color.WHITE, g.x)


# Nach jedem Boss geht die Geschichte ein Stück weiter
func _male_zwischenspiel() -> void:
	var t := boss_weg
	var m := Vector2(g.x / 2.0, g.y * 0.24)
	if t < 1.6:
		return
	var a := minf((t - 1.6) * 2.0, 1.0)
	Maler.text(hud, m, ["BOSS BESIEGT!", "BOSS BESIEGT!", "GESCHAFFT!"][level.nr], 78, Color(Color("ffe45c"), a), g.x)
	Maler.text(hud, m + Vector2(0, 54), ["Da ist der Wal! Nichts wie rein in den Bauch.", "Jetzt steckt nur noch die Festung in seinem Kopf.", "Der Wal ist gesund und singt vor Freude!"][level.nr], 32, Color(1, 1, 1, a), g.x)
	if level.nr != 1:
		var x := lerpf(g.x + 500.0, g.x * 0.62, smoothstep(1.4, 4.2, t))
		Maler.walfisch(hud, Vector2(x, g.y * 0.62), 1.25, bild_uhr, 1.0 if level.nr == 2 else 0.0)
		if level.nr == 2:
			for i in 7:
				var u := fposmod(t * 0.5 + i / 7.0, 1.0)
				Maler.herz(hud, Vector2(x - 180 + i * 62 + sin(t * 3.0 + i) * 14, g.y * 0.5 - u * 190), 17, Color(1, 0.4, 0.6, 1.0 - u))
	if t > 4.8:
		hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0, 0, 0, clampf((t - 4.8) * 1.8, 0.0, 1.0)))


func _male_ergebnis() -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.05, 0.05, 0.18, minf(tabelle_uhr * 1.6, 0.88)))
	Maler.text(hud, Vector2(g.x / 2.0, g.y / 2.0 - 230.0), "Spiel vorbei", 74, Color("ffe45c"), g.x)
	Maler.text(hud, Vector2(g.x / 2.0, g.y / 2.0 - 180.0), "Ihr seid bis Level %d gekommen." % (level_nr + 1) if tabelle.size() > 1 else "Du bist bis Level %d gekommen." % (level_nr + 1), 30, Color.WHITE, g.x)
	for i in tabelle.size():
		var t: Dictionary = tabelle[i]
		var da := clampf(tabelle_uhr * 3.0 - 1.0 - i * 0.5, 0.0, 1.0)
		var o := Vector2(g.x / 2.0 - 400.0 + (1.0 - da) * 500.0, g.y / 2.0 - 140.0 + i * 84.0)
		if da <= 0.0:
			continue
		var meins: bool = t["nr"] == Spiel.meine_nr()
		hud.draw_style_box(UI.kasten(Color(Maler.FARBEN[posmod(t["farbe"], 10)].darkened(0.5), 0.95), 18, Color("ffe45c") if meins else Color(1, 1, 1, 0.35), 4 if meins else 2), Rect2(o, Vector2(800, 74)))
		_mini_schiff(o + Vector2(66, 40), t, 0.84)
		Maler.text(hud, o + Vector2(140, 48), t["name"], 34)
		Maler.text(hud, o + Vector2(500, 46), "%d abgeschossen" % t["kaputt"], 22, Color(1, 1, 1, 0.8), 230)
		Maler.text(hud, o + Vector2(700, 51), str(t["punkte"]), 40, Color("ffe45c"), 190)


# =================================================================
#  KNÖPFE: PAUSE UND ERGEBNIS
# =================================================================

func _leere_knoepfe() -> void:
	for k in knoepfe.get_children():
		k.queue_free()


func _ergebnis_knoepfe() -> void:
	if not is_inside_tree() or tabelle.is_empty():
		return
	_leere_knoepfe()
	if Spiel.ist_online():
		if Netz.bin_chef():
			UI.knopf(knoepfe, "Zur Lobby", Rect2(300, 606, 300, 92), Color("2f6fe0"), 36, func(): Netz.wuensche("lobby"))
			UI.knopf(knoepfe, "Nochmal!", Rect2(630, 606, 350, 92), Color("ff4f79"), 44, func(): Netz.wuensche("start"))
		else:
			UI.schild(knoepfe, "Gleich geht es weiter ...", Rect2(240, 606, 720, 92), 38)
			UI.knopf(knoepfe, "Raus", Rect2(1010, 610, 200, 84), Color("2f6fe0"), 32, _raus)
	else:
		UI.knopf(knoepfe, "Zum Start", Rect2(300, 606, 300, 92), Color("2f6fe0"), 36, _raus)
		UI.knopf(knoepfe, "Nochmal!", Rect2(630, 606, 350, 92), Color("ff4f79"), 44, func(): Spiel.partie.start())


func _oeffne_pause() -> void:
	if pause_offen:
		return
	pause_offen = true
	finger.clear()
	if not Spiel.ist_online():
		Spiel.pause = true
	UI.knopf(knoepfe, "Weiter", Rect2(440, 190, 400, 100), Color("ff4f79"), 46, _schliesse_pause)
	var m := UI.knopf(knoepfe, "", Rect2(440, 310, 192, 90), Color("6a4fd0"), 28, func(): Spiel.setze_musik(not Spiel.musik_an))
	var t := UI.knopf(knoepfe, "", Rect2(648, 310, 192, 90), Color("6a4fd0"), 28, func(): Spiel.setze_toene(not Spiel.toene_an))
	var a := UI.knopf(knoepfe, "", Rect2(440, 420, 400, 90), Color("38a06a"), 28, Spiel.setze_automatik)
	var beschrifte := func():
		UI.beschrifte(m, "Musik an" if Spiel.musik_an else "Musik aus")
		UI.beschrifte(t, "Töne an" if Spiel.toene_an else "Töne aus")
		UI.beschrifte(a, "Extras: automatisch" if Spiel.automatik else "Extras: selbst wählen")
	for k in [m, t, a]:
		k.pressed.connect(beschrifte)
	beschrifte.call()
	UI.knopf(knoepfe, "Raus hier", Rect2(440, 530, 400, 90), Color("2f6fe0"), 38, _raus)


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
