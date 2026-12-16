extends Node2D
# Eine BA-SEELE: ein Vogel mit dem Kopf des Menschen.
# So stellten sich die alten Ägypter die Seele vor, die nach dem Tod herumfliegen kann.
# Die Figur malt sich nur. Wo sie ist, steht im Spielzustand (mumie_zustand.gd oder duat_zustand.gd).

const Zeichnen := preload("res://zeichnen.gd")
const Dinge := preload("res://dinge.gd")

# Wird vom Level gesetzt:
var zustand
var nummer := 0
var farbe := Color.WHITE
var bart := false
var weich := false

var flattern := 0.0
var blase_text := ""
var blase_zeit := 0.0


func sage(text: String) -> void:
	blase_text = text
	blase_zeit = 6.0


func _ready() -> void:
	position = zustand.spieler[nummer]["position"]
	z_index = 10


func _process(delta: float) -> void:
	blase_zeit = maxf(blase_zeit - delta, 0.0)
	var s: Dictionary = zustand.spieler[nummer]
	var neu: Vector2 = s["position"]
	var bewegt := neu.distance_to(position) > 0.5
	flattern += delta * (16.0 if bewegt else 5.0)
	if weich and neu.distance_to(position) < 200.0:
		position = position.lerp(neu, 1.0 - exp(-18.0 * delta))
	else:
		position = neu
	visible = not s.get("angekommen", false)
	queue_redraw()


func _draw() -> void:
	var s: Dictionary = zustand.spieler[nummer]
	var schweben := sin(flattern * 0.5) * 4.0
	var m := Vector2(0, -40 + schweben)
	var schreck: float = s.get("schreck", 0.0)
	if schreck > 0.0:
		draw_set_transform(Vector2.ZERO, sin(schreck * 30.0) * 0.4 * schreck)

	Zeichnen.ellipse(self, Vector2(0, 0), Vector2(16, 5), Color(0, 0, 0, 0.25))  # Schatten am Boden
	# Flügel (schlagen auf und ab)
	var schlag := sin(flattern) * 14.0
	var fluegel := farbe.lerp(Color(0.55, 0.4, 0.25), 0.45)
	for seite in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([
			m + Vector2(seite * 8, 2), m + Vector2(seite * 40, -8 + schlag), m + Vector2(seite * 34, 8 + schlag * 0.5), m + Vector2(seite * 8, 14),
		]), fluegel)
		for k in 3:  # Federstriche
			draw_line(m + Vector2(seite * (16 + k * 7), 2 + schlag * (0.3 + k * 0.2)),
				m + Vector2(seite * (18 + k * 7), 10 + schlag * 0.3), fluegel.darkened(0.3), 1.5)
	# Vogelkörper und Schwanz
	Zeichnen.ellipse(self, m + Vector2(0, 10), Vector2(13, 17), fluegel.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([m + Vector2(-7, 24), m + Vector2(7, 24), m + Vector2(0, 36)]), fluegel.darkened(0.25))
	# Vogelbeine
	draw_line(m + Vector2(-4, 26), m + Vector2(-5, 36), Color(0.85, 0.6, 0.2), 2)
	draw_line(m + Vector2(4, 26), m + Vector2(5, 36), Color(0.85, 0.6, 0.2), 2)
	# Halskragen in der Spielerfarbe
	draw_rect(Rect2(m + Vector2(-10, -6), Vector2(20, 6)), farbe)
	# Menschenkopf
	draw_circle(m + Vector2(0, -20), 12, Zeichnen.HAAR)
	draw_rect(Rect2(m + Vector2(-12, -20), Vector2(24, 13)), Zeichnen.HAAR)
	draw_circle(m + Vector2(0, -15), 9, Zeichnen.HAUT)
	draw_circle(m + Vector2(-3.5, -16), 1.6, Color.BLACK)
	draw_circle(m + Vector2(3.5, -16), 1.6, Color.BLACK)
	if bart:
		draw_rect(Rect2(m + Vector2(-2.5, -7), Vector2(5, 8)), Zeichnen.HAAR)
	draw_set_transform(Vector2.ZERO, 0.0)

	# Was trägt die Seele gerade?
	var traegt: String = s.get("traegt", "")
	if not traegt.is_empty():
		Dinge.male(self, traegt, m + Vector2(0, -52), 0.9)

	var schrift := ThemeDB.fallback_font
	draw_string_outline(schrift, m + Vector2(-50, -36), s["name"], HORIZONTAL_ALIGNMENT_CENTER, 100, 16, 4, Color.BLACK)
	draw_string(schrift, m + Vector2(-50, -36), s["name"], HORIZONTAL_ALIGNMENT_CENTER, 100, 16, farbe)
	if schreck > 0.3:
		draw_string_outline(schrift, m + Vector2(-60, -80), "AUTSCH!", HORIZONTAL_ALIGNMENT_CENTER, 120, 22, 6, Color.BLACK)
		draw_string(schrift, m + Vector2(-60, -80), "AUTSCH!", HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color(1, 0.4, 0.3))
	if blase_zeit > 0.0:
		_male_blase(schrift, m + Vector2(0, -70))


func _male_blase(schrift: Font, unten: Vector2) -> void:
	var breite := 220.0
	var groesse := 17
	var text_groesse := schrift.get_multiline_string_size(blase_text, HORIZONTAL_ALIGNMENT_CENTER, breite, groesse)
	var kasten := Rect2(unten + Vector2(-text_groesse.x / 2.0 - 12, -text_groesse.y - 22), text_groesse + Vector2(24, 14))
	var alpha := clampf(blase_zeit, 0.0, 1.0)
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(1, 1, 1, 0.95 * alpha)
	stil.border_color = Color(farbe, alpha)
	stil.set_border_width_all(3)
	stil.set_corner_radius_all(10)
	draw_style_box(stil, kasten)
	draw_multiline_string(schrift, Vector2(kasten.position.x + 12, kasten.position.y + 7 + groesse),
		blase_text, HORIZONTAL_ALIGNMENT_CENTER, text_groesse.x, groesse, -1, Color(0.15, 0.08, 0.02, alpha))
