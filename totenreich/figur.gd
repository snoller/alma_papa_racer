extends Node2D
# Eine Spielfigur im alten Ägypten.
# Die Figur malt sich nur. WO sie ist und ob sie taumelt, steht im Spielzustand (dorf_zustand.gd).

const Zeichnen := preload("res://zeichnen.gd")

# Wird von dorf.gd gesetzt:
var zustand
var nummer := 0   # Spieler 0 oder 1
var farbe := Color.WHITE
var groesse := 1.0
var bart := false
var weich := false  # online: sanft zur neuen Position gleiten (der Server meldet sich nur 20 Mal pro Sekunde)

var schritt_zeit := 0.0   # nur für die Laufanimation


func _ready() -> void:
	position = zustand.spieler[nummer]["position"]


func _process(delta: float) -> void:
	var s: Dictionary = zustand.spieler[nummer]
	var neu: Vector2 = s["position"]
	# Läuft die Figur gerade? Dann hüpft sie beim Gehen.
	if neu.distance_to(position) > 0.5 and s["taumeln"] <= 0.3:
		schritt_zeit += delta
	else:
		schritt_zeit = 0.0
	if weich and neu.distance_to(position) < 200.0:
		position = position.lerp(neu, 1.0 - exp(-18.0 * delta))
	else:
		position = neu
	visible = not s["schlaeft"]
	queue_redraw()


func _draw() -> void:
	var s: Dictionary = zustand.spieler[nummer]
	var taumeln: float = s["taumeln"]
	var huepfen := -absf(sin(schritt_zeit * 14.0)) * 4.0
	var fuss := Vector2(0, huepfen)
	var g := groesse

	# Wer geschubst wird, wackelt hin und her
	if taumeln > 0.0:
		draw_set_transform(Vector2.ZERO, sin(taumeln * 25.0) * 0.3 * taumeln)
	Zeichnen.person(self, fuss, g, Color(0.97, 0.95, 0.88))
	if s["stossen"] > 0.0:  # Arme nach vorne zum Schubsen
		draw_rect(Rect2(fuss + Vector2(-22, -60) * g, Vector2(44, 6) * g), Zeichnen.HAUT)
	# Halskragen und Gürtel in der Spielerfarbe
	draw_rect(Rect2(fuss + Vector2(-10, -63) * g, Vector2(20, 6) * g), farbe)
	draw_rect(Rect2(fuss + Vector2(-9, -46) * g, Vector2(18, 3) * g), farbe)
	if bart:
		draw_rect(Rect2(fuss + Vector2(-2.5, -63) * g, Vector2(5, 8) * g), Zeichnen.HAAR)
	draw_set_transform(Vector2.ZERO, 0.0)

	# Name über dem Kopf
	var schrift := ThemeDB.fallback_font
	draw_string(schrift, fuss + Vector2(-50, -96 * g), s["name"], HORIZONTAL_ALIGNMENT_CENTER, 100, 16, farbe)
	if taumeln > 0.3:
		draw_string_outline(schrift, fuss + Vector2(-50, -116 * g), "HEY!", HORIZONTAL_ALIGNMENT_CENTER, 100, 22, 6, Color.BLACK)
		draw_string(schrift, fuss + Vector2(-50, -116 * g), "HEY!", HORIZONTAL_ALIGNMENT_CENTER, 100, 22, Color(1, 0.9, 0.3))
