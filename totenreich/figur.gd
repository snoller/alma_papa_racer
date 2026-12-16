extends Node2D
# Eine Spielfigur im alten Ägypten.

const Zeichnen := preload("res://zeichnen.gd")

var tempo := 230.0  # wie schnell man läuft

# Wird von dorf.gd gesetzt:
var spieler_name := ""
var farbe := Color.WHITE
var groesse := 1.0
var bart := false
var nummer := 0   # Spieler 0 oder 1 (für Tastatur und Controller)
var welt  # die Dorf-Welt, damit man nicht durch Häuser läuft

var darf_laufen := true
var schritt_zeit := 0.0

# Schubsen
var schubs := Vector2.ZERO   # wie schnell man gerade weggeschubst wird
var taumeln := 0.0           # Sekunden, die man noch taumelt
var stossen := 0.0           # Sekunden, die man noch die Arme ausstreckt
var schubs_pause := 0.0      # man kann nicht dauernd schubsen


func wird_geschubst(richtung: Vector2) -> void:
	schubs = richtung.normalized() * 650.0
	taumeln = 0.8


func _physics_process(delta: float) -> void:
	schubs_pause = maxf(schubs_pause - delta, 0.0)
	stossen = maxf(stossen - delta, 0.0)
	taumeln = maxf(taumeln - delta, 0.0)
	if schubs.length() > 5.0:
		position = welt.schiebe_raus(position + schubs * delta, 14.0)
		schubs = schubs.move_toward(Vector2.ZERO, 1400.0 * delta)
	if taumeln > 0.0 or stossen > 0.0:
		queue_redraw()

	if not darf_laufen or taumeln > 0.3:
		return
	# Tastatur oder Stick. Mit dem Stick: wenig drücken = langsam gehen.
	var richtung := Input.get_vector(
		Spiel.aktion(nummer, "links"), Spiel.aktion(nummer, "rechts"),
		Spiel.aktion(nummer, "hoch"), Spiel.aktion(nummer, "runter"))

	if richtung != Vector2.ZERO:
		schritt_zeit += delta * richtung.length()
		var neu := position + richtung * tempo * delta
		position = welt.schiebe_raus(neu, 14.0)
	else:
		schritt_zeit = 0.0
	queue_redraw()


func _draw() -> void:
	# Beim Laufen hüpft die Figur ein bisschen
	var huepfen := -absf(sin(schritt_zeit * 14.0)) * 4.0
	var fuss := Vector2(0, huepfen)
	var s := groesse

	# Wer geschubst wird, wackelt hin und her
	if taumeln > 0.0:
		draw_set_transform(Vector2.ZERO, sin(taumeln * 25.0) * 0.3 * taumeln)
	Zeichnen.person(self, fuss, s, Color(0.97, 0.95, 0.88))
	if stossen > 0.0:  # Arme nach vorne zum Schubsen
		draw_rect(Rect2(fuss + Vector2(-22, -60) * s, Vector2(44, 6) * s), Zeichnen.HAUT)
	# Halskragen in der Spielerfarbe
	draw_rect(Rect2(fuss + Vector2(-10, -63) * s, Vector2(20, 6) * s), farbe)
	draw_rect(Rect2(fuss + Vector2(-9, -46) * s, Vector2(18, 3) * s), farbe)  # Gürtel
	if bart:
		draw_rect(Rect2(fuss + Vector2(-2.5, -63) * s, Vector2(5, 8) * s), Zeichnen.HAAR)

	draw_set_transform(Vector2.ZERO, 0.0)

	# Name über dem Kopf
	var schrift := ThemeDB.fallback_font
	draw_string(schrift, fuss + Vector2(-50, -96 * s), spieler_name, HORIZONTAL_ALIGNMENT_CENTER, 100, 16, farbe)
	if taumeln > 0.3:
		draw_string_outline(schrift, fuss + Vector2(-50, -116 * s), "HEY!", HORIZONTAL_ALIGNMENT_CENTER, 100, 22, 6, Color.BLACK)
		draw_string(schrift, fuss + Vector2(-50, -116 * s), "HEY!", HORIZONTAL_ALIGNMENT_CENTER, 100, 22, Color(1, 0.9, 0.3))
