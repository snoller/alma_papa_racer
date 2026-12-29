extends Node2D
# STARTBILDSCHIRM
# 1. Start-Animation: Sterne, Sonnenaufgang hinter den Pyramiden, Titel fällt herein.
# 2. Namenswahl: Beide Spieler geben ihren Namen ein (Tastatur oder Controller).

const Zeichnen := preload("res://zeichnen.gd")
const Anleitung := preload("res://anleitung.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var titel_text := "Die Reise ins Totenreich"
var untertitel := "Ein Abenteuer im alten Ägypten"
# Namensvorschläge für den Controller (mit dem Steuerkreuz durchblättern)
var namens_vorschlaege := [
	"Nefertari", "Imhotep", "Ramses", "Kleopatra", "Merit", "Amenhotep",
	"Hatschepsut", "Tutanchamun", "Nofret", "Echnaton", "Teje", "Thutmosis",
]
# ================================================================

const TITEL_START := 2.6     # ab dann fallen die Buchstaben
const ANIMATION_ENDE := 6.5  # ab dann ist alles da

var zeit := 0.0
var phase := "intro"   # intro -> (anleitung) -> menu -> namen -> los
var gong_gespielt := false
var sterne := []       # je [Ort, Funkel-Versatz, Größe]
var staub := []        # je [Ort, Geschwindigkeit]

# Namenswahl
var namen_ebene: Control
# Menü und Online-Bereich
var menu_ebene: Control
var online_ebene: Control
var online_name: LineEdit
var online_server: LineEdit
var online_code: LineEdit
var online_fehler: Label
var online_figur := 0
var figur_knoepfe := []
var erster_menu_knopf: Button
var halle: Control   # Bestenliste ("Halle der Ewigen")
var tab_hinweis: Label
var sethi_knopf: Button  # alleine: gegen Sethi spielen?
var felder := []          # LineEdit pro Spieler
var bereit := []          # ist der Spieler fertig?
var bereit_labels := []
var vorschauen := []      # kleine Figur pro Spieler
var vorschlag_nummer := []
var schwarz: ColorRect


func _ready() -> void:
	Touch.setze_modus("aus")
	if Netz.modus != "lokal":  # online: gleich zum Wartebildschirm
		get_tree().change_scene_to_file.call_deferred("res://warten.tscn")
		return
	# Zum Ausprobieren direkt in ein Level springen: Godot ... -- --level mumie  (oder duat, dorf, wiegen)
	var args := OS.get_cmdline_user_args()
	if "--level" in args and args.find("--level") + 1 < args.size():
		if Spiel.buch.is_empty():   # zum Ausprobieren vom Totengericht: ein paar Probe-Taten
			Spiel.buch = {
				Spiel.spieler[0]["name"]: [
					{"notiz": "Du hast dein Brot geteilt.", "bekenntnis": "Ich habe niemanden hungern lassen.", "gut": true},
					{"notiz": "Du hast die Katze lieb gestreichelt.", "bekenntnis": "Ich habe keine heilige Katze geärgert.", "gut": true}],
				Spiel.spieler[1]["name"]: [
					{"notiz": "Du hast eine Feige geklaut!", "bekenntnis": "Ich habe nicht gestohlen.", "gut": false},
					{"notiz": "Du hast %s 3 Mal geschubst!" % Spiel.spieler[0]["name"], "bekenntnis": "Ich habe niemanden geschubst.", "gut": false}],
			}
		get_tree().change_scene_to_file.call_deferred("res://%s.tscn" % args[args.find("--level") + 1])
		return
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 3
	for i in 140:
		sterne.append([Vector2(zufall.randf_range(0, 1280), zufall.randf_range(0, 520)),
			zufall.randf_range(0, TAU), zufall.randf_range(1.0, 2.6)])
	for i in 60:
		staub.append([Vector2(zufall.randf_range(0, 1280), zufall.randf_range(0, 720)),
			Vector2(zufall.randf_range(8, 30), zufall.randf_range(-6, 6))])
	_baue_namenswahl()
	_baue_menu()
	_baue_online()
	_baue_halle()
	Spiel.musik("musik_dorf")
	if Spiel.intro_gesehen:  # beim zweiten Mal gleich zum Menü
		zeit = ANIMATION_ENDE
		gong_gespielt = true
		_zeige_menu.call_deferred()
	Spiel.intro_gesehen = true


func _process(delta: float) -> void:
	zeit += delta
	if halle != null:   # Bestenliste: nach der Animation und im Menü sichtbar
		var zeigen: bool = phase == "menu" or (phase == "intro" and zeit > 5.0)
		halle.modulate.a = move_toward(halle.modulate.a, 1.0 if zeigen else 0.0, delta * 3.0)
	for teilchen in staub:  # Wüstenstaub weht nach rechts
		teilchen[0] += teilchen[1] * delta
		if teilchen[0].x > 1290:
			teilchen[0].x = -10
	if not gong_gespielt and zeit > _landezeit_letzter_buchstabe():
		gong_gespielt = true
		Spiel.ton("gong")
	for v in vorschauen:
		v.queue_redraw()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if phase == "intro":
		var getippt: bool = event is InputEventScreenTouch and event.pressed
		if getippt or (event.is_action_pressed("start") and not event.is_echo()):
			get_viewport().set_input_as_handled()
			if zeit < ANIMATION_ENDE:
				zeit = ANIMATION_ENDE  # Animation überspringen
			else:
				_zeige_menu()
	elif phase in ["namen", "online"] and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_zeige_menu()   # Esc: zurück zum Menü
	elif phase == "namen":
		# Controller: jeder Controller bedient seine eigene Karte
		if not (event is InputEventJoypadButton and event.pressed):
			return
		for i in Spiel.anzahl:
			# alleine darf jeder Controller die eine Karte bedienen
			if Spiel.anzahl > 1 and event.device != Spiel.spieler[i]["controller"]:
				continue
			match event.button_index:
				JOY_BUTTON_DPAD_LEFT:
					_naechster_vorschlag(i, -1)
				JOY_BUTTON_DPAD_RIGHT:
					_naechster_vorschlag(i, 1)
				JOY_BUTTON_A:
					_setze_bereit(i, not bereit[i])
				JOY_BUTTON_B:
					_setze_bereit(i, false)
			get_viewport().set_input_as_handled()


# ---------- Malen: Himmel, Sonne, Pyramiden, Titel ----------

func _draw() -> void:
	var aufgang := clampf((zeit - 0.8) / 3.5, 0.0, 1.0)  # 0 = Nacht, 1 = Sonne ist oben
	aufgang = aufgang * aufgang * (3.0 - 2.0 * aufgang)   # weicher Verlauf

	# Himmel als Farbverlauf in Streifen
	var oben := Color(0.03, 0.02, 0.12).lerp(Color(0.2, 0.12, 0.4), aufgang)
	var unten := Color(0.1, 0.05, 0.22).lerp(Color(1.0, 0.55, 0.25), aufgang)
	for k in 40:
		var t := k / 39.0
		draw_rect(Rect2(0, k * 14.0, 1280, 15), oben.lerp(unten, t))

	# Sterne, die beim Sonnenaufgang verblassen
	var einblenden := clampf(zeit / 1.0, 0.0, 1.0)
	for stern in sterne:
		var funkeln := 0.6 + 0.4 * sin(zeit * 3.0 + stern[1])
		var alpha := funkeln * einblenden * (1.0 - aufgang * 0.9)
		draw_circle(stern[0], stern[2], Color(1, 1, 0.9, alpha))

	# Sonne mit Leuchten, steigt hinter der großen Pyramide auf
	var sonne := Vector2(640, lerpf(620, 330, aufgang))
	for r in [190.0, 140.0, 105.0]:
		draw_circle(sonne, r, Color(1, 0.7, 0.3, 0.08 + 0.05 * aufgang))
	draw_circle(sonne, 72, Color(1.0, 0.82, 0.35))
	draw_circle(sonne, 60, Color(1.0, 0.9, 0.55))
	# Flügel der Sonnenscheibe (ägyptisches Zeichen), erscheinen oben
	var fluegel := clampf((zeit - 4.0) / 1.0, 0.0, 1.0)
	if fluegel > 0.0:
		for seite in [-1.0, 1.0]:
			for feder in 4:
				var laenge := (150.0 - feder * 22.0) * fluegel
				var y := sonne.y - 10 + feder * 12
				draw_colored_polygon(PackedVector2Array([
					Vector2(sonne.x + seite * 70, y - 6), Vector2(sonne.x + seite * (70 + laenge), y - 2),
					Vector2(sonne.x + seite * (70 + laenge * 0.9), y + 8), Vector2(sonne.x + seite * 70, y + 8),
				]), Color(0.2, 0.45, 0.75) if feder % 2 == 0 else Color(0.95, 0.75, 0.25))

	# Pyramiden als Silhouetten (werden mit der Sonne heller)
	var stein := Color(0.05, 0.03, 0.06).lerp(Color(0.45, 0.26, 0.18), aufgang)
	_pyramide(Vector2(640, 560), 240, stein, aufgang)
	_pyramide(Vector2(330, 575), 150, stein.darkened(0.15), aufgang)
	_pyramide(Vector2(990, 580), 170, stein.darkened(0.1), aufgang)

	# Wüste und Nil
	var sand := Color(0.08, 0.05, 0.08).lerp(Color(0.75, 0.52, 0.3), aufgang)
	draw_rect(Rect2(0, 560, 1280, 160), sand)
	var wasser := Color(0.05, 0.05, 0.15).lerp(Color(0.2, 0.4, 0.7), aufgang)
	draw_rect(Rect2(0, 625, 1280, 34), wasser)
	for k in 26:  # Glitzern auf dem Wasser
		var x := fmod(k * 97.0 + zeit * 25.0, 1300.0) - 10
		var glanz := 0.3 + 0.3 * sin(zeit * 4.0 + k)
		draw_line(Vector2(x, 632 + (k % 3) * 9), Vector2(x + 16, 632 + (k % 3) * 9), Color(1, 0.9, 0.6, glanz * aufgang), 2)

	# Goldener Staub
	for teilchen in staub:
		draw_circle(teilchen[0], 1.6, Color(1, 0.85, 0.5, 0.5 * einblenden))

	if phase in ["intro", "menu"]:
		_male_titel()
	_male_version()


func _pyramide(mitte: Vector2, b: float, farbe: Color, licht: float) -> void:
	var spitze := mitte + Vector2(0, -b * 0.75)
	draw_colored_polygon(PackedVector2Array([mitte + Vector2(-b, 0), spitze, mitte]), farbe.lightened(0.15 * licht))
	draw_colored_polygon(PackedVector2Array([mitte, spitze, mitte + Vector2(b, 0)]), farbe)


func _landezeit_letzter_buchstabe() -> float:
	return TITEL_START + titel_text.length() * 0.06 + 0.5


# Federndes Aufkommen (wie ein Ball, der aufprallt)
func _aufprall(t: float) -> float:
	if t < 1.0 / 2.75:
		return 7.5625 * t * t
	elif t < 2.0 / 2.75:
		t -= 1.5 / 2.75
		return 7.5625 * t * t + 0.75
	elif t < 2.5 / 2.75:
		t -= 2.25 / 2.75
		return 7.5625 * t * t + 0.9375
	t -= 2.625 / 2.75
	return 7.5625 * t * t + 0.984375


# Versionsnummer klein unten rechts (steht in version.txt, die beim Bauen entsteht)
func _male_version() -> void:
	var text := "Entwickler-Version"
	if FileAccess.file_exists("res://version.txt"):
		text = FileAccess.get_file_as_string("res://version.txt").strip_edges()
	var schrift := ThemeDB.fallback_font
	draw_string_outline(schrift, Vector2(0, 712), text, HORIZONTAL_ALIGNMENT_RIGHT, 1270, 15, 4, Color(0, 0, 0, 0.6))
	draw_string(schrift, Vector2(0, 712), text, HORIZONTAL_ALIGNMENT_RIGHT, 1270, 15, Color(1, 1, 1, 0.7))


func _male_titel() -> void:
	var schrift := ThemeDB.fallback_font
	var groesse := 76
	var breite := schrift.get_string_size(titel_text, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x
	var x := (1280.0 - breite) / 2.0
	for k in titel_text.length():
		var buchstabe := titel_text[k]
		var w := schrift.get_string_size(buchstabe, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x
		var t := clampf((zeit - TITEL_START - k * 0.06) / 0.6, 0.0, 1.0)
		if t > 0.0:
			var y := 175.0 - 320.0 * (1.0 - _aufprall(t))
			var ort := Vector2(x, y)
			draw_string_outline(schrift, ort, buchstabe, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, 18, Color(0.9, 0.4, 0.1, 0.35))
			draw_string_outline(schrift, ort, buchstabe, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, 9, Color(0.25, 0.1, 0.0))
			draw_string(schrift, ort, buchstabe, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, Color(1.0, 0.85, 0.3))
		x += w

	# Untertitel blendet ein
	var unter := clampf((zeit - 5.0) / 0.8, 0.0, 1.0)
	if unter > 0.0:
		draw_string_outline(schrift, Vector2(0, 232), untertitel, HORIZONTAL_ALIGNMENT_CENTER, 1280, 28, 7, Color(0.15, 0.05, 0.1, unter))
		draw_string(schrift, Vector2(0, 232), untertitel, HORIZONTAL_ALIGNMENT_CENTER, 1280, 28, Color(1, 0.95, 0.85, unter))

	# "Drücke Start" blinkt
	if zeit > ANIMATION_ENDE and phase == "intro":
		var blinken := 0.55 + 0.45 * sin(zeit * 4.0)
		var text := "Tippe auf den Bildschirm" if Touch.an else "Drücke Start oder Leertaste"
		draw_string_outline(schrift, Vector2(0, 700), text, HORIZONTAL_ALIGNMENT_CENTER, 1280, 30, 8, Color(0, 0, 0, blinken))
		draw_string(schrift, Vector2(0, 700), text, HORIZONTAL_ALIGNMENT_CENTER, 1280, 30, Color(1, 0.9, 0.4, blinken))


# ---------- Namenswahl ----------

func _baue_namenswahl() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)
	namen_ebene = Control.new()
	namen_ebene.set_anchors_preset(Control.PRESET_FULL_RECT)
	namen_ebene.visible = false
	ebene.add_child(namen_ebene)

	var abdunkeln := ColorRect.new()
	abdunkeln.color = Color(0, 0, 0, 0.45)
	abdunkeln.set_anchors_preset(Control.PRESET_FULL_RECT)
	namen_ebene.add_child(abdunkeln)

	var ueberschrift := _neues_label("Wer reist ins Totenreich?", 46, Color(1, 0.85, 0.3))
	ueberschrift.size = Vector2(1280, 60)
	ueberschrift.position = Vector2(0, 30)
	namen_ebene.add_child(ueberschrift)

	for i in Spiel.spieler.size():
		var farbe: Color = Spiel.spieler[i]["farbe"]
		var karte := Panel.new()
		var stil := StyleBoxFlat.new()
		stil.bg_color = Color(0.22, 0.08, 0.38, 0.95)
		stil.border_color = farbe
		stil.set_border_width_all(6)
		stil.set_corner_radius_all(20)
		stil.shadow_color = Color(0, 0, 0, 0.5)
		stil.shadow_size = 10
		karte.add_theme_stylebox_override("panel", stil)
		karte.size = Vector2(480, 470)
		karte.position = Vector2(110 + i * 580, 115)
		namen_ebene.add_child(karte)

		var kopf := _neues_label("SPIELER %d" % (i + 1), 22, Color(1, 1, 1, 0.8))
		kopf.size = Vector2(480, 30)
		kopf.position = Vector2(0, 18)
		karte.add_child(kopf)

		var vorschau := Control.new()
		vorschau.size = Vector2(480, 210)
		vorschau.position = Vector2(0, 50)
		vorschau.draw.connect(_male_vorschau.bind(vorschau, i))
		karte.add_child(vorschau)
		vorschauen.append(vorschau)

		var feld := LineEdit.new()
		feld.text = Spiel.spieler[i]["name"]
		feld.max_length = 14
		feld.alignment = HORIZONTAL_ALIGNMENT_CENTER
		feld.placeholder_text = "Name eingeben"
		feld.add_theme_font_size_override("font_size", 34)
		feld.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
		var feld_stil := StyleBoxFlat.new()
		feld_stil.bg_color = Color(0.1, 0.03, 0.18)
		feld_stil.border_color = Color(1, 0.82, 0.15)
		feld_stil.set_border_width_all(3)
		feld_stil.set_corner_radius_all(12)
		feld_stil.set_content_margin_all(10)
		feld.add_theme_stylebox_override("normal", feld_stil)
		var fokus_stil := feld_stil.duplicate()
		fokus_stil.border_color = farbe.lightened(0.3)
		fokus_stil.set_border_width_all(5)
		feld.add_theme_stylebox_override("focus", fokus_stil)
		feld.size = Vector2(380, 66)
		feld.position = Vector2(50, 275)
		feld.text_submitted.connect(_name_fertig.bind(i))
		feld.text_changed.connect(_name_geaendert.bind(i))
		karte.add_child(feld)
		felder.append(feld)

		var hilfe := _neues_label("Namen tippen, dann Enter oder „Fertig“\nController: Kreuz links/rechts, A = fertig", 17, Color(1, 1, 1, 0.75))
		hilfe.size = Vector2(480, 50)
		hilfe.position = Vector2(0, 345)
		karte.add_child(hilfe)

		# "Fertig"-Knopf zum Antippen (wichtig auf iPhone/iPad, dort kommt Return nicht an)
		var fertig := _menu_knopf("Fertig", Vector2(140, 406), Vector2(200, 54), 26)
		fertig.focus_mode = Control.FOCUS_NONE
		fertig.pressed.connect(func(): _setze_bereit(i, not bereit[i]))
		karte.add_child(fertig)
		bereit_labels.append(fertig)

		bereit.append(false)
		var nummer := namens_vorschlaege.find(Spiel.spieler[i]["name"])
		vorschlag_nummer.append(maxi(nummer, 0))

	tab_hinweis = _neues_label("Tab = zum anderen Feld wechseln", 18, Color(1, 1, 1, 0.7))
	tab_hinweis.size = Vector2(1280, 30)
	tab_hinweis.position = Vector2(0, 610)
	namen_ebene.add_child(tab_hinweis)

	# Alleine: Computer-Gegner Sethi ein- oder ausschalten
	sethi_knopf = _menu_knopf("", Vector2(400, 600), Vector2(480, 56), 22)
	sethi_knopf.focus_mode = Control.FOCUS_NONE
	sethi_knopf.pressed.connect(func():
		Spiel.gegner = "" if Spiel.gegner == "sethi" else "sethi"
		Spiel.setze_einstellung("gegner", Spiel.gegner)
		_beschrifte_sethi())
	namen_ebene.add_child(sethi_knopf)
	_beschrifte_sethi()

	schwarz = ColorRect.new()
	schwarz.color = Color(0, 0, 0, 0)
	schwarz.set_anchors_preset(Control.PRESET_FULL_RECT)
	schwarz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(schwarz)


func _beschrifte_sethi() -> void:
	sethi_knopf.text = "Gegner: Sethi spielt gegen dich" if Spiel.gegner == "sethi" else "Gegner: keiner (antippen für Sethi)"


# anzahl: 1 = alleine, 2 = zu zweit an einem Rechner
func _zeige_namenswahl(anzahl := 2) -> void:
	phase = "namen"
	Spiel.anzahl = anzahl
	sethi_knopf.visible = anzahl == 1
	tab_hinweis.visible = anzahl == 2
	for i in felder.size():
		var karte: Control = felder[i].get_parent()
		karte.visible = i < anzahl
		karte.position.x = 400.0 if anzahl == 1 else 110.0 + i * 580.0   # alleine: Karte in die Mitte
		if bereit[i]:
			_setze_bereit(i, false)
	menu_ebene.visible = false
	Spiel.ton("sprechen")
	namen_ebene.visible = true
	namen_ebene.modulate.a = 0.0
	create_tween().tween_property(namen_ebene, "modulate:a", 1.0, 0.4)
	felder[0].grab_focus()
	felder[0].caret_column = felder[0].text.length()


# ---------- Menü: An einem Rechner / Online ----------

func _baue_menu() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)
	menu_ebene = Control.new()
	menu_ebene.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_ebene.visible = false
	ebene.add_child(menu_ebene)

	var alleine := _menu_knopf("Alleine spielen", Vector2(390, 365), Vector2(500, 68), 30)
	alleine.pressed.connect(_zeige_namenswahl.bind(1))
	menu_ebene.add_child(alleine)
	erster_menu_knopf = alleine
	var lokal := _menu_knopf("Zu zweit an einem Rechner", Vector2(390, 445), Vector2(500, 68), 30)
	lokal.pressed.connect(_zeige_namenswahl.bind(2))
	menu_ebene.add_child(lokal)
	var online := _menu_knopf("Online spielen (zu zweit)", Vector2(390, 525), Vector2(500, 68), 30)
	online.pressed.connect(_zeige_online)
	menu_ebene.add_child(online)
	if OS.has_feature("web"):   # zurück zur Spiele-Übersicht
		var alle := _menu_knopf("Alle Spiele", Vector2(24, 24), Vector2(180, 52), 20)
		alle.pressed.connect(func(): JavaScriptBridge.eval("location.href = '/'"))
		menu_ebene.add_child(alle)
	var erklaerung := _menu_knopf("So geht's", Vector2(220 if OS.has_feature("web") else 24, 24), Vector2(180, 52), 20)
	erklaerung.pressed.connect(_zeige_anleitung)
	menu_ebene.add_child(erklaerung)
	var hilfe := _neues_label("Pfeiltasten / Steuerkreuz und Enter / A", 18, Color(1, 1, 1, 0.75))
	hilfe.size = Vector2(1280, 30)
	hilfe.position = Vector2(0, 606)
	menu_ebene.add_child(hilfe)


# ---------- Bestenliste: Halle der Ewigen ----------

func _baue_halle() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)
	halle = Panel.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.16, 0.06, 0.28, 0.88)
	stil.border_color = Color(1, 0.82, 0.15)
	stil.set_border_width_all(3)
	stil.set_corner_radius_all(16)
	stil.shadow_color = Color(0, 0, 0, 0.4)
	stil.shadow_size = 8
	halle.add_theme_stylebox_override("panel", stil)
	halle.position = Vector2(915, 340)
	halle.size = Vector2(345, 262)
	halle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halle.modulate.a = 0.0
	ebene.add_child(halle)

	# Erst die Liste dieses Geräts zeigen. Sobald die gemeinsame Liste vom Server da ist, wird getauscht.
	_fuelle_halle(Spiel.bestenliste(), "auf diesem Gerät")
	Ruhm.liste_da.connect(func(liste): _fuelle_halle(liste, "alle Spieler"))
	if Ruhm.geladen:
		_fuelle_halle(Ruhm.welt_liste, "alle Spieler")
	Ruhm.hole()


func _fuelle_halle(liste: Array, wer: String) -> void:
	if not is_instance_valid(halle):
		return
	for alt in halle.get_children():
		alt.queue_free()
	var ueberschrift := _neues_label("Halle der Ewigen", 24, Color(1, 0.85, 0.3))
	ueberschrift.size = Vector2(345, 34)
	ueberschrift.position = Vector2(0, 6)
	halle.add_child(ueberschrift)
	var untertitel := _neues_label(wer, 13, Color(1, 1, 1, 0.6))
	untertitel.size = Vector2(345, 16)
	untertitel.position = Vector2(0, 36)
	halle.add_child(untertitel)

	if liste.is_empty():
		var leer := _neues_label("Noch niemand hier.\n\nSpiel los und sammle\nPunkte für Thots Buch!", 19, Color(1, 1, 1, 0.8))
		leer.size = Vector2(345, 180)
		leer.position = Vector2(0, 58)
		halle.add_child(leer)
		return
	for platz in mini(liste.size(), 5):
		var eintrag: Dictionary = liste[platz]
		var farbe: Color = Color(1, 1, 1, 0.9)
		if platz < 3:   # Gold, Silber, Bronze
			farbe = [Color(1, 0.85, 0.3), Color(0.85, 0.85, 0.9), Color(0.85, 0.6, 0.35)][platz]
		var y := 58.0 + platz * 40.0
		var name_label := _neues_label("%d. %s" % [platz + 1, eintrag["name"]], 21, farbe)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_label.size = Vector2(215, 30)
		name_label.position = Vector2(18, y)
		name_label.clip_text = true
		halle.add_child(name_label)
		var punkte_label := _neues_label(str(int(eintrag["punkte"])), 21, farbe)
		punkte_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		punkte_label.size = Vector2(100, 30)
		punkte_label.position = Vector2(227, y)
		halle.add_child(punkte_label)
		var details := "%s · %s" % [eintrag.get("art", ""), eintrag.get("datum", "")]
		if eintrag.has("zeit"):
			details = "%s · %s" % [Spiel.zeit_text(eintrag["zeit"]), details]
		var klein := _neues_label(details, 12, Color(1, 1, 1, 0.55))
		klein.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		klein.size = Vector2(300, 14)
		klein.position = Vector2(40, y + 25)
		halle.add_child(klein)


# Die Spiel-Erklärung (anleitung.gd). Danach geht es ins Menü.
func _zeige_anleitung() -> void:
	phase = "anleitung"
	menu_ebene.visible = false
	var ebene := CanvasLayer.new()
	ebene.layer = 10
	add_child(ebene)
	var a = Anleitung.new()
	a.fertig.connect(func():
		ebene.queue_free()
		_zeige_menu())
	ebene.add_child(a)


func _zeige_menu() -> void:
	if not Spiel.einstellung("erklaert", false):   # beim allerersten Mal kommt zuerst die Erklärung
		_zeige_anleitung()
		return
	phase = "menu"
	namen_ebene.visible = false
	online_ebene.visible = false
	menu_ebene.visible = true
	menu_ebene.modulate.a = 0.0
	create_tween().tween_property(menu_ebene, "modulate:a", 1.0, 0.3)
	erster_menu_knopf.grab_focus()


func _menu_knopf(text: String, ort: Vector2, groesse: Vector2, schrift: int) -> Button:
	var knopf := Button.new()
	knopf.text = text
	knopf.position = ort
	knopf.size = groesse
	knopf.add_theme_font_size_override("font_size", schrift)
	knopf.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	knopf.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
	knopf.add_theme_color_override("font_focus_color", Color(1, 1, 0.8))
	knopf.add_theme_color_override("font_pressed_color", Color.WHITE)
	var stile := {"normal": [Color(0.22, 0.08, 0.38, 0.95), Color(1, 0.82, 0.15), 3],
		"hover": [Color(0.35, 0.14, 0.55), Color(1, 0.9, 0.4), 4],
		"focus": [Color(0.35, 0.14, 0.55), Color(1, 0.95, 0.5), 6],
		"pressed": [Color(0.5, 0.2, 0.7), Color(1, 1, 0.7), 6]}
	for name in stile:
		var stil := StyleBoxFlat.new()
		stil.bg_color = stile[name][0]
		stil.border_color = stile[name][1]
		stil.set_border_width_all(stile[name][2])
		stil.set_corner_radius_all(16)
		stil.shadow_color = Color(0, 0, 0, 0.45)
		stil.shadow_size = 6
		knopf.add_theme_stylebox_override(name, stil)
	return knopf


func _eingabefeld(text: String, ort: Vector2, breite: float, schrift: int) -> LineEdit:
	var feld := LineEdit.new()
	feld.text = text
	feld.position = ort
	feld.size = Vector2(breite, schrift + 26)
	feld.add_theme_font_size_override("font_size", schrift)
	feld.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.1, 0.03, 0.18)
	stil.border_color = Color(1, 0.82, 0.15)
	stil.set_border_width_all(3)
	stil.set_corner_radius_all(10)
	stil.set_content_margin_all(8)
	feld.add_theme_stylebox_override("normal", stil)
	var fokus := stil.duplicate()
	fokus.border_color = Color(1, 0.95, 0.6)
	fokus.set_border_width_all(5)
	feld.add_theme_stylebox_override("focus", fokus)
	return feld


func _baue_online() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)
	online_ebene = Control.new()
	online_ebene.set_anchors_preset(Control.PRESET_FULL_RECT)
	online_ebene.visible = false
	ebene.add_child(online_ebene)

	var abdunkeln := ColorRect.new()
	abdunkeln.color = Color(0, 0, 0, 0.45)
	abdunkeln.set_anchors_preset(Control.PRESET_FULL_RECT)
	online_ebene.add_child(abdunkeln)

	var karte := Panel.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.22, 0.08, 0.38, 0.96)
	stil.border_color = Color(1, 0.82, 0.15)
	stil.set_border_width_all(5)
	stil.set_corner_radius_all(20)
	karte.add_theme_stylebox_override("panel", stil)
	karte.position = Vector2(200, 30)
	karte.size = Vector2(880, 660)
	online_ebene.add_child(karte)

	var ueberschrift := _neues_label("Online spielen", 40, Color(1, 0.85, 0.3))
	ueberschrift.size = Vector2(880, 50)
	ueberschrift.position = Vector2(0, 14)
	karte.add_child(ueberschrift)

	karte.add_child(_beschriftung("Dein Name", Vector2(40, 92)))
	online_name = _eingabefeld(Spiel.einstellung("online_name", Spiel.spieler[0]["name"]), Vector2(250, 80), 400, 28)
	online_name.max_length = 14
	karte.add_child(online_name)

	karte.add_child(_beschriftung("Deine Figur", Vector2(40, 190)))
	online_figur = int(Spiel.einstellung("online_figur", 0))
	var gruppe := ButtonGroup.new()
	for i in 2:
		var knopf := _menu_knopf("", Vector2(250 + i * 220, 140), Vector2(200, 180), 20)
		knopf.toggle_mode = true
		knopf.button_group = gruppe
		var beschriftung := _neues_label("Figur %d" % (i + 1), 20, Color(1, 0.9, 0.5))
		beschriftung.size = Vector2(200, 30)
		beschriftung.position = Vector2(0, 144)
		knopf.add_child(beschriftung)
		var gedrueckt: StyleBoxFlat = knopf.get_theme_stylebox("pressed").duplicate()
		gedrueckt.border_color = Spiel.spieler[i]["farbe"]
		knopf.add_theme_stylebox_override("pressed", gedrueckt)
		knopf.add_theme_stylebox_override("hover_pressed", gedrueckt)
		knopf.button_pressed = i == online_figur
		knopf.pressed.connect(func(): online_figur = i)
		var vorschau := Control.new()
		vorschau.size = Vector2(200, 150)
		vorschau.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vorschau.scale = Vector2(0.65, 0.65)   # Figur ganz in den Knopf (Füße bei 200 * 0.65 = 130)
		vorschau.position = Vector2(35, 8)
		vorschau.draw.connect(_male_vorschau.bind(vorschau, i))
		knopf.add_child(vorschau)
		vorschauen.append(vorschau)
		karte.add_child(knopf)
		figur_knoepfe.append(knopf)

	karte.add_child(_beschriftung("Server", Vector2(40, 352)))
	online_server = _eingabefeld(Spiel.einstellung("server", Netz.standard_adresse()), Vector2(250, 342), 590, 20)
	if OS.has_feature("web"):  # im Browser ist der Server immer der, von dem die Seite kommt
		online_server.text = Netz.standard_adresse()
		online_server.editable = false
	karte.add_child(online_server)

	var neu := _menu_knopf("Neuen Raum erstellen", Vector2(40, 410), Vector2(800, 66), 26)
	neu.pressed.connect(_starte_online.bind("neu"))
	karte.add_child(neu)

	online_code = _eingabefeld("", Vector2(40, 496), 380, 26)
	online_code.placeholder_text = "Raum-Code, z.B. IBIS-42"
	online_code.max_length = 12
	online_code.text_submitted.connect(func(_t): _starte_online("beitreten"))
	karte.add_child(online_code)
	var beitreten := _menu_knopf("Beitreten", Vector2(440, 492), Vector2(400, 66), 26)
	beitreten.pressed.connect(_starte_online.bind("beitreten"))
	karte.add_child(beitreten)

	var zurueck := _menu_knopf("Zurück", Vector2(40, 580), Vector2(200, 56), 22)
	zurueck.pressed.connect(_zeige_menu)
	karte.add_child(zurueck)

	online_fehler = _neues_label("", 20, Color(1, 0.55, 0.45))
	online_fehler.size = Vector2(580, 56)
	online_fehler.position = Vector2(260, 584)
	online_fehler.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	online_fehler.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	karte.add_child(online_fehler)


func _beschriftung(text: String, ort: Vector2) -> Label:
	var label := _neues_label(text, 24, Color(1, 1, 1, 0.9))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.position = ort
	return label


func _zeige_online() -> void:
	phase = "online"
	Spiel.ton("sprechen")
	menu_ebene.visible = false
	online_fehler.text = ""
	online_ebene.visible = true
	online_ebene.modulate.a = 0.0
	create_tween().tween_property(online_ebene, "modulate:a", 1.0, 0.3)
	online_name.grab_focus()
	online_name.caret_column = online_name.text.length()


func _starte_online(aktion: String) -> void:
	var name := online_name.text.strip_edges()
	var code := online_code.text.strip_edges().to_upper()
	if name.is_empty():
		online_fehler.text = "Bitte gib deinen Namen ein."
		online_name.grab_focus()
		return
	if aktion == "beitreten" and code.is_empty():
		online_fehler.text = "Bitte gib den Raum-Code ein."
		online_code.grab_focus()
		return
	Spiel.setze_einstellung("online_name", name)
	Spiel.setze_einstellung("online_figur", online_figur)
	Spiel.setze_einstellung("server", online_server.text.strip_edges())
	Spiel.ton("gut")
	Netz.verbinde(online_server.text.strip_edges(), name, online_figur, aktion, code)
	get_tree().change_scene_to_file("res://warten.tscn")


func _name_fertig(_text: String, i: int) -> void:
	_setze_bereit(i, true)


func _name_geaendert(_text: String, i: int) -> void:
	if bereit[i]:  # wer den Namen wieder ändert, ist nicht mehr fertig
		_setze_bereit(i, false)


func _naechster_vorschlag(i: int, schritt: int) -> void:
	vorschlag_nummer[i] = posmod(vorschlag_nummer[i] + schritt, namens_vorschlaege.size())
	felder[i].text = namens_vorschlaege[vorschlag_nummer[i]]
	Spiel.ton("sprechen")
	if bereit[i]:
		_setze_bereit(i, false)


func _setze_bereit(i: int, wert: bool) -> void:
	if phase != "namen":
		return
	bereit[i] = wert
	var knopf: Button = bereit_labels[i]
	knopf.text = "BEREIT!" if wert else "Fertig"
	knopf.add_theme_color_override("font_color", Color(0.4, 1, 0.45) if wert else Color(1, 0.9, 0.5))
	if wert:
		Spiel.ton("gut")
		# Weiter zum nächsten Feld, das noch nicht fertig ist
		for j in Spiel.anzahl:
			if not bereit[j]:
				felder[j].grab_focus()
				felder[j].caret_column = felder[j].text.length()
				break
	if not bereit.slice(0, Spiel.anzahl).has(false):
		_los()


func _los() -> void:
	phase = "los"
	for i in Spiel.anzahl:
		var name: String = felder[i].text.strip_edges()
		if name.is_empty():
			name = "Spieler %d" % (i + 1)
		for j in i:  # zwei gleiche Namen gehen nicht (Thot würde durcheinanderkommen)
			if Spiel.spieler[j]["name"] == name:
				name += " 2"
		Spiel.spieler[i]["name"] = name
		felder[i].editable = false
	Spiel.namen_speichern()
	Spiel.ton("fanfare")
	Spiel.musik_ausblenden(1.2)
	var blende := create_tween()
	blende.tween_interval(0.6)
	blende.tween_property(schwarz, "color:a", 1.0, 0.8)
	await blende.finished
	get_tree().change_scene_to_file("res://dorf.tscn")


func _male_vorschau(flaeche: Control, i: int) -> void:
	var info: Dictionary = Spiel.spieler[i]
	var s := 2.1 * float(info["groesse"])
	var huepfen := -absf(sin(zeit * 3.0 + i)) * 6.0 if bereit.size() > i and bereit[i] else 0.0
	var fuss := Vector2(flaeche.size.x / 2.0, 200 + huepfen)
	Zeichnen.person(flaeche, fuss, s, Color(0.97, 0.95, 0.88))
	flaeche.draw_rect(Rect2(fuss + Vector2(-10, -63) * s, Vector2(20, 6) * s), info["farbe"])
	flaeche.draw_rect(Rect2(fuss + Vector2(-9, -46) * s, Vector2(18, 3) * s), info["farbe"])
	if info["bart"]:
		flaeche.draw_rect(Rect2(fuss + Vector2(-2.5, -63) * s, Vector2(5, 8) * s), Zeichnen.HAAR)


func _neues_label(text: String, groesse: int, farbe: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", groesse)
	label.add_theme_color_override("font_color", farbe)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", maxi(groesse / 5, 4))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
