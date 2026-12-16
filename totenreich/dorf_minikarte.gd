extends Control
# DIE MINIKARTE IM DORF (eine pro Spieler)
# Zeigt das Dorf von oben: wo die Aufgaben sind (gelbes ! = noch offen, grüner Haken = erledigt),
# wo das Zuhause ist und wo beide Spieler gerade sind.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var breite := 210.0   # wie groß die Karte ist (die Höhe passt sich an)
# ================================================================

# Wird von dorf.gd gesetzt:
var zustand
var nummer := 0       # wessen Karte das ist

var uhr := 0.0
var massstab := 1.0


func _ready() -> void:
	massstab = breite / zustand.karte.groesse.x
	size = zustand.karte.groesse * massstab
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	uhr += delta
	queue_redraw()


func _p(ort: Vector2) -> Vector2:
	return ort * massstab


func _r(r: Rect2) -> Rect2:
	return Rect2(r.position * massstab, r.size * massstab)


func _draw() -> void:
	var karte = zustand.karte
	# Rahmen und Sand
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.93, 0.83, 0.6, 0.92)
	stil.border_color = Color(0.45, 0.3, 0.12)
	stil.set_border_width_all(3)
	stil.set_corner_radius_all(6)
	stil.shadow_color = Color(0, 0, 0, 0.35)
	stil.shadow_size = 5
	draw_style_box(stil, Rect2(Vector2(-4, -4), size + Vector2(8, 8)))
	# Nil und Felder
	draw_rect(Rect2(Vector2.ZERO, _p(Vector2(250, karte.groesse.y))), Color(0.2, 0.5, 0.8))
	for y in range(90, int(karte.groesse.y) - 100, 230):
		draw_rect(_r(Rect2(290, y, 250, 200)), Color(0.45, 0.68, 0.3))
	# Häuser, Tempel, Pyramiden
	for k in karte.haeuser.size():
		draw_rect(_r(karte.haeuser[k]), Color(0.65, 0.45, 0.28))
	draw_rect(_r(karte.tempel), Color(0.8, 0.68, 0.45))
	for p in karte.pyramiden:
		var mitte: Vector2 = p[0]
		var b: float = p[1]
		draw_colored_polygon(PackedVector2Array([_p(mitte + Vector2(-b, 0)), _p(mitte + Vector2(0, -b * 0.9)), _p(mitte + Vector2(b, 0))]),
			Color(0.85, 0.7, 0.4))

	# Zuhause (leuchtet, wenn alles erledigt ist)
	var tuer: Vector2 = _p(karte.haustuer())
	var fertig: bool = zustand.alles_erledigt(nummer)
	if fertig:
		draw_circle(tuer, 9 + 3 * sin(uhr * 5.0), Color(1, 1, 0.6, 0.6))
	_male_haus_zeichen(tuer + Vector2(0, -3), fertig)

	# Aufgaben
	var name: String = zustand.spieler[nummer]["name"]
	var schrift := ThemeDB.fallback_font
	for b in zustand.begegnungen:
		var ort: Vector2 = _p(b["daten"]["ort"])
		if name in b["erledigt_von"]:
			draw_circle(ort, 5, Color(0.2, 0.6, 0.25))
			draw_polyline(PackedVector2Array([ort + Vector2(-3, 0), ort + Vector2(-1, 2.5), ort + Vector2(3, -2.5)]), Color.WHITE, 1.5)
		else:
			var r := 6.0 + 1.5 * sin(uhr * 6.0)
			draw_circle(ort, r, Color(1, 0.85, 0.2))
			draw_arc(ort, r, 0, TAU, 16, Color(0.4, 0.25, 0.05), 1.5)
			draw_string(schrift, ort + Vector2(-5, 4.5), "!", HORIZONTAL_ALIGNMENT_CENTER, 10, 12, Color(0.3, 0.2, 0.05))

	# Spieler (der eigene zuletzt und größer)
	for i in zustand.spieler.size():
		if i != nummer:
			_male_spieler(i, 4.0)
	_male_spieler(nummer, 5.5)


func _male_spieler(i: int, r: float) -> void:
	var s: Dictionary = zustand.spieler[i]
	if s["schlaeft"]:
		return
	var ort: Vector2 = _p(s["position"])
	draw_circle(ort, r + 1.5, Color.WHITE)
	draw_circle(ort, r, Spiel.spieler[i]["farbe"])


func _male_haus_zeichen(m: Vector2, hell: bool) -> void:
	var farbe := Color(1, 0.95, 0.5) if hell else Color(1, 1, 1)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-6, -1), m + Vector2(0, -7), m + Vector2(6, -1)]), Color(0.6, 0.2, 0.15))
	draw_rect(Rect2(m + Vector2(-4.5, -1), Vector2(9, 7)), farbe)
	draw_rect(Rect2(m + Vector2(-4.5, -1), Vector2(9, 7)), Color(0.3, 0.15, 0.05), false, 1.0)
