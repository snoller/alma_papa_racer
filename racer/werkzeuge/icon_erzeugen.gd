extends SceneTree
# Malt das App-Symbol (icon.png) mit dem 3D-Rennauto.
# Aufruf (im Ordner racer):  Godot --path . --script res://werkzeuge/icon_erzeugen.gd
func _initialize() -> void:
	var bild := SubViewport.new()
	bild.size = Vector2i(512, 512)
	bild.own_world_3d = true
	bild.msaa_3d = Viewport.MSAA_4X
	bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(bild)
	var u := Environment.new()
	u.background_mode = Environment.BG_COLOR
	u.background_color = Color("3f8ce8")
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color("dfe8ff")
	u.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = u
	bild.add_child(we)
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(-0.9, 0.5, 0)
	bild.add_child(sonne)
	var b = load("res://bau.gd").new()
	b.kasten(Vector3(0, -0.1, 0), Vector3(40, 0.2, 40), Color("5c5f6c"))
	for i in 9:
		b.kasten(Vector3(-2.2, 0.02, -8 + i * 2.0), Vector3(0.6, 0.06, 1.0), Color.WHITE)
		for s in [-1.0, 1.0]:
			b.kasten(Vector3(-9 + i * 2.2, 0.05, s * 4.2), Vector3(2.2, 0.12, 0.9), Color("e8402f") if i % 2 else Color.WHITE)
	load("res://bau.gd").knoten(b.fertig(), bild)
	var a = load("res://auto.gd").new()
	bild.add_child(a)
	a.baue(4, "", false)
	a.bewege(0.02, {"tempo": 300.0, "lenk": 0.6, "turbo": true, "driftet": false, "dreht": false, "schutz": false, "gras": false, "gas": true})
	a.rotation.y = -0.75
	var k := Camera3D.new()
	k.fov = 38
	bild.add_child(k)
	k.look_at_from_position(Vector3(4.6, 3.2, 5.2), Vector3(-0.1, 0.55, 0))
	k.make_current()
	for i in 8:
		await process_frame
	bild.get_texture().get_image().save_png("res://icon.png")
	quit()
