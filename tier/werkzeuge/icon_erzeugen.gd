extends SceneTree
# Malt das Spiel-Icon (icon.png). Aufruf im Ordner tier:  Godot --path . --script res://werkzeuge/icon_erzeugen.gd

func _initialize() -> void:
	var bild := SubViewport.new()
	bild.size = Vector2i(512, 512)
	bild.transparent_bg = true
	bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(bild)
	var n := Node2D.new()
	bild.add_child(n)
	n.draw.connect(func():
		var k := StyleBoxFlat.new()
		k.bg_color = Color("8a6af0")
		k.border_color = Color("fff0cf")
		k.set_border_width_all(18)
		k.set_corner_radius_all(110)
		n.draw_style_box(k, Rect2(0, 0, 512, 512))
		n.draw_circle(Vector2(256, 270), 190, Color(1, 1, 1, 0.18))
		load("res://maler.gd").wesen(n, Vector2(256, 455), 1.95, {"stufe": "kind", "farbe": 1, "zeit": 0.4, "gesicht": "jubel"}))
	for i in 4:
		await process_frame
	bild.get_texture().get_image().save_png("res://icon.png")
	quit()
