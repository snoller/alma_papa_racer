extends RefCounted
# Hilfsfunktionen zum Malen, die mehrere Skripte benutzen.
# Aufruf z.B.: Zeichnen.person(self, Vector2.ZERO, 1.0, Color.WHITE)

const HAUT := Color(0.72, 0.48, 0.3)
const HAAR := Color(0.1, 0.08, 0.06)


static func ellipse(ci: CanvasItem, mitte: Vector2, radius: Vector2, farbe: Color) -> void:
	var punkte := PackedVector2Array()
	for i in 24:
		var winkel := TAU * i / 24.0
		punkte.append(mitte + Vector2(cos(winkel) * radius.x, sin(winkel) * radius.y))
	ci.draw_colored_polygon(punkte, farbe)


# Malt eine ägyptische Person von vorne. "fuss" ist der Punkt zwischen den Füßen.
# s = Größe (1.0 = normal). Mit kopf = false wird nur der Körper gemalt (für Götter mit Tierkopf).
static func person(ci: CanvasItem, fuss: Vector2, s: float, kleid: Color, haut := HAUT, kopf := true) -> void:
	ellipse(ci, fuss, Vector2(17, 6) * s, Color(0, 0, 0, 0.2))  # Schatten
	# Beine
	ci.draw_rect(Rect2(fuss + Vector2(-7, -24) * s, Vector2(5, 24) * s), haut)
	ci.draw_rect(Rect2(fuss + Vector2(2, -24) * s, Vector2(5, 24) * s), haut)
	# Arme
	ci.draw_rect(Rect2(fuss + Vector2(-14, -60) * s, Vector2(5, 22) * s), haut)
	ci.draw_rect(Rect2(fuss + Vector2(9, -60) * s, Vector2(5, 22) * s), haut)
	# Oberkörper
	ci.draw_rect(Rect2(fuss + Vector2(-9, -62) * s, Vector2(18, 20) * s), haut)
	# Schurz / Kleid
	ci.draw_colored_polygon(PackedVector2Array([
		fuss + Vector2(-9, -46) * s, fuss + Vector2(9, -46) * s,
		fuss + Vector2(13, -20) * s, fuss + Vector2(-13, -20) * s,
	]), kleid)
	if kopf:
		# Haare (schwarzer Bob), dann Gesicht, dann Augen
		ci.draw_circle(fuss + Vector2(0, -76) * s, 12 * s, HAAR)
		ci.draw_rect(Rect2(fuss + Vector2(-12, -76) * s, Vector2(24, 13) * s), HAAR)
		ci.draw_circle(fuss + Vector2(0, -71) * s, 9 * s, haut)
		ci.draw_circle(fuss + Vector2(-3.5, -72) * s, 1.6 * s, Color.BLACK)
		ci.draw_circle(fuss + Vector2(3.5, -72) * s, 1.6 * s, Color.BLACK)


static func herz(ci: CanvasItem, mitte: Vector2, s: float) -> void:
	var rot := Color(0.8, 0.1, 0.15)
	ci.draw_circle(mitte + Vector2(-6, -4) * s, 7 * s, rot)
	ci.draw_circle(mitte + Vector2(6, -4) * s, 7 * s, rot)
	ci.draw_colored_polygon(PackedVector2Array([
		mitte + Vector2(-12.5, -1) * s, mitte + Vector2(12.5, -1) * s, mitte + Vector2(0, 14) * s,
	]), rot)
