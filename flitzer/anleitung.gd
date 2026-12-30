extends Control
# DIE SPIEL-ERKLÄRUNG zum Blättern. Was auf den Seiten steht, kommt aus anleitung_seiten.gd.
# (Diese Datei ist in allen Handy-Spielen gleich.)

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Seiten := preload("res://anleitung_seiten.gd")

signal fertig

var seiten = Seiten.new()
var nr := 0
var uhr := 0.0
var touch := false
var titel: Label
var text: Label
var weiter: Button
var zurueck: Button


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	var bild := Control.new()   # Bildfläche: 1120 breit, 370 hoch
	bild.position = Vector2(80, 100)
	bild.size = Vector2(1120, 370)
	bild.clip_contents = true
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.set_meta("lebt", true)
	bild.draw.connect(func(): seiten.male(bild, nr, uhr, touch))
	add_child(bild)
	titel = UI.schild(self, "", Rect2(200, 14, 880, 80), 54, Color("ffe45c"))
	text = UI.schild(self, "", Rect2(60, 478, 1160, 110), 34)
	zurueck = UI.knopf(self, "Zurück", Rect2(80, 606, 250, 92), Color("2f8fe0"), 36, _blaettere.bind(-1))
	weiter = UI.knopf(self, "", Rect2(810, 602, 390, 100), Color("ff4f79"), 44, _blaettere.bind(1))
	UI.knopf(self, "Überspringen", Rect2(1040, 18, 224, 68), Color("7a6a8a"), 26, func(): fertig.emit())
	_blaettere(0)


func _blaettere(um: int) -> void:
	nr = maxi(nr + um, 0)
	if nr >= seiten.seiten.size():
		fertig.emit()
		return
	var s: Dictionary = seiten.seiten[nr]
	UI.beschrifte(titel, s["titel"])
	UI.beschrifte(text, s["text"] if touch or not s.has("text_tastatur") else s["text_tastatur"])
	zurueck.visible = nr > 0
	weiter.text = "Weiter" if nr < seiten.seiten.size() - 1 else "Alles klar!"
	uhr = 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.keycode in [KEY_RIGHT, KEY_SPACE, KEY_ENTER]:
			_blaettere(1)
		elif event.keycode == KEY_LEFT:
			_blaettere(-1)
		elif event.keycode == KEY_ESCAPE:
			fertig.emit()


func _process(delta: float) -> void:
	uhr += delta
	queue_redraw()


func _draw() -> void:
	draw_style_box(UI.kasten(seiten.hintergrund, 30), Rect2(80, 100, 1120, 370))
	for i in seiten.seiten.size():
		draw_circle(Vector2(570 + (i - (seiten.seiten.size() - 1) / 2.0) * 38.0, 652), 11 if i == nr else 7, Color("ffe45c") if i == nr else Color(1, 1, 1, 0.5))
