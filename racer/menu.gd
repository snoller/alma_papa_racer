extends Node2D
# STARTBILDSCHIRM, Code-Eingabe und Lobby (der Warteraum vor dem Spiel).

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Anleitung := preload("res://anleitung.gd")
const Bestenseite := preload("res://bestenseite.gd")
const Auto := preload("res://auto.gd")
const Wagen := preload("res://wagen.gd")
const Bau := preload("res://bau.gd")
const Strecke := preload("res://strecke.gd")
const LILA := Color("5a4fd0")
const PINK := Color("ff4f3a")
const GRUEN := Color("38b449")
const BLAU := Color("2f8fe0")
const ORANGE := Color("f28a1c")

var uhr := 0.0
var seite := ""            # "start", "alleine", "code", "warten", "lobby", "fehler"
var buehne: Control        # 1280x720 groß, immer in der Mitte
var inhalt: Control
var code := ""
var code_felder: Label
var name_feld: LineEdit
var drehende := []           # 3D-Autos, die sich gerade drehen
var start_karte: Control
var gegner := 5
var strecke := 0             # einzelnes Rennen: welche Strecke
var pokal := 0
var link_info := ""
var link_uhr := 0.0


func _ready() -> void:
	if Netz.ist_server:
		return
	var ebene := CanvasLayer.new()
	add_child(ebene)
	buehne = Control.new()
	buehne.size = Vector2(1280, 720)
	buehne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(buehne)
	get_viewport().size_changed.connect(_mitte)
	_mitte()
	Netz.raum_neu.connect(_raum_neu)
	Netz.fehler_da.connect(_zeige_fehler)
	Spiel.musik("musik_menu")
	if not Netz.raum.is_empty():
		_zeige_lobby()
	elif not Netz.letzter_fehler.is_empty():
		_zeige_abbruch()
	elif not Spiel.name_fest:   # beim allerersten Mal: Wie heißt du?
		_zeige_name()
	elif not Spiel.erklaert:   # danach einmal die Erklärung
		_zeige_anleitung()
	else:
		_zeige_start()


func _mitte() -> void:
	buehne.position = (get_viewport_rect().size - Vector2(1280, 720)) / 2.0


func _neue_seite(name: String) -> void:
	seite = name
	drehende.clear()
	if inhalt != null:
		inhalt.queue_free()
	inhalt = Control.new()
	inhalt.size = Vector2(1280, 720)
	inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buehne.add_child(inhalt)


func _process(delta: float) -> void:
	uhr += delta
	link_uhr -= delta
	for a in drehende:
		if is_instance_valid(a):
			a.rotation.y = uhr * a.get_meta("dreht")
	queue_redraw()


# ---------- Wie heißt du? (nur beim ersten Mal, danach auf der Startseite änderbar) ----------

func _zeige_name() -> void:
	_neue_seite("name")
	UI.schild(inhalt, "Wie heißt du?", Rect2(0, 24, 1280, 90), 66, Color("ffe45c"))
	var feld := LineEdit.new()
	feld.text = Spiel.mein_name if not Spiel.mein_name in Spiel.namen_ideen else ""
	feld.max_length = 12
	feld.placeholder_text = "Hier tippen"
	feld.alignment = HORIZONTAL_ALIGNMENT_CENTER
	feld.position = Vector2(290, 136)
	feld.size = Vector2(700, 110)
	feld.add_theme_font_size_override("font_size", 58)
	feld.add_theme_color_override("font_color", Color.WHITE)
	feld.add_theme_stylebox_override("normal", UI.kasten(Color("1c1a3a"), 28, Color("ffe45c"), 5))
	feld.add_theme_stylebox_override("focus", UI.kasten(Color("33306a"), 28, Color.WHITE, 7))
	inhalt.add_child(feld)
	var fertig := func():
		var name := feld.text.strip_edges()
		if name.is_empty():
			feld.placeholder_text = "Erst einen Namen!"
			return
		Spiel.mein_name = name
		Spiel.name_fest = true
		Spiel.speichere()
		if Spiel.erklaert:
			_zeige_start()
		else:
			_zeige_anleitung()
	feld.text_submitted.connect(func(_t): fertig.call())
	UI.knopf(inhalt, "Fertig", Rect2(660, 276, 330, 104), PINK, 46, fertig)
	UI.knopf(inhalt, "Denk dir was aus", Rect2(290, 280, 340, 96), ORANGE, 32, func(): feld.text = Spiel.namen_ideen.pick_random())
	UI.schild(inhalt, "Unter diesem Namen sehen dich die anderen, und so stehst du in der Bestenliste.\nEr gilt in allen Spielen, und du kannst ihn jederzeit ändern.", Rect2(140, 398, 1000, 90), 26)
	_auto_buehne(inhalt, Rect2(390, 480, 500, 230), [Vector2i(Spiel.meine_farbe, Spiel.mein_wagen)])


# ---------- 3D-Autos im Menü: Sie drehen sich auf kleinen Scheiben ----------

# Gibt zurück, wo die Namen hinkommen (unter jedes Auto)
func _auto_buehne(eltern: Node, r: Rect2, farben: Array) -> Array:   # farben: [Vector2i(Farbe, Fahrzeug), ...]
	var rahmen := SubViewportContainer.new()
	rahmen.position = r.position
	rahmen.size = r.size
	rahmen.stretch = true
	rahmen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eltern.add_child(rahmen)
	var fenster := SubViewport.new()
	fenster.own_world_3d = true
	fenster.transparent_bg = true
	fenster.msaa_3d = Viewport.MSAA_2X
	rahmen.add_child(fenster)
	var u := Environment.new()
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color("dfe8ff")
	u.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = u
	fenster.add_child(we)
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(-0.8, 0.6, 0)
	sonne.light_energy = 0.9
	fenster.add_child(sonne)
	var pro_reihe := mini(farben.size(), 5)
	var reihen := ceili(farben.size() / 5.0)
	var kamera := Camera3D.new()
	kamera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var breite := maxf(pro_reihe * 4.6, r.size.x / r.size.y * 4.3 * reihen)
	kamera.size = breite * r.size.y / r.size.x   # so hoch ist der Bildausschnitt in Metern
	fenster.add_child(kamera)
	kamera.position = Vector3(0, 12, 20)
	kamera.look_at_from_position(kamera.position, Vector3(0, 0.6, 0))
	var teller = Bau.new()
	teller.saeule(Vector3(0, -0.3, 0), 2.1, 2.1, 0.3, Color("2f3a6a"), 24)
	teller.saeule(Vector3(0, -0.02, 0), 1.95, 1.95, 0.04, Color("f4f6ff"), 24)
	var modell: ArrayMesh = teller.fertig()
	var orte := []
	var masstab := r.size.x / breite
	for i in farben.size():
		var in_reihe := mini(5, farben.size() - int(i / 5.0) * 5)
		var x := ((i % 5) - (in_reihe - 1) / 2.0) * 4.6
		var y := ((reihen - 1) / 2.0 - int(i / 5.0)) * kamera.size / reihen
		var o := Vector3(x, 0, 0) + kamera.basis.y * (y - 0.22)
		var a = Auto.new()
		fenster.add_child(a)
		a.baue(farben[i].x, "", false, farben[i].y)
		a.position = o
		a.set_meta("dreht", 0.9 + i * 0.05)
		drehende.append(a)
		Bau.knoten(modell, fenster, o)
		orte.append(r.position + r.size / 2.0 + Vector2(x, -y + 1.6) * masstab)
	return orte


# ---------- Bestenliste ----------

func _zeige_bestenliste(nr: int) -> void:
	_merke_mich()
	_neue_seite("bestenliste")
	var plan := Strecke.reihenfolge()
	var wo := plan.find(nr)
	UI.knopf(inhalt, "Zurück", Rect2(30, 22, 190, 74), BLAU, 32, _zeige_start)
	UI.schild(inhalt, "Bestzeiten", Rect2(230, 14, 290, 84), 46, Color("ffe45c"))
	UI.knopf(inhalt, "<", Rect2(540, 22, 90, 74), LILA, 44, _zeige_bestenliste.bind(plan[posmod(wo - 1, 12)]))
	UI.schild(inhalt, Strecke.STRECKEN[nr]["name"], Rect2(640, 14, 430, 90), 44)
	UI.knopf(inhalt, ">", Rect2(1080, 22, 90, 74), LILA, 44, _zeige_bestenliste.bind(plan[(wo + 1) % 12]))
	UI.schild(inhalt, "%d/12" % (wo + 1), Rect2(1180, 14, 90, 90), 26, Color(1, 1, 1, 0.9))
	inhalt.add_child(Bestenseite.new("-%d" % (nr + 1)))


# ---------- So geht's (Seiten zum Blättern, siehe anleitung_seiten.gd) ----------

func _zeige_anleitung() -> void:
	_neue_seite("anleitung")
	var a = Anleitung.new()
	a.fertig.connect(func():
		Spiel.erklaert = true
		Spiel.speichere()
		if Netz.raum.is_empty():
			_zeige_start()
		else:
			_zeige_lobby())
	inhalt.add_child(a)


# ---------- Start ----------

func _zeige_start() -> void:
	_neue_seite("start")
	var eingeladen := Netz.eingeladen_nach()

	# Links: Wer bin ich?
	var karte := Panel.new()
	karte.add_theme_stylebox_override("panel", UI.kasten(Color(0.1, 0.08, 0.26, 0.82), 34))
	karte.position = Vector2(60, 250)
	karte.size = Vector2(500, 410)
	karte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inhalt.add_child(karte)
	UI.knopf(karte, "<", Rect2(24, 90, 92, 110), LILA, 54, _anderer_wagen.bind(-1))
	UI.knopf(karte, ">", Rect2(384, 90, 92, 110), LILA, 54, _anderer_wagen.bind(1))
	start_karte = Control.new()
	start_karte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karte.add_child(start_karte)
	_zeige_mein_auto()
	name_feld = LineEdit.new()
	name_feld.text = Spiel.mein_name
	name_feld.max_length = 12
	name_feld.placeholder_text = "Dein Name"
	name_feld.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_feld.position = Vector2(24, 278)
	name_feld.size = Vector2(340, 86)
	name_feld.add_theme_font_size_override("font_size", 40)
	name_feld.add_theme_color_override("font_color", Color.WHITE)
	name_feld.add_theme_stylebox_override("normal", UI.kasten(Color("1c1a3a"), 24, Color("ffe45c"), 4))
	name_feld.add_theme_stylebox_override("focus", UI.kasten(Color("33306a"), 24, Color.WHITE, 6))
	name_feld.text_changed.connect(func(t):
		Spiel.mein_name = t.strip_edges()
		if not Spiel.mein_name.is_empty():
			Spiel.speichere())
	name_feld.text_submitted.connect(func(_t): name_feld.release_focus())
	karte.add_child(name_feld)
	UI.schild(karte, "Dein Name (antippen zum Ändern)", Rect2(24, 367, 452, 34), 20, Color(1, 1, 1, 0.85))
	UI.knopf(karte, "Zufall", Rect2(376, 278, 100, 86), ORANGE, 26, func():
		name_feld.text = Spiel.namen_ideen.pick_random()
		Spiel.mein_name = name_feld.text)

	# Rechts: Was machen wir?
	if not eingeladen.is_empty():
		UI.knopf(inhalt, "Mitspielen in Raum %s" % eingeladen, Rect2(610, 250, 610, 124), GRUEN, 46, _verbinde.bind(eingeladen))
		UI.knopf(inhalt, "Neuer Raum", Rect2(610, 402, 295, 104), PINK, 36, _verbinde.bind(""))
		UI.knopf(inhalt, "Anderer Code", Rect2(925, 402, 295, 104), BLAU, 36, _zeige_code)
	else:
		UI.knopf(inhalt, "Neuer Raum", Rect2(610, 250, 610, 124), PINK, 50, _verbinde.bind(""))
		if DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args():
			UI.knopf(inhalt, "Mitspielen mit Code", Rect2(610, 402, 610, 104), GRUEN, 42, _zeige_code)
		else:   # am Computer geht auch zu zweit an einer Tastatur
			UI.knopf(inhalt, "Mitspielen mit Code", Rect2(610, 402, 295, 104), GRUEN, 26, _zeige_code)
			UI.knopf(inhalt, "Zu zweit an\neinem Computer", Rect2(925, 402, 295, 104), LILA, 27, _zeige_zweit)
	UI.knopf(inhalt, "Alleine fahren", Rect2(610, 534, 295, 96), BLAU, 34, _zeige_alleine)
	UI.knopf(inhalt, "Bestzeiten", Rect2(925, 534, 295, 96), ORANGE, 34, _zeige_bestenliste.bind(0))
	Bestenseite.band(inhalt, Rect2(610, 642, 610, 54), _drei_strecken().map(func(i): return ["-%d" % (i + 1), Strecke.STRECKEN[i]["name"]]), _zeige_bestenliste.bind(0))
	_ton_knoepfe(inhalt, Rect2(1064, 16, 200, 80))
	if OS.has_feature("web") or "--touch" in OS.get_cmdline_user_args():   # zurück zur Spiele-Übersicht
		UI.knopf(inhalt, "Alle Spiele", Rect2(16, 16, 176, 62), LILA, 25, func():
			if OS.has_feature("web"):
				JavaScriptBridge.eval("location.href = '/'"))
	UI.knopf(inhalt, "So geht's", Rect2(16, 92, 176, 62), GRUEN, 27, _zeige_anleitung)


func _ton_knoepfe(eltern: Node, r: Rect2) -> void:
	var halb := r.size.x / 2.0 - 8.0
	var m := UI.knopf(eltern, "", Rect2(r.position, Vector2(halb, r.size.y)), LILA, 26, func(): Spiel.setze_musik(not Spiel.musik_an))
	var t := UI.knopf(eltern, "", Rect2(r.position + Vector2(halb + 16, 0), Vector2(halb, r.size.y)), LILA, 26, func(): Spiel.setze_toene(not Spiel.toene_an))
	var beschrifte := func():
		eltern.get_meta("musik").text = "Musik\n" + ("an" if Spiel.musik_an else "aus")
		eltern.get_meta("toene").text = "Töne\n" + ("an" if Spiel.toene_an else "aus")
	eltern.set_meta("musik", m)
	eltern.set_meta("toene", t)
	m.pressed.connect(beschrifte)
	t.pressed.connect(beschrifte)
	beschrifte.call()


func _zeige_mein_auto() -> void:
	for alt in start_karte.get_children():
		alt.queue_free()
	drehende.clear()
	_auto_buehne(start_karte, Rect2(118, 10, 264, 186), [Vector2i(Spiel.meine_farbe, Spiel.mein_wagen)])
	UI.schild(start_karte, Wagen.WAGEN[Spiel.mein_wagen]["name"], Rect2(100, 188, 300, 38), 27, Color("ffe45c"))
	for i in 10:   # die Farben zum Antippen
		var k := Button.new()
		k.flat = true
		k.position = Vector2(20 + i * 46, 228)
		k.size = Vector2(46, 46)
		k.tooltip_text = Auto.FARB_NAMEN[i]
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		k.draw.connect(func():
			if i == Spiel.meine_farbe:
				k.draw_circle(Vector2(23, 23), 21.0, Color.WHITE)
			k.draw_circle(Vector2(23, 23), 16.0, Auto.FARBEN[i]))
		k.pressed.connect(func():
			Spiel.meine_farbe = i
			Spiel.ton("klick", 0.9 + i * 0.03)
			_zeige_mein_auto())
		start_karte.add_child(k)


func _anderer_wagen(schritt: int) -> void:
	Spiel.mein_wagen = posmod(Spiel.mein_wagen + schritt, Wagen.WAGEN.size())
	Spiel.ton("klick", randf_range(0.9, 1.2))
	Spiel.speichere()
	_zeige_mein_auto()


func _merke_mich() -> void:
	if Spiel.mein_name.is_empty():
		Spiel.mein_name = Spiel.namen_ideen.pick_random()
	Spiel.speichere()


# ---------- Alleine ----------

func _zeige_alleine() -> void:
	_rennen_aussuchen(false)


# Zu zweit an einem Bildschirm (geteiltes Bild): nur mit Tastatur oder Controllern
func _zeige_zweit() -> void:
	_rennen_aussuchen(true)


# Für das goldene Band: drei zufällige Strecken, am liebsten welche, die hier schon gefahren wurden
func _drei_strecken() -> Array:
	var da := range(12).filter(func(i): return Spiel.gefahren(i))
	da.shuffle()
	for i in 3:
		if da.size() < 3 and not i in da:
			da.append(i)
	return da.slice(0, 3)


const MEDAILLEN := [Color("ffc92f"), Color("dfe6f2"), Color("e8955a")]   # Gold, Silber, Bronze


func _klassen_knoepfe(y: float, neu: Callable) -> void:
	if not Spiel.klasse_offen(Spiel.klasse):
		Spiel.klasse = 1
	for i in 4:
		var offen: bool = Spiel.klasse_offen(i)
		var k := UI.knopf(inhalt, Strecke.KLASSEN[i]["name"] if offen else "", Rect2(60 + i * 296, y, 272, 66), PINK if i == Spiel.klasse else LILA, 30, func():
			if offen:
				Spiel.klasse = i
				Spiel.speichere()
				neu.call()
			else:
				_sag_kurz("Gewinne den Sternen-Pokal, dann gibt es die Spiegel-Klasse."))
		if not offen:
			var b := Control.new()
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.draw.connect(func():
				Maler.schloss(b, Vector2(52, 32), 0.8)
				Maler.text(b, Vector2(158, 44), Strecke.KLASSEN[i]["name"], 30, Color.WHITE, 180))
			k.add_child(b)
	UI.schild(inhalt, Strecke.KLASSEN[Spiel.klasse]["text"], Rect2(0, y + 72, 1280, 36), 24, Color("ffe45c"))


# Ausgesucht: dicker gelber Rand und ein bisschen größer. Die anderen bleiben bunt (grau sieht gesperrt aus)
func _hebe_hervor(karte: Button, an: bool) -> void:
	karte.pivot_offset = karte.size / 2.0
	karte.scale = Vector2.ONE * (1.05 if an else 1.0)
	karte.z_index = 1 if an else 0
	for art in ["normal", "hover", "pressed"]:
		var k: StyleBoxFlat = karte.get_theme_stylebox(art)
		k.border_color = Color("ffe45c") if an else Color.WHITE
		k.set_border_width_all(10 if an else 4)


# Kurze Nachricht mitten im Bild
func _sag_kurz(text: String) -> void:
	var p := UI.schild(inhalt, text, Rect2(140, 296, 1000, 110), Maler.passend(text, 34, 920.0))
	p.z_index = 5
	p.add_theme_stylebox_override("normal", UI.kasten(Color("1c1a3a"), 26, Color("ffe45c"), 4))
	var w := create_tween()
	w.tween_interval(2.4)
	w.tween_property(p, "modulate:a", 0.0, 0.4)
	w.tween_callback(p.queue_free)


static var _formen := {}

# Die Strecke von oben, mit ihren Abzweigen
static func _male_form(c: CanvasItem, nr: int, r: Rect2, dick: float) -> void:
	if not _formen.has(nr):
		_formen[nr] = Strecke.new(nr)
	var form = _formen[nr]
	var f: float = minf(r.size.x / form.groesse.x, r.size.y / form.groesse.y)
	var o: Vector2 = r.get_center() - form.groesse * f / 2.0
	for k in range(form.bahnen.size() - 1, -1, -1):
		var linie := PackedVector2Array()
		for p in range(0, form.bahnen[k].mitte.size(), 6):
			linie.append(o + form.bahnen[k].mitte[p] * f)
		if k == 0:
			linie.append(linie[0])
		c.draw_polyline(linie, Color("1c1a3a"), dick * 1.7, true)
		c.draw_polyline(linie, Color.WHITE if k == 0 else Color("9deaff"), dick, true)
	c.draw_circle(o + form.mitte[0] * f, dick * 0.9, Color("ff4f3a"))


func _rennen_aussuchen(zwei: bool) -> void:
	_merke_mich()
	_neue_seite("zweit" if zwei else "alleine")
	UI.schild(inhalt, "Zu zweit an einem Bildschirm" if zwei else "Welcher Pokal?", Rect2(0, 8, 1280, 70), 50, Color("ffe45c"))
	_klassen_knoepfe(84, _rennen_aussuchen.bind(zwei))
	pokal = clampi(Spiel.zuletzt.get("pokal", 0), 0, 3)
	var karten := []
	var markiere := func():
		for i in 4:
			_hebe_hervor(karten[i], i == pokal)
	for i in 4:
		var d: Dictionary = Strecke.POKALE[i]
		var offen: bool = zwei or Spiel.pokal_offen(i)   # zu zweit darf man alles fahren
		var platz: int = Spiel.pokale.get("%d-%d" % [Spiel.klasse, i], 99)
		var k := UI.knopf(inhalt, "", Rect2(60 + i * 296, 204, 272, 290), d["farbe"] if offen else Color("5a5a72"), 30, func():
			if offen:
				pokal = i
				markiere.call()
			else:
				_sag_kurz("Komm im %s auf Platz 1, 2 oder 3, dann geht er auf." % Strecke.POKALE[i - 1]["name"]))
		var bild := Control.new()
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bild.draw.connect(func():
			if not offen:
				Maler.schloss(bild, Vector2(136, 62), 1.6)
			elif platz <= 3:
				Maler.pokal(bild, Vector2(136, 62), 1.25, MEDAILLEN[platz - 1])
			else:   # noch nicht gewonnen: nur der Schatten vom Pokal
				Maler.pokal(bild, Vector2(136, 62), 1.25, Color(0, 0, 0, 0.28))
			Maler.text(bild, Vector2(136, 146), d["name"], 30, Color.WHITE, 262)
			for s in 3:
				var nr: int = d["strecken"][s]
				var y := 176.0 + s * 34.0
				_male_form(bild, nr, Rect2(16, y - 14, 52, 28), 3.0)
				Maler.text(bild, Vector2(74, y + 7), Strecke.STRECKEN[nr]["name"], Maler.passend(Strecke.STRECKEN[nr]["name"], 20, 150.0), Color.WHITE)
				_male_platz(bild, Vector2(247, y), Spiel.bester_platz(nr, Spiel.klasse), Spiel.gefahren(nr)))
		bild.set_meta("lebt", true)
		k.add_child(bild)
		karten.append(k)
	markiere.call()
	UI.schild(inhalt, "Computer", Rect2(60, 512, 170, 80), 30)
	var zahl := UI.schild(inhalt, str(gegner), Rect2(326, 512, 70, 80), 54, Color("ffe45c"))
	var aendern := func(um: int):
		gegner = clampi(gegner + um, 0 if zwei else 1, 7)
		zahl.text = str(gegner)
	UI.knopf(inhalt, "-", Rect2(240, 516, 84, 72), LILA, 48, aendern.bind(-1))
	UI.knopf(inhalt, "+", Rect2(398, 516, 84, 72), LILA, 44, aendern.bind(1))
	if zwei:
		UI.schild(inhalt, "Spieler 2", Rect2(506, 512, 150, 80), 26)
		var feld := LineEdit.new()
		feld.text = Spiel.zweiter_name
		feld.max_length = 12
		feld.alignment = HORIZONTAL_ALIGNMENT_CENTER
		feld.position = Vector2(662, 516)
		feld.size = Vector2(190, 72)
		feld.add_theme_font_size_override("font_size", 32)
		feld.add_theme_stylebox_override("normal", UI.kasten(Color("1c1a3a"), 24, Color("ffe45c"), 4))
		feld.add_theme_stylebox_override("focus", UI.kasten(Color("33306a"), 24, Color.WHITE, 6))
		feld.text_changed.connect(func(t): Spiel.zweiter_name = t.strip_edges() if not t.strip_edges().is_empty() else "Spieler 2")
		inhalt.add_child(feld)
		var wk := UI.knopf(inhalt, Wagen.WAGEN[Spiel.zweiter_wagen]["name"], Rect2(864, 516, 188, 72), LILA, 20, func(): pass)
		wk.pressed.connect(func():
			Spiel.zweiter_wagen = (Spiel.zweiter_wagen + 1) % Wagen.WAGEN.size()
			Spiel.speichere()
			wk.text = Wagen.WAGEN[Spiel.zweiter_wagen]["name"])
		UI.schild(inhalt, "WASD und E,\nPfeile und Enter", Rect2(1056, 512, 180, 80), 19)
	else:
		var da := range(12).filter(func(i): return Spiel.gefahren(i)).size()
		UI.schild(inhalt, "Du bist schon %d von 12 Strecken gefahren" % da if da > 0 else "Zwölf Strecken warten auf dich", Rect2(520, 512, 700, 80), 28, Color("ffe45c") if da < 12 else Color("9dff8a"))
	UI.knopf(inhalt, "Zurück", Rect2(60, 606, 240, 92), BLAU, 36, _zeige_start)
	UI.knopf(inhalt, "Einzelne Strecke", Rect2(324, 606, 370, 92), ORANGE, 36, _zeige_strecken.bind(zwei))
	UI.knopf(inhalt, "Los geht's!", Rect2(718, 606, 502, 92), PINK, 48, func():
		Spiel.pokal_nr = pokal
		Spiel.zuletzt["pokal"] = pokal
		Spiel.speichere()
		Spiel.starte_alleine(gegner, Strecke.POKALE[pokal]["strecken"][0], 3, zwei))


# Kleine Medaille mit dem besten Platz. Häkchen: gefahren, aber in einer anderen Klasse. Leer: noch nie
static func _male_platz(c: CanvasItem, m: Vector2, platz: int, gefahren: bool) -> void:
	if platz > 0:
		c.draw_circle(m, 14, Color("1c1a3a"))
		c.draw_circle(m, 12, MEDAILLEN[platz - 1] if platz <= 3 else Color("8a90b8"))
		c.draw_string(ThemeDB.fallback_font, m + Vector2(-14, 7), str(platz), HORIZONTAL_ALIGNMENT_CENTER, 28, 18, Color("1c1a3a"))
	elif gefahren:
		c.draw_polyline(PackedVector2Array([m + Vector2(-8, 0), m + Vector2(-2, 7), m + Vector2(9, -8)]), Color("9dff8a"), 5.0, true)
	else:
		c.draw_arc(m, 11, 0, TAU, 24, Color(1, 1, 1, 0.55), 2.5, true)


# Alle zwölf Strecken auf einen Blick
func _zeige_strecken(zwei: bool) -> void:
	_neue_seite("strecken")
	UI.knopf(inhalt, "Zurück", Rect2(60, 14, 190, 66), BLAU, 30, _rennen_aussuchen.bind(zwei))
	UI.schild(inhalt, "Welche Strecke?", Rect2(260, 8, 760, 76), 48, Color("ffe45c"))
	strecke = Spiel.zuletzt.get("strecke", 0)
	var plan := Strecke.reihenfolge()
	var karten := []
	var markiere := func():
		for i in 12:
			_hebe_hervor(karten[i], plan[i] == strecke)
	for i in 12:
		var nr: int = plan[i]
		var p := int(i / 3.0)
		var offen: bool = zwei or Spiel.pokal_offen(p)
		var k := UI.knopf(inhalt, "", Rect2(60 + p * 296, 96 + (i % 3) * 164, 272, 148), Strecke.POKALE[p]["farbe"] if offen else Color("5a5a72"), 30, func():
			if offen:
				strecke = nr
				markiere.call()
			else:
				_sag_kurz("Die Strecke gehört zum %s, der ist noch zu." % Strecke.POKALE[p]["name"]))
		var bild := Control.new()
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bild.draw.connect(func():
			_male_form(bild, nr, Rect2(14, 12, 158, 86), 6.0)
			if offen:
				_male_platz(bild, Vector2(244, 30), Spiel.bester_platz(nr, Spiel.klasse), Spiel.gefahren(nr))
			else:
				Maler.schloss(bild, Vector2(222, 50), 1.0)
			var beste: float = Spiel.fortschritt.get("%d-%d" % [Spiel.klasse, nr], {}).get("beste", 0.0)
			if beste > 0.0:
				Maler.text(bild, Vector2(220, 78), Spiel.zeit_text(beste), 18, Color("9dff8a"), 92)
			Maler.text(bild, Vector2(136, 130), Strecke.STRECKEN[nr]["name"], 25, Color.WHITE, 262))
		bild.set_meta("lebt", true)
		k.add_child(bild)
		karten.append(k)
	markiere.call()
	UI.schild(inhalt, "%s, %d Computer" % [Strecke.KLASSEN[Spiel.klasse]["name"], gegner], Rect2(60, 606, 560, 92), 32)
	UI.knopf(inhalt, "Los geht's!", Rect2(718, 606, 502, 92), PINK, 48, func():
		Spiel.pokal_nr = -1
		Spiel.zuletzt["strecke"] = strecke
		Spiel.speichere()
		Spiel.starte_alleine(gegner, strecke, 1, zwei))


# ---------- Code eintippen (eigene Zifferntasten, damit keine Handy-Tastatur nötig ist) ----------

func _zeige_code() -> void:
	_merke_mich()
	_neue_seite("code")
	code = ""
	UI.schild(inhalt, "Wie heißt der Code?", Rect2(60, 210, 520, 60), 42)
	code_felder = UI.schild(inhalt, "", Rect2(60, 290, 520, 130), 110, Color("ffe45c"))
	for i in 10:
		var ziffer := (i + 1) % 10
		var spalte := i % 3 if i < 9 else 1
		var reihe := int(i / 3.0) if i < 9 else 3
		UI.knopf(inhalt, str(ziffer), Rect2(660 + spalte * 175, 212 + reihe * 122, 160, 108), LILA, 56, _ziffer.bind(str(ziffer)))
	UI.knopf(inhalt, "<", Rect2(1010, 578, 160, 108), ORANGE, 50, _ziffer.bind(""))
	UI.knopf(inhalt, "Zurück", Rect2(170, 540, 300, 110), BLAU, 40, _zeige_start)
	_ziffer(" ")


func _ziffer(z: String) -> void:
	if z.is_empty():
		code = code.left(-1)
	elif z != " " and code.length() < 4:
		code += z
	code_felder.text = " ".join(Array((code + "____").left(4).split("")))
	if code.length() == 4:
		_verbinde(code)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if seite == "code":
		if event.keycode >= KEY_0 and event.keycode <= KEY_9:
			_ziffer(str(event.keycode - KEY_0))
		elif event.keycode == KEY_BACKSPACE:
			_ziffer("")
	if event.keycode == KEY_ESCAPE and seite in ["code", "alleine", "zweit", "strecken", "bestenliste", "fehler"]:
		_zeige_start()


# ---------- Verbinden ----------

func _verbinde(zu: String) -> void:
	_merke_mich()
	_neue_seite("warten")
	UI.schild(inhalt, "Ich suche den Server ...", Rect2(0, 300, 1280, 80), 50)
	UI.knopf(inhalt, "Abbrechen", Rect2(490, 520, 300, 100), BLAU, 38, func():
		Netz.trenne()
		_zeige_start())
	Netz.verbinde(zu)


func _zeige_fehler(text: String) -> void:
	_neue_seite("fehler")
	UI.schild(inhalt, text, Rect2(0, 230, 1280, 220), 46)
	UI.knopf(inhalt, "Okay", Rect2(490, 520, 300, 110), PINK, 44, _zeige_start)


# Verbindung mitten im Spiel verloren (z.B. Handy gesperrt): zurück in denselben Raum
func _zeige_abbruch() -> void:
	var zu := Netz.letzter_raum
	_neue_seite("fehler")
	UI.schild(inhalt, "%s\nWillst du zurück in den Raum %s?" % [Netz.letzter_fehler, zu], Rect2(0, 230, 1280, 200), 44)
	Netz.letzter_fehler = ""
	UI.knopf(inhalt, "Zum Start", Rect2(240, 520, 330, 110), BLAU, 40, _zeige_start)
	UI.knopf(inhalt, "Zurück ins Spiel", Rect2(600, 520, 440, 110), GRUEN, 44, _verbinde.bind(zu))


# ---------- Lobby ----------

func _raum_neu() -> void:
	if is_inside_tree() and seite in ["warten", "lobby"]:
		_zeige_lobby()


func _zeige_lobby() -> void:
	_neue_seite("lobby")
	var r := Netz.raum
	var ich := multiplayer.get_unique_id()
	UI.knopf(inhalt, "Raus", Rect2(30, 24, 150, 80), BLAU, 32, func():
		Netz.trenne()
		_zeige_start())
	UI.knopf(inhalt, "?", Rect2(196, 24, 76, 80), GRUEN, 46, _zeige_anleitung)
	UI.schild(inhalt, "Raum-Code", Rect2(270, 18, 216, 90), 36)
	UI.schild(inhalt, r["code"], Rect2(480, 8, 330, 110), 96, Color("ffe45c"))
	UI.knopf(inhalt, "Freunde einladen", Rect2(860, 24, 390, 80), ORANGE, 38, _einladen)

	# Alle Mitspieler mit ihren Autos (bis zu zehn, zwei Reihen)
	var nummern: Array = r["spieler"].keys()
	var orte := _auto_buehne(inhalt, Rect2(40, 124, 1200, 428), nummern.map(func(nr): return Vector2i(r["spieler"][nr]["farbe"], r["spieler"][nr].get("wagen", 0))))
	for i in nummern.size():
		UI.schild(inhalt, r["spieler"][nummern[i]]["name"] + (" (Chef)" if nummern[i] == r["chef"] else ""), Rect2(orte[i] - Vector2(130, 4), Vector2(260, 34)), 25,
			Color("ffe45c") if nummern[i] == ich else Color.WHITE)

	if r["phase"] == "rennen" or r["phase"] == "ergebnis":
		UI.schild(inhalt, "Die Runde läuft schon. Gleich bist du dabei!", Rect2(0, 590, 1280, 90), 42, Color("ffe45c"))
	elif Netz.bin_chef():
		UI.schild(inhalt, "Rennen", Rect2(16, 560, 180, 34), 22)
		UI.knopf(inhalt, "-", Rect2(20, 600, 56, 80), LILA, 42, func(): Netz.wuensche("runden", r["runden"] - 1))
		UI.schild(inhalt, str(r["runden"]), Rect2(76, 596, 50, 90), 46, Color("ffe45c"))
		UI.knopf(inhalt, "+", Rect2(126, 600, 56, 80), LILA, 38, func(): Netz.wuensche("runden", r["runden"] + 1))
		var erste: int = r.get("strecke", -1)   # online sind alle Pokale offen
		var p := -1
		for q in 4:
			if Strecke.POKALE[q]["strecken"][0] == erste:
				p = q
		UI.knopf(inhalt, "Bunt gemischt" if p < 0 else Strecke.POKALE[p]["name"], Rect2(200, 600, 220, 80), ORANGE, 25, func(): Netz.wuensche("strecke", Strecke.POKALE[p + 1]["strecken"][0] if p < 3 else -1))
		var kl: int = r.get("klasse", 1)
		UI.knopf(inhalt, Strecke.KLASSEN[kl]["name"], Rect2(438, 600, 180, 80), Color("8a4fd0"), 25, func(): Netz.wuensche("klasse", (kl + 1) % 4))
		UI.knopf(inhalt, "Los geht's!", Rect2(640, 590, 370, 100), PINK, 48, func(): Netz.wuensche("start"))
		UI.knopf(inhalt, "Fahrzeug", Rect2(1030, 558, 220, 66), LILA, 28, _wagen_wuenschen)
		UI.knopf(inhalt, "Farbe", Rect2(1030, 636, 220, 60), GRUEN, 28, _farbe_wuenschen)
	else:
		var chef: String = r["spieler"].get(r["chef"], {"name": "der Chef"})["name"]
		UI.schild(inhalt, "Warte, bis %s startet ..." % chef, Rect2(60, 590, 920, 90), 40)
		UI.knopf(inhalt, "Fahrzeug", Rect2(1030, 558, 220, 66), LILA, 28, _wagen_wuenschen)
		UI.knopf(inhalt, "Farbe", Rect2(1030, 636, 220, 60), GRUEN, 28, _farbe_wuenschen)
	if link_uhr > 0.0:
		UI.schild(inhalt, link_info, Rect2(0, 118, 1280, 50), 30, Color("9dff8a"))


func _wagen_wuenschen() -> void:
	Spiel.mein_wagen = (Netz.raum["spieler"][multiplayer.get_unique_id()].get("wagen", 0) + 1) % Wagen.WAGEN.size()
	Spiel.speichere()
	Netz.wuensche("wagen", Spiel.mein_wagen)


func _farbe_wuenschen() -> void:
	Spiel.meine_farbe = posmod(Netz.raum["spieler"][multiplayer.get_unique_id()]["farbe"] + 1, 10)
	Spiel.speichere()
	Netz.wuensche("farbe", Spiel.meine_farbe)


# Einladungslink teilen (Teilen-Menü vom Handy) oder in die Zwischenablage kopieren
func _einladen() -> void:
	var zu: String = Netz.raum["code"]
	if OS.has_feature("web"):
		var js := """(function(){
			var link = location.origin + location.pathname + '?raum=%s';
			if (navigator.share) { navigator.share({title:'Alma & Papa Racer', text:'Komm in meinen Raum %s!', url:link}).catch(function(){}); return 'teilen'; }
			if (navigator.clipboard) { navigator.clipboard.writeText(link).catch(function(){}); return 'kopiert'; }
			return ''; })()""" % [zu, zu]
		var wie := str(JavaScriptBridge.eval(js))
		link_info = "Link kopiert! Schick ihn deinen Freunden." if wie == "kopiert" else ("" if wie == "teilen" else "Sag deinen Freunden den Code!")
	else:
		DisplayServer.clipboard_set("https://totenreich.no-net.de/spiele/racer/?raum=" + zu)
		link_info = "Link kopiert! Schick ihn deinen Freunden."
	link_uhr = 4.0
	_zeige_lobby()


# ---------- Malen ----------

func _draw() -> void:
	if inhalt == null:   # auf dem Server gibt es kein Menü
		return
	var g := get_viewport_rect().size
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(g.x, 0), g, Vector2(0, g.y)]),
		PackedColorArray([Color("3f8ce8"), Color("5a6af0"), Color("7a3fc0"), Color("2f5ad0")]))
	for i in 14:   # schräge Tempostreifen
		var x := fposmod(i * 190.0 - uhr * (60.0 + i % 4 * 26.0), g.x + 500.0) - 250.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, g.y), Vector2(x + 60 + i % 3 * 24, g.y), Vector2(x + 300 + i % 3 * 24, 0), Vector2(x + 240, 0)]), Color(1, 1, 1, 0.045))
	for i in int(g.x / 24.0) + 2:   # Zielflagge unten
		for k in 2:
			draw_rect(Rect2(i * 24 - fposmod(uhr * 20.0, 48.0), g.y - 24 + k * 12, 24, 12), Color(1, 1, 1, 0.16) if (i + k) % 2 else Color(0, 0, 0, 0.16))
	if seite in ["start", "code", "warten", "fehler"]:
		_male_titel(g)
	for knoten in inhalt.find_children("*", "Control", true, false):
		if knoten.has_meta("lebt"):
			knoten.queue_redraw()


func _male_titel(g: Vector2) -> void:
	var titel := "Alma & Papa Racer"
	var schrift := ThemeDB.fallback_font
	var gr := 92
	var breite := schrift.get_string_size(titel, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var x := (g.x - breite) / 2.0
	for i in titel.length():   # jeder Buchstabe wabbelt für sich
		var w := schrift.get_string_size(titel[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
		var y := buehne.position.y + 158.0 + sin(uhr * 4.0 + i * 0.6) * 9.0
		draw_set_transform(Vector2(x + w / 2.0, y), sin(uhr * 3.0 + i) * 0.05)
		draw_string_outline(schrift, Vector2(-w / 2.0, 0), titel[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 34, Maler.DUNKEL)
		draw_string(schrift, Vector2(-w / 2.0, 0), titel[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Auto.FARBEN[(i * 3) % 9].lightened(0.15))
		x += w
	draw_set_transform(Vector2.ZERO)
	var version := "Entwickler-Version"
	if FileAccess.file_exists("res://version.txt"):
		version = FileAccess.get_file_as_string("res://version.txt").strip_edges()
	draw_string(schrift, Vector2(buehne.position.x + 64, g.y - 10), version, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.6))
