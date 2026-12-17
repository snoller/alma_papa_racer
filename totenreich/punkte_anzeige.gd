extends Control
# Punkte-Abzeichen während des Spiels (Dorf, Mumie, Duat):
#   PUNKTE 300         (gute und böse Taten, Fehler, Erwischtwerden)
#   Zeit 3:42 · Zeitbonus 1260   (der Bonus schrumpft jede Sekunde)
# Die Zahlen holt es sich selbst über Spiel.zwischenstand().

var zustand        # der Spielzustand des Levels
var platz := 0     # welcher Spieler
var farbe := Color(0.95, 0.3, 0.6)

var _punkte_vorher := 0
var _wackeln := 0.0


func _ready() -> void:
	size = Vector2(236, 62)
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_wackeln = maxf(_wackeln - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if zustand == null:
		return
	var stand := Spiel.zwischenstand(zustand, platz)
	if stand.is_empty():
		return
	var punkte := int(stand["punkte"])
	if punkte != _punkte_vorher:   # kurz aufleuchten, wenn sich die Punkte ändern
		_wackeln = 0.6 if _punkte_vorher != 0 or punkte != 0 else 0.0
		_punkte_vorher = punkte
	var schrift := ThemeDB.fallback_font
	var gold := Color(1.0, 0.82, 0.15)

	var kasten := StyleBoxFlat.new()
	kasten.set_corner_radius_all(14)
	kasten.bg_color = Color(0, 0, 0, 0.45)
	draw_style_box(kasten, Rect2(Vector2(4, 5), size))
	kasten.bg_color = Color(0.22, 0.08, 0.38)
	kasten.border_color = gold.lerp(Color.WHITE, _wackeln)
	kasten.set_border_width_all(4)
	draw_style_box(kasten, Rect2(Vector2.ZERO, size))

	# Punkte groß, rot wenn unter null
	draw_string(schrift, Vector2(14, 21), "PUNKTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	var zahl_farbe := gold if punkte >= 0 else Color(1, 0.45, 0.4)
	draw_string_outline(schrift, Vector2(80, 26), str(punkte), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0.3, 0.1, 0))
	draw_string(schrift, Vector2(80, 26), str(punkte), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, zahl_farbe.lerp(Color.WHITE, _wackeln))
	# Zeit und schrumpfender Zeitbonus
	var unten := "Zeit %s  ·  Zeitbonus %d" % [Spiel.zeit_text(stand["zeit"]), int(stand["bonus"])]
	draw_string(schrift, Vector2(14, 50), unten, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 15, Color(0.75, 1, 0.75) if int(stand["bonus"]) > 0 else Color(1, 1, 1, 0.6))
