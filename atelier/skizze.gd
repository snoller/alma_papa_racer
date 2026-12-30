extends RefCounted
# TECHNISCHE ZEICHNUNGEN: So sieht ein Schnitt als feine Tuschezeichnung aus (für die Karten zum Auswählen)

const UI := preload("res://ui.gd")
const Entwurf := preload("res://entwurf.gd")


static func linie(c: CanvasItem, p: Array, farbe: Color, dick := 2.2) -> void:
	c.draw_polyline(PackedVector2Array(p), farbe, dick, true)


static func _weich(p: Array, n := 6) -> Array:   # Kurve durch Punkte
	var aus := []
	for i in p.size() - 1:
		var a: Vector2 = p[maxi(i - 1, 0)]
		var b: Vector2 = p[i]
		var c: Vector2 = p[i + 1]
		var d: Vector2 = p[mini(i + 2, p.size() - 1)]
		for k in n:
			aus.append(b.cubic_interpolate(c, a, d, k / float(n)))
	aus.append(p[-1])
	return aus


static func _spiegel(p: Array, m: Vector2) -> Array:
	return p.map(func(q): return Vector2(2.0 * m.x - q.x, q.y))


# Oberteil: m = Mitte der Taille, s = Größe
static func ober(c: CanvasItem, m: Vector2, s: float, art: String, tinte: Color, stoff: Color) -> void:
	var v := func(x: float, y: float) -> Vector2: return m + Vector2(x, -y) * s
	var seite := _weich([v.call(20.0, 0.0), v.call(23.0, 14.0), v.call(28.0, 34.0)])
	var oben := []   # rechter Rand vom Ausschnitt, von der Seite zur Mitte
	match art:
		"herz":
			oben = _weich([v.call(28.0, 34.0), v.call(24.0, 41.0), v.call(14.0, 47.0), v.call(5.0, 44.0), v.call(0.0, 37.0)])
		"traeger":
			oben = _weich([v.call(28.0, 34.0), v.call(22.0, 42.0), v.call(14.0, 45.0), v.call(0.0, 42.0)])
		"v":
			oben = _weich([v.call(28.0, 34.0), v.call(26.0, 46.0), v.call(29.0, 60.0)]) + [v.call(13.0, 66.0), v.call(0.0, 38.0)]
		"rund":
			oben = _weich([v.call(28.0, 34.0), v.call(26.0, 46.0), v.call(29.0, 60.0)]) + _weich([v.call(12.0, 66.0), v.call(9.0, 57.0), v.call(0.0, 54.0)])
		"boot":
			oben = _weich([v.call(28.0, 34.0), v.call(26.0, 46.0), v.call(29.0, 60.0)]) + [v.call(20.0, 63.0), v.call(0.0, 60.0)]
		"carmen":
			oben = _weich([v.call(28.0, 34.0), v.call(34.0, 40.0), v.call(33.0, 50.0), v.call(18.0, 51.0), v.call(0.0, 49.0)])
		"schulter":
			oben = [v.call(28.0, 34.0), v.call(28.0, 40.0), v.call(0.0, 50.0)]
		"neck":
			oben = _weich([v.call(28.0, 34.0), v.call(18.0, 48.0), v.call(9.0, 66.0)]) + [v.call(6.0, 67.0), v.call(0.0, 56.0)]
		"kragen":
			oben = _weich([v.call(28.0, 34.0), v.call(26.0, 46.0), v.call(29.0, 60.0)]) + [v.call(10.0, 66.0), v.call(9.0, 76.0), v.call(0.0, 75.0)]
	var rechts: Array = seite + oben
	var links := _spiegel(rechts, m)
	if art == "schulter":
		links = _spiegel(seite, m) + [v.call(-26.0, 46.0), v.call(-29.0, 60.0), v.call(-14.0, 65.0), v.call(0.0, 50.0)]
	links.reverse()
	var alles: Array = rechts + links
	c.draw_colored_polygon(PackedVector2Array(alles), stoff)
	linie(c, alles + [alles[0]], tinte)
	if art == "traeger":
		for d in [-1.0, 1.0]:
			linie(c, [v.call(d * 15.0, 45.0), v.call(d * 15.0, 66.0)], tinte, 2.6)
	for d in [-1.0, 1.0]:   # Abnäher
		linie(c, _weich([v.call(d * 11.0, 2.0), v.call(d * 12.0, 16.0), v.call(d * 13.0, 26.0)]), Color(tinte, 0.45), 1.4)


# Welche Schulter ist frei? frei: "", "links", "rechts", "beide". Darunter sieht man Hals und Schultern
static func schultern(c: CanvasItem, m: Vector2, s: float, frei: String, tinte: Color, stoff: Color) -> void:
	var v := func(x: float, y: float) -> Vector2: return m + Vector2(x, -y) * s
	for d in [-1.0, 1.0]:   # die Haut darunter
		linie(c, _weich([v.call(d * 6.5, 82.0), v.call(d * 6.5, 70.0), v.call(d * 14.0, 65.0), v.call(d * 29.0, 60.0), v.call(d * 35.0, 48.0), v.call(d * 37.0, 30.0)]), Color(tinte, 0.55), 1.6)
	var haelfte := func(d: float, offen: bool, mitte: float) -> Array:
		var p := _weich([v.call(d * 20.0, 6.0), v.call(d * 23.0, 18.0), v.call(d * 28.0, 34.0)])
		if offen:
			return p + [v.call(d * 29.0, 41.0), v.call(0.0, mitte)]
		return p + _weich([v.call(d * 26.0, 46.0), v.call(d * 29.0, 60.0)]) + _weich([v.call(d * 12.0, 66.0), v.call(d * 8.0, 58.0), v.call(0.0, mitte)])
	var mi := 54.0 if frei.is_empty() else (50.0 if frei != "beide" else 45.0)
	var rechts: Array = haelfte.call(1.0, frei in ["rechts", "beide"], mi)
	var links: Array = haelfte.call(-1.0, frei in ["links", "beide"], mi)
	links.reverse()
	var alles: Array = rechts + links
	c.draw_colored_polygon(PackedVector2Array(alles), stoff)
	linie(c, alles + [alles[0]], tinte)


# Unterteil: m = Mitte der Taille
static func unten(c: CanvasItem, m: Vector2, s: float, art: String, tinte: Color, stoff: Color, lang := -1.0) -> void:
	var u: Dictionary = Entwurf.UNTEN[art]
	var saum := lerpf(0.86, 0.015, lang if lang >= 0.0 else float(u["lang"]))
	var hoch := (1.17 - saum) * 100.0
	if u.has("hose"):
		for d in [-1.0, 1.0]:
			var p := []
			for i in 9:
				var y := hoch * i / 8.0
				var t := clampf((y - 26.0) / 86.0, 0.0, 1.3)
				var r := lerpf(9.0, 4.6, minf(t * 1.6, 1.0)) + float(u["oben"]) * 2.6 + float(u["unten"]) * 20.0 * pow(t, 1.5 if u["unten"] > 0.4 else 2.4)
				p.append(Vector2(d * (lerpf(10.0, 18.0, minf(y / 18.0, 1.0)) if y < 20.0 else 9.0 + r), y))
			var innen := []
			for i in 6:
				var y := lerpf(hoch, 25.0, i / 5.0)
				var t := clampf((y - 26.0) / 86.0, 0.0, 1.3)
				var r := lerpf(9.0, 4.6, minf(t * 1.6, 1.0)) + float(u["oben"]) * 2.6 + float(u["unten"]) * 20.0 * pow(t, 1.5 if u["unten"] > 0.4 else 2.4)
				innen.append(Vector2(d * maxf(8.5 - r * 0.92 if y > 40.0 else 0.0, -4.0 if u["unten"] > 0.4 else 0.6), y))
			var alles := (p + innen + [Vector2(0, 0)]).map(func(q): return m + q * s)
			c.draw_colored_polygon(PackedVector2Array(alles), stoff)
			linie(c, alles + [alles[0]], tinte)
			linie(c, [m + Vector2(d * 10.0, 14.0) * s, m + Vector2(d * 11.0, hoch - 2.0) * s], Color(tinte, 0.35), 1.3)
		return
	var form: float = u["form"]
	var ab := lerpf(17.0, 1.2, clampf((1.5 - form) / 0.7, 0.0, 1.0))
	var rand := []
	for i in 13:
		var y := hoch * i / 12.0
		var t := clampf((y - ab) / maxf(hoch - ab, 5.0), 0.0, 1.0)
		var stufe := 0.0
		if u.has("stufen"):
			stufe = fposmod(i / 12.0 * 3.0, 1.0) * 4.0 if i < 12 else 4.0
		rand.append(Vector2(lerpf(10.0, 15.5, smoothstep(0.0, 17.0, y)) + float(u["weite"]) * 100.0 * pow(t, form) + stufe - float(u.get("eng", 0.0)) * 160.0 * exp(-pow((t - 0.6) / 0.3, 2.0)), y))
	var breit: float = rand[-1].x
	var saumlinie := []
	for i in 13:
		var x := lerpf(breit, -breit, i / 12.0)
		saumlinie.append(Vector2(x, hoch + (1.0 - pow(x / breit, 2.0)) * breit * 0.10 + sin(i * 2.1) * float(u["falten"]) * 1.2))
	var links := rand.map(func(q): return Vector2(-q.x, q.y))
	links.reverse()
	var alles: Array = (rand + saumlinie + links).map(func(q): return m + q * s)
	c.draw_colored_polygon(PackedVector2Array(alles), stoff)
	linie(c, alles + [alles[0]], tinte)
	var n := 9 if u.has("plissee") else 5
	for i in range(1, n):   # Falten
		var k := i / float(n) * 2.0 - 1.0
		var p := []
		for j in range(2 if u.has("plissee") else 4, 13):
			p.append(m + Vector2(k * rand[j].x * 0.94, rand[j].y + (1.0 - k * k) * (breit * 0.10 if j == 12 else 0.0)) * s)
		linie(c, p, Color(tinte, 0.30 if not u.has("plissee") else 0.5), 1.3)
	if u.has("stufen"):
		for i in [4, 8]:
			linie(c, _weich([m + Vector2(-rand[i].x - 3.0, rand[i].y) * s, m + Vector2(0, rand[i].y + 3.0) * s, m + Vector2(rand[i].x + 3.0, rand[i].y) * s]), tinte, 1.8)


# Ein Ärmel, m = Schulter
static func aermel(c: CanvasItem, m: Vector2, s: float, art: String, tinte: Color, stoff: Color) -> void:
	if art == "ohne":
		linie(c, _weich([m + Vector2(-6, 0) * s, m + Vector2(4, 8) * s, m + Vector2(6, 26) * s, m + Vector2(8, 60) * s]), Color(tinte, 0.4), 1.8)
		linie(c, _weich([m + Vector2(-14, 12) * s, m + Vector2(-8, 26) * s, m + Vector2(-4, 60) * s]), Color(tinte, 0.4), 1.8)
		return
	var a: Dictionary = Entwurf.AERMEL[art]
	var l: float = a["lang"] * 62.0
	var aussen := []
	var innen := []
	for i in 11:
		var t := i / 10.0
		var r := lerpf(6.4, 3.4, t * a["lang"]) + float(a.get("oben", 0.0)) * 9.0 * exp(-pow((t - 0.32) / 0.33, 2.0)) + float(a.get("mitte", 0.0)) * 5.5 * sin(t * PI) + float(a.get("unten", 0.0)) * 12.0 * pow(t, 2.2)
		if a.has("bund"):
			r *= 1.0 - float(a["bund"]) * 0.75 * smoothstep(0.84, 0.97, t)
		var q := Vector2(2.0 + t * a["lang"] * 9.0, t * l)
		aussen.append(m + (q + Vector2(maxf(r, 3.0), 0)) * s)
		innen.append(m + (q - Vector2(maxf(r, 3.0), -minf(t * 40.0, 5.0) * (1.0 - t))) * s)
	innen.reverse()
	var alles: Array = [m + Vector2(-3, -1) * s] + aussen + innen
	c.draw_colored_polygon(PackedVector2Array(alles), stoff)
	linie(c, alles + [alles[0]], tinte)
