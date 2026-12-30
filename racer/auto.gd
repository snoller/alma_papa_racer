extends Node3D
# SO SIEHT EIN FAHRZEUG AUS (3D). Wie es fährt, steht in fahrer.gd. Hier steht der Flitzer, die verrückten Fahrzeuge in wagen.gd.
# Vorne ist +x, oben ist +y. Ein Meter hier sind 20 Einheiten auf der Strecke.

const Bau := preload("res://bau.gd")
const Wagen := preload("res://wagen.gd")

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
var teile := []                # was sich bewegt: [Knoten, Art, Takt]
var auspuff := [Vector3(-1.76, 0.36, -0.24), Vector3(-1.76, 0.36, 0.24)]
var hopp := 0.0                # so hoch hüpft es beim Fahren
var schwebt := 0.0
var mitgift := ""              # was hinten herausfliegt: "blasen", "regenbogen", "schleim"
var spur: CPUParticles3D
var _takt := 0.0
var _uhr := 0.0
var _roll := 0.0
var _neig := 0.0
var _nick := 0.0
var _dreh := 0.0
var _altes_tempo := 0.0


func baue(farbe_nr: int, name := "", zeige_namen := true, wagen := 0) -> void:
	var farbe: Color = FARBEN[posmod(farbe_nr, FARBEN.size())]
	var hell := Color.WHITE if posmod(farbe_nr, FARBEN.size()) != 8 else Color("ff4a3a")
	karosse = Node3D.new()
	add_child(karosse)
	var b = Bau.new()
	var art: String = Wagen.WAGEN[posmod(wagen, Wagen.WAGEN.size())]["bau"]
	if art == "flitzer":
		_flitzer(b, farbe, hell)
	else:
		Wagen.new().call(art, self, b, farbe, hell)
	Bau.knoten(b.fertig(), karosse)

	# Schatten unter dem Auto
	var schatten := MeshInstance3D.new()
	var platte := PlaneMesh.new()
	platte.size = Vector2(4.4, 2.9)
	platte.material = _fleck(Color(0, 0, 0, 0.55))
	schatten.mesh = platte
	schatten.position.y = 0.09
	schatten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(schatten)

	for o in auspuff:   # Turbo-Flammen
		var f = Bau.new()
		f.saeule(Vector3.ZERO, 0.17, 0.0, 1.3, Color("ff7a1f"), 8, Basis(Vector3.BACK, PI / 2.0))
		f.saeule(Vector3(0.02, 0, 0), 0.1, 0.0, 0.8, Color("fff2a0"), 8, Basis(Vector3.BACK, PI / 2.0))
		var n: MeshInstance3D = Bau.knoten(f.fertig(), karosse, o)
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
	stoff.billboard_keep_scale = true   # sonst werden noch nicht gestartete Teilchen zu schwarzen Kugeln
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
	if not mitgift.is_empty():
		_baue_spur()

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
		schild.position.y = 2.75
		add_child(schild)


# ---------- Der Flitzer ----------

func _flitzer(b, farbe: Color, hell: Color) -> void:
	var tief := farbe.darkened(0.35)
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
	for i in 4:
		rad(Vector3(1.08 if i < 2 else -1.08, 0.36, (-0.84 if i % 2 == 0 else 0.84)), 0.36, 0.32 if i < 2 else 0.42, tief)


# ---------- Bausteine für alle Fahrzeuge ----------

# Ein Rad. Die ersten zwei lenken
func rad(o: Vector3, radius: float, dick: float, farbe: Color) -> void:
	var n := Node3D.new()
	n.position = o
	n.set_meta("radius", radius)
	add_child(n)
	var r = Bau.new()
	var quer := Basis(Vector3.RIGHT, PI / 2.0)
	r.saeule(Vector3(0, 0, -dick / 2.0), radius, radius, dick, Color("26242e"), 14, quer)
	if radius > 0.5:   # Stollen
		for k in 14:
			var w := TAU * k / 14.0
			r.kasten(Vector3(cos(w) * radius, sin(w) * radius, 0), Vector3(0.1, 0.13, dick), Color("3a3744"), Basis(Vector3.BACK, w))
	for s in [-1.0, 1.0]:
		r.saeule(Vector3(0, 0, s * dick / 2.0 - 0.02), radius * 0.56, radius * 0.56, 0.05, Color("e4e8f0"), 8, quer)
		for k in 5:
			var w := TAU * k / 5.0
			r.kasten(Vector3(cos(w) * radius * 0.33, sin(w) * radius * 0.33, s * (dick / 2.0 + 0.03)), Vector3(radius * 0.42, 0.05, 0.02), farbe, Basis(Vector3.BACK, w))
	Bau.knoten(r.fertig(), n)
	raeder.append(n)


# Ein Teil, das sich von alleine bewegt (Flügel, Schwanz, Beine ...). Was es tut, steht unten in _bewege_teile
func beweglich(modell: ArrayMesh, o: Vector3, art: String, takt: float, leuchtet := false) -> void:
	var n: MeshInstance3D = Bau.knoten(modell, karosse, o)
	if art == "glas":
		n.material_override = Bau.stoff(false, true)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif leuchtet:
		n.material_override = Bau.stoff(true)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	teile.append([n, art, takt])


func _bewege_teile(delta: float, tempo: float) -> void:
	_uhr += delta
	var eilig := clampf(absf(tempo) / 500.0, 0.0, 1.0)
	_takt += delta * (3.0 + eilig * 13.0)
	for t in teile:
		var n: Node3D = t[0]
		match t[1]:
			"fluegel":   # Vorzeichen vom Takt = Seite, Größe = wie weit
				n.rotation.x = -t[2] * (0.12 + (0.18 + 0.42 * eilig) * sin(_takt * 0.8))
			"schwanz":
				n.rotation.y = t[2] * sin(_takt * 0.7)
			"bein":
				n.rotation.z = sin(_takt + t[2]) * 0.85 * eilig
			"wackelt":
				n.rotation = Vector3(sin(_uhr * 5.0 + t[2]) * (0.10 + 0.12 * eilig), 0, sin(_uhr * 6.3 + t[2] * 2.0) * 0.12 + 0.35 * eilig)
			"rollt":
				n.rotation.z = _roll
			"lichter":
				n.basis = Basis.from_scale(Vector3(1.74, 1.0, 1.22)) * Basis(Vector3.UP, _uhr * 1.6)   # läuft oval um den Rand


# Was dabei hinten herausfliegt
func _baue_spur() -> void:
	spur = CPUParticles3D.new()
	spur.amount = 16
	spur.lifetime = 1.1
	spur.local_coords = false
	spur.position = Vector3(-1.2, 1.3 if mitgift == "blasen" else (0.9 if mitgift == "regenbogen" else 0.12), 0)
	spur.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spur.emission_box_extents = Vector3(0.4, 0.1, 0.5)
	spur.direction = Vector3.UP
	spur.spread = 50.0
	spur.gravity = Vector3(0, 0.7 if mitgift == "blasen" else 0.0, 0)
	spur.initial_velocity_min = 0.0 if mitgift == "schleim" else 0.3
	spur.initial_velocity_max = 0.05 if mitgift == "schleim" else 1.0
	spur.scale_amount_min = 0.3
	spur.scale_amount_max = 0.8
	var q := QuadMesh.new()
	var s := _fleck(Color(1, 1, 1, 0.9))
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.billboard_keep_scale = true   # sonst werden noch nicht gestartete Teilchen zu schwarzen Kugeln
	s.vertex_color_use_as_albedo = true
	q.material = s
	spur.mesh = q
	var weg := Gradient.new()   # Farbe über die Lebenszeit, am Ende durchsichtig
	if mitgift == "regenbogen":
		var farben := []
		for i in 6:
			farben.append(Color(Wagen.BUNT[i], 0.95 - i * 0.16))
		weg.offsets = PackedFloat32Array([0.0, 0.15, 0.3, 0.45, 0.65, 1.0])
		weg.colors = PackedColorArray(farben)
	else:
		var f := Color("e6f8ff") if mitgift == "blasen" else Color("a8e86a")
		weg.colors = PackedColorArray([Color(f, 0.95), Color(f, 0.0)])
	spur.color_ramp = weg
	spur.emitting = false
	add_child(spur)


# Ein kleines Foto vom Fahrzeug von der Seite, für Tabellen und die Siegerehrung
static func foto(eltern: Node, farbe_nr: int, wagen: int) -> Texture2D:
	var f := SubViewport.new()
	f.size = Vector2i(220, 150)
	f.own_world_3d = true
	f.transparent_bg = true
	f.msaa_3d = Viewport.MSAA_4X
	f.render_target_update_mode = SubViewport.UPDATE_ONCE
	eltern.add_child(f)
	var u := Environment.new()
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color("dfe8ff")
	u.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = u
	f.add_child(we)
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(-0.7, 0.4, 0)
	f.add_child(sonne)
	var k := Camera3D.new()
	k.projection = Camera3D.PROJECTION_ORTHOGONAL
	k.size = 2.9
	f.add_child(k)
	k.look_at_from_position(Vector3(3, 3.5, 12), Vector3(-0.1, 1.12, 0))
	var a = load("res://auto.gd").new()
	f.add_child(a)
	a.baue(farbe_nr, "", false, wagen)
	return f.get_texture()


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
	_roll = fmod(_roll - tempo * 0.05 / 0.36 * delta, TAU * 3600.0)
	for i in raeder.size():
		raeder[i].rotation = Vector3(0, -lenk * 0.5 if i < 2 else 0.0, 0)
		raeder[i].get_child(0).rotation.z = _roll * 0.36 / raeder[i].get_meta("radius")
	_neig = lerpf(_neig, lenk * clampf(tempo / 640.0, -1.0, 1.0) * (0.17 if w["driftet"] else 0.1), 1.0 - exp(-9.0 * delta))
	_nick = lerpf(_nick, clampf((tempo - _altes_tempo) / maxf(delta, 0.001) / 9000.0, -0.08, 0.07), 1.0 - exp(-7.0 * delta))
	_altes_tempo = tempo
	var wackelt := sin(Time.get_ticks_msec() * 0.045) * (0.03 if w["gras"] and absf(tempo) > 60.0 else 0.005)
	karosse.rotation = Vector3(-_neig, 0, _nick)
	karosse.position.y = wackelt + hopp * absf(sin(_takt * 0.5)) * clampf(absf(tempo) / 300.0, 0.0, 1.0) + schwebt * (1.0 + 0.6 * sin(_uhr * 2.6))
	if schwebt > 0.0:   # das Ufo legt sich richtig in die Kurve
		karosse.rotation = Vector3(-_neig * 2.6, 0, _nick * 2.0)
	_bewege_teile(delta, tempo)
	if spur != null:
		spur.emitting = absf(tempo) > 80.0 and visible
	_dreh = _dreh + delta * 13.0 if w["dreht"] else 0.0
	rotation.y += _dreh
	for f in flammen:
		f.visible = w["turbo"]
		f.scale = Vector3(randf_range(0.7, 1.25), 1.0, 1.0)
	qualm.emitting = (w["driftet"] or (w["gras"] and absf(tempo) > 120.0) or w["dreht"]) and visible
	qualm.color = Color("c9a878") if w["gras"] and not w["driftet"] else Color.WHITE
	blase.visible = w["schutz"]
