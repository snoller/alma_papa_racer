extends RefCounted
# DIE RÄUME IM HINTERGRUND: fertige Bilder, einmal auf einem großen Rechner ausgerechnet (siehe werkzeuge/raum/), damit Licht und Schatten echt aussehen.
# Hier werden sie so hingelegt, dass das Model richtig auf dem Boden steht. Dazu kommen die gekaufte Nähmaschine und der Name vom Haus.

const UI := preload("res://ui.gd")
const Maler := preload("res://maler.gd")

const RAEUME := ["dachkammer", "laden", "salon", "modehaus"]
# Wo steht im Bild die Maschine (links, oben, breit, hoch) und wo ist die Mitte vom Schriftzug (x, y, halbe Breite)? Teile vom Bild, siehe lage.txt
const MASCHINE := {
	"dachkammer_hoch_m1": Rect2(0.05000, 0.20833, 0.40694, 0.18974),
	"dachkammer_hoch_m2": Rect2(0.05000, 0.20833, 0.40694, 0.18974),
	"dachkammer_hoch_m3": Rect2(0.05000, 0.20833, 0.40694, 0.18974),
	"dachkammer_quer_m1": Rect2(0.23580, 0.38125, 0.20028, 0.44063),
	"dachkammer_quer_m2": Rect2(0.23580, 0.38125, 0.20028, 0.44063),
	"dachkammer_quer_m3": Rect2(0.23580, 0.38125, 0.20028, 0.44063),
	"laden_hoch_m1": Rect2(0.00000, 0.20833, 0.40417, 0.19423),
	"laden_hoch_m2": Rect2(0.00000, 0.20833, 0.40417, 0.19423),
	"laden_hoch_m3": Rect2(0.00000, 0.20833, 0.40417, 0.19423),
	"laden_quer_m1": Rect2(0.20170, 0.38125, 0.20384, 0.45312),
	"laden_quer_m2": Rect2(0.20170, 0.38125, 0.20384, 0.45312),
	"laden_quer_m3": Rect2(0.20170, 0.38125, 0.20384, 0.45312),
	"modehaus_hoch_m1": Rect2(0.00000, 0.20897, 0.41250, 0.19679),
	"modehaus_hoch_m2": Rect2(0.00000, 0.20897, 0.41250, 0.19679),
	"modehaus_hoch_m3": Rect2(0.00000, 0.20897, 0.41250, 0.19679),
	"modehaus_quer_m1": Rect2(0.20668, 0.38125, 0.20526, 0.45781),
	"modehaus_quer_m2": Rect2(0.20668, 0.38125, 0.20526, 0.45781),
	"modehaus_quer_m3": Rect2(0.20668, 0.38125, 0.20526, 0.45781),
	"salon_hoch_m1": Rect2(0.04306, 0.20833, 0.40833, 0.18974),
	"salon_hoch_m2": Rect2(0.04306, 0.20833, 0.40833, 0.18974),
	"salon_hoch_m3": Rect2(0.04306, 0.20833, 0.40833, 0.18974),
	"salon_quer_m1": Rect2(0.23224, 0.38125, 0.19957, 0.44063),
	"salon_quer_m2": Rect2(0.23224, 0.38125, 0.19957, 0.44063),
	"salon_quer_m3": Rect2(0.23224, 0.38125, 0.19957, 0.44063),
}
const SCHILD := {
	"laden_hoch": Vector3(0.54221, 0.13553, 0.31008),
	"laden_quer": Vector3(0.53619, 0.27657, 0.17682),
	"modehaus_hoch": Vector3(0.52555, 0.10710, 0.32504),
	"modehaus_quer": Vector3(0.49571, 0.14607, 0.16834),
}


static var _bilder := {}   # die Bilder festhalten, sonst sind sie weg, bevor sie gemalt werden

static func _bild(name: String) -> Texture2D:
	if not _bilder.has(name):
		if _bilder.size() > 5:
			_bilder.erase(_bilder.keys()[0])
		_bilder[name] = load("res://raeume/%s.jpg" % name)
	return _bilder[name]


# achse: wo das Model steht (Mitte vom Ausschnitt), platz: so viel muss das Bild bedecken, hoehe: so viele Pixel sind 2,12 Meter
static func male(c: CanvasItem, raum: String, platz: Vector2, achse: Vector2, hoehe: float, maschine := 0, mit_schild := false) -> void:
	var hoch := platz.y > platz.x
	var name := raum + ("_hoch" if hoch else "_quer")
	var bild: Texture2D = _bild(name)
	var k := bild.get_size()
	var mitte := Vector2(0.5, 0.5)   # wo das Model im Bild steht
	if hoch:
		mitte = Vector2(0.55, 405.0 / 1560.0) if raum != "buehne" else Vector2(0.5, 640.0 / 1560.0)
		k *= hoehe / (670.0 / 1560.0 if raum != "buehne" else 1155.0 / 1560.0) / k.y
	else:
		k *= hoehe / k.y
	# Reicht es nicht bis zum Rand, wird es ein wenig größer
	var mehr := maxf(maxf(achse.x / (mitte.x * k.x), (platz.x - achse.x) / ((1.0 - mitte.x) * k.x)), maxf(achse.y / (mitte.y * k.y), (platz.y - achse.y) / ((1.0 - mitte.y) * k.y)))
	k *= clampf(mehr, 1.0, 1.4)
	k *= maxf(maxf(platz.x / k.x, platz.y / k.y), 1.0)
	var o := achse - mitte * k
	o = Vector2(clampf(o.x, platz.x - k.x, 0.0), clampf(o.y, platz.y - k.y, 0.0))
	c.draw_texture_rect(bild, Rect2(o, k), false)
	if maschine > 0 and MASCHINE.has("%s_m%d" % [name, maschine]):
		var m: Rect2 = MASCHINE["%s_m%d" % [name, maschine]]
		_weich_einsetzen(c, _bild("%s_m%d" % [name, maschine]), Rect2(o + m.position * k, m.size * k))
	if mit_schild and SCHILD.has(name):
		var s: Vector3 = SCHILD[name]
		_schild(c, raum, o + Vector2(s.x, s.y) * k, s.z * k.x * 2.0)


# Ein Ausschnitt mit weichem Rand, damit man keine Kante sieht
static func _weich_einsetzen(c: CanvasItem, bild: Texture2D, r: Rect2) -> void:
	var t := [0.0, 0.05, 0.95, 1.0]
	for i in 3:
		for j in 3:
			var ecken := PackedVector2Array()
			var uv := PackedVector2Array()
			var farben := PackedColorArray()
			for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var q := Vector2(t[i + e[0]], t[j + e[1]])
				ecken.append(r.position + q * r.size)
				uv.append(q)
				farben.append(Color(1, 1, 1, 0.0 if i + e[0] in [0, 3] or j + e[1] in [0, 3] else 1.0))
			c.draw_polygon(ecken, farben, uv, bild)


static func _schild(c: CanvasItem, raum: String, m: Vector2, breit: float) -> void:
	var gross := UI.passend(UI.kursiv, Spiel.haus(), breit, int(breit * 0.24))
	var grund := m + Vector2(0, gross * 0.28)
	if raum == "laden":   # auf die Scheibe gemalt
		UI.text(c, grund + Vector2(gross, gross) * 0.02, Spiel.haus(), gross, Color(0.15, 0.10, 0.08, 0.35), breit * 1.2, UI.kursiv)
		UI.text(c, grund, Spiel.haus(), gross, Color(1, 0.98, 0.92, 0.95), breit * 1.2, UI.kursiv)
		UI.text(c, grund + Vector2(0, gross * 0.38), "MODE NACH MASS", int(breit * 0.036), Color(1, 0.98, 0.92, 0.92), breit * 1.2, UI.gesperrt(6))
		return
	var neon := Color.from_hsv(UI.ROT.h, clampf(UI.ROT.s, 0.0, 0.7), 1.0)   # Leuchtröhren in der Farbe vom Atelier
	Maler.weich(c, m, Vector2(breit * 0.62, gross * 1.15), Color(neon, 0.42))
	for d in [[0.16, 0.12], [0.08, 0.28]]:
		c.draw_string_outline(UI.kursiv, grund - Vector2(breit * 0.6, 0), Spiel.haus(), HORIZONTAL_ALIGNMENT_CENTER, breit * 1.2, gross, int(gross * d[0]), Color(neon, d[1]))
	UI.text(c, grund, Spiel.haus(), gross, Color("fff0f2"), breit * 1.2, UI.kursiv)
