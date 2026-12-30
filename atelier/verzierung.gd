extends Node
# DIE VERZIERUNGEN: Alles, was man aufnäht oder stickt, wird auf ein Bild gemalt, das wie eine zweite Haut auf dem Stoff liegt.
# So folgt jeder Knopf und jede Naht den Falten, auch wenn sich das Model dreht.

const UI := preload("res://ui.gd")
const Entwurf := preload("res://entwurf.gd")
const GROSS := {"ober": Vector2i(1024, 640), "unten": Vector2i(1536, 1280), "aermel": Vector2i(512, 768)}
const ARTEN := {"stich": "Sticken", "knopf": "Knopf", "perle": "Perlen", "bluete": "Blüte", "schleife": "Schleife", "tasche": "Tasche", "borte": "Spitzenborte", "stern": "Stern", "herz": "Herz", "falter": "Falter", "strass": "Strass"}

var wande := {}              # "ober" -> SubViewport
var entwurf := {}
var laufend := {}            # der Stich, der gerade gezogen wird


func _ready() -> void:
	for wo in GROSS:
		var v := SubViewport.new()
		v.size = GROSS[wo]
		v.transparent_bg = true
		v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		var n := Node2D.new()
		n.draw.connect(_male.bind(n, wo))
		v.add_child(n)
		add_child(v)
		wande[wo] = v


func bilder(e: Dictionary) -> Dictionary:   # nur Teile, auf denen etwas ist (das spart Rechenkraft)
	var da := {}
	for d in e["details"] + ([laufend] if not laufend.is_empty() else []):
		da[d["auf"]] = wande[d["auf"]].get_texture()
	return da


func male_neu(e: Dictionary) -> void:
	entwurf = e
	for v in wande.values():
		v.get_child(0).queue_redraw()
		v.render_target_update_mode = SubViewport.UPDATE_ONCE


# Wie viele Bildpunkte sind ein Meter Stoff, an dieser Stelle?
func massstab(e: Dictionary, wo: String, v: float) -> Vector2:
	var rund := 0.80
	var lang := 1.63 - 1.165
	match wo:
		"ober":
			rund = TAU * lerpf(0.075, 0.118, smoothstep(0.05, 0.5, v)) if v < 0.5 else TAU * 0.115
		"unten":
			var u: Dictionary = Entwurf.UNTEN[e["unten"]]
			lang = 1.17 - Entwurf.saum_hoehe(e)
			if u.has("hose"):
				return Vector2(GROSS[wo].x / (0.58 + 0.3 * float(u["unten"]) * v), GROSS[wo].y / lang)
			var form: float = u.get("form", 1.0)
			rund = TAU * (lerpf(0.10, 0.14, minf(v * 5.0, 1.0)) + float(u.get("weite", 0.1)) * Entwurf.wie_weit(e) * pow(v, form))
		"aermel":
			rund = 0.24 + float(Entwurf.AERMEL[e["aermel"]].get("mitte", 0.0)) * 0.2
			lang = 0.56 * float(Entwurf.AERMEL[e["aermel"]].get("lang", 1.0))
	return Vector2(GROSS[wo].x / rund, GROSS[wo].y / lang)


func _male(n: Node2D, wo: String) -> void:
	if entwurf.is_empty():
		return
	var g := Vector2(GROSS[wo])
	for d in entwurf["details"] + ([laufend] if not laufend.is_empty() else []):
		if d["auf"] != wo:
			continue
		if d["art"] in ["stich", "borte", "perle"]:
			_male_weg(n, d, g, wo)
		else:
			var m := massstab(entwurf, wo, d["v"])
			for x in [0.0, -1.0, 1.0]:   # auch über die hintere Naht hinweg
				var o := Vector2(d["u"] + x, d["v"]) * g
				if o.x > -200.0 and o.x < g.x + 200.0:
					n.draw_set_transform_matrix(Transform2D(Vector2(m.x, 0), Vector2(0, m.y), o) * Transform2D(d["dreh"], Vector2.ZERO))
					stueck(n, d["art"], d["gross"], Color(d["farbe"]))
	n.draw_set_transform_matrix(Transform2D.IDENTITY)


# Was man mit dem Finger zieht: Garn, Borte oder Perlenkette
func _male_weg(n: Node2D, d: Dictionary, g: Vector2, wo: String) -> void:
	var p: Array = d["punkte"]
	var farbe := Color(d["farbe"])
	var gross: float = d["gross"]
	if p.is_empty():
		return
	# in Metern gleichmäßig verteilte Punkte auf dem Weg
	var orte := []
	var rest := 0.0
	var schritt: float = {"stich": 0.0042, "borte": 0.010, "perle": 0.0095}[d["art"]] * gross
	var alt := Vector2(p[0][0], p[0][1])
	var m := massstab(entwurf, wo, alt.y)
	orte.append([alt, Vector2.RIGHT])
	for i in range(1, p.size()):
		var neu := Vector2(p[i][0], p[i][1])
		if absf(neu.x - alt.x) > 0.5:   # über die Naht hinweg nicht verbinden
			alt = neu
			continue
		var weg := (neu - alt) * g / m
		var l := weg.length()
		if l < 0.0001:
			continue
		var r := weg / l
		var s := schritt - rest
		while s < l:
			orte.append([alt.lerp(neu, s / l), r])
			s += schritt
		rest = l - (s - schritt)
		alt = neu
	for i in orte.size():
		var o: Vector2 = orte[i][0]
		var r: Vector2 = orte[i][1]
		n.draw_set_transform_matrix(Transform2D(Vector2(m.x, 0), Vector2(0, m.y), o * g) * Transform2D(r.angle(), Vector2.ZERO))
		match d["art"]:
			"stich":   # Plattstich: kurze, schräge Fäden dicht an dicht
				var b := 0.0052 * gross
				var hell := farbe.lightened(0.12 + 0.12 * (i % 2)) if farbe.get_luminance() < 0.8 else farbe.darkened(0.04 * (i % 2))
				n.draw_line(Vector2(-0.0018 * gross, -b), Vector2(0.0018 * gross, b), farbe.darkened(0.35), 0.0052 * gross)
				n.draw_line(Vector2(-0.0018 * gross, -b * 0.92), Vector2(0.0018 * gross, b * 0.92), hell, 0.0036 * gross)
			"perle":
				kugel(n, Vector2.ZERO, 0.0046 * gross, farbe)
			"borte":   # Spitzenbögen
				var q := 0.0062 * gross
				if r.x < 0.0:
					n.draw_set_transform_matrix(Transform2D(Vector2(m.x, 0), Vector2(0, m.y), o * g) * Transform2D(r.angle() + PI, Vector2.ZERO))
				n.draw_arc(Vector2(0, 0.0045 * gross), q, 0, PI, 12, farbe, 0.0019 * gross)
				n.draw_circle(Vector2(0, 0.0055 * gross), 0.0019 * gross, farbe)
				n.draw_line(Vector2(-schritt * 0.6, 0), Vector2(schritt * 0.6, 0), farbe, 0.0055 * gross)
				n.draw_circle(Vector2(schritt * 0.5, 0), 0.0011 * gross, farbe.darkened(0.45))


static func kugel(c: CanvasItem, o: Vector2, r: float, farbe: Color) -> void:
	c.draw_circle(o, r, farbe.darkened(0.45))
	c.draw_circle(o + Vector2(-r, -r) * 0.10, r * 0.84, farbe)
	c.draw_circle(o + Vector2(-r, -r) * 0.25, r * 0.55, farbe.lightened(0.28))
	c.draw_circle(o + Vector2(-r, -r) * 0.34, r * 0.22, Color.WHITE)


static func _form(c: CanvasItem, p: PackedVector2Array, farbe: Color, dick: float) -> void:
	c.draw_colored_polygon(p, farbe)
	p.append(p[0])
	c.draw_polyline(p, farbe.darkened(0.45), dick)


# Ein aufgenähtes Stück. Maße in Metern, gross = 1 ist normal
static func stueck(c: CanvasItem, art: String, gross: float, farbe: Color) -> void:
	var s := gross
	match art:
		"knopf":
			var r := 0.0105 * s
			c.draw_circle(Vector2(r, r) * 0.12, r * 1.05, Color(0, 0, 0, 0.4))
			c.draw_circle(Vector2.ZERO, r, farbe.darkened(0.3))
			c.draw_circle(Vector2(-r, -r) * 0.06, r * 0.90, farbe)
			c.draw_arc(Vector2.ZERO, r * 0.70, 0, TAU, 24, farbe.darkened(0.25), r * 0.10)
			c.draw_arc(Vector2.ZERO, r * 0.86, PI * 0.9, PI * 1.6, 12, farbe.lightened(0.5), r * 0.09)
			for i in 4:
				c.draw_circle(Vector2.from_angle(i * PI / 2.0 + PI / 4.0) * r * 0.27, r * 0.11, Color("17120f"))
			for i in 2:
				c.draw_line(Vector2.from_angle(PI / 4.0 + i * PI / 2.0) * r * 0.27, Vector2.from_angle(PI / 4.0 + i * PI / 2.0) * -r * 0.27, farbe.lightened(0.35), r * 0.09)
		"strass":
			var r := 0.0085 * s
			var p := PackedVector2Array()
			for i in 8:
				p.append(Vector2.from_angle(i * TAU / 8.0 + 0.39) * r)
			_form(c, p, farbe.lightened(0.15), r * 0.12)
			for i in 8:
				c.draw_colored_polygon(PackedVector2Array([p[i], p[(i + 1) % 8], p[(i + 1) % 8] * 0.5, p[i] * 0.5]), farbe.lightened(0.55) if i in [4, 5] else (farbe.darkened(0.25) if i % 2 else farbe.lightened(0.25)))
			c.draw_circle(Vector2(-r, -r) * 0.2, r * 0.22, Color.WHITE)
		"bluete":
			for lage in 3:
				var n: int = [8, 6, 5][lage]
				for i in n:
					var w: float = i * TAU / n + lage * 0.5
					var e := Vector2.from_angle(w)
					var l: float = [0.030, 0.021, 0.0125][lage] * s
					var q := e.orthogonal() * l * 0.36
					_form(c, PackedVector2Array([Vector2.ZERO, e * l * 0.45 + q, e * l * 0.85 + q * 0.8, e * l, e * l * 0.85 - q * 0.8, e * l * 0.45 - q]), farbe.lightened(0.10 * lage), 0.0009 * s)
					c.draw_line(e * l * 0.2, e * l * 0.8, farbe.darkened(0.22), 0.0008 * s)
			for i in 7:
				kugel(c, Vector2.from_angle(i * TAU / 7.0) * 0.0032 * s * (1.0 if i > 0 else 0.0), 0.0017 * s, Color("e8c874"))
		"schleife":
			for d: float in [-1.0, 1.0]:
				_form(c, PackedVector2Array([Vector2(d * 0.003, 0.004) * s, Vector2(d * 0.012, 0.030) * s, Vector2(d * 0.024, 0.060) * s, Vector2(d * 0.032, 0.054) * s, Vector2(d * 0.038, 0.058) * s, Vector2(d * 0.022, 0.026) * s, Vector2(d * 0.010, 0.0) * s]), farbe.darkened(0.14), 0.0012 * s)
				_form(c, PackedVector2Array([Vector2(0, -0.003) * s, Vector2(d * 0.018, -0.018) * s, Vector2(d * 0.036, -0.019) * s, Vector2(d * 0.043, -0.008) * s, Vector2(d * 0.043, 0.008) * s, Vector2(d * 0.036, 0.018) * s, Vector2(d * 0.018, 0.012) * s, Vector2(0, 0.005) * s]), farbe, 0.0012 * s)
				c.draw_line(Vector2(d * 0.008, -0.002) * s, Vector2(d * 0.032, -0.008) * s, farbe.darkened(0.3), 0.0012 * s)
				c.draw_line(Vector2(d * 0.008, 0.003) * s, Vector2(d * 0.030, 0.009) * s, farbe.darkened(0.25), 0.0010 * s)
				c.draw_line(Vector2(d * 0.018, -0.0145) * s, Vector2(d * 0.036, -0.0155) * s, farbe.lightened(0.35), 0.0014 * s)
			_form(c, PackedVector2Array([Vector2(-0.007, -0.0075) * s, Vector2(0.007, -0.0075) * s, Vector2(0.008, 0.001) * s, Vector2(0.006, 0.009) * s, Vector2(-0.006, 0.009) * s, Vector2(-0.008, 0.001) * s]), farbe.lightened(0.08), 0.0012 * s)
		"tasche":
			var b := 0.045 * s
			var h := 0.052 * s
			_form(c, PackedVector2Array([Vector2(-b, -h * 0.8), Vector2(b, -h * 0.8), Vector2(b * 0.96, h * 0.6), Vector2(0, h), Vector2(-b * 0.96, h * 0.6)]), farbe, 0.0016 * s)
			c.draw_rect(Rect2(-b, -h * 0.8, b * 2.0, h * 0.26), farbe.darkened(0.12))
			c.draw_line(Vector2(-b, -h * 0.54), Vector2(b, -h * 0.54), farbe.darkened(0.42), 0.0012 * s)
			var naht := PackedVector2Array([Vector2(-b * 0.9, -h * 0.5), Vector2(-b * 0.86, h * 0.53), Vector2(0, h * 0.88), Vector2(b * 0.86, h * 0.53), Vector2(b * 0.9, -h * 0.5)])
			for i in 4:
				for k in 9:
					c.draw_line(naht[i].lerp(naht[i + 1], (k + 0.15) / 9.0), naht[i].lerp(naht[i + 1], (k + 0.75) / 9.0), farbe.lightened(0.45), 0.0011 * s)
		"stern", "herz":
			var p := PackedVector2Array()
			for i in 40:
				var w := i * TAU / 40.0
				if art == "herz":
					p.append(Vector2(16.0 * pow(sin(w), 3.0), -(13.0 * cos(w) - 5.0 * cos(2.0 * w) - 2.0 * cos(3.0 * w) - cos(4.0 * w))) * 0.00115 * s)
			if art == "stern":
				for i in 10:
					p.append(Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (0.021 if i % 2 == 0 else 0.0092) * s)
			_form(c, p.duplicate(), farbe, 0.0016 * s)
			for i in 9:   # Stickfäden
				var x := lerpf(-0.012, 0.012, i / 8.0) * s
				c.draw_line(Vector2(x, -0.006 * s), Vector2(x + 0.001 * s, 0.005 * s), farbe.lightened(0.22) if i % 2 else farbe.darkened(0.12), 0.0011 * s)
		"falter":
			for d: float in [-1.0, 1.0]:
				_form(c, PackedVector2Array([Vector2(0, 0.002) * s, Vector2(d * 0.012, 0.004) * s, Vector2(d * 0.022, 0.014) * s, Vector2(d * 0.016, 0.026) * s, Vector2(d * 0.006, 0.018) * s]), farbe.darkened(0.15), 0.0011 * s)
				_form(c, PackedVector2Array([Vector2(0, 0.0) * s, Vector2(d * 0.010, -0.018) * s, Vector2(d * 0.026, -0.026) * s, Vector2(d * 0.034, -0.017) * s, Vector2(d * 0.027, -0.002) * s, Vector2(d * 0.012, 0.005) * s]), farbe, 0.0012 * s)
				kugel(c, Vector2(d * 0.023, -0.015) * s, 0.0036 * s, farbe.lightened(0.5))
				c.draw_circle(Vector2(d * 0.014, 0.014) * s, 0.0028 * s, farbe.lightened(0.4))
				c.draw_line(Vector2(0, -0.010) * s, Vector2(d * 0.008, -0.026) * s, Color("1a1512"), 0.0008 * s)
			c.draw_line(Vector2(0, -0.012) * s, Vector2(0, 0.014) * s, Color("1a1512"), 0.0038 * s)
