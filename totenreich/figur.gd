extends Node2D
# Eine Spielfigur im alten Ägypten.

const Zeichnen := preload("res://zeichnen.gd")

var tempo := 230.0  # wie schnell man läuft

# Wird von dorf.gd gesetzt:
var spieler_name := ""
var farbe := Color.WHITE
var groesse := 1.0
var bart := false
var tasten := {}
var welt  # die Dorf-Welt, damit man nicht durch Häuser läuft

var darf_laufen := true
var schritt_zeit := 0.0


func _physics_process(delta: float) -> void:
	if not darf_laufen:
		return
	var richtung := Vector2.ZERO
	if Input.is_key_pressed(tasten["hoch"]):
		richtung.y -= 1
	if Input.is_key_pressed(tasten["runter"]):
		richtung.y += 1
	if Input.is_key_pressed(tasten["links"]):
		richtung.x -= 1
	if Input.is_key_pressed(tasten["rechts"]):
		richtung.x += 1

	if richtung != Vector2.ZERO:
		schritt_zeit += delta
		var neu := position + richtung.normalized() * tempo * delta
		position = welt.schiebe_raus(neu, 14.0)
	else:
		schritt_zeit = 0.0
	queue_redraw()


func _draw() -> void:
	# Beim Laufen hüpft die Figur ein bisschen
	var huepfen := -absf(sin(schritt_zeit * 14.0)) * 4.0
	var fuss := Vector2(0, huepfen)
	var s := groesse

	Zeichnen.person(self, fuss, s, Color(0.97, 0.95, 0.88))
	# Halskragen in der Spielerfarbe
	draw_rect(Rect2(fuss + Vector2(-10, -63) * s, Vector2(20, 6) * s), farbe)
	draw_rect(Rect2(fuss + Vector2(-9, -46) * s, Vector2(18, 3) * s), farbe)  # Gürtel
	if bart:
		draw_rect(Rect2(fuss + Vector2(-2.5, -63) * s, Vector2(5, 8) * s), Zeichnen.HAAR)

	# Name über dem Kopf
	var schrift := ThemeDB.fallback_font
	draw_string(schrift, fuss + Vector2(-50, -96 * s), spieler_name, HORIZONTAL_ALIGNMENT_CENTER, 100, 16, farbe)
