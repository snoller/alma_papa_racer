extends Node2D
# STARTBILDSCHIRM, Code-Eingabe und Lobby (der Warteraum vor dem Spiel).

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Anleitung := preload("res://anleitung.gd")
const LILA := Color("8b46d8")
const PINK := Color("ff4f79")
const GRUEN := Color("38b449")
const BLAU := Color("2f8fe0")
const ORANGE := Color("f28a1c")

var uhr := 0.0
var seite := ""            # "start", "code", "warten", "lobby", "fehler"
var buehne: Control        # 1280x720 groß, immer in der Mitte
var inhalt: Control
var code := ""
var code_felder: Label
var name_feld: LineEdit
var bots := 4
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
	if inhalt != null:
		inhalt.queue_free()
	inhalt = Control.new()
	inhalt.size = Vector2(1280, 720)
	inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buehne.add_child(inhalt)


func _process(delta: float) -> void:
	uhr += delta
	link_uhr -= delta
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
	feld.add_theme_stylebox_override("normal", UI.kasten(Color("3b1645"), 28, Color("ffe45c"), 5))
	feld.add_theme_stylebox_override("focus", UI.kasten(Color("552266"), 28, Color.WHITE, 7))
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
	var figur := Control.new()
	figur.position = Vector2(640, 600)
	figur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figur.set_meta("lebt", true)
	figur.draw.connect(func(): Maler.glibber(figur, Vector2(0, 80), 2.5, Spiel.meine_farbe, {"zeit": uhr, "stauch": 1.0 + 0.07 * sin(uhr * 5.0), "gesicht": "jubel"}))
	inhalt.add_child(figur)


# ---------- Bestenliste ----------

func _zeige_bestenliste() -> void:
	_merke_mich()
	_neue_seite("bestenliste")
	rang = {}
	Bestenliste.hole()
	UI.schild(inhalt, "Bestenliste", Rect2(240, 14, 800, 84), 62, Color("ffe45c"))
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
			Maler.text(tafel, o + Vector2(290, -3), e["datum"], 18, Color(1, 1, 1, 0.6))
			Maler.text(tafel, o + Vector2(452, 0), str(int(e["punkte"])), 32, Color("9dff8a"), 120))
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
	karte.add_theme_stylebox_override("panel", UI.kasten(Color(0.23, 0.09, 0.32, 0.85), 34))
	karte.position = Vector2(60, 250)
	karte.size = Vector2(500, 410)
	karte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inhalt.add_child(karte)
	UI.knopf(karte, "<", Rect2(24, 90, 92, 110), LILA, 54, _andere_farbe.bind(-1))
	UI.knopf(karte, ">", Rect2(384, 90, 92, 110), LILA, 54, _andere_farbe.bind(1))
	var figur := Control.new()
	figur.position = Vector2(250, 215)
	figur.draw.connect(func():
		Maler.glibber(figur, Vector2.ZERO, 3.0, Spiel.meine_farbe, {"zeit": uhr, "stauch": 1.0 + 0.07 * sin(uhr * 5.0), "neig": 0.12 * sin(uhr * 2.3)})
		Maler.text(figur, Vector2(0, 42), Maler.SORTEN[Spiel.meine_farbe], 28, Color("ffe45c"), 300))
	karte.add_child(figur)
	figur.set_meta("lebt", true)
	name_feld = LineEdit.new()
	name_feld.text = Spiel.mein_name
	name_feld.max_length = 12
	name_feld.placeholder_text = "Dein Name"
	name_feld.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_feld.position = Vector2(24, 278)
	name_feld.size = Vector2(340, 86)
	name_feld.add_theme_font_size_override("font_size", 40)
	name_feld.add_theme_color_override("font_color", Color.WHITE)
	name_feld.add_theme_stylebox_override("normal", UI.kasten(Color("3b1645"), 24, Color("ffe45c"), 4))
	name_feld.add_theme_stylebox_override("focus", UI.kasten(Color("552266"), 24, Color.WHITE, 6))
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
		UI.knopf(inhalt, "Mitspielen mit Code", Rect2(610, 402, 610, 104), GRUEN, 42, _zeige_code)
	UI.knopf(inhalt, "Alleine üben", Rect2(610, 534, 295, 96), BLAU, 34, _zeige_alleine)
	UI.knopf(inhalt, "Bestenliste", Rect2(925, 534, 295, 96), ORANGE, 34, _zeige_bestenliste)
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


func _andere_farbe(schritt: int) -> void:
	Spiel.meine_farbe = posmod(Spiel.meine_farbe + schritt, 10)
	Spiel.ton("sprung", randf_range(0.9, 1.2))


func _merke_mich() -> void:
	if Spiel.mein_name.is_empty():
		Spiel.mein_name = Spiel.namen_ideen.pick_random()
	Spiel.speichere()


# ---------- Alleine ----------

func _zeige_alleine() -> void:
	_merke_mich()
	_neue_seite("alleine")
	UI.schild(inhalt, "Gegen wie viele Computer-Glibberlinge?", Rect2(0, 220, 1280, 70), 42)
	var zahl := UI.schild(inhalt, str(bots), Rect2(540, 310, 200, 130), 110, Color("ffe45c"))
	var aendern := func(um: int):
		bots = clampi(bots + um, 0, 9)
		zahl.text = str(bots)
	UI.knopf(inhalt, "-", Rect2(390, 320, 130, 110), LILA, 70, aendern.bind(-1))
	UI.knopf(inhalt, "+", Rect2(760, 320, 130, 110), LILA, 60, aendern.bind(1))
	UI.knopf(inhalt, "Zurück", Rect2(240, 520, 300, 110), BLAU, 40, _zeige_start)
	UI.knopf(inhalt, "Los geht's!", Rect2(570, 520, 470, 110), PINK, 50, func(): Spiel.starte_alleine(bots))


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
	if event.keycode == KEY_ESCAPE and seite in ["code", "alleine", "bestenliste", "fehler"]:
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

	# Alle Mitspieler (bis zu zehn, zwei Reihen)
	var nummern: Array = r["spieler"].keys()
	var pro_reihe := 5
	for i in nummern.size():
		var s: Dictionary = r["spieler"][nummern[i]]
		var in_reihe: int = mini(pro_reihe, nummern.size() - int(i / 5.0) * 5)
		var x := 640.0 + ((i % 5) - (in_reihe - 1) / 2.0) * 230.0
		var y := 278.0 + int(i / 5.0) * 212.0 if nummern.size() > 5 else 390.0
		var gross := 2.0 if nummern.size() > 5 else 2.7
		var f := Control.new()
		f.position = Vector2(x, y)
		var nr: int = nummern[i]
		f.set_meta("lebt", true)
		f.draw.connect(func():
			var h := maxf(sin(uhr * 4.0 + nr % 7), 0.0)
			Maler.glibber(f, Vector2(0, -h * 24.0), gross, s["farbe"], {"zeit": uhr + nr % 5, "stauch": 0.9 + 0.2 * h})
			Maler.text(f, Vector2(0, 36), s["name"] + (" (Chef)" if nr == r["chef"] else ""), 27, Color("ffe45c") if nr == ich else Color.WHITE, 240))
		inhalt.add_child(f)

	if r["phase"] == "rennen" or r["phase"] == "ergebnis":
		UI.schild(inhalt, "Die Runde läuft schon. Gleich bist du dabei!", Rect2(0, 590, 1280, 90), 42, Color("ffe45c"))
	elif Netz.bin_chef():
		UI.schild(inhalt, "Runden", Rect2(60, 592, 170, 90), 34)
		UI.knopf(inhalt, "-", Rect2(230, 596, 90, 84), LILA, 50, func(): Netz.wuensche("runden", r["runden"] - 1))
		UI.schild(inhalt, str(r["runden"]), Rect2(325, 592, 80, 90), 56, Color("ffe45c"))
		UI.knopf(inhalt, "+", Rect2(410, 596, 90, 84), LILA, 46, func(): Netz.wuensche("runden", r["runden"] + 1))
		UI.knopf(inhalt, "Los geht's!", Rect2(560, 586, 420, 104), PINK, 52, func(): Netz.wuensche("start"))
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
			if (navigator.share) { navigator.share({title:'Glibber-Galopp', text:'Komm in meinen Raum %s!', url:link}).catch(function(){}); return 'teilen'; }
			if (navigator.clipboard) { navigator.clipboard.writeText(link).catch(function(){}); return 'kopiert'; }
			return ''; })()""" % [zu, zu]
		var wie := str(JavaScriptBridge.eval(js))
		link_info = "Link kopiert! Schick ihn deinen Freunden." if wie == "kopiert" else ("" if wie == "teilen" else "Sag deinen Freunden den Code!")
	else:
		DisplayServer.clipboard_set("https://totenreich.no-net.de/spiele/glibber/?raum=" + zu)
		link_info = "Link kopiert! Schick ihn deinen Freunden."
	link_uhr = 4.0
	_zeige_lobby()


# ---------- Malen ----------

func _draw() -> void:
	if inhalt == null:   # auf dem Server gibt es kein Menü
		return
	var g := get_viewport_rect().size
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(g.x, 0), g, Vector2(0, g.y)]),
		PackedColorArray([Color("ff8a5c"), Color("ff5f9e"), Color("7a2fc0"), Color("5a2bb5")]))
	for i in 12:   # große Glibberblasen steigen auf
		var y := g.y + 80.0 - fposmod(uhr * (22.0 + i * 5.0) + i * 137.0, g.y + 160.0)
		var x := fposmod(i * 173.0, g.x) + sin(uhr + i) * 20.0
		draw_circle(Vector2(x, y), 24.0 + (i % 5) * 13.0, Color(1, 1, 1, 0.07))
	if seite in ["start", "alleine", "code", "warten", "fehler"]:
		_male_titel(g)
	for knoten in inhalt.find_children("*", "Control", true, false):
		if knoten.has_meta("lebt"):
			knoten.queue_redraw()


func _male_titel(g: Vector2) -> void:
	var titel := "Glibber-Galopp"
	var schrift := ThemeDB.fallback_font
	var gr := 106
	var breite := schrift.get_string_size(titel, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var x := (g.x - breite) / 2.0
	for i in titel.length():   # jeder Buchstabe wabbelt für sich
		var w := schrift.get_string_size(titel[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
		var y := buehne.position.y + 158.0 + sin(uhr * 4.0 + i * 0.6) * 9.0
		draw_set_transform(Vector2(x + w / 2.0, y), sin(uhr * 3.0 + i) * 0.05)
		draw_string_outline(schrift, Vector2(-w / 2.0, 0), titel[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 34, Maler.DUNKEL)
		draw_string(schrift, Vector2(-w / 2.0, 0), titel[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Maler.FARBEN[(i * 3) % 10].lightened(0.15))
		x += w
	draw_set_transform(Vector2.ZERO)
	var version := "Entwickler-Version"
	if FileAccess.file_exists("res://version.txt"):
		version = FileAccess.get_file_as_string("res://version.txt").strip_edges()
	draw_string(schrift, Vector2(0, g.y - 10), version, HORIZONTAL_ALIGNMENT_RIGHT, g.x - 40, 18, Color(1, 1, 1, 0.6))
