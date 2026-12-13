extends Node2D
# Das Dorf am Nil: Fluss, Felder, Häuser, Tempel, Pyramiden und Palmen.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var groesse := Vector2(2400, 1600)
var sand := Color(0.93, 0.83, 0.6)
var weg_farbe := Color(0.97, 0.9, 0.72)
var nil_farbe := Color(0.2, 0.5, 0.8)
var feld_farbe := Color(0.45, 0.68, 0.3)
var lehm := Color(0.76, 0.58, 0.4)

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
# ================================================================

var hindernisse: Array[Rect2] = []
var schlaefer := 0  # wie viele gerade im Haus schlafen (dann gibt es Zzz)
var kronen: Node2D  # Palmenkronen werden ÜBER den Figuren gemalt


func _ready() -> void:
	hindernisse.append(Rect2(0, 0, 250, groesse.y))  # in den Nil fällt man nicht
	hindernisse.append_array(haeuser)
	hindernisse.append(tempel)
	for p in pyramiden:
		var mitte: Vector2 = p[0]
		var b: float = p[1]
		hindernisse.append(Rect2(mitte.x - b * 0.7, mitte.y - b * 0.6, b * 1.4, b * 0.6))

	kronen = Node2D.new()
	kronen.z_index = 5
	add_child(kronen)
	kronen.draw.connect(_male_kronen)
	queue_redraw()


# Der Punkt vor der Tür vom Zuhause
func haustuer() -> Vector2:
	var h := haeuser[zuhause]
	return Vector2(h.position.x + h.size.x / 2.0, h.end.y + 22)


func setze_schlaefer(anzahl: int) -> void:
	schlaefer = anzahl
	queue_redraw()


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


func _draw() -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 7

	# Sand
	draw_rect(Rect2(Vector2.ZERO, groesse), sand)
	for i in 300:  # kleine Steinchen
		var ort := Vector2(zufall.randf_range(260, groesse.x), zufall.randf_range(0, groesse.y))
		draw_circle(ort, zufall.randf_range(1.5, 3.5), sand.darkened(0.12))

	# Wege
	draw_line(Vector2(520, 660), Vector2(1960, 660), weg_farbe, 70)
	draw_line(Vector2(1960, 380), Vector2(1960, 1000), weg_farbe, 70)
	draw_line(Vector2(930, 660), Vector2(930, 1300), weg_farbe, 60)
	draw_line(Vector2(1100, 660), Vector2(1100, 400), weg_farbe, 60)

	_male_nil(zufall)
	_male_felder()
	for h in haeuser:
		_male_haus(h)
	_male_zuhause_schild()
	_male_tempel()
	for p in pyramiden:
		_male_pyramide(p[0], p[1])
	for p in palmen:  # Stämme (die Kronen kommen später, über den Figuren)
		draw_line(p, p + Vector2(4, -40), Color(0.45, 0.3, 0.15), 9)
		draw_line(p + Vector2(4, -40), p + Vector2(12, -80), Color(0.45, 0.3, 0.15), 8)


func _male_nil(zufall: RandomNumberGenerator) -> void:
	var ufer := PackedVector2Array()
	var wasser := PackedVector2Array()
	ufer.append(Vector2(0, 0))
	wasser.append(Vector2(0, 0))
	for y in range(0, int(groesse.y) + 1, 50):
		var welle := sin(y * 0.01) * 12.0
		ufer.append(Vector2(272 + welle, y))
		wasser.append(Vector2(250 + welle, y))
	ufer.append(Vector2(0, groesse.y))
	wasser.append(Vector2(0, groesse.y))
	draw_colored_polygon(ufer, Color(0.5, 0.4, 0.25))   # schlammiges Ufer
	draw_colored_polygon(wasser, nil_farbe)
	for i in 60:  # Wellen
		var ort := Vector2(zufall.randf_range(20, 220), zufall.randf_range(0, groesse.y))
		draw_line(ort, ort + Vector2(18, 0), nil_farbe.lightened(0.3), 2)

	# Ein Segelboot (Feluke)
	var boot := Vector2(120, 520)
	draw_colored_polygon(PackedVector2Array([
		boot + Vector2(-45, 0), boot + Vector2(45, 0), boot + Vector2(30, 14), boot + Vector2(-30, 14),
	]), Color(0.5, 0.32, 0.18))
	draw_line(boot, boot + Vector2(0, -70), Color(0.4, 0.25, 0.12), 3)
	draw_colored_polygon(PackedVector2Array([
		boot + Vector2(2, -70), boot + Vector2(40, -8), boot + Vector2(2, -8),
	]), Color(0.97, 0.95, 0.88))

	# Papyrus am Ufer
	for y in range(80, int(groesse.y), 170):
		var fuss := Vector2(262, y)
		for k in 3:
			var spitze := fuss + Vector2(-12 + k * 12, -38 - k * 4)
			draw_line(fuss, spitze, Color(0.25, 0.5, 0.2), 2)
			draw_circle(spitze, 5, Color(0.35, 0.6, 0.25))


func _male_felder() -> void:
	for y in range(90, int(groesse.y) - 100, 230):
		var feld := Rect2(290, y, 250, 200)
		draw_rect(feld, feld_farbe)
		for reihe in range(int(feld.position.y) + 15, int(feld.end.y), 22):
			draw_line(Vector2(feld.position.x + 8, reihe), Vector2(feld.end.x - 8, reihe), feld_farbe.darkened(0.2), 3)


func _male_haus(h: Rect2) -> void:
	draw_rect(Rect2(h.position + Vector2(8, 10), h.size), Color(0, 0, 0, 0.15))  # Schatten
	draw_rect(h, lehm)
	draw_rect(Rect2(h.position, Vector2(h.size.x, 16)), lehm.lightened(0.2))  # Dachkante
	var tuer := Rect2(h.position.x + h.size.x / 2.0 - 16, h.end.y - 46, 32, 46)
	draw_rect(tuer, Color(0.3, 0.2, 0.12))
	draw_rect(Rect2(h.position.x + 22, h.position.y + 40, 22, 18), Color(0.25, 0.17, 0.1))
	draw_rect(Rect2(h.end.x - 44, h.position.y + 40, 22, 18), Color(0.25, 0.17, 0.1))


func _male_zuhause_schild() -> void:
	var h := haeuser[zuhause]
	var schrift := ThemeDB.fallback_font
	# Holzschild über der Tür
	var schild := Rect2(h.position.x + h.size.x / 2.0 - 52, h.end.y - 82, 104, 28)
	draw_rect(schild, Color(0.5, 0.32, 0.15))
	draw_rect(schild, Color(0.3, 0.18, 0.08), false, 3.0)
	draw_string(schrift, schild.position + Vector2(0, 21), "Zuhause", HORIZONTAL_ALIGNMENT_CENTER, schild.size.x, 18, Color(1, 0.92, 0.7))
	# Blumentöpfe neben der Tür
	for x in [-34.0, 34.0]:
		var topf := Vector2(h.position.x + h.size.x / 2.0 + x, h.end.y + 4)
		draw_rect(Rect2(topf + Vector2(-7, -12), Vector2(14, 12)), Color(0.7, 0.35, 0.2))
		draw_circle(topf + Vector2(0, -16), 7, Color(0.85, 0.3, 0.45))
	# Zzz, wenn jemand schläft
	if schlaefer > 0:
		var ort := h.position + Vector2(h.size.x - 30, -6)
		for k in schlaefer + 1:
			draw_string(schrift, ort + Vector2(k * 16, -k * 18), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 22 + k * 6, Color(1, 1, 1))


func _male_tempel() -> void:
	var stein := Color(0.86, 0.73, 0.5)
	var t := tempel
	var mitte := t.position.x + t.size.x / 2.0
	draw_rect(Rect2(t.position + Vector2(10, 12), t.size), Color(0, 0, 0, 0.15))
	# Zwei schräge Türme (Pylone)
	for seite in [-1, 1]:
		var innen: float = mitte + seite * 45
		var aussen: float = mitte + seite * t.size.x / 2.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(innen, t.position.y + 10), Vector2(aussen - seite * 25, t.position.y + 10),
			Vector2(aussen, t.end.y), Vector2(innen, t.end.y),
		]), stein)
		for k in 4:  # Bilder an der Wand
			var y := t.position.y + 60 + k * 45
			draw_line(Vector2(innen + seite * 30, y), Vector2(innen + seite * 130, y), stein.darkened(0.25), 3)
	# Tor in der Mitte
	draw_rect(Rect2(mitte - 45, t.position.y + 70, 90, t.size.y - 70), stein.darkened(0.1))
	draw_rect(Rect2(mitte - 25, t.position.y + 130, 50, t.size.y - 130), Color(0.2, 0.14, 0.08))
	# Sonnenscheibe mit Flügeln über dem Tor
	draw_circle(Vector2(mitte, t.position.y + 95), 12, Color(0.95, 0.75, 0.2))
	draw_line(Vector2(mitte - 40, t.position.y + 95), Vector2(mitte + 40, t.position.y + 95), Color(0.2, 0.45, 0.7), 5)


func _male_pyramide(mitte: Vector2, b: float) -> void:
	var spitze := mitte + Vector2(0, -b * 0.9)
	draw_colored_polygon(PackedVector2Array([mitte + Vector2(-b, 0), spitze, mitte]), Color(0.9, 0.78, 0.52))
	draw_colored_polygon(PackedVector2Array([mitte, spitze, mitte + Vector2(b, 0)]), Color(0.75, 0.6, 0.38))
	draw_colored_polygon(PackedVector2Array([  # goldene Spitze
		spitze + Vector2(-b * 0.1, b * 0.09), spitze, spitze + Vector2(b * 0.1, b * 0.09),
	]), Color(0.98, 0.82, 0.3))


func _male_kronen() -> void:
	for p in palmen:
		var oben := p + Vector2(12, -80)
		for k in 7:  # 7 Blätter im Fächer
			var richtung := Vector2.from_angle(-PI / 2.0 + (k - 3) * 0.75)
			var quer := richtung.orthogonal()
			kronen.draw_colored_polygon(PackedVector2Array([
				oben, oben + richtung * 22 + quer * 9, oben + richtung * 46, oben + richtung * 22 - quer * 9,
			]), Color(0.2, 0.55, 0.22) if k % 2 == 0 else Color(0.26, 0.62, 0.26))
		kronen.draw_circle(oben + Vector2(-4, 4), 4, Color(0.4, 0.25, 0.1))
		kronen.draw_circle(oben + Vector2(4, 5), 4, Color(0.4, 0.25, 0.1))
