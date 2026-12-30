extends RefCounted
# DIE STOFFMUSTER: kleine Bilder, die sich ohne Naht wiederholen. Rot, Grün und Blau stehen für die drei Farben, die man wählt.
# (Rot = Grundfarbe, Grün = zweite Farbe, Blau = dritte Farbe)

const G := 256
const NAMEN := {"streifen": "Streifen", "nadel": "Nadelstreifen", "punkte": "Punkte", "tartan": "Schottenkaro", "vichy": "Vichy-Karo", "hahnentritt": "Hahnentritt",
	"blumen": "Blüten", "leo": "Leopard", "zebra": "Zebra", "deco": "Art déco", "sterne": "Sterne", "spitze": "Spitze"}

static var _fertig := {}


static func bild(name: String) -> ImageTexture:
	if not _fertig.has(name):
		var b := Image.create(G, G, true, Image.FORMAT_RGB8)
		var orte := _streu(name)
		for y in G:
			for x in G:
				b.set_pixel(x, y, _punkt(name, Vector2(x + 0.5, y + 0.5) / G, orte))
		b.generate_mipmaps()
		_fertig[name] = ImageTexture.create_from_image(b)
	return _fertig[name]


# Feste Orte für Blüten und Flecken, gut verteilt
static func _streu(name: String) -> Array:
	var z := RandomNumberGenerator.new()
	z.seed = hash(name)
	var orte := []
	var anzahl: int = {"blumen": 9, "leo": 26, "sterne": 14, "spitze": 5}.get(name, 0)
	var versuche := 0
	while orte.size() < anzahl and versuche < 4000:
		versuche += 1
		var p := Vector2(z.randf(), z.randf())
		var nah := false
		for o in orte:
			if _nah(p, o[0]).length() < {"blumen": 0.25, "leo": 0.145, "sterne": 0.2, "spitze": 0.36}[name]:
				nah = true
		if not nah:
			orte.append([p, z.randf_range(0.0, TAU), z.randf_range(0.75, 1.15), z.randi() % 3])
	return orte


# Kürzester Weg, auch über den Rand hinweg (damit das Muster nahtlos ist)
static func _nah(p: Vector2, o: Vector2) -> Vector2:
	var d := p - o
	return Vector2(fposmod(d.x + 0.5, 1.0) - 0.5, fposmod(d.y + 0.5, 1.0) - 0.5)


static func _k(d: float) -> float:   # weiche Kante
	return clampf(0.5 - d * G * 0.75, 0.0, 1.0)


static func _mix(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, clampf(t, 0.0, 1.0))


static func _bluete(q: Vector2, dreh: float, r: float, blaetter: int) -> float:   # Abstand zum Rand einer Blüte
	var w := q.angle() + dreh
	return q.length() - r * (0.66 + 0.34 * absf(cos(w * blaetter / 2.0)))


static func _punkt(name: String, p: Vector2, orte: Array) -> Color:
	var a := Color(1, 0, 0)
	var b := Color(0, 1, 0)
	var c := Color(0, 0, 1)
	match name:
		"streifen":
			return _mix(a, b, _k(absf(fposmod(p.y * 2.0, 1.0) - 0.5) / 2.0 - 0.105))
		"nadel":
			return _mix(a, b, _k(absf(fposmod(p.x * 5.0, 1.0) - 0.5) / 5.0 - 0.006))
		"punkte":
			return _mix(a, b, _k(minf(_nah(p, Vector2(0.25, 0.25)).length(), _nah(p, Vector2(0.75, 0.75)).length()) - 0.125))
		"vichy":
			var x := fposmod(p.x * 4.0, 1.0) < 0.5
			var y := fposmod(p.y * 4.0, 1.0) < 0.5
			return b if x and y else (_mix(a, b, 0.5) if x or y else a)
		"tartan":
			var f := a
			for q in [p.x, p.y]:
				var s := _k(absf(q - 0.32) - 0.13) * 0.62 + _k(absf(q - 0.78) - 0.05) * 0.62
				f = _mix(f, b, s)
			for q in [p.x, p.y]:
				f = _mix(f, c, _k(minf(absf(q - 0.32), minf(absf(q - 0.60), absf(q - 0.965))) - 0.008) * 0.8)
			return f
		"hahnentritt":
			var q := Vector2(fposmod(p.x * 1.0, 1.0), fposmod(p.y * 1.0, 1.0)) * 4.0
			var i := int(q.x)
			var j := int(q.y)
			var r := Vector2(q.x - i, q.y - j)
			var an := false
			if i < 2 and j < 2:
				an = true
			elif i >= 2 and j < 2:
				an = fposmod(q.x + q.y, 2.0) < 1.0 and true
			elif i < 2 and j >= 2:
				an = fposmod(q.x + q.y, 2.0) < 1.0
			return b if an else a
		"blumen":
			var f := a
			for o in orte:
				var d := _nah(p, o[0])
				var gr: float = 0.092 * o[2]
				for n in 2:   # Blätter
					var e := d.rotated(-o[1] - n * 2.3) - Vector2(gr * 1.15, 0)
					f = _mix(f, c, _k((e / Vector2(1.0, 0.42)).length() * 0.6 - gr * 0.36))
				f = _mix(f, b, _k(_bluete(d, o[1], gr, 5)))
				f = _mix(f, _mix(a, b, 0.55), _k(_bluete(d, o[1] + 0.6, gr * 0.62, 5)) * 0.65)
				f = _mix(f, b, _k(_bluete(d, o[1], gr * 0.40, 5)))
				f = _mix(f, c, _k(d.length() - gr * 0.13))
			return f
		"leo":
			var f := a
			for o in orte:
				var d := _nah(p, o[0]).rotated(o[1]) / Vector2(1.15, 0.9)
				var w := d.angle()
				var r: float = 0.050 * o[2] * (1.0 + 0.16 * sin(w * 3.0 + o[1]))
				var ring := absf(d.length() - r) - 0.0165 * (0.75 + 0.5 * sin(w * 2.0 + o[1] * 3.0))
				f = _mix(f, c, _k(d.length() - r))
				f = _mix(f, b, _k(ring) if sin(w * 1.5 + o[1] * 2.0) > -0.72 else 0.0)
			return f
		"zebra":
			var v := sin(TAU * (p.y * 4.0) + 1.7 * sin(TAU * p.x + 0.5) + 0.9 * sin(TAU * (p.x * 2.0 + p.y)))
			return _mix(a, b, clampf(v * 7.0 + 0.5, 0.0, 1.0))
		"deco":   # Fächer übereinander
			var f := a
			for n in 2:
				var q := Vector2(fposmod(p.x * 2.0 + n * 0.5, 1.0) - 0.5, fposmod(p.y * 4.0 + n, 2.0))
				if q.y < 1.0 or n == 1:
					var d := Vector2(q.x, (q.y - 1.0) * 0.5).length()
					if q.y <= 1.0 and d < 0.5:
						f = a
						for r in [0.48, 0.36, 0.24, 0.12]:
							f = _mix(f, b if r != 0.24 else c, _k((absf(d - r) - 0.022) / 2.0))
			return f
		"sterne":
			var f := a
			for o in orte:
				var d := _nah(p, o[0])
				var w := fposmod(d.angle() + o[1], TAU / 5.0) - TAU / 10.0
				f = _mix(f, b if o[3] < 2 else c, _k(d.length() * (0.62 + 0.62 * absf(w)) - 0.026 * o[2]))
			return f
		"spitze":   # nur Rot zählt: Blüte oder Netz
			var s := 0.0
			for o in orte:
				var d := _nah(p, o[0])
				var gr: float = 0.155 * o[2]
				s = maxf(s, _k(absf(_bluete(d, o[1], gr, 6)) - 0.010))
				s = maxf(s, _k(_bluete(d, o[1], gr * 0.74, 6)) * 0.86)
				s = minf(s, 1.0 - _k(absf(_bluete(d, o[1], gr * 0.46, 6)) - 0.008) * 0.8)
				for n in 3:
					var e := d.rotated(-o[1] - n * TAU / 3.0) - Vector2(gr * 1.32, 0)
					s = maxf(s, _k((e / Vector2(1.0, 0.5)).length() * 0.7 - gr * 0.22))
			return Color(s, 0, 0)
	return a
