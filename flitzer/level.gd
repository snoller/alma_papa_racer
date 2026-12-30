extends RefCounted
# DIE LEVEL: Welcher Gegner kommt wann, wie fliegt er, und wo sind Wände?
# Alles hier hängt nur von der Level-Uhr ab. Darum sehen alle Mitspieler dieselben Gegner an derselben Stelle,
# ohne dass ihre Positionen übers Netz geschickt werden müssen.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
#  hp = wie viele Treffer, punkte, r = Trefferkreis, schuss = alle wie viel Sekunden er schießt (0 = nie)
# ================================================================
const GEGNER := {
	"faecher": {"hp": 1, "punkte": 100, "r": 24.0, "schuss": 0.0},
	"pfeil": {"hp": 1, "punkte": 120, "r": 24.0, "schuss": 2.6},
	"qualle": {"hp": 3, "punkte": 200, "r": 30.0, "schuss": 3.2},
	"kugel": {"hp": 5, "punkte": 300, "r": 34.0, "schuss": 2.8},
	"stein": {"hp": 4, "punkte": 150, "r": 38.0, "schuss": 0.0},
	"brocken": {"hp": 1, "punkte": 60, "r": 19.0, "schuss": 0.0},
	"geschuetz": {"hp": 2, "punkte": 200, "r": 26.0, "schuss": 2.1},
	"kaefer": {"hp": 2, "punkte": 220, "r": 26.0, "schuss": 2.4},
	"luke": {"hp": 8, "punkte": 500, "r": 36.0, "schuss": 0.0},
	"motte": {"hp": 1, "punkte": 80, "r": 20.0, "schuss": 0.0},
	"zelle": {"hp": 2, "punkte": 30, "r": 25.0, "schuss": 0.0},
	"arm": {"hp": 9, "punkte": 600, "r": 26.0, "schuss": 0.0},
	"zwerg": {"hp": 16, "punkte": 900, "r": 50.0, "schuss": 2.3},
	"tor": {"hp": 0, "punkte": 0, "r": 0.0, "schuss": 0.0},          # unzerstörbar
	"riegel": {"hp": 7, "punkte": 300, "r": 24.0, "schuss": 0.0},   # schützt den Kern vom Boss
	"tentakel": {"hp": 42, "punkte": 1200, "r": 30.0, "schuss": 0.0},
	"boss1": {"hp": 42, "punkte": 10000, "r": 34.0, "schuss": 0.0},
	"boss2": {"hp": 190, "punkte": 15000, "r": 52.0, "schuss": 0.0},
	"boss3": {"hp": 175, "punkte": 25000, "r": 40.0, "schuss": 0.0},
}
const NAMEN := ["Das Trümmerfeld", "Im Bauch des Wals", "Die Kern-Festung"]
const SPRUECHE := ["Irgendwo da vorne schwimmt der Weltraumwal.", "Iiih, alles wabbelt! Nichts anfassen!", "Letzte Station. Schaltet den Meisterkern ab!"]
const BOSS_NAMEN := ["Krabbenkern", "Grummelkloß", "Meisterkern"]
const TEMPO := 110.0             # so schnell zieht die Landschaft vorbei
# ================================================================

const RECHTS := 1520.0           # hier tauchen Gegner auf (außerhalb vom Bild)

var nr := 0                      # 0, 1, 2
var stufe := 0                   # nach dem dritten Level geht es von vorne los, aber schwerer
var hart := 1.0                  # auf "Leicht" halten dicke Gegner weniger aus
var gegner := {}                 # id -> {"id", "art", "t", ...}
var reihe := []                  # dieselben, nach Zeit sortiert
var boss := -1                   # id vom Boss-Kern
var boss_zeit := 0.0
var _id := 0
var _gruppe := 0
var _wuerfel := RandomNumberGenerator.new()
var _wand := []                  # [Weg, Decke, Boden] Stützpunkte
var _tempo := []                 # [ab wann, wie schnell]


func _init(level := 0, runde := 0) -> void:
	nr = level
	stufe = runde
	_wuerfel.seed = 4711 + level * 97 + runde * 1009
	_tempo = [[0.0, TEMPO]]
	match nr:
		0:
			_level_1()
		1:
			_level_2()
		_:
			_level_3()
	reihe = gegner.values()
	reihe.sort_custom(func(a, b): return a["t"] < b["t"])


# =================================================================
#  LANDSCHAFT
# =================================================================

# Wie weit ist die Landschaft zur Zeit t gescrollt?
func weg(t: float) -> float:
	t = minf(t, boss_zeit)
	var w := 0.0
	for i in _tempo.size():
		var ab: float = _tempo[i][0]
		var bis: float = _tempo[i + 1][0] if i + 1 < _tempo.size() else INF
		if t > ab:
			w += (minf(t, bis) - ab) * _tempo[i][1]
	return w


# Wann ist die Stelle wx am rechten Bildrand?
func _wann(wx: float) -> float:
	var t := 0.0
	while weg(t) + RECHTS < wx and t < boss_zeit:
		t += 0.1
	return t


# Decke und Boden an der Stelle wx (Vector2(decke, boden)). Im Walbauch atmen die Wände
func wand(wx: float, t: float) -> Vector2:
	var s := wx / 32.0
	var i := floori(s)
	var w := _spalte(i).lerp(_spalte(i + 1), s - i)
	if nr == 1:
		var a := sin(wx * 0.006 + t * 1.5) * 15.0
		if w.x > -90.0:
			w.x += a
		if w.y < 810.0:
			w.y += a * 0.9
	return w


var _spalten := {}

func _spalte(i: int) -> Vector2:
	if not _spalten.has(i):
		_spalten[i] = _wand_fest(i * 32.0)
	return _spalten[i]


func _wand_fest(wx: float) -> Vector2:
	var a: Array = _wand[0]
	var b: Array = _wand[-1]
	for i in _wand.size() - 1:
		if wx >= _wand[i][0] and wx < _wand[i + 1][0]:
			a = _wand[i]
			b = _wand[i + 1]
			break
	if wx >= _wand[-1][0]:
		a = b
	var u := smoothstep(0.0, 1.0, clampf((wx - a[0]) / maxf(b[0] - a[0], 1.0), 0.0, 1.0)) if a != b else 0.0
	var decke := lerpf(a[1], b[1], u)
	var boden := lerpf(a[2], b[2], u)
	var rau := 0.0
	match nr:
		0:
			rau = (sin(wx * 0.013) + sin(wx * 0.031 + 1.7) * 0.6 + sin(wx * 0.083) * 0.25) * 17.0
		1:
			rau = sin(wx * 0.017) * 13.0 + sin(wx * 0.041 + 0.6) * 6.0
	if decke > -90.0:
		decke += rau
	if boden < 810.0:
		boden += rau * 0.9
	return Vector2(decke, boden)


# =================================================================
#  GEGNER HINSTELLEN (Werkzeuge für die Level weiter unten)
# =================================================================

func _dazu(art: String, t: float, mehr := {}) -> int:
	_id += 1
	var e := {"id": _id, "art": art, "t": t, "y": 360.0, "gruppe": 0, "kapsel": false}
	e.merge(mehr, true)
	gegner[_id] = e
	return _id


# Eine Staffel: Wer alle abschießt, bekommt eine Kapsel
func _staffel(t: float, art: String, wie: String, y: float, anzahl := 5, abstand := 0.32, tempo := 260.0) -> void:
	_gruppe += 1
	for i in anzahl + (1 if stufe > 0 else 0):
		_dazu(art, t + i * abstand, {"y": y, "bahn": wie, "tempo": tempo, "gruppe": _gruppe})


# Etwas, das am Boden (oder an der Decke) steht
func _steht(art: String, wx: float, oben := false, mehr := {}) -> int:
	var e := {"wx": wx, "oben": oben}
	e.merge(mehr, true)
	return _dazu(art, _wann(wx), e)


# Eine Luke, aus der immer wieder Motten kommen
func _luke(wx: float, oben: bool, anzahl := 6) -> void:
	var l := _steht("luke", wx, oben, {"kapsel": true})
	for i in anzahl:
		_dazu("motte", gegner[l]["t"] + 1.6 + i * 0.55, {"aus": l, "bahn": "luke", "tempo": 230.0})


func _boss(t: float, art: String) -> void:
	boss_zeit = t
	boss = _dazu(art, t, {"y": 360.0})


# =================================================================
#  LEVEL 1: Das Trümmerfeld
# =================================================================

func _level_1() -> void:
	boss_zeit = 78.0
	_wand = [[0, -100, 820], [2900, -100, 820], [3400, -100, 640], [4300, 90, 610], [5200, 150, 560], [5900, 110, 620], [6500, -100, 650], [7000, -100, 820],
		[7900, -100, 820], [8300, -100, 640], [9400, -100, 630], [9800, -100, 820], [12000, -100, 820]]
	_staffel(2.0, "faecher", "welle", 200)
	_staffel(5.0, "faecher", "welle", 520)
	_staffel(8.0, "pfeil", "bogen", 130, 4)
	for i in 6:
		_dazu("stein", 10.0 + i * 0.9, {"y": _wuerfel.randf_range(90, 630), "bahn": "gerade", "tempo": _wuerfel.randf_range(130, 210), "kapsel": i in [1, 4]})
	_staffel(15.0, "faecher", "welle", 360, 6)
	_staffel(18.5, "pfeil", "bogen", 590, 4)
	# über die Mondoberfläche
	for wx in [3700, 4000, 4700, 5050, 5500]:
		_steht("geschuetz", wx, false, {"kapsel": wx in [3700, 4000, 5050]})
	for wx in [4550, 5250, 5750]:
		_steht("geschuetz", wx, true, {"kapsel": wx in [4550, 5250]})
	_luke(4350, false)
	_luke(5350, true)
	for i in 4:
		_steht("kaefer", 4900.0 + i * 260.0, i % 2 == 1, {"laeuft": 60.0, "kapsel": i % 2 == 0})
	_staffel(27.0, "faecher", "welle", 300, 5)
	_staffel(37.0, "faecher", "sturz", 380, 5)
	_dazu("kugel", 41.0, {"y": 300.0, "bahn": "kommt", "tempo": 200.0, "kapsel": true})
	# Asteroidensturm
	for i in 22 + stufe * 6:
		_dazu("stein" if i % 3 else "brocken", 50.0 + i * (0.46 if stufe == 0 else 0.36), {"y": _wuerfel.randf_range(40, 680), "bahn": "gerade", "tempo": _wuerfel.randf_range(190, 330), "kapsel": i % 6 == 3})
	# Vulkane spucken Brocken
	for v in [8750, 9250]:
		var vulkan := _steht("vulkan", v, false)
		for i in 26:
			_dazu("brocken", gegner[vulkan]["t"] + 3.2 + i * 0.26, {"aus": vulkan, "bahn": "vulkan", "vx": _wuerfel.randf_range(-190, 190), "vy": _wuerfel.randf_range(-760, -520)})
	_staffel(67.0, "pfeil", "bogen", 160, 5)
	_staffel(72.0, "faecher", "welle", 260, 6)
	for i in 2:   # Verpflegung vor dem Boss
		_dazu("kugel", 73.5 + i, {"y": 250.0 + i * 220.0, "bahn": "kommt", "tempo": 240.0, "kapsel": true})
	_boss(78.0, "boss1")
	for i in 4:   # vier Riegel vor dem Kern
		_dazu("riegel", 78.0, {"teil": boss, "dx": -150.0 + i * 30.0, "dy": 0.0, "lage": 3 - i})


# =================================================================
#  LEVEL 2: Im Bauch des Wals
# =================================================================

func _level_2() -> void:
	boss_zeit = 80.0
	_wand = [[0, -100, 820], [1300, -100, 820], [1900, 60, 660], [2700, 130, 560], [3500, 60, 620], [4200, 190, 590], [4900, 90, 500], [5600, 170, 610], [6300, 70, 640],
		[7100, 210, 580], [7800, 80, 520], [8500, 120, 640], [9300, 60, 670], [9900, 20, 700], [12500, 20, 700]]
	_staffel(1.5, "qualle", "welle", 250, 3, 0.9, 150)
	_staffel(5.0, "motte", "welle", 480, 6)
	_staffel(9.0, "faecher", "bogen", 200, 5)
	# Zellwände: durchschießen!
	for block in [[3150, 5], [4550, 6], [6650, 6], [8150, 7]]:
		var mitte := wand(block[0], 0.0)
		for x in 2 + stufe:
			for y in block[1] + 5:
				var hoch: float = mitte.x + 20.0 + y * 46.0
				if hoch < mitte.y - 14.0:
					_dazu("zelle", _wann(block[0] + x * 46.0), {"wx": block[0] + x * 46.0, "hoch": hoch, "kapsel": x == 0 and y == 4})
	for wx in [2500, 3700, 5300, 5900, 7400, 8800]:
		_steht("arm", wx, int(wx / 100.0) % 2 == 1, {"kapsel": wx in [3700, 7400]})
	for wx in [2900, 4100, 6100, 6950, 7950]:
		_steht("geschuetz", wx, int(wx / 50.0) % 2 == 0, {"kapsel": wx == 6100})
	_staffel(20.0, "qualle", "welle", 340, 4, 0.8, 160)
	_dazu("kugel", 26.0, {"y": 330.0, "bahn": "kommt", "tempo": 190.0, "kapsel": true})
	_staffel(32.0, "motte", "sturz", 330, 7, 0.25)
	_staffel(38.0, "faecher", "welle", 380, 6)
	_dazu("kugel", 44.0, {"y": 260.0, "bahn": "kommt", "tempo": 190.0})
	_dazu("kugel", 45.0, {"y": 470.0, "bahn": "kommt", "tempo": 190.0, "kapsel": true})
	_staffel(51.0, "qualle", "welle", 330, 5, 0.7, 170)
	_staffel(58.0, "motte", "bogen", 260, 8, 0.24)
	_staffel(65.0, "pfeil", "bogen", 480, 5)
	_staffel(71.0, "faecher", "welle", 360, 7)
	_boss(80.0, "boss2")
	for i in 2:
		_dazu("tentakel", 80.0, {"teil": boss, "seite": -1.0 if i == 0 else 1.0})


# =================================================================
#  LEVEL 3: Die Kern-Festung
# =================================================================

func _level_3() -> void:
	boss_zeit = 82.0
	_tempo = [[0.0, TEMPO], [52.0, 330.0], [68.0, TEMPO]]   # mittendrin geht es rasend schnell durch einen Tunnel
	_wand = [[0, -100, 820], [1500, -100, 820], [1700, 70, 650], [2600, 70, 650], [2700, 150, 570], [3500, 150, 570], [3600, 60, 660], [4700, 60, 660], [4800, 170, 550], [5500, 170, 550], [5600, 60, 660], [6900, 60, 660]]
	# Der Tunnel: Zickzack
	var x := 7400.0
	var mitte := 360.0
	while x < 11900.0:
		_wand.append([x, mitte - 170.0, mitte + 170.0])
		_wand.append([x + 260.0, mitte - 170.0, mitte + 170.0])
		mitte = clampf(mitte + (_wuerfel.randf_range(90, 170) if _wuerfel.randf() < 0.5 else _wuerfel.randf_range(-170, -90)), 215.0, 505.0)
		x += 560.0
	_wand += [[12400, 40, 680], [16000, 40, 680]]
	_staffel(1.5, "pfeil", "bogen", 150, 5)
	_staffel(4.0, "pfeil", "bogen", 570, 5)
	_staffel(8.0, "faecher", "welle", 360, 7)
	for i in 6:   # die Zwergen-Statuen
		_steht("zwerg", 2150.0 + i * 560.0, i % 3 == 1, {"kapsel": i % 2 == 0})
	for wx in [2450, 3000, 3300, 4100, 5000, 5300, 6000]:
		_steht("geschuetz", wx, int(wx / 50.0) % 2 == 0, {"kapsel": wx == 5000})
	_luke(3900, true, 7)
	_luke(5800, false, 7)
	for wx in [3150, 4450, 5150, 6250, 6500]:
		_steht("tor", wx, false, {"takt": _wuerfel.randf_range(0.0, 2.6)})
	_staffel(24.0, "faecher", "sturz", 360, 6)
	_dazu("kugel", 34.0, {"y": 360.0, "bahn": "kommt", "tempo": 220.0, "kapsel": true})
	_staffel(39.0, "pfeil", "welle", 330, 5, 0.4, 280)
	_staffel(46.0, "faecher", "welle", 360, 6)
	_staffel(70.0, "faecher", "welle", 360, 6)
	_dazu("kugel", 73.0, {"y": 220.0, "bahn": "kommt", "tempo": 230.0, "kapsel": true})
	_dazu("kugel", 74.0, {"y": 500.0, "bahn": "kommt", "tempo": 230.0, "kapsel": true})
	_boss(82.0, "boss3")
	for i in 6:   # sechs Riegel kreisen um den Kern
		_dazu("riegel", 82.0, {"teil": boss, "winkel": i * TAU / 6.0})


# =================================================================
#  WO IST ER GERADE?
# =================================================================

# Position zur Level-Zeit t. INF = noch nicht da
func ort(e: Dictionary, t: float) -> Vector2:
	var dt: float = t - e["t"]
	if dt < 0.0:
		return Vector2(INF, INF)
	if e.has("teil"):
		return _teil_ort(e, gegner[e["teil"]], t, dt)
	if e.has("hoch"):   # Zelle: hängt an der Landschaft
		return Vector2(e["wx"] - weg(t), e["hoch"] + sin(t * 1.5 + e["hoch"]) * 3.0)
	if e.has("wx"):
		var wx: float = e["wx"] - e.get("laeuft", 0.0) * dt
		var w := wand(wx, t)
		var tief: float = {"zwerg": 46.0, "vulkan": 0.0, "tor": 0.0, "arm": 0.0}.get(e["art"], 18.0)
		if e["art"] == "arm":
			return arm_punkt(e, t, 1.0)
		return Vector2(wx - weg(t), w.x + tief if e["oben"] else w.y - tief)
	if e["art"].begins_with("boss"):
		return boss_ort(dt)
	if e.has("aus"):
		var woher := ort(gegner[e["aus"]], e["t"])
		if e["bahn"] == "vulkan":
			return woher + Vector2((e["vx"] - TEMPO) * dt, -150.0 + e["vy"] * dt + 330.0 * dt * dt)
		var hin := 1.0 if gegner[e["aus"]]["oben"] else -1.0   # Motten steigen erst auf und fliegen dann nach links
		return woher + Vector2(-TEMPO * minf(dt, 0.7) - e["tempo"] * maxf(dt - 0.7, 0.0), hin * minf(dt, 0.7) * 260.0 + sin(maxf(dt - 0.7, 0.0) * 5.0) * 46.0)
	var x: float = RECHTS - e["tempo"] * dt
	var y: float = e["y"]
	match e["bahn"]:
		"welle":
			y += sin(dt * 2.3) * 85.0
		"bogen":   # fliegt bis zur Mitte, macht eine Kurve und haut wieder ab
			var s: float = e["tempo"] * 1.35 * dt
			var hin := 1.0 if y < 360.0 else -1.0
			var gerade := 900.0
			var r := 120.0
			if s < gerade:
				return Vector2(RECHTS - s, y)
			var w := (s - gerade) / r
			if w < PI:
				return Vector2(RECHTS - gerade - sin(w) * r, y + hin * (1.0 - cos(w)) * r)
			return Vector2(RECHTS - gerade + (s - gerade - PI * r), y + hin * 2.0 * r)
		"sturz":   # kommt in der Mitte und fächert auf
			y += sin(e["id"] * 2.1) * 260.0 * smoothstep(0.6, 2.2, dt)
		"kommt":   # bleibt eine Weile stehen und schießt, dann verschwindet er nach links
			x = RECHTS - e["tempo"] * minf(dt, 2.1) - 26.0 * maxf(minf(dt, 9.0) - 2.1, 0.0) - 260.0 * maxf(dt - 9.0, 0.0)
			y += sin(dt * 1.2) * 60.0
	return Vector2(x, y)


# Fangarm: u = 0 an der Wand, 1 an der Spitze
func arm_punkt(e: Dictionary, t: float, u: float) -> Vector2:
	var wx: float = e["wx"]
	var w := wand(wx, t)
	var hin := 1.0 if e["oben"] else -1.0
	var lang := 210.0 * smoothstep(0.0, 1.5, t - e["t"] - 1.5)
	var biegung := sin(t * 1.7 + wx) * 0.9 * u
	return Vector2(wx - weg(t) + sin(biegung) * lang * u, (w.x if e["oben"] else w.y) + hin * cos(biegung) * lang * u)


func boss_ort(dt: float) -> Vector2:
	var x := lerpf(1650.0, [985.0, 1040.0, 960.0][nr], smoothstep(0.0, 3.0, dt))
	var u := maxf(dt - 3.0, 0.0)
	match nr:
		0:
			return Vector2(x, 360.0 + sin(u * 0.75) * 165.0)
		1:
			return Vector2(x + sin(u * 0.5) * 30.0, 360.0 + sin(u * 0.6) * 70.0)
		_:
			return Vector2(x + sin(u * 0.43) * 90.0, 360.0 + sin(u * 0.7) * 140.0)


func _teil_ort(e: Dictionary, b: Dictionary, t: float, dt: float) -> Vector2:
	var o := ort(b, t)
	if e.has("winkel"):
		var w: float = e["winkel"] + dt * 1.1
		return o + Vector2.from_angle(w) * (118.0 + 26.0 * sin(dt * 0.8))
	if e.has("seite"):
		return tentakel_punkt(e, t, 1.0)
	return o + Vector2(e["dx"], e["dy"])


func tentakel_punkt(e: Dictionary, t: float, u: float) -> Vector2:
	var dt: float = t - e["t"]
	var o := ort(gegner[e["teil"]], t)
	var s: float = e["seite"]
	var w := PI + s * (0.75 + 0.4 * sin(dt * 1.1 + s)) * (1.0 - u * 0.35) + sin(dt * 1.6 + u * 2.6 + s) * 0.35
	return o + Vector2(-40.0, s * 90.0) + Vector2.from_angle(w) * 400.0 * u * smoothstep(2.0, 4.0, dt)


# Ist das Laser-Tor gerade an?
static func tor_an(e: Dictionary, t: float) -> bool:
	return fposmod(t + e["takt"], 2.6) > 1.35


# Das Auge vom Grummelkloß: nur wenn es offen ist, kann man ihm wehtun
static func auge_offen(dt: float) -> float:
	return smoothstep(0.0, 0.4, sin(dt * 1.05) + 0.25)


func hp_von(e: Dictionary, leute: int) -> float:
	var hp: float = GEGNER.get(e["art"], {"hp": 0.0})["hp"]
	if hp > 3.0:
		hp *= (1.0 + 0.65 * (leute - 1)) * (1.0 + 0.25 * stufe) * hart
	return hp


# So lange muss man sich um ihn kümmern
func vorbei(e: Dictionary, t: float) -> bool:
	if e.has("teil") or e["art"].begins_with("boss"):
		return false
	var o := ort(e, t)
	return t - e["t"] > 1.0 and (o.x < -260.0 or o.x > 1700.0 or o.y > 1000.0) or t - e["t"] > 40.0
