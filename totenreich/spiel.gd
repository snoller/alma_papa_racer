extends Node
# Dieses Skript ist in JEDER Szene da (ein "Autoload" namens Spiel).
# Es kennt die Spieler, richtet Tastatur und Controller ein
# und merkt sich heimlich alle Taten. Thot, der Schreiber der Götter, schreibt alles auf!

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var spieler := [
	{
		"name": "Alma",
		"farbe": Color(0.95, 0.3, 0.6),
		"groesse": 0.85,
		"bart": false,
		"controller": 0,   # welcher Xbox-Controller (0 = der erste, 1 = der zweite)
		"tasten": {"hoch": KEY_W, "runter": KEY_S, "links": KEY_A, "rechts": KEY_D, "aktion": KEY_E, "schubsen": KEY_Q},
	},
	{
		"name": "Papa",
		"farbe": Color(0.2, 0.55, 0.95),
		"groesse": 1.0,
		"bart": true,
		"controller": 1,
		# Papa schubst mit der RECHTEN Shift-Taste
		"tasten": {"hoch": KEY_UP, "runter": KEY_DOWN, "links": KEY_LEFT, "rechts": KEY_RIGHT, "aktion": KEY_ENTER, "schubsen": KEY_SHIFT},
	},
]

# Knöpfe auf dem Xbox-Controller
var controller_knoepfe := {
	"aktion": JOY_BUTTON_A,
	"schubsen": JOY_BUTTON_X,
	"hoch": JOY_BUTTON_DPAD_UP,
	"runter": JOY_BUTTON_DPAD_DOWN,
	"links": JOY_BUTTON_DPAD_LEFT,
	"rechts": JOY_BUTTON_DPAD_RIGHT,
}
var stick_totzone := 0.3   # so weit muss man den Stick drücken, bevor sich etwas tut

var musik_lautstaerke := -10.0   # in Dezibel: 0 = laut, -20 = leise
var effekt_lautstaerke := -2.0
# ================================================================

# Thots Buch: für jeden Spieler eine Liste mit Taten
var buch := {}

# Hat ein Spieler zuletzt den Controller benutzt? (dann zeigen wir Controller-Knöpfe an)
var nutzt_controller := []

var musik_an := true
var musik_spieler: AudioStreamPlayer
var effekt_spieler := []


func _ready() -> void:
	_baue_steuerung()
	namen_laden()

	musik_spieler = AudioStreamPlayer.new()
	add_child(musik_spieler)
	musik_spieler.finished.connect(musik_spieler.play)  # Musik läuft in Schleife
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = effekt_lautstaerke
		add_child(p)
		effekt_spieler.append(p)


# ---------- Steuerung: Tastatur und Controller ----------
# Für jeden Spieler gibt es Aktionen wie "spieler0_hoch" oder "spieler1_schubsen".
# Jede Aktion kann von der Tastatur UND vom Controller ausgelöst werden.

func aktion(nummer: int, was: String) -> String:
	return "spieler%d_%s" % [nummer, was]


func _baue_steuerung() -> void:
	for i in spieler.size():
		var s: Dictionary = spieler[i]
		var geraet: int = s["controller"]
		nutzt_controller.append(false)
		for was in ["hoch", "runter", "links", "rechts", "aktion", "schubsen"]:
			var name := aktion(i, was)
			InputMap.add_action(name, stick_totzone)
			_taste_dazu(name, s["tasten"][was])
			var knopf := InputEventJoypadButton.new()
			knopf.device = geraet
			knopf.button_index = controller_knoepfe[was]
			InputMap.action_add_event(name, knopf)
		if s["tasten"]["aktion"] == KEY_ENTER:  # Enter am Ziffernblock zählt auch
			_taste_dazu(aktion(i, "aktion"), KEY_KP_ENTER)
		# Linker Stick zum Laufen
		_stick_dazu(aktion(i, "links"), geraet, JOY_AXIS_LEFT_X, -1.0)
		_stick_dazu(aktion(i, "rechts"), geraet, JOY_AXIS_LEFT_X, 1.0)
		_stick_dazu(aktion(i, "hoch"), geraet, JOY_AXIS_LEFT_Y, -1.0)
		_stick_dazu(aktion(i, "runter"), geraet, JOY_AXIS_LEFT_Y, 1.0)

	# Für alle gemeinsam: Start (Leertaste, Start-Knopf oder A) und Musik an/aus (M oder View-Knopf)
	InputMap.add_action("start")
	_taste_dazu("start", KEY_SPACE)
	_knopf_fuer_alle("start", JOY_BUTTON_START)
	_knopf_fuer_alle("start", JOY_BUTTON_A)
	InputMap.add_action("musik")
	_taste_dazu("musik", KEY_M)
	_knopf_fuer_alle("musik", JOY_BUTTON_BACK)


func _taste_dazu(name: String, taste: int) -> void:
	var e := InputEventKey.new()
	e.device = -1
	e.keycode = taste
	if taste == KEY_SHIFT:
		e.location = KEY_LOCATION_RIGHT  # nur die rechte Shift-Taste
	InputMap.action_add_event(name, e)


func _stick_dazu(name: String, geraet: int, achse: int, richtung: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = geraet
	e.axis = achse
	e.axis_value = richtung
	InputMap.action_add_event(name, e)


func _knopf_fuer_alle(name: String, knopf: int) -> void:
	var e := InputEventJoypadButton.new()
	e.device = -1  # jeder Controller
	e.button_index = knopf
	InputMap.action_add_event(name, e)


func _input(event: InputEvent) -> void:
	# Merken, ob jemand gerade Controller oder Tastatur benutzt
	var ist_controller := event is InputEventJoypadButton \
		or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	for i in spieler.size():
		if ist_controller and event.device == spieler[i]["controller"]:
			nutzt_controller[i] = true
		elif event is InputEventKey and event.pressed and event.keycode in spieler[i]["tasten"].values():
			nutzt_controller[i] = false


func _unhandled_input(event: InputEvent) -> void:
	# Musik an/aus (in jeder Szene)
	if event.is_action_pressed("musik"):
		musik_an = not musik_an
		if musik_an:
			musik_spieler.play()
		else:
			musik_spieler.stop()


# Name der Taste oder des Knopfs für Hinweise wie "[E] Sprechen" oder "[A] Sprechen".
# (Keine Pfeil-Zeichen wie ←, die kann die Schrift im Browser nicht anzeigen.)
func knopf_name(nummer: int, was: String) -> String:
	if nutzt_controller[nummer]:
		match was:
			"aktion":
				return "A"
			"schubsen":
				return "X"
			"links":
				return "Kreuz links"
			"rechts":
				return "Kreuz rechts"
			"runter":
				return "Kreuz runter"
			"hoch":
				return "Kreuz hoch"
	var taste: int = spieler[nummer]["tasten"][was]
	match taste:
		KEY_LEFT:
			return "Pfeil links"
		KEY_RIGHT:
			return "Pfeil rechts"
		KEY_UP:
			return "Pfeil hoch"
		KEY_DOWN:
			return "Pfeil runter"
		KEY_ENTER:
			return "Enter"
		KEY_SHIFT:
			return "Shift rechts"
	return OS.get_keycode_string(taste)


# ---------- Sound und Musik ----------
# Alle Sounds liegen im Ordner sounds/. Man kann sie durch eigene .wav-Dateien
# mit dem gleichen Namen ersetzen!

# Spielt einen kurzen Sound, z.B. Spiel.ton("gut")
func ton(name: String) -> void:
	var stream = load("res://sounds/%s.wav" % name)
	if stream == null:
		return
	for p in effekt_spieler:
		if not p.playing:
			p.stream = stream
			p.play()
			return
	effekt_spieler[0].stream = stream
	effekt_spieler[0].play()


# Startet eine Hintergrundmusik, z.B. Spiel.musik("musik_dorf")
func musik(name: String) -> void:
	var stream = load("res://sounds/%s.wav" % name)
	if stream == null:
		return
	musik_spieler.stream = stream
	musik_spieler.volume_db = musik_lautstaerke
	if musik_an:
		musik_spieler.play()


func musik_ausblenden(dauer: float) -> void:
	var blende := create_tween()
	blende.tween_property(musik_spieler, "volume_db", -45.0, dauer)
	blende.tween_callback(musik_spieler.stop)


# ---------- Namen merken ----------
# Die Namen aus dem Startbildschirm werden gespeichert (auch im Browser)
# und sind beim nächsten Spielen schon eingetragen.

const NAMEN_DATEI := "user://spieler.cfg"


func namen_laden() -> void:
	var datei := ConfigFile.new()
	if datei.load(NAMEN_DATEI) != OK:
		return
	for i in spieler.size():
		spieler[i]["name"] = datei.get_value("namen", str(i), spieler[i]["name"])


func namen_speichern() -> void:
	var datei := ConfigFile.new()
	for i in spieler.size():
		datei.set_value("namen", str(i), spieler[i]["name"])
	datei.save(NAMEN_DATEI)


# "Almas Herz", aber "Ramses' Herz"
func genitiv(name: String) -> String:
	var letzter := name.right(1).to_lower()
	if letzter in ["s", "ß", "x", "z"]:
		return name + "'"
	return name + "s"


# ---------- Thots Buch ----------

func neu_anfangen() -> void:
	buch.clear()
	for s in spieler:
		buch[s["name"]] = []


func eintragen(spieler_name: String, notiz: String, bekenntnis: String, gut: bool) -> void:
	buch[spieler_name].append({"notiz": notiz, "bekenntnis": bekenntnis, "gut": gut})


# Schubsen zählt als EINE böse Tat, Thot zählt aber mit, wie oft.
func schubsen_eintragen(wer: String, opfer: String) -> void:
	for tat in buch[wer]:
		if tat.get("art", "") == "schubsen":
			tat["anzahl"] += 1
			tat["notiz"] = "Du hast %s %d Mal geschubst!" % [opfer, tat["anzahl"]]
			return
	buch[wer].append({
		"art": "schubsen", "anzahl": 1, "gut": false,
		"notiz": "Du hast %s geschubst!" % opfer,
		"bekenntnis": "Ich habe niemanden geschubst.",
	})


func taten_von(spieler_name: String) -> Array:
	return buch.get(spieler_name, [])
