extends Node
# Das Hauptspiel: teilt den Bildschirm, setzt die Autos hin, zählt Runden.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var runden_zum_sieg := 3
var kamera_zoom := 1.0         # größer = näher dran, kleiner = man sieht mehr
var kamera_vorausschau := 0.35  # wie weit die Kamera nach vorne schaut

# Die Spieler: Name, Farbe und Tasten. Spieler 1 links, Spieler 2 rechts.
var spieler := [
	{
		"name": "Alma",
		"farbe": Color(1.0, 0.35, 0.75),
		"tasten": {"gas": KEY_W, "bremse": KEY_S, "links": KEY_A, "rechts": KEY_D},
	},
	{
		"name": "Papa",
		"farbe": Color(0.25, 0.55, 1.0),
		"tasten": {"gas": KEY_UP, "bremse": KEY_DOWN, "links": KEY_LEFT, "rechts": KEY_RIGHT},
	},
]
# ================================================================

const AutoSkript := preload("res://auto.gd")
const StreckenSkript := preload("res://strecke.gd")
const MinikartenSkript := preload("res://minikarte.gd")

var strecke
var autos := []
var kameras := []
var anzeigen := []
var gross_text: Label
var rennen_vorbei := false


func _ready() -> void:
	_baue_geteilten_bildschirm()
	_setze_autos_auf_start()
	_baue_anzeige()
	_countdown()


func _process(_delta: float) -> void:
	# Jede Kamera folgt ihrem Auto und schaut ein Stück nach vorne
	for i in autos.size():
		var auto = autos[i]
		var vorne: Vector2 = Vector2.RIGHT.rotated(auto.rotation) * auto.tempo * kamera_vorausschau
		kameras[i].position = auto.position + vorne


func _physics_process(_delta: float) -> void:
	if rennen_vorbei:
		return
	for auto in autos:
		auto.auf_gras = not strecke.ist_auf_strasse(auto.position)
		_pruefe_streckenpunkt(auto)
	_autos_schubsen()
	_aktualisiere_anzeige()


func _unhandled_input(event: InputEvent) -> void:
	# Nach dem Rennen: Enter drücken = nochmal spielen
	if rennen_vorbei and event is InputEventKey and event.pressed:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_tree().reload_current_scene()


# ---------- Geteilter Bildschirm ----------
# Links und rechts gibt es je ein "Fenster" (SubViewport) mit eigener Kamera.
# Beide Fenster schauen auf dieselbe Welt.

func _baue_geteilten_bildschirm() -> void:
	var reihe := HBoxContainer.new()
	reihe.set_anchors_preset(Control.PRESET_FULL_RECT)
	reihe.add_theme_constant_override("separation", 0)
	add_child(reihe)

	var erste_welt: World2D = null
	for i in spieler.size():
		if i > 0:
			var trennlinie := ColorRect.new()
			trennlinie.color = Color.BLACK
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
			# Die Welt (Strecke + Autos) wohnt im ersten Fenster ...
			strecke = StreckenSkript.new()
			fenster.add_child(strecke)
			erste_welt = fenster.world_2d
		else:
			# ... und alle anderen Fenster schauen einfach mit hinein.
			fenster.world_2d = erste_welt

		var kamera := Camera2D.new()
		kamera.zoom = Vector2(kamera_zoom, kamera_zoom)
		kamera.position_smoothing_enabled = true
		kamera.position_smoothing_speed = 6.0
		kamera.limit_left = 0
		kamera.limit_top = 0
		kamera.limit_right = int(strecke.groesse.x)
		kamera.limit_bottom = int(strecke.groesse.y)
		fenster.add_child(kamera)
		kameras.append(kamera)


# ---------- Rennen ----------

func _setze_autos_auf_start() -> void:
	var start: Vector2 = strecke.wegpunkte[0]
	var richtung: Vector2 = (strecke.wegpunkte[1] - start).normalized()
	var quer := richtung.orthogonal()
	for i in spieler.size():
		var info = spieler[i]
		var auto = AutoSkript.new()
		auto.spieler_name = info["name"]
		auto.farbe = info["farbe"]
		auto.tasten = info["tasten"]
		auto.welt_groesse = strecke.groesse
		# Ein Stück hinter die Startlinie, nebeneinander
		auto.position = start - richtung * 100.0 + quer * (i * 60.0 - 30.0)
		auto.rotation = richtung.angle()
		strecke.add_child(auto)
		autos.append(auto)
		kameras[i].position = auto.position
		kameras[i].reset_smoothing()


func _countdown() -> void:
	for zahl in ["3", "2", "1"]:
		gross_text.text = zahl
		await get_tree().create_timer(1.0).timeout
	gross_text.text = "LOS!"
	for auto in autos:
		auto.darf_fahren = true
	await get_tree().create_timer(0.8).timeout
	if not rennen_vorbei:
		gross_text.text = ""


# Jedes Auto muss alle Streckenpunkte der Reihe nach anfahren.
# Wer abkürzt, muss zurück und den verpassten Punkt holen!
func _pruefe_streckenpunkt(auto) -> void:
	var ziel: Vector2 = strecke.wegpunkte[auto.ziel_punkt]
	if auto.position.distance_to(ziel) < strecke.strassen_breite * 0.8:
		if auto.ziel_punkt == 0:
			auto.runde += 1
			if auto.runde >= runden_zum_sieg:
				_gewonnen(auto)
				return
		auto.ziel_punkt = (auto.ziel_punkt + 1) % strecke.wegpunkte.size()


# Wie weit ist ein Auto im Rennen? Größere Zahl = weiter vorne.
func _fortschritt(auto) -> float:
	var anzahl: int = strecke.wegpunkte.size()
	var letzter_punkt: int = (auto.ziel_punkt - 1 + anzahl) % anzahl
	var ziel: Vector2 = strecke.wegpunkte[auto.ziel_punkt]
	return auto.runde * anzahl + letzter_punkt - auto.position.distance_to(ziel) / 100000.0


func _gewonnen(auto) -> void:
	rennen_vorbei = true
	for a in autos:
		a.darf_fahren = false
	_aktualisiere_anzeige()
	gross_text.text = auto.spieler_name + " gewinnt!\n\nEnter = nochmal"
	gross_text.add_theme_color_override("font_color", auto.farbe)


# Wenn zwei Autos sich berühren, werden sie auseinandergeschubst.
func _autos_schubsen() -> void:
	var mindest_abstand := 34.0
	for i in autos.size():
		for j in range(i + 1, autos.size()):
			var a = autos[i]
			var b = autos[j]
			var abstand: float = a.position.distance_to(b.position)
			if abstand < mindest_abstand and abstand > 0.01:
				var weg: Vector2 = (a.position - b.position).normalized()
				var ueberlappung := mindest_abstand - abstand
				a.position += weg * ueberlappung / 2.0
				b.position -= weg * ueberlappung / 2.0
				a.tempo *= 0.9
				b.tempo *= 0.9


# ---------- Anzeige ----------

func _baue_anzeige() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)

	# Runden und Platz für jeden Spieler, oben in seiner Bildschirmhälfte
	for i in spieler.size():
		var label := _neues_label(30)
		label.add_theme_color_override("font_color", spieler[i]["farbe"])
		label.size = Vector2(440, 90)
		label.position = Vector2(20, 10)
		if i == 1:  # zweiter Spieler: rechts oben
			label.position = Vector2(1280 - 20 - 440, 10)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ebene.add_child(label)
		anzeigen.append(label)

	# Minikarte oben in der Mitte
	var karte := MinikartenSkript.new()
	karte.strecke = strecke
	karte.autos = autos
	karte.size = Vector2(240, 135)
	karte.position = Vector2((1280 - 240) / 2.0, 10)
	ebene.add_child(karte)

	# Großer Text in der Mitte (Countdown, Sieger)
	gross_text = _neues_label(90)
	gross_text.size = Vector2(1280, 720)
	gross_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gross_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ebene.add_child(gross_text)


func _neues_label(schriftgroesse: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", schriftgroesse)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", schriftgroesse / 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _aktualisiere_anzeige() -> void:
	for i in autos.size():
		var auto = autos[i]
		var platz := 1
		for anderes in autos:
			if anderes != auto and _fortschritt(anderes) > _fortschritt(auto):
				platz += 1
		var aktuelle_runde := mini(auto.runde + 1, runden_zum_sieg)
		anzeigen[i].text = "%s\nRunde %d / %d   Platz %d" % [auto.spieler_name, aktuelle_runde, runden_zum_sieg, platz]
