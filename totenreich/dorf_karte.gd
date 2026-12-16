extends RefCounted
# DIE KARTE VOM DORF
# Hier steht nur, WO etwas ist: Häuser, Tempel, Pyramiden, Palmen und wo man nicht hinlaufen kann.
# Wie alles aussieht, malt dorf_welt.gd.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var groesse := Vector2(2400, 1600)

# Häuser: Rect2(x, y, breite, höhe)
var haeuser: Array[Rect2] = [
	Rect2(680, 260, 190, 140),
	Rect2(940, 230, 170, 150),
	Rect2(1240, 240, 160, 130),
	Rect2(680, 980, 200, 140),
	Rect2(1000, 1120, 180, 140),
	Rect2(1330, 1080, 190, 150),
]
var zuhause := 1  # welches Haus aus der Liste euer Zuhause ist (0 = das erste)
var tempel := Rect2(1740, 100, 440, 270)
# Pyramiden: [Mitte unten, halbe Breite]
var pyramiden := [
	[Vector2(1930, 1520), 170.0],
	[Vector2(2180, 1460), 250.0],
]
var palmen: Array[Vector2] = [
	Vector2(300, 220), Vector2(330, 700), Vector2(295, 1120), Vector2(560, 1480),
	Vector2(1460, 470), Vector2(1180, 1420), Vector2(2080, 760), Vector2(1700, 700),
	Vector2(620, 520), Vector2(1600, 1380),
]
var sphinx := Vector2(1690, 1180)   # wo die Sphinx liegt (unten Mitte)
# ================================================================

var hindernisse: Array[Rect2] = []


func _init() -> void:
	hindernisse.append(Rect2(0, 0, 250, groesse.y))  # in den Nil fällt man nicht
	hindernisse.append_array(haeuser)
	hindernisse.append(tempel)
	hindernisse.append(Rect2(sphinx.x - 55, sphinx.y - 45, 110, 45))
	for p in pyramiden:
		var mitte: Vector2 = p[0]
		var b: float = p[1]
		hindernisse.append(Rect2(mitte.x - b * 0.7, mitte.y - b * 0.6, b * 1.4, b * 0.6))


# Der Punkt vor der Tür vom Zuhause
func haustuer() -> Vector2:
	var h := haeuser[zuhause]
	return Vector2(h.position.x + h.size.x / 2.0, h.end.y + 22)


# Schiebt einen Punkt aus allen Hindernissen heraus (damit man nicht durch Wände läuft).
func schiebe_raus(p: Vector2, radius: float) -> Vector2:
	p = p.clamp(Vector2(radius, radius + 60), groesse - Vector2(radius, radius))
	for h in hindernisse:
		var g := h.grow(radius)
		if g.has_point(p):
			var links := p.x - g.position.x
			var rechts := g.end.x - p.x
			var oben := p.y - g.position.y
			var unten := g.end.y - p.y
			var kleinster := minf(minf(links, rechts), minf(oben, unten))
			if kleinster == links:
				p.x = g.position.x
			elif kleinster == rechts:
				p.x = g.end.x
			elif kleinster == oben:
				p.y = g.position.y
			else:
				p.y = g.end.y
	return p
