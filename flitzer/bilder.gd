extends Node
# DAS BILDERBUCH: Beim Start werden alle Schiffe, Gegner und Schüsse EINMAL auf ein großes Bild gemalt.
# Im Spiel werden daraus nur noch Ausschnitte gezeigt. So schafft auch ein Handy hunderte Dinge gleichzeitig.
#
#   bilder.zeige(ci, "qualle", 2, Vector2(300, 200))
#   Leuchten:  bilder.licht(ci, "schein", ort, groesse, farbe)   (macht heller, statt zu verdecken)
#
# Wer damit malt, braucht als "material" Bilder.klebstoff().

const Maler := preload("res://maler.gd")
const Schiffe := preload("res://schiffe.gd")

const BREIT := 2700.0

var fein := 1.5
var bild: Texture2D
var plaetze := {}            # Name -> [Rect2 (auf dem Bild), Rect2 ... ] je Bewegungsbild
var groessen := {}           # Name -> Vector2
var schiffe := [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]   # Platz -> (Schiff, Farbe)
var _wand: SubViewport
var _liste := []
var _hoch := 0.0


func _init() -> void:
	for i in 4:   # für jeden Mitspieler das eigene Schiff und der eigene Schuss, siehe setze_schiff()
		_dazu("schiff%d" % i, 140, 112, 3, func(c, o, n): Schiffe.male(c, schiffe[i].x, o + Vector2(-4, 4), 1.0, Maler.FARBEN[schiffe[i].y], n - 1.0))
		_dazu("schuss%d" % i, 48, 28, 1, func(c, o, _n): Schiffe.schuss(c, schiffe[i].x, o))
	_dazu("begleiter", 64, 52, 4, func(c, o, n): Maler.begleiter(c, o, 1.0, n / 4.0))
	_dazu("schild", 156, 116, 4, func(c, o, n): Maler.schild(c, o, 1.0, n / 4.0))
	_dazu("faecher", 72, 72, 4, func(c, o, n): Maler.faecher(c, o, 1.0, n / 4.0))
	_dazu("pfeil", 112, 68, 2, func(c, o, n): Maler.pfeil(c, o, 1.0, n / 2.0))
	_dazu("qualle", 108, 116, 6, func(c, o, n): Maler.qualle(c, o, 1.0, n / 6.0))
	_dazu("kugel", 112, 108, 4, func(c, o, n): Maler.kugelfisch(c, o, 1.0, n / 3.0))
	_dazu("stein", 110, 110, 3, func(c, o, n): Maler.stein(c, o, 42.0, int(n)))
	_dazu("brocken", 92, 92, 2, func(c, o, n): Maler.stein(c, o, 20.0, int(n), true))
	_dazu("geschuetz", 74, 66, 1, func(c, o, _n): Maler.geschuetz(c, o, 1.0))
	_dazu("rohr", 80, 28, 1, func(c, o, _n): Maler.rohr(c, o, 1.0))
	_dazu("kaefer", 88, 72, 4, func(c, o, n): Maler.kaefer(c, o, 1.0, n / 4.0))
	_dazu("luke", 112, 84, 3, func(c, o, n): Maler.luke(c, o, 1.0, n / 2.0))
	_dazu("motte", 64, 72, 4, func(c, o, n): Maler.motte(c, o, 1.0, n / 4.0))
	_dazu("zelle", 62, 62, 4, func(c, o, n): Maler.zelle(c, o, 1.0, n / 4.0))
	_dazu("glied", 48, 48, 1, func(c, o, _n): Maler.glied(c, o, 17.0))
	_dazu("klaue", 104, 76, 3, func(c, o, n): Maler.klaue(c, o, 1.0, n / 2.0))
	_dazu("zwerg", 112, 204, 3, func(c, o, n): Maler.zwerg(c, o + Vector2(0, 20), 1.0, n / 2.0))
	_dazu("tor", 74, 62, 1, func(c, o, _n): Maler.tor(c, o + Vector2(0, 4), 1.0))
	_dazu("vulkan", 360, 290, 1, func(c, o, _n): Maler.vulkan(c, o + Vector2(0, 100), 1.0))
	_dazu("riegel", 60, 96, 1, func(c, o, _n): Maler.riegel(c, o, 1.0))
	_dazu("boss1", 520, 270, 1, func(c, o, _n): Maler.boss1(c, o, 1.0))
	_dazu("boss2", 480, 450, 8, func(c, o, n): Maler.boss2(c, o, 1.0, int(n / 2.0) / 3.0, fmod(n, 2.0) / 2.0))
	_dazu("boss3", 400, 400, 4, func(c, o, n): Maler.boss3(c, o, 1.0, n / 4.0))
	_dazu("kern", 156, 156, 4, func(c, o, n): Maler.kern(c, o, 32.0, n / 4.0))
	_dazu("kapsel", 92, 72, 4, func(c, o, n): Maler.kapsel(c, o, 1.0, false, n / 4.0))
	_dazu("blaukapsel", 92, 72, 4, func(c, o, n): Maler.kapsel(c, o, 1.0, true, n / 4.0))
	_dazu("planet", 450, 270, 1, func(c, o, _n):
		Maler.weich(c, o, Vector2(134, 134), Color(1, 0.7, 0.4, 0.5))
		Maler.ovalflaeche(c, o, Vector2(104, 104), Color("e8965a"), 0.0, 0.36)
		for i in 4:
			Maler.bogen(c, o + Vector2(0, -40 + i * 27), Vector2(88 - absf(i - 1.5) * 12, 12), 0.2, PI - 0.2, Color(0.5, 0.2, 0.2, 0.35), 8)
		Maler.bogen(c, o, Vector2(208, 36), 0.04, PI - 0.04, Color(1, 0.86, 0.66, 0.85), 11))
	_dazu("wal", 220, 110, 1, func(c, o, _n): Maler.walfisch(c, o + Vector2(-14, 0), 0.32, 0.4))
	# Schüsse und Effekte
	_dazu("rakete", 56, 28, 1, func(c, o, _n):
		Maler.weich(c, o + Vector2(-16, 0), Vector2(14, 8), Color(1, 0.7, 0.2, 0.95))
		Maler.form(c, Maler.v([[-10, -5], [8, -5], [17, 0], [8, 5], [-10, 5]], o, 1.0), Color("ffd24a"), 1.8)
		Maler.form(c, Maler.v([[-12, -9], [-4, -4], [-4, 4], [-12, 9]], o, 1.0), Color("e8505f"), 1.6))
	_dazu("feind", 44, 44, 2, func(c, o, n):
		Maler.weich(c, o, Vector2(20, 20), Color(1, 0.25, 0.55, 0.9))
		Maler.scheibe(c, o, 9.0, Color("ff5a9a"))
		Maler.scheibe(c, o, 5.0 + n, Color("fff0f6")))
	_dazu("ring", 64, 64, 2, func(c, o, n):
		Maler.weich(c, o, Vector2(31, 31), Color(1, 0.3, 0.9, 0.6))
		Maler.ring(c, o, Vector2(17 + n * 2, 17 + n * 2), Color("ff7ae0"), 8.0)
		Maler.ring(c, o, Vector2(17 + n * 2, 17 + n * 2), Color("fff0ff"), 3.0))
	_dazu("schein", 128, 128, 1, func(c, o, _n): Maler.weich(c, o, Vector2(64, 64), Color.WHITE))
	_dazu("strahl", 72, 26, 1, func(c, o, _n):   # Stück vom Laser, wird in die Länge gezogen
		for i in 12:
			c.draw_rect(Rect2(o.x - 36, o.y - 12 + i * 2, 72, 2), Color(1, 1, 1, pow(1.0 - absf(i - 5.5) / 6.0, 2.0))))
	_dazu("punkt", 20, 20, 1, func(c, o, _n): Maler.scheibe(c, o, 8.0, Color.WHITE))
	_dazu("welle", 128, 128, 1, func(c, o, _n): Maler.ring(c, o, Vector2(58, 58), Color.WHITE, 7.0))
	_dazu("rauch", 96, 96, 1, func(c, o, _n):
		for e in [[0, 0, 30], [-16, 8, 22], [15, 6, 24], [4, -15, 22]]:
			Maler.weich(c, o + Vector2(e[0], e[1]), Vector2(e[2], e[2]) * 1.4, Color(1, 1, 1, 0.55)))
	_dazu("blitz", 60, 60, 1, func(c, o, _n):
		for i in 8:   # spitze Strahlen, abwechselnd lang und kurz
			var e := Vector2.from_angle(i * PI / 4.0 + 0.2)
			var q := e.orthogonal() * (2.6 if i % 2 else 3.4)
			c.draw_colored_polygon(PackedVector2Array([o + q, o + e * (19.0 if i % 2 else 28.0), o - q]), Color(1, 1, 1, 0.85))
		Maler.weich(c, o, Vector2(18, 18), Color.WHITE))
	_ordne()


func _dazu(name: String, b: float, h: float, anzahl: int, malen: Callable) -> void:
	groessen[name] = Vector2(b, h)
	_liste.append([name, anzahl, malen])


# Alle Bilder platzsparend in Reihen legen, die hohen zuerst
func _ordne() -> void:
	var alle := []
	for l in _liste:
		for n in l[1]:
			alle.append([l[0], n, l[2]])
		plaetze[l[0]] = []
		plaetze[l[0]].resize(l[1])
	alle.sort_custom(func(a, b): return groessen[a[0]].y > groessen[b[0]].y if groessen[a[0]].y != groessen[b[0]].y else a[0] + str(a[1]) < b[0] + str(b[1]))
	var o := Vector2(2, 2)
	var zeile := 0.0
	for a in alle:
		var g: Vector2 = groessen[a[0]]
		if o.x + g.x > BREIT:
			o = Vector2(2, o.y + zeile + 2.0)
			zeile = 0.0
		plaetze[a[0]][a[1]] = Rect2(o, g)
		zeile = maxf(zeile, g.y)
		o.x += g.x + 2.0
	_hoch = o.y + zeile + 2.0
	_liste = alle


func _ready() -> void:
	fein = clampf(get_window().size.y / 720.0, 1.0, 1.5)
	var w := SubViewport.new()
	w.size = Vector2i((Vector2(BREIT, _hoch) * fein).ceil())
	w.transparent_bg = true
	w.disable_3d = true
	w.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Node2D.new()
	n.scale = Vector2.ONE * fein
	n.draw.connect(func():
		for a in _liste:
			a[2].call(n, plaetze[a[0]][a[1]].get_center(), float(a[1])))
	w.add_child(n)
	add_child(w)
	_wand = w
	bild = w.get_texture()


# Wer auf diesem Platz fliegt, hat dieses Schiff. Nur wenn sich etwas ändert, wird das Bilderbuch neu gemalt
func setze_schiff(platz: int, schiff: int, farbe: int) -> void:
	var neu := Vector2i(schiff, posmod(farbe, 10))
	if platz < 0 or platz > 3 or schiffe[platz] == neu:
		return
	schiffe[platz] = neu
	if _wand != null:
		_wand.get_child(0).queue_redraw()
		_wand.render_target_update_mode = SubViewport.UPDATE_ONCE


# Die Bilder sind "vormultipliziert": Mit Deckkraft 0 und einer Farbe werden sie zu reinem Licht
static func klebstoff() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return m


func zeige(ci: CanvasItem, name: String, nr: int, ort: Vector2, dreh := 0.0, gross := Vector2.ONE, farbe := Color.WHITE) -> void:
	var r: Rect2 = plaetze[name][nr % plaetze[name].size()]
	ci.draw_set_transform(ort, dreh, gross)
	ci.draw_texture_rect_region(bild, Rect2(-r.size / 2.0, r.size), Rect2(r.position * fein, r.size * fein), Color(farbe.r * farbe.a, farbe.g * farbe.a, farbe.b * farbe.a, farbe.a))


func licht(ci: CanvasItem, name: String, ort: Vector2, gross: Vector2, farbe: Color, dreh := 0.0) -> void:
	var r: Rect2 = plaetze[name][0]
	ci.draw_set_transform(ort, dreh, gross)
	ci.draw_texture_rect_region(bild, Rect2(-r.size / 2.0, r.size), Rect2(r.position * fein, r.size * fein), Color(farbe.r * farbe.a, farbe.g * farbe.a, farbe.b * farbe.a, 0.0))
