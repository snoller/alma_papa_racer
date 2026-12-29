extends Control
# DER MALKASTEN: 16 x 16 Kästchen, 16 Farben, Radiergummi und Spiegel. Fürs Fell und für die Bilder an der Wand.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const K := 26.0              # so groß ist ein Kästchen

var punkte := []             # 256 Zeichen: "." oder "a" bis "p"
var vorschau := {}           # beim Fell: wie das Tier aussieht (sonst leer)
var spiegeln := false
var farbe := "c"
var uhr := 0.0
var _malt := false
var _alt := []               # für "Zurück"
var _letztes := Vector2i(-1, -1)


func _init(bild := "", tier := {}) -> void:
	vorschau = tier
	spiegeln = not tier.is_empty()
	for i in 256:
		punkte.append(bild[i] if bild.length() == 256 else ".")


func _ready() -> void:
	size = Vector2(640, 486)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.knopf(self, "Rückgängig", Rect2(0, 430, 150, 52), Color("2f8fe0"), 23, func():
		if not _alt.is_empty():
			punkte = _alt.pop_back())
	UI.knopf(self, "Alles weg", Rect2(162, 430, 140, 52), Color("8a6a9a"), 23, func():
		_merke()
		punkte.fill("."))
	var s: Button = UI.knopf(self, "", Rect2(312, 430, 204, 52), Color("38a06a"), 23, func(): spiegeln = not spiegeln)
	var beschrifte := func(): s.text = "Spiegeln: " + ("an" if spiegeln else "aus")
	s.pressed.connect(beschrifte)
	beschrifte.call()


func als_text() -> String:
	return "".join(punkte)


func _merke() -> void:
	_alt.append(punkte.duplicate())
	if _alt.size() > 30:
		_alt.pop_front()


func _farbfeld(i: int) -> Rect2:   # 16 Farben und als letztes der Radiergummi
	return Rect2(432 + (i % 2) * 48, int(i / 2.0) * 46.4, 44, 42)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_malt = false
		if event.pressed:
			for i in 17:
				if (Rect2(432, 372, 92, 43) if i == 16 else _farbfeld(i)).has_point(event.position):
					farbe = "." if i == 16 else char(97 + i)
					Spiel.ton("klick", 0.8 + i * 0.04)
					return
			if Rect2(0, 0, K * 16, K * 16).has_point(event.position):
				_merke()
				_malt = true
				_letztes = Vector2i(event.position / K)
				_setze(_letztes)
	elif event is InputEventMouseMotion and _malt:
		var ziel := Vector2i((event.position / K).floor())
		var schritte := maxi(maxi(absi(ziel.x - _letztes.x), absi(ziel.y - _letztes.y)), 1)
		for i in range(1, schritte + 1):   # bei schnellen Strichen keine Lücken
			_setze(Vector2i((Vector2(_letztes).lerp(Vector2(ziel), i / float(schritte))).round()))
		_letztes = ziel


func _setze(p: Vector2i) -> void:
	if p.x < 0 or p.y < 0 or p.x > 15 or p.y > 15:
		return
	punkte[p.y * 16 + p.x] = farbe
	if spiegeln:
		punkte[p.y * 16 + 15 - p.x] = farbe


func _process(delta: float) -> void:
	uhr += delta
	queue_redraw()


func _draw() -> void:
	var g := K * 16
	var tier := not vorschau.is_empty()
	draw_rect(Rect2(-5, -5, g + 10, g + 10), Color.WHITE)
	draw_rect(Rect2(0, 0, g, g), Color("fffaf0"))
	if tier:   # so groß ist der Körper, was außerhalb liegt, sieht man nicht
		var fell: Color = Maler.FARBEN[int(vorschau.get("farbe", 0))]
		draw_rect(Rect2(0, 0, g, g), Color("e8e4f0"))
		Maler.oval(self, Vector2(g, g) / 2.0, Vector2(g, g) / 2.0, fell)
		if vorschau.get("stufe", "") != "ei":
			Maler.oval(self, Vector2(g / 2.0, g * 0.71), Vector2(g * 0.31, g * 0.25), fell.lerp(Color("fff6e0"), 0.62))
	for i in 256:
		var o := Vector2(i % 16, int(i / 16.0)) * K
		if punkte[i] != ".":
			draw_rect(Rect2(o, Vector2(K, K)), Maler.MALFARBEN[punkte[i].unicode_at(0) - 97])
	for i in 17:
		draw_line(Vector2(i * K, 0), Vector2(i * K, g), Color(0, 0, 0, 0.09), 1.0)
		draw_line(Vector2(0, i * K), Vector2(g, i * K), Color(0, 0, 0, 0.09), 1.0)
	if spiegeln:
		draw_line(Vector2(g / 2.0, 0), Vector2(g / 2.0, g), Color(1, 0.3, 0.5, 0.6), 3.0)
	if tier and vorschau.get("stufe", "") != "ei":   # hier sitzen die Augen
		for d: float in [-1.0, 1.0]:
			draw_arc(Vector2(g / 2.0 + d * g * 0.2, g * 0.33), 30, 0, TAU, 28, Color(0, 0, 0, 0.35), 3, true)
	for i in 17:
		var r := Rect2(432, 372, 92, 43) if i == 16 else _farbfeld(i)
		var an := farbe == ("." if i == 16 else char(97 + i))
		draw_style_box(UI.kasten(Color("f4f0ff") if i == 16 else Maler.MALFARBEN[i], 11, Color("ffe45c") if an else Color(1, 1, 1, 0.55), 6 if an else 2), r.grow(3 if an else 0))
		if i == 16:
			draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 30), "Radierer", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Maler.DUNKEL)
	var m := Vector2(588, 250)
	if tier:
		var a := vorschau.duplicate()
		a.merge({"muster": als_text(), "zeit": uhr}, true)
		Maler.wesen(self, m, 0.5, a)
	else:
		draw_rect(Rect2(m - Vector2(48, 170), Vector2(96, 96)).grow(6), Color("e8a83a"))
		draw_texture_rect(Maler.pixelbild(als_text()), Rect2(m - Vector2(48, 170), Vector2(96, 96)), false)
