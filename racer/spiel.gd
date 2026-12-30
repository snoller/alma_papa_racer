extends Node
# Dieses Skript ist in JEDER Szene da (ein "Autoload" namens Spiel).
# Es merkt sich Name, Farbe und Einstellungen, spielt Töne und leitet das Turnier beim Alleine-Spielen.

const Wagen := preload("res://wagen.gd")
const TurnierSkript := preload("res://turnier.gd")
const SPEICHER := "user://racer.cfg"
const Strecke := preload("res://strecke.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var namen_ideen := ["Blitz", "Turbo", "Flitzer", "Rakete", "Donner", "Zisch", "Wirbel", "Kurvenkönig",
	"Reifen", "Benzin", "Vollgas", "Schraube", "Düse", "Pfeil", "Sausewind", "Hupe"]
var musik_lautstaerke := -9.0    # in Dezibel: 0 = laut, -20 = leise
var effekt_lautstaerke := -2.0
# ================================================================

signal turnier_ereignis(art: String, daten: Dictionary)

var mein_name := ""
var meine_farbe := 0
var mein_wagen := 0          # welches Fahrzeug, siehe wagen.gd
var zweiter_wagen := 3       # zu zweit an einem Bildschirm: das Fahrzeug von Spieler 2
var name_fest := false     # hat man sich schon selbst einen Namen gegeben?
var erklaert := false      # hat auf diesem Gerät schon jemand die Spiel-Erklärung gesehen?
var kennung := ""          # geheime Nummer dieses Geräts, damit man nach einem Abbruch seine Punkte behält
var musik_an := true
var toene_an := true

var runde_daten := {}      # Infos zur laufenden Runde (Strecke, Spieler ...)
var turnier = null         # nur beim Alleine-Spielen: das eigene Turnier
var bots := {}             # Nummer -> Können
var grafik_fest := false
var grafik := -1            # wie schön gemalt wird, siehe rennen.gd (-1 = noch nicht gemessen)
var zu_zweit := false       # zwei Menschen an einem Bildschirm (geteiltes Bild)
var zweiter_name := "Spieler 2"
var pause := false
var klasse := 1             # zuletzt gewählte Tempo-Klasse
var fortschritt := {}       # "Klasse-Strecke" -> {"platz": bester, "beste": schnellste Runde, "mal": wie oft gefahren}
var pokale := {}            # "Klasse-Pokal" -> bester Platz im ganzen Pokal
var zuletzt := {}           # {"pokal", "strecke"}: womit es im Menü weitergeht
var pokal_nr := -1          # welcher Pokal gerade gefahren wird (-1 = einzelnes Rennen)
var finger_orte := {}      # wo gerade Finger liegen (bleibt auch von einer Runde zur nächsten erhalten)

var _musik: AudioStreamPlayer
var _musik_name := ""
var _toene := []
var _dreh_hinweis: Control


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
	meine_farbe = clampi(c.get_value("ich", "farbe", randi() % 10), 0, 9)
	mein_wagen = clampi(c.get_value("ich", "wagen", 0), 0, Wagen.WAGEN.size() - 1)
	zweiter_wagen = clampi(c.get_value("ich", "wagen2", 3), 0, Wagen.WAGEN.size() - 1)
	kennung = c.get_value("ich", "kennung", "")
	if kennung.is_empty():
		kennung = "%08x%08x" % [randi(), randi()]
	erklaert = c.get_value("ich", "erklaert", false)
	musik_an = c.get_value("ton", "musik", true)
	toene_an = c.get_value("ton", "toene", true)
	zweiter_name = c.get_value("ich", "zweiter", zweiter_name)
	klasse = clampi(c.get_value("renn", "klasse", 1), 0, 3)
	fortschritt = c.get_value("renn", "fortschritt", {})
	pokale = c.get_value("renn", "pokale", {})
	zuletzt = c.get_value("renn", "zuletzt", {})
	speichere()
	if "--server" in OS.get_cmdline_user_args():
		return
	_musik = AudioStreamPlayer.new()
	_musik.volume_db = musik_lautstaerke
	add_child(_musik)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = effekt_lautstaerke
		add_child(p)
		_toene.append(p)
	_baue_dreh_hinweis()


func _process(delta: float) -> void:
	if turnier != null and not pause:
		turnier.schritt(delta)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag or (event is InputEventScreenTouch and event.pressed):
		finger_orte[event.index] = event.position
	elif event is InputEventScreenTouch:
		finger_orte.erase(event.index)


# ---------- Ohne Netz: alleine oder zu zweit an einem Bildschirm, gegen Computer-Fahrer ----------

# strecke: -1 = Zufall. rennen: wie viele Rennen
func starte_alleine(gegner: int, strecke: int, rennen: int, zwei := false) -> void:
	turnier = TurnierSkript.new()
	turnier.ereignis.connect(bei_turnier)
	turnier.strecke_wunsch = strecke
	turnier.runden = rennen
	turnier.klasse = klasse
	zu_zweit = zwei
	turnier.dazu(1, mein_name, meine_farbe, 0, mein_wagen)
	var wagen := range(Wagen.WAGEN.size())   # die Computer suchen sich verschiedene Fahrzeuge aus
	wagen.erase(mein_wagen)
	wagen.erase(zweiter_wagen if zwei else -1)
	wagen.shuffle()
	var farben := range(10)
	farben.erase(meine_farbe)
	farben.shuffle()
	if zwei:
		turnier.dazu(2, zweiter_name, farben.pop_back(), 0, zweiter_wagen)
	bots.clear()
	var ideen := namen_ideen.duplicate()
	ideen.erase(mein_name)
	ideen.shuffle()
	for i in mini(gegner, farben.size()):
		turnier.dazu(10 + i, ideen[i], farben[i], 0, wagen[i % wagen.size()])
		# Je höher Klasse und Pokal, desto besser fahren sie
		var k: Array = Strecke.KLASSEN[klasse]["koennen"]
		var stufe := Strecke.reihenfolge().find(maxi(strecke, 0)) / 11.0
		bots[10 + i] = clampf(lerpf(k[0], k[1], (i + randf()) / maxi(gegner, 1)) + (stufe - 0.3) * 0.22, 0.0, 1.0)
	pause = false
	turnier.start()


func beende_alleine() -> void:
	turnier = null
	zu_zweit = false
	bots.clear()
	pause = false


func ist_online() -> bool:
	return turnier == null


func meine_nr() -> int:
	return 1 if turnier != null else multiplayer.get_unique_id()


# Ereignisse vom Turnier: hier (alleine) oder vom Server (online)
func bei_turnier(art: String, daten: Dictionary) -> void:
	match art:
		"runde":
			runde_daten = daten
			get_tree().change_scene_to_file("res://rennen.tscn")
		"lobby":
			if not ist_online():
				beende_alleine()
			get_tree().change_scene_to_file("res://menu.tscn")
		_:
			turnier_ereignis.emit(art, daten)


# ---------- Was habe ich schon geschafft? ----------

func merke_rennen(strecke: int, kl: int, platz: int, beste: float) -> void:
	var name := "%d-%d" % [kl, strecke]
	var f: Dictionary = fortschritt.get(name, {"platz": 99, "beste": 0.0, "mal": 0})
	f["mal"] += 1
	f["platz"] = mini(f["platz"], platz)
	if beste > 0.0 and beste < 900.0 and (f["beste"] <= 0.0 or beste < f["beste"]):
		f["beste"] = beste
	fortschritt[name] = f
	zuletzt["strecke"] = strecke
	speichere()


func merke_pokal(pokal: int, kl: int, platz: int) -> void:
	var name := "%d-%d" % [kl, pokal]
	pokale[name] = mini(pokale.get(name, 99), platz)
	zuletzt["pokal"] = pokal
	speichere()


func bester_platz(strecke: int, kl: int) -> int:   # 0 = noch nie gefahren
	return fortschritt.get("%d-%d" % [kl, strecke], {}).get("platz", 0)


func gefahren(strecke: int) -> bool:   # in irgendeiner Klasse
	return range(4).any(func(k): return fortschritt.has("%d-%d" % [k, strecke]))


# Zwei Pokale sind von Anfang an offen. Die anderen gibt es, wenn man im Pokal davor aufs Treppchen kommt
func pokal_offen(p: int) -> bool:
	return p < 2 or range(4).any(func(k): return pokale.get("%d-%d" % [k, p - 1], 99) <= 3)


func klasse_offen(k: int) -> bool:   # Spiegel: erst den Sternen-Pokal gewinnen
	return k < 3 or range(3).any(func(q): return pokale.get("%d-3" % q, 99) == 1)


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
	if name_fest and OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('spielekiste_name', %s)}catch(e){}" % JSON.stringify(mein_name))
	var c := _lade()
	c.set_value("ich", "name", mein_name)
	c.set_value("ich", "farbe", meine_farbe)
	c.set_value("ich", "wagen", mein_wagen)
	c.set_value("ich", "wagen2", zweiter_wagen)
	c.set_value("ich", "kennung", kennung)
	c.set_value("ich", "erklaert", erklaert)
	c.set_value("ich", "name_fest", name_fest)
	c.set_value("ich", "zweiter", zweiter_name)
	c.set_value("renn", "klasse", klasse)
	c.set_value("renn", "fortschritt", fortschritt)
	c.set_value("renn", "pokale", pokale)
	c.set_value("renn", "zuletzt", zuletzt)
	c.set_value("ton", "musik", musik_an)
	c.set_value("ton", "toene", toene_an)
	c.save(SPEICHER)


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


# "1:07.31"
func zeit_text(sekunden: float) -> String:
	return "%d:%05.2f" % [int(sekunden / 60.0), fmod(sekunden, 60.0)]


# ---------- "Bitte Handy quer halten" ----------

func _baue_dreh_hinweis() -> void:
	var ebene := CanvasLayer.new()
	ebene.layer = 100
	add_child(ebene)
	_dreh_hinweis = Control.new()
	_dreh_hinweis.visible = false
	_dreh_hinweis.mouse_filter = Control.MOUSE_FILTER_STOP
	ebene.add_child(_dreh_hinweis)
	_dreh_hinweis.draw.connect(_male_dreh_hinweis)
	get_viewport().size_changed.connect(_pruefe_format)
	_pruefe_format()


func _pruefe_format() -> void:
	var g := get_viewport().get_visible_rect().size
	_dreh_hinweis.size = g
	_dreh_hinweis.visible = g.y > g.x * 1.15
	_dreh_hinweis.queue_redraw()


func _male_dreh_hinweis() -> void:
	var g := _dreh_hinweis.size
	var schrift := ThemeDB.fallback_font
	_dreh_hinweis.draw_rect(Rect2(Vector2.ZERO, g), Color(0.36, 0.16, 0.5))
	var m := Vector2(g.x / 2.0, g.y * 0.38)
	_dreh_hinweis.draw_set_transform(m, 0.5)
	_dreh_hinweis.draw_rect(Rect2(-130, -230, 260, 460), Color.WHITE, false, 24)
	_dreh_hinweis.draw_circle(Vector2(0, 180), 16, Color.WHITE)
	_dreh_hinweis.draw_set_transform(Vector2.ZERO)
	for zeile in [["Bitte dreh dein Handy quer!", 84, 0.62], ["Dreht sich nichts? Dann ist im Kontrollzentrum", 46, 0.68], ["die Ausrichtungssperre an.", 46, 0.705]]:
		_dreh_hinweis.draw_string(schrift, Vector2(0, g.y * zeile[2]), zeile[0], HORIZONTAL_ALIGNMENT_CENTER, g.x, zeile[1], Color.WHITE)
