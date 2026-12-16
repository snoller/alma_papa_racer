extends RefCounted
# Malt die Dinge aus dem Haus der Schönheit (Mumifizierung).
# Aufruf z.B.: Dinge.male(self, "maske", Vector2(100, 100), 1.0)

const Zeichnen := preload("res://zeichnen.gd")

const GOLD := Color(0.95, 0.75, 0.2)
const LEINEN := Color(0.95, 0.92, 0.82)


static func male(ci: CanvasItem, teil: String, m: Vector2, s: float) -> void:
	match teil:
		"wasser":  # Krug mit Nilwasser
			Zeichnen.ellipse(ci, m + Vector2(0, 4) * s, Vector2(14, 16) * s, Color(0.75, 0.45, 0.25))
			ci.draw_rect(Rect2(m + Vector2(-6, -18) * s, Vector2(12, 10) * s), Color(0.7, 0.42, 0.22))
			Zeichnen.ellipse(ci, m + Vector2(0, -18) * s, Vector2(7, 3) * s, Color(0.3, 0.6, 0.95))
			for k in 3:
				ci.draw_line(m + Vector2(-10 + k * 10, 0) * s, m + Vector2(-6 + k * 10, 6) * s, Color(0.3, 0.6, 0.95), 2 * s)
		"haken":  # langer Bronzehaken
			ci.draw_line(m + Vector2(-4, 18) * s, m + Vector2(2, -14) * s, Color(0.7, 0.5, 0.25), 3 * s)
			ci.draw_arc(m + Vector2(-3, -14) * s, 5 * s, PI, TAU, 8, Color(0.7, 0.5, 0.25), 3 * s)
			ci.draw_rect(Rect2(m + Vector2(-7, 12) * s, Vector2(7, 9) * s), Color(0.45, 0.3, 0.15))
		"kanopen":  # Krug mit Deckel (Kopf eines Horus-Sohns)
			ci.draw_rect(Rect2(m + Vector2(-10, -8) * s, Vector2(20, 26) * s), Color(0.85, 0.8, 0.7))
			ci.draw_circle(m + Vector2(0, -12) * s, 9 * s, Color(0.2, 0.2, 0.25))
			ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-8, -16) * s, m + Vector2(-5, -27) * s, m + Vector2(-1, -17) * s]), Color(0.2, 0.2, 0.25))
			ci.draw_colored_polygon(PackedVector2Array([m + Vector2(1, -17) * s, m + Vector2(5, -27) * s, m + Vector2(8, -16) * s]), Color(0.2, 0.2, 0.25))
			ci.draw_circle(m + Vector2(3, -13) * s, 1.6 * s, GOLD)
		"natron":  # Sack mit weißem Salz
			Zeichnen.ellipse(ci, m + Vector2(0, 4) * s, Vector2(16, 15) * s, Color(0.75, 0.62, 0.42))
			Zeichnen.ellipse(ci, m + Vector2(0, -9) * s, Vector2(12, 5) * s, Color(0.97, 0.97, 0.97))
			ci.draw_circle(m + Vector2(-4, -12) * s, 3 * s, Color.WHITE)
			ci.draw_circle(m + Vector2(4, -11) * s, 3 * s, Color.WHITE)
		"binden":  # Rolle Leinenbinden
			Zeichnen.ellipse(ci, m, Vector2(15, 13) * s, LEINEN)
			ci.draw_arc(m, 9 * s, 0, TAU, 16, Color(0.8, 0.75, 0.62), 2 * s)
			ci.draw_arc(m, 4 * s, 0, TAU, 12, Color(0.8, 0.75, 0.62), 2 * s)
			ci.draw_line(m + Vector2(12, 6) * s, m + Vector2(22, 18) * s, LEINEN, 6 * s)
		"skarabaeus":  # blauer Käfer
			Zeichnen.ellipse(ci, m + Vector2(0, 3) * s, Vector2(11, 14) * s, Color(0.15, 0.45, 0.75))
			ci.draw_line(m + Vector2(0, -10) * s, m + Vector2(0, 16) * s, Color(0.05, 0.2, 0.4), 1.5 * s)
			ci.draw_circle(m + Vector2(0, -12) * s, 6 * s, Color(0.1, 0.35, 0.6))
			for seite in [-1, 1]:
				for k in 3:
					ci.draw_line(m + Vector2(seite * 9, -4 + k * 7) * s, m + Vector2(seite * 16, -8 + k * 8) * s, Color(0.05, 0.2, 0.4), 1.5 * s)
		"maske":  # goldene Totenmaske
			ci.draw_colored_polygon(PackedVector2Array([
				m + Vector2(-17, -14) * s, m + Vector2(17, -14) * s, m + Vector2(19, 14) * s, m + Vector2(-19, 14) * s,
			]), Color(0.2, 0.35, 0.7))
			for k in 4:
				ci.draw_rect(Rect2(m + Vector2(-19, -10 + k * 7) * s, Vector2(38, 2.5) * s), GOLD)
			Zeichnen.ellipse(ci, m + Vector2(0, -2) * s, Vector2(11, 14) * s, GOLD)
			ci.draw_circle(m + Vector2(-4, -4) * s, 1.8 * s, Color.BLACK)
			ci.draw_circle(m + Vector2(4, -4) * s, 1.8 * s, Color.BLACK)
			ci.draw_rect(Rect2(m + Vector2(-2, 10) * s, Vector2(4, 8) * s), Color(0.2, 0.35, 0.7))
		"totenbuch":  # Papyrusrolle
			ci.draw_rect(Rect2(m + Vector2(-16, -10) * s, Vector2(32, 20) * s), Color(0.95, 0.88, 0.65))
			ci.draw_circle(m + Vector2(-16, 0) * s, 10 * s, Color(0.85, 0.75, 0.5))
			ci.draw_circle(m + Vector2(16, 0) * s, 10 * s, Color(0.85, 0.75, 0.5))
			for k in 3:
				ci.draw_line(m + Vector2(-9, -5 + k * 5) * s, m + Vector2(9, -5 + k * 5) * s, Color(0.3, 0.2, 0.1), 1.2 * s)
