extends RefCounted
# DER 3D-BAUKASTEN: Kästen, Kugeln, Kegel und eigene Formen werden zu EINEM Modell zusammengesetzt.
# Ein Modell = ein Malbefehl, das ist wichtig für Handys. Farben stecken direkt in den Ecken.
#
#   var b = Bau.new()
#   b.kasten(Vector3(0, 1, 0), Vector3(2, 2, 2), Color.RED)
#   var modell := b.fertig()      # ein Mesh für MeshInstance3D

var _st := SurfaceTool.new()
var _lage := Transform3D.IDENTITY   # wird auf alles angewendet, was danach gebaut wird

static var _stoffe := {}


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func lage(t := Transform3D.IDENTITY) -> void:
	_lage = t


# aussen: ungefähr die Richtung, in die die Fläche zeigt
func dreieck(a: Vector3, b: Vector3, c: Vector3, farbe: Color, aussen: Vector3) -> void:
	a = _lage * a
	b = _lage * b
	c = _lage * c
	aussen = _lage.basis * aussen
	var n := (b - a).cross(c - a).normalized()
	if n.dot(aussen) < 0.0:
		n = -n
		var merk := b
		b = c
		c = merk
	for p in [a, c, b]:   # Godot möchte die Ecken im Uhrzeigersinn
		_st.set_color(farbe)
		_st.set_normal(n)
		_st.add_vertex(p)


func viereck(a: Vector3, b: Vector3, c: Vector3, d: Vector3, farbe: Color, aussen: Vector3) -> void:
	dreieck(a, b, c, farbe, aussen)
	dreieck(a, c, d, farbe, aussen)


func kasten(m: Vector3, g: Vector3, farbe: Color, drehung := Basis.IDENTITY) -> void:
	var h := g / 2.0
	for achse in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[achse] = s
			var u := Vector3.ZERO
			u[(achse + 1) % 3] = 1.0
			var w := Vector3.ZERO
			w[(achse + 2) % 3] = 1.0
			var o := m + drehung * (n * h)
			var du := drehung * (u * h)
			var dw := drehung * (w * h)
			viereck(o - du - dw, o + du - dw, o + du + dw, o - du + dw, farbe, drehung * n)


# Ein Umriss von der Seite (x nach vorne, y nach oben), in die Breite gezogen. Die Breite darf oben schmaler sein.
func profil(ecken: Array, breite: float, farbe: Color, breite_oben := -1.0) -> void:
	if breite_oben < 0.0:
		breite_oben = breite
	var p := PackedVector2Array(ecken)
	var tief := INF
	var hoch := -INF
	var schwer := Vector2.ZERO
	for e in p:
		tief = minf(tief, e.y)
		hoch = maxf(hoch, e.y)
		schwer += e / p.size()
	var z := func(e: Vector2) -> float: return lerpf(breite, breite_oben, (e.y - tief) / maxf(hoch - tief, 0.01)) / 2.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var mitte := (a + b) / 2.0 - schwer
		var quer := (b - a).orthogonal()
		if quer.dot(mitte) < 0.0:
			quer = -quer
		viereck(Vector3(a.x, a.y, -z.call(a)), Vector3(b.x, b.y, -z.call(b)), Vector3(b.x, b.y, z.call(b)), Vector3(a.x, a.y, z.call(a)), farbe, Vector3(quer.x, quer.y, 0))
	var teile := Geometry2D.triangulate_polygon(p)
	for i in range(0, teile.size(), 3):
		for s in [-1.0, 1.0]:
			var d := []
			for k in 3:
				var e := p[teile[i + k]]
				d.append(Vector3(e.x, e.y, z.call(e) * s))
			dreieck(d[0], d[1], d[2], farbe.darkened(0.06), Vector3(0, 0, s))


# Säule, Kegel oder Kegelstumpf (steht auf "fuss" und zeigt nach oben, wenn man ihn nicht dreht)
func saeule(fuss: Vector3, unten: float, oben: float, hoehe: float, farbe: Color, ecken := 8, drehung := Basis.IDENTITY) -> void:
	for i in ecken:
		var a := TAU * i / ecken
		var b := TAU * (i + 1) / ecken
		var va := Vector3(cos(a), 0, sin(a))
		var vb := Vector3(cos(b), 0, sin(b))
		var auf := Vector3(0, hoehe, 0)
		var aussen := drehung * (va + vb)
		if oben > 0.001:
			viereck(fuss + drehung * (va * unten), fuss + drehung * (vb * unten), fuss + drehung * (vb * oben + auf), fuss + drehung * (va * oben + auf), farbe, aussen)
			dreieck(fuss + drehung * auf, fuss + drehung * (va * oben + auf), fuss + drehung * (vb * oben + auf), farbe, drehung * Vector3.UP)
		else:
			dreieck(fuss + drehung * (va * unten), fuss + drehung * (vb * unten), fuss + drehung * auf, farbe, aussen + drehung * Vector3.UP * 0.3)
		dreieck(fuss, fuss + drehung * (va * unten), fuss + drehung * (vb * unten), farbe.darkened(0.2), drehung * Vector3.DOWN)


# Kantige Kugel. wirr > 0 macht sie unregelmäßig (für Büsche und Felsen)
func kugel(m: Vector3, r: Vector3, farbe: Color, ringe := 5, ecken := 8, wirr := 0.0, saat := 1) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var punkte := []
	for i in ringe + 1:
		var reihe := []
		var auf := PI * i / ringe
		for k in ecken:
			var um := TAU * (k + (i % 2) * 0.5) / ecken
			var p := Vector3(sin(auf) * cos(um), cos(auf), sin(auf) * sin(um)) * r
			reihe.append(m + p * (1.0 + z.randf_range(-wirr, wirr) if i > 0 and i < ringe else 1.0))
		punkte.append(reihe)
	for i in ringe:
		for k in ecken:
			var a: Vector3 = punkte[i][k]
			var b: Vector3 = punkte[i][(k + 1) % ecken]
			var c: Vector3 = punkte[i + 1][k]
			var d: Vector3 = punkte[i + 1][(k + 1) % ecken]
			var hell := farbe.lightened(0.08 * (1.0 - 2.0 * i / ringe)) if i * 2 < ringe else farbe.darkened(0.12 * (2.0 * i / ringe - 1.0))
			if i % 2 == 0:
				dreieck(a, b, c, hell, (a + b + c) / 3.0 - m)
				dreieck(b, c, d, hell, (b + c + d) / 3.0 - m)
			else:
				dreieck(a, b, d, hell, (a + b + d) / 3.0 - m)
				dreieck(a, c, d, hell, (a + c + d) / 3.0 - m)


func fertig() -> ArrayMesh:
	var m := _st.commit()
	m.surface_set_material(0, stoff())
	return m


# Das Material für alles aus dem Baukasten. leuchtet = nicht vom Licht abhängig
static func stoff(leuchtet := false, durchsichtig := false) -> StandardMaterial3D:
	var name := [leuchtet, durchsichtig]
	if not _stoffe.has(name):
		var s := StandardMaterial3D.new()
		s.vertex_color_use_as_albedo = true
		s.vertex_color_is_srgb = true
		s.roughness = 0.75
		if leuchtet:
			s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if durchsichtig:
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
		_stoffe[name] = s
	return _stoffe[name]


static func knoten(modell: Mesh, eltern: Node, ort := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = modell
	n.position = ort
	eltern.add_child(n)
	return n


# Viele gleiche Sachen auf einmal (Bäume, Reifen ...). lagen = Array von Transform3D
static func viele(modell: Mesh, lagen: Array, eltern: Node, schatten := true) -> void:
	if lagen.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = modell
	mm.instance_count = lagen.size()
	for i in lagen.size():
		mm.set_instance_transform(i, lagen[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(n)
