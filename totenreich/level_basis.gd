extends Node2D
# GEMEINSAMER TEIL DER LEVEL NACH DEM DORF (Mumifizierung und Duat)
# Beide Spieler sind auf EINEM Bildschirm (kein Split Screen), auch online.
# Diese Datei kümmert sich um Eingabe -> Befehle, Figuren, Texte, Menü und Chat.
# Die Level selbst (mumie.gd, duat.gd) malen nur ihre Welt und reagieren auf ihre Ereignisse.

const BaSkript := preload("res://ba_figur.gd")
const MenuSkript := preload("res://spielmenu.gd")
const PunkteSkript := preload("res://punkte_anzeige.gd")
const ChatSkript := preload("res://chat.gd")

var zustand
var online := false
var meine_plaetze := []
var figuren := []
var hinweis_labels := {}
var dialog_labels := {}
var meldung: Label
var meldung_zeit := 0.0
var gross_text: Label
var schwarz: ColorRect
var ebene: CanvasLayer
var menu
var chat = null
var uhr := 0.0   # für Animationen


# ---------- Das müssen die Level ausfüllen ----------

func _neuer_zustand():
	return null


func _naechste_szene() -> String:
	return ""


func _bei_ereignis(_art: String, _daten: Dictionary) -> void:
	pass


func _hinweis(_i: int) -> String:
	return ""


# ---------- Aufbau ----------

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # Pixel-Bilder bleiben scharf
	online = Netz.ist_online()
	zustand = _neuer_zustand()
	zustand.ereignis.connect(_ereignis)
	if online:
		meine_plaetze = [Netz.mein_platz]
		Netz.spiel_zustand = zustand
		if not Netz.letzter_stand.is_empty():
			zustand.wende_an(Netz.letzter_stand)
	else:
		meine_plaetze = range(Spiel.anzahl)
	for i in Spiel.anzahl:
		var f = BaSkript.new()
		f.zustand = zustand
		f.nummer = i
		f.farbe = Spiel.spieler[i]["farbe"]
		f.bart = Spiel.spieler[i]["bart"]
		f.weich = online
		add_child(f)
		figuren.append(f)
	_baue_anzeige()
	menu = MenuSkript.new()
	add_child(menu)
	Touch.setze_modus("spiel")
	if online:
		chat = ChatSkript.new()
		add_child(chat)
		chat.nachricht.connect(func(platz, text): figuren[platz].sage(text))


func zeige_gross(text: String, abdunkeln := 0.75) -> void:
	gross_text.text = text
	create_tween().tween_property(schwarz, "color:a", abdunkeln if not text.is_empty() else 0.0, 0.6)


func zeige_meldung(text: String, sekunden := 4.0) -> void:
	meldung.text = text
	meldung.visible = not text.is_empty()
	meldung_zeit = sekunden
	meldung.size = Vector2(meldung.size.x, 0)


# ---------- Eingabe -> Befehle ----------

func _eingaben() -> Array:
	if online:
		return [[0, Netz.mein_platz], [1, Netz.mein_platz]]
	if Spiel.anzahl == 1:   # alleine: alle Tasten und Controller steuern die eine Figur
		return [[0, 0], [1, 0]]
	return [[0, 0], [1, 1]]


func _befehl(platz: int, was: String, wert = null) -> void:
	if online:
		Netz.sende_befehl(was, wert)
	else:
		zustand.befehl(platz, was, wert)


func _richtung(satz: int) -> Vector2:
	return Input.get_vector(
		Spiel.aktion(satz, "links"), Spiel.aktion(satz, "rechts"),
		Spiel.aktion(satz, "hoch"), Spiel.aktion(satz, "runter"))


func _touch_platz() -> int:
	return Netz.mein_platz if online else 0


func knopf(platz: int, was: String) -> String:
	if Touch.an and platz == _touch_platz():
		match was:
			"aktion":
				return "A"
			"links":
				return "1"
			"rechts":
				return "2"
			"runter":
				return "3"
	return Spiel.knopf_name(0 if online else platz, was)


func _physics_process(delta: float) -> void:
	var gesperrt: bool = menu.offen or (chat != null and chat.offen)
	if online:
		var richtung := Vector2.ZERO if gesperrt else (_richtung(0) + _richtung(1)).limit_length(1.0)
		Netz.sende_laufen(richtung, delta)
		zustand.zeit += delta   # bis die nächste Nachricht vom Server kommt, läuft die Zeit hier weiter
		return
	if gesperrt:
		return
	if Spiel.anzahl == 1:
		zustand.befehl(0, "laufen", (_richtung(0) + _richtung(1)).limit_length(1.0))
	else:
		for i in Spiel.anzahl:
			zustand.befehl(i, "laufen", _richtung(i))
	zustand.schritt(delta)


func _process(delta: float) -> void:
	uhr += delta
	meldung_zeit -= delta
	if meldung_zeit <= 0.0:
		meldung.visible = false
	for i in meine_plaetze:
		hinweis_labels[i].text = _hinweis(i) if zustand.phase == "spiel" else ""
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or menu.offen or (chat != null and chat.offen):
		return
	if event.is_action_pressed("menu") and (zustand.phase == "spiel" or event is InputEventKey):
		get_viewport().set_input_as_handled()
		menu.oeffnen()
		return
	if chat != null and event.is_action_pressed("chat"):
		get_viewport().set_input_as_handled()
		chat.oeffnen(event is InputEventKey)
		return
	if event is InputEventKey and event.keycode == KEY_SHIFT and event.location == KEY_LOCATION_LEFT:
		return
	if event.is_action_pressed("start"):
		_befehl(-1, "start")
	if zustand.phase != "spiel":
		return
	for paar in _eingaben():
		var satz: int = paar[0]
		var i: int = paar[1]
		if event.is_action_pressed(Spiel.aktion(satz, "aktion")):
			_befehl(i, "aktion")
			return
		if zustand.spieler[i]["dialog"].is_empty() or event is InputEventJoypadMotion:
			continue
		for n in 3:
			if event.is_action_pressed(Spiel.aktion(satz, ["links", "rechts", "runter"][n])):
				_befehl(i, "waehlen", n)
				return


# ---------- Ereignisse ----------

func _ereignis(art: String, daten: Dictionary) -> void:
	var meins: bool = daten.has("spieler") and daten["spieler"] in meine_plaetze
	match art:
		"meldung":
			if meins:
				if not daten.get("ton", "").is_empty():
					Spiel.ton(daten["ton"])
				_zeige_dialog(daten["spieler"], daten["text"], 2.5)
		"info":
			if daten.has("ton"):
				Spiel.ton(daten["ton"])
			zeige_meldung(daten["text"], 6.0)
			Spiel.sprich(daten["text"], daten.get("stimme", "erzaehler"))
		"dialog_offen":
			if daten.has("ton"):
				Spiel.ton(daten["ton"])
			elif meins:
				Spiel.ton("sprechen")
			if meins:
				var text: String = daten["frage"] + "\n"
				for n in daten["optionen"].size():
					text += "\n[%s] %s" % [knopf(daten["spieler"], ["links", "rechts", "runter"][n]), daten["optionen"][n]]
				_zeige_dialog(daten["spieler"], text, 0.0)
				Spiel.sprich(daten["frage"], daten.get("stimme", "erzaehler"))
			if daten["spieler"] == _touch_platz():
				var texte := []
				for option in daten["optionen"]:
					texte.append("%d  %s" % [texte.size() + 1, option])
				Touch.zeige_wahl(texte)
		"dialog_zu":
			if daten["spieler"] == _touch_platz():
				Touch.verstecke_wahl()
			if meins:
				dialog_labels[daten["spieler"]].visible = false
		"level_fertig":
			if not online:
				Spiel.extras_dazu(zustand.punkte)   # für die Punkte am Ende
				Spiel.zeit_dazu(zustand.punkte.keys(), zustand.zeit)   # wie lange das Level gedauert hat
				Spiel.still()
				get_tree().change_scene_to_file(_naechste_szene())
			return
	_bei_ereignis(art, daten)


# Kleiner Papyrus-Kasten für einen Spieler (links oder rechts unten).
# sekunden = 0: bleibt stehen, bis er geschlossen wird
func _zeige_dialog(i: int, text: String, sekunden: float) -> void:
	var kasten: Label = dialog_labels[i]
	kasten.text = text
	kasten.visible = true
	kasten.size = Vector2(kasten.size.x, 0)
	kasten.size.y = kasten.get_minimum_size().y
	kasten.position.y = 650.0 - kasten.size.y
	kasten.set_meta("bis", uhr + sekunden if sekunden > 0.0 else -1.0)
	if sekunden > 0.0:
		get_tree().create_timer(sekunden).timeout.connect(func():
			if is_instance_valid(kasten) and kasten.get_meta("bis") > 0.0 and uhr >= kasten.get_meta("bis") - 0.05:
				kasten.visible = false)


func _baue_anzeige() -> void:
	ebene = CanvasLayer.new()
	add_child(ebene)
	var anzahl := meine_plaetze.size()
	for v in anzahl:
		var i: int = meine_plaetze[v]
		var breite := 1280.0 / anzahl
		var links := v * breite
		var hinweis := _neues_label(22, Spiel.spieler[i]["farbe"].lightened(0.35))
		hinweis.size = Vector2(breite, 36)
		hinweis.position = Vector2(links, 676)
		hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ebene.add_child(hinweis)
		hinweis_labels[i] = hinweis

		var dialog := _papyrus(19)
		dialog.size = Vector2(minf(breite - 40, 600), 120)
		dialog.position = Vector2(links + (breite - dialog.size.x) / 2.0, 500)
		dialog.visible = false
		var rand := dialog.get_theme_stylebox("normal") as StyleBoxFlat
		rand.border_color = Spiel.spieler[i]["farbe"]
		ebene.add_child(dialog)
		dialog_labels[i] = dialog

		# Punkte-Abzeichen oben in der Ecke (links für den ersten, rechts für den zweiten)
		var punkte = PunkteSkript.new()
		punkte.zustand = zustand
		punkte.platz = i
		ebene.add_child(punkte)
		punkte.position = Vector2(16, 14) if v == 0 else Vector2(1280 - 16 - punkte.size.x, 14)

	meldung = _papyrus(21)
	meldung.size = Vector2(680, 0)
	meldung.position = Vector2(300, 8)
	meldung.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meldung.visible = false
	ebene.add_child(meldung)

	schwarz = ColorRect.new()
	schwarz.color = Color(0, 0, 0, 0)
	schwarz.size = Vector2(1280, 720)
	schwarz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(schwarz)

	gross_text = _neues_label(34, Color.WHITE)
	gross_text.size = Vector2(1180, 720)
	gross_text.position = Vector2(50, 0)
	gross_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gross_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gross_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ebene.add_child(gross_text)


func _papyrus(schrift: int) -> Label:
	var label := Label.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.96, 0.9, 0.72, 0.96)
	stil.border_color = Color(0.45, 0.3, 0.12)
	stil.set_border_width_all(4)
	stil.set_corner_radius_all(10)
	stil.set_content_margin_all(14)
	stil.shadow_color = Color(0, 0, 0, 0.35)
	stil.shadow_size = 8
	label.add_theme_stylebox_override("normal", stil)
	label.add_theme_color_override("font_color", Color(0.25, 0.15, 0.05))
	label.add_theme_font_size_override("font_size", schrift)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _neues_label(schriftgroesse: int, farbe: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", schriftgroesse)
	label.add_theme_color_override("font_color", farbe)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", schriftgroesse / 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


# ---------- Malhilfen ----------

# Senkrechter Farbverlauf (für Himmel, Wände, Böden)
func verlauf(r: Rect2, oben: Color, unten: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([oben, oben, unten, unten]))


# Weiches Leuchten (z.B. Fackeln): mehrere halbdurchsichtige Kreise
func leuchten(mitte: Vector2, radius: float, farbe: Color) -> void:
	for k in 6:
		var t := 1.0 - k / 6.0
		draw_circle(mitte, radius * t, Color(farbe, farbe.a * 0.18))


func fackel(fuss: Vector2) -> void:
	draw_rect(Rect2(fuss + Vector2(-4, -40), Vector2(8, 40)), Color(0.35, 0.22, 0.1))
	draw_rect(Rect2(fuss + Vector2(-8, -46), Vector2(16, 8)), Color(0.55, 0.4, 0.2))
	var f := sin(uhr * 12.0 + fuss.x) * 3.0
	leuchten(fuss + Vector2(0, -58), 120, Color(1, 0.7, 0.3, 0.5))
	draw_colored_polygon(PackedVector2Array([fuss + Vector2(-9, -46), fuss + Vector2(9, -46), fuss + Vector2(f, -76)]), Color(1, 0.55, 0.1))
	draw_colored_polygon(PackedVector2Array([fuss + Vector2(-5, -46), fuss + Vector2(5, -46), fuss + Vector2(f * 0.6, -66)]), Color(1, 0.9, 0.4))
