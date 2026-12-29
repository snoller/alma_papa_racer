extends Node3D
# SO SIEHT EIN RENNAUTO AUS (3D). Wie es fährt, steht in fahrer.gd.
# Vorne ist +x, oben ist +y. Ein Meter hier sind 20 Einheiten auf der Strecke.

const Bau := preload("res://bau.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN! (die zehn Autofarben)
# ================================================================
const FARBEN := [Color("ff5fbf"), Color("3f8cff"), Color("ffc21f"), Color("4fcf4a"), Color("ff4a3a"),
	Color("9a5cff"), Color("ff8a1f"), Color("19cdc0"), Color("f4f4f8"), Color("4a4f60")]
const FARB_NAMEN := ["Rosa", "Blau", "Gelb", "Grün", "Rot", "Lila", "Orange", "Türkis", "Weiß", "Schwarz"]
# ================================================================

var karosse: Node3D            # neigt sich in der Kurve
var raeder := []               # [vorne links, vorne rechts, hinten links, hinten rechts]
var flammen := []
var qualm: CPUParticles3D
var blase: MeshInstance3D
var schild: Label3D
var _roll := 0.0
var _neig := 0.0
var _nick := 0.0
var _dreh := 0.0
var _altes_tempo := 0.0


func baue(farbe_nr: int, name := "", zeige_namen := true) -> void:
	var farbe: Color = FARBEN[posmod(farbe_nr, FARBEN.size())]
	var tief := farbe.darkened(0.35)
	var hell := Color.WHITE if farbe_nr != 8 else Color("ff4a3a")
	karosse = Node3D.new()
	add_child(karosse)
	var b = Bau.new()
	# Wanne mit runder Schnauze, Motorhaube, Seitenkästen
	b.profil([Vector2(-1.55, 0.28), Vector2(1.35, 0.24), Vector2(1.72, 0.36), Vector2(1.74, 0.5), Vector2(1.45, 0.62), Vector2(0.55, 0.78), Vector2(-0.95, 0.82), Vector2(-1.6, 0.74)], 1.3, farbe, 1.12)
	for s in [-1.0, 1.0]:
		b.lage(Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 0.78)))
		b.profil([Vector2(-0.95, 0.26), Vector2(0.62, 0.26), Vector2(0.78, 0.4), Vector2(0.55, 0.62), Vector2(-0.9, 0.66)], 0.36, tief, 0.3)
	b.lage()
	# Rennstreifen
	b.profil([Vector2(1.46, 0.635), Vector2(1.44, 0.6), Vector2(0.55, 0.76), Vector2(0.56, 0.8)], 0.34, hell)
	b.kasten(Vector3(-1.3, 0.81, 0), Vector3(0.55, 0.04, 0.34), hell)
	# Cockpit und Scheibe
	b.kasten(Vector3(-0.28, 0.8, 0), Vector3(1.0, 0.09, 0.78), Color("23202e"))
	b.profil([Vector2(0.28, 0.8), Vector2(0.52, 0.78), Vector2(0.16, 1.12), Vector2(0.1, 1.12)], 0.86, Color("9fdcf4"), 0.7)
	# Überrollbügel und Spoiler
	for s in [-1.0, 1.0]:
		b.saeule(Vector3(-0.82, 0.78, s * 0.36), 0.05, 0.05, 0.5, Color("d8dce6"), 6)
		b.kasten(Vector3(-1.45, 0.96, s * 0.42), Vector3(0.1, 0.36, 0.06), Color("33303f"))
		b.kasten(Vector3(-1.5, 1.2, s * 0.83), Vector3(0.52, 0.28, 0.05), hell)
	b.kasten(Vector3(-0.82, 1.28, 0), Vector3(0.1, 0.1, 0.82), Color("d8dce6"))
	b.kasten(Vector3(-1.5, 1.16, 0), Vector3(0.46, 0.06, 1.64), farbe, Basis(Vector3.BACK, 0.14))
	# Scheinwerfer, Rücklichter, Auspuff, Stoßstangen
	for s in [-1.0, 1.0]:
		b.kugel(Vector3(1.58, 0.52, s * 0.4), Vector3(0.13, 0.12, 0.14), Color("fffbe0"), 4, 7)
		b.kasten(Vector3(-1.6, 0.6, s * 0.44), Vector3(0.06, 0.13, 0.26), Color("ff2a2a"))
		b.saeule(Vector3(-1.5, 0.36, s * 0.24), 0.09, 0.11, 0.26, Color("8a90a0"), 8, Basis(Vector3.BACK, PI / 2.0))
	b.kasten(Vector3(1.68, 0.3, 0), Vector3(0.14, 0.12, 1.3), Color("33303f"))
	b.kasten(Vector3(-1.62, 0.32, 0), Vector3(0.1, 0.14, 1.2), Color("33303f"))
	# Der Fahrer: Overall, Arme am Lenkrad, Helm mit Visier
	b.saeule(Vector3(-0.42, 0.78, 0), 0.27, 0.2, 0.36, tief.lerp(Color.WHITE, 0.25), 8)
	for s in [-1.0, 1.0]:
		b.kasten(Vector3(-0.14, 0.98, s * 0.2), Vector3(0.5, 0.11, 0.11), tief.lerp(Color.WHITE, 0.25), Basis(Vector3.UP, s * 0.2))
	b.saeule(Vector3(0.12, 0.88, 0), 0.17, 0.17, 0.05, Color("23202e"), 10, Basis(Vector3.BACK, 1.1))
	b.kugel(Vector3(-0.42, 1.38, 0), Vector3(0.31, 0.3, 0.3), farbe, 7, 11)
	b.kasten(Vector3(-0.2, 1.4, 0), Vector3(0.2, 0.15, 0.42), Color("1a1f33"))
	b.kasten(Vector3(-0.42, 1.67, 0), Vector3(0.46, 0.05, 0.12), hell)
	Bau.knoten(b.fertig(), karosse)

	for i in 4:
		var rad := Node3D.new()
		rad.position = Vector3(1.08 if i < 2 else -1.08, 0.36, (-0.84 if i % 2 == 0 else 0.84))
		add_child(rad)
		var r = Bau.new()
		var quer := Basis(Vector3.RIGHT, PI / 2.0)
		var dick := 0.32 if i < 2 else 0.42
		r.saeule(Vector3(0, 0, -dick / 2.0), 0.36, 0.36, dick, Color("26242e"), 14, quer)
		for s in [-1.0, 1.0]:
			r.saeule(Vector3(0, 0, s * dick / 2.0 - 0.02), 0.2, 0.2, 0.05, Color("e4e8f0"), 8, quer)
			for k in 5:
				var w := TAU * k / 5.0
				r.kasten(Vector3(cos(w) * 0.12, sin(w) * 0.12, s * (dick / 2.0 + 0.03)), Vector3(0.15, 0.05, 0.02), tief, Basis(Vector3.BACK, w))
		Bau.knoten(r.fertig(), rad)
		raeder.append(rad)

	# Schatten unter dem Auto
	var schatten := MeshInstance3D.new()
	var platte := PlaneMesh.new()
	platte.size = Vector2(4.4, 2.9)
	platte.material = _fleck(Color(0, 0, 0, 0.55))
	schatten.mesh = platte
	schatten.position.y = 0.09
	schatten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(schatten)

	for s in [-1.0, 1.0]:   # Turbo-Flammen
		var f = Bau.new()
		f.saeule(Vector3.ZERO, 0.17, 0.0, 1.3, Color("ff7a1f"), 8, Basis(Vector3.BACK, PI / 2.0))
		f.saeule(Vector3(0.02, 0, 0), 0.1, 0.0, 0.8, Color("fff2a0"), 8, Basis(Vector3.BACK, PI / 2.0))
		var n: MeshInstance3D = Bau.knoten(f.fertig(), karosse, Vector3(-1.76, 0.36, s * 0.24))
		n.material_override = Bau.stoff(true)
		n.visible = false
		flammen.append(n)

	qualm = CPUParticles3D.new()
	qualm.amount = 22
	qualm.lifetime = 0.6
	qualm.emitting = false
	qualm.local_coords = false
	qualm.position = Vector3(-1.3, 0.25, 0)
	qualm.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	qualm.emission_box_extents = Vector3(0.2, 0.05, 0.8)
	qualm.direction = Vector3.UP
	qualm.spread = 40.0
	qualm.gravity = Vector3(0, 1.0, 0)
	qualm.initial_velocity_min = 0.6
	qualm.initial_velocity_max = 1.6
	qualm.scale_amount_min = 0.6
	qualm.scale_amount_max = 1.5
	var puff := QuadMesh.new()
	var stoff := _fleck(Color(1, 1, 1, 0.6))
	stoff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	stoff.vertex_color_use_as_albedo = true
	puff.material = stoff
	qualm.mesh = puff
	var kurve := Curve.new()
	kurve.add_point(Vector2(0, 0.4))
	kurve.add_point(Vector2(1, 1.0))
	qualm.scale_amount_curve = kurve
	var verlauf := Gradient.new()
	verlauf.set_color(0, Color(1, 1, 1, 0.8))
	verlauf.set_color(1, Color(1, 1, 1, 0.0))
	qualm.color_ramp = verlauf
	add_child(qualm)

	# Schutzblase
	blase = MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = 2.0
	k.height = 3.4
	k.radial_segments = 20
	k.rings = 10
	var glas := StandardMaterial3D.new()
	glas.albedo_color = Color(0.5, 0.9, 1.0, 0.28)
	glas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.material = glas
	blase.mesh = k
	blase.position.y = 0.8
	blase.visible = false
	add_child(blase)

	if zeige_namen:
		schild = Label3D.new()
		schild.text = name
		schild.font_size = 64
		schild.pixel_size = 0.0065
		schild.visibility_range_begin = 9.5   # ganz nah wäre die Schrift riesig
		schild.outline_size = 18
		schild.modulate = farbe.lightened(0.45)
		schild.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		schild.position.y = 2.5
		add_child(schild)


static var _fleck_bild: GradientTexture2D

static func _fleck(farbe: Color) -> StandardMaterial3D:
	if _fleck_bild == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		_fleck_bild = GradientTexture2D.new()
		_fleck_bild.gradient = g
		_fleck_bild.width = 64
		_fleck_bild.height = 64
		_fleck_bild.fill = GradientTexture2D.FILL_RADIAL
		_fleck_bild.fill_from = Vector2(0.5, 0.5)
		_fleck_bild.fill_to = Vector2(1.0, 0.5)
	var s := StandardMaterial3D.new()
	s.albedo_texture = _fleck_bild
	s.albedo_color = farbe
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return s


# Jedes Bild: Räder drehen, Karosse neigen, Flammen und Qualm.
# w: "tempo", "lenk", "turbo", "driftet", "dreht", "schutz", "gras", "gas"
func bewege(delta: float, w: Dictionary) -> void:
	var tempo: float = w["tempo"]
	var lenk: float = w["lenk"]
	_roll = fposmod(_roll - tempo * 0.05 / 0.36 * delta, TAU)
	for i in 4:
		raeder[i].rotation = Vector3(0, -lenk * 0.5 if i < 2 else 0.0, 0)
		raeder[i].get_child(0).rotation.z = _roll
	_neig = lerpf(_neig, lenk * clampf(tempo / 640.0, -1.0, 1.0) * (0.17 if w["driftet"] else 0.1), 1.0 - exp(-9.0 * delta))
	_nick = lerpf(_nick, clampf((tempo - _altes_tempo) / maxf(delta, 0.001) / 9000.0, -0.08, 0.07), 1.0 - exp(-7.0 * delta))
	_altes_tempo = tempo
	var wackelt := sin(Time.get_ticks_msec() * 0.045) * (0.03 if w["gras"] and absf(tempo) > 60.0 else 0.005)
	karosse.rotation = Vector3(-_neig, 0, _nick)
	karosse.position.y = wackelt
	_dreh = _dreh + delta * 13.0 if w["dreht"] else 0.0
	rotation.y += _dreh
	for f in flammen:
		f.visible = w["turbo"]
		f.scale = Vector3(randf_range(0.7, 1.25), 1.0, 1.0)
	qualm.emitting = (w["driftet"] or (w["gras"] and absf(tempo) > 120.0) or w["dreht"]) and visible
	qualm.color = Color("c9a878") if w["gras"] and not w["driftet"] else Color.WHITE
	blase.visible = w["schutz"]
