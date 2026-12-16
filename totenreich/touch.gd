extends CanvasLayer
# TOUCH-STEUERUNG (Autoload namens "Touch") für iPhone, iPad und andere Touchscreens.
#
# - Linke Bildschirmhälfte: Daumen aufsetzen = virtueller Stick zum Laufen.
# - Rechts: A (Sprechen / Weiter / Start), X (Schubsen), oben Pause und Chat.
# - Bei einer Begegnung erscheinen rechts Knöpfe mit den Antworten zum Antippen.
#
# Die Touch-Steuerung löst dieselben Eingabe-Aktionen aus wie Tastatur und Controller
# (die von Spieler 1, also "spieler0_..."). Die Szenen merken keinen Unterschied.
# Jede Szene sagt mit setze_modus(), was sie braucht: "aus", "spiel" oder "gericht".
# Zum Ausprobieren am Computer: Spiel mit "-- --touch" starten.

const STICK_RADIUS := 85.0
const STICK_RUHE := Vector2(160, 570)   # wo der Stick sitzt, solange niemand ihn benutzt

var an := false          # gibt es einen Touchscreen?
var modus := "aus"
var flaeche: Control
var stick_finger := -1
var stick_mitte := STICK_RUHE
var stick_wert := Vector2.ZERO
var gedrueckt := {}      # Knopf-Name -> Finger
var wahl_texte := []     # Antworten, die gerade angetippt werden können


func _ready() -> void:
	layer = 30
	an = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	flaeche = Control.new()
	flaeche.size = Vector2(1280, 720)
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flaeche.draw.connect(_male)
	add_child(flaeche)


func setze_modus(neu: String) -> void:
	modus = neu
	wahl_texte = []
	_stick_los()
	gedrueckt.clear()


func zeige_wahl(texte: Array) -> void:
	wahl_texte = texte


func verstecke_wahl() -> void:
	wahl_texte = []


# Sichtbar nur mit Touchscreen, in Szenen, die es wollen, und wenn kein Menü/Chat offen ist
# (dann hat dort ein Knopf oder Eingabefeld den Fokus)
func _sichtbar() -> bool:
	var fokus := get_viewport().gui_get_focus_owner()
	return an and modus != "aus" and not (fokus is BaseButton or fokus is LineEdit)


func _knoepfe() -> Dictionary:
	var k := {}
	if modus == "aus":
		return k
	var weiter := "Sprechen" if modus == "spiel" else "Weiter"
	k["a"] = {"mitte": Vector2(1160, 600), "radius": 64.0, "text": "A", "unten": weiter,
		"aktionen": [Spiel.aktion(0, "aktion"), "start"], "farbe": Color(0.3, 0.75, 0.3)}
	if modus == "spiel":
		k["x"] = {"mitte": Vector2(1030, 650), "radius": 46.0, "text": "X", "unten": "Schubsen",
			"aktionen": [Spiel.aktion(0, "schubsen")], "farbe": Color(0.3, 0.5, 0.9)}
	k["menu"] = {"mitte": Vector2(1235, 165), "radius": 32.0, "text": "II", "unten": "Pause",
		"aktionen": ["menu"], "farbe": Color(0.4, 0.4, 0.45)}
	if Netz.ist_online():
		k["chat"] = {"mitte": Vector2(1160, 165), "radius": 32.0, "text": "...", "unten": "Chat",
			"aktionen": ["chat"], "farbe": Color(0.8, 0.5, 0.2)}
	return k


func _wahl_feld(n: int) -> Rect2:
	return Rect2(950, 230 + n * 80, 320, 70)


func _input(event: InputEvent) -> void:
	if not an:
		return
	if event is InputEventScreenTouch and not event.pressed:
		_finger_weg(event.index)
		return
	if not _sichtbar():
		return
	if event is InputEventScreenTouch and event.pressed:
		# Antwort antippen
		var richtungen := ["links", "rechts", "runter"]
		for n in wahl_texte.size():
			if _wahl_feld(n).has_point(event.position):
				_tippe([Spiel.aktion(0, richtungen[n])])
				get_viewport().set_input_as_handled()
				return
		# Knöpfe
		var knoepfe := _knoepfe()
		for name in knoepfe:
			if event.position.distance_to(knoepfe[name]["mitte"]) < knoepfe[name]["radius"] + 12.0:
				gedrueckt[name] = event.index
				_tippe(knoepfe[name]["aktionen"])
				get_viewport().set_input_as_handled()
				return
		# Stick: Daumen irgendwo in der linken Hälfte aufsetzen
		if modus == "spiel" and event.position.x < 600 and stick_finger < 0:
			stick_finger = event.index
			stick_mitte = event.position
			stick_wert = Vector2.ZERO
			get_viewport().set_input_as_handled()
		elif modus == "gericht":
			_tippe(["start"])   # im Gericht: irgendwo tippen = weiter
	elif event is InputEventScreenDrag and event.index == stick_finger:
		var weg: Vector2 = event.position - stick_mitte
		if weg.length() > STICK_RADIUS:  # der Stick wandert mit, wenn der Daumen weiter rutscht
			stick_mitte += weg - weg.normalized() * STICK_RADIUS
		stick_wert = (event.position - stick_mitte) / STICK_RADIUS
		_setze_stick()
		get_viewport().set_input_as_handled()


func _finger_weg(finger: int) -> void:
	if finger == stick_finger:
		_stick_los()
	for name in gedrueckt.keys():
		if gedrueckt[name] == finger:
			gedrueckt.erase(name)


func _stick_los() -> void:
	stick_finger = -1
	stick_mitte = STICK_RUHE
	stick_wert = Vector2.ZERO
	_setze_stick()


# Stick-Stellung als Stärke der Lauf-Aktionen weitergeben
func _setze_stick() -> void:
	var staerken := {"links": maxf(-stick_wert.x, 0.0), "rechts": maxf(stick_wert.x, 0.0),
		"hoch": maxf(-stick_wert.y, 0.0), "runter": maxf(stick_wert.y, 0.0)}
	for richtung in staerken:
		var name := Spiel.aktion(0, richtung)
		if staerken[richtung] > 0.05:
			Input.action_press(name, minf(staerken[richtung], 1.0))
		elif Input.is_action_pressed(name):
			Input.action_release(name)


# Wie ein kurzer Knopfdruck: Aktion drücken und wieder loslassen
func _tippe(aktionen: Array) -> void:
	for name in aktionen:
		for gedrueckt_jetzt in [true, false]:
			var e := InputEventAction.new()
			e.action = name
			e.pressed = gedrueckt_jetzt
			Input.parse_input_event(e)


func _process(_delta: float) -> void:
	if stick_finger >= 0 and not _sichtbar():
		_stick_los()
	flaeche.queue_redraw()


# ---------- Malen ----------

func _male() -> void:
	if not _sichtbar():
		return
	var schrift := ThemeDB.fallback_font
	if modus == "spiel":
		flaeche.draw_circle(stick_mitte, STICK_RADIUS, Color(1, 1, 1, 0.12))
		flaeche.draw_arc(stick_mitte, STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
		flaeche.draw_circle(stick_mitte + stick_wert.limit_length(1.0) * STICK_RADIUS, 38, Color(1, 1, 1, 0.45))

	var knoepfe := _knoepfe()
	for name in knoepfe:
		var k: Dictionary = knoepfe[name]
		var farbe: Color = k["farbe"]
		var aktiv := gedrueckt.has(name)
		flaeche.draw_circle(k["mitte"], k["radius"], Color(farbe, 0.85 if aktiv else 0.5))
		flaeche.draw_arc(k["mitte"], k["radius"], 0, TAU, 40, Color(1, 1, 1, 0.8), 3.0)
		var groesse := int(k["radius"] * 0.7)
		flaeche.draw_string_outline(schrift, k["mitte"] + Vector2(-k["radius"], groesse * 0.35), k["text"],
			HORIZONTAL_ALIGNMENT_CENTER, k["radius"] * 2, groesse, 6, Color(0, 0, 0, 0.6))
		flaeche.draw_string(schrift, k["mitte"] + Vector2(-k["radius"], groesse * 0.35), k["text"],
			HORIZONTAL_ALIGNMENT_CENTER, k["radius"] * 2, groesse, Color.WHITE)
		flaeche.draw_string_outline(schrift, k["mitte"] + Vector2(-60, k["radius"] + 20), k["unten"],
			HORIZONTAL_ALIGNMENT_CENTER, 120, 16, 5, Color.BLACK)
		flaeche.draw_string(schrift, k["mitte"] + Vector2(-60, k["radius"] + 20), k["unten"],
			HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color.WHITE)

	for n in wahl_texte.size():
		var feld := _wahl_feld(n)
		var stil := StyleBoxFlat.new()
		stil.bg_color = Color(0.96, 0.9, 0.72, 0.95)
		stil.border_color = Color(0.45, 0.3, 0.12)
		stil.set_border_width_all(3)
		stil.set_corner_radius_all(12)
		flaeche.draw_style_box(stil, feld)
		flaeche.draw_multiline_string(schrift, feld.position + Vector2(12, 28), wahl_texte[n],
			HORIZONTAL_ALIGNMENT_CENTER, feld.size.x - 24, 20, 2, Color(0.25, 0.15, 0.05))
