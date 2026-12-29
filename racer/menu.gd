extends Node2D
# STARTBILDSCHIRM, Code-Eingabe und Lobby (der Warteraum vor dem Spiel).

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Anleitung := preload("res://anleitung.gd")
const Auto := preload("res://auto.gd")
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
var strecke := -1            # -1 = Pokal: alle drei Strecken
var rang := {}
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
	Bestenliste.neu.connect(func(antwort): rang = antwort)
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
	_auto_buehne(inhalt, Rect2(390, 480, 500, 230), [Spiel.meine_farbe])


# ---------- 3D-Autos im Menü: Sie drehen sich auf kleinen Scheiben ----------

# Gibt zurück, wo die Namen hinkommen (unter jedes Auto)
func _auto_buehne(eltern: Node, r: Rect2, farben: Array) -> Array:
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
	var breite := maxf(pro_reihe * 4.6, r.size.x / r.size.y * 3.3 * reihen)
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
		var o := Vector3(x, 0, 0) + kamera.basis.y * (y + 0.25)
		var a = Auto.new()
		fenster.add_child(a)
		a.baue(farben[i], "", false)
		a.position = o
		a.set_meta("dreht", 0.9 + i * 0.05)
		drehende.append(a)
		Bau.knoten(modell, fenster, o)
		orte.append(r.position + r.size / 2.0 + Vector2(x, -y + 1.15) * masstab)
	return orte


# ---------- Bestenliste ----------

func _zeige_bestenliste(nr: int) -> void:
	_merke_mich()
	_neue_seite("bestenliste")
	rang = {}
	Bestenliste.liste = []
	Bestenliste.hole(nr)
	UI.schild(inhalt, "Bestzeiten", Rect2(230, 14, 330, 84), 50, Color("ffe45c"))
	for i in 3:
		UI.knopf(inhalt, Strecke.STRECKEN[i]["name"], Rect2(570 + i * 212, 22, 200, 74), GRUEN if i == nr else LILA, 25, _zeige_bestenliste.bind(i))
	UI.knopf(inhalt, "Zurück", Rect2(30, 22, 190, 74), BLAU, 32, _zeige_start)
	var tafel := Control.new()
	tafel.position = Vector2(90, 112)
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel.set_meta("lebt", true)
	tafel.draw.connect(func():
		tafel.draw_style_box(UI.kasten(Color(0.12, 0.06, 0.2, 0.82), 30), Rect2(0, 0, 1100, 584))
		if Bestenliste.liste.is_empty():
			Maler.text(tafel, Vector2(550, 290), rang.get("fehler", "Noch niemand. Hol dir Platz 1!" if not rang.is_empty() else "Moment ..."), 36, Color.WHITE, 1080)
		for i in mini(Bestenliste.liste.size(), 20):
			var e: Dictionary = Bestenliste.liste[i]
			var o := Vector2(30 + int(i / 10.0) * 540, 52 + (i % 10) * 55.0)
			var meins: bool = e["name"].to_lower() == Spiel.mein_name.to_lower()
			Maler.text(tafel, o, "%d." % (i + 1), 29, [Color("ffd21f"), Color("e4ecff"), Color("ffa04f")][i] if i < 3 else Color(1, 1, 1, 0.8))
			Maler.text(tafel, o + Vector2(64, 0), e["name"], 29, Color("ffe45c") if meins else Color.WHITE)
			Maler.text(tafel, o + Vector2(270, -3), e["datum"], 18, Color(1, 1, 1, 0.6))
			Maler.text(tafel, o + Vector2(452, 0), Spiel.zeit_text(e["punkte"] / 100.0), 28, Color("9dff8a"), 140))
	inhalt.add_child(tafel)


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
	UI.knopf(karte, "<", Rect2(24, 90, 92, 110), LILA, 54, _andere_farbe.bind(-1))
	UI.knopf(karte, ">", Rect2(384, 90, 92, 110), LILA, 54, _andere_farbe.bind(1))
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
	_auto_buehne(start_karte, Rect2(118, 16, 264, 222), [Spiel.meine_farbe])
	UI.schild(start_karte, Auto.FARB_NAMEN[Spiel.meine_farbe], Rect2(118, 226, 264, 40), 26, Color("ffe45c"))


func _andere_farbe(schritt: int) -> void:
	Spiel.meine_farbe = posmod(Spiel.meine_farbe + schritt, 10)
	Spiel.ton("klick", randf_range(0.9, 1.2))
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


func _rennen_aussuchen(zwei: bool) -> void:
	_merke_mich()
	_neue_seite("zweit" if zwei else "alleine")
	UI.schild(inhalt, "Zu zweit an einem Bildschirm" if zwei else "Alleine fahren", Rect2(0, 16, 1280, 80), 54, Color("ffe45c"))
	# Vier Karten: Pokal oder eine einzelne Strecke
	var karten := []
	var markiere := func():
		for i in 4:
			karten[i].modulate = Color.WHITE if i - 1 == strecke else Color(0.62, 0.62, 0.72)
	for i in 4:
		var nr := i - 1
		var k := UI.knopf(inhalt, "", Rect2(60 + i * 296, 112, 272, 230), [ORANGE, Color("4fae4a"), Color("e8905a"), Color("3f5fc0")][i], 30, func():
			strecke = nr
			markiere.call())
		var bild := Control.new()
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var form = null if nr < 0 else Strecke.new(nr)
		bild.draw.connect(func():
			if form == null:
				Maler.pokal(bild, Vector2(136, 88), 1.7)
			else:
				var linie := PackedVector2Array()
				for p in range(0, form.mitte.size(), 5):
					linie.append(Vector2(30, 22) + form.mitte[p] / form.groesse.x * 212.0)
				linie.append(linie[0])
				bild.draw_polyline(linie, Color("1c1a3a"), 17.0, true)
				bild.draw_polyline(linie, Color.WHITE, 11.0, true)
				bild.draw_circle(linie[0], 8, Color("ff4f3a"))
			Maler.text(bild, Vector2(136, 186), "Pokal" if nr < 0 else form.name, 31, Color.WHITE, 268)
			Maler.text(bild, Vector2(136, 212), "alle drei Strecken" if nr < 0 else "ein Rennen", 19, Color("ffe45c"), 268))
		k.add_child(bild)
		karten.append(k)
	markiere.call()
	UI.schild(inhalt, "Computer-Gegner", Rect2(60, 366, 330, 90), 34)
	var zahl := UI.schild(inhalt, str(gegner), Rect2(500, 366, 90, 90), 64, Color("ffe45c"))
	var aendern := func(um: int):
		gegner = clampi(gegner + um, 0 if zwei else 1, 7)
		zahl.text = str(gegner)
	UI.knopf(inhalt, "-", Rect2(400, 370, 96, 84), LILA, 54, aendern.bind(-1))
	UI.knopf(inhalt, "+", Rect2(596, 370, 96, 84), LILA, 48, aendern.bind(1))
	if zwei:
		UI.schild(inhalt, "Spieler 2", Rect2(720, 366, 180, 90), 30)
		var feld := LineEdit.new()
		feld.text = Spiel.zweiter_name
		feld.max_length = 12
		feld.alignment = HORIZONTAL_ALIGNMENT_CENTER
		feld.position = Vector2(900, 370)
		feld.size = Vector2(320, 84)
		feld.add_theme_font_size_override("font_size", 36)
		feld.add_theme_stylebox_override("normal", UI.kasten(Color("1c1a3a"), 24, Color("ffe45c"), 4))
		feld.add_theme_stylebox_override("focus", UI.kasten(Color("33306a"), 24, Color.WHITE, 6))
		feld.text_changed.connect(func(t): Spiel.zweiter_name = t.strip_edges() if not t.strip_edges().is_empty() else "Spieler 2")
		inhalt.add_child(feld)
		UI.schild(inhalt, "%s: W A S D und E.     %s: Pfeiltasten und Enter. Oder zwei Controller." % [Spiel.mein_name, "Spieler 2"], Rect2(0, 470, 1280, 50), 24)
	UI.knopf(inhalt, "Zurück", Rect2(240, 550, 300, 110), BLAU, 40, _zeige_start)
	UI.knopf(inhalt, "Los geht's!", Rect2(570, 550, 470, 110), PINK, 50, func():
		Spiel.speichere()
		Spiel.starte_alleine(gegner, strecke, 3 if strecke < 0 else 1, zwei))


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
	if event.keycode == KEY_ESCAPE and seite in ["code", "alleine", "zweit", "bestenliste", "fehler"]:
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
	var orte := _auto_buehne(inhalt, Rect2(40, 150, 1200, 400), nummern.map(func(nr): return r["spieler"][nr]["farbe"]))
	for i in nummern.size():
		UI.schild(inhalt, r["spieler"][nummern[i]]["name"] + (" (Chef)" if nummern[i] == r["chef"] else ""), Rect2(orte[i] - Vector2(130, 4), Vector2(260, 34)), 25,
			Color("ffe45c") if nummern[i] == ich else Color.WHITE)

	if r["phase"] == "rennen" or r["phase"] == "ergebnis":
		UI.schild(inhalt, "Die Runde läuft schon. Gleich bist du dabei!", Rect2(0, 590, 1280, 90), 42, Color("ffe45c"))
	elif Netz.bin_chef():
		UI.schild(inhalt, "Rennen", Rect2(10, 592, 130, 90), 28)
		UI.knopf(inhalt, "-", Rect2(140, 596, 70, 84), LILA, 46, func(): Netz.wuensche("runden", r["runden"] - 1))
		UI.schild(inhalt, str(r["runden"]), Rect2(210, 592, 54, 90), 50, Color("ffe45c"))
		UI.knopf(inhalt, "+", Rect2(264, 596, 70, 84), LILA, 42, func(): Netz.wuensche("runden", r["runden"] + 1))
		var erste: int = r.get("strecke", -1)
		UI.knopf(inhalt, "Erste Strecke:\n" + ("Zufall" if erste < 0 else Strecke.STRECKEN[erste]["name"]), Rect2(350, 596, 230, 84), ORANGE, 24, func(): Netz.wuensche("strecke", erste + 1 if erste < 2 else -1))
		UI.knopf(inhalt, "Los geht's!", Rect2(600, 586, 400, 104), PINK, 50, func(): Netz.wuensche("start"))
		UI.knopf(inhalt, "Farbe", Rect2(1030, 596, 220, 84), GRUEN, 34, _farbe_wuenschen)
	else:
		var chef: String = r["spieler"].get(r["chef"], {"name": "der Chef"})["name"]
		UI.schild(inhalt, "Warte, bis %s startet ..." % chef, Rect2(60, 590, 920, 90), 40)
		UI.knopf(inhalt, "Farbe", Rect2(1030, 596, 220, 84), GRUEN, 34, _farbe_wuenschen)
	if link_uhr > 0.0:
		UI.schild(inhalt, link_info, Rect2(0, 118, 1280, 50), 30, Color("9dff8a"))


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
	draw_string(schrift, Vector2(0, g.y - 10), version, HORIZONTAL_ALIGNMENT_RIGHT, g.x - 40, 18, Color(1, 1, 1, 0.6))
