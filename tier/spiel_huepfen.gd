extends Control
# MINISPIEL "SEILHÜPFEN": Tippe (oder Leertaste), wenn das Seil unten ankommt. Es wird immer schneller. Drei Herzen hast du.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var runde_anfang := 1.55     # Sekunden pro Seil-Umdrehung am Anfang ...
var runde_ende := 0.72       # ... und wenn es am schnellsten ist
var sprung_kraft := 900.0
var schwerkraft := 3300.0
# ================================================================

signal fertig(punkte: int)   # -1 = abgebrochen

var tier := {}
var rekord := {}
var lied := []

var uhr := 0.0
var phase := 0.5             # 0 = Seil unten, 0.5 = oben
var hoehe := 0.0
var tempo := 0.0
var punkte := 0
var herzen := 3
var autsch := 0.0
var warte := 2.2
var ende := false
var spruch := ""
var spruch_uhr := 0.0


func _ready() -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.knopf(self, "Raus", Rect2(size.x - 134, 16, 118, 62), Color("6a5ad0"), 25, func(): fertig.emit(-1))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_springe()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode in [KEY_SPACE, KEY_UP, KEY_ENTER]:
		_springe()


func _springe() -> void:
	if hoehe <= 0.0 and not ende:
		tempo = sprung_kraft
		Spiel.ton("huepf", randf_range(0.95, 1.1))


func _process(delta: float) -> void:
	uhr += delta
	autsch -= delta
	spruch_uhr -= delta
	tempo -= schwerkraft * delta
	hoehe = maxf(hoehe + tempo * delta, 0.0)
	if hoehe <= 0.0:
		tempo = 0.0
	if warte > 0.0:
		warte -= delta
	elif not ende:
		var dauer := lerpf(runde_anfang, runde_ende, minf(punkte / 45.0, 1.0))
		if punkte > 12 and int(punkte / 6.0) % 3 == 2:   # zwischendurch mal langsamer, das bringt aus dem Takt
			dauer *= 1.35
		var alt := phase
		phase = fposmod(phase + delta / dauer, 1.0)
		if phase < alt:   # das Seil ist genau unten
			if hoehe > 16.0:
				punkte += 1
				Spiel.ton("wisch", 1.3)
				if punkte % 10 == 0:
					spruch = "%d Sprünge!" % punkte
					spruch_uhr = 1.4
					Spiel.ton("stern")
			else:
				herzen -= 1
				autsch = 0.9
				phase = 0.45
				warte = 1.1
				Spiel.ton("autsch")
				Spiel.brumm(150)
				if herzen <= 0:
					ende = true
					Spiel.ton("jubel" if punkte > int(rekord.get("punkte", 0)) else "traurig")
					get_tree().create_timer(1.9).timeout.connect(func(): fertig.emit(punkte))
	queue_redraw()


func _seil(vorne: bool) -> void:
	var b := size.y * (0.7 if size.y > size.x else 0.84)
	var weit := minf(size.x * 0.44, 400.0)
	var h := cos(phase * TAU)   # 1 = unten, -1 = oben
	var ist_vorne := phase < 0.25 or phase > 0.75 or sin(phase * TAU) > 0.0
	if ist_vorne != vorne:
		return
	var p := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		p.append(Vector2(size.x / 2.0 + lerpf(-weit, weit, t), b - 150.0 + h * 158.0 * (1.0 - pow(absf(t * 2.0 - 1.0), 2.4)) * (1.0 if h > 0 else 1.55)))
	draw_polyline(p, Color("7a3a1a"), 15, true)
	draw_polyline(p, Color("ffb04a"), 9, true)


func _draw() -> void:
	var hoch := size.y > size.x
	var b := size.y * (0.7 if hoch else 0.84)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("ff9a7a"), Color("ffc07a"), Color("ffe8b0"), Color("ff9ab0")]))
	for i in 10:
		var w := i * TAU / 10.0 + uhr * 0.12
		draw_colored_polygon(PackedVector2Array([Vector2(size.x / 2.0, b - 160), Vector2(size.x / 2.0, b - 160) + Vector2.from_angle(w) * 1700, Vector2(size.x / 2.0, b - 160) + Vector2.from_angle(w + 0.3) * 1700]), Color(1, 1, 1, 0.13))
	draw_rect(Rect2(0, b - 12, size.x, size.y), Color("d8845a"))
	draw_rect(Rect2(0, b - 12, size.x, 9), Color("f0a878"))
	var weit := minf(size.x * 0.44, 400.0)
	for d: float in [-1.0, 1.0]:   # zwei Freunde drehen das Seil
		Maler.wesen(self, Vector2(size.x / 2.0 + d * (weit + 34), b + 14), 0.5, {"stufe": "kind", "farbe": 3 if d > 0 else 5, "zeit": uhr, "gesicht": "jubel", "neig": sin(phase * TAU) * 0.1 * d})
	_seil(false)
	var a := tier.duplicate()
	a.merge({"zeit": uhr, "gesicht": "traurig" if autsch > 0.0 or (ende and herzen <= 0) else ("staunt" if hoehe > 20.0 else "froh"), "arme": minf(hoehe / 60.0, 1.0),
		"stauch": 1.0 + clampf(tempo / 6000.0, -0.1, 0.12), "neig": sin(autsch * 25.0) * 0.12 if autsch > 0.0 else 0.0}, true)
	Maler.wesen(self, Vector2(size.x / 2.0, b - hoehe), 1.0, a)
	_seil(true)
	Maler.text(self, Vector2(30, 66), str(punkte), 58, Color("ffe45c"))
	if rekord.has("punkte"):
		Maler.text(self, Vector2(30, 104), "Neuer Rekord!" if punkte > rekord["punkte"] else "Rekord: %d (%s)" % [rekord["punkte"], rekord["name"]], 24, Color("9dff8a") if punkte > rekord["punkte"] else Color.WHITE)
	for i in 3:
		Maler.herz(self, Vector2(size.x / 2.0 - 56 + i * 56, 44), 22, Color("ff3a5f") if i < herzen else Color(0, 0, 0, 0.2))
	if uhr < 2.0:
		Maler.text(self, Vector2(size.x / 2.0, size.y * 0.27), "Tippe zum Springen!", 58, Color("ffe45c"), size.x)
	elif ende:
		Maler.text(self, Vector2(size.x / 2.0, size.y * 0.3), "%d Sprünge!" % punkte, 74, Color("ffe45c"), size.x)
	elif spruch_uhr > 0.0:
		Maler.text(self, Vector2(size.x / 2.0, size.y * 0.27), spruch, 56, Color.WHITE, size.x)
