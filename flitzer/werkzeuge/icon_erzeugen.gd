extends SceneTree
# Malt das Spiel-Icon (icon.png). Aufruf im Ordner flitzer:  Godot --path . --script res://werkzeuge/icon_erzeugen.gd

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
		k.bg_color = Color("2a2a7a")
		k.border_color = Color("fff0cf")
		k.set_border_width_all(18)
		k.set_corner_radius_all(110)
		n.draw_style_box(k, Rect2(0, 0, 512, 512))
		n.draw_circle(Vector2(256, 270), 190, Color(1, 1, 1, 0.18))
		var m = load("res://maler.gd")
		for i in 12:
			m.stern(n, Vector2(70 + (i * 137) % 380, 60 + (i * 89) % 390), 6 + i % 3 * 3, Color(1, 1, 0.8, 0.9), i)
		m.weich(n, Vector2(110, 270), Vector2(110, 50), Color("ff9a3a"))
		m.schiff(n, Vector2(262, 262), 3.3, Color("ff5f7a"), -0.5))
	for i in 4:
		await process_frame
	bild.get_texture().get_image().save_png("res://icon.png")
	quit()
