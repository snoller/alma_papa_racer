extends Control
# DAS NÄHSPIEL: Finger drauf = nähen, nach links und rechts lenken, vor Stecknadeln kurz loslassen.
# Der Stoff wandert von oben nach unten unter der Nadel durch. "weg" = so viel ist schon genäht (in Bildpunkten).

const UI := preload("res://ui.gd")
const Maler := preload("res://maler.gd")
const Maschinen := preload("res://maschinen.gd")
const Muster := preload("res://muster.gd")
const Entwurf := preload("res://entwurf.gd")

signal fertig(ergebnis: Dictionary)   # {"punkte", "sterne", "guete" (0 bis 1), "naehte": [Güte je Naht], "knack"}

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const STICH := 13.0              # Abstand der Stiche
const PERFEKT := 13.0            # so nah an der Linie ist ein Stich perfekt
const GUT := 31.0                # und so nah noch gut
const BESCHLEUNIGT := 0.20       # wer lange drückt, wird pro Sekunde um so viel schneller
const HOECHSTENS := 1.75         # aber höchstens so viel schneller als am Anfang
# Wie sehr rutscht welcher Stoff? (Baumwolle, Samt, Seide, Jeans, Tüll, Pailletten, Leder, Tweed, Spitze)
const RUTSCHT := [14.0, 34.0, 62.0, 12.0, 46.0, 40.0, 10.0, 20.0, 34.0]
const TEMPO := [1.0, 0.96, 1.06, 0.88, 1.0, 0.92, 0.84, 0.94, 1.0]
const TIPPS := ["Baumwolle ist brav. Gut zum Üben!", "Samt schiebt sich gern davon.", "Seide rutscht. Ganz sanft lenken!", "Jeans ist störrisch und langsam.", "Tüll ist leicht wie nichts und zappelt.",
	"Pailletten stellen sich quer.", "Leder ist zäh, da rutscht nichts.", "Tweed ist dick und gemütlich.", "Spitze ist zart. Vorsichtig!"]
# ================================================================

var g := Vector2(1280, 720)
var entwurf := {}
var maschine := 0
var lampe := 0
var koennen := 0                 # Romys Stufe (0 bis 5): macht die Linie etwas gnädiger
var schwer := 0                  # 0 bis 3, je nach Auftrag

var naehte := []                 # [{"name", "teil", "art", "laenge", "saat"}]
var nr := 0
var weg := 0.0
var tempo := 0.0
var schwung := 1.0               # wächst beim langen Drücken
var x := 0.0                     # Nadel, von der Mitte aus
var ziel := 0.0
var drueckt := false
var laeuft := false              # die Naht hat begonnen
var pause := 0.0                 # Nadel gebrochen oder Naht fertig
var stiche := []                 # [weg, x, Güte 0/1/2]
var letzter := 0.0
var nadeln := []                 # [weg, Farbe, Zustand 0 = steckt, 1 = gezogen, 2 = überfahren, Uhrzeit]
var kette := 0
var punkte := 0
var knack := 0
var werte := []                  # Güte je Naht
var gezaehlt := [0, 0, 0]
var uhr := 0.0
var hinweise := []               # kleine Texte, die aufsteigen: [Text, Ort, Farbe, Zeit]
var leerlauf := 0.0
var karte := true                # die erste Karte liegt noch auf dem Tisch
var schluss := false
var hebel := 0.0
var spieler := Callable()        # zum Testen: ein Automat, der mitspielt

var _tuch: ColorRect
var _bild: Control
var _karte: Control
var _brumm: AudioStreamPlayer
var _rutsch := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = g
	_tuch = ColorRect.new()
	_tuch.size = g
	_tuch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tuch.material = ShaderMaterial.new()
	_tuch.material.shader = preload("res://stoffe/naht.gdshader")
	add_child(_tuch)
	_bild = UI.bild(self, Rect2(Vector2.ZERO, g), _male)
	_brumm = AudioStreamPlayer.new()
	var klang: AudioStreamWAV = load("res://sounds/%s.wav" % ("naeht_alt" if maschine < 2 else "naeht_neu"))
	if klang != null:
		klang.loop_mode = AudioStreamWAV.LOOP_FORWARD
		klang.loop_end = int(klang.get_length() * klang.mix_rate)
		_brumm.stream = klang
	_brumm.volume_db = -12.0
	add_child(_brumm)
	naehte = plane(entwurf, schwer)
	_beginne(0)
	_zeige_karte()


# Welche Nähte braucht dieser Entwurf?
static func plane(e: Dictionary, schwer_: int) -> Array:
	var l := []
	var lang := 2350.0 + schwer_ * 280.0
	var hose := Entwurf.ist_hose(e)
	l.append({"name": "Die Hosennaht" if hose else "Die Seitennaht", "teil": "unten", "art": "seite", "laenge": lang})
	if e["aermel"] != "ohne" and e["ober"] != "neck":
		l.append({"name": "Der Ärmel", "teil": "aermel", "art": "aermel", "laenge": lang * 0.92})
	else:
		l.append({"name": "Der Ausschnitt", "teil": "ober", "art": "aermel", "laenge": lang * 0.92})
	l.append({"name": "Der Saum", "teil": "unten", "art": "saum", "laenge": lang * 1.08})
	return l


func bahn() -> float:   # Breite der Stoffbahn
	return minf(g.x - 70.0, 780.0)


func nadel_ort() -> Vector2:
	return Vector2(g.x / 2.0 + x, g.y * (0.62 if g.y > g.x else 0.68))


# Die Kreidelinie: wie weit links oder rechts liegt sie an der Stelle s?
func linie(s: float) -> float:
	var n: Dictionary = naehte[nr]
	var a := bahn() * (0.19 + schwer * 0.022)
	var w := 0.0
	var z: float = n["saat"]
	match n["art"]:
		"seite":
			w = sin(s / 330.0 + z) * 0.75 + sin(s / 151.0 + z * 2.1) * 0.32
		"aermel":
			w = sin(s / 236.0 + z) * 1.0 + sin(s / 118.0 + z * 1.7) * 0.18
		"saum":
			w = sin(s / 158.0 + z) * 0.62 + sin(s / 420.0 + z * 0.7) * 0.62
	return w * a * smoothstep(60.0, 420.0, s)


func _beginne(welche: int) -> void:
	nr = welche
	var n: Dictionary = naehte[nr]
	n["saat"] = randf() * TAU
	weg = 0.0
	tempo = 0.0
	schwung = 1.0
	x = 0.0
	ziel = 0.0
	letzter = 0.0
	laeuft = false
	stiche.clear()
	gezaehlt = [0, 0, 0]
	nadeln.clear()
	var wie_viele := 1 + mini(nr, 1) + int(schwer / 2.0)
	for i in wie_viele:
		var s: float = lerpf(560.0, float(n["laenge"]) - 260.0, (i + randf_range(0.25, 0.75)) / wie_viele)
		nadeln.append([s, ["e8433f", "f2c33c", "4a9adf", "f4f0e8"][randi() % 4], 0, 0.0])
	var st: Dictionary = entwurf["stoffe"][n["teil"]]
	var m: ShaderMaterial = _tuch.material
	for f in ["farbe", "farbe2", "farbe3"]:
		m.set_shader_parameter(f, Color(st[f]))
	var stoff := int(st["stoff"])
	m.set_shader_parameter("stoff", stoff)
	var hat: bool = not str(st["muster"]).is_empty() and not stoff in [4, 5, 8]
	m.set_shader_parameter("muster_an", 1.0 if hat else 0.0)
	if hat:
		m.set_shader_parameter("muster", Muster.bild(st["muster"]))
	elif stoff == 8:
		m.set_shader_parameter("muster", Muster.bild("spitze"))
	m.set_shader_parameter("muster_gross", lerpf(150.0, 420.0, st["gross"]) * ({"hahnentritt": 0.5, "streifen": 0.8}.get(st["muster"], 1.0) as float))
	m.set_shader_parameter("groesse", g)
	m.set_shader_parameter("breite", bahn())
	m.set_shader_parameter("lampe", Maschinen.LAMPEN[lampe]["weit"])
	m.set_shader_parameter("dunkel", Maschinen.LAMPEN[lampe]["dunkel"])
	var tische := [["6b4428", "3d2616", 1.0], ["c9a778", "9a7850", 1.0], ["e6e0d8", "bfb6ac", 0.25], ["2a2630", "141118", 0.35]]
	var t: Array = tische[clampi(int(Spiel.stand["werkstatt"]), 0, 3)]
	m.set_shader_parameter("tisch1", Color(t[0]))
	m.set_shader_parameter("tisch2", Color(t[1]))
	m.set_shader_parameter("maserung", t[2])
	if nr > 0:
		_sage("Naht %d von %d: %s" % [nr + 1, naehte.size(), n["name"]], Vector2(g.x / 2.0, g.y * 0.30), UI.PAPIER, 2.4)


# Handy gedreht: alles neu anordnen, die Naht läuft weiter
func neue_groesse(gross: Vector2) -> void:
	var war := bahn()
	g = gross
	size = g
	_tuch.size = g
	_bild.size = g
	var f := bahn() / war
	x *= f
	ziel *= f
	for s in stiche:
		s[1] *= f
	_tuch.material.set_shader_parameter("groesse", g)
	_tuch.material.set_shader_parameter("breite", bahn())
	drueckt = false
	if karte:
		_karte.queue_free()
		_zeige_karte()


func stoff_nr() -> int:
	return int(entwurf["stoffe"][naehte[nr]["teil"]]["stoff"])


func _sage(text: String, ort: Vector2, farbe: Color, dauer := 1.1) -> void:
	hinweise.append([text, ort, farbe, dauer, dauer])


# ---------- Karte am Anfang ----------

func _zeige_karte() -> void:
	_karte = Control.new()
	_karte.size = g
	add_child(_karte)
	var b := minf(g.x - 48.0, 620.0)
	var h := 600.0 if g.y > g.x else 590.0
	var o := ((g - Vector2(b, h)) / 2.0).floor()
	UI.bild(_karte, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.03, 0.02, 0.03, 0.66)))
	UI.bild(_karte, Rect2(o, Vector2(b, h)), func(c):
		c.draw_rect(Rect2(Vector2(10, 14), c.size), Color(0, 0, 0, 0.45))
		c.draw_rect(Rect2(Vector2.ZERO, c.size), UI.PAPIER)
		c.draw_rect(Rect2(Vector2(14, 14), c.size - Vector2(28, 28)), UI.LINIE, false, 1.5)
		var zeilen := ["Finger drauf und halten: nähen", "Nach links und rechts ziehen: lenken", "Vor einer Stecknadel kurz loslassen"]
		for i in 3:
			var m := Vector2(92, 206 + i * 84)
			c.draw_circle(m, 34, Color("efe5d0"))
			_zeichen(c, m, i)
			UI.text(c, m + Vector2(56, 9), zeilen[i], UI.passend(UI.schrift, zeilen[i], b - 185.0, 28), UI.TINTE))
	UI.schild(_karte, "Jetzt wird genäht!", Rect2(o + Vector2(30, 36), Vector2(b - 60, 66)), 54, UI.TINTE, UI.kursiv)
	UI.schild(_karte, "Bleib auf der Kreidelinie, dann wird es eine Meisternaht.", Rect2(o + Vector2(30, 104), Vector2(b - 60, 36)), 25, UI.TINTE, UI.kursiv)
	UI.schild(_karte, TIPPS[stoff_nr()], Rect2(o + Vector2(30, 426), Vector2(b - 60, 36)), 26, UI.ROT, UI.kursiv)
	UI.knopf(_karte, "Los geht's", Rect2(o + Vector2(40, h - 116), Vector2(b * 0.56, 76)), "rot", 26, func():
		karte = false
		_karte.queue_free())
	UI.knopf(_karte, "Näh du für mich", Rect2(o + Vector2(b * 0.56 + 56, h - 116), Vector2(b * 0.44 - 96, 76)), "linie", 20, func(): fertig.emit({}))


func _zeichen(c: Control, m: Vector2, welches: int) -> void:
	match welches:
		0:
			c.draw_arc(m, 20, 0, TAU, 30, UI.ROT, 2.5, true)
			c.draw_circle(m, 11, UI.ROT)
		1:
			for d: float in [-1.0, 1.0]:
				c.draw_line(m + Vector2(d * 6, 0), m + Vector2(d * 22, 0), UI.ROT, 3.0, true)
				c.draw_polyline(PackedVector2Array([m + Vector2(d * 15, -7), m + Vector2(d * 23, 0), m + Vector2(d * 15, 7)]), UI.ROT, 3.0, true)
		2:
			c.draw_line(m + Vector2(-18, 14), m + Vector2(12, -9), Color("8a8f9c"), 3.0, true)
			c.draw_circle(m + Vector2(14, -11), 8, UI.ROT)


# ---------- Steuern ----------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		drueckt = e.pressed
	elif e is InputEventMouseMotion and drueckt and laeuft:   # erst lenken, wenn die Nadel läuft
		ziel += e.relative.x * 1.1


func _process(delta: float) -> void:
	uhr += delta
	for i in range(hinweise.size() - 1, -1, -1):
		hinweise[i][3] -= delta
		if hinweise[i][3] <= 0.0:
			hinweise.remove_at(i)
	if not karte and not schluss:
		_naehe(minf(delta, 0.05))
	var m: ShaderMaterial = _tuch.material
	m.set_shader_parameter("weg", weg)
	m.set_shader_parameter("zeit", uhr)
	m.set_shader_parameter("nadel", nadel_ort())
	var laut := tempo > 8.0 and Spiel.toene_an
	if laut and not _brumm.playing:
		_brumm.play()
	elif not laut and _brumm.playing:
		_brumm.stop()
	_brumm.pitch_scale = clampf(0.55 + tempo / 520.0, 0.5, 1.5)
	_bild.queue_redraw()


func _naehe(delta: float) -> void:
	var ma: Dictionary = Maschinen.MASCHINEN[maschine]
	var n: Dictionary = naehte[nr]
	if pause > 0.0:
		pause -= delta
		tempo = 0.0
		if pause <= 0.0 and weg >= n["laenge"]:
			if nr + 1 < naehte.size():
				_beginne(nr + 1)
			else:
				_ende()
		return
	var an := drueckt or Input.is_key_pressed(KEY_SPACE)
	var tasten := Input.get_axis("ui_left", "ui_right")
	ziel += tasten * 330.0 * delta
	if spieler.is_valid():
		an = spieler.call(self, delta)
	# Tempo
	var grund: float = ma["tempo"] * TEMPO[stoff_nr()]
	if an:
		schwung = minf(schwung + BESCHLEUNIGT * delta, HOECHSTENS)
		tempo = move_toward(tempo, grund * schwung, 620.0 * delta)
		laeuft = true
		leerlauf = 0.0
	else:
		schwung = move_toward(schwung, 1.0, 1.6 * delta)
		tempo = move_toward(tempo, 0.0, 1150.0 * delta)
		leerlauf += delta
	# Lenken: die Nadel folgt dem Finger, der Stoff rutscht dazwischen
	var rutsch := sin(uhr * 1.7 + n["saat"]) * 0.6 + sin(uhr * 2.9 + n["saat"] * 3.0) * 0.4
	_rutsch = rutsch * RUTSCHT[stoff_nr()] * float(ma["rutsch"]) * clampf(tempo / grund, 0.0, 1.4)
	ziel = clampf(ziel + _rutsch * delta, -bahn() * 0.42, bahn() * 0.42)
	x = lerpf(x, ziel, 1.0 - exp(-delta * 16.0))
	hebel += delta * tempo / 46.0
	# Stecknadeln
	for s in nadeln:
		if s[2] != 0:
			continue
		var fehlt: float = s[0] - weg
		if fehlt < zone() and fehlt > 0.0 and not an and tempo < grund * 0.6:
			s[2] = 1
			s[3] = uhr
			punkte += 50
			_sage("+50", nadel_ort() + Vector2(0, -90), UI.GOLD.lightened(0.3))
			Spiel.ton("pling")
		elif fehlt <= tempo * delta and tempo > 0.0:
			s[2] = 2
			s[3] = uhr
			knack += 1
			kette = 0
			schwung = 1.0
			tempo = 0.0
			pause = 0.75
			_sage("Knack! Nadel gebrochen", Vector2(g.x / 2.0, g.y * 0.36), Color("ff8a80"), 1.3)
			Spiel.ton("knack")
			Spiel.brumm(120)
			weg += 2.0
			return
	weg = minf(weg + tempo * delta, n["laenge"])
	while letzter + STICH <= weg:
		letzter += STICH
		_stich(letzter, ma)
	if weg >= n["laenge"]:
		_naht_fertig()


func zone() -> float:   # so weit vor der Stecknadel darf man loslassen
	return 215.0


func _stich(s: float, ma: Dictionary) -> void:
	var wackel: float = ma["wackel"] * (0.4 + 0.6 * tempo / float(ma["tempo"]))
	var wo := x + randf_range(-wackel, wackel)
	var ab := absf(wo - linie(s))
	var wert := 2 if ab < PERFEKT + koennen * 1.2 else (1 if ab < GUT + koennen * 2.0 else 0)
	stiche.append([s, wo, wert])
	if stiche.size() > 120:
		stiche.pop_front()
	gezaehlt[wert] += 1
	if wert == 2:
		kette += 1
		punkte += int(round(10.0 * faktor() * schwung))
		if kette % 14 == 0 and kette <= 56:
			_sage("x%d" % faktor(), nadel_ort() + Vector2(-90, -40), UI.GOLD.lightened(0.35))
			Spiel.harfe(faktor() - 1)
	elif wert == 1:
		punkte += 4
	else:
		if kette > 13:
			Spiel.ton("faden")
		kette = 0


func faktor() -> int:
	return 1 + mini(int(kette / 14.0), 4)


func _naht_fertig() -> void:
	var alle := float(gezaehlt[0] + gezaehlt[1] + gezaehlt[2])
	var guete: float = (gezaehlt[2] + gezaehlt[1] * 0.68) / maxf(alle, 1.0)
	werte.append(guete)
	pause = 1.5
	_sage("Meisterhaft!" if guete > 0.88 else ("Schöne Naht!" if guete > 0.68 else ("Hält!" if guete > 0.4 else "Etwas schief, aber sie hält.")), Vector2(g.x / 2.0, g.y * 0.34), UI.PAPIER, 1.5)
	Spiel.ton("glissando")


func _ende() -> void:
	schluss = true
	_brumm.stop()
	var summe := 0.0
	for w in werte:
		summe += w
	var guete := clampf(summe / maxf(werte.size(), 1.0) - knack * 0.03, 0.0, 1.0)
	fertig.emit({"punkte": punkte, "guete": guete, "sterne": 3 if guete > 0.84 else (2 if guete > 0.62 else 1), "naehte": werte.duplicate(), "knack": knack})


# ---------- Malen ----------

func _y(s: float) -> float:
	return nadel_ort().y - (s - weg)


func _male(c: Control) -> void:
	var n: Dictionary = naehte[nr]
	var o := nadel_ort()
	var mitte := g.x / 2.0
	var st: Dictionary = entwurf["stoffe"][n["teil"]]
	var hell := Color(st["farbe"]).get_luminance() > 0.42
	var kreide := Color("2a4a9a") if hell else Color("fbf7ec")
	# der erlaubte Streifen und die Kreidelinie
	var links := PackedVector2Array()
	var rechts := PackedVector2Array()
	var s := maxf(weg - 4.0, 0.0)
	var bis := minf(weg + o.y + 40.0, float(n["laenge"]))
	var gut := GUT + koennen * 2.0
	while s <= bis:
		links.append(Vector2(mitte + linie(s) - gut, _y(s)))
		rechts.append(Vector2(mitte + linie(s) + gut, _y(s)))
		s += 14.0
	if links.size() > 1:
		var streifen := links.duplicate()
		var r := rechts.duplicate()
		r.reverse()
		streifen.append_array(r)
		c.draw_colored_polygon(streifen, Color(kreide, 0.11))
	s = floorf(weg / 26.0) * 26.0
	while s < bis:
		var a := maxf(s, weg)
		var e := minf(s + 16.0, bis)
		if e > a:
			c.draw_line(Vector2(mitte + linie(a), _y(a)), Vector2(mitte + linie(e), _y(e)), Color(kreide, 0.92), 5.0, true)
		s += 26.0
	if weg + o.y > n["laenge"]:   # Ende der Naht
		var y := _y(n["laenge"])
		c.draw_line(Vector2(mitte + linie(n["laenge"]) - 46, y), Vector2(mitte + linie(n["laenge"]) + 46, y), kreide, 6.0, true)
	# Stecknadeln
	for d in nadeln:
		var y := _y(d[0])
		var m := Vector2(mitte + linie(d[0]), y)
		if d[2] == 0 and y > -60.0:
			var nah := clampf(1.0 - (d[0] - weg - zone()) / 160.0, 0.0, 1.0)
			if nah > 0.0:   # hier loslassen
				var band := PackedVector2Array()
				var zurueck := PackedVector2Array()
				for i in 9:
					var q: float = maxf(d[0] - zone() * i / 8.0, weg)
					band.append(Vector2(mitte + linie(q) - 54, _y(q)))
					zurueck.append(Vector2(mitte + linie(q) + 54, _y(q)))
				zurueck.reverse()
				band.append_array(zurueck)
				if absf(band[0].y - band[8].y) > 4.0:
					c.draw_colored_polygon(band, Color(1.0, 0.72, 0.2, 0.30 * nah))
				c.draw_rect(Rect2(m + Vector2(-96, -66), Vector2(192, 46)), Color(0.05, 0.03, 0.05, 0.66 * nah))
				UI.text(c, m + Vector2(0, -32), "Loslassen!", 34, Color(1, 0.86, 0.5, nah), 190.0, UI.kursiv)
			_stecknadel(c, m, Color(d[1]))
		elif d[2] == 1 and uhr - d[3] < 0.7:
			_stecknadel(c, m + Vector2(260, -240) * (uhr - d[3]) / 0.7, Color(d[1]), 1.0 - (uhr - d[3]) / 0.7)
		elif d[2] == 2 and uhr - d[3] < 0.6:
			for i in 7:
				c.draw_line(m, m + Vector2.from_angle(i * 0.9) * (30.0 + 120.0 * (uhr - d[3])), Color(1, 0.95, 0.7, 1.0 - (uhr - d[3]) / 0.6), 3.0, true)
	# Die Stiche
	for i in range(1, stiche.size()):
		var a: Array = stiche[i - 1]
		var b: Array = stiche[i]
		var p := Vector2(mitte + a[1], _y(a[0]))
		var q := Vector2(mitte + b[1], _y(b[0]))
		if p.y > g.y + 20.0:
			continue
		var farbe: Color = [Color("e0584e"), Color("f0e6d2") if not hell else Color("8a6a4a"), Color("f2c65a") if not hell else Color("b07a1c")][b[2]]
		q = p.lerp(q, 0.80)
		c.draw_line(p + Vector2(2, 2), q + Vector2(2, 2), Color(0, 0, 0, 0.35), 5.0, true)
		c.draw_line(p, q, farbe, 5.0, true)
		if b[2] == 2:
			c.draw_line(p + Vector2(-1, 0), q + Vector2(-1, 0), farbe.lightened(0.45), 1.8, true)
	if kette > 13:   # Glanz um die Nadel, wenn es gut läuft
		Maler.weich(c, o, Vector2(1, 1) * (54.0 + faktor() * 12.0 + 5.0 * sin(uhr * 9.0)), Color(1, 0.82, 0.4, 0.10 + 0.07 * faktor()))
	Maschinen.oben(c, o, maschine, hebel, g.x + 20.0, clampf(tempo / 300.0, 0.0, 1.4))
	_male_anzeige(c, n)
	for h in hinweise:
		var a := clampf(h[3] / 0.35, 0.0, 1.0)
		var auf: float = (h[4] - h[3]) * 26.0
		var gr := UI.passend(UI.kursiv, h[0], g.x - 60.0, 58 if h[4] > 1.2 else 44)
		UI.text(c, h[1] + Vector2(3, 3 - auf), h[0], gr, Color(0, 0, 0, 0.6 * a), g.x - 40.0, UI.kursiv)
		UI.text(c, h[1] + Vector2(0, -auf), h[0], gr, Color(h[2], a), g.x - 40.0, UI.kursiv)
	if not karte and leerlauf > 0.7 and pause <= 0.0 and not schluss:   # Was muss ich tun?
		var puls := 0.5 + 0.5 * sin(uhr * 5.0)
		var m := Vector2(g.x / 2.0, g.y * 0.87)
		c.draw_arc(m, 34.0 + puls * 14.0, 0, TAU, 40, Color(UI.PAPIER, 0.8 - puls * 0.6), 3.0, true)
		c.draw_circle(m, 26.0, Color(UI.PAPIER, 0.9))
		c.draw_circle(m, 12.0, UI.ROT)
		var t := m + (Vector2(0, 80) if g.y > g.x else Vector2(200, 10))
		c.draw_rect(Rect2(t + Vector2(-140, -34), Vector2(280, 50)), Color(0.05, 0.03, 0.05, 0.62))
		UI.text(c, t, "Halten zum Nähen", 32, UI.PAPIER, 270.0, UI.kursiv)


func _stecknadel(c: Control, m: Vector2, farbe: Color, a := 1.0) -> void:
	c.draw_line(m + Vector2(-52, 13), m + Vector2(44, -7), Color(0, 0, 0, 0.35 * a), 4.0, true)
	c.draw_line(m + Vector2(-54, 9), m + Vector2(44, -11), Color(0.86, 0.89, 0.95, a), 4.0, true)
	c.draw_line(m + Vector2(-20, 2), m + Vector2(12, -5), Color(0.2, 0.2, 0.25, 0.35 * a), 5.0, true)   # hier steckt sie im Stoff
	Maler.scheibe(c, m + Vector2(50, -9), 14.0, Color(0, 0, 0, 0.3 * a))
	Maler.scheibe(c, m + Vector2(48, -12), 13.0, Color(farbe, a))
	Maler.scheibe(c, m + Vector2(44, -16), 4.5, Color(1, 1, 1, 0.8 * a))


# Oben: Garnrolle als Fortschritt, rechts die Punkte
func _male_anzeige(c: Control, n: Dictionary) -> void:
	c.draw_rect(Rect2(0, 0, g.x, 84), Color(0.05, 0.03, 0.05, 0.72))
	UI.text(c, Vector2(24, 36), "Naht %d von %d" % [nr + 1, naehte.size()], 21, Color(UI.PAPIER, 0.8))
	UI.text(c, Vector2(24, 68), n["name"], 32, UI.PAPIER, 0.0, UI.kursiv)
	var a := Vector2(270, 44)
	var e := Vector2(g.x - 216, 44)
	var t: float = weg / float(n["laenge"])
	c.draw_line(a, e, Color(UI.PAPIER, 0.25), 4.0, true)
	c.draw_line(a, a.lerp(e, t), Color("f2c65a"), 5.0, true)
	for d in nadeln:
		if d[2] == 0:
			Maler.scheibe(c, a.lerp(e, d[0] / float(n["laenge"])), 6.0, Color(d[1]))
	var r := a.lerp(e, t)
	c.draw_rect(Rect2(r + Vector2(-9, -15), Vector2(18, 30)), Color("8a5a34"))
	c.draw_rect(Rect2(r + Vector2(-7, -10), Vector2(14, 20)), Color("f2c65a"))
	UI.text(c, Vector2(g.x - 96, 42), str(punkte), 36, UI.PAPIER, 180.0)
	if faktor() > 1:
		UI.text(c, Vector2(g.x - 96, 71), "x%d" % faktor(), 26, Color("f2c65a"), 180.0, UI.kursiv)
	else:
		UI.text(c, Vector2(g.x - 96, 70), "Punkte", 20, Color(UI.PAPIER, 0.7), 180.0)
