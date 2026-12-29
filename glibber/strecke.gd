extends RefCounted
# DIE STRECKE durch die Riesenküche (ohne Grafik, nur wo etwas ist).
# Sie wird aus einer Zahl ("saat") gewürfelt. Gleiche Zahl = gleiche Strecke,
# darum bekommen alle Handys nur die Zahl geschickt und bauen dieselbe Küche.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var abschnitte_pro_runde := 11     # wie lang die Strecke ist
var loeffel_start := 2.0           # ab wann der Riesenlöffel losläuft (Sekunden)
var loeffel_tempo := 190.0         # so schnell ist er am Anfang mindestens
var loeffel_schneller := 2.0       # und jede Sekunde wird er so viel schneller
var loeffel_hoechstens := 380.0    # so schnell rennt er, wenn alle weit weg sind
var loeffel_abstand := 480.0       # so dicht will er am Hintersten dranbleiben
var angriff_pause := 9.0           # alle so viele Sekunden stößt er zu
var angriff_weite := 430.0         # und zwar so weit
# ================================================================

const ZELLE := 400.0
const WASSER_Y := 780.0
# Ab Runde 2 hat jede Runde ein Motto (welches, steckt in der Saat)
const MOTTOS := ["mond", "butter", "nacht", "turbo"]
const MOTTO_TEXTE := {
	"mond": ["Mondschein-Runde", "Alle sind federleicht!"],
	"butter": ["Butter-Runde", "Vorsicht, rutschig!"],
	"nacht": ["Licht aus!", "Wer hat den Stecker gezogen?"],
	"turbo": ["Turbo-Runde", "Alles ist schneller. Auch der Löffel!"]}
# So läuft ein Angriff ab: ausholen, zustoßen, stehen bleiben, zurückziehen (Sekunden)
const AUSHOLEN := 1.3
const STOSS := 0.45
const BLEIBT := 0.5
const ZURUECK := 1.8

var platten := []    # {"r": Rect2, "art": "boden"/"brett"/"keks"/"fahr", bei "fahr" auch "weg", "tempo", "phase"}
var gefahren := []   # {"art": "gabel"/"herd"/"tomate", "x", "y", ...}
var federn := []     # Toaster: Vector2 (Mitte unten)
var sterne := []     # Zuckersterne: Vector2
var kisten := []     # Überraschungen: Vector2
var ziel_x := 0.0
var runde := 1
var motto := ""
var _loeffel := -650.0   # wo der Löffel ist (ohne Angriff)
var _zellen := {}
var _z := RandomNumberGenerator.new()
var _x := 0.0
var _y := 540.0


func _init(saat: int, neue_runde: int) -> void:
	runde = neue_runde
	if runde > 1:
		motto = MOTTOS[saat % MOTTOS.size()]
	_z.seed = saat
	_x = -900.0
	_boden(1350.0)   # Startbereich
	var arten := ["loch", "stufen", "bretter", "kekse", "gabeln", "herd", "tomate", "fahrstuhl", "toaster", "regal"]
	if runde == 1:   # zum Warmwerden: erst mal die leichteren
		arten = ["loch", "stufen", "bretter", "gabeln", "tomate", "toaster", "regal", "kekse"]
	var stapel := []
	var letzte := ""
	for n in abschnitte_pro_runde + runde:
		if stapel.is_empty():
			stapel = arten.duplicate()
			_mische(stapel)
		var art: String = stapel.pop_back()
		if art == letzte and not stapel.is_empty():
			var tausch: String = stapel.pop_back()
			stapel.append(art)
			art = tausch
		letzte = art
		call("_bau_" + art)
		_verbinde(n)
	ziel_x = _x + 250.0
	_boden(1500.0)
	sterne.sort_custom(func(a, b): return a.x < b.x)
	_sortiere_in_zellen()


# ---------- Fragen an die Strecke ----------

# Wo eine Platte gerade ist (manche fahren hin und her)
func platte(nr: int, zeit: float) -> Rect2:
	var p: Dictionary = platten[nr]
	var r: Rect2 = p["r"]
	if p["art"] == "fahr":
		r.position += p["weg"] * sin(zeit * p["tempo"] + p["phase"])
	return r


func nahe_platten(x: float) -> Array:
	return _zellen.get(int(floor(x / ZELLE)), [])


# Wie lange der aktuelle Angriff schon läuft (negativ: gerade kein Angriff)
func angriff_seit(zeit: float) -> float:
	var t := fposmod(zeit - loeffel_start, angriff_pause) - (angriff_pause - AUSHOLEN - STOSS - BLEIBT - ZURUECK)
	return t if zeit > loeffel_start else -1.0


func holt_aus(zeit: float) -> bool:
	var t := angriff_seit(zeit)
	return t >= 0.0 and t < AUSHOLEN


# Wie weit der Löffel durch den Angriff weiter vorne ist
func _stoss(zeit: float) -> float:
	var t := angriff_seit(zeit)
	if t < 0.0:
		return 0.0
	if t < AUSHOLEN:
		return -70.0 * sin(t / AUSHOLEN * PI / 2.0)
	t -= AUSHOLEN
	if t < STOSS:
		return lerpf(-70.0, angriff_weite, 1.0 - pow(1.0 - t / STOSS, 2.0))
	t -= STOSS + BLEIBT
	return angriff_weite * (1.0 if t < 0.0 else 1.0 - smoothstep(0.0, ZURUECK, t))


# Wo der Riesenlöffel gerade ist
func loeffel_x(zeit: float) -> float:
	return _loeffel + _stoss(zeit)


# Der Löffel jagt immer den Hintersten. Ist der weit weg, rennt er, ist er dicht dran, lässt er ihm eine Chance.
func treibe_loeffel(delta: float, zeit: float, hinterster: float) -> void:
	if zeit < loeffel_start:
		return
	var mindestens := minf(loeffel_tempo + 8.0 * runde + loeffel_schneller * (zeit - loeffel_start), 270.0)
	var schnell := clampf(mindestens + (hinterster - _loeffel - loeffel_abstand) * 0.5, mindestens, loeffel_hoechstens)
	_loeffel += schnell * {"turbo": 1.15, "mond": 0.88, "butter": 0.94}.get(motto, 1.0) * delta


# Wo die Rettungsblase jemanden absetzt. Ist der Löffel dort schon zu nah, dann weiter vorne.
func rettung(ort: Vector2, zeit: float) -> Vector2:
	var grenze := loeffel_x(zeit)
	for i in 5:   # auch ein Angriff in den nächsten Sekunden zählt
		grenze = maxf(grenze, loeffel_x(zeit + 0.5 * i) + 125.0 * i)
	grenze += 200.0
	if ort.x >= grenze:
		return ort
	for p in platten:
		if p["art"] in ["boden", "brett"] and p["r"].end.x - 60.0 > grenze:
			var r: Rect2 = p["r"]
			return Vector2(maxf(grenze, r.position.x + 45.0), r.position.y)
	return ort


# Wie weit eine Gabel draußen ist (0 = unten, 1 = ganz oben) bzw. wie heiß die Herdplatte ist
func ausschlag(g: Dictionary, zeit: float) -> float:
	var t := fposmod(zeit + g["phase"], g["periode"]) / float(g["periode"])
	if t < 0.08:
		return t / 0.08
	if t < 0.45:
		return 1.0
	if t < 0.55:
		return (0.55 - t) / 0.1
	return 0.0


func tomate_x(g: Dictionary, zeit: float) -> float:
	var t := fposmod(zeit * g["tempo"] / g["weite"] + g["phase"], 2.0)
	return g["x"] + g["weite"] * (t if t < 1.0 else 2.0 - t)


# Trifft den Kasten eines Glibberlings gerade etwas Gemeines?
func gefahr_bei(kasten: Rect2, zeit: float) -> String:
	for g in gefahren:
		if absf(g["x"] - kasten.position.x) > 900.0:
			continue
		match g["art"]:
			"gabel":
				var hoch := 62.0 * ausschlag(g, zeit)
				if hoch > 25.0 and kasten.intersects(Rect2(g["x"] - 15, g["y"] - hoch, 30, hoch)):
					return "gabel"
			"herd":
				if ausschlag(g, zeit) > 0.8 and kasten.intersects(Rect2(g["x"] - 62, g["y"] - 5, 124, 10)):
					return "herd"
			"tomate":
				var m := Vector2(tomate_x(g, zeit), g["y"] - 32.0)
				var nah := Vector2(clampf(m.x, kasten.position.x, kasten.end.x), clampf(m.y, kasten.position.y, kasten.end.y))
				if nah.distance_to(m) < 28.0:
					return "tomate"
	return ""


# ---------- Bauen ----------

func _mische(liste: Array) -> void:
	for i in range(liste.size() - 1, 0, -1):
		var j := _z.randi_range(0, i)
		var merk = liste[i]
		liste[i] = liste[j]
		liste[j] = merk


func _boden(breite: float) -> void:
	platten.append({"r": Rect2(_x, _y, breite, 900.0), "art": "boden"})
	_x += breite


func _platte(x: float, y: float, breite: float, art: String) -> void:
	platten.append({"r": Rect2(x, y, breite, 24.0), "art": art})


func _sternbogen(x: float, y: float, breite: float, anzahl: int, hoch: float) -> void:
	for i in anzahl:
		var t := (i + 0.5) / anzahl
		sterne.append(Vector2(x + breite * t, y - hoch * sin(PI * t)))


# Ruhiges Stück zwischen zwei Abschnitten. Hier liegen Überraschungen.
func _verbinde(n: int) -> void:
	var breite := _z.randf_range(200.0, 320.0)
	if n % 2 == 0:
		kisten.append(Vector2(_x + breite / 2.0, _y - 78.0))
	elif _z.randf() < 0.6:
		_sternbogen(_x + 20, _y - 45, breite - 40, 4, 0.0)
	_boden(breite)


func _bau_loch() -> void:
	for i in _z.randi_range(1, 3):
		var weit := _z.randf_range(120.0, 190.0 + 8.0 * runde)
		_sternbogen(_x, _y - 60, weit, 3, 95)
		_x += weit
		_boden(_z.randf_range(170.0, 280.0))


func _bau_stufen() -> void:
	for i in _z.randi_range(3, 4):
		var schritt := _z.randf_range(50.0, 100.0)
		if _y - schritt < 380.0 or (_y + schritt < 600.0 and _z.randf() < 0.4):
			_y += schritt
		else:
			_y -= schritt
		_y = clampf(_y, 380.0, 610.0)
		if _z.randf() < 0.5:
			_sternbogen(_x + 30, _y - 45, 120, 2, 0)
		_boden(_z.randf_range(150.0, 230.0))


func _bau_bretter() -> void:
	var hoehe := _y
	for i in _z.randi_range(3, 4):
		_x += _z.randf_range(90.0, 145.0)
		hoehe = clampf(hoehe + _z.randf_range(-75.0, 75.0), 390.0, 610.0)
		_platte(_x, hoehe, 160.0, "brett")
		_sternbogen(_x + 20, hoehe - 45, 120, 2, 0)
		_x += 160.0
	_x += 100.0


func _bau_kekse() -> void:
	for i in _z.randi_range(4, 6):
		_x += _z.randf_range(55.0, 95.0)
		_platte(_x, _y + _z.randf_range(-25.0, 25.0), 105.0, "keks")
		if i % 2 == 0:
			sterne.append(Vector2(_x + 52, _y - 75))
		_x += 105.0
	_x += 70.0


func _bau_gabeln() -> void:
	var anzahl := _z.randi_range(2, 3)
	var periode := _z.randf_range(1.9, 2.5)
	for i in anzahl:
		gefahren.append({"art": "gabel", "x": _x + 130.0 + i * 210.0, "y": _y, "periode": periode, "phase": i * 0.5})
		sterne.append(Vector2(_x + 130.0 + i * 210.0, _y - 120))
	_boden(130.0 + anzahl * 210.0)


func _bau_herd() -> void:
	var anzahl := _z.randi_range(2, 3)
	for i in anzahl:
		gefahren.append({"art": "herd", "x": _x + 140.0 + i * 220.0, "y": _y, "periode": 2.8, "phase": (i % 2) * 1.4})
	_boden(100.0 + anzahl * 220.0)


func _bau_tomate() -> void:
	var breite := _z.randf_range(520.0, 700.0)
	gefahren.append({"art": "tomate", "x": _x + 90.0, "weite": breite - 180.0, "y": _y,
		"tempo": 150.0 + 20.0 * runde, "phase": _z.randf_range(0.0, 2.0)})
	_sternbogen(_x + 100, _y - 70, breite - 200, 5, 60)
	_boden(breite)


func _bau_fahrstuhl() -> void:
	for i in 2:
		var weite := 85.0
		_x += 90.0 + weite
		platten.append({"r": Rect2(_x, _y - 10.0, 175.0, 24.0), "art": "fahr",
			"weg": Vector2(weite, 0) if i == 0 else Vector2(0, 70), "tempo": 1.5, "phase": _z.randf_range(0, TAU)})
		_sternbogen(_x + 20, _y - 110, 135, 3, 0)
		_x += 175.0 + (weite if i == 0 else 0.0)
	_x += 90.0


func _bau_toaster() -> void:
	_y = maxf(_y, 520.0)
	federn.append(Vector2(_x + 200.0, _y))
	_sternbogen(_x + 200, _y - 230, 150, 3, 60)
	_boden(290.0)
	_y -= 215.0
	_boden(320.0)
	_y += 175.0


# Zwei Wege: unten Gabeln, oben ein Regal voller Sterne
func _bau_regal() -> void:
	var breite := 760.0
	_y = maxf(_y, 500.0)
	_platte(_x + 90, _y - 115, 130, "brett")
	_platte(_x + 270, _y - 215, 400, "brett")
	_sternbogen(_x + 290, _y - 258, 360, 6, 0)
	for i in 2:
		gefahren.append({"art": "gabel", "x": _x + 340.0 + i * 220.0, "y": _y, "periode": 2.2, "phase": i * 0.9})
	_boden(breite)


func _sortiere_in_zellen() -> void:
	for nr in platten.size():
		var r: Rect2 = platten[nr]["r"]
		var rand := 60.0
		if platten[nr]["art"] == "fahr":
			rand += absf(platten[nr]["weg"].x)
		for z in range(int(floor((r.position.x - rand) / ZELLE)), int(floor((r.end.x + rand) / ZELLE)) + 1):
			if not _zellen.has(z):
				_zellen[z] = []
			_zellen[z].append(nr)
