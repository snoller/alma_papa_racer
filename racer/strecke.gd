extends Node2D
# Die Rennstrecke: Gras, Straße, Start/Ziel und Bäume.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var massstab := 2.2                 # wie groß die ganze Welt ist (1 = so groß wie der Bildschirm)
var strassen_breite := 150.0
var strassen_farbe := Color(0.33, 0.33, 0.36)
var rand_farbe := Color(0.95, 0.95, 0.95)
var gras_farbe := Color(0.32, 0.66, 0.27)
var baum_anzahl := 120

# Die Strecke als Punkte auf einem Blatt, das 1280 breit und 720 hoch ist.
# Die Punkte werden der Reihe nach verbunden, der letzte wieder mit dem ersten.
# Der erste Punkt ist Start und Ziel. x geht nach rechts, y geht nach UNTEN.
var punkte := [
	Vector2(420, 610),   # Start / Ziel
	Vector2(1000, 610),
	Vector2(1150, 510),
	Vector2(1150, 200),
	Vector2(1020, 110),
	Vector2(780, 110),
	Vector2(640, 300),   # die Delle oben in der Mitte
	Vector2(500, 110),
	Vector2(260, 110),
	Vector2(130, 230),
	Vector2(130, 480),
	Vector2(220, 610),
]
# ================================================================

var wegpunkte: Array[Vector2] = []   # die Punkte in echter Größe
var groesse := Vector2.ZERO          # wie groß die Welt ist
var baeume: Array[Vector2] = []


func _ready() -> void:
	for p in punkte:
		wegpunkte.append(p * massstab)
	groesse = Vector2(1280, 720) * massstab
	_pflanze_baeume()
	queue_redraw()


# Wie weit ist ein Punkt von der Straßenmitte weg?
func abstand_zur_strasse(punkt: Vector2) -> float:
	var kleinster := INF
	for i in wegpunkte.size():
		var a := wegpunkte[i]
		var b := wegpunkte[(i + 1) % wegpunkte.size()]
		var naechster := Geometry2D.get_closest_point_to_segment(punkt, a, b)
		kleinster = minf(kleinster, punkt.distance_to(naechster))
	return kleinster


func ist_auf_strasse(punkt: Vector2) -> bool:
	return abstand_zur_strasse(punkt) <= strassen_breite / 2.0


func _pflanze_baeume() -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 42  # gleiche Zahl = jedes Mal die gleichen Bäume
	var versuche := 0
	while baeume.size() < baum_anzahl and versuche < 5000:
		versuche += 1
		var ort := Vector2(zufall.randf_range(30, groesse.x - 30), zufall.randf_range(30, groesse.y - 30))
		if abstand_zur_strasse(ort) > strassen_breite / 2.0 + 45.0:
			baeume.append(ort)


func _draw() -> void:
	# Gras
	draw_rect(Rect2(Vector2.ZERO, groesse), gras_farbe)

	# Erst ein etwas breiterer weißer Rand, dann die graue Straße darüber
	_male_strasse(strassen_breite + 16.0, rand_farbe)
	_male_strasse(strassen_breite, strassen_farbe)

	# Gestrichelte Mittellinie
	for i in wegpunkte.size():
		var a := wegpunkte[i]
		var b := wegpunkte[(i + 1) % wegpunkte.size()]
		draw_dashed_line(a, b, Color(1, 1, 1, 0.5), 4.0, 24.0)

	# Start- und Ziellinie im Schachbrettmuster
	var richtung := (wegpunkte[1] - wegpunkte[0]).normalized()
	draw_set_transform(wegpunkte[0], richtung.angle())
	var kaestchen := 15.0
	var anzahl := int(strassen_breite / kaestchen)
	for k in anzahl:
		for reihe in 2:
			var c := Color.WHITE if (k + reihe) % 2 == 0 else Color.BLACK
			draw_rect(Rect2(reihe * kaestchen - kaestchen, -strassen_breite / 2.0 + k * kaestchen, kaestchen, kaestchen), c)
	draw_set_transform(Vector2.ZERO, 0.0)

	# Bäume
	for baum in baeume:
		draw_circle(baum + Vector2(5, 6), 26, Color(0, 0, 0, 0.2))  # Schatten
		draw_circle(baum, 26, Color(0.13, 0.45, 0.17))
		draw_circle(baum + Vector2(-7, -7), 13, Color(0.2, 0.58, 0.24))


func _male_strasse(breite: float, farbe: Color) -> void:
	for i in wegpunkte.size():
		var a := wegpunkte[i]
		var b := wegpunkte[(i + 1) % wegpunkte.size()]
		draw_line(a, b, farbe, breite)
		draw_circle(a, breite / 2.0, farbe)  # runde Ecken
