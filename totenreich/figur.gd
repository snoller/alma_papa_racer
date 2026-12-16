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
var blase_text := ""      # Sprechblase (Chat)
var blase_zeit := 0.0


# Sprechblase über dem Kopf zeigen (z.B. Chat-Nachricht)
func sage(text: String) -> void:
	blase_text = text
	blase_zeit = 6.0


func _ready() -> void:
	position = zustand.spieler[nummer]["position"]


func _process(delta: float) -> void:
	blase_zeit = maxf(blase_zeit - delta, 0.0)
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
	if blase_zeit > 0.0:
		_male_blase(schrift, fuss + Vector2(0, -122 * g))
	if taumeln > 0.3:
		draw_string_outline(schrift, fuss + Vector2(-50, -116 * g), "HEY!", HORIZONTAL_ALIGNMENT_CENTER, 100, 22, 6, Color.BLACK)
		draw_string(schrift, fuss + Vector2(-50, -116 * g), "HEY!", HORIZONTAL_ALIGNMENT_CENTER, 100, 22, Color(1, 0.9, 0.3))


func _male_blase(schrift: Font, unten: Vector2) -> void:
	var breite := 220.0
	var groesse := 17
	var text_groesse := schrift.get_multiline_string_size(blase_text, HORIZONTAL_ALIGNMENT_CENTER, breite, groesse)
	var kasten := Rect2(unten + Vector2(-text_groesse.x / 2.0 - 12, -text_groesse.y - 22), text_groesse + Vector2(24, 14))
	var alpha := clampf(blase_zeit, 0.0, 1.0)   # in der letzten Sekunde ausblenden
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(1, 1, 1, 0.95 * alpha)
	stil.border_color = Color(farbe, alpha)
	stil.set_border_width_all(3)
	stil.set_corner_radius_all(10)
	draw_style_box(stil, kasten)
	draw_colored_polygon(PackedVector2Array([  # kleiner Zipfel nach unten
		unten + Vector2(-8, -8), unten + Vector2(8, -8), unten + Vector2(0, 2),
	]), Color(1, 1, 1, 0.95 * alpha))
	draw_multiline_string(schrift, Vector2(kasten.position.x + 12, kasten.position.y + 7 + groesse),
		blase_text, HORIZONTAL_ALIGNMENT_CENTER, text_groesse.x, groesse, -1, Color(0.15, 0.08, 0.02, alpha))
