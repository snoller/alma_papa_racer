extends Control
# Kleine Karte oben in der Mitte: zeigt die ganze Strecke und wo die Autos sind.

var strecke   # wird von main.gd gesetzt
var autos := []


func _process(_delta: float) -> void:
	queue_redraw()  # jedes Bild neu malen, weil die Autos sich bewegen


func _draw() -> void:
	if strecke == null:
		return
	var faktor: float = size.x / strecke.groesse.x

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.2, 0.1, 0.92))
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, false, 4.0)  # Rahmen

	# Strecke als dicke graue Linie
	var linie := PackedVector2Array()
	for p in strecke.wegpunkte:
		linie.append(p * faktor)
	linie.append(strecke.wegpunkte[0] * faktor)
	draw_polyline(linie, Color(0.8, 0.8, 0.85), maxf(3.0, strecke.strassen_breite * faktor))

	# Start/Ziel als weißer Punkt
	draw_circle(strecke.wegpunkte[0] * faktor, 4, Color.WHITE)

	# Die Autos als bunte Punkte
	for auto in autos:
		draw_circle(auto.position * faktor, 7, Color.BLACK)
		draw_circle(auto.position * faktor, 5, auto.farbe)
