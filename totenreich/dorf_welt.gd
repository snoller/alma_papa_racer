extends Node2D

const Bilder := preload("res://bilder.gd")
# Das Dorf am Nil: Fluss, Felder, Häuser, Tempel, Pyramiden und Palmen.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN! (Farben. WO etwas steht, steht in dorf_karte.gd)
# ================================================================
var sand := Color(0.93, 0.83, 0.6)
var weg_farbe := Color(0.97, 0.9, 0.72)
var nil_farbe := Color(0.2, 0.5, 0.8)
var feld_farbe := Color(0.45, 0.68, 0.3)
var lehm := Color(0.76, 0.58, 0.4)
# ================================================================

var karte  # dorf_karte.gd, wird von dorf.gd gesetzt
var groesse := Vector2.ZERO
var haeuser: Array[Rect2] = []
var zuhause := 0
var tempel := Rect2()
var pyramiden := []
var palmen: Array[Vector2] = []
var schlaefer := 0  # wie viele gerade im Haus schlafen (dann gibt es Zzz)
var kronen: Node2D  # Palmenkronen werden ÜBER den Figuren gemalt


func _ready() -> void:
	groesse = karte.groesse
	haeuser = karte.haeuser
	zuhause = karte.zuhause
	tempel = karte.tempel
	pyramiden = karte.pyramiden
	palmen = karte.palmen
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # Pixel-Bilder bleiben scharf

	kronen = Node2D.new()
	kronen.z_index = 5
	add_child(kronen)
	kronen.draw.connect(_male_kronen)
	queue_redraw()


func setze_schlaefer(anzahl: int) -> void:
	if anzahl != schlaefer:
		schlaefer = anzahl
		queue_redraw()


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
	for n in pyramiden.size():
		_male_pyramide(pyramiden[n][0], pyramiden[n][1], n)
	Bilder.male(self, "sphinx", karte.sphinx + Vector2(0, 10), 150)
	for n in haeuser.size():  # bunte Vasen neben den Häusern
		var h := haeuser[n]
		Bilder.male(self, ["vase_rot", "vase_blau", "vase_orange", "vase_gruen"][n % 4], Vector2(h.end.x + 18, h.end.y + 4), 38)
	for p in palmen:  # ganze Palme (die Krone wird später nochmal ÜBER den Figuren gemalt)
		Bilder.male(self, "palme_ganz", p + Vector2(0, 6), PALMEN_HOEHE)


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


const PALMEN_HOEHE := 170.0


func _male_pyramide(mitte: Vector2, b: float, n: int) -> void:
	var name := "pyramide_tuer" if n == 0 else "pyramide"
	Bilder.male(self, name, mitte + Vector2(0, 4), 2.0 * b * 0.9 / Bilder.breite(name, 0.9))



func _male_kronen() -> void:
	for p in palmen:
		Bilder.male_oben(kronen, "palme_ganz", p + Vector2(0, 6), PALMEN_HOEHE, 0.38)
