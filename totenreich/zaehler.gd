extends Control
# Knalliges Abzeichen, das zählt, wie viele Begegnungen man schon hatte.
# Wie in einem Browser-Spiel: Goldrahmen, große Zahl, Fortschrittsleiste und "+1"-Pop.

var farbe := Color(0.95, 0.3, 0.6)   # Spielerfarbe (für das runde Symbol links)
var wert := 0
var maximum := 8

var plus_eins := 0.0   # Zeit für die fliegende "+1"
var zeit := 0.0        # für das Blinken, wenn alles geschafft ist


func _ready() -> void:
	size = Vector2(236, 74)
	pivot_offset = size / 2.0


func setze(neuer_wert: int, neues_maximum: int) -> void:
	var mehr := neuer_wert > wert
	wert = neuer_wert
	maximum = neues_maximum
	if mehr:
		plus_eins = 1.0
		# Pop! Kurz groß werden und zurückfedern
		var pop := create_tween()
		pop.tween_property(self, "scale", Vector2(1.3, 1.3), 0.1)
		pop.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _process(delta: float) -> void:
	zeit += delta
	if plus_eins > 0.0:
		plus_eins = maxf(plus_eins - delta, 0.0)
	if plus_eins > 0.0 or wert >= maximum:
		queue_redraw()


func _draw() -> void:
	var schrift := ThemeDB.fallback_font
	var fertig := wert >= maximum
	var gold := Color(1.0, 0.82, 0.15)
	var rahmen := gold
	if fertig:  # Regenbogen-Blinken
		rahmen = Color.from_hsv(fmod(zeit * 0.6, 1.0), 0.8, 1.0)

	# Schatten und Kasten
	var kasten := StyleBoxFlat.new()
	kasten.set_corner_radius_all(16)
	kasten.bg_color = Color(0, 0, 0, 0.45)
	draw_style_box(kasten, Rect2(Vector2(4, 6), size))
	kasten.bg_color = Color(0.22, 0.08, 0.38)
	kasten.border_color = rahmen
	kasten.set_border_width_all(4)
	draw_style_box(kasten, Rect2(Vector2.ZERO, size))
	# Glanz oben
	var glanz := StyleBoxFlat.new()
	glanz.set_corner_radius_all(12)
	glanz.bg_color = Color(1, 1, 1, 0.12)
	draw_style_box(glanz, Rect2(Vector2(6, 6), Vector2(size.x - 12, 22)))

	# Rundes Symbol links mit Ankh (dem ägyptischen Lebenszeichen)
	var mitte := Vector2(36, 37)
	draw_circle(mitte, 25, rahmen)
	draw_circle(mitte, 21, farbe)
	var weiss := Color.WHITE
	draw_arc(mitte + Vector2(0, -9), 6.5, 0, TAU, 20, weiss, 3.5)
	draw_rect(Rect2(mitte + Vector2(-2, -3), Vector2(4, 19)), weiss)
	draw_rect(Rect2(mitte + Vector2(-9, 0), Vector2(18, 4)), weiss)

	# Überschrift und große Zahl
	draw_string(schrift, Vector2(70, 22), "BEGEGNUNGEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.85))
	var zahl := "%d / %d" % [wert, maximum]
	draw_string_outline(schrift, Vector2(70, 50), zahl, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 7, Color(0.3, 0.1, 0.0))
	draw_string(schrift, Vector2(70, 50), zahl, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, gold)
	if fertig:
		draw_string_outline(schrift, Vector2(160, 50), "FERTIG!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color.BLACK)
		draw_string(schrift, Vector2(160, 50), "FERTIG!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, rahmen)

	# Fortschrittsleiste: ein Kästchen pro Begegnung
	var breite := (size.x - 82.0) / maximum
	for k in maximum:
		var feld := Rect2(Vector2(70 + k * breite, 56), Vector2(breite - 3, 9))
		if k < wert:
			draw_rect(feld, Color(0.3, 0.95, 0.35))
			draw_rect(Rect2(feld.position, Vector2(feld.size.x, 3)), Color(0.75, 1, 0.75))
		else:
			draw_rect(feld, Color(0.1, 0.03, 0.18))

	# Fliegende "+1"
	if plus_eins > 0.0:
		var hoehe := (1.0 - plus_eins) * 30.0
		var durchsichtig := Color(0.4, 1, 0.4, plus_eins)
		draw_string_outline(schrift, Vector2(size.x - 48, 20 - hoehe), "+1", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0, 0.2, 0, plus_eins))
		draw_string(schrift, Vector2(size.x - 48, 20 - hoehe), "+1", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, durchsichtig)
