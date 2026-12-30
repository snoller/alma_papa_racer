extends RefCounted
# DIE OBERFLÄCHE: wie eine Seite aus einem Modeheft. Papier, Tinte, feine Linien, viel Luft.

const PAPIER := Color("f7f2e9")
const TINTE := Color("1a1512")
const GRAU := Color("8d8379")
const LINIE := Color("cfc4b4")
static var ROT := Color("a3121f")   # die Farbe vom eigenen Atelier
const GOLD := Color("b8903f")

static var schrift: Font = preload("res://schrift/EBGaramond-Regular.ttf")
static var kursiv: Font = preload("res://schrift/EBGaramond-Italic.ttf")
static var fett: Font = preload("res://schrift/EBGaramond-Bold.ttf")
static var _gesperrt := {}


# Dieselbe Schrift mit mehr Abstand zwischen den Buchstaben (für GROSSBUCHSTABEN)
static func gesperrt(px: int, basis: Font = null) -> Font:
	var b: Font = basis if basis != null else schrift
	var name := "%d/%s" % [px, b.resource_path]
	if not _gesperrt.has(name):
		var f := FontVariation.new()
		f.base_font = b
		f.spacing_glyph = px
		_gesperrt[name] = f
	return _gesperrt[name]


static func flach(farbe: Color, rand := Color.TRANSPARENT, dick := 0, luft := 0) -> StyleBoxFlat:
	var k := StyleBoxFlat.new()
	k.bg_color = farbe
	k.border_color = rand
	k.set_border_width_all(dick)
	k.set_content_margin_all(luft)
	return k


static func passend(f: Font, text: String, breit: float, gross: int) -> int:
	while gross > 12 and f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x > breit:
		gross -= 1
	return gross


# art: "voll" (Tinte), "linie" (nur Rahmen), "rot", "text" (nur Wort), "hell" (helle Linie auf dunklem Grund)
static func knopf(eltern: Node, text: String, r: Rect2, art: String, gross: int, wenn: Callable) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.text = text.to_upper() if art != "text" else text
	var f: Font = gesperrt(3) if art != "text" else kursiv
	b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", passend(f, b.text, r.size.x - 20.0, gross))
	var farbe: Color = {"voll": PAPIER, "rot": PAPIER, "hell": PAPIER}.get(art, TINTE)
	for n in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(n, farbe)
	b.add_theme_color_override("font_disabled_color", Color(farbe, 0.35))
	var grund: Color = {"voll": TINTE, "rot": ROT, "linie": PAPIER, "hell": Color(0, 0, 0, 0.25)}.get(art, Color.TRANSPARENT)
	var rand: Color = {"linie": TINTE, "hell": Color(PAPIER, 0.7)}.get(art, Color.TRANSPARENT)
	b.add_theme_stylebox_override("normal", flach(grund, rand, 2 if rand.a > 0.0 else 0))
	b.add_theme_stylebox_override("hover", flach(grund.lightened(0.12) if art in ["voll", "rot"] else Color(grund.lerp(GOLD, 0.12), maxf(grund.a, 0.10)), rand, 2 if rand.a > 0.0 else 0))
	b.add_theme_stylebox_override("pressed", flach(grund.darkened(0.1) if grund.a > 0.5 else Color(GOLD, 0.25), rand, 2 if rand.a > 0.0 else 0))
	b.add_theme_stylebox_override("disabled", flach(Color(grund, grund.a * 0.4), Color(rand, rand.a * 0.35), 2 if rand.a > 0.0 else 0))
	var fokus := flach(Color.TRANSPARENT, GOLD, 3)
	fokus.draw_center = false
	b.add_theme_stylebox_override("focus", fokus)
	b.pressed.connect(func():
		Spiel.ton("klick")
		wenn.call())
	eltern.add_child(b)
	return b


static func schild(eltern: Node, text: String, r: Rect2, gross: int, farbe := TINTE, f: Font = null, wo := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	var font: Font = f if f != null else schrift
	l.text = text
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = wo
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", passend(font, text, r.size.x, gross))
	l.add_theme_color_override("font_color", farbe)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eltern.add_child(l)
	return l


static func bild(eltern: Node, r: Rect2, malen: Callable) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): malen.call(c))
	eltern.add_child(c)
	return c


static func text(c: CanvasItem, o: Vector2, t: String, gross: int, farbe := TINTE, breit := 0.0, f: Font = null) -> void:   # breit > 0: mittig um o
	var font: Font = f if f != null else schrift
	if breit > 0.0:
		gross = passend(font, t, breit, gross)
		c.draw_string(font, o - Vector2(breit / 2.0, 0), t, HORIZONTAL_ALIGNMENT_CENTER, breit, gross, farbe)
	else:
		c.draw_string(font, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, farbe)


static func eingabe(eltern: Node, r: Rect2, wert: String, tipp: String, laenge: int, gross := 34) -> LineEdit:
	var f := LineEdit.new()
	f.text = wert
	f.max_length = laenge
	f.placeholder_text = tipp
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.position = r.position
	f.size = r.size
	f.add_theme_font_override("font", kursiv)
	f.add_theme_font_size_override("font_size", gross)
	f.add_theme_color_override("font_color", TINTE)
	f.add_theme_color_override("font_placeholder_color", GRAU)
	f.add_theme_color_override("caret_color", ROT)
	for n in ["normal", "focus"]:
		var k := flach(Color("fffdf8"), TINTE if n == "normal" else GOLD, 0)
		k.border_width_bottom = 2
		f.add_theme_stylebox_override(n, k)
	f.text_submitted.connect(func(_t): f.release_focus())
	eltern.add_child(f)
	return f


static var _griff: ImageTexture

# Ein feiner Schieberegler (0 bis 1)
static func regler(eltern: Node, r: Rect2, wert: float, wenn: Callable) -> HSlider:
	if _griff == null:
		var b := Image.create(44, 44, false, Image.FORMAT_RGBA8)
		for y in 44:
			for x in 44:
				var d := Vector2(x - 21.5, y - 21.5).length()
				var a := clampf(20.5 - d, 0.0, 1.0)
				b.set_pixel(x, y, Color(TINTE if d > 15.0 else PAPIER, a))
		_griff = ImageTexture.create_from_image(b)
	var s := HSlider.new()
	s.position = r.position
	s.size = r.size
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.005
	s.value = wert
	var bahn := flach(LINIE)
	bahn.content_margin_top = 1.5
	bahn.content_margin_bottom = 1.5
	s.add_theme_stylebox_override("slider", bahn)
	var voll := flach(TINTE)
	voll.content_margin_top = 1.5
	voll.content_margin_bottom = 1.5
	s.add_theme_stylebox_override("grabber_area", voll)
	s.add_theme_stylebox_override("grabber_area_highlight", voll)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(n, _griff)
	s.value_changed.connect(wenn)
	eltern.add_child(s)
	return s
