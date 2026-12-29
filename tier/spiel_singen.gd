extends Control
# MINISPIEL "NACHSINGEN": Das Tier singt vor, du tippst die Glocken in derselben Reihenfolge. Jede Runde kommt ein Ton dazu.
# Habt ihr ein Familienlied, singt es genau das vor!

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const GLOCKEN := [Color("ff5f6f"), Color("ffc92f"), Color("5fc86a"), Color("4f9ff0")]
const TOENE := [0, 4, 7, 12]

signal fertig(punkte: int)   # -1 = abgebrochen

var tier := {}
var rekord := {}
var lied := []

var uhr := 0.0
var folge := []
var stelle := 0
var phase := "vor"           # "vor" (es singt), "nach" (du bist dran), "pause", "ende"
var phase_uhr := 0.0
var leuchtet := -1
var leucht_uhr := 0.0
var geschafft := 0
var text := "Hör gut zu!"
var gesicht := "froh"
var melodie := []


func _ready() -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	melodie = lied.filter(func(n): return n >= 0).map(func(n): return clampi(int(n / 2.0), 0, 3))
	UI.knopf(self, "Raus", Rect2(size.x - 134, 16, 118, 62), Color("6a5ad0"), 25, func(): fertig.emit(-1))
	_neue_runde()


func _neue_runde() -> void:
	folge.append(melodie[folge.size()] if folge.size() < melodie.size() else randi() % 4)
	stelle = 0
	phase = "vor"
	phase_uhr = -0.9
	text = "Hör gut zu!" if folge.size() < 3 else "Runde %d" % folge.size()


func _glocke(i: int) -> Rect2:
	if size.y > size.x:
		var b := minf(size.x * 0.44, 320.0)
		return Rect2(size.x / 2.0 + (i % 2 - 1) * (b + 16) + 8, size.y * 0.53 + int(i / 2.0) * (b * 0.76 + 14), b, b * 0.76)
	return Rect2(size.x / 2.0 - 560 + i * 285, size.y - 262, 265, 226)


func _klinge(i: int) -> void:
	leuchtet = i
	leucht_uhr = 0.32
	Spiel.ton("note", pow(2.0, TOENE[i] / 12.0))


func _gui_input(event: InputEvent) -> void:
	if phase == "nach" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 4:
			if _glocke(i).has_point(event.position):
				_tippe(i)


func _unhandled_key_input(event: InputEvent) -> void:
	if phase == "nach" and event.is_pressed() and not event.is_echo() and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		_tippe(event.keycode - KEY_1)


func _tippe(i: int) -> void:
	_klinge(i)
	if folge[stelle] == i:
		stelle += 1
		if stelle >= folge.size():
			geschafft = folge.size()
			phase = "pause"
			phase_uhr = 0.0
			text = ["Super!", "Genau!", "Wow!", "Perfekt!"].pick_random()
			gesicht = "jubel"
	else:
		phase = "ende"
		phase_uhr = 0.0
		text = "Ups! Du hast %d geschafft." % geschafft
		gesicht = "traurig"
		Spiel.ton("autsch")


func _process(delta: float) -> void:
	uhr += delta
	phase_uhr += delta
	leucht_uhr -= delta
	match phase:
		"vor":
			var takt := maxf(0.62 - folge.size() * 0.025, 0.36)
			if phase_uhr >= stelle * takt and phase_uhr >= 0.0:
				if stelle < folge.size():
					_klinge(folge[stelle])
					stelle += 1
				else:
					phase = "nach"
					stelle = 0
					text = "Jetzt du!"
					gesicht = "froh"
		"pause":
			if phase_uhr > 1.1:
				Spiel.ton("stern")
				_neue_runde()
		"ende":
			if phase_uhr > 2.2:
				set_process(false)
				fertig.emit(geschafft)
	queue_redraw()


func _draw() -> void:
	var hoch := size.y > size.x
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("4a3fa8"), Color("4a3fa8"), Color("d8709a"), Color("d8709a")]))
	for i in 24:
		Maler.stern(self, Vector2(fposmod(i * 0.7549, 1.0) * size.x, fposmod(i * 0.5698, 1.0) * size.y * 0.6), 5 + i % 4 * 2, Color(1, 1, 1, 0.25 + 0.2 * sin(uhr * 2.0 + i)), i)
	Maler.text(self, Vector2(size.x / 2.0, 118 if hoch else 74), text, 54, Color("ffe45c"), size.x)
	var a := tier.duplicate()
	var singt := phase == "vor" and leucht_uhr > 0.0
	a.merge({"zeit": uhr, "gesicht": "staunt" if singt else gesicht, "stauch": 1.07 if singt else 1.0, "arme": 1.0 if singt else 0.0}, true)
	Maler.wesen(self, Vector2(size.x / 2.0, size.y * 0.48 if hoch else size.y - 290.0), 1.5 if hoch else 1.05, a)
	for i in 4:
		var r := _glocke(i)
		var an := leuchtet == i and leucht_uhr > 0.0
		if an:
			Maler.weich(self, r.get_center(), r.size * 0.85, Color(GLOCKEN[i].lightened(0.4), 0.8))
		draw_style_box(UI.kasten(GLOCKEN[i].lightened(0.35) if an else GLOCKEN[i].darkened(0.08 if phase == "nach" else 0.3), 38, Color.WHITE if an else Color(1, 1, 1, 0.5), 9 if an else 5), r.grow(8 if an else 0))
		var m := r.get_center()
		Maler.scheibe(self, m + Vector2(-14, 26), 22, Color(1, 1, 1, 0.92))
		draw_line(m + Vector2(5, 26), m + Vector2(5, -46), Color(1, 1, 1, 0.92), 8, true)
		draw_line(m + Vector2(5, -46), m + Vector2(34, -30), Color(1, 1, 1, 0.92), 9, true)
	Maler.text(self, Vector2(30, 56), "Geschafft: %d" % geschafft, 32)
	if rekord.has("punkte"):
		Maler.text(self, Vector2(30, 94), "Rekord: %d (%s)" % [rekord["punkte"], rekord["name"]], 24, Color("ffd21f"))
