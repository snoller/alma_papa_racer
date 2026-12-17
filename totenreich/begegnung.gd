extends Node2D
# Eine Begegnung im Dorf: eine Person, ein Tier oder ein Ort,
# bei dem man sich entscheiden muss. Gut oder böse?
# Diese Datei malt die Begegnung nur. Die Texte und wer schon da war,
# stehen im Spielzustand (dorf_zustand.gd).

const Zeichnen := preload("res://zeichnen.gd")

# Wird von dorf.gd gesetzt:
var zustand
var nummer := 0

var daten := {}
var zeit := 0.0


func _ready() -> void:
	daten = zustand.begegnungen[nummer]["daten"]
	position = daten["ort"]


func _process(delta: float) -> void:
	if daten["art"] == "mobbing":  # diese Szene bewegt sich
		zeit += delta
		queue_redraw()


func _draw() -> void:
	match daten["art"]:
		"mobbing":
			var wackeln := sin(zeit * 6.0) * 7.0
			# Murmeln auf dem Boden
			for k in 6:
				var farbe := Color.from_hsv(k / 6.0, 0.7, 0.95)
				draw_circle(Vector2(-55 + k * 22, 18 + (k % 2) * 8), 4, farbe)
			# Großer Junge hinten
			Zeichnen.person(self, Vector2(0, -38), 1.0, Color(0.55, 0.25, 0.2))
			# Der Kleine in der Mitte, wird hin und her geschubst
			Zeichnen.person(self, Vector2(wackeln, 0), 0.6, Color(0.6, 0.8, 0.95))
			draw_circle(Vector2(wackeln - 6, -42), 2.2, Color(0.4, 0.7, 1.0))  # Tränen
			draw_circle(Vector2(wackeln + 6, -40), 2.2, Color(0.4, 0.7, 1.0))
			# Zwei große Jungs links und rechts, Arme zum Kleinen ausgestreckt
			for seite in [-1, 1]:
				var fuss := Vector2(seite * 44, 10)
				Zeichnen.person(self, fuss, 1.0, Color(0.35, 0.3, 0.5) if seite < 0 else Color(0.3, 0.45, 0.3))
				var arm_ende: float = wackeln - seite * 4.0
				var schulter := fuss + Vector2(-seite * 10, -55)
				draw_line(schulter, Vector2(arm_ende, -32), Zeichnen.HAUT, 5)
			# Spott-Sprechblase
			draw_string_outline(ThemeDB.fallback_font, Vector2(-80, -112), "Töpfer-Tölpel!", HORIZONTAL_ALIGNMENT_CENTER, 160, 15, 5, Color.WHITE)
			draw_string(ThemeDB.fallback_font, Vector2(-80, -112), "Töpfer-Tölpel!", HORIZONTAL_ALIGNMENT_CENTER, 160, 15, Color(0.6, 0.1, 0.1))
		"bettler":
			Zeichnen.person(self, Vector2.ZERO, 0.9, Color(0.6, 0.58, 0.55))
			Zeichnen.ellipse(self, Vector2(22, -4), Vector2(11, 5), Color(0.5, 0.32, 0.18))  # Schale
		"markt":
			Zeichnen.person(self, Vector2(0, -20), 0.9, Color(0.85, 0.4, 0.2))  # Händler
			draw_rect(Rect2(-60, -40, 120, 40), Color(0.55, 0.36, 0.2))       # Tisch
			for k in 6:
				draw_circle(Vector2(-45 + k * 18, -44), 7, Color(0.45, 0.2, 0.4))  # Feigen
			draw_line(Vector2(-58, -40), Vector2(-58, -115), Color(0.4, 0.25, 0.12), 4)
			draw_line(Vector2(58, -40), Vector2(58, -115), Color(0.4, 0.25, 0.12), 4)
			for k in 6:  # gestreiftes Sonnendach
				var farbe := Color(0.85, 0.2, 0.2) if k % 2 == 0 else Color(0.97, 0.95, 0.88)
				draw_rect(Rect2(-66 + k * 22, -128, 22, 18), farbe)
		"esel":
			var grau := Color(0.55, 0.52, 0.5)
			for x in [-22, -10, 12, 24]:
				draw_rect(Rect2(x - 3, -22, 6, 22), grau.darkened(0.2))
			Zeichnen.ellipse(self, Vector2(0, -30), Vector2(34, 16), grau)
			Zeichnen.ellipse(self, Vector2(38, -46), Vector2(13, 9), grau)
			draw_rect(Rect2(30, -68, 5, 16), grau)
			draw_rect(Rect2(38, -68, 5, 16), grau)
			draw_circle(Vector2(42, -48), 2, Color.BLACK)
			Zeichnen.ellipse(self, Vector2(-12, -48), Vector2(14, 11), Color(0.7, 0.55, 0.3))  # Säcke
			Zeichnen.ellipse(self, Vector2(12, -48), Vector2(14, 11), Color(0.65, 0.5, 0.28))
		"kind":
			Zeichnen.person(self, Vector2.ZERO, 0.62, Color(0.5, 0.75, 0.95))
			draw_circle(Vector2(-7, -40), 2.5, Color(0.4, 0.7, 1.0))  # Tränen
			draw_circle(Vector2(7, -38), 2.5, Color(0.4, 0.7, 1.0))
		"schreiber":
			Zeichnen.person(self, Vector2.ZERO, 0.95, Color(0.97, 0.95, 0.88))
			draw_rect(Rect2(-18, -52, 36, 14), Color(0.95, 0.88, 0.65))  # Papyrusrolle
			draw_line(Vector2(-12, -45), Vector2(12, -45), Color(0.3, 0.2, 0.1), 1.5)
		"tempel":
			draw_rect(Rect2(-45, -30, 90, 30), Color(0.7, 0.68, 0.64))  # Opfertisch
			Zeichnen.ellipse(self, Vector2(-22, -36), Vector2(14, 8), Color(0.85, 0.65, 0.35))
			Zeichnen.ellipse(self, Vector2(4, -38), Vector2(14, 8), Color(0.8, 0.6, 0.3))
			draw_circle(Vector2(26, -36), 7, Color(0.9, 0.5, 0.15))
			draw_circle(Vector2(34, -40), 6, Color(0.5, 0.2, 0.4))
		"kanal":
			draw_rect(Rect2(-90, -18, 180, 36), Color(0.25, 0.55, 0.85))
			draw_rect(Rect2(-8, -26, 16, 52), Color(0.5, 0.33, 0.17))  # Holzbrett
		"katze":
			var fell := Color(0.15, 0.13, 0.12)
			Zeichnen.ellipse(self, Vector2(0, -10), Vector2(16, 10), fell)
			draw_circle(Vector2(15, -20), 8, fell)
			draw_colored_polygon(PackedVector2Array([Vector2(9, -25), Vector2(11, -34), Vector2(15, -27)]), fell)
			draw_colored_polygon(PackedVector2Array([Vector2(16, -27), Vector2(20, -34), Vector2(22, -24)]), fell)
			draw_line(Vector2(-15, -10), Vector2(-26, -26), fell, 4)  # Schwanz
			draw_circle(Vector2(18, -21), 1.8, Color(0.95, 0.8, 0.2))  # Auge
			draw_circle(Vector2(10, -22), 1.5, Color(0.95, 0.75, 0.2))  # Ohrring

	# Gelbes Ausrufezeichen, solange noch nicht alle hier waren
	var noch_offen := false   # Sethi zählt hier nicht mit: das "!" ist für die Menschen
	for s in Spiel.mitspieler():
		if not s["name"] in zustand.begegnungen[nummer]["erledigt_von"]:
			noch_offen = true
	if noch_offen:
		draw_circle(Vector2(0, -140), 14, Color(1, 0.85, 0.2))
		draw_circle(Vector2(0, -140), 14, Color(0.4, 0.25, 0.05), false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(-20, -132), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Color(0.3, 0.2, 0.05))
