extends Node3D
# DIE LANDSCHAFT in 3D: Straße, Hügel, Bäume, Häuser, Himmel. Jede Strecke hat ihr eigenes Aussehen.
# 20 Einheiten auf der Strecke sind hier ein Meter.

const Bau := preload("res://bau.gd")
const M := 0.05

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const AUSSEHEN := {
	"wiese": {"boden": Color("6cc04a"), "boden2": Color("58a83c"), "strasse": Color("5c5f6c"), "himmel": Color("3f9be8"), "horizont": Color("cfeaff"),
		"sonne": Color("fff4dc"), "hell": 0.95, "umgebung": 0.5, "baeume": 210, "huegel": 7.0},
	"strand": {"boden": Color("f2d698"), "boden2": Color("e6c27c"), "strasse": Color("726a74"), "himmel": Color("ff8a5c"), "horizont": Color("ffe0a0"),
		"sonne": Color("ffd0a0"), "hell": 0.9, "umgebung": 0.55, "baeume": 110, "huegel": 3.5},
	"winter": {"boden": Color("dfeaf8"), "boden2": Color("bcd0ec"), "strasse": Color("4c5670"), "himmel": Color("0f1638"), "horizont": Color("4a5aa0"),
		"sonne": Color("a8c0ff"), "hell": 0.5, "umgebung": 0.75, "baeume": 230, "huegel": 9.0},
}
# ================================================================

var sonne: DirectionalLight3D
var kisten := []        # die schwebenden Überraschungen (Node3D), Reihenfolge wie in strecke.kisten
var schweber := []      # Ballons und Wolken: [Knoten, Ausgangsort, Tempo]
var _strecke
var _schoen := true
var _w: Dictionary
var _z := RandomNumberGenerator.new()
var _uhr := 0.0


static func ort(p: Vector2, hoch := 0.0) -> Vector3:
	return Vector3(p.x * M, hoch, p.y * M)


# schoen = mit echten Schatten (nur wenn das Gerät schnell genug ist)
func baue(strecke, schoen: bool) -> void:
	_strecke = strecke
	_schoen = schoen
	_w = AUSSEHEN[strecke.aussehen]
	_z.seed = 7 + strecke.nr
	_himmel(schoen)
	_boden()
	_strasse()
	_banden()
	_start()
	_felder_und_kisten()
	_pflanzen()
	_besonderes()
	_ferne()


func _process(delta: float) -> void:
	_uhr += delta
	for i in kisten.size():
		kisten[i].rotation.y = _uhr * 1.7 + i
		kisten[i].position.y = 1.15 + sin(_uhr * 2.4 + i) * 0.16
	for s in schweber:
		s[0].position = s[1] + Vector3(sin(_uhr * s[2]) * 6.0, sin(_uhr * s[2] * 2.3) * 0.8, cos(_uhr * s[2]) * 4.0)


func _himmel(schoen: bool) -> void:
	var u := Environment.new()
	var himmel := ProceduralSkyMaterial.new()
	himmel.sky_top_color = _w["himmel"]
	himmel.sky_horizon_color = _w["horizont"]
	himmel.ground_horizon_color = _w["horizont"]
	himmel.ground_bottom_color = _w["boden2"]
	himmel.sun_angle_max = 12.0
	var h := Sky.new()
	h.sky_material = himmel
	h.radiance_size = Sky.RADIANCE_SIZE_32
	u.background_mode = Environment.BG_SKY
	u.sky = h
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = _w["horizont"].lerp(Color.WHITE, 0.45)
	u.ambient_light_energy = _w["umgebung"]
	u.fog_enabled = true
	u.fog_light_color = _w["horizont"]
	u.fog_density = 0.0032
	u.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = u
	add_child(we)
	sonne = DirectionalLight3D.new()
	sonne.light_color = _w["sonne"]
	sonne.light_energy = _w["hell"]
	sonne.rotation = Vector3(-0.85 if _strecke.aussehen != "strand" else -0.45, 0.7, 0)
	sonne.shadow_enabled = schoen
	sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sonne.directional_shadow_max_distance = 70.0
	sonne.shadow_blur = 1.5
	add_child(sonne)


# Wie weit ein Ort von der Straßenmitte weg ist (grob, dafür schnell)
func _abstand(p: Vector2) -> float:
	var kleinster := INF
	for i in range(0, _strecke.mitte.size(), 4):
		kleinster = minf(kleinster, p.distance_squared_to(_strecke.mitte[i]))
	return sqrt(kleinster)


func _hoehe(p: Vector2, abstand: float) -> float:
	var frei := smoothstep(_strecke.breite / 2.0 + _strecke.rand + 40.0, 1100.0, abstand)
	if _strecke.aussehen == "strand" and p.y > _strecke.groesse.y - 60.0:
		return -1.2 * smoothstep(_strecke.groesse.y - 60.0, _strecke.groesse.y + 300.0, p.y)   # hier fängt das Meer an
	return frei * _w["huegel"] * (0.55 + 0.45 * sin(p.x * 0.0041 + 1.3) * cos(p.y * 0.0052 + 0.4))


func _boden() -> void:
	var b = Bau.new()
	var feld := 88.0
	var von := -1500.0
	var nx := int((_strecke.groesse.x + 3000.0) / feld)
	var ny := int((_strecke.groesse.y + 3000.0) / feld)
	var hoehen := []
	for y in ny + 1:
		var reihe := PackedFloat32Array()
		for x in nx + 1:
			var p := Vector2(von + x * feld, von + y * feld)
			reihe.append(_hoehe(p, _abstand(p)))
		hoehen.append(reihe)
	for y in ny:
		for x in nx:
			var e := []
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				e.append(ort(Vector2(von + (x + d.x) * feld, von + (y + d.y) * feld), hoehen[y + d.y][x + d.x]))
			var farbe: Color = _w["boden"].lerp(_w["boden2"], _z.randf())
			b.dreieck(e[0], e[1], e[2], farbe, Vector3.UP)
			b.dreieck(e[0], e[2], e[3], farbe.lerp(_w["boden2"], 0.18), Vector3.UP)
	var n: MeshInstance3D = Bau.knoten(b.fertig(), self)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Ein Streifen entlang der Strecke, von "links" bis "rechts" neben der Mitte
func _streifen(b, i: int, links: float, rechts: float, hoch: float, farbe: Color) -> void:
	var n: int = _strecke.mitte.size()
	var j := (i + 1) % n
	var qi: Vector2 = -_strecke.richtung[i].orthogonal()
	var qj: Vector2 = -_strecke.richtung[j].orthogonal()
	b.viereck(ort(_strecke.mitte[i] + qi * links, hoch), ort(_strecke.mitte[i] + qi * rechts, hoch),
		ort(_strecke.mitte[j] + qj * rechts, hoch), ort(_strecke.mitte[j] + qj * links, hoch), farbe, Vector3.UP)


func _strasse() -> void:
	var b = Bau.new()
	var h: float = _strecke.breite / 2.0
	var weiss := Color("fbfbff")
	var rot := Color("e8402f") if _strecke.aussehen != "winter" else Color("2f6fe0")
	for i in _strecke.mitte.size():
		var fleck: float = _z.randf_range(-0.035, 0.035)
		var grau: Color = _w["strasse"].lightened(fleck) if fleck > 0.0 else _w["strasse"].darkened(-fleck)
		_streifen(b, i, -h - 40.0, -h - 14.0, 0.022, _w["boden2"].darkened(0.14))   # Übergang ins Gras
		_streifen(b, i, h + 14.0, h + 40.0, 0.022, _w["boden2"].darkened(0.14))
		_streifen(b, i, -h, h, 0.05, grau)
		_streifen(b, i, -h * 0.42, -h * 0.2, 0.054, grau.darkened(0.1))   # Reifenspuren
		_streifen(b, i, h * 0.2, h * 0.42, 0.054, grau.darkened(0.1))
		var farbe := weiss if int(i / 2.0) % 2 == 0 else rot
		_streifen(b, i, -h - 14.0, -h, 0.08, farbe)
		_streifen(b, i, h, h + 14.0, 0.08, farbe)
		if i % 4 < 2:
			_streifen(b, i, -3.0, 3.0, 0.058, Color(weiss, 1.0))
	var n: MeshInstance3D = Bau.knoten(b.fertig(), self)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Reifenstapel und bunte Bretter am Rand (nur wo keine andere Straße im Weg ist)
func _banden() -> void:
	var reifen = Bau.new()
	for k in 3:
		for lage in 2:
			reifen.saeule(Vector3((k - 1) * 0.95, lage * 0.36, 0), 0.46, 0.46, 0.34, Color("2c2a34") if (k + lage) % 2 else Color("f2f2f6"), 9)
	var brett = Bau.new()
	brett.kasten(Vector3(0, 0.62, 0), Vector3(4.4, 0.72, 0.16), Color("ffffff"))
	for k in 4:
		brett.kasten(Vector3(-1.65 + k * 1.1, 0.62, 0.0), Vector3(0.55, 0.74, 0.18), Color("e8402f") if _strecke.aussehen != "winter" else Color("2f6fe0"))
	for x in [-1.9, 1.9]:
		brett.saeule(Vector3(x, 0, 0.2), 0.09, 0.09, 1.05, Color("8a8f9c"), 6)
	var lagen_reifen := []
	var lagen_brett := []
	var weit: float = _strecke.breite / 2.0 + _strecke.rand + 26.0
	for i in range(0, _strecke.mitte.size(), 4):
		for s in [-1.0, 1.0]:
			var p: Vector2 = _strecke.mitte[i] - _strecke.richtung[i].orthogonal() * s * weit
			if _abstand(p) < weit - 30.0:
				continue
			var t := Transform3D(Basis(Vector3.UP, -_strecke.richtung[i].angle() + (PI if s < 0 else 0.0)), ort(p))
			var eng: bool = absf(_strecke.kurve[i]) > 0.28
			if eng:
				lagen_reifen.append(t)
			else:
				lagen_brett.append(t)
	Bau.viele(reifen.fertig(), lagen_reifen, self)
	Bau.viele(brett.fertig(), lagen_brett, self)


func _start() -> void:
	var b = Bau.new()
	var p: Vector2 = _strecke.mitte[0]
	b.lage(Transform3D(Basis(Vector3.UP, -_strecke.richtung[0].angle()), ort(p)))
	var h: float = _strecke.breite / 2.0 * M
	for r in 3:   # Schachbrett auf der Straße
		for k in 14:
			b.kasten(Vector3(-0.55 + r * 0.55, 0.07, -h + (k + 0.5) * h / 7.0), Vector3(0.55, 0.02, h / 7.0), Color.WHITE if (r + k) % 2 else Color("1c1a24"))
	for platz in 10:   # Startplätze
		var s: Dictionary = _strecke.startplatz(platz)
		var o := Transform3D(Basis(Vector3.UP, -_strecke.richtung[0].angle()), ort(p)).affine_inverse() * ort(s["p"])
		b.kasten(o + Vector3(2.1, 0.07, 0), Vector3(0.14, 0.02, 2.6), Color.WHITE)
		for d in [-1.3, 1.3]:
			b.kasten(o + Vector3(1.6, 0.07, d), Vector3(1.0, 0.02, 0.12), Color.WHITE)
	# Torbogen
	for s in [-1.0, 1.0]:
		b.saeule(Vector3(0, 0, s * (h + 1.6)), 0.42, 0.34, 6.4, Color("ff4f79"), 10)
		for k in 4:
			b.saeule(Vector3(0, 0.6 + k * 1.6, s * (h + 1.6)), 0.45, 0.45, 0.5, Color.WHITE, 10)
		b.kugel(Vector3(0, 6.7, s * (h + 1.6)), Vector3(0.6, 0.6, 0.6), Color("ffd21f"), 6, 10)
	b.kasten(Vector3(0, 6.0, 0), Vector3(0.5, 1.7, 2.0 * h + 3.2), Color("3b2a6a"))
	for k in 24:
		for r in 2:
			b.kasten(Vector3(0, 4.95 + r * 0.32, -h - 1.5 + (k + 0.5) * (2.0 * h + 3.0) / 24.0), Vector3(0.52, 0.32, (2.0 * h + 3.0) / 24.0), Color.WHITE if (r + k) % 2 else Color("1c1a24"))
	Bau.knoten(b.fertig(), self)
	for s in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "ZIEL" if s < 0.0 else _strecke.name
		l.font_size = 200
		l.pixel_size = 0.0075
		l.outline_size = 40
		l.modulate = Color("ffe45c")
		var r: float = -_strecke.richtung[0].angle()
		l.transform = Transform3D(Basis(Vector3.UP, r + (PI / 2.0 if s > 0.0 else -PI / 2.0)), ort(p) + Basis(Vector3.UP, r) * Vector3(s * 0.32, 6.25, 0))
		add_child(l)
	_tribuene()


# Zuschauer am Start
func _tribuene() -> void:
	var b = Bau.new()
	var r: Vector2 = _strecke.richtung[0]
	var mitte: Vector2 = _strecke.mitte[8] + r.orthogonal() * (_strecke.breite / 2.0 + _strecke.rand + 190.0)
	if _abstand(mitte) < _strecke.breite / 2.0 + _strecke.rand + 60.0:
		return
	b.lage(Transform3D(Basis(Vector3.UP, -r.angle()), ort(mitte)))
	for stufe in 5:
		b.kasten(Vector3(0, 0.35 + stufe * 0.6, -stufe * 1.1), Vector3(20, 0.7 + stufe * 1.2, 1.1), Color("d8dce8").darkened(stufe * 0.04))
		for k in 19:
			if _z.randf() < 0.86:
				var o := Vector3(-9.2 + k * 1.02, 0.7 + stufe * 1.2, -stufe * 1.1 - 0.05)
				var hemd := Color.from_hsv(_z.randf(), 0.65, 0.95)
				b.kasten(o + Vector3(0, 0.32, 0), Vector3(0.5, 0.64, 0.36), hemd)
				b.kugel(o + Vector3(0, 0.86, 0), Vector3(0.23, 0.25, 0.23), [Color("f6cfa6"), Color("8d5a3b"), Color("c98c5e"), Color("5e3a26")][_z.randi() % 4], 4, 6)
				if _z.randf() < 0.3:   # jubelt
					for d in [-0.32, 0.32]:
						b.kasten(o + Vector3(d, 0.85, 0), Vector3(0.12, 0.7, 0.12), hemd.darkened(0.1))
	for k in 5:
		b.kasten(Vector3(-9.5 + k * 4.75, 4.6, -5.3), Vector3(0.25, 9.2, 0.25), Color("5a6078"))
	b.kasten(Vector3(0, 9.1, -2.4), Vector3(21, 0.25, 7.0), Color("ff4f79"), Basis(Vector3.RIGHT, 0.12))
	Bau.knoten(b.fertig(), self)


func _felder_und_kisten() -> void:
	var b = Bau.new()
	for f in _strecke.felder:
		b.lage(Transform3D(Basis(Vector3.UP, -f["winkel"]), ort(f["p"])))
		b.kasten(Vector3(0, 0.07, 0), Vector3(8.0, 0.03, 6.4), Color("ff7a1f"))
		for k in 4:   # Pfeile auf dem Boden
			var x := -3.4 + k * 1.9
			for s in [-1.0, 1.0]:
				b.viereck(Vector3(x, 0.1, s * 2.7), Vector3(x + 0.8, 0.1, s * 2.7), Vector3(x + 2.0, 0.1, 0), Vector3(x + 1.2, 0.1, 0), Color("fff27a"), Vector3.UP)
	var n: MeshInstance3D = Bau.knoten(b.fertig(), self)
	n.material_override = Bau.stoff(true)
	var kiste = Bau.new()
	kiste.kasten(Vector3.ZERO, Vector3(1.35, 1.35, 1.35), Color("a35cff"))
	for a in [-0.66, 0.66]:   # helle Kanten
		for c in [-0.66, 0.66]:
			kiste.kasten(Vector3(0, a, c), Vector3(1.46, 0.14, 0.14), Color("ffe45c"))
			kiste.kasten(Vector3(a, 0, c), Vector3(0.14, 1.46, 0.14), Color("ffe45c"))
			kiste.kasten(Vector3(a, c, 0), Vector3(0.14, 0.14, 1.46), Color("ffe45c"))
	var modell: ArrayMesh = kiste.fertig()
	for p in _strecke.kisten:
		var k := Node3D.new()
		k.position = ort(p, 1.15)
		add_child(k)
		Bau.knoten(modell, k)
		for i in 2:
			var l := Label3D.new()
			l.text = "?"
			l.font_size = 150
			l.pixel_size = 0.0085
			l.outline_size = 30
			l.rotation.y = i * PI
			l.position = Vector3(0, 0.02, 0.7 if i == 0 else -0.7)
			k.add_child(l)
		kisten.append(k)


# ---------- Pflanzen ----------

func _laubbaum(saat: int) -> ArrayMesh:
	var b = Bau.new()
	b.saeule(Vector3.ZERO, 0.42, 0.26, 2.6, Color("7a5230"), 7)
	var g := Color("3f9a3a") if saat % 2 else Color("5ab03c")
	b.kugel(Vector3(0, 4.1, 0), Vector3(2.2, 2.0, 2.2), g, 5, 8, 0.14, saat)
	b.kugel(Vector3(1.1, 3.3, 0.6), Vector3(1.3, 1.1, 1.3), g.darkened(0.1), 4, 7, 0.14, saat + 1)
	b.kugel(Vector3(-0.9, 5.4, -0.3), Vector3(1.3, 1.2, 1.3), g.lightened(0.1), 4, 7, 0.14, saat + 2)
	return b.fertig()


func _tanne(schnee: bool) -> ArrayMesh:
	var b = Bau.new()
	b.saeule(Vector3.ZERO, 0.34, 0.28, 1.2, Color("5a3a24"), 7)
	for i in 4:
		var y := 0.9 + i * 1.35
		var r := 2.2 - i * 0.48
		b.saeule(Vector3(0, y, 0), r, 0.12, 1.9, Color("22604a").lightened(i * 0.04) if schnee else Color("2f7a3c"), 8)
		if schnee:
			b.saeule(Vector3(0, y + 0.85, 0), r * 0.56, 0.0, 1.12, Color("f4f8ff"), 8)
	return b.fertig()


func _palme(saat: int) -> ArrayMesh:
	var b = Bau.new()
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var krumm := z.randf_range(0.18, 0.4)
	var p := Vector3.ZERO
	for i in 7:   # Stamm aus Ringen, leicht gebogen
		b.saeule(p, 0.34 - i * 0.02, 0.27 - i * 0.02, 0.95, Color("a8783f") if i % 2 else Color("8f6232"), 7)
		p += Vector3(krumm * i * 0.2, 0.9, 0)
	for i in 8:   # Wedel
		var a := TAU * i / 8.0 + z.randf() * 0.3
		var r := Vector3(cos(a), 0, sin(a))
		var q := Vector3(-r.z, 0, r.x) * 0.42
		var g := Color("3fa048") if i % 2 else Color("57b850")
		var m := p + r * 1.7 + Vector3(0, 0.55, 0)
		var e := p + r * 3.3 + Vector3(0, -0.7, 0)
		b.viereck(p - q * 0.4, p + q * 0.4, m + q, m - q, g, Vector3.UP)
		b.dreieck(m - q, m + q, e, g.darkened(0.08), Vector3.UP)
		b.viereck(p - q * 0.4 - Vector3(0, 0.05, 0), p + q * 0.4 - Vector3(0, 0.05, 0), m + q - Vector3(0, 0.05, 0), m - q - Vector3(0, 0.05, 0), g.darkened(0.3), Vector3.DOWN)
		b.dreieck(m - q - Vector3(0, 0.05, 0), m + q - Vector3(0, 0.05, 0), e - Vector3(0, 0.05, 0), g.darkened(0.35), Vector3.DOWN)
	for i in 3:
		b.kugel(p + Vector3(cos(i * 2.1) * 0.3, -0.2, sin(i * 2.1) * 0.3), Vector3(0.24, 0.24, 0.24), Color("6a4022"), 4, 6)
	return b.fertig()


func _pflanzen() -> void:
	var sorten := []
	match _strecke.aussehen:
		"wiese":
			sorten = [_laubbaum(1), _laubbaum(2), _tanne(false)]
		"strand":
			sorten = [_palme(1), _palme(5), _palme(9)]
		"winter":
			sorten = [_tanne(true), _tanne(true)]
	var lagen := []
	for s in sorten:
		lagen.append([])
	var steine := []
	var kleines := []   # Blumen, Muscheln, Schneehaufen
	var weit: float = _strecke.breite / 2.0 + _strecke.rand + 95.0
	var versuche := 0
	var baeume := 0
	var wie_viele: int = _w["baeume"] if _schoen else int(_w["baeume"] * 0.55)   # auf dem Handy weniger
	while versuche < 2600 and baeume < wie_viele:
		versuche += 1
		var p := Vector2(_z.randf_range(-700, _strecke.groesse.x + 700), _z.randf_range(-700, _strecke.groesse.y + (700 if _strecke.aussehen != "strand" else -120)))
		var d := _abstand(p)
		if d < weit:
			continue
		var g := _z.randf_range(0.75, 1.45)
		lagen[baeume % sorten.size()].append(Transform3D(Basis(Vector3.UP, _z.randf() * TAU).scaled(Vector3(g, g * _z.randf_range(0.9, 1.15), g)), ort(p, _hoehe(p, d) - 0.1)))
		baeume += 1
		if baeume % 5 == 0:
			var q := p + Vector2(_z.randf_range(-90, 90), _z.randf_range(-90, 90))
			if _abstand(q) > weit - 40.0:
				steine.append(Transform3D(Basis(Vector3.UP, _z.randf() * TAU).scaled(Vector3.ONE * _z.randf_range(0.5, 1.6)), ort(q, _hoehe(q, _abstand(q)))))
	for i in sorten.size():
		Bau.viele(sorten[i], lagen[i], self)
	var stein = Bau.new()
	stein.kugel(Vector3(0, 0.3, 0), Vector3(1.0, 0.7, 0.85), Color("9a9aa8") if _strecke.aussehen != "strand" else Color("c8a070"), 4, 7, 0.22, 3)
	if _strecke.aussehen == "winter":
		stein.kugel(Vector3(0, 0.75, 0), Vector3(0.75, 0.3, 0.65), Color("f6faff"), 3, 7, 0.1, 4)
	Bau.viele(stein.fertig(), steine, self)
	# Kleinkram direkt neben der Straße, damit man das Tempo spürt
	var klein = Bau.new()
	match _strecke.aussehen:
		"wiese":
			for k in 5:
				var o := Vector3(cos(k * 1.3) * 0.5, 0, sin(k * 2.1) * 0.5)
				klein.kasten(o + Vector3(0, 0.18, 0), Vector3(0.05, 0.36, 0.05), Color("3f8a2e"))
				klein.kugel(o + Vector3(0, 0.42, 0), Vector3(0.17, 0.1, 0.17), [Color("ff5f8f"), Color("ffe45c"), Color.WHITE, Color("b07aff"), Color("ff8a3a")][k], 3, 6)
		"strand":
			klein.kugel(Vector3(0, 0.05, 0), Vector3(0.4, 0.2, 0.32), Color("ffb8a0"), 4, 8)
			klein.kugel(Vector3(0.8, 0.02, 0.4), Vector3(0.2, 0.12, 0.2), Color("fff0dc"), 3, 6)
		"winter":
			klein.kugel(Vector3(0, 0, 0), Vector3(1.0, 0.45, 0.8), Color("f8fbff"), 4, 8, 0.1, 2)
	for i in range(0, _strecke.mitte.size(), 2):
		for s in [-1.0, 1.0]:
			if _z.randf() < 0.5:
				var p: Vector2 = _strecke.mitte[i] - _strecke.richtung[i].orthogonal() * s * _z.randf_range(_strecke.breite / 2.0 + 55.0, _strecke.breite / 2.0 + _strecke.rand - 15.0)
				if _abstand(p) > _strecke.breite / 2.0 + 40.0:
					kleines.append(Transform3D(Basis(Vector3.UP, _z.randf() * TAU).scaled(Vector3.ONE * _z.randf_range(0.8, 1.5)), ort(p)))
	Bau.viele(klein.fertig(), kleines, self, false)


# Ein freier Platz in der Landschaft (für Häuser und so)
func _platz(mindestens: float) -> Vector2:
	for versuch in 300:
		var p := Vector2(_z.randf_range(150, _strecke.groesse.x - 150), _z.randf_range(150, _strecke.groesse.y - 150))
		if _abstand(p) > _strecke.breite / 2.0 + _strecke.rand + mindestens:
			return p
	return Vector2(-400, _z.randf_range(200, 1800))


func _besonderes() -> void:
	match _strecke.aussehen:
		"wiese":
			for i in 3:
				_bauernhaus(_platz(210.0), [Color("d8463a"), Color("f0c060"), Color("6aa0d8")][i])
			_windmuehle(_platz(170.0))
			for i in 9:
				_kuh(_platz(90.0))
			for i in 3:
				_ballon(i)
		"strand":
			_meer()
			_leuchtturm(_platz(150.0))
			for i in 14:
				_schirm(_platz(70.0))
			for i in 2:
				_ballon(i)
		"winter":
			for i in 4:
				_huette(_platz(170.0))
			for i in 8:
				_schneemann(_platz(70.0))
			_laternen()
			_schnee_und_sterne()


func _setze(b, p: Vector2, dreh := -1.0) -> void:
	Bau.knoten(b.fertig(), self, ort(p, _hoehe(p, _abstand(p)))).rotation.y = dreh if dreh >= 0.0 else _z.randf() * TAU


func _bauernhaus(p: Vector2, farbe: Color) -> void:
	var b = Bau.new()
	b.kasten(Vector3(0, 1.8, 0), Vector3(7, 3.6, 5), farbe)
	b.lage(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 3.6, 0)))
	b.profil([Vector2(-3.0, 0), Vector2(3.0, 0), Vector2(0, 2.7)], 7.7, Color("8a4a34"))
	b.lage()
	b.kasten(Vector3(0, 1.1, 2.55), Vector3(1.3, 2.2, 0.12), Color("fff4e0"))
	for x in [-2.2, 2.2]:
		b.kasten(Vector3(x, 2.0, 2.55), Vector3(1.2, 1.2, 0.12), Color("bfe8ff"))
		b.kasten(Vector3(x, 2.0, 2.6), Vector3(0.1, 1.2, 0.12), Color.WHITE)
	b.kasten(Vector3(2.2, 5.6, 0.6), Vector3(0.8, 1.8, 0.8), Color("b86a50"))
	_setze(b, p)


func _windmuehle(p: Vector2) -> void:
	var b = Bau.new()
	b.saeule(Vector3.ZERO, 2.6, 1.6, 8.0, Color("fff4e4"), 10)
	b.saeule(Vector3(0, 8, 0), 2.0, 0.0, 2.2, Color("c8463a"), 10)
	b.kasten(Vector3(0, 1.2, 2.5), Vector3(1.4, 2.4, 0.4), Color("8a5a34"))
	_setze(b, p, 0.4)
	var f = Bau.new()
	for i in 4:
		var d := Basis(Vector3.BACK, i * PI / 2.0)
		f.kasten(d * Vector3(0, 3.0, 0), Vector3(0.22, 6.0, 0.15), Color("8a5a34"), d)
		f.kasten(d * Vector3(0.65, 3.6, 0), Vector3(1.1, 4.2, 0.06), Color("fffaf0"), d)
	var n: MeshInstance3D = Bau.knoten(f.fertig(), self, ort(p, _hoehe(p, _abstand(p)) + 7.4) + Basis(Vector3.UP, 0.4) * Vector3(0, 0, 2.3))
	n.rotation.y = 0.4
	create_tween().set_loops().tween_method(func(w): n.rotation = Vector3(0, 0.4, w), 0.0, TAU, 9.0)


func _kuh(p: Vector2) -> void:
	var b = Bau.new()
	b.kasten(Vector3(0, 1.0, 0), Vector3(1.7, 0.85, 0.8), Color("fbfaf6"))
	b.kasten(Vector3(0.3, 1.2, 0.05), Vector3(0.6, 0.5, 0.78), Color("33292a"))
	b.kasten(Vector3(-0.55, 0.95, -0.05), Vector3(0.45, 0.5, 0.78), Color("33292a"))
	for x in [-0.6, 0.6]:
		for z in [-0.26, 0.26]:
			b.kasten(Vector3(x, 0.3, z), Vector3(0.18, 0.62, 0.18), Color("fbfaf6"))
	b.kasten(Vector3(1.1, 1.45, 0), Vector3(0.55, 0.5, 0.48), Color("fbfaf6"))
	b.kasten(Vector3(1.4, 1.35, 0), Vector3(0.2, 0.28, 0.42), Color("ffb0b8"))
	for z in [-0.32, 0.32]:
		b.kasten(Vector3(1.0, 1.72, z), Vector3(0.14, 0.12, 0.26), Color("33292a"))
	_setze(b, p)


func _ballon(i: int) -> void:
	var b = Bau.new()
	var farben := [Color("ff4f79"), Color("ffc21f"), Color("3f8cff")]
	b.kugel(Vector3(0, 6, 0), Vector3(3.6, 4.1, 3.6), farben[i % 3], 8, 12)
	b.saeule(Vector3(0, 1.3, 0), 0.8, 2.1, 1.6, Color.WHITE, 12)
	b.kasten(Vector3(0, 0, 0), Vector3(1.4, 1.0, 1.4), Color("a8703c"))
	for d in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(-0.6, 0.6), Vector2(0.6, 0.6)]:
		b.kasten(Vector3(d.x, 0.95, d.y), Vector3(0.05, 1.1, 0.05), Color("5a3a22"))
	var o := ort(Vector2(_z.randf_range(500, _strecke.groesse.x - 500), _z.randf_range(200, _strecke.groesse.y - 500)), 15.0 + i * 5.0)
	schweber.append([Bau.knoten(b.fertig(), self, o), o, 0.11 + i * 0.03])


func _meer() -> void:
	var flaeche := MeshInstance3D.new()
	var platte := PlaneMesh.new()
	platte.size = Vector2(700, 300)
	var wasser := StandardMaterial3D.new()
	wasser.albedo_color = Color("2f9fc8")
	wasser.roughness = 0.15
	wasser.metallic = 0.35
	platte.material = wasser
	flaeche.mesh = platte
	flaeche.position = Vector3(_strecke.groesse.x * M / 2.0, -0.55, _strecke.groesse.y * M + 153.0)
	add_child(flaeche)
	for i in 5:   # Segelboote
		var b = Bau.new()
		b.profil([Vector2(-2.2, 0.8), Vector2(-1.7, 0), Vector2(1.6, 0), Vector2(2.7, 0.9)], 1.5, Color("fffaf0") if i % 2 else Color("e8503a"))
		b.saeule(Vector3(0.2, 0.7, 0), 0.08, 0.06, 5.2, Color("7a5230"), 6)
		b.dreieck(Vector3(0.1, 1.2, 0), Vector3(-2.0, 1.2, 0), Vector3(0.1, 5.6, 0), [Color("ffc21f"), Color("ff5f8f"), Color("5fd0ff")][i % 3], Vector3.BACK)
		b.dreieck(Vector3(0.1, 1.2, -0.02), Vector3(-2.0, 1.2, -0.02), Vector3(0.1, 5.6, -0.02), [Color("ffc21f"), Color("ff5f8f"), Color("5fd0ff")][i % 3], Vector3.FORWARD)
		b.dreieck(Vector3(0.4, 1.2, 0), Vector3(1.9, 1.2, 0), Vector3(0.4, 5.0, 0), Color.WHITE, Vector3.BACK)
		b.dreieck(Vector3(0.4, 1.2, -0.02), Vector3(1.9, 1.2, -0.02), Vector3(0.4, 5.0, -0.02), Color.WHITE, Vector3.FORWARD)
		var o := Vector3(20.0 + i * 42.0, -0.5, _strecke.groesse.y * M + 22.0 + (i % 3) * 14.0)
		schweber.append([Bau.knoten(b.fertig(), self, o), o, 0.2 + i * 0.02])


func _leuchtturm(p: Vector2) -> void:
	var b = Bau.new()
	for i in 6:
		b.saeule(Vector3(0, i * 2.0, 0), 2.1 - i * 0.18, 1.92 - i * 0.18, 2.0, Color.WHITE if i % 2 else Color("e8402f"), 12)
	b.saeule(Vector3(0, 12, 0), 1.7, 1.7, 0.4, Color("33303f"), 12)
	b.saeule(Vector3(0, 12.4, 0), 0.9, 0.9, 1.6, Color("fff6b0"), 10)
	b.saeule(Vector3(0, 14, 0), 1.3, 0.0, 1.4, Color("e8402f"), 10)
	_setze(b, p)


func _schirm(p: Vector2) -> void:
	var b = Bau.new()
	var farbe := Color.from_hsv(_z.randf(), 0.7, 1.0)
	b.saeule(Vector3.ZERO, 0.06, 0.06, 2.4, Color("fff4e0"), 6)
	for i in 8:
		var a := TAU * i / 8.0
		var c := TAU * (i + 1) / 8.0
		b.dreieck(Vector3(0, 2.7, 0), Vector3(cos(a) * 1.8, 2.05, sin(a) * 1.8), Vector3(cos(c) * 1.8, 2.05, sin(c) * 1.8), farbe if i % 2 else Color.WHITE, Vector3.UP)
		b.dreieck(Vector3(0, 2.66, 0), Vector3(cos(a) * 1.8, 2.03, sin(a) * 1.8), Vector3(cos(c) * 1.8, 2.03, sin(c) * 1.8), farbe.darkened(0.3), Vector3.DOWN)
	b.kasten(Vector3(1.6, 0.12, 0), Vector3(2.0, 0.1, 0.9), farbe.lightened(0.3))
	_setze(b, p)


func _huette(p: Vector2) -> void:
	var b = Bau.new()
	for i in 6:   # Blockhaus
		b.kasten(Vector3(0, 0.3 + i * 0.55, 0), Vector3(6.2, 0.5, 4.6), Color("8a5a34") if i % 2 else Color("9a683e"))
	b.lage(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 3.3, 0)))
	b.profil([Vector2(-3.0, 0), Vector2(3.0, 0), Vector2(0, 2.9)], 7.2, Color("f4f8ff"))
	b.lage()
	b.kasten(Vector3(0, 1.1, 2.35), Vector3(1.2, 2.2, 0.12), Color("5a3a22"))
	for x in [-1.9, 1.9]:
		b.kasten(Vector3(x, 1.8, 2.35), Vector3(1.1, 1.0, 0.1), Color("ffd860"))
	b.kasten(Vector3(1.9, 5.2, 0), Vector3(0.8, 1.9, 0.8), Color("7a7f90"))
	_setze(b, p)


func _schneemann(p: Vector2) -> void:
	var b = Bau.new()
	var w := Color("fafcff")
	b.kugel(Vector3(0, 0.7, 0), Vector3(0.9, 0.8, 0.9), w, 6, 10)
	b.kugel(Vector3(0, 1.85, 0), Vector3(0.65, 0.6, 0.65), w, 6, 10)
	b.kugel(Vector3(0, 2.75, 0), Vector3(0.45, 0.43, 0.45), w, 6, 10)
	b.saeule(Vector3(0.4, 2.75, 0), 0.09, 0.0, 0.6, Color("ff8a1f"), 6, Basis(Vector3.BACK, -PI / 2.0))
	b.saeule(Vector3(0, 3.1, 0), 0.6, 0.6, 0.08, Color("23202e"), 10)
	b.saeule(Vector3(0, 3.15, 0), 0.38, 0.4, 0.6, Color("23202e"), 10)
	b.saeule(Vector3(0, 2.25, 0), 0.52, 0.52, 0.2, Color("e8402f"), 10)
	for z in [-0.17, 0.17]:
		b.kugel(Vector3(0.38, 2.88, z), Vector3(0.06, 0.06, 0.06), Color("1c1a24"), 3, 5)
	_setze(b, p)


# Laternen am Straßenrand. Der Lichtfleck auf dem Boden ist gemalt, das kostet kaum Kraft.
func _laternen() -> void:
	var b = Bau.new()
	b.saeule(Vector3.ZERO, 0.14, 0.1, 4.6, Color("33384c"), 7)
	b.kasten(Vector3(0, 4.6, 0.6), Vector3(0.12, 0.12, 1.3), Color("33384c"))
	b.kugel(Vector3(0, 4.35, 1.2), Vector3(0.36, 0.34, 0.36), Color("fff0a8"), 5, 8)
	var licht = Bau.new()
	for i in 16:
		var a := TAU * i / 16.0
		var c := TAU * (i + 1) / 16.0
		for r in 4:
			var r1 := 5.0 * r / 4.0
			var r2 := 5.0 * (r + 1) / 4.0
			licht.viereck(Vector3(cos(a) * r1, 0, sin(a) * r1), Vector3(cos(c) * r1, 0, sin(c) * r1), Vector3(cos(c) * r2, 0, sin(c) * r2), Vector3(cos(a) * r2, 0, sin(a) * r2), Color(1.0, 0.85, 0.5, 0.3 * (1.0 - r / 4.0)), Vector3.UP)
	var lagen := []
	var flecken := []
	for i in range(0, _strecke.mitte.size(), 18):
		var s := 1.0 if int(i / 18.0) % 2 else -1.0
		var q: Vector2 = -_strecke.richtung[i].orthogonal() * s
		var p: Vector2 = _strecke.mitte[i] + q * (_strecke.breite / 2.0 + 60.0)
		if _abstand(p) < _strecke.breite / 2.0 + 40.0:
			continue
		var t := Transform3D(Basis(Vector3.UP, -_strecke.richtung[i].angle() + (PI if s > 0.0 else 0.0)), ort(p))
		lagen.append(t)
		flecken.append(Transform3D(Basis.IDENTITY, t * Vector3(0, 0.12, 2.6)))
	Bau.viele(b.fertig(), lagen, self)
	var m: ArrayMesh = licht.fertig()
	m.surface_set_material(0, Bau.stoff(true, true))
	Bau.viele(m, flecken, self, false)


func _schnee_und_sterne() -> void:
	var b = Bau.new()
	for i in 160:
		var a := _z.randf() * TAU
		var h := _z.randf_range(0.15, 1.3)
		var o := Vector3(cos(a) * cos(h), sin(h), sin(a) * cos(h)) * 380.0
		b.kasten(o, Vector3.ONE * _z.randf_range(0.8, 2.0), Color("fffbe8"))
	b.kugel(Vector3(190, 190, -240), Vector3(20, 20, 20), Color("fff6d0"), 8, 14)   # Mond
	var n: MeshInstance3D = Bau.knoten(b.fertig(), self, Vector3(_strecke.groesse.x * M / 2.0, 0, _strecke.groesse.y * M / 2.0))
	var stoff: StandardMaterial3D = Bau.stoff(true).duplicate()
	stoff.disable_fog = true
	n.material_override = stoff
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Berge und Wolken ganz hinten
func _ferne() -> void:
	var b = Bau.new()
	var mitte := Vector3(_strecke.groesse.x * M / 2.0, 0, _strecke.groesse.y * M / 2.0)
	var farbe: Color = {"wiese": Color("7a9ac8"), "strand": Color("c88a90"), "winter": Color("5a6ca8")}[_strecke.aussehen]
	for i in 26:
		var a := TAU * i / 26.0 + _z.randf() * 0.15
		var r := _z.randf_range(215.0, 260.0)
		var o := mitte + Vector3(cos(a) * r, -4.0, sin(a) * r)
		if _strecke.aussehen == "strand" and sin(a) > 0.1:
			continue
		var h := _z.randf_range(30.0, 74.0) * (0.55 if _strecke.aussehen == "strand" else 1.0)
		b.saeule(o, h * 0.95, 0.0, h, farbe.darkened(_z.randf() * 0.15), 7)
		if h > 42.0:
			b.saeule(o + Vector3(0, h * 0.68, 0), h * 0.32, 0.0, h * 0.335, Color("f8fbff"), 7)
	Bau.knoten(b.fertig(), self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _strecke.aussehen == "winter":
		return
	for i in 9:
		var w = Bau.new()
		for k in 4:
			w.kugel(Vector3(k * 4.4 - 6.6, sin(k * 1.9) * 1.2, _z.randf_range(-1.5, 1.5)), Vector3(4.6, 2.7, 3.6) * _z.randf_range(0.8, 1.2), Color.WHITE if _strecke.aussehen == "wiese" else Color("ffd8c0"), 5, 8, 0.08, i * 5 + k)
		var a := TAU * i / 9.0
		var o := mitte + Vector3(cos(a) * _z.randf_range(60, 150), _z.randf_range(38, 60), sin(a) * _z.randf_range(60, 150))
		var n: MeshInstance3D = Bau.knoten(w.fertig(), self, o)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		schweber.append([n, o, 0.03 + i * 0.004])
