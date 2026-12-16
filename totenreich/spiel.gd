extends Node
# Dieses Skript ist in JEDER Szene da (ein "Autoload" namens Spiel).
# Es kennt die Spieler und merkt sich heimlich alle Taten.
# Thot, der Schreiber der Götter, schreibt alles auf!

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var spieler := [
	{
		"name": "Alma",
		"farbe": Color(0.95, 0.3, 0.6),
		"groesse": 0.85,
		"bart": false,
		"tasten": {"hoch": KEY_W, "runter": KEY_S, "links": KEY_A, "rechts": KEY_D, "aktion": KEY_E, "schubsen": KEY_Q},
	},
	{
		"name": "Papa",
		"farbe": Color(0.2, 0.55, 0.95),
		"groesse": 1.0,
		"bart": true,
		# Papa schubst mit der RECHTEN Shift-Taste
		"tasten": {"hoch": KEY_UP, "runter": KEY_DOWN, "links": KEY_LEFT, "rechts": KEY_RIGHT, "aktion": KEY_ENTER, "schubsen": KEY_SHIFT},
	},
]
var musik_lautstaerke := -10.0   # in Dezibel: 0 = laut, -20 = leise
var effekt_lautstaerke := -2.0
# ================================================================

# Thots Buch: für jeden Spieler eine Liste mit Taten
var buch := {}

# ---------- Sound und Musik ----------
# Alle Sounds liegen im Ordner sounds/. Man kann sie durch eigene .wav-Dateien
# mit dem gleichen Namen ersetzen!

var musik_an := true
var musik_spieler: AudioStreamPlayer
var effekt_spieler := []


func _ready() -> void:
	musik_spieler = AudioStreamPlayer.new()
	add_child(musik_spieler)
	musik_spieler.finished.connect(musik_spieler.play)  # Musik läuft in Schleife
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = effekt_lautstaerke
		add_child(p)
		effekt_spieler.append(p)


func _unhandled_input(event: InputEvent) -> void:
	# Taste M: Musik an/aus (in jeder Szene)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		musik_an = not musik_an
		if musik_an:
			musik_spieler.play()
		else:
			musik_spieler.stop()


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


# Schöner Name für eine Taste, z.B. für "[E] Sprechen"
# (Keine Pfeil-Zeichen wie ←, die kann die Schrift im Browser nicht anzeigen.)
func taste_name(taste: int) -> String:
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


func ist_taste(gedrueckt: int, erwartet: int, ort := KEY_LOCATION_UNSPECIFIED) -> bool:
	if gedrueckt == KEY_SHIFT and erwartet == KEY_SHIFT:
		# Shift gibt es links und rechts. Links gehört zu Almas Seite der Tastatur.
		return ort != KEY_LOCATION_LEFT
	if gedrueckt == erwartet:
		return true
	# Die Enter-Taste am Ziffernblock zählt auch
	return erwartet == KEY_ENTER and gedrueckt == KEY_KP_ENTER
