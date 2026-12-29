extends SceneTree
# Malt das Spiel-Icon (icon.png) mit demselben Glibberling wie im Spiel.
# Aufruf im Ordner glibber:  Godot --path . --script res://werkzeuge/icon_erzeugen.gd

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
		k.bg_color = Color("ffb84f")
		k.border_color = Color("fff0cf")
		k.set_border_width_all(18)
		k.set_corner_radius_all(110)
		n.draw_style_box(k, Rect2(0, 0, 512, 512))
		n.draw_circle(Vector2(256, 270), 185, Color(1, 1, 1, 0.18))
		var m = load("res://maler.gd")
		m.loch(n, Vector2(256, 400), 0, 1.0)
		m.maus(n, Vector2(220, 420), 8.5, 0.0, 1.0, Color("a39aa6"), false))
	for i in 4:
		await process_frame
	bild.get_texture().get_image().save_png("res://icon.png")
	quit()
