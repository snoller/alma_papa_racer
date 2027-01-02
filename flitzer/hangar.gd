extends Control
# DER HANGAR: Alle Schiffe parken auf ihren eigenen kleinen Planeten. Antippen, und es startet auf der großen Bühne links.
# Meldet "gewaehlt", sobald ein anderes Schiff oder eine andere Farbe ausgesucht ist, und "fertig", wenn es losgehen soll.

signal gewaehlt
signal fertig

const Maler := preload("res://maler.gd")
const Schiffe := preload("res://schiffe.gd")
const UI := preload("res://ui.gd")

const BUEHNE := Rect2(36, 112, 500, 400)
# Jeder Planet: [Farbe, Muster]   Muster: "streifen", "krater", "ring", "punkte", "eis", "karo"
const PLANETEN := [["5a7ae0", "ring"], ["c98a5a", "streifen"], ["6fb04a", "punkte"], ["b8c4e8", "karo"], ["e8b83a", "krater"], ["6ad0d8", "eis"],
	["6a5ac8", "sterne"], ["d85a4a", "streifen"], ["e8943a", "krater"], ["8fd07a", "punkte"], ["e88ab8", "ring"], ["f0d060", "karo"]]

var uhr := 0.0
var wechsel := 9.0           # läuft, seit ein neues Schiff ausgesucht wurde
var _von := Vector2.ZERO     # von diesem Planeten kommt es angeflogen
var _schuesse := []          # Probeschüsse auf der Bühne
var _feuer := 0.0
var _name: Label
var _text: Label


static func planet_ort(i: int) -> Vector2:
	return Vector2(648 + (i % 4) * 166 + (20 if int(i / 4.0) % 2 else 0), 204 + int(i / 4.0) * 182)


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.knopf(self, "Zurück", Rect2(30, 22, 170, 70), Color("2f8fe0"), 30, func(): fertig.emit())
	UI.schild(self, "Mit wem fliegst du los?", Rect2(220, 14, 1040, 84), 52, Color("ffe45c"))
	for i in Schiffe.SCHIFFE.size():
		var k := Button.new()
		k.flat = true
		k.position = planet_ort(i) - Vector2(81, 86)
		k.size = Vector2(162, 172)
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		k.pressed.connect(_nimm.bind(i))
		add_child(k)
	_name = UI.schild(self, "", Rect2(BUEHNE.position.x, 434, BUEHNE.size.x, 52), 40, Color("ffe45c"))
	_text = UI.schild(self, "", Rect2(BUEHNE.position.x, 486, BUEHNE.size.x, 68), 23)
	for i in 10:   # Farben zum Antippen
		var k := Button.new()
		k.flat = true
		k.position = Vector2(BUEHNE.position.x + 5 + i * 49, 570)
		k.size = Vector2(49, 49)
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		k.draw.connect(func():
			if i == Spiel.meine_farbe:
				k.draw_circle(Vector2(24.5, 24.5), 23.0, Color.WHITE)
			k.draw_circle(Vector2(24.5, 24.5), 17.5, Maler.FARBEN[i]))
		k.pressed.connect(func():
			Spiel.meine_farbe = i
			Spiel.ton("klick", 0.9 + i * 0.03)
			gewaehlt.emit())
		k.set_meta("farbe", i)
		add_child(k)
	UI.knopf(self, "Mit dem fliege ich!", Rect2(BUEHNE.position.x + 40, 632, 420, 74), Color("ff4f79"), 36, func(): fertig.emit())
	_beschrifte()


func _beschrifte() -> void:
	var s := Schiffe.wie(Spiel.mein_schiff)
	UI.beschrifte(_name, s["name"])
	UI.beschrifte(_text, s["text"])


func _nimm(i: int) -> void:
	if i != Spiel.mein_schiff:
		Spiel.mein_schiff = i
		_von = planet_ort(i)
		wechsel = 0.0
		_schuesse.clear()
		_feuer = 1.1
		Spiel.ton("extra", randf_range(0.95, 1.1), -6.0)
		_beschrifte()
		gewaehlt.emit()


func _unhandled_key_input(event: InputEvent) -> void:   # am Computer auch mit den Pfeiltasten
	if not event.is_pressed():
		return
	var um: int = {KEY_LEFT: -1, KEY_RIGHT: 1, KEY_UP: -4, KEY_DOWN: 4}.get(event.keycode, 0)
	if um != 0:
		_nimm(posmod(Spiel.mein_schiff + um, Schiffe.SCHIFFE.size()))
	elif event.keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
		fertig.emit()


func _process(delta: float) -> void:
	uhr += delta
	wechsel += delta
	_feuer -= delta
	if _feuer <= 0.0:   # zeigen, womit es schießt
		_feuer = 0.34
		_schuesse.append(_schiff_ort() + Vector2(150, 12))
	for i in _schuesse.size():
		_schuesse[i].x += delta * 620.0
	_schuesse = _schuesse.filter(func(q): return q.x < BUEHNE.end.x + 20.0)
	queue_redraw()
	for k in get_children():
		if k.has_meta("farbe"):
			k.queue_redraw()


func _schiff_ort() -> Vector2:   # wo es auf der Bühne schwebt
	return Vector2(BUEHNE.position.x + 218, 272 + sin(uhr * 2.2) * 11.0)


func _draw() -> void:
	_male_buehne()
	for i in Schiffe.SCHIFFE.size():
		_male_planet(i)
	# Das ausgesuchte Schiff: fliegt im Bogen vom Planeten auf die Bühne
	var t := clampf(wechsel / 0.75, 0.0, 1.0)
	var weich := 1.0 - pow(1.0 - t, 3.0)
	var ziel := _schiff_ort()
	var o := _von.lerp(ziel, weich) + Vector2(0, -130.0 * sin(t * PI))
	var gross := lerpf(0.95, 2.55, weich)
	var neig := sin(uhr * 2.2 + 1.2) * 0.7 if t >= 1.0 else lerpf(-1.0, 0.0, t)
	if t < 1.0:   # auf dem Weg schaut es nach links
		draw_set_transform(Vector2(o.x * 2.0, 0), 0.0, Vector2(-1, 1)) if t < 0.6 else draw_set_transform(Vector2.ZERO)
		Maler.grund = Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(o.x * 2.0, 0)) if t < 0.6 else Transform2D.IDENTITY
	for q in _schuesse:
		Schiffe.schuss(self, Spiel.mein_schiff, q, 1.7)
	Schiffe.spur(self, Spiel.mein_schiff, o, gross, uhr)
	Schiffe.male(self, Spiel.mein_schiff, o, gross, Maler.FARBEN[Spiel.meine_farbe], neig)
	Maler.vergroessere(self)


func _male_buehne() -> void:
	draw_style_box(UI.kasten(Color(0.07, 0.07, 0.25, 0.72), 34, Color(1, 1, 1, 0.5), 4), Rect2(BUEHNE.position, Vector2(BUEHNE.size.x, 456)))
	var m := BUEHNE.position + Vector2(BUEHNE.size.x / 2.0, 0)
	for d: float in [-1.0, 1.0]:   # Scheinwerfer
		var von := m + Vector2(d * 190, 12)
		var w := sin(uhr * 0.8 + d) * 26.0
		draw_polygon(PackedVector2Array([von + Vector2(-9, 0), von + Vector2(9, 0), m + Vector2(-d * 30 + 105 + w, 318), m + Vector2(-d * 30 - 105 + w, 318)]), PackedColorArray([Color(1, 0.95, 0.7, 0.34), Color(1, 0.95, 0.7, 0.34), Color(1, 0.95, 0.7, 0.0), Color(1, 0.95, 0.7, 0.0)]))
		draw_style_box(UI.kasten(Color("39407a"), 7, Color(1, 1, 1, 0.6), 2), Rect2(von - Vector2(17, 9), Vector2(34, 18)))
	# Startplatz mit Lauflichtern
	var boden := m + Vector2(0, 294)
	Maler.oval(self, boden + Vector2(0, 9), Vector2(196, 25), Color("1a1c48"))
	Maler.oval(self, boden, Vector2(196, 25), Color("4a52a0"))
	Maler.oval(self, boden, Vector2(172, 20), Color("2b2f6c"))
	Maler.ring(self, boden, Vector2(112, 12.5), Color("ffe45c"), 3.0)
	for i in 16:
		var e := Vector2(cos(i * TAU / 16.0) * 184, sin(i * TAU / 16.0) * 22.5)
		var an := fposmod(uhr * 1.5 - i / 16.0, 1.0) < 0.3
		if an:
			Maler.weich(self, boden + e, Vector2(13, 10), Color(1, 0.85, 0.4, 0.8))
		Maler.scheibe(self, boden + e, 3.6, Color("fff0a0") if an else Color("8a7a50"))
	Maler.oval(self, boden + Vector2(-20, 1), Vector2(96, 8), Color(0, 0, 0, 0.35))


func _male_planet(i: int) -> void:
	var m := planet_ort(i)
	var meins: bool = i == Spiel.mein_schiff
	var p := m + Vector2(0, 38)
	var f := Color(PLANETEN[i % PLANETEN.size()][0])
	var r := 46.0 if meins else 41.0
	Maler.weich(self, p, Vector2(r, r) * 1.7, Color(f, 0.55 if meins else 0.3))
	if PLANETEN[i % PLANETEN.size()][1] == "ring":
		Maler.bogen(self, p, Vector2(r * 1.55, r * 0.36), PI, TAU, f.lightened(0.45), 5.0)
	Maler.scheibe(self, p, r + 2.5, f.darkened(0.5))
	Maler.scheibe(self, p, r, f)
	match PLANETEN[i % PLANETEN.size()][1]:
		"streifen":
			for k in 4:
				var y := -0.55 + k * 0.36
				var b := sqrt(1.0 - y * y) * r * 0.93
				Maler.bogen(self, p + Vector2(0, y * r), Vector2(b, 5), 0.15, PI - 0.15, Color(f.darkened(0.25) if k % 2 else f.lightened(0.3), 0.8), 6.0)
		"krater":
			for e in [[-0.4, 0.15, 0.2], [0.3, -0.35, 0.16], [0.35, 0.4, 0.22], [-0.15, 0.62, 0.13], [-0.1, -0.5, 0.12]]:
				Maler.oval(self, p + Vector2(e[0], e[1]) * r, Vector2(e[2], e[2] * 0.8) * r, f.darkened(0.28))
				Maler.oval(self, p + Vector2(e[0] + 0.02, e[1] + 0.04) * r, Vector2(e[2], e[2] * 0.75) * r * 0.8, f.darkened(0.1))
		"punkte":
			for e in [[-0.45, 0.3, 0.2], [0.1, 0.5, 0.25], [0.5, 0.1, 0.2], [-0.1, -0.1, 0.18], [0.35, -0.45, 0.14], [-0.5, -0.3, 0.13]]:
				Maler.oval(self, p + Vector2(e[0], e[1]) * r, Vector2(e[2] * 1.3, e[2]) * r, f.lightened(0.28))
		"eis":
			for e in [[-0.3, -0.2], [0.35, 0.1], [-0.05, 0.5]]:
				for k in 3:
					var q := Vector2.from_angle(k * PI / 3.0 + 0.3) * r * 0.2
					draw_line(p + Vector2(e[0], e[1]) * r - q, p + Vector2(e[0], e[1]) * r + q, Color(1, 1, 1, 0.75), 2.6, true)
		"karo":
			for k in 3:
				var d := (k - 1) * 0.45
				var b := sqrt(1.0 - d * d) * r * 0.95
				draw_line(p + Vector2(d * r, -b), p + Vector2(d * r, b), Color(0.3, 0.45, 0.85, 0.4), 2.4, true)
				draw_line(p + Vector2(-b, d * r), p + Vector2(b, d * r), Color(0.3, 0.45, 0.85, 0.4), 2.4, true)
		"sterne":
			for e in [[-0.35, 0.2, 7.0], [0.3, -0.2, 6.0], [0.25, 0.5, 8.0], [-0.2, -0.45, 5.0]]:
				Maler.stern(self, p + Vector2(e[0], e[1]) * r, e[2], Color(1, 0.95, 0.6, 0.85), uhr * 0.5 + e[0])
		"ring":
			Maler.bogen(self, p, Vector2(r * 1.55, r * 0.36), 0.0, PI, f.lightened(0.45), 5.0)
	Maler.weich(self, p - Vector2(r, r) * 0.38, Vector2(r, r) * 0.6, Color(1, 1, 1, 0.4))
	if meins:   # leerer Parkplatz: Das Schiff ist auf der Bühne
		for k in 3:
			var w := uhr * 2.2 + k * TAU / 3.0
			Maler.stern(self, p + Vector2(cos(w) * r * 1.42, sin(w) * r * 0.5), 8.0, Color("ffe45c"), w)
		Maler.text(self, p + Vector2(0, 10), "startklar!", 22, Color("ffe45c"), 130)
	else:
		Schiffe.male(self, i, m + Vector2(-3, -25 + sin(uhr * 2.0 + i * 1.3) * 5.0), 0.98, Maler.FARBEN[Spiel.meine_farbe], sin(uhr * 1.4 + i) * 0.5)
	Maler.text(self, m + Vector2(0, 99), Schiffe.wie(i)["name"], 19, Color("ffe45c") if meins else Color.WHITE, 160)
