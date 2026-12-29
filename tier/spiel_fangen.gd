extends Control
# MINISPIEL "FANGEN": Leckereien regnen vom Himmel. Mit dem Finger (oder den Pfeiltasten) läufst du darunter. Stinkesocken lieber nicht!

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var dauer := 35.0
var tempo_anfang := 330.0
var tempo_ende := 760.0
var socken := 0.24           # so oft fällt eine Stinkesocke
# ================================================================

signal fertig(punkte: int)   # -1 = abgebrochen

var tier := {}
var rekord := {}
var lied := []

var uhr := -2.0
var x := 0.0
var ziel := 0.0
var dinge := []              # {"p", "was", "dreh", "tempo"}
var naechstes := 0.0
var punkte := 0
var serie := 0
var sprueche := []           # {"p", "text", "farbe", "uhr"}
var gesicht := "froh"
var gesicht_uhr := 0.0
var wackeln := 0.0
var zu_ende := false


func _ready() -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	x = size.x / 2.0
	ziel = x
	UI.knopf(self, "Raus", Rect2(size.x - 134, 16, 118, 62), Color("6a5ad0"), 25, func(): fertig.emit(-1))


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or event is InputEventMouseMotion:
		ziel = event.position.x


func _boden() -> float:
	return size.y - (190.0 if size.y > size.x else 64.0)


func _process(delta: float) -> void:
	uhr += delta
	gesicht_uhr -= delta
	wackeln = maxf(wackeln - delta * 2.0, 0.0)
	for s in sprueche:
		s["uhr"] += delta
	sprueche = sprueche.filter(func(s): return s["uhr"] < 1.0)
	var taste := Input.get_axis("ui_left", "ui_right")
	if taste != 0.0:
		ziel = x + taste * 90.0
	ziel = clampf(ziel, 70.0, size.x - 70.0)
	x = move_toward(x, ziel, 1500.0 * delta)
	if uhr >= 0.0 and uhr < dauer:
		naechstes -= delta
		if naechstes <= 0.0:
			var weit := uhr / dauer
			naechstes = lerpf(0.72, 0.36, weit) * randf_range(0.8, 1.2)
			var was: String = Maler.ESSEN_NAMEN.keys().pick_random()
			if randf() < socken:
				was = "socke"
			elif randf() < 0.1:
				was = "stern"
			dinge.append({"p": Vector2(randf_range(70, size.x - 70), -50), "was": was, "dreh": randf_range(-2, 2), "tempo": lerpf(tempo_anfang, tempo_ende, weit) * randf_range(0.85, 1.15) * size.y / 900.0})
	for d in dinge:
		d["p"].y += d["tempo"] * delta
		var weg: Vector2 = d["p"] - Vector2(x, _boden() - 92)
		if absf(weg.x) < 84.0 and absf(weg.y) < 66.0:
			_gefangen(d)
			d["was"] = ""
		elif d["p"].y > _boden() + 20.0:
			if not d["was"] in ["socke", ""]:
				serie = 0
			d["was"] = ""
	dinge = dinge.filter(func(d): return d["was"] != "")
	if uhr > dauer and dinge.is_empty() and not zu_ende:
		zu_ende = true
		gesicht = "jubel"
		gesicht_uhr = 9.0
		Spiel.ton("jubel")
		get_tree().create_timer(1.8).timeout.connect(func(): fertig.emit(maxi(punkte, 0)))
	queue_redraw()


func _gefangen(d: Dictionary) -> void:
	match d["was"]:
		"socke":
			punkte = maxi(punkte - 3, 0)
			serie = 0
			wackeln = 1.0
			gesicht = "sauer"
			Spiel.ton("baeh")
			Spiel.brumm(120)
			_spruch(d["p"], "Iiih! -3", Color("b8e06a"))
		"stern":
			punkte += 5
			gesicht = "jubel"
			Spiel.ton("stern")
			_spruch(d["p"], "+5", Color("ffd21f"))
		_:
			serie += 1
			var plus := 1 + mini(int(serie / 5.0), 3)
			punkte += plus
			gesicht = "isst"
			Spiel.ton("happs", 1.0 + minf(serie * 0.025, 0.5))
			_spruch(d["p"], "+%d" % plus, Color.WHITE)
			if serie % 5 == 0:
				_spruch(Vector2(size.x / 2.0, size.y * 0.35), "%d am Stück!" % serie, Color("ffe45c"))
	gesicht_uhr = 0.4


func _spruch(p: Vector2, text: String, farbe: Color) -> void:
	sprueche.append({"p": p, "text": text, "farbe": farbe, "uhr": 0.0})


func _draw() -> void:
	var b := _boden()
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("5fb8f0"), Color("5fb8f0"), Color("ffe0b8"), Color("ffe0b8")]))
	for i in 5:
		var w := Vector2(fposmod(i * 0.31 * size.x + uhr * (10 + i * 5), size.x + 200.0) - 100.0, size.y * (0.1 + 0.11 * i))
		for k in 4:
			Maler.oval(self, w + Vector2((k - 1.5) * 38, [0, -16, -11, 0][k]), Vector2(34, 24), Color(1, 1, 1, 0.75))
	draw_rect(Rect2(0, b - 18, size.x, size.y), Color("6abf58"))
	draw_rect(Rect2(0, b - 18, size.x, 10), Color("9ae070"))
	for d in dinge:
		match d["was"]:
			"socke":
				_socke(d["p"], sin(uhr * 5.0 + d["dreh"]) * 0.3)
			"stern":
				Maler.weich(self, d["p"], Vector2(60, 60), Color(1, 1, 0.6, 0.7))
				Maler.stern(self, d["p"], 34, Color("b07a00"), uhr * 2.0)
				Maler.stern(self, d["p"], 28, Color("ffd21f"), uhr * 2.0)
			_:
				Maler.essen(self, d["was"], d["p"], 1.0)
	var a := tier.duplicate()
	var laeuft := absf(ziel - x) > 4.0
	a.merge({"zeit": uhr, "gesicht": gesicht if gesicht_uhr > 0.0 else "froh", "arme": 1.0, "neig": sin(uhr * 14.0) * 0.08 if laeuft else sin(wackeln * 30.0) * 0.12 * wackeln, "blick": Vector2(0, -1)}, true)
	Maler.wesen(self, Vector2(x, b), 0.82, a)
	for s in sprueche:
		Maler.text(self, s["p"] - Vector2(0, 40 + s["uhr"] * 70.0), s["text"], 42, Color(s["farbe"], 1.0 - s["uhr"]), 400)
	Maler.text(self, Vector2(30, 66), str(punkte), 58, Color("ffe45c"))
	if rekord.has("punkte"):
		Maler.text(self, Vector2(30, 104), "Neuer Rekord!" if punkte > rekord["punkte"] else "Rekord: %d (%s)" % [rekord["punkte"], rekord["name"]], 24, Color("9dff8a") if punkte > rekord["punkte"] else Color.WHITE)
	var rest := clampf(1.0 - uhr / dauer, 0.0, 1.0)
	draw_style_box(UI.kasten(Color(0, 0, 0, 0.3), 12, Color.WHITE, 2), Rect2(size.x / 2.0 - 150, 26, 300, 24))
	draw_style_box(UI.kasten(Color("ff5f8a") if rest < 0.25 else Color("6fe05a"), 10, Color(1, 1, 1, 0.4), 1), Rect2(size.x / 2.0 - 147, 29, maxf(294 * rest, 20), 18))
	if uhr < 0.0:
		Maler.text(self, Vector2(size.x / 2.0, size.y * 0.36), "Fang das Essen!", 62, Color("ffe45c"), size.x)
		Maler.text(self, Vector2(size.x / 2.0, size.y * 0.36 + 56), "Aber keine Stinkesocken.", 32, Color.WHITE, size.x)
	elif zu_ende:
		Maler.text(self, Vector2(size.x / 2.0, size.y * 0.4), "%d Punkte!" % punkte, 76, Color("ffe45c"), size.x)


func _socke(m: Vector2, dreh: float) -> void:
	draw_set_transform(m, dreh)
	var p := PackedVector2Array()
	for e in [[-20, -38], [14, -38], [14, 2], [36, 14], [38, 32], [20, 38], [-10, 28], [-20, 10]]:
		p.append(Vector2(e[0], e[1]))
	draw_colored_polygon(p, Color("8a8a9a"))
	p.append(p[0])
	draw_polyline(p, Color("3a3444"), 4, true)
	draw_line(Vector2(-19, -28), Vector2(13, -28), Color("e8404f"), 8)
	draw_circle(Vector2(8, 14), 6, Color("3a3444"))
	for k in 2:
		var w := []
		for i in 6:
			w.append(Vector2(-6 + k * 22 + sin(i + uhr * 5.0) * 5, -48 - i * 6))
		draw_polyline(PackedVector2Array(w), Color(0.55, 0.75, 0.2, 0.8), 4, true)
	draw_set_transform(Vector2.ZERO)
