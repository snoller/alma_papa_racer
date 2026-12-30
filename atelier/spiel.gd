extends Node
# Dieses Skript ist in JEDER Szene da (ein "Autoload" namens Spiel).
# Es merkt sich Name und Einstellungen, spielt Töne und kümmert sich um Hoch- und Querformat.

const SPEICHER := "user://atelier.cfg"
const UI := preload("res://ui.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var namen_ideen := ["Papa", "Mama", "Oma", "Opa", "Tante", "Onkel"]
var musik_lautstaerke := -9.0    # in Dezibel: 0 = laut, -20 = leise
var effekt_lautstaerke := -2.0
# ================================================================

var mein_name := ""
var name_fest := false     # hat man sich schon selbst einen Namen gegeben?
var erklaert := false      # hat auf diesem Gerät schon jemand die Spiel-Erklärung gesehen?
var ateliers := {}         # alle Ateliers auf diesem Gerät: Nummer -> {"name", "wer", "farbe", "stand", "letzter", "angefangen"}
var aktiv := ""            # in welchem wird gerade gearbeitet?
var stand := neuer_stand() # wie weit ist dieses Atelier?
var letzter := {}          # der Entwurf, an dem ich zuletzt gearbeitet habe
var angefangen := {}       # Auftrag -> der angefangene Entwurf dafür
var musik_an := true
var toene_an := true

var _musik: AudioStreamPlayer
var _musik_name := ""
var _toene := []


static func neuer_stand() -> Dictionary:
	return {"taler": 0, "sterne": {},   # Auftrag -> beste Sterne
		"werkstatt": 0, "maschine": 0, "lampe": 0, "erfahrung": 0, "rekord": 0}


func _ready() -> void:
	randomize()
	var c := _lade()
	mein_name = c.get_value("ich", "name", "")
	name_fest = c.get_value("ich", "name_fest", false) and not mein_name.is_empty()
	var ueberall := _name_aus_spielekiste()   # in einem anderen Spiel schon eingegeben?
	if not ueberall.is_empty():
		mein_name = ueberall
		name_fest = true
	if mein_name.is_empty():
		mein_name = namen_ideen.pick_random()
	erklaert = c.get_value("ich", "erklaert", false)
	ateliers = c.get_value("ateliers", "alle", {})
	aktiv = c.get_value("ateliers", "aktiv", "")
	if ateliers.is_empty():
		_uebernimm_altes(c)
	if ateliers.has(aktiv):
		waehle(aktiv, false)
	musik_an = c.get_value("ton", "musik", true)
	toene_an = c.get_value("ton", "toene", true)
	speichere()
	_musik = AudioStreamPlayer.new()
	_musik.volume_db = musik_lautstaerke
	add_child(_musik)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = effekt_lautstaerke
		add_child(p)
		_toene.append(p)
	get_window().size_changed.connect(_pruefe_format)
	_pruefe_format()


# ---------- Speichern ----------

func _lade() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(SPEICHER)
	return c


# Der Name gilt in allen Spielen der Spielekiste. Im Browser liegt er dafür im gemeinsamen Speicher der Seite.
func _name_aus_spielekiste() -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval("(function(){try{return localStorage.getItem('spielekiste_name')||''}catch(e){return ''}})()")).strip_edges().left(12)


func speichere() -> void:
	schreibe()
	var austausch = get_node_or_null("/root/Austausch")   # hat das Atelier einen Code? Dann auch auf dem Server sichern
	if austausch != null:
		austausch.melde(aktiv)


func schreibe() -> void:   # nur auf dieses Gerät
	var c := _lade()
	c.set_value("ich", "name", mein_name)
	c.set_value("ich", "erklaert", erklaert)
	c.set_value("ich", "name_fest", name_fest)
	if ateliers.has(aktiv):
		ateliers[aktiv].merge({"stand": stand, "letzter": letzter, "angefangen": angefangen}, true)
		if name_fest:
			ateliers[aktiv]["wer"] = mein_name
	c.set_value("ateliers", "alle", ateliers)
	c.set_value("ateliers", "aktiv", aktiv)
	c.set_value("ton", "musik", musik_an)
	c.set_value("ton", "toene", toene_an)
	c.save(SPEICHER)


# ---------- Jeder sein eigenes Atelier ----------

# Bis zum 30. Dezember 2026 gab es nur eins, es hieß immer "Zwirn" und gehörte Romy
func _uebernimm_altes(c: ConfigFile) -> void:
	if not c.has_section("atelier"):
		return
	var st := neuer_stand()
	st.merge(c.get_value("atelier", "stand", {}), true)
	if not c.has_section_key("atelier", "stand") and c.get_value("atelier", "auftrag", 0) > 0:
		st["sterne"]["x1"] = 2
		st["taler"] = 140
	var ang: Dictionary = c.get_value("atelier", "angefangen", {})
	if c.get_value("atelier", "geheim", {}).has("stoffe") and not ang.has("x1"):
		ang["x1"] = c.get_value("atelier", "geheim", {})
	aktiv = "1"
	ateliers["1"] = {"name": "Zwirn", "wer": mein_name if name_fest else "Romy", "farbe": "a3121f", "stand": st, "letzter": c.get_value("atelier", "letzter", {}), "angefangen": ang}


func freie_nummer() -> String:
	var nr := 1
	while ateliers.has(str(nr)):
		nr += 1
	return str(nr)


func gruende(name: String, wer: String, farbe: String) -> void:
	var nr := freie_nummer()
	speichere()
	ateliers[nr] = {"name": name, "wer": wer, "farbe": farbe, "stand": neuer_stand(), "letzter": {}, "angefangen": {}}
	waehle(nr)


func aendere(id: String, name: String, wer: String, farbe: String) -> void:
	ateliers[id].merge({"name": name, "wer": wer, "farbe": farbe}, true)
	_stempel(id, "name")
	if id == aktiv:
		nenne(wer)
	speichere()


func waehle(id: String, merken := true) -> void:
	if merken and ateliers.has(aktiv) and aktiv != id:
		speichere()   # erst das alte Atelier sichern
	aktiv = id
	var a: Dictionary = ateliers[id]
	a["stand"].merge(neuer_stand())   # was in alten Ständen noch fehlt
	stand = a["stand"]
	letzter = a["letzter"]
	angefangen = a["angefangen"]
	name_fest = a["wer"] != "Romy" or name_fest and mein_name == "Romy"
	mein_name = a["wer"]
	UI.ROT = Color(a["farbe"])
	if merken:
		nenne(mein_name)
		speichere()


# So heiße ich ab jetzt, auch in den anderen Spielen der Spielekiste
func nenne(name: String) -> void:
	mein_name = name
	if name_fest and OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('spielekiste_name', %s)}catch(e){}" % JSON.stringify(name))


func haus() -> String:   # der Name vom Atelier
	return ateliers[aktiv]["name"] if ateliers.has(aktiv) else "Zwirn"


func eigen(text: String) -> String:   # in Briefen und Texten den eigenen Namen einsetzen
	return text.replace("{wer}", mein_name).replace("{haus}", haus())


func lookbook_ordner(id := aktiv) -> String:
	return "user://lookbook" if id in ["", "1"] else "user://lookbook_" + id


# Jede Änderung bekommt einen Zeitstempel. So weiß ein zweites Gerät, was neuer ist (siehe austausch.gd)
func _stempel(id: String, was: String) -> void:
	if ateliers.has(id):
		if not ateliers[id].has("zeiten"):
			ateliers[id]["zeiten"] = {}
		ateliers[id]["zeiten"][was] = int(Time.get_unix_time_from_system())


func setze_letzten(e: Dictionary) -> void:
	if hash(e) != hash(letzter):
		letzter = e.duplicate(true)
		_stempel(aktiv, "letzter")


func setze_angefangen(auftrag: String, e: Dictionary) -> void:
	if hash(e) != hash(angefangen.get(auftrag, {})):
		angefangen[auftrag] = e.duplicate(true)
		_stempel(aktiv, auftrag)


func auftrag_fertig(auftrag: String) -> void:
	angefangen.erase(auftrag)
	_stempel(aktiv, auftrag)


# ---------- Ton ----------
# Alle Klänge liegen in sounds/. Man kann sie durch eigene .wav-Dateien mit gleichem Namen ersetzen!

func ton(name: String, hoehe := 1.0) -> void:
	if not toene_an or _toene.is_empty():
		return
	var klang = load("res://sounds/%s.wav" % name)
	if klang == null:
		return
	var spieler: AudioStreamPlayer = _toene[0]
	for p: AudioStreamPlayer in _toene:
		if not p.playing:
			spieler = p
			break
	spieler.stream = klang
	spieler.pitch_scale = hoehe
	spieler.play()


# Beim Anziehen klingt eine kleine Harfe. Jede Karte hat ihren eigenen Ton, alle passen zueinander und zur Musik
func harfe(nr: int) -> void:
	ton("stoff", [1.0, 9.0 / 8.0, 5.0 / 4.0, 3.0 / 2.0, 5.0 / 3.0, 3.0 / 2.0, 5.0 / 4.0, 9.0 / 8.0][posmod(nr, 8)])


func musik(name: String) -> void:
	if _musik == null or (name == _musik_name and _musik.playing):
		return
	_musik_name = name
	musik_tempo(1.0)
	var klang: AudioStreamWAV = load("res://sounds/%s.wav" % name)
	if klang == null:
		return
	klang.loop_mode = AudioStreamWAV.LOOP_FORWARD
	klang.loop_begin = 0
	klang.loop_end = int(klang.get_length() * klang.mix_rate)
	_musik.stream = klang
	if musik_an:
		_musik.play()


# Schnellere Musik = mehr Aufregung (1 = normal)
func musik_tempo(wie: float) -> void:
	if _musik != null and absf(_musik.pitch_scale - wie) > 0.01:
		_musik.pitch_scale = wie


func setze_musik(an: bool) -> void:
	musik_an = an
	speichere()
	if an:
		_musik.play()
	else:
		_musik.stop()


func setze_toene(an: bool) -> void:
	toene_an = an
	speichere()


# Handy kurz brummen lassen (geht auf Android; iPhones erlauben das im Browser nicht)
func brumm(ms: int) -> void:
	if OS.has_feature("mobile") or OS.has_feature("web"):
		Input.vibrate_handheld(ms)


# ---------- Hoch- oder Querformat: Entwerfen geht in beidem ----------

func _pruefe_format() -> void:
	var g := get_window().size
	var soll := Vector2i(720, 1280) if g.y > g.x else Vector2i(1280, 720)
	if get_window().content_scale_size != soll:
		get_window().content_scale_size = soll
