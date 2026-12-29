extends Node2D
# DAS RENNEN: Steuerung, Kamera, alle Figuren, Überraschungen, Effekte und Anzeigen.
# Die Regeln für Laufen und Springen stehen in koerper.gd, die Strecke in strecke.gd.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const StreckeSkript := preload("res://strecke.gd")
const KoerperSkript := preload("res://koerper.gd")
const BotSkript := preload("res://bot.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var dinge_vorne := ["gummi", "gummi", "sahne", "riese"]          # was man vorne aus der Kiste bekommt
var dinge_hinten := ["chili", "chili", "sahne", "sahne", "riese"]  # hinten gibt es Besseres
var sahne_dauer := 3.0
var kamera_zoom := 1.18        # größer = näher dran
var klatsch_warnung := 1.0     # so lange sieht man den Schatten, bevor die Klatsche kommt
var klatsch_pause := 7.0       # etwa so oft zielt sie auf den Ersten
var klau_sterne := 3           # wer jemandem auf den Kopf hüpft, klaut so viele Sterne
var wackel_staerke := 1.0      # wie doll das Bild bei Rumms wackelt
# ================================================================

const VORLAUF := 4.0
const MAX_TEILCHEN := 130

var strecke
var uhr := -VORLAUF          # die eigene Rennuhr (0 = Start)
var bild_uhr := 0.0
var ich := 1
var figuren := {}            # Nummer -> siehe _neue_figur()
var ich_dabei := true

var welt: Node2D             # wird mit der Kamera verschoben
var ebene_hinten: Node2D
var ebene_vorne: Node2D
var hud: Control
var kamera := Vector2(0, 360)
var wackeln := 0.0
var teilchen := []           # {"p", "v", "farbe", "r", "zeit", "art"}
var sprueche := []           # {"p", "text", "zeit", "farbe"}
var gummis := []             # {"p", "von", "ab"}
var sahne_bis := 0.0         # so lange ist MEIN Bildschirm voller Sahne
var sahne_kleckse := []
var klatschen := []          # {"x", "y", "ab", "zu"}
var klatsch_uhr := 7.0
var zoom := 1.18
var bedrohung := 0.0         # 0 = Löffel weit weg, 1 = ganz nah
var herz_uhr := 0.0
var holte_aus := false
var ansage := ""             # große Schrift in der Mitte, z.B. "ENDSPURT!"
var ansage_uhr := 9.0
var endspurt := false
var voller_schwung := false
var dunkel: GradientTexture2D   # nur in der Runde "Licht aus!"
var letzte_zahl := 9
var melde_uhr := 0.0
var platz := 1

# Finger auf dem Bildschirm: Nummer -> "links"/"rechts"/"sprung"/"ding"
var finger := {}
var hat_touch := false
var sprung_taste := false
var ding_taste := false

var tabelle := []            # Ergebnis der Runde
var tabelle_uhr := 0.0
var ehrung := {}
var knoepfe: Control         # Knöpfe bei Pause und Siegerehrung
var pause_offen := false


func _ready() -> void:
	var d: Dictionary = Spiel.runde_daten
	ich = Spiel.meine_nr()
	hat_touch = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	strecke = StreckeSkript.new(d["saat"], d["runde"])
	for nr in d["spieler"]:
		_neue_figur(nr, d["spieler"][nr])
	ich_dabei = figuren.has(ich)
	if strecke.motto == "nacht":
		var verlauf := Gradient.new()
		verlauf.offsets = PackedFloat32Array([0.0, 0.17, 0.33])
		verlauf.colors = PackedColorArray([Color(0.05, 0.02, 0.16, 0), Color(0.05, 0.02, 0.16, 0.1), Color(0.05, 0.02, 0.16, 0.95)])
		dunkel = GradientTexture2D.new()
		dunkel.gradient = verlauf
		dunkel.width = 512
		dunkel.height = 512
		dunkel.fill = GradientTexture2D.FILL_RADIAL
		dunkel.fill_from = Vector2(0.5, 0.5)
		dunkel.fill_to = Vector2(1.0, 0.5)

	welt = Node2D.new()
	add_child(welt)
	ebene_hinten = Node2D.new()
	ebene_hinten.draw.connect(_male_hinten)
	welt.add_child(ebene_hinten)
	_baue_kueche()
	ebene_vorne = Node2D.new()
	ebene_vorne.draw.connect(_male_vorne)
	welt.add_child(ebene_vorne)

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

	Spiel.turnier_ereignis.connect(_bei_turnier)
	Netz.effekt_da.connect(_effekt)
	Netz.raum_neu.connect(_raum_neu)
	Spiel.musik("musik_rennen")
	kamera = Vector2(150, 360)
	# Daumen, die schon vor dem Start auf dem Bildschirm liegen, zählen auch
	for nr in Spiel.finger_orte:
		var zone := _zone(Spiel.finger_orte[nr])
		if zone in ["links", "rechts"]:
			finger[nr] = zone


func _neue_figur(nr: int, s: Dictionary) -> void:
	var platz_nr := figuren.size()
	var f := {"name": s["name"], "farbe": s["farbe"], "k": null, "bot": null,
		"start": 150.0 - platz_nr * 56.0, "pos": Vector2(150.0 - platz_nr * 56.0, 540), "v": Vector2.ZERO, "blick": 1.0, "z": 1, "sterne": 0,
		"stauch": 1.0, "stauch_v": 0.0, "neig": 0.0, "neig_v": 0.0, "gross": 1.0, "ding_uhr": 0.0, "gemeldet": false, "letzter_ort": null}
	if nr == ich or Spiel.bots.has(nr):
		var k = KoerperSkript.new()
		k.pos = f["pos"]
		k.stelle_ein(strecke.motto)
		k.immun = 2.5   # am Start stehen alle dicht beieinander: erst mal geschützt
		f["k"] = k
	if Spiel.bots.has(nr):
		f["bot"] = BotSkript.new()
		f["bot"].koennen = Spiel.bots[nr]
	figuren[nr] = f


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
			if zone == "sprung":
				sprung_taste = true
			elif zone == "ding":
				ding_taste = true
		else:
			finger.erase(event.index)
	elif event is InputEventScreenDrag and finger.get(event.index, "") in ["links", "rechts"]:
		finger[event.index] = "links" if event.position.x < _lenk_mitte() else "rechts"
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_UP, KEY_W:
				sprung_taste = true
			KEY_E, KEY_SHIFT, KEY_ENTER:
				ding_taste = true
			KEY_ESCAPE:
				if pause_offen:
					_schliesse_pause()
				elif ehrung.is_empty():
					_oeffne_pause()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A:
				sprung_taste = true
			JOY_BUTTON_X, JOY_BUTTON_B:
				ding_taste = true


func _lenk_mitte() -> float:
	return 200.0


func _ding_ort() -> Vector2:
	var g := get_viewport_rect().size
	return Vector2(g.x - 330.0, g.y - 105.0)


func _sprung_ort() -> Vector2:
	var g := get_viewport_rect().size
	return Vector2(g.x - 145.0, g.y - 150.0)


# Welcher "Knopf" ist an dieser Stelle? Die Zonen sind viel größer als die gemalten Knöpfe.
func _zone(p: Vector2) -> String:
	var g := get_viewport_rect().size
	if p.x > g.x - 130.0 and p.y < 110.0:
		return "pause"
	if p.distance_to(_ding_ort()) < 90.0:
		return "ding"
	if p.x < g.x * 0.42:
		return "links" if p.x < _lenk_mitte() else "rechts"
	return "sprung"


func _meine_eingabe() -> Dictionary:
	var r := 0.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or "links" in finger.values() or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		r -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or "rechts" in finger.values() or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		r += 1.0
	var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(stick) > 0.25:
		r = stick
	var haelt := "sprung" in finger.values() or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP) \
		or Input.is_key_pressed(KEY_W) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	var e := {"richtung": r, "sprung": sprung_taste, "haelt": haelt or sprung_taste}
	sprung_taste = false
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
		sprung_taste = false
		ding_taste = false
		return
	_treibe_loeffel(delta)
	_klatsche(delta)
	for nr in figuren:
		var f: Dictionary = figuren[nr]
		if f["k"] == null:
			continue
		var e := {}
		if f["bot"] != null:
			e = f["bot"].denke(f["k"], strecke, uhr, delta)
			f["ding_uhr"] -= delta
			if not f["k"].ding.is_empty() and f["ding_uhr"] < 0.0:
				_benutze_ding(nr)
		elif nr == ich:
			e = _meine_eingabe()
			if ding_taste:
				_benutze_ding(nr)
			ding_taste = false
		f["k"].schritt(delta, e, strecke, uhr)
		_uebernimm_koerper(nr)
		_werte_aus(nr)
	_begegnungen()
	if Spiel.ist_online() and ich_dabei:
		melde_uhr += delta
		if melde_uhr >= Netz.TAKT:
			melde_uhr = 0.0
			var k = figuren[ich]["k"]
			Netz.hier_bin_ich.rpc_id(1, PackedFloat32Array([k.pos.x, k.pos.y, k.v.x, k.v.y, k.blick, figuren[ich]["z"], k.sterne]))


# Der Löffel jagt den Hintersten, der noch läuft. Dazu Sirene, Wusch und Herzklopfen.
func _treibe_loeffel(delta: float) -> void:
	var hinterster := INF
	for f in figuren.values():
		if not f["z"] & (32 | 64) and f["pos"].x > strecke.loeffel_x(uhr) - 300.0:
			hinterster = minf(hinterster, f["pos"].x)
	strecke.treibe_loeffel(delta, uhr, hinterster if hinterster < INF else 0.0)
	var laeuft: bool = ich_dabei and not figuren[ich]["z"] & (32 | 64)
	var abstand: float = figuren[ich]["pos"].x - strecke.loeffel_x(uhr) if laeuft else INF
	bedrohung = lerpf(bedrohung, clampf(1.0 - (abstand - 300.0) / 550.0, 0.0, 1.0) if laeuft else 0.0, 1.0 - exp(-3.0 * delta))
	var holt: bool = strecke.holt_aus(uhr)
	if holt and not holte_aus and abstand < 1000.0:
		Spiel.ton("alarm")
	elif holte_aus and not holt and abstand < 1000.0:
		Spiel.ton("wusch")
		_rumms(10.0)
	holte_aus = holt
	herz_uhr -= delta
	if abstand < 520.0 and herz_uhr <= 0.0:
		herz_uhr = lerpf(0.32, 0.8, clampf(abstand / 520.0, 0.0, 1.0))
		Spiel.ton("herz")
	if laeuft:
		if not endspurt and figuren[ich]["pos"].x > strecke.ziel_x - 1700.0:
			endspurt = true
			_sage_an("ENDSPURT!")
		var schwung: float = figuren[ich]["k"].schwung
		if schwung >= 1.0 and not voller_schwung:
			_spruch(figuren[ich]["pos"] + Vector2(0, -90), "Voller Schwung!", Color("5ff0ff"))
			Spiel.ton("turbo", 1.3)
		voller_schwung = schwung >= 1.0
		Spiel.musik_tempo(1.0 + 0.05 * schwung + (0.12 if endspurt else 0.0))
	else:
		Spiel.musik_tempo(1.0)


func _sage_an(t: String) -> void:
	ansage = t
	ansage_uhr = 0.0


# Wer vorne liegt, hat keine Ruhe: Von oben kommt die Klatsche. Der Schatten zeigt, wo.
func _klatsche(delta: float) -> void:
	klatsch_uhr -= delta
	if klatsch_uhr <= 0.0:
		klatsch_uhr = 0.3
		for nr in figuren:
			var f: Dictionary = figuren[nr]
			if f["k"] == null or f["z"] & (16 | 32 | 64 | 128) or _platz_von(nr) != 1 or f["pos"].x < 900.0:
				continue
			var x: float = f["pos"].x + clampf(f["v"].x, 0.0, 700.0) * klatsch_warnung
			var y := _boden_unter(Vector2(x, f["pos"].y - 170.0))
			if y < strecke.WASSER_Y and x < strecke.ziel_x - 250.0:
				klatsch_uhr = klatsch_pause * randf_range(0.75, 1.25)
				_sende_effekt(nr, "klatsche", {"x": x, "y": y})
				break
	for kl in klatschen:
		if kl["zu"] or uhr - kl["ab"] < klatsch_warnung:
			continue
		kl["zu"] = true
		var o := Vector2(kl["x"], kl["y"])
		_staub(o, 14, Color(1, 1, 1, 0.8))
		if absf(o.x - kamera.x) < 800.0:
			Spiel.ton("klatsch")
			_rumms(13.0)
		for nr in figuren:
			var k = figuren[nr]["k"]
			if k == null or k.im_ziel or k.raus:
				continue
			var weg: float = absf(k.pos.x - o.x)
			if weg < 80.0 and k.pos.y > o.y - 260.0:
				if k.wird_platt():
					_plattgedrueckt(nr)
			elif weg < 170.0 and k.immun <= 0.0 and k.blase <= 0.0:
				k.war_knapp()
				_zeige_knapp(nr)
	klatschen = klatschen.filter(func(kl): return uhr - kl["ab"] < klatsch_warnung + 0.7)


func _zeige_knapp(nr: int) -> void:
	var k = figuren[nr]["k"]
	if nr != ich:
		return
	_spruch(k.pos + Vector2(0, -90), "KNAPP! +%d" % k.knapp_sterne, Color("ffe45c"))
	_funken(k.pos + Vector2(0, -30))
	Spiel.ton("knapp")


func _zaehle_an() -> void:
	var zahl := int(ceil(-uhr))
	if zahl != letzte_zahl and zahl >= 0:
		letzte_zahl = zahl
		if zahl > 0 and zahl <= 3:
			Spiel.ton("zaehlen")
		elif zahl == 0:
			Spiel.ton("los")
			Spiel.brumm(60)


# Vom Körper in die Figur übertragen (Zustand als eine Zahl, damit er schnell durchs Netz passt)
func _uebernimm_koerper(nr: int) -> void:
	var f: Dictionary = figuren[nr]
	var k = f["k"]
	f["pos"] = k.pos
	f["v"] = k.v
	f["blick"] = k.blick
	f["sterne"] = k.sterne
	f["z"] = (1 if k.auf_platte >= 0 else 0) | (2 if k.turbo > 0 else 0) | (4 if k.riese > 0 else 0) | (8 if k.platt > 0 else 0) \
		| (16 if k.blase > 0 else 0) | (32 if k.im_ziel else 0) | (64 if k.raus else 0) | (128 if k.betaeubt > 0 else 0) | (256 if k.immun > 0 else 0)


func _werte_aus(nr: int) -> void:
	var f: Dictionary = figuren[nr]
	var k = f["k"]
	var meins := nr == ich
	for was in k.ereignisse:
		match was:
			"sprung", "doppel":
				f["stauch_v"] = 7.0
				_staub(k.pos, 5 if was == "sprung" else 8, Color(1, 1, 1, 0.8))
			"landung":
				f["stauch_v"] = -7.0
				_staub(k.pos, 5, Color(1, 1, 1, 0.7))
			"toaster":
				f["stauch_v"] = 11.0
				_staub(k.pos, 10, Color("ffb01f"))
			"platsch":
				_spritzer(Vector2(k.pos.x, strecke.WASSER_Y - 10), 16, Color("8fd8ff"))
			"autsch":
				_spritzer(k.pos + Vector2(0, -20), 12, Maler.FARBEN[f["farbe"]])
				if meins:
					_rumms(9.0)
					Spiel.brumm(80)
			"stern":
				if meins:
					_funken(k.pos + Vector2(0, -30))
			"kiste":
				if k.ding.is_empty():
					k.ding = _wuerfle_ding(nr)
					f["ding_uhr"] = randf_range(0.8, 4.0)
				if meins:
					_funken(k.pos + Vector2(0, -60))
			"ziel":
				# Wer weiter hinten starten musste, bekommt den Rückstand gutgeschrieben
				_melde_fertig(nr, uhr - (150.0 - f["start"]) / k.tempo)
				for i in 30:
					_teil(k.pos + Vector2(0, -40), Vector2(randf_range(-320, 320), randf_range(-700, -200)), Maler.FARBEN[i % 10], randf_range(5, 9), 1.6, "konfetti")
			"entwischt":
				_spruch(k.pos + Vector2(80, -110), "Gerade noch entwischt!", Color("ffe45c"))
				for i in 12:
					_teil(k.pos + Vector2(0, -30), Vector2(randf_range(-300, 500), randf_range(-600, -150)), Color("ffe45c"), randf_range(8, 13), 0.9, "stern")
				if meins:
					_rumms(18.0)
					Spiel.brumm(200)
			"knapp":
				_zeige_knapp(nr)
			"raus":
				_melde_fertig(nr, -1.0)
				_spritzer(k.pos + Vector2(0, -20), 22, Maler.FARBEN[f["farbe"]])
				_spruch(k.pos + Vector2(60, -90), "Gelöffelt!", Color("ffe45c"))
				if meins:
					_rumms(18.0)
					Spiel.brumm(200)
		# Töne: die eigenen laut, von den anderen nur, was in der Nähe Spaß macht
		var klang: String = {"raus": "loeffel"}.get(was, was)
		if was == "knapp":
			continue
		if meins:
			Spiel.ton(klang, randf_range(0.94, 1.08) if was != "ziel" else 1.0)
		elif was in ["raus", "toaster", "autsch", "platsch"] and absf(k.pos.x - kamera.x) < 700.0:
			Spiel.ton(klang, randf_range(1.1, 1.3))


func _melde_fertig(nr: int, zeit: float) -> void:
	var f: Dictionary = figuren[nr]
	if f["gemeldet"]:
		return
	f["gemeldet"] = true
	if Spiel.ist_online():
		Netz.melde.rpc_id(1, "fertig", {"zeit": zeit, "sterne": f["k"].sterne})
	else:
		Spiel.turnier.spieler[nr]["x"] = f["pos"].x
		Spiel.turnier.fertig(nr, zeit, f["k"].sterne)


# Jemandem auf den Kopf hüpfen, Riesen, Kaugummis
func _begegnungen() -> void:
	for nr in figuren:
		var f: Dictionary = figuren[nr]
		var k = f["k"]
		if k == null or k.raus or k.im_ziel or k.blase > 0.0:
			continue
		for anderer in figuren:
			if anderer == nr:
				continue
			var a: Dictionary = figuren[anderer]
			var weg: Vector2 = k.pos - a["pos"]
			var breit := 40.0 if not a["z"] & 4 else 70.0
			if absf(weg.x) > breit or absf(weg.y) > 100.0 or a["z"] & (16 | 32 | 64):
				continue
			if a["z"] & 4 and weg.y > -75.0 and k.wird_platt():   # ein Riese kommt!
				_plattgedrueckt(nr)
			elif k.v.y > 140.0 and weg.y < -16.0 and weg.y > -62.0 and not a["z"] & (4 | 8):
				k.v.y = -780.0
				k.doppel_frei = true
				f["stauch_v"] = 8.0
				if a["z"] & 256:   # der ist gerade geschützt: nur abprallen
					Spiel.ton("plopp")
				else:
					a["z"] |= 8
					var beute := mini(klau_sterne, a["sterne"])
					k.sterne += beute
					k.schwung = minf(k.schwung + 0.3, 1.0)
					if beute > 0 and nr == ich:
						_spruch(k.pos + Vector2(0, -120), "Geklaut! +%d" % beute, Color("ffe45c"))
						Spiel.ton("klau")
					_effekt(nr, "platt", {"an": anderer})
					if Spiel.ist_online():
						Netz.melde.rpc_id(1, "platt", {"an": anderer})
		for g in gummis:
			if (g["von"] != nr or bild_uhr - g["seit"] > 1.5) and k.klebt <= 0.0 and k.pos.distance_to(g["p"]) < 34.0 and k.immun <= 0.0:
				k.klebt = 1.6
				k.immun = 1.8
				if nr == ich:
					Spiel.ton("gummi", 0.8)
				_spruch(k.pos + Vector2(0, -80), "Kleb!", Color("ff8fd6"))
				_spritzer(k.pos, 8, Color("ff8fd6"))


func _plattgedrueckt(nr: int) -> void:
	var f: Dictionary = figuren[nr]
	f["stauch_v"] = -14.0
	_spritzer(f["pos"] + Vector2(0, -10), 10, Maler.FARBEN[f["farbe"]])
	_spruch(f["pos"] + Vector2(0, -70), ["Platsch!", "Flatsch!", "Quetsch!"].pick_random(), Color.WHITE)
	if nr == ich:
		_rumms(12.0)
		Spiel.brumm(120)
	if absf(f["pos"].x - kamera.x) < 800.0:
		Spiel.ton("platt", randf_range(0.9, 1.15))


# ---------- Überraschungen ----------

func _platz_von(nr: int) -> int:
	var p := 1
	for a in figuren:
		if a != nr and not figuren[a]["z"] & 64 and figuren[a]["pos"].x > figuren[nr]["pos"].x:
			p += 1
	return p


func _wuerfle_ding(nr: int) -> String:
	if figuren.size() == 1:
		return ["chili", "chili", "riese"].pick_random()
	return (dinge_vorne if _platz_von(nr) <= ceili(figuren.size() / 3.0) else dinge_hinten).pick_random()


func _benutze_ding(nr: int) -> void:
	var f: Dictionary = figuren[nr]
	var k = f["k"]
	if k.ding.is_empty() or k.blase > 0.0 or k.raus or k.im_ziel or k.betaeubt > 0.0:
		return
	var was: String = k.ding
	k.ding = ""
	match was:
		"chili":
			k.turbo = k.turbo_dauer
			k.v.x = k.blick * k.tempo * 1.6
			_spruch(k.pos + Vector2(0, -80), "SCHARF!", Color("ff5a3b"))
		"riese":
			k.riese = k.riesen_dauer
			_spruch(k.pos + Vector2(0, -110), "RIESIG!", Color("ff5a5a"))
		"sahne":
			# trifft alle, die weiter vorne sind. Ist man selbst Erster, dann alle anderen
			var ziele := []
			for a in figuren:
				if a != nr and figuren[a]["pos"].x > k.pos.x:
					ziele.append(a)
			if ziele.is_empty():
				ziele = figuren.keys()
				ziele.erase(nr)
			_sende_effekt(nr, "sahne", {"an": ziele})
		"gummi":
			_sende_effekt(nr, "gummi", {"x": k.pos.x - k.blick * 30.0, "y": k.pos.y if k.auf_platte >= 0 else _boden_unter(k.pos)})
	if nr == ich or absf(k.pos.x - kamera.x) < 700.0:
		if was in ["chili", "riese"]:
			Spiel.ton("turbo" if was == "chili" else "riese")


func _boden_unter(p: Vector2) -> float:
	var y := 2000.0
	for i in strecke.nahe_platten(p.x):
		var r: Rect2 = strecke.platte(i, uhr)
		if p.x > r.position.x and p.x < r.end.x and r.position.y > p.y - 10.0:
			y = minf(y, r.position.y)
	return y


func _sende_effekt(von: int, art: String, daten: Dictionary) -> void:
	_effekt(von, art, daten)
	if Spiel.ist_online():
		Netz.melde.rpc_id(1, art, daten)


# Etwas ist passiert: bei mir, bei einem Computer oder (übers Netz) bei jemand anderem
func _effekt(von: int, art: String, daten: Dictionary) -> void:
	if not is_inside_tree():
		return
	match art:
		"platt":
			var wen: int = int(daten.get("an", 0))
			if figuren.has(wen):
				var k = figuren[wen]["k"]
				if k == null or k.wird_platt():
					_plattgedrueckt(wen)
					if k != null:
						k.sterne -= mini(klau_sterne, k.sterne)
						for i in 3:
							_teil(k.pos + Vector2(0, -30), Vector2(randf_range(-250, 250), -500), Color("ffe45c"), 11, 0.8, "stern")
		"klatsche":
			klatschen.append({"x": float(daten.get("x", 0)), "y": float(daten.get("y", 0)), "ab": uhr, "zu": false})
			if absf(float(daten.get("x", 0)) - kamera.x) < 900.0:
				Spiel.ton("pfiff")
			if figuren.has(von) and figuren[von]["bot"] != null and randf() < figuren[von]["bot"].koennen:
				figuren[von]["bot"]._traeumt = 0.5   # gemerkt: schnell bremsen!
		"sahne":
			var an = daten.get("an", [])
			if an is Array and ich in an and ich_dabei and not figuren[ich]["z"] & (32 | 64):
				sahne_bis = bild_uhr + sahne_dauer
				sahne_kleckse.clear()
				for i in 9:
					sahne_kleckse.append([Vector2(randf(), randf()), randf_range(70, 150)])
				Spiel.ton("sahne")
				Spiel.brumm(60)
			elif von == ich:
				Spiel.ton("sahne")
			if an is Array:
				for a in an:
					if figuren.has(a):
						_spritzer(figuren[a]["pos"] + Vector2(0, -40), 9, Color("fffbe8"))
						if figuren[a]["bot"] != null:
							figuren[a]["bot"]._traeumt = randf_range(0.5, 1.2)
		"gummi":
			gummis.append({"p": Vector2(float(daten.get("x", 0)), float(daten.get("y", 0))), "von": von, "seit": bild_uhr})
			if absf(float(daten.get("x", 0)) - kamera.x) < 800.0:
				Spiel.ton("gummi")


# =================================================================
#  JEDES BILD
# =================================================================

func _process(delta: float) -> void:
	bild_uhr += delta
	ansage_uhr += delta
	for nr in figuren.keys():
		var f: Dictionary = figuren[nr]
		if f["k"] == null:
			_folge_netz(nr, delta)
		_wabbel(f, delta)
	_bewege_teilchen(delta)
	_kamera(delta)
	if ich_dabei:
		platz = _platz_von(ich)
	if not tabelle.is_empty():
		tabelle_uhr += delta
	hud.size = get_viewport_rect().size
	knoepfe.position = (hud.size - Vector2(1280, 720)) / 2.0
	queue_redraw()
	ebene_hinten.queue_redraw()
	ebene_vorne.queue_redraw()
	hud.queue_redraw()


# Die anderen kommen 15 Mal pro Sekunde übers Netz. Dazwischen laufen sie weiter und gleiten weich.
func _folge_netz(nr: int, delta: float) -> void:
	var f: Dictionary = figuren[nr]
	var neu = Netz.orte.get(nr)
	if neu != null and (f["letzter_ort"] == null or neu != f["letzter_ort"]):
		var alt_z: int = f["z"]
		f["letzter_ort"] = neu
		f["ziel_pos"] = Vector2(neu[0], neu[1])
		f["v"] = Vector2(neu[2], neu[3])
		f["blick"] = neu[4]
		f["z"] = int(neu[5])
		f["sterne"] = int(neu[6])
		var nah := absf(f["pos"].x - kamera.x) < 750.0
		if f["z"] & 64 and not alt_z & 64:
			_spritzer(f["pos"] + Vector2(0, -20), 22, Maler.FARBEN[f["farbe"]])
			_spruch(f["pos"] + Vector2(60, -90), "Gelöffelt!", Color("ffe45c"))
			if nah:
				Spiel.ton("loeffel", 1.1)
		if f["z"] & 16 and not alt_z & 16 and f["pos"].y > strecke.WASSER_Y - 80.0:
			_spritzer(Vector2(f["pos"].x, strecke.WASSER_Y - 10), 14, Color("8fd8ff"))
		if f["z"] & 1 and not alt_z & 1:
			f["stauch_v"] = -6.0
		elif alt_z & 1 and not f["z"] & 1:
			f["stauch_v"] = 6.0
	if not f.has("ziel_pos"):
		return
	if not f["z"] & (16 | 32 | 64):
		f["ziel_pos"] += f["v"] * delta
	if f["pos"].distance_to(f["ziel_pos"]) > 500.0:
		f["pos"] = f["ziel_pos"]
	f["pos"] = f["pos"].lerp(f["ziel_pos"], 1.0 - exp(-16.0 * delta))


# Götterspeise wabbelt nach: zwei kleine Federn für "platt/lang" und "schräg"
func _wabbel(f: Dictionary, delta: float) -> void:
	var d := minf(delta, 0.033)
	var ziel := 0.38 if f["z"] & 8 else (1.0 + clampf(absf(f["v"].y) / 3500.0, 0.0, 0.22) if not f["z"] & 1 else 1.0)
	f["stauch_v"] += ((ziel - f["stauch"]) * 260.0 - f["stauch_v"] * 11.0) * d
	f["stauch"] = clampf(f["stauch"] + f["stauch_v"] * d, 0.35, 1.65)
	var schraeg: float = clampf(-f["v"].x / 1100.0, -0.5, 0.5)
	f["neig_v"] += ((schraeg - f["neig"]) * 160.0 - f["neig_v"] * 9.0) * d
	f["neig"] = clampf(f["neig"] + f["neig_v"] * d, -0.9, 0.9)
	f["gross"] = move_toward(f["gross"], 1.95 if f["z"] & 4 else 1.0, delta * 4.0)


func _kamera(delta: float) -> void:
	var wem := ich
	# Wer draußen oder im Ziel ist (oder zuschaut), sieht dem Besten zu, der noch läuft
	if not ich_dabei or figuren[ich]["z"] & 64 or (figuren[ich]["z"] & 32 and tabelle.is_empty() and uhr > 0.0):
		var bester := -INF
		for nr in figuren:
			if not figuren[nr]["z"] & (32 | 64) and figuren[nr]["pos"].x > bester:
				bester = figuren[nr]["pos"].x
				wem = nr
	if not figuren.has(wem):
		wem = figuren.keys()[0] if not figuren.is_empty() else 0
	if figuren.has(wem):
		var f: Dictionary = figuren[wem]
		var ziel: Vector2 = f["pos"] + Vector2(lerpf(170.0, -10.0, bedrohung) + clampf(f["v"].x * 0.25, -60.0, 120.0), 0)
		ziel.y = clampf(f["pos"].y - 105.0, 200.0, 445.0)
		if absf(ziel.x - kamera.x) > 2500.0:
			kamera.x = ziel.x
		kamera.x = lerpf(kamera.x, ziel.x, 1.0 - exp(-7.0 * delta))
		kamera.y = lerpf(kamera.y, ziel.y, 1.0 - exp(-4.0 * delta))
	wackeln = maxf(wackeln - delta * 40.0, 0.0)
	var g := get_viewport_rect().size
	zoom = kamera_zoom * lerpf(1.0, 0.84, bedrohung)   # ist der Löffel nah, sieht man mehr
	welt.scale = Vector2.ONE * zoom
	welt.position = (g / 2.0 - kamera * zoom + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * wackeln * wackel_staerke).round()


func _rumms(staerke: float) -> void:
	wackeln = maxf(wackeln, staerke)


# ---------- Teilchen ----------

func _teil(p: Vector2, v: Vector2, farbe: Color, r: float, zeit: float, art := "punkt") -> void:
	if teilchen.size() < MAX_TEILCHEN and absf(p.x - kamera.x) < 1100.0:
		teilchen.append({"p": p, "v": v, "farbe": farbe, "r": r, "zeit": zeit, "lang": zeit, "art": art})


func _staub(p: Vector2, anzahl: int, farbe: Color) -> void:
	for i in anzahl:
		_teil(p, Vector2(randf_range(-130, 130), randf_range(-90, -10)), farbe, randf_range(4, 9), 0.4, "staub")


func _spritzer(p: Vector2, anzahl: int, farbe: Color) -> void:
	for i in anzahl:
		_teil(p, Vector2(randf_range(-330, 330), randf_range(-560, -80)), farbe.lightened(randf_range(0, 0.3)), randf_range(4, 11), randf_range(0.5, 0.9))


func _funken(p: Vector2) -> void:
	for i in 6:
		_teil(p, Vector2.from_angle(i * TAU / 6.0) * 170.0, Color("ffe45c"), 9.0, 0.35, "stern")


func _spruch(p: Vector2, t: String, farbe: Color) -> void:
	if sprueche.size() < 8:
		sprueche.append({"p": p, "text": t, "zeit": 0.0, "farbe": farbe})


func _bewege_teilchen(delta: float) -> void:
	var bleiben := []
	for t in teilchen:
		t["zeit"] -= delta
		if t["zeit"] > 0.0:
			t["p"] += t["v"] * delta
			if t["art"] in ["punkt", "konfetti"]:
				t["v"].y += (1500.0 if t["art"] == "punkt" else 500.0) * delta
			bleiben.append(t)
	teilchen = bleiben
	var weiter := []
	for s in sprueche:
		s["zeit"] += delta
		if s["zeit"] < 1.0:
			weiter.append(s)
	sprueche = weiter
	# Voller Schwung zieht einen Funkenschweif hinter sich her
	if voller_schwung and ich_dabei and not figuren[ich]["z"] & (32 | 64) and randf() < delta * 30.0:
		_teil(figuren[ich]["pos"] + Vector2(-20, randf_range(-36, -4)), Vector2(-120, randf_range(-40, 20)), [Color("5ff0ff"), Color.WHITE].pick_random(), randf_range(5, 10), 0.4, "staub")
	# Turbo-Flammen und Lauf-Staub
	for f in figuren.values():
		if f["z"] & 2 and randf() < delta * 40.0:
			_teil(f["pos"] + Vector2(-f["blick"] * 24.0, randf_range(-34, -4)), Vector2(-f["blick"] * 130.0, randf_range(-60, 20)), [Color("ff5a1f"), Color("ffc21f")].pick_random(), randf_range(6, 13), 0.35, "staub")


# =================================================================
#  MALEN: DIE KÜCHE
# =================================================================

func _draw() -> void:   # Hintergrund: Kacheln, Fenster und Regale (bewegen sich langsamer als vorne)
	var g := get_viewport_rect().size
	var abend: bool = strecke.motto in ["mond", "nacht"]
	var farben: Array = {"mond": [Color("5a4fa8"), Color("a86fc0")], "nacht": [Color("5a4fa8"), Color("a86fc0")],
		"turbo": [Color("ffb84f"), Color("ff6f5a")], "butter": [Color("fff0a8"), Color("ffc86a")]}.get(strecke.motto, [Color("ffd9a8"), Color("ff9fb2")])
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(g.x, 0), g, Vector2(0, g.y)]),
		PackedColorArray([farben[0], farben[0], farben[1], farben[1]]))
	var x0 := -fposmod(kamera.x * 0.25, 110.0)
	for i in int(g.x / 110.0) + 3:
		draw_line(Vector2(x0 + i * 110.0, 0), Vector2(x0 + i * 110.0, g.y), Color(1, 1, 1, 0.22), 4)
	var y0 := -fposmod(kamera.y * 0.25, 110.0)
	for i in int(g.y / 110.0) + 3:
		draw_line(Vector2(0, y0 + i * 110.0), Vector2(g.x, y0 + i * 110.0), Color(1, 1, 1, 0.22), 4)
	var weite := 760.0
	var start := int(floor(kamera.x * 0.45 / weite)) - 1
	for i in range(start, start + int(g.x / weite) + 3):
		var x := i * weite - kamera.x * 0.45 + 120.0
		var y := g.y / 2.0 - 60.0 - (kamera.y - 360.0) * 0.45
		match posmod(i, 3):
			0:   # Fenster
				draw_rect(Rect2(x, y - 190, 300, 250), Color("fff6e0"))
				draw_rect(Rect2(x + 16, y - 174, 268, 218), Color("9fe0ff") if not abend else Color("1d1a4f"))
				draw_circle(Vector2(x + 205, y - 110), 36, Color("fff2a0"))
				if abend:   # Mondkrater und Sterne
					draw_circle(Vector2(x + 195, y - 118), 8, Color("e0cf78"))
					draw_circle(Vector2(x + 215, y - 98), 6, Color("e0cf78"))
					for k in 5:
						draw_circle(Vector2(x + 40 + k * 22, y - 150 + (k * 53) % 130), 3, Color.WHITE)
				else:
					draw_circle(Vector2(x + 90, y - 60), 26, Color.WHITE)
					draw_circle(Vector2(x + 122, y - 68), 34, Color.WHITE)
				draw_rect(Rect2(x + 144, y - 174, 12, 218), Color("fff6e0"))
			1:   # Regal mit Einmachgläsern
				draw_rect(Rect2(x - 30, y + 20, 430, 22), Color("b9714a"))
				for k in 4:
					var f: Color = Maler.FARBEN[(i * 3 + k * 2) % 10]
					draw_rect(Rect2(x + k * 98, y - 74, 74, 94), Color(f.lightened(0.25), 0.85))
					draw_rect(Rect2(x + k * 98 + 4, y - 92, 66, 20), Color("e0574f") if k % 2 else Color("4f9be0"))
			2:   # Hängende Kochlöffel und Pfanne
				draw_line(Vector2(x - 20, y - 180), Vector2(x + 380, y - 180), Color("9a6a55"), 10)
				for k in 3:
					var o := Vector2(x + 40 + k * 130, y - 176)
					var schwing := sin(bild_uhr * 1.4 + k) * 0.05
					draw_set_transform(o, schwing)
					draw_line(Vector2.ZERO, Vector2(0, 130), Color("8c5a48"), 9)
					if k == 1:
						draw_circle(Vector2(0, 170), 52, Color("6d5a78"))
						draw_circle(Vector2(0, 170), 40, Color("857194"))
					else:
						draw_set_transform(o + Vector2(0, 150).rotated(schwing), schwing, Vector2(0.7, 1.0))
						draw_circle(Vector2.ZERO, 36, Color("a56a52"))
					draw_set_transform(Vector2.ZERO)


# Platten werden nur einmal gemalt (jede als eigener Knoten), das spart Kraft auf dem Handy
func _baue_kueche() -> void:
	for nr in strecke.platten.size():
		var p: Dictionary = strecke.platten[nr]
		if p["art"] in ["fahr", "keks"]:
			continue   # die bewegen sich, siehe _male_hinten
		var n := Node2D.new()
		n.position = p["r"].position
		var g: Vector2 = p["r"].size
		if p["art"] == "boden":
			n.draw.connect(func(): _male_boden(n, g, nr))
		else:
			n.draw.connect(func(): _male_brett(n, g))
		welt.add_child(n)
	var ziel := Node2D.new()
	ziel.position = Vector2(strecke.ziel_x, strecke.platten[-1]["r"].position.y)
	ziel.draw.connect(func(): _male_ziel(ziel))
	welt.add_child(ziel)


func _male_boden(n: Node2D, g: Vector2, nr: int) -> void:
	n.draw_rect(Rect2(0, 0, g.x, g.y), Color("c0653f"))
	var schrank: Color = [Color("ef8354"), Color("e8744a")][nr % 2]
	var x := 12.0
	while x < g.x - 30.0:   # Schranktüren
		var b := minf(190.0, g.x - 12.0 - x)
		n.draw_rect(Rect2(x, 52, b - 12, 420), schrank)
		n.draw_rect(Rect2(x + 14, 68, maxf(b - 40, 4), 388), schrank.lightened(0.1))
		n.draw_circle(Vector2(x + b - 34, 200), 8, Color("ffe9b8"))
		x += 190.0
	n.draw_rect(Rect2(0, 0, g.x, 34), Color("fff1d6"))      # Arbeitsplatte
	n.draw_rect(Rect2(0, 26, g.x, 10), Color("d9b48c"))
	n.draw_rect(Rect2(0, 0, g.x, 7), Color.WHITE)
	if strecke.motto == "butter":   # alles voller Butter
		n.draw_rect(Rect2(0, 0, g.x, 13), Color("ffdf4f"))
		n.draw_rect(Rect2(0, 0, g.x, 4), Color("fff6b0"))
		for i in int(g.x / 58.0):
			var tief := 14.0 + (i * 37 + nr * 13) % 22
			n.draw_rect(Rect2(20 + i * 58, 10, 16, tief), Color("ffdf4f"))
			n.draw_circle(Vector2(28 + i * 58, 10 + tief), 8, Color("ffdf4f"))


func _male_brett(n: Node2D, g: Vector2) -> void:
	n.draw_rect(Rect2(0, 6, g.x, g.y), Color("8a4b2a"))
	n.draw_rect(Rect2(0, 0, g.x, g.y - 2), Color("e0a060"))
	n.draw_rect(Rect2(0, 0, g.x, 6), Color("f6c98c"))
	n.draw_circle(Vector2(g.x - 18, 13), 5, Color("8a4b2a"))


func _male_ziel(n: Node2D) -> void:
	n.draw_rect(Rect2(-9, -330, 18, 330), Color("fff1d6"))
	n.draw_rect(Rect2(171, -330, 18, 330), Color("fff1d6"))
	for i in 10:
		for k in 3:
			n.draw_rect(Rect2(-10 + i * 20, -340 + k * 20, 20, 20), Color.WHITE if (i + k) % 2 == 0 else Maler.DUNKEL)
	Maler.text(n, Vector2(90, -360), "ZIEL", 64, Color("ffe45c"), 300)


func _male_hinten() -> void:
	var c := ebene_hinten
	var links := kamera.x - get_viewport_rect().size.x / 2.0 - 100.0
	var rechts := kamera.x + get_viewport_rect().size.x / 2.0 + 100.0
	# Spülwasser mit Schaumwellen
	c.draw_rect(Rect2(links, strecke.WASSER_Y - 45.0, rechts - links, 900), Color("3fa9e8"))
	var x := floorf(links / 70.0) * 70.0
	while x < rechts:
		c.draw_circle(Vector2(x + sin(bild_uhr * 1.5) * 14.0, strecke.WASSER_Y - 40.0 + sin(x * 0.02 + bild_uhr * 3.0) * 6.0), 30, Color("e6f8ff"))
		x += 70.0
	# Fahrende Bretter und Kekse
	var mein_koerper = figuren[ich]["k"] if ich_dabei else null
	for nr in strecke.platten.size():
		var art: String = strecke.platten[nr]["art"]
		if not art in ["fahr", "keks"]:
			continue
		var r: Rect2 = strecke.platte(nr, uhr)
		if r.end.x < links or r.position.x > rechts:
			continue
		if art == "fahr":
			c.draw_rect(Rect2(r.position + Vector2(0, 6), r.size), Color("1c7f8f"))
			c.draw_rect(Rect2(r.position, r.size - Vector2(0, 2)), Color("35c4d6"))
			c.draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), Color("a5f3ff"))
		else:
			var kaputt: float = mein_koerper.keks_kaputt(nr, uhr) if mein_koerper != null else 0.0
			if kaputt >= 1.0:
				continue
			var z := Vector2(randf_range(-3, 3) if kaputt > 0.0 else 0.0, kaputt * 6.0)
			c.draw_rect(Rect2(r.position + z + Vector2(0, 5), r.size), Color("9c5f2c"))
			c.draw_rect(Rect2(r.position + z, r.size - Vector2(0, 2)), Color("dc9a4e"))
			for k in 4:
				c.draw_circle(r.position + z + Vector2(16 + k * 25, 8 + (k % 2) * 6), 5, Color("5c3018"))


# =================================================================
#  MALEN: ALLES, WAS SICH BEWEGT
# =================================================================

func _male_vorne() -> void:
	var c := ebene_vorne
	var halb := get_viewport_rect().size.x / 2.0 + 120.0
	for f: Vector2 in strecke.federn:
		if absf(f.x - kamera.x) < halb:
			_male_toaster(c, f)
	for g in strecke.gefahren:
		if absf(g["x"] - kamera.x) < halb + 700.0:
			_male_gefahr(c, g)
	var mk = figuren[ich]["k"] if ich_dabei else null
	for i in strecke.sterne.size():
		var s: Vector2 = strecke.sterne[i]
		if absf(s.x - kamera.x) < halb and (mk == null or not mk.hat_stern(i)):
			Maler.stern(c, s, 19, Color("c9791a"), sin(bild_uhr * 2.0 + s.x) * 0.3)
			Maler.stern(c, s, 14, Color("ffe45c"), sin(bild_uhr * 2.0 + s.x) * 0.3)
	for i in strecke.kisten.size():
		var o: Vector2 = strecke.kisten[i]
		if absf(o.x - kamera.x) < halb and (mk == null or not mk.hat_kiste(i)):
			Maler.ding(c, o + Vector2(0, sin(bild_uhr * 3.0 + i) * 7.0), 1.1, "?")
	for g in gummis:
		if absf(g["p"].x - kamera.x) < halb:
			c.draw_set_transform(g["p"] + Vector2(0, -3), 0.0, Vector2(1.0, 0.35))
			c.draw_circle(Vector2.ZERO, 30, Color("ff8fd6"))
			c.draw_circle(Vector2(-8, -8), 9, Color("ffd0ee"))
			c.draw_set_transform(Vector2.ZERO)

	for kl in klatschen:
		if absf(kl["x"] - kamera.x) < halb:
			_male_klatsche(c, Vector2(kl["x"], kl["y"]), uhr - kl["ab"])

	# Erst die anderen, die eigene Figur ganz vorne
	for nr in figuren:
		if nr != ich:
			_male_figur(c, nr)
	if ich_dabei:
		_male_figur(c, ich)

	for t in teilchen:
		var a: float = clampf(t["zeit"] / t["lang"] * 1.6, 0.0, 1.0)
		match t["art"]:
			"stern":
				Maler.stern(c, t["p"], t["r"] * a, t["farbe"])
			"konfetti":
				c.draw_rect(Rect2(t["p"], Vector2(t["r"] * 1.6, t["r"] * absf(sin(t["zeit"] * 9.0)) + 2.0)), Color(t["farbe"], a))
			"staub":
				c.draw_circle(t["p"], t["r"] * (1.6 - a * 0.6), Color(t["farbe"], a * 0.7))
			_:
				c.draw_circle(t["p"], t["r"] * a, t["farbe"])
	for s in sprueche:
		var auf: float = minf(s["zeit"] * 8.0, 1.0)
		Maler.text(c, s["p"] - Vector2(0, s["zeit"] * 60.0), s["text"], int(20 + 26 * auf), Color(s["farbe"], minf((1.0 - s["zeit"]) * 3.0, 1.0)), 400)
	_male_loeffel(c)


func _male_toaster(c: Node2D, f: Vector2) -> void:
	c.draw_rect(Rect2(f + Vector2(-46, -30), Vector2(92, 30)), Color("d94f4f"))
	c.draw_rect(Rect2(f + Vector2(-46, -30), Vector2(92, 8)), Color("ff8a7a"))
	c.draw_rect(Rect2(f + Vector2(-34, -34), Vector2(68, 8)), Maler.DUNKEL)
	var h := absf(sin(bild_uhr * 3.0)) * 10.0
	c.draw_colored_polygon(PackedVector2Array([f + Vector2(0, -78 - h), f + Vector2(20, -52 - h), f + Vector2(-20, -52 - h)]), Color("ffe45c"))


func _male_gefahr(c: Node2D, g: Dictionary) -> void:
	var o := Vector2(g["x"], g["y"])
	match g["art"]:
		"gabel":
			var hoch: float = 66.0 * strecke.ausschlag(g, uhr)
			c.draw_rect(Rect2(o + Vector2(-26, -4), Vector2(52, 8)), Color("7a4a3a"))
			if hoch > 2.0:
				c.draw_rect(Rect2(o + Vector2(-18, -hoch * 0.55), Vector2(36, hoch * 0.55)), Color("c9d3e6"))
				for k in 3:
					c.draw_colored_polygon(PackedVector2Array([o + Vector2(-18 + k * 13, -hoch * 0.5), o + Vector2(-13 + k * 13, -hoch), o + Vector2(-8 + k * 13, -hoch * 0.5)]), Color("eef3ff"))
		"herd":
			var heiss: float = strecke.ausschlag(g, uhr)
			var gleich: float = strecke.ausschlag(g, uhr + 0.5)
			var farbe := Color("5a5068").lerp(Color("ff3a1f"), maxf(heiss, gleich * 0.4))
			c.draw_rect(Rect2(o + Vector2(-66, -7), Vector2(132, 12)), farbe)
			if heiss > 0.5:
				for k in 5:
					var y := fposmod(bild_uhr * 60.0 + k * 17.0, 44.0)
					c.draw_circle(o + Vector2(-50 + k * 25 + sin(bild_uhr * 8.0 + k) * 4.0, -10 - y), 8.0 * (1.0 - y / 50.0), Color(1, 0.6, 0.1, 0.8))
		"tomate":
			var x: float = strecke.tomate_x(g, uhr)
			var m := Vector2(x, g["y"] - 32.0)
			c.draw_circle(m, 34, Color("9c1414"))
			c.draw_circle(m, 30, Color("f0372b"))
			c.draw_set_transform(m, x / 32.0)
			for k in 5:
				c.draw_line(Vector2.ZERO, Vector2.from_angle(k * TAU / 5.0) * 15.0, Color("3da536"), 7)
			c.draw_line(Vector2(-14, 16), Vector2(12, 18), Color("9c1414"), 4)   # grimmiger Mund
			c.draw_set_transform(Vector2.ZERO)


func _male_figur(c: Node2D, nr: int) -> void:
	var f: Dictionary = figuren[nr]
	var p: Vector2 = f["pos"]
	if f["z"] & 64 or absf(p.x - kamera.x) > get_viewport_rect().size.x / 2.0 + 150.0:
		return
	var gesicht := "froh"
	if f["z"] & 8:
		gesicht = "platt"
	elif f["z"] & (128 | 16):
		gesicht = "autsch"
	elif f["z"] & (32 | 2 | 4):
		gesicht = "jubel"
	var stauch: float = f["stauch"]
	if f["z"] & 32:   # im Ziel wird gehüpft
		var h := absf(sin(bild_uhr * 6.0 + nr % 7))
		p.y -= h * 40.0
		stauch = 0.85 + h * 0.3
	elif f["z"] & 1 and absf(f["v"].x) > 60.0:   # beim Laufen wabbeln
		stauch += sin(bild_uhr * 22.0) * 0.06
	var alpha := 0.55 if f["z"] & 256 and not f["z"] & (8 | 16 | 32) and fmod(bild_uhr, 0.2) < 0.1 else 1.0
	Maler.glibber(c, p, f["gross"], f["farbe"], {"zeit": bild_uhr + nr % 9, "stauch": stauch, "neig": f["neig"], "blick": f["blick"], "gesicht": gesicht, "alpha": alpha})
	if f["z"] & 16:   # Rettungsblase
		c.draw_circle(p + Vector2(0, -22), 46, Color(0.7, 0.93, 1, 0.35))
		c.draw_arc(p + Vector2(0, -22), 46, 0, TAU, 32, Color(1, 1, 1, 0.9), 4)
	if nr == ich:
		var o := p + Vector2(0, -92.0 * f["gross"] + sin(bild_uhr * 5.0) * 5.0)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-13, -12), o + Vector2(13, -12), o + Vector2(0, 6)]), Color("ffe45c"))
	else:
		var hoeher := 22.0 if uhr < 1.0 and absi(nr) % 2 == 0 else 0.0   # beim Start stehen alle dicht beieinander
		Maler.text(c, p + Vector2(0, -78.0 * f["gross"] - hoeher), f["name"], 21, Color(1, 1, 1, 0.92), 240)


# Erst nur ein Schatten, dann saust der Pfannenwender herunter
func _male_klatsche(c: Node2D, o: Vector2, t: float) -> void:
	var da := clampf(t / klatsch_warnung, 0.0, 1.0)
	if t < klatsch_warnung:
		var blink := 0.35 + 0.35 * absf(sin(t * (8.0 + 14.0 * da)))
		c.draw_set_transform(o, 0.0, Vector2(1.0, 0.24))
		c.draw_circle(Vector2.ZERO, 40.0 + 50.0 * da, Color(0.35, 0.0, 0.15, 0.3 + 0.35 * da))
		c.draw_arc(Vector2.ZERO, 88.0, 0, TAU, 36, Color(1, 0.1, 0.2, blink + 0.3), 9)
		c.draw_set_transform(Vector2.ZERO)
		Maler.text(c, o + Vector2(0, -26), "!", 58, Color(1, 0.25, 0.25, blink + 0.4), 80)
	# Höhe: oben lauern, zuschlagen, wieder hoch
	var hoch := 380.0 + 20.0 * sin(t * 40.0) * da
	if t > klatsch_warnung - 0.1:
		hoch = 380.0 * clampf((klatsch_warnung - t) / 0.1, 0.0, 1.0)
	if t > klatsch_warnung + 0.3:
		hoch = 1500.0 * (t - klatsch_warnung - 0.3)
	var p := o - Vector2(0, hoch)
	c.draw_line(p + Vector2(30, -16), p + Vector2(190, -900), Color("3b1645"), 30)
	c.draw_line(p + Vector2(30, -16), p + Vector2(190, -900), Color("e0574f"), 20)
	c.draw_rect(Rect2(p + Vector2(-84, -26), Vector2(168, 26)), Color("3b1645"))
	c.draw_rect(Rect2(p + Vector2(-79, -21), Vector2(158, 16)), Color("aab6cf"))
	for i in 5:
		c.draw_rect(Rect2(p + Vector2(-66 + i * 29, -19), Vector2(14, 12)), Color("6f7b96"))


# Der gierige Riesenlöffel
func _male_loeffel(c: Node2D) -> void:
	var holt: bool = strecke.holt_aus(uhr)
	var x: float = strecke.loeffel_x(uhr) + 10.0
	var links := kamera.x - get_viewport_rect().size.x / 2.0 - 60.0
	if x < links - 60.0:
		return
	c.draw_rect(Rect2(links, -900, maxf(x - 120.0 - links, 0.0), 2600), Color(0.23, 0.09, 0.28, 0.55))
	var m := Vector2(x - 150.0, 430.0 + sin(bild_uhr * 5.0) * 26.0)
	if holt:
		m += Vector2(randf_range(-7, 7), randf_range(-7, 7))
	c.draw_line(m + Vector2(-40, -200), m + Vector2(-330, -1100), Color("8f9bb5"), 74)
	c.draw_line(m + Vector2(-50, -200), m + Vector2(-340, -1100), Color("dfe7f5"), 34)
	c.draw_set_transform(m, 0.12, Vector2(0.62, 1.0))
	c.draw_circle(Vector2.ZERO, 262, Color("6f7b96"))
	c.draw_circle(Vector2.ZERO, 246, Color("c7d1e4"))
	c.draw_circle(Vector2(22, 18), 200, Color("9aa6bf"))
	c.draw_arc(Vector2.ZERO, 215, PI * 0.95, PI * 1.45, 20, Color.WHITE, 20)
	c.draw_set_transform(Vector2.ZERO)
	# Sein hungriges Gesicht
	var boese: bool = holt or strecke.angriff_seit(uhr) >= 0.0
	for d in [-1.0, 1.0]:
		var auge := m + Vector2(38 + d * 46, -70)
		c.draw_circle(auge, 38, Maler.DUNKEL)
		c.draw_circle(auge, 32, Color.WHITE if not boese else Color("ffd0c0"))
		c.draw_circle(auge + Vector2(13, 6), 14 if not boese else 10, Color("3b1645") if not boese else Color("ff1f2f"))
		c.draw_line(auge + Vector2(-34, -44 if d > 0 else -58), auge + Vector2(34, -58 if d > 0 else -44) + Vector2(0, 18 if d < 0 else 0), Maler.DUNKEL, 13)
	var maul := m + Vector2(42, 62)
	var auf := 26.0 + 14.0 * absf(sin(bild_uhr * 7.0)) + (34.0 if boese else 0.0)
	c.draw_set_transform(maul, 0.0, Vector2(1.0, auf / 70.0))
	c.draw_circle(Vector2.ZERO, 74, Maler.DUNKEL)
	c.draw_circle(Vector2(0, 18), 48, Color("ff4f79"))
	c.draw_set_transform(Vector2.ZERO)
	for d in [-34.0, 10.0]:
		c.draw_colored_polygon(PackedVector2Array([maul + Vector2(d, -auf * 0.9), maul + Vector2(d + 26, -auf * 0.9), maul + Vector2(d + 13, -auf * 0.9 + 26)]), Color.WHITE)


# =================================================================
#  MALEN: ANZEIGEN UND TOUCH-KNÖPFE
# =================================================================

func _male_hud() -> void:
	var g := hud.size
	# Licht aus! Nur um einen herum ist es hell
	if dunkel != null and tabelle.is_empty() and ehrung.is_empty():
		var wo: Vector2 = kamera if not ich_dabei or figuren[ich]["z"] & (32 | 64) else figuren[ich]["pos"] + Vector2(90, -30)
		var o: Vector2 = welt.position + wo * zoom
		var a := clampf((uhr + 2.0) * 0.8, 0.0, 1.0)   # geht während des Countdowns aus
		hud.draw_texture_rect(dunkel, Rect2(o - Vector2.ONE * g.x * 1.4, Vector2.ONE * g.x * 2.8), false, Color(1, 1, 1, a))
	_male_tempo_striche(g)
	# Sahne im Gesicht!
	if sahne_bis > bild_uhr:
		var rest := sahne_bis - bild_uhr
		for k in sahne_kleckse:
			var o: Vector2 = k[0] * g + Vector2(0, (sahne_dauer - rest) * 45.0)
			var r: float = k[1] * minf(rest * 1.5, 1.0)
			hud.draw_circle(o + Vector2(0, 8), r, Color("e8ddc0"))
			hud.draw_circle(o, r, Color("fffbe8"))
			hud.draw_circle(o - Vector2(r, r) * 0.3, r * 0.3, Color.WHITE)
	# Der Löffel kommt! Roter Rand links
	if ich_dabei and uhr > 0.0 and not figuren[ich]["z"] & (32 | 64):
		var abstand: float = figuren[ich]["pos"].x - strecke.loeffel_x(uhr)
		var alarm: bool = strecke.holt_aus(uhr) and abstand < 1000.0
		if alarm:
			var rauf := 8.0 * absf(sin(bild_uhr * 14.0))
			Maler.text(hud, Vector2(g.x / 2.0, 150 - rauf), "ACHTUNG, LÖFFEL!", 62, Color("ff3a4f") if fmod(bild_uhr, 0.3) < 0.15 else Color("ffe45c"), g.x)
		if abstand < 650.0 or alarm:
			var rot := maxf(1.0 - abstand / 650.0, 0.6 if alarm else 0.0) * (0.55 + 0.25 * sin(bild_uhr * 12.0))
			hud.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(260, 0), Vector2(260, g.y), Vector2(0, g.y)]),
				PackedColorArray([Color(1, 0, 0.1, rot), Color(1, 0, 0.1, 0), Color(1, 0, 0.1, 0), Color(1, 0, 0.1, rot)]))
	if tabelle.is_empty() and ehrung.is_empty():
		_male_fortschritt(g)
		if hat_touch and ich_dabei:
			_male_touch(g)
		elif ich_dabei:
			_male_ding_feld(Vector2(g.x - 90.0, g.y - 90.0), 62.0)
	# Pause-Knopf
	if ehrung.is_empty():
		hud.draw_circle(Vector2(g.x - 64, 58), 36, Color(0.23, 0.09, 0.28, 0.6))
		for dx in [-13.0, 5.0]:
			hud.draw_rect(Rect2(g.x - 64 + dx, 42, 9, 32), Color.WHITE)
	_male_ansage(g)
	if not ehrung.is_empty():
		_male_ehrung(g)
	elif not tabelle.is_empty():
		_male_tabelle(g)
	if pause_offen:
		hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.16, 0.05, 0.22, 0.75))
		Maler.text(hud, Vector2(g.x / 2.0, g.y / 2.0 - 230.0), "Pause" if not Spiel.ist_online() else "Menü", 76, Color("ffe45c"), 700)


# Wer schnell ist, sieht die Luft vorbeisausen
func _male_tempo_striche(g: Vector2) -> void:
	if not ich_dabei or figuren[ich]["z"] & (32 | 64) or uhr < 0.0:
		return
	var k = figuren[ich]["k"]
	var staerke := clampf((absf(k.v.x) / 400.0 - 1.08) * 4.0, 0.0, 1.0)
	if staerke <= 0.0:
		return
	for i in 14:
		var y := fposmod(i * 137.0 + floorf(bild_uhr * 3.0 + i * 0.37) * 211.0, g.y)
		var x := g.x * 1.2 - fposmod(bild_uhr * 3.0 + i * 0.37, 1.0) * g.x * 1.6
		hud.draw_line(Vector2(x, y), Vector2(x + 160.0 + i * 12.0, y), Color(1, 1, 1, 0.3 * staerke), 3.0 + i % 3)


func _male_fortschritt(g: Vector2) -> void:
	var links := g.x * 0.26
	var breite := g.x * 0.5
	hud.draw_line(Vector2(links, 40), Vector2(links + breite, 40), Color(0.23, 0.09, 0.28, 0.55), 18)
	var loeffel: float = clampf(strecke.loeffel_x(uhr) / strecke.ziel_x, 0.0, 1.0)
	if loeffel > 0.0:
		hud.draw_line(Vector2(links, 40), Vector2(links + breite * loeffel, 40), Color("ff3a4f"), 12)
	for k in 4:
		hud.draw_rect(Rect2(links + breite - 4 + (k % 2) * 8, 24 + int(k / 2.0) * 16, 8, 16), Color.WHITE)
		hud.draw_rect(Rect2(links + breite + 4 - (k % 2) * 8, 24 + int(k / 2.0) * 16, 8, 16), Maler.DUNKEL)
	var reihe := figuren.keys()
	reihe.erase(ich)
	if ich_dabei:
		reihe.append(ich)
	for nr in reihe:
		var f: Dictionary = figuren[nr]
		if f["z"] & 64:
			continue
		var o := Vector2(links + breite * clampf(f["pos"].x / strecke.ziel_x, 0.0, 1.0), 40)
		var r := 16.0 if nr == ich else 11.0
		hud.draw_circle(o, r + 3.0, Color("ffe45c") if nr == ich else Color.WHITE)
		hud.draw_circle(o, r, Maler.FARBEN[f["farbe"]])
	if ich_dabei:
		var f: Dictionary = figuren[ich]
		Maler.text(hud, Vector2(44, 66), "%d." % platz, 64, [Color("ffd21f"), Color("e4ecff"), Color("ffa04f")][platz - 1] if platz <= 3 else Color.WHITE)
		Maler.stern(hud, Vector2(150 if platz < 10 else 186, 46), 21, Color("ffe45c"))
		Maler.text(hud, Vector2(178 if platz < 10 else 214, 60), str(f["sterne"]), 38)
		var k = f["k"]
		# Schwung-Balken, und die Blase zeigt: einmal darf man dem Löffel noch entwischen
		hud.draw_rect(Rect2(44, 82, 168, 18), Color(0.23, 0.09, 0.28, 0.55))
		hud.draw_rect(Rect2(47, 85, 162.0 * k.schwung, 12), Color("5ff0ff") if k.schwung < 1.0 or fmod(bild_uhr, 0.3) < 0.15 else Color.WHITE)
		if k.zweite_chance:
			hud.draw_circle(Vector2(236, 91), 15, Color(0.7, 0.93, 1, 0.5))
			hud.draw_arc(Vector2(236, 91), 15, 0, TAU, 24, Color.WHITE, 3)
			hud.draw_circle(Vector2(231, 86), 4, Color.WHITE)


func _male_ding_feld(m: Vector2, r: float) -> void:
	var was: String = figuren[ich]["k"].ding
	var puls := 1.0 + (0.08 * sin(bild_uhr * 9.0) if not was.is_empty() else 0.0)
	hud.draw_circle(m, r * puls, Color("a35cff") if not was.is_empty() else Color(0.23, 0.09, 0.28, 0.4))
	hud.draw_arc(m, r * puls, 0, TAU, 40, Color.WHITE if not was.is_empty() else Color(1, 1, 1, 0.4), 6)
	if not was.is_empty():
		Maler.ding(hud, m, r / 30.0, was)
		if not hat_touch:
			Maler.text(hud, m + Vector2(0, r + 26), "E", 28, Color.WHITE, 80)


func _male_touch(g: Vector2) -> void:
	for seite in ["links", "rechts"]:
		var m := Vector2(110.0 if seite == "links" else 290.0, g.y - 115.0)
		var an: bool = seite in finger.values()
		hud.draw_circle(m, 80, Color(1, 1, 1, 0.5 if an else 0.22))
		var d := -1.0 if seite == "links" else 1.0
		hud.draw_colored_polygon(PackedVector2Array([m + Vector2(d * 40, 0), m + Vector2(-d * 24, -38), m + Vector2(-d * 24, 38)]), Color(1, 1, 1, 0.9))
	var s := _sprung_ort()
	hud.draw_circle(s, 108, Color(Color("ff4f79"), 0.85 if "sprung" in finger.values() else 0.5))
	hud.draw_arc(s, 108, 0, TAU, 48, Color(1, 1, 1, 0.9), 6)
	hud.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -56), s + Vector2(50, 4), s + Vector2(-50, 4)]), Color.WHITE)
	hud.draw_rect(Rect2(s + Vector2(-20, 2), Vector2(40, 46)), Color.WHITE)
	_male_ding_feld(_ding_ort(), 66.0)


func _male_ansage(g: Vector2) -> void:
	var m := Vector2(g.x / 2.0, g.y * 0.42)
	if uhr < 0.0:
		var zahl := int(ceil(-uhr))
		if zahl > 3:
			Maler.text(hud, m - Vector2(0, 10), "Runde %d von %d" % [Spiel.runde_daten["runde"], Spiel.runde_daten["runden"]], 84, Color("ffe45c"), g.x)
			var spruch: Array = strecke.MOTTO_TEXTE.get(strecke.motto, ["Lauf vor dem Löffel weg!", ""])
			Maler.text(hud, m + Vector2(0, 72), spruch[0], 60 if strecke.motto else 46, Color("5ff0ff") if strecke.motto else Color.WHITE, g.x)
			Maler.text(hud, m + Vector2(0, 130), spruch[1], 42, Color.WHITE, g.x)
		else:
			var t := fposmod(-uhr, 1.0)
			Maler.text(hud, m + Vector2(0, 40), str(zahl), int(150 + 90 * t), Maler.FARBEN[zahl], g.x)
			if strecke.motto:
				Maler.text(hud, m + Vector2(0, 120), strecke.MOTTO_TEXTE[strecke.motto][1], 42, Color.WHITE, g.x)
	elif uhr < 0.9:
		Maler.text(hud, m, "LOS!", int(170 + 60 * uhr), Color("5fff5a"), g.x)
	elif tabelle.is_empty() and ehrung.is_empty():
		if ansage_uhr < 1.3:
			Maler.text(hud, m, ansage, int(90 + 40 * minf(ansage_uhr * 6.0, 1.0)), Color(Color("ffe45c"), minf((1.3 - ansage_uhr) * 3.0, 1.0)), g.x)
		if not ich_dabei:
			Maler.text(hud, Vector2(g.x / 2.0, 130), "Du schaust zu. Nächste Runde bist du dabei!", 38, Color("ffe45c"), g.x)
		elif figuren[ich]["z"] & 32:
			Maler.text(hud, Vector2(g.x / 2.0, 140), "Im Ziel!", 72, Color("5fff5a"), g.x)
		elif figuren[ich]["z"] & 64:
			Maler.text(hud, Vector2(g.x / 2.0, 140), "Du wurdest vernascht!", 60, Color("ff8a9d"), g.x)


func _male_tabelle(g: Vector2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.16, 0.05, 0.22, minf(tabelle_uhr * 2.0, 0.78)))
	var hoch := minf(56.0, 560.0 / tabelle.size())
	var oben := (g.y - hoch * tabelle.size()) / 2.0 + 20.0
	Maler.text(hud, Vector2(g.x / 2.0, oben - 34.0), "Runde %d" % Spiel.runde_daten["runde"], 58, Color("ffe45c"), g.x)
	var links := g.x / 2.0 - 520.0
	for i in tabelle.size():
		var t: Dictionary = tabelle[i]
		var da := clampf(tabelle_uhr * 4.0 - (tabelle.size() - 1 - i) * 0.5, 0.0, 1.0)   # von hinten nach vorne
		if da <= 0.0:
			continue
		var o := Vector2(links + (1.0 - da) * 500.0, oben + i * hoch)
		hud.draw_style_box(UI.kasten(Color(Maler.FARBEN[t["farbe"]].darkened(0.25), 0.9), 16, Color("ffe45c") if t["nr"] == ich else Color(1, 1, 1, 0.3), 4 if t["nr"] == ich else 2), Rect2(o, Vector2(1040, hoch - 6)))
		var y := o.y + hoch / 2.0 + 9.0
		Maler.text(hud, Vector2(o.x + 22, y), "%d." % (i + 1), 32)
		Maler.glibber(hud, Vector2(o.x + 116, o.y + hoch - 8), hoch / 74.0, t["farbe"], {"zeit": bild_uhr, "gesicht": "jubel" if i == 0 else "froh"})
		Maler.text(hud, Vector2(o.x + 160, y), t["name"], 32)
		Maler.text(hud, Vector2(o.x + 480, y), Spiel.zeit_text(t["zeit"]) if t["zeit"] > 0.0 else "nicht im Ziel", 28, Color(1, 1, 1, 0.9))
		Maler.stern(hud, Vector2(o.x + 700, y - 10), 14)
		Maler.text(hud, Vector2(o.x + 722, y), str(t["sterne"]), 28)
		Maler.text(hud, Vector2(o.x + 800, y), "+%d" % t["plus"], 30, Color("9dff8a"))
		Maler.text(hud, Vector2(o.x + 930, y), str(t["punkte"]), 34, Color("ffe45c"))


func _male_ehrung(g: Vector2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.3, 0.1, 0.42, 0.92))
	for i in 40:   # Konfettiregen
		var o := Vector2(fposmod(i * 197.0 + sin(bild_uhr + i) * 30.0, g.x), fposmod(bild_uhr * (90.0 + i * 5.0) + i * 83.0, g.y + 40.0) - 20.0)
		hud.draw_rect(Rect2(o, Vector2(12, 4.0 + 8.0 * absf(sin(bild_uhr * 5.0 + i)))), Maler.FARBEN[i % 10])
	var beste: Array = ehrung["reihe"]
	Maler.text(hud, Vector2(g.x / 2.0, 92), "%s gewinnt!" % beste[0]["name"], 76, Color("ffe45c"), g.x)
	var stufen := [[0.0, 230.0, "1"], [-250.0, 160.0, "2"], [250.0, 110.0, "3"]]
	var unten := g.y / 2.0 + 175.0
	var mitte := g.x / 2.0 - (190.0 if beste.size() > 3 else 0.0)
	for i in mini(beste.size(), 3):
		var o := Vector2(mitte + stufen[i][0], unten - stufen[i][1])
		hud.draw_rect(Rect2(o.x - 115, o.y, 230, stufen[i][1]), [Color("ffc21f"), Color("c9d3e6"), Color("e8955a")][i])
		hud.draw_rect(Rect2(o.x - 115, o.y, 230, 12), Color(1, 1, 1, 0.6))
		var h := absf(sin(bild_uhr * (5.0 - i) + i))
		Maler.glibber(hud, o - Vector2(0, h * (34.0 - i * 10.0)), 2.3 - i * 0.3, beste[i]["farbe"], {"zeit": bild_uhr + i, "stauch": 0.86 + h * 0.28, "gesicht": "jubel"})
		Maler.text(hud, o + Vector2(0, 50), beste[i]["name"], 30, Color.WHITE, 230)
		Maler.text(hud, o + Vector2(0, 88), str(beste[i]["punkte"]), 34, Color("ffe45c"), 230)
	for i in range(3, beste.size()):
		var o := Vector2(mitte + 420.0, 190.0 + (i - 3) * 52.0)
		Maler.glibber(hud, o + Vector2(20, 14), 0.7, beste[i]["farbe"], {"zeit": bild_uhr})
		Maler.text(hud, o + Vector2(52, 10), "%d. %s  %d" % [i + 1, beste[i]["name"], beste[i]["punkte"]], 28)
	if ehrung.get("rekord", false):
		Maler.text(hud, Vector2(g.x / 2.0, 140), "Neuer Rekord!", 40, Color("5fff5a"), g.x)


# =================================================================
#  TURNIER, PAUSE, SIEGEREHRUNG
# =================================================================

func _bei_turnier(art: String, daten: Dictionary) -> void:
	if not is_inside_tree():
		return
	if art == "ergebnis":
		tabelle = daten["tabelle"]
		tabelle_uhr = 0.0
		if not tabelle.is_empty() and tabelle[0]["nr"] == ich:
			Spiel.ton("sieg")
		else:
			Spiel.ton("ziel")
	elif art == "ehrung":
		var reihe := []
		for nr in daten["spieler"]:
			var s: Dictionary = daten["spieler"][nr]
			reihe.append({"nr": nr, "name": s["name"], "farbe": s["farbe"], "punkte": s["punkte"]})
		reihe.sort_custom(func(a, b): return a["punkte"] > b["punkte"])
		_schliesse_pause()
		ehrung = {"reihe": reihe}
		if not Spiel.ist_online():
			ehrung["rekord"] = Spiel.rekord(daten["spieler"][ich]["punkte"])
		Spiel.ton("sieg")
		_ehrung_knoepfe()


func _leere_knoepfe() -> void:
	for k in knoepfe.get_children():
		k.queue_free()


func _ehrung_knoepfe() -> void:
	_leere_knoepfe()
	if Spiel.ist_online():
		if Netz.bin_chef():
			UI.knopf(knoepfe, "Zur Lobby", Rect2(300, 600, 300, 96), Color("2f8fe0"), 38, func(): Netz.wuensche("lobby"))
			UI.knopf(knoepfe, "Nochmal!", Rect2(630, 600, 350, 96), Color("ff4f79"), 46, func(): Netz.wuensche("start"))
		else:
			UI.knopf(knoepfe, "Raus", Rect2(990, 610, 220, 84), Color("2f8fe0"), 34, _raus)
			UI.schild(knoepfe, "Gleich geht es weiter ...", Rect2(240, 600, 720, 96), 40)
	else:
		UI.knopf(knoepfe, "Zum Start", Rect2(300, 600, 300, 96), Color("2f8fe0"), 38, _raus)
		UI.knopf(knoepfe, "Nochmal!", Rect2(630, 600, 350, 96), Color("ff4f79"), 46, func(): Spiel.turnier.start())


# Jemand ist gegangen oder dazugekommen
func _raum_neu() -> void:
	if Netz.raum.is_empty() or not is_inside_tree():
		return
	for nr in figuren.keys():
		if nr != ich and not Netz.raum["spieler"].has(nr):
			_spritzer(figuren[nr]["pos"], 12, Maler.FARBEN[figuren[nr]["farbe"]])
			figuren.erase(nr)
	if not ehrung.is_empty():
		_ehrung_knoepfe()   # vielleicht bin ich jetzt der Chef


func _oeffne_pause() -> void:
	if pause_offen:
		return
	pause_offen = true
	finger.clear()
	if not Spiel.ist_online():   # online laufen die anderen weiter
		Spiel.pause = true
	UI.knopf(knoepfe, "Weiter", Rect2(440, 200, 400, 104), Color("ff4f79"), 46, _schliesse_pause)
	var m := UI.knopf(knoepfe, "", Rect2(440, 326, 192, 96), Color("8b46d8"), 28, func(): Spiel.setze_musik(not Spiel.musik_an))
	var t := UI.knopf(knoepfe, "", Rect2(648, 326, 192, 96), Color("8b46d8"), 28, func(): Spiel.setze_toene(not Spiel.toene_an))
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
