extends Control
# DIE SPIEL-ERKLÄRUNG zum Blättern. Was auf den Seiten steht, kommt aus anleitung_seiten.gd.
# Sie kommt beim allerersten Spielen von selbst und lässt sich im Startmenü und im Pause-Menü öffnen.
# Jede Seite wird vorgelesen (wenn die Stimmen an sind).

const Seiten := preload("res://anleitung_seiten.gd")

signal fertig

var seiten = Seiten.new()
var nr := 0
var uhr := 0.0
var bild: Control
var titel: Label
var text: Label
var punkte: Control
var weiter: Button
var zurueck: Button


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var hintergrund := ColorRect.new()
	hintergrund.color = Color(0.09, 0.03, 0.16, 0.93)
	hintergrund.size = size
	hintergrund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hintergrund)

	titel = _label(Rect2(180, 14, 920, 70), 46, Color(1, 0.85, 0.3))
	text = _label(Rect2(50, 478, 1180, 104), 29, Color(1, 0.97, 0.88))

	bild = Control.new()   # Bildfläche: 1120 breit, 370 hoch
	bild.position = Vector2(80, 96)
	bild.size = Vector2(1120, 370)
	bild.clip_contents = true
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # Pixel-Bilder bleiben scharf
	bild.draw.connect(func(): seiten.male(bild, nr, uhr))
	add_child(bild)
	var rahmen := Panel.new()
	rahmen.position = bild.position - Vector2(5, 5)
	rahmen.size = bild.size + Vector2(10, 10)
	rahmen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stil := _stil(Color.WHITE, Color(1, 0.82, 0.15), 5)
	stil.draw_center = false
	rahmen.add_theme_stylebox_override("panel", stil)
	add_child(rahmen)

	punkte = Control.new()
	punkte.position = Vector2(560, 648)
	punkte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	punkte.draw.connect(func():
		for i in seiten.seiten.size():
			punkte.draw_circle(Vector2((i - (seiten.seiten.size() - 1) / 2.0) * 36.0, 0), 10 if i == nr else 6,
				Color(1, 0.85, 0.3) if i == nr else Color(1, 1, 1, 0.45)))
	add_child(punkte)

	zurueck = _knopf("Zurück", Rect2(80, 606, 230, 80), 28, _blaettere.bind(-1))
	weiter = _knopf("", Rect2(820, 602, 380, 88), 34, _blaettere.bind(1))
	var weg := _knopf("Überspringen", Rect2(1066, 20, 194, 54), 20, _schluss)
	weg.focus_mode = Control.FOCUS_NONE   # mit Tasten: Esc oder B
	_blaettere(0)
	weiter.grab_focus()


func _blaettere(um: int) -> void:
	nr = maxi(nr + um, 0)
	if nr >= seiten.seiten.size():
		_schluss()
		return
	uhr = 0.0
	titel.text = seiten.seiten[nr]["titel"]
	text.text = seiten.seiten[nr]["text"]
	zurueck.visible = nr > 0
	weiter.text = "Weiter" if nr < seiten.seiten.size() - 1 else "Alles klar!"
	if nr == 0:
		weiter.grab_focus()   # "Zurück" ist gerade verschwunden
	Spiel.sprich(text.text)


func _schluss() -> void:
	Spiel.still()
	Spiel.setze_einstellung("erklaert", true)
	fertig.emit()


func _process(delta: float) -> void:
	uhr += delta
	bild.queue_redraw()
	punkte.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):   # Esc oder B: überspringen
		get_viewport().set_input_as_handled()
		_schluss()


func _label(r: Rect2, groesse: int, farbe: Color) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _stil(farbe: Color, rand: Color, dick: int) -> StyleBoxFlat:
	var stil := StyleBoxFlat.new()
	stil.bg_color = farbe
	stil.border_color = rand
	stil.set_border_width_all(dick)
	stil.set_corner_radius_all(16)
	return stil


func _knopf(beschriftung: String, r: Rect2, schrift: int, wenn: Callable) -> Button:
	var k := Button.new()
	k.text = beschriftung
	k.position = r.position
	k.size = r.size
	k.add_theme_font_size_override("font_size", schrift)
	for art in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		k.add_theme_color_override(art, Color(1, 0.93, 0.6))
	k.add_theme_stylebox_override("normal", _stil(Color(0.22, 0.08, 0.38), Color(1, 0.82, 0.15), 3))
	k.add_theme_stylebox_override("hover", _stil(Color(0.35, 0.14, 0.55), Color(1, 0.9, 0.4), 4))
	k.add_theme_stylebox_override("focus", _stil(Color(0.35, 0.14, 0.55), Color(1, 0.95, 0.5), 6))
	k.add_theme_stylebox_override("pressed", _stil(Color(0.5, 0.2, 0.7), Color(1, 1, 0.7), 6))
	k.pressed.connect(func():
		Spiel.ton("sprechen")
		wenn.call())
	add_child(k)
	return k
