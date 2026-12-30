extends RefCounted
# Bausteine für Menüs: dicke bunte Knöpfe, die man auch mit dem Daumen trifft.


static func kasten(farbe: Color, rund := 26, rand := Color.WHITE, dick := 5) -> StyleBoxFlat:
	var k := StyleBoxFlat.new()
	k.bg_color = farbe
	k.border_color = rand
	k.set_border_width_all(dick)
	k.set_corner_radius_all(rund)
	return k


# Größte Schrift (höchstens "schrift"), mit der jede Zeile in die Breite passt. So läuft nie ein Text aus seinem Kasten
static func passend(text: String, breit: float, schrift: int) -> int:
	while schrift > 12 and ThemeDB.fallback_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, schrift).x > breit:
		schrift -= 1
	return schrift


# Neuer Text für ein Schild oder einen Knopf, wieder passend gemacht
static func beschrifte(was: Control, text: String) -> void:
	was.set("text", text)
	was.add_theme_font_size_override("font_size", passend(text, was.size.x - was.get_meta("rand", 16.0), was.get_meta("schrift", 24)))


static func knopf(eltern: Node, text: String, r: Rect2, farbe: Color, schrift: int, wenn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.set_meta("schrift", schrift)
	b.set_meta("rand", 28.0)
	b.add_theme_font_size_override("font_size", passend(text, r.size.x - 28.0, schrift))
	b.add_theme_color_override("font_outline_color", farbe.darkened(0.6))
	b.add_theme_constant_override("outline_size", 10)
	for art in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(art, Color.WHITE)
	for art in ["normal", "hover", "pressed", "focus", "disabled"]:
		var k := kasten(farbe, int(minf(r.size.y * 0.4, 34.0)))
		k.shadow_color = Color(farbe.darkened(0.55), 0.9)
		k.shadow_size = 1
		k.shadow_offset = Vector2(0, 8)
		match art:
			"hover":
				k.bg_color = farbe.lightened(0.12)
			"pressed":
				k.bg_color = farbe.darkened(0.15)
				k.shadow_offset = Vector2.ZERO
			"focus":
				k.draw_center = false
				k.border_color = Color("ffe45c")
				k.set_border_width_all(8)
				k.shadow_size = 0
			"disabled":
				k.bg_color = Color(farbe.lerp(Color.GRAY, 0.7), 0.6)
		b.add_theme_stylebox_override(art, k)
	b.pressed.connect(func():
		Spiel.ton("klick")
		wenn.call())
	eltern.add_child(b)
	return b


static func schild(eltern: Node, text: String, r: Rect2, schrift: int, farbe := Color.WHITE, wo := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = wo
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_meta("schrift", schrift)
	l.add_theme_font_size_override("font_size", passend(text, r.size.x - 16.0, schrift))
	l.add_theme_color_override("font_color", farbe)
	l.add_theme_color_override("font_outline_color", Color("3a2416"))
	l.add_theme_constant_override("outline_size", maxi(int(schrift * 0.3), 8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eltern.add_child(l)
	return l
