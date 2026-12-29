extends Node
# Dieses Skript ist in JEDER Szene da (ein "Autoload" namens Spiel).
# Es kennt die Spieler, richtet Tastatur und Controller ein
# und merkt sich heimlich alle Taten. Thot, der Schreiber der Götter, schreibt alles auf!

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var spieler := [
	{
		"name": "Nefertari",
		"farbe": Color(0.95, 0.3, 0.6),
		"groesse": 0.85,
		"bart": false,
		"controller": 0,   # welcher Xbox-Controller (0 = der erste, 1 = der zweite)
		"tasten": {"hoch": KEY_W, "runter": KEY_S, "links": KEY_A, "rechts": KEY_D, "aktion": KEY_E, "schubsen": KEY_Q},
	},
	{
		"name": "Imhotep",
		"farbe": Color(0.2, 0.55, 0.95),
		"groesse": 1.0,
		"bart": true,
		"controller": 1,
		# Spieler 2 schubst mit der RECHTEN Shift-Taste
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

# Wie viele spielen mit? 1 = alleine, 2 = zu zweit (an einem Rechner oder online)
var anzahl := 2


# Die Spieler, die gerade mitspielen (alleine nur der erste)
func mitspieler() -> Array:
	return spieler.slice(0, anzahl)


# Computer-Gegner beim Alleine-Spielen: "" = keiner, "sethi" = Sethi spielt im Dorf gegen dich
var gegner := ""
const SETHI := {"name": "Sethi", "farbe": Color(0.62, 0.12, 0.12), "groesse": 0.95, "bart": false}


func mit_sethi() -> bool:
	return gegner == "sethi" and anzahl == 1 and not Netz.ist_online()


# Alle Namen im Spiel: die Mitspieler und (falls an) Sethi
func spiel_namen() -> Array:
	var namen := []
	for s in mitspieler():
		namen.append(s["name"])
	if mit_sethi():
		namen.append(SETHI["name"])
	return namen


# Name, Farbe, Größe und Bart für einen Platz (Sethi sitzt hinter den Mitspielern)
func info(platz: int) -> Dictionary:
	if mit_sethi() and platz == anzahl:
		return SETHI
	return spieler[platz]


# Thots Buch (wird beim Gang ins Totengericht vom Spielzustand hier abgelegt)
var buch := {}
# Was in Mumie und Duat passiert ist (für die Punkte), pro Name, z.B. {"Nefertari": {"fehler": 2, "erwischt": 1}}
var extras := {}


# Zählt die Punkte-Infos eines Levels zu den bisherigen dazu
func extras_dazu(neu: Dictionary) -> void:
	for name in neu:
		if not extras.has(name):
			extras[name] = {}
		for art in neu[name]:
			extras[name][art] = extras[name].get(art, 0) + neu[name][art]
var intro_gesehen := false   # Start-Animation nur beim ersten Mal ganz zeigen

# Hat ein Spieler zuletzt den Controller benutzt? (dann zeigen wir Controller-Knöpfe an)
var nutzt_controller := []

var musik_an := true
var toene_an := true   # Soundeffekte
var musik_spieler: AudioStreamPlayer
var effekt_spieler := []


func _ready() -> void:
	_baue_steuerung()
	namen_laden()
	gegner = einstellung("gegner", "")
	musik_an = einstellung("musik_an", true)
	toene_an = einstellung("toene_an", true)
	stimmen_an = einstellung("stimmen_an", true)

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
	# Spielmenü (Esc oder Menü-Knopf) und Chat (T oder Y)
	InputMap.add_action("menu")
	_taste_dazu("menu", KEY_ESCAPE)
	_knopf_fuer_alle("menu", JOY_BUTTON_START)
	InputMap.add_action("chat")
	_taste_dazu("chat", KEY_T)
	_knopf_fuer_alle("chat", JOY_BUTTON_Y)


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
		setze_musik(not musik_an)


func setze_musik(an: bool) -> void:
	musik_an = an
	setze_einstellung("musik_an", an)
	if musik_an:
		musik_spieler.volume_db = musik_lautstaerke
		musik_spieler.play()
	else:
		musik_spieler.stop()


func setze_toene(an: bool) -> void:
	toene_an = an
	setze_einstellung("toene_an", an)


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
	if not toene_an:
		return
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


# ---------- Stimmen ----------
# Texte werden vorgelesen (mit der Sprachausgabe vom Computer, Handy oder Browser).
# Jede Figur hat ihre eigene Stimmlage: tonhoehe 1.0 = normal, 0.6 = tief, 1.5 = hoch.
var stimmen_an := true
var stimmen := {
	"erzaehler": {"tonhoehe": 1.0, "tempo": 1.0},
	"priester": {"tonhoehe": 1.0, "tempo": 0.9},
	"waechter": {"tonhoehe": 1.0, "tempo": 0.8},
	"thot": {"tonhoehe": 1.0, "tempo": 1.0},
	"anubis": {"tonhoehe": 1.0, "tempo": 0.9},
	"kind": {"tonhoehe": 1.0, "tempo": 1.1},
	"ra": {"tonhoehe": 1.0, "tempo": 0.85},
	"spieler0": {"tonhoehe": 1.0, "tempo": 1.05},   # Spieler 1
	"spieler1": {"tonhoehe": 1.0, "tempo": 1.0},   # Spieler 2
}
var _stimme_id := ""


# Liest einen Text vor, z.B. Spiel.sprich("Willkommen!", "priester")
func sprich(text: String, wer := "erzaehler") -> void:
	if not stimmen_an or not toene_an or Netz.modus == "server":
		return
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	if _stimme_id.is_empty():
		_stimme_id = _beste_stimme()
		if _stimme_id.is_empty():
			return   # keine deutsche Stimme da: dann eben still
	var art: Dictionary = stimmen.get(wer, stimmen["erzaehler"])
	var sauber := text.replace("[", "").replace("]", "").replace("„", "").replace("“", "").replace("\n", " ")
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(sauber, _stimme_id, 80, art["tonhoehe"], art["tempo"])


# Sucht die schönste deutsche Stimme, die es auf diesem Gerät gibt.
# (Nicht einfach die erste: auf dem Mac sind das oft die künstlichen "Eloquence"-Stimmen
# wie Sandy, Rocko oder Grandma, die albern klingen.)
var gute_stimmen := ["Anna", "Helena", "Martin", "Petra", "Markus", "Yannick", "Viktor", "Katja", "Hedda", "Stefan", "Conrad", "Amala", "Google Deutsch"]
var alberne_stimmen := ["Sandy", "Shelley", "Grandma", "Grandpa", "Eddy", "Reed", "Rocko", "Flo", "Albert", "Bad News",
	"Bahh", "Bells", "Boing", "Bubbles", "Cellos", "Good News", "Jester", "Organ", "Superstar", "Trinoids", "Whisper", "Wobble", "Zarvox"]


func _beste_stimme() -> String:
	var liste := stimmen_liste()
	var gewaehlt: String = einstellung("stimme", "")
	for stimme in liste:   # im Menü ausgesuchte Stimme, wenn es sie auf diesem Gerät gibt
		if stimme["id"] == gewaehlt:
			return gewaehlt
	return liste[0]["id"] if not liste.is_empty() else ""


func _stimmen_punkte(stimme: Dictionary) -> int:
	var name := str(stimme["name"])
	var id := str(stimme["id"]).to_lower()
	var punkte := 0
	if "eloquence" in id or name in alberne_stimmen:
		punkte -= 100
	for gut in gute_stimmen:
		if name.begins_with(gut):
			punkte += 20
	if "premium" in id:
		punkte += 30
	elif "enhanced" in id:
		punkte += 20
	elif "siri" in id:
		punkte += 10
	return punkte


# Alle deutschen Stimmen auf diesem Gerät, die schönsten zuerst: [{"id", "name"}, ...]
func stimmen_liste() -> Array:
	var liste := []
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return liste
	for stimme in DisplayServer.tts_get_voices():
		if str(stimme["language"]).to_lower().begins_with("de"):
			liste.append({"id": str(stimme["id"]), "name": str(stimme["name"]), "punkte": _stimmen_punkte(stimme)})
	liste.sort_custom(func(a, b): return a["punkte"] > b["punkte"] or (a["punkte"] == b["punkte"] and a["name"] < b["name"]))
	return liste


# Name der Stimme, die gerade spricht (für das Menü)
func stimmen_name() -> String:
	if _stimme_id.is_empty():
		_stimme_id = _beste_stimme()
	for stimme in stimmen_liste():
		if stimme["id"] == _stimme_id:
			return stimme["name"]
	return "keine"


# Im Menü: zur nächsten Stimme wechseln und sie merken
func naechste_stimme() -> void:
	var liste := stimmen_liste()
	if liste.is_empty():
		return
	if _stimme_id.is_empty():
		_stimme_id = _beste_stimme()
	var stelle := 0
	for i in liste.size():
		if liste[i]["id"] == _stimme_id:
			stelle = i
	_stimme_id = liste[(stelle + 1) % liste.size()]["id"]
	setze_einstellung("stimme", _stimme_id)


func setze_stimmen(an: bool) -> void:
	stimmen_an = an
	setze_einstellung("stimmen_an", an)
	if not an:
		still()


# Liest die Stimme gerade noch vor?
func spricht() -> bool:
	return stimmen_an and toene_an and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) \
		and DisplayServer.tts_is_speaking()


func still() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()


# ---------- Namen merken ----------
# Die Namen aus dem Startbildschirm werden gespeichert (auch im Browser)
# und sind beim nächsten Spielen schon eingetragen.

const NAMEN_DATEI := "user://spieler.cfg"


func namen_laden() -> void:
	# Der Name aus den anderen Spielen der Spielekiste (gemeinsamer Speicher der Seite) ist Spieler 1
	if OS.has_feature("web"):
		var ueberall := str(JavaScriptBridge.eval("(function(){try{return localStorage.getItem('spielekiste_name')||''}catch(e){return ''}})()")).strip_edges().left(14)
		if not ueberall.is_empty():
			spieler[0]["name"] = ueberall
	var datei := ConfigFile.new()
	if datei.load(NAMEN_DATEI) != OK:
		return
	for i in spieler.size():
		spieler[i]["name"] = datei.get_value("namen", str(i), spieler[i]["name"])


func namen_speichern() -> void:
	var datei := ConfigFile.new()
	datei.load(NAMEN_DATEI)  # andere Einstellungen behalten
	for i in spieler.size():
		datei.set_value("namen", str(i), spieler[i]["name"])
	datei.save(NAMEN_DATEI)


# Weitere Einstellungen (z.B. fürs Online-Spielen) im selben Speicher
func einstellung(schluessel: String, standard):
	var datei := ConfigFile.new()
	if datei.load(NAMEN_DATEI) != OK:
		return standard
	return datei.get_value("einstellungen", schluessel, standard)


func setze_einstellung(schluessel: String, wert) -> void:
	var datei := ConfigFile.new()
	datei.load(NAMEN_DATEI)
	datei.set_value("einstellungen", schluessel, wert)
	datei.save(NAMEN_DATEI)


# "Almas Herz", aber "Ramses' Herz"
func genitiv(name: String) -> String:
	var letzter := name.right(1).to_lower()
	if letzter in ["s", "ß", "x", "z"]:
		return name + "'"
	return name + "s"


# ---------- Thots Buch ----------
# Das Buch selbst führt der Spielzustand (dorf_zustand.gd). Wenn es ins Totengericht geht,
# wird es hier abgelegt, damit die Gerichts-Szene es lesen kann.


# ---------- Bestenliste ("Halle der Ewigen") ----------
# Wird auf diesem Gerät gespeichert (auch im Browser). Die besten 10 bleiben.

func bestenliste() -> Array:
	return einstellung("bestenliste", [])


func punkte_eintragen(name: String, punktzahl: int, art: String, sekunden := -1.0) -> void:
	var liste: Array = bestenliste()
	var datum := Time.get_date_dict_from_system()
	liste.append({"name": name, "punkte": punktzahl, "art": art, "zeit": sekunden,
		"datum": "%02d.%02d.%d" % [datum["day"], datum["month"], datum["year"]]})
	liste.sort_custom(func(a, b): return a["punkte"] > b["punkte"])
	setze_einstellung("bestenliste", liste.slice(0, 10))


# 452.3 Sekunden -> "7:32"
func zeit_text(sekunden) -> String:
	if sekunden == null or float(sekunden) < 0.0:
		return ""
	var ganz := int(sekunden)
	return "%d:%02d" % [ganz / 60, ganz % 60]


# Zwischenstand für das Punkte-Abzeichen eines Spielers.
# zustand: der Spielzustand des Levels (Dorf, Mumie oder Duat). Online kommt der Stand vom Server.
var _rechner = null


func zwischenstand(zustand, platz: int) -> Dictionary:
	if Netz.ist_online():
		return Netz.punktestand.get(platz, Netz.punktestand.get(str(platz), {}))
	if _rechner == null:
		_rechner = load("res://gericht_ablauf.gd").new()
	var name: String = spieler[platz]["name"]
	var taten: Array = zustand.buch.get(name, []) if "buch" in zustand else buch.get(name, [])
	var info: Dictionary = extras.get(name, {}).duplicate()
	var level_punkte = zustand.get("punkte") if "punkte" in zustand else null
	if level_punkte is Dictionary and level_punkte.has(name):
		for art in level_punkte[name]:
			info[art] = info.get(art, 0) + level_punkte[name][art]
	var sekunden := float(info.get("zeit", 0.0))   # bisherige Level + eigene Uhr in diesem Level
	return _rechner.zwischenstand(taten, info, sekunden)
