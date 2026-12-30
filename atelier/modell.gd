extends Node3D
# DAS MODEL: eine Figur mit allem, was sie anhat. Die Formen rechnet die Grafikkarte aus (stoffe/figur.gdshaderinc),
# hier werden die Teile angelegt und ihre Regler weich an den Entwurf herangeführt. Darum verwandelt sich jeder Schnitt fließend.

const HAUT := preload("res://stoffe/haut.gdshader")
const STOFF := preload("res://stoffe/stoff.gdshader")
const HAUCH := preload("res://stoffe/hauch.gdshader")
const WAHL := preload("res://stoffe/wahl.gdshader")
const Entwurf := preload("res://entwurf.gd")
const FEIN := {10: Vector2i(110, 90), 11: Vector2i(260, 90), 12: Vector2i(80, 70), 13: Vector2i(90, 120), 14: Vector2i(64, 6), 16: Vector2i(120, 60)}
const SOFORT := ["teil", "stoff", "ausschnitt", "seite", "richtung", "muster", "muster_an", "rock_zahl", "rock_stufen", "lage", "bein_ab", "details", "details_an",
	"haarart", "pony", "haar_lang", "glatt", "kraus", "tolle", "k_ort", "k_gross", "st_a", "st_b", "st_c", "st_d", "st_r", "flecht", "welle", "zwinkert", "zaehne", "ab_hoehe", "aermel_ab"]   # diese springen, alles andere gleitet

static var _gitter := {}

var teile := {}              # Name -> MeshInstance3D
var _ist := {}               # Name -> {Regler: jetziger Wert}
var _soll := {}
var _ueberall := {}          # Regler für alle Teile (Arme, Licht)
var _ueberall_soll := {}
var zeit := 0.0
var schwung := 0.0
var _dreh_alt := 0.0
var bilder := {}             # "ober"/"unten"/"aermel" -> Textur mit den Verzierungen


# Ein Gitter aus u und v. Wo die Punkte wirklich liegen, bestimmt der Shader
static func gitter(breit: int, hoch: int) -> ArrayMesh:
	var name := breit * 1000 + hoch
	if not _gitter.has(name):
		var p := PackedVector3Array()
		var uv := PackedVector2Array()
		var ecken := PackedInt32Array()
		for y in hoch + 1:
			for x in breit + 1:
				var t := Vector2(float(x) / breit, float(y) / hoch)
				p.append(Vector3(t.x, t.y, 0))
				uv.append(t)
				if x < breit and y < hoch:
					var a := y * (breit + 1) + x
					ecken.append_array([a, a + 1, a + breit + 1, a + 1, a + breit + 2, a + breit + 1])
		var f := []
		f.resize(Mesh.ARRAY_MAX)
		f[Mesh.ARRAY_VERTEX] = p
		f[Mesh.ARRAY_TEX_UV] = uv
		f[Mesh.ARRAY_INDEX] = ecken
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
		m.custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 3, 4))
		_gitter[name] = m
	return _gitter[name]


func _teil(name: String, shader: Shader, breit: int, hoch: int, werte: Dictionary, vorrang := 0) -> void:
	var m: MeshInstance3D = teile.get(name)
	var neu := m == null
	if neu:
		m = MeshInstance3D.new()
		m.material_override = ShaderMaterial.new()
		add_child(m)
		teile[name] = m
	m.mesh = gitter(breit, hoch)
	m.visible = true
	m.material_override.shader = shader
	m.material_override.render_priority = vorrang
	var frisch := neu or not _soll.has(name)
	_soll[name] = werte
	if frisch:
		_ist[name] = werte.duplicate()
		for w in werte:
			m.material_override.set_shader_parameter(w, werte[w])
	else:
		for w in werte:
			if w in SOFORT or not _ist[name].has(w):
				_ist[name][w] = werte[w]
				m.material_override.set_shader_parameter(w, werte[w])
	for w in _ueberall:
		m.material_override.set_shader_parameter(w, _ueberall[w])


# Den ganzen Entwurf anziehen
func zeige(e: Dictionary) -> void:
	var mo: Dictionary = e["model"]
	var haut := Color(Entwurf.HAUT[int(mo["haut"])])
	var hf := Color(Entwurf.HAARFARBEN[int(mo["haarfarbe"])])
	var haar := int(mo["haar"])
	_teil("_rumpf", HAUT, 64, 90, {"teil": 0, "farbe": haut, "bein_ab": Entwurf.bein_ab(e)})
	var kopf := {"teil": 1, "farbe": haut, "lippen": Color(mo["lippen"]), "iris": Color(Entwurf.AUGEN[int(mo.get("augen", 0)) % Entwurf.AUGEN.size()]), "lider": Color(mo.get("lider", "33191a")),
		"brauen": hf.darkened(0.45).lerp(Color("1c1210"), 0.45)}
	kopf.merge(Entwurf.GESICHT_NORMAL)
	kopf.merge(Entwurf.GESICHTER[int(mo.get("gesicht", 0)) % Entwurf.GESICHTER.size()], true)
	var form: Dictionary = Entwurf.KOPF_NORMAL.duplicate()
	form.merge(Entwurf.KOPFFORMEN[int(mo.get("kopf", 0)) % Entwurf.KOPFFORMEN.size()], true)
	kopf.merge(form)
	kopf.erase("name")
	form.erase("name")
	_teil("_kopf", HAUT, 96, 96, kopf)
	for s: float in [1.0, -1.0]:
		_teil("_arm%d" % s, HAUT, 28, 90, {"teil": 2, "seite": s, "richtung": -s, "farbe": haut})
		_teil("_bein%d" % s, HAUT, 32, 70, {"teil": 3, "seite": s, "richtung": -s, "farbe": haut, "bein_ab": Entwurf.bein_ab(e)})
		_teil("_schuh%d" % s, HAUT, 28, 40, {"teil": 4, "seite": s, "richtung": s, "farbe": Color(mo["schuhe"]), "glanz": 1.0})
		_teil("_absatz%d" % s, HAUT, 14, 16, {"teil": 8, "seite": s, "richtung": -s, "farbe": Color(mo["schuhe"]), "glanz": 1.0})
	_haare(Entwurf.HAARE[haar % Entwurf.HAARE.size()], hf, str(mo.get("spitzen", "")), form)
	var t: Dictionary = Entwurf.teile(e)
	for name in t:
		var w: Dictionary = t[name]
		var art: int = w["teil"]
		if art in [12, 13]:   # Röhren sind auf beiden Seiten verschieden herum gewickelt
			w["richtung"] = -w["seite"]
		var wo := "ober" if name == "ober" else ("unten" if name == "rock" or art == 13 else ("aermel" if art == 12 else ""))
		w["details_an"] = 1.0 if bilder.has(wo) else 0.0
		if bilder.has(wo):
			w["details"] = bilder[wo]
		var g: Vector2i = FEIN[art]
		_teil(name, HAUCH if w["stoff"] in [4, 8] else STOFF, g.x, g.y, w, 10 + int(w.get("lage", 0.0)) * 2 if w["stoff"] in [4, 8] else 0)
	for name in teile:
		if not name.begins_with("_") and not t.has(name):
			teile[name].visible = false
			_soll.erase(name)
	var arme: Dictionary = Entwurf.arm_haltung(e)
	_ueberall_soll.merge(arme, true)
	_ueberall.merge(arme)   # beim ersten Mal sofort, danach gleiten die Arme
	_verteile()


# Die Frisur: eine Kappe auf dem Kopf, dazu Knoten und Strähnen
func _haare(h: Dictionary, farbe: Color, spitzen: String, form: Dictionary) -> void:
	var grund := {"farbe": farbe, "farbe2": Color(spitzen) if not spitzen.is_empty() else farbe, "spitzen": 0.0 if spitzen.is_empty() else 1.0}
	var kappe := {"teil": 5, "haarart": float(h["kappe"]), "pony": float(h.get("pony", 0)), "haar_lang": h.get("lang", 1.0), "glatt": h.get("glatt", 0.0), "kraus": h.get("kraus", 0.0), "tolle": h.get("tolle", 0.0)}
	kappe.merge(grund)
	kappe.merge(form)
	_teil("_haar", HAUT, 96, 96, kappe)
	for i in 2:
		var name := "_knoten%d" % i
		var da: bool = i < h.get("knoten", []).size()
		if da:
			var k := {"teil": 7, "k_ort": h["knoten"][i][0], "k_gross": h["knoten"][i][1], "kraus": h.get("kraus_knoten", 0.0)}
			k.merge(grund)
			_teil(name, HAUT, 48, 36, k)
		elif teile.has(name):
			teile[name].visible = false
		name = "_straehne%d" % i
		da = i < h.get("straehnen", []).size()
		if da:
			var s: Array = h["straehnen"][i]
			var w := {"teil": 6, "richtung": -1.0, "st_a": s[0], "st_b": s[1], "st_c": s[2], "st_d": s[3], "st_r": s[4], "flecht": 1.0 if h.get("zopf", false) else 0.0, "welle": h.get("welle", 0.0)}
			w.merge(grund)
			_teil(name, HAUT, 24, 130, w)
		elif teile.has(name):
			teile[name].visible = false


# Nur der Kopf mit den Haaren, für die Kärtchen beim Aussuchen
func nur_kopf(mo: Dictionary, ab: float) -> void:
	var e := Entwurf.neu()
	e["model"] = mo
	zeige(e)
	for name in teile:
		teile[name].visible = teile[name].visible and (name in ["_rumpf", "_kopf", "_haar"] or name.begins_with("_knoten") or name.begins_with("_straehne"))
		teile[name].material_override.set_shader_parameter("ab_hoehe", ab)
	fertig_jetzt()
	set_process(false)


func licht(werte: Dictionary) -> void:   # licht_stark, kante_stark ...
	_ueberall_soll.merge(werte, true)
	for w in werte:
		if not _ueberall.has(w):
			_ueberall[w] = werte[w]
	_verteile()


func _verteile() -> void:
	for t in teile.values():
		for w in _ueberall:
			t.material_override.set_shader_parameter(w, _ueberall[w])


func fertig_jetzt() -> void:   # ohne Übergang (für Fotos)
	for name in _soll:
		for w in _soll[name]:
			_ist[name][w] = _soll[name][w]
			teile[name].material_override.set_shader_parameter(w, _soll[name][w])
	_ueberall.merge(_ueberall_soll, true)
	_verteile()


func _process(delta: float) -> void:
	zeit += delta
	# Je schneller sie sich dreht, desto mehr fliegt der Stoff
	var tempo := wrapf(rotation.y - _dreh_alt, -PI, PI) / maxf(delta, 0.001)
	_dreh_alt = rotation.y
	schwung = lerpf(schwung, clampf(tempo * 0.35, -1.6, 1.6), minf(delta * 3.2, 1.0))
	var k := 1.0 - exp(-delta * 7.0)
	for name in _soll:
		var mat: ShaderMaterial = teile[name].material_override
		for w in _soll[name]:
			var soll = _soll[name][w]
			var ist = _ist[name].get(w)
			if (soll is float or soll is Color) and typeof(ist) == typeof(soll) and ist != soll:
				var neu = lerp(ist, soll, k)
				if soll is float and absf(neu - soll) < 0.0004:
					neu = soll
				elif soll is Color and absf(neu.r - soll.r) + absf(neu.g - soll.g) + absf(neu.b - soll.b) < 0.004:
					neu = soll
				_ist[name][w] = neu
				mat.set_shader_parameter(w, neu)
	var geaendert := false
	for w in _ueberall_soll:
		if _ueberall[w] != _ueberall_soll[w]:
			_ueberall[w] = lerp(_ueberall[w], _ueberall_soll[w], k)
			geaendert = true
	if geaendert:
		_verteile()
	for t in teile.values():
		if t.visible:
			t.material_override.set_shader_parameter("zeit", zeit)
			t.material_override.set_shader_parameter("schwung", schwung)


# Eine unsichtbare Zwillingsfigur zum Antippen: Ihre Farben verraten die Stelle auf dem Stoff (siehe WAHL in stoff.gdshaderinc)
func zwilling() -> Node3D:
	var n := Node3D.new()
	for name in teile:
		var m: MeshInstance3D = teile[name]
		if not m.visible or name in ["futter", "rockfutter"] or name.begins_with("ueber"):
			continue
		var z := MeshInstance3D.new()
		z.mesh = m.mesh
		var mat := ShaderMaterial.new()
		mat.shader = WAHL
		var alt: ShaderMaterial = m.material_override
		var quelle: Dictionary = _ist.get(name, {}).duplicate()
		quelle.merge(_ueberall)
		quelle.merge({"zeit": zeit, "schwung": 0.0}, true)
		if name.begins_with("_"):   # Haut: verdeckt nur, zählt aber nicht
			z.material_override = alt.duplicate()
			z.material_override.set_shader_parameter("nur_schwarz", 1.0)
			n.add_child(z)
			continue
		for w in quelle:
			mat.set_shader_parameter(w, quelle[w])
		mat.set_shader_parameter("nummer", 1.0 if name == "ober" else (2.0 if name == "rock" or name.begins_with("hose") else (3.0 if name.begins_with("aermel") else 0.0)))
		z.material_override = mat
		n.add_child(z)
	n.rotation = rotation
	return n
