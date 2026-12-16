extends Node
# LEVEL 0: Ein Tag im alten Ägypten. Zu zweit, mit geteiltem Bildschirm.
#
# Diese Datei ist nur für ANZEIGE und EINGABE zuständig:
# - Tasten und Controller werden zu Befehlen an den Spielzustand.
# - Wenn im Spielzustand etwas passiert (Ereignis), zeigen wir es an und spielen Töne.
# Was im Dorf WIRKLICH passiert und alle Begegnungen stehen in dorf_zustand.gd.
# Wo Häuser und Tempel stehen, steht in dorf_karte.gd.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var kamera_zoom := 1.0   # größer = näher dran
# ================================================================

const ZustandSkript := preload("res://dorf_zustand.gd")
const WeltSkript := preload("res://dorf_welt.gd")
const FigurSkript := preload("res://figur.gd")
const BegegnungSkript := preload("res://begegnung.gd")
const ZaehlerSkript := preload("res://zaehler.gd")

var zustand          # der Spielzustand (dorf_zustand.gd)
var ich_bin_chef := true   # an einem Rechner sind wir selbst der Chef

var welt
var figuren := []
var kameras := []
var begegnung_knoten := []
var hinweis_labels := []
var dialog_labels := []
var zaehler := []          # das Begegnungs-Abzeichen pro Spieler
var zeit_label: Label
var himmel: CanvasModulate
var gross_text: Label
var schwarz: ColorRect
var sonne: Control


func _ready() -> void:
	zustand = ZustandSkript.new()
	zustand.ereignis.connect(_bei_ereignis)
	_baue_geteilten_bildschirm()
	_setze_figuren()
	_baue_anzeige()
	_aktualisiere_zaehler()
	Spiel.musik("musik_dorf")
	gross_text.text = "Ägypten, vor etwa 3500 Jahren.\nEin ganz normaler Tag am Nil …\n\nDie Götter sehen alles.\nWenn ihr fertig seid, geht nach Hause schlafen.\n\nSchubsen: %s [Q], %s [Shift rechts], Controller [X]\n[Leertaste / A] Los geht's      [M] Musik an/aus" % [
		Spiel.spieler[0]["name"], Spiel.spieler[1]["name"]]


func _physics_process(delta: float) -> void:
	# Laufen: Tastatur oder Stick werden zum Befehl "laufen"
	for i in figuren.size():
		var richtung := Input.get_vector(
			Spiel.aktion(i, "links"), Spiel.aktion(i, "rechts"),
			Spiel.aktion(i, "hoch"), Spiel.aktion(i, "runter"))
		zustand.befehl(i, "laufen", richtung)
	# Die Zeit läuft (das darf nur der Chef)
	if ich_bin_chef:
		zustand.schritt(delta)


func _process(_delta: float) -> void:
	for i in figuren.size():
		kameras[i].position = figuren[i].position + Vector2(0, -40)
	welt.setze_schlaefer(zustand.anzahl_schlaefer())

	if zustand.phase == "tag":
		_faerbe_himmel()
		sonne.queue_redraw()
		var rest := int(ceilf(zustand.restzeit()))
		zeit_label.text = "Noch %d:%02d" % [rest / 60, rest % 60]
		if rest <= 30:  # die letzten 30 Sekunden in Orange
			zeit_label.add_theme_color_override("font_color", Color(1, 0.6, 0.2))
		_aktualisiere_hinweise()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	# Die LINKE Shift-Taste gehört niemandem (Papa schubst nur mit der rechten)
	if event is InputEventKey and event.keycode == KEY_SHIFT and event.location == KEY_LOCATION_LEFT:
		return
	if event.is_action_pressed("start"):
		zustand.befehl(-1, "start")
	if zustand.phase != "tag":
		return

	for i in figuren.size():
		if event.is_action_pressed(Spiel.aktion(i, "schubsen")):
			zustand.befehl(i, "schubsen")
			continue
		if event.is_action_pressed(Spiel.aktion(i, "aktion")):
			zustand.befehl(i, "aktion")
			continue
		var dialog: Dictionary = zustand.spieler[i]["dialog"]
		if dialog.is_empty() or dialog["phase"] != "frage":
			continue
		# Entscheiden nur mit Tasten oder Steuerkreuz, nicht mit dem Stick
		# (sonst wählt man aus Versehen, weil man den Stick noch gedrückt hält)
		if event is InputEventJoypadMotion:
			continue
		if event.is_action_pressed(Spiel.aktion(i, "links")):
			zustand.befehl(i, "waehlen", 0)
		elif event.is_action_pressed(Spiel.aktion(i, "rechts")):
			zustand.befehl(i, "waehlen", 1)
		elif event.is_action_pressed(Spiel.aktion(i, "runter")):
			zustand.befehl(i, "waehlen", 2)


# ---------- Ereignisse aus dem Spielzustand ----------

func _bei_ereignis(art: String, daten: Dictionary) -> void:
	match art:
		"tag_beginnt":
			gross_text.text = ""
		"dialog_offen":
			Spiel.ton("sprechen")
			_zeige_frage(daten["spieler"])
		"gewaehlt":
			Spiel.ton("gut" if daten["gut"] else "boese")
			_zeige_antwort(daten["spieler"])
			begegnung_knoten[daten["begegnung"]].queue_redraw()
			_aktualisiere_zaehler()
		"dialog_zu":
			dialog_labels[daten["spieler"]].visible = false
		"geschubst":
			Spiel.ton("schubs")
		"schlaeft":
			Spiel.ton("schlafen")
		"abend":
			_zeige_abend(daten["eingeschlafen"])
		"weiter":
			gross_text.text = _nacht_text() + "\n\nIhre Reise ins Totenreich beginnt …\n\n[Leertaste / A] Weiter"
		"zum_gericht":
			get_tree().change_scene_to_file("res://wiegen.tscn")


func _aktualisiere_hinweise() -> void:
	for i in figuren.size():
		var s: Dictionary = zustand.spieler[i]
		var taste := Spiel.knopf_name(i, "aktion")
		if not s["dialog"].is_empty():
			hinweis_labels[i].text = ""
		elif s["schlaeft"]:
			hinweis_labels[i].text = "Zzz … du schläfst.   [%s] Aufwachen" % taste
		elif s["am_haus"]:
			hinweis_labels[i].text = "[%s] Schlafen gehen" % taste
		elif s["naechste"] >= 0:
			hinweis_labels[i].text = "[%s] %s" % [taste, zustand.begegnungen[s["naechste"]]["daten"]["titel"]]
		elif zustand.alles_erledigt(i):
			hinweis_labels[i].text = "Alles erledigt! Geh nach Hause schlafen."
		else:
			hinweis_labels[i].text = ""


func _aktualisiere_zaehler() -> void:
	for i in figuren.size():
		zaehler[i].setze(zustand.anzahl_erledigt(i), zustand.begegnungen.size())


func _faerbe_himmel() -> void:
	var t: float = zustand.zeit / zustand.tag_dauer
	var farbe := Color.WHITE
	if t > 0.65:
		farbe = Color.WHITE.lerp(Color(1.0, 0.72, 0.5), clampf((t - 0.65) / 0.25, 0.0, 1.0))
	if t > 0.9:
		farbe = Color(1.0, 0.72, 0.5).lerp(Color(0.55, 0.45, 0.65), clampf((t - 0.9) / 0.1, 0.0, 1.0))
	himmel.color = farbe


func _zeige_abend(eingeschlafen: bool) -> void:
	for i in figuren.size():
		dialog_labels[i].visible = false
		hinweis_labels[i].text = ""
	var namen := PackedStringArray()
	for s in zustand.spieler:
		namen.append(s["name"])
	zeit_label.text = ""
	Spiel.musik_ausblenden(3.0)
	Spiel.ton("gong")
	var blende := create_tween()
	blende.tween_property(schwarz, "color:a", 0.8, 4.0)
	if eingeschlafen:
		gross_text.text = "Müde vom langen Tag legten sich\n%s schlafen …" % " und ".join(namen)
	else:
		gross_text.text = "Die Sonne geht unter über dem Nil …"
	await get_tree().create_timer(3.0).timeout
	if zustand.phase == "abend":  # (falls es nicht schon weitergeht)
		gross_text.text = _nacht_text()


func _nacht_text() -> String:
	var namen := PackedStringArray()
	for s in zustand.spieler:
		namen.append(s["name"])
	return "In dieser Nacht schliefen %s ein\nund wachten nicht mehr auf." % " und ".join(namen)


# ---------- Dialoge anzeigen ----------

func _zeige_frage(i: int) -> void:
	var b: Dictionary = zustand.begegnungen[zustand.spieler[i]["dialog"]["begegnung"]]["daten"]
	var tasten_fuer_wahl := ["links", "rechts", "runter"]
	var text: String = b["frage"] + "\n"
	for n in b["optionen"].size():
		text += "\n[%s] %s" % [Spiel.knopf_name(i, tasten_fuer_wahl[n]), b["optionen"][n]["text"]]
	dialog_labels[i].text = text
	_platziere_dialog(i)
	dialog_labels[i].visible = true


func _zeige_antwort(i: int) -> void:
	var dialog: Dictionary = zustand.spieler[i]["dialog"]
	var wahl: Dictionary = zustand.begegnungen[dialog["begegnung"]]["daten"]["optionen"][dialog["wahl"]]
	dialog_labels[i].text = "%s\n\n[%s] Weiter" % [wahl["antwort"], Spiel.knopf_name(i, "aktion")]
	_platziere_dialog(i)


# Der Dialogkasten wächst mit dem Text nach oben, damit nichts abgeschnitten wird.
func _platziere_dialog(i: int) -> void:
	var kasten: Label = dialog_labels[i]
	kasten.size = Vector2(kasten.size.x, 0)
	kasten.size.y = maxf(kasten.get_minimum_size().y, 150.0)
	kasten.position.y = 708.0 - kasten.size.y


# ---------- Aufbau: geteilter Bildschirm ----------

func _baue_geteilten_bildschirm() -> void:
	var reihe := HBoxContainer.new()
	reihe.set_anchors_preset(Control.PRESET_FULL_RECT)
	reihe.add_theme_constant_override("separation", 0)
	add_child(reihe)

	var erste_welt: World2D = null
	for i in Spiel.spieler.size():
		if i > 0:
			var trennlinie := ColorRect.new()
			trennlinie.color = Color(0.25, 0.15, 0.05)
			trennlinie.custom_minimum_size = Vector2(6, 0)
			reihe.add_child(trennlinie)

		var rahmen := SubViewportContainer.new()
		rahmen.stretch = true
		rahmen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rahmen.size_flags_vertical = Control.SIZE_EXPAND_FILL
		reihe.add_child(rahmen)

		var fenster := SubViewport.new()
		rahmen.add_child(fenster)

		if i == 0:
			welt = WeltSkript.new()
			welt.karte = zustand.karte
			fenster.add_child(welt)
			erste_welt = fenster.world_2d
			himmel = CanvasModulate.new()
			welt.add_child(himmel)
			for k in zustand.begegnungen.size():
				var b = BegegnungSkript.new()
				b.zustand = zustand
				b.nummer = k
				welt.add_child(b)
				begegnung_knoten.append(b)
		else:
			fenster.world_2d = erste_welt

		var kamera := Camera2D.new()
		kamera.zoom = Vector2(kamera_zoom, kamera_zoom)
		kamera.position_smoothing_enabled = true
		kamera.position_smoothing_speed = 6.0
		kamera.limit_left = 0
		kamera.limit_top = 0
		kamera.limit_right = int(zustand.karte.groesse.x)
		kamera.limit_bottom = int(zustand.karte.groesse.y)
		fenster.add_child(kamera)
		kameras.append(kamera)


func _setze_figuren() -> void:
	for i in Spiel.spieler.size():
		var info: Dictionary = Spiel.spieler[i]
		var f = FigurSkript.new()
		f.zustand = zustand
		f.nummer = i
		f.farbe = info["farbe"]
		f.groesse = info["groesse"]
		f.bart = info["bart"]
		welt.add_child(f)
		figuren.append(f)
		kameras[i].position = f.position
		kameras[i].reset_smoothing()


# ---------- Aufbau: Anzeigen ----------

func _baue_anzeige() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)
	var halbe_breite := 637.0

	for i in Spiel.spieler.size():
		var links := 0.0 if i == 0 else 643.0

		var name_label := _neues_label(26, Spiel.spieler[i]["farbe"])
		name_label.text = Spiel.spieler[i]["name"]
		name_label.size = Vector2(halbe_breite - 32, 40)
		name_label.position = Vector2(links + 16, 8)
		if i == 1:  # zweiter Spieler: Name ganz rechts, damit die Sonnenuhr frei bleibt
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ebene.add_child(name_label)

		var abzeichen = ZaehlerSkript.new()
		abzeichen.farbe = Spiel.spieler[i]["farbe"]
		ebene.add_child(abzeichen)
		abzeichen.position = Vector2(links + 16, 44)
		if i == 1:
			abzeichen.position.x = links + halbe_breite - 16 - abzeichen.size.x
		zaehler.append(abzeichen)

		var hinweis := _neues_label(24, Color(1, 0.92, 0.6))
		hinweis.size = Vector2(halbe_breite, 40)
		hinweis.position = Vector2(links, 668)
		hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ebene.add_child(hinweis)
		hinweis_labels.append(hinweis)

		var dialog := Label.new()
		var papyrus := StyleBoxFlat.new()
		papyrus.bg_color = Color(0.96, 0.9, 0.72)
		papyrus.border_color = Color(0.45, 0.3, 0.12)
		papyrus.set_border_width_all(4)
		papyrus.set_corner_radius_all(10)
		papyrus.set_content_margin_all(16)
		dialog.add_theme_stylebox_override("normal", papyrus)
		dialog.add_theme_color_override("font_color", Color(0.25, 0.15, 0.05))
		dialog.add_theme_font_size_override("font_size", 20)
		dialog.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialog.size = Vector2(halbe_breite - 36, 230)
		dialog.position = Vector2(links + 18, 476)
		dialog.visible = false
		ebene.add_child(dialog)
		dialog_labels.append(dialog)

	# Sonnenuhr oben in der Mitte: die Sonne wandert von links nach rechts
	sonne = Control.new()
	sonne.size = Vector2(160, 64)
	sonne.position = Vector2((1280 - 160) / 2.0, 6)
	sonne.draw.connect(_male_sonne)
	ebene.add_child(sonne)

	zeit_label = _neues_label(20, Color.WHITE)
	zeit_label.size = Vector2(160, 30)
	zeit_label.position = sonne.position + Vector2(0, 66)
	zeit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dauer := int(zustand.tag_dauer)
	zeit_label.text = "Noch %d:%02d" % [dauer / 60, dauer % 60]
	ebene.add_child(zeit_label)

	schwarz = ColorRect.new()
	schwarz.color = Color(0, 0, 0, 0)
	schwarz.set_anchors_preset(Control.PRESET_FULL_RECT)
	schwarz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(schwarz)

	gross_text = _neues_label(44, Color.WHITE)
	gross_text.size = Vector2(1280, 720)
	gross_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gross_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ebene.add_child(gross_text)


func _male_sonne() -> void:
	var t := clampf(zustand.zeit / zustand.tag_dauer, 0.0, 1.0)
	var mitte := Vector2(80, 60)
	sonne.draw_rect(Rect2(Vector2.ZERO, sonne.size), Color(0, 0, 0, 0.35))
	sonne.draw_arc(mitte, 50, PI, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
	var ort := mitte + Vector2.from_angle(PI + PI * t) * 50
	sonne.draw_circle(ort, 10, Color(1, 0.8, 0.2).lerp(Color(1, 0.4, 0.1), t))


func _neues_label(schriftgroesse: int, farbe: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", schriftgroesse)
	label.add_theme_color_override("font_color", farbe)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", schriftgroesse / 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
