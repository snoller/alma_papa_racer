extends RefCounted
# WAS IN DER SPIEL-ERKLÄRUNG STEHT. Texte hier ändern, die Bilder malt male().

const Zeichnen := preload("res://zeichnen.gd")
const Bilder := preload("res://bilder.gd")
const Dinge := preload("res://dinge.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var seiten := [
	{"titel": "Deine Reise ins Totenreich", "text": "Erst lebst du im Dorf am Nil. Dann wirst du zur Mumie und reist durch die Unterwelt.\nAm Ende wird dein Herz gewogen. Schaffst du es ins Binsengefilde?"},
	{"titel": "So steuerst du", "text": ""},   # der Text hängt davon ab, womit man spielt, siehe _init()
	{"titel": "Gut oder böse?", "text": "Sprich im Dorf mit den Leuten und entscheide, was du tust.\nThot schreibt alles auf, auch das Schubsen! Abends gehst du nach Hause schlafen."},
	{"titel": "Rätsel und Gefahren", "text": "Bring die Dinge in der richtigen Reihenfolge zum Tisch, dann wirst du eine Mumie.\nIn der Unterwelt: Such den Namen des Wächters und lass dich nicht schnappen!"},
	{"titel": "Das Herz auf der Waage", "text": "Gute Taten machen dein Herz leicht, böse machen es schwer.\nIst es leicht wie die Feder, kommst du ins Binsengefilde. Sonst freut sich Ammit!"},
]
# ================================================================

const GOLD := Color(0.95, 0.75, 0.2)


func _init() -> void:
	seiten[1]["text"] = "Linker Daumen: laufen. A: sprechen und weiter. X: schubsen.\nBei einer Frage tippst du deine Antwort einfach an." if Touch.an \
		else "Sprich die Leute an. Mit links, rechts und runter wählst du die Antwort.\nSpielst du alleine, gehen alle Tasten. Esc öffnet die Pause."


func male(c: Control, nr: int, zeit: float) -> void:
	match nr:
		0: _reise(c, zeit)
		1: _steuerung(c, zeit)
		2: _dorf(c, zeit)
		3: _raetsel(c, zeit)
		4: _waage(c, zeit)


func _schrift(c: Control, o: Vector2, t: String, groesse: int, farbe := Color.WHITE, breite := 300.0) -> void:
	var links := o - Vector2(breite / 2.0, 0)
	c.draw_string_outline(ThemeDB.fallback_font, links, t, HORIZONTAL_ALIGNMENT_CENTER, breite, groesse, 8, Color(0.1, 0.05, 0.02))
	c.draw_string(ThemeDB.fallback_font, links, t, HORIZONTAL_ALIGNMENT_CENTER, breite, groesse, farbe)


func _mensch(c: Control, fuss: Vector2, s: float, platz: int, laeuft := 0.0) -> void:
	var farbe: Color = Spiel.spieler[platz]["farbe"]
	fuss.y -= absf(sin(laeuft * 12.0)) * 6.0
	Zeichnen.person(c, fuss, s, Color(0.97, 0.95, 0.88))
	c.draw_rect(Rect2(fuss + Vector2(-10, -63) * s, Vector2(20, 6) * s), farbe)
	c.draw_rect(Rect2(fuss + Vector2(-9, -46) * s, Vector2(18, 3) * s), farbe)


# Die Seele als Vogel mit Menschenkopf (wie in ba_figur.gd, nur einfacher)
func _seele(c: Control, m: Vector2, s: float, zeit: float) -> void:
	var farbe: Color = Spiel.spieler[0]["farbe"].lerp(Color(0.55, 0.4, 0.25), 0.45)
	var schlag := sin(zeit * 9.0) * 14.0
	for seite in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(seite * 8, 2) * s, m + Vector2(seite * 40, -8 + schlag) * s,
			m + Vector2(seite * 34, 8 + schlag * 0.5) * s, m + Vector2(seite * 8, 14) * s]), farbe)
	Zeichnen.ellipse(c, m + Vector2(0, 10) * s, Vector2(13, 17) * s, farbe.darkened(0.1))
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(-7, 24) * s, m + Vector2(7, 24) * s, m + Vector2(0, 36) * s]), farbe.darkened(0.25))
	c.draw_rect(Rect2(m + Vector2(-10, -6) * s, Vector2(20, 6) * s), Spiel.spieler[0]["farbe"])
	c.draw_circle(m + Vector2(0, -20) * s, 12 * s, Zeichnen.HAAR)
	c.draw_rect(Rect2(m + Vector2(-12, -20) * s, Vector2(24, 13) * s), Zeichnen.HAAR)
	c.draw_circle(m + Vector2(0, -15) * s, 9 * s, Zeichnen.HAUT)
	for d in [-3.5, 3.5]:
		c.draw_circle(m + Vector2(d, -16) * s, 1.6 * s, Color.BLACK)


# Vier Stationen nebeneinander, die Figur wandert von links nach rechts
func _reise(c: Control, zeit: float) -> void:
	var himmel := [Color(0.98, 0.75, 0.45), Color(0.45, 0.28, 0.2), Color(0.12, 0.08, 0.3), Color(0.35, 0.2, 0.1)]
	var boden := [Color(0.85, 0.65, 0.4), Color(0.6, 0.42, 0.28), Color(0.2, 0.14, 0.35), Color(0.65, 0.45, 0.2)]
	for i in 4:
		c.draw_rect(Rect2(i * 280, 0, 280, 290), himmel[i])
		c.draw_rect(Rect2(i * 280, 290, 280, 80), boden[i])
		c.draw_line(Vector2(i * 280, 0), Vector2(i * 280, 370), GOLD, 3)
		_schrift(c, Vector2(140 + i * 280, 46), ["1. Das Dorf", "2. Zur Mumie werden", "3. Die Unterwelt", "4. Das Gericht"][i], 25, Color(1, 0.9, 0.5), 276)
	c.draw_circle(Vector2(215, 105), 28, Color(1, 0.9, 0.5))
	Bilder.male(c, "pyramide", Vector2(80, 292), 110)
	Bilder.male(c, "palme_ganz", Vector2(225, 300), 170)
	for i in 3:
		Dinge.male(c, ["wasser", "binden", "maske"][i], Vector2(355 + i * 70, 150 + sin(zeit * 2.0 + i) * 6.0), 1.4)
	_krokodil(c, Vector2(765, 185), 0.8, zeit)
	Bilder.male(c, "anubis", Vector2(1040, 300), 210)
	Zeichnen.herz(c, Vector2(905, 175), 1.7 + 0.15 * maxf(sin(zeit * 7.0), 0.0))
	var x := fposmod(zeit * 130.0, 1240.0) - 60.0
	if x < 420.0:
		_mensch(c, Vector2(x, 348), 1.3, 0, zeit)
	else:
		_seele(c, Vector2(x, 312 + sin(zeit * 3.0) * 7.0), 1.4, zeit)


func _taste(c: Control, m: Vector2, t: String, breit: float) -> void:
	c.draw_rect(Rect2(m - Vector2(breit / 2.0, 22), Vector2(breit, 52)), Color(0.35, 0.25, 0.15))
	c.draw_rect(Rect2(m - Vector2(breit / 2.0 - 2, 24), Vector2(breit - 4, 46)), Color(0.98, 0.95, 0.85))
	var richtung: Vector2 = {"hoch": Vector2.UP, "runter": Vector2.DOWN, "links": Vector2.LEFT, "rechts": Vector2.RIGHT}.get(t, Vector2.ZERO)
	if richtung != Vector2.ZERO:   # Pfeiltaste
		c.draw_colored_polygon(PackedVector2Array([m + richtung * 13.0, m - richtung * 9.0 + richtung.orthogonal() * 12.0, m - richtung * 9.0 - richtung.orthogonal() * 12.0]), Color(0.2, 0.1, 0.05))
		return
	c.draw_string(ThemeDB.fallback_font, m + Vector2(-breit / 2.0, 8), t, HORIZONTAL_ALIGNMENT_CENTER, breit, 21, Color(0.2, 0.1, 0.05))


func _steuerung(c: Control, zeit: float) -> void:
	c.draw_rect(Rect2(0, 0, 1120, 370), Color(0.85, 0.65, 0.42))
	c.draw_rect(Rect2(0, 0, 1120, 6), Color(0.7, 0.5, 0.3))
	if Touch.an:
		var weg := Vector2(cos(zeit * 1.6), sin(zeit * 1.6))
		c.draw_circle(Vector2(190, 210), 90, Color(1, 1, 1, 0.3))
		c.draw_arc(Vector2(190, 210), 90, 0, TAU, 48, Color.WHITE, 4)
		c.draw_circle(Vector2(190, 210) + weg * 60.0, 42, Color(1, 1, 1, 0.9))
		_schrift(c, Vector2(190, 84), "laufen", 32)
		_mensch(c, Vector2(530, 280) + weg * Vector2(90, 45), 1.9, 0, zeit)
		var dran := int(zeit * 0.8) % 2
		for i in 2:
			var m: Vector2 = [Vector2(970, 190), Vector2(800, 250)][i]
			var r: float = [76.0, 58.0][i] + (6.0 if dran == i else 0.0)
			c.draw_circle(m, r, [Color(0.3, 0.75, 0.3), Color(0.3, 0.5, 0.9)][i])
			c.draw_arc(m, r, 0, TAU, 40, Color.WHITE, 5)
			_schrift(c, m + Vector2(0, 18), ["A", "X"][i], 54)
			_schrift(c, m + Vector2(0, r + 34), ["sprechen", "schubsen"][i], 28)
		return
	for i in 2:
		var x := 290.0 + i * 540.0
		_mensch(c, Vector2(x - 205, 250), 1.7, i, zeit)
		_schrift(c, Vector2(x, 46), "Spieler %d" % (i + 1), 30, Spiel.spieler[i]["farbe"].lightened(0.5), 400)
		for k in 3:
			var was: Array = [["hoch", "links", "runter", "rechts"], ["aktion"], ["schubsen"]][k]
			var y := 104.0 + k * 74.0
			var tasten: Array = was.map(func(w): return _tasten_name(i, w))
			var tx := x - 110.0
			for t: String in tasten:
				var b := 54.0 if t in ["hoch", "runter", "links", "rechts"] else maxf(54.0, t.length() * 14.0 + 22.0)
				_taste(c, Vector2(tx + b / 2.0, y), t, b)
				tx += b + 6.0
			c.draw_string_outline(ThemeDB.fallback_font, Vector2(tx + 10, y + 9), ["laufen", "sprechen", "schubsen"][k], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 7, Color(0.1, 0.05, 0.02))
			c.draw_string(ThemeDB.fallback_font, Vector2(tx + 10, y + 9), ["laufen", "sprechen", "schubsen"][k], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)
	_schrift(c, Vector2(560, 344), "Controller: Stick zum Laufen, A zum Sprechen, X zum Schubsen", 25, Color(1, 0.93, 0.6), 1100)


func _tasten_name(platz: int, was: String) -> String:
	var taste: int = Spiel.spieler[platz]["tasten"][was]
	return {KEY_UP: "hoch", KEY_DOWN: "runter", KEY_LEFT: "links", KEY_RIGHT: "rechts", KEY_ENTER: "Enter", KEY_SHIFT: "Shift rechts"}.get(taste, OS.get_keycode_string(taste))


func _dorf(c: Control, zeit: float) -> void:
	c.draw_rect(Rect2(0, 0, 1120, 250), Color(0.98, 0.78, 0.5))
	c.draw_rect(Rect2(0, 250, 1120, 120), Color(0.85, 0.65, 0.4))
	Bilder.male(c, "palme_ganz", Vector2(60, 300), 230)
	_mensch(c, Vector2(180, 330), 2.0, 0)
	Zeichnen.person(c, Vector2(330, 330), 1.8, Color(0.6, 0.58, 0.55))   # der hungrige Mann
	Zeichnen.ellipse(c, Vector2(374, 322), Vector2(20, 9), Color(0.5, 0.32, 0.18))
	var o := Vector2(330, 130 + sin(zeit * 4.0) * 6.0)
	c.draw_circle(o, 24, Color(1, 0.85, 0.2))
	_schrift(c, o + Vector2(0, 13), "!", 38, Color.WHITE, 60)
	# Zwei Antworten, abwechselnd ausgesucht
	var gut := fposmod(zeit, 5.0) < 2.5
	for i in 2:
		var an := gut == (i == 0)
		var r := Rect2(480, 76 + i * 104, 290, 82)
		c.draw_rect(r.grow(5), Color(0.45, 0.3, 0.12) if not an else (Color(0.3, 0.75, 0.3) if i == 0 else Color(0.85, 0.25, 0.2)))
		c.draw_rect(r, Color(0.96, 0.9, 0.72))
		c.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 52), ["Brot teilen", "Selber essen"][i], HORIZONTAL_ALIGNMENT_CENTER, 290, 29, Color(0.25, 0.15, 0.05))
	_schrift(c, Vector2(860, 80), "Gute Tat!" if gut else "Oje ...", 34, Color(0.6, 1, 0.55) if gut else Color(1, 0.6, 0.5))
	Bilder.male(c, "thot", Vector2(1000, 360), 290)
	Dinge.male(c, "totenbuch", Vector2(868, 236 + sin(zeit * 8.0) * 3.0), 2.0)


func _krokodil(c: Control, m: Vector2, s: float, zeit: float) -> void:
	var gruen := Color(0.3, 0.55, 0.25)
	Zeichnen.ellipse(c, m, Vector2(55, 22) * s, gruen)
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(-45, -12) * s, m + Vector2(-45, 12) * s, m + Vector2(-100, 0) * s]), gruen)
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(40, -10) * s, m + Vector2(40, 10) * s, m + Vector2(95, sin(zeit * 6.0) * 10.0) * s]), gruen.darkened(0.15))
	for k in 5:
		c.draw_circle(m + Vector2(30 - k * 14, 0) * s, 4 * s, gruen.darkened(0.3))
	for d in [-1.0, 1.0]:
		c.draw_circle(m + Vector2(-60, d * 9) * s, 5 * s, Color(1, 0.9, 0.2))
		c.draw_line(m + Vector2(-25, d * 18) * s, m + Vector2(-35 + sin(zeit * 8.0) * 6.0, d * 34) * s, gruen, 7 * s)
		c.draw_line(m + Vector2(22, d * 18) * s, m + Vector2(32 - sin(zeit * 8.0) * 6.0, d * 34) * s, gruen, 7 * s)


func _raetsel(c: Control, zeit: float) -> void:
	# Links: Haus der Schönheit
	c.draw_rect(Rect2(0, 0, 558, 370), Color(0.55, 0.38, 0.26))
	_schrift(c, Vector2(279, 44), "Haus der Schönheit", 28, Color(1, 0.9, 0.5), 540)
	var t := fposmod(zeit * 0.5, 4.0)
	for i in 4:
		var m := Vector2(75 + i * 82, 120)
		if int(t) != i:
			Dinge.male(c, ["wasser", "haken", "kanopen", "natron"][i], m, 1.5)
		_schrift(c, m + Vector2(0, 58), str(i + 1), 26, Color.WHITE, 60)
	c.draw_rect(Rect2(380, 210, 150, 90), Color(0.75, 0.68, 0.55))   # Balsamiertisch
	c.draw_rect(Rect2(380, 294, 150, 14), Color(0.5, 0.42, 0.32))
	Zeichnen.ellipse(c, Vector2(462, 250), Vector2(52, 20), Dinge.LEINEN)
	c.draw_circle(Vector2(404, 250), 15, Dinge.LEINEN)
	var von := Vector2(75 + int(t) * 82, 160)
	var wo := von.lerp(Vector2(400, 196), smoothstep(0.1, 0.9, fposmod(t, 1.0)))
	_seele(c, wo + Vector2(0, 50), 1.2, zeit)
	Dinge.male(c, ["wasser", "haken", "kanopen", "natron"][int(t)], wo - Vector2(0, 14), 1.2)
	# Rechts: Duat
	c.draw_rect(Rect2(562, 0, 558, 370), Color(0.12, 0.08, 0.28))
	_schrift(c, Vector2(841, 44), "Die Unterwelt", 28, Color(1, 0.9, 0.5), 540)
	c.draw_line(Vector2(560, 0), Vector2(560, 370), GOLD, 5)
	var fuss := Vector2(1030, 235)
	Zeichnen.person(c, fuss, 1.7, Color(0.75, 0.15, 0.15), Color(0.3, 0.45, 0.35), false)
	var kopf := fuss + Vector2(0, -128)
	c.draw_circle(kopf, 20, Color(0.3, 0.45, 0.35))
	c.draw_colored_polygon(PackedVector2Array([kopf + Vector2(-8, -10), kopf + Vector2(-38, 0), kopf + Vector2(-8, 10)]), Color(0.24, 0.36, 0.28))
	c.draw_circle(kopf + Vector2(-10, -5), 4, Color(1, 0.3, 0.2))
	c.draw_rect(Rect2(745, 72, 230, 50), Color(1, 1, 1, 0.95))
	c.draw_colored_polygon(PackedVector2Array([Vector2(955, 90), Vector2(955, 112), Vector2(988, 108)]), Color(1, 1, 1, 0.95))
	c.draw_string(ThemeDB.fallback_font, Vector2(745, 105), "Wie heiße ich?", HORIZONTAL_ALIGNMENT_CENTER, 220, 25, Color(0.2, 0.1, 0.05))
	Dinge.male(c, "totenbuch", Vector2(640, 118), 1.7)
	_schrift(c, Vector2(650, 172), "Hier steht's!", 20, Color(1, 0.93, 0.6), 180)
	c.draw_rect(Rect2(562, 262, 558, 108), Color(0.12, 0.3, 0.5))
	for i in 9:
		c.draw_arc(Vector2(590 + i * 64 + sin(zeit * 2.0) * 8.0, 268), 16, 0.2, PI - 0.2, 10, Color(0.5, 0.75, 0.95, 0.6), 3)
	var kx := 930.0 + sin(zeit * 1.3) * 70.0
	_krokodil(c, Vector2(kx, 320), 0.95, zeit)
	_seele(c, Vector2(690 + sin(zeit * 1.3 + 0.5) * 50.0, 296), 1.2, zeit * 1.6)


func _waage(c: Control, zeit: float) -> void:
	c.draw_rect(Rect2(0, 0, 1120, 370), Color(0.32, 0.18, 0.1))
	c.draw_rect(Rect2(0, 326, 1120, 44), Color(0.6, 0.42, 0.2))
	for x in [40.0, 1040.0]:
		c.draw_rect(Rect2(x, 0, 40, 326), Color(0.5, 0.33, 0.18))
	# Mal ist das Herz leicht (gut), mal schwer
	var gut := fposmod(zeit, 7.0) < 3.5
	var schwung := smoothstep(0.0, 1.0, fposmod(zeit, 3.5)) * 2.0 - 1.0
	var winkel := (0.2 if gut else -0.2) * schwung
	var mitte := Vector2(560, 92)
	c.draw_rect(Rect2(550, 92, 20, 234), GOLD.darkened(0.15))
	c.draw_colored_polygon(PackedVector2Array([Vector2(500, 334), Vector2(620, 334), Vector2(590, 306), Vector2(530, 306)]), GOLD.darkened(0.35))
	var links := mitte + Vector2(-170, 0).rotated(winkel)
	var rechts := mitte + Vector2(170, 0).rotated(winkel)
	c.draw_line(links, rechts, GOLD, 10)
	c.draw_circle(mitte, 13, GOLD.lightened(0.2))
	for ende: Vector2 in [links, rechts]:
		for d in [-42.0, 42.0]:
			c.draw_line(ende, ende + Vector2(d, 104), GOLD.darkened(0.2), 3)
		Zeichnen.ellipse(c, ende + Vector2(0, 108), Vector2(48, 13), GOLD)
	Zeichnen.herz(c, links + Vector2(0, 82), 1.7 + 0.12 * maxf(sin(zeit * 7.0), 0.0))
	var f := rechts + Vector2(0, 74)
	Zeichnen.ellipse(c, f, Vector2(10, 32), Color(0.98, 0.98, 0.95))
	c.draw_line(f + Vector2(0, -32), f + Vector2(4, 36), Color(0.65, 0.6, 0.55), 3)
	_schrift(c, Vector2(560, 50), "Leicht wie eine Feder!" if gut else "Viel zu schwer!", 32, Color(0.6, 1, 0.55) if gut else Color(1, 0.6, 0.5), 460)
	Bilder.male(c, "ammit", Vector2(210, 330), 170.0 * (1.0 if gut else 1.0 + 0.06 * absf(sin(zeit * 9.0))), true)
	_schrift(c, Vector2(210, 146), "Ammit", 24, Color(1, 0.93, 0.6), 200)
	Bilder.male(c, "anubis", Vector2(900, 330), 255)
	_schrift(c, Vector2(900, 62), "Anubis", 24, Color(1, 0.93, 0.6), 200)
