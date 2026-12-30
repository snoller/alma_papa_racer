extends SceneTree
# Fotografiert ein Kleid für das App-Symbol. Aufruf (im Ordner atelier/, mit Fenster, nicht --headless):
#   godot --path . --script res://werkzeuge/icon_erzeugen.gd

const Entwurf := preload("res://entwurf.gd")

func _initialize() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(1024, 1024)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var u := Environment.new()
	u.background_mode = Environment.BG_COLOR
	u.background_color = Color("a3121f")
	var we := WorldEnvironment.new()
	we.environment = u
	v.add_child(we)
	var k := Camera3D.new()
	k.fov = 18.0
	v.add_child(k)
	k.look_at_from_position(Vector3(0, 1.06, 6.2), Vector3(0, 0.93, 0))
	var e := Entwurf.neu()
	e.merge({"ober": "herz", "unten": "ball", "laenge": 1.0, "weite": 0.42, "guertel": "band"}, true)
	for t in e["stoffe"]:
		e["stoffe"][t] = Entwurf.neuer_stoff(2, "f3ebdc")
	e["stoffe"]["guertel"] = Entwurf.neuer_stoff(2, "0e0c10")
	var m: Node3D = load("res://modell.gd").new()
	m.rotation.y = 0.35
	v.add_child(m)
	m.zeige(e)
	m.fertig_jetzt()
	for i in 6:
		await RenderingServer.frame_post_draw
	var b := v.get_texture().get_image()
	b.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	b.save_png("res://icon.png")
	quit()
