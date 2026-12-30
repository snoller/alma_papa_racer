extends SubViewport
# DAS TITELBILD: eine Seite wie von einem großen Modemagazin. Der Kopf vom Model ragt in den Schriftzug hinein.

const UI := preload("res://ui.gd")
const Modell := preload("res://modell.gd")
const Entwurf := preload("res://entwurf.gd")

const G := Vector2(1200, 1600)
# Hintergründe: oben, unten, Schriftfarbe, Akzent
const GRUENDE := [["d9d2c6", "b3a898", "17120f", "a3121f"], ["a3121f", "5e0912", "f7f2e9", "f0d28a"], ["c9b8c4", "8f7a92", "1a1218", "6a1440"], ["18161c", "3a343c", "f7f2e9", "c9a24e"],
	["e8c9b4", "c48f74", "20120e", "8a1420"], ["9fb4b0", "5a7674", "f7f2e9", "f0d28a"], ["f4f0e8", "ddd5c6", "17120f", "1c3fae"]]
const ZEILEN := {0: ["Reine\nBaumwolle", "Schlicht kann alles"], 1: ["Samt nach\nMitternacht", "Ein Vorhang geht auf"], 2: ["Seide,\ndie flüstert", "Der große Glanz"], 3: ["Jeans geht\nin die Oper", "Aus alt wird Abend"],
	4: ["Ein Hauch\nvon Tüll", "Leicht wie Luft"], 5: ["Bitte\nfunkeln!", "Bei Tag und Nacht"], 6: ["Leder\nund Mut", "Die neue Strenge"], 7: ["Tweed lebt", "Großmutter hatte recht"], 8: ["Alles\nSpitze", "Das Kleid der Saison"]}

var _daten := {}
var _entwurf := {}
var _modell: Node3D
var _grund: Control
var _vorne: Control


func baue(entwurf: Dictionary, daten: Dictionary, bilder: Dictionary) -> void:
	_entwurf = entwurf
	_daten = daten
	size = Vector2i(G)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_grund = Control.new()
	_grund.size = G
	_grund.draw.connect(_male_grund)
	add_child(_grund)
	var r := SubViewportContainer.new()
	r.size = G
	r.stretch = true
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	var v := SubViewport.new()
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	r.add_child(v)
	var k := Camera3D.new()
	k.fov = 18.0
	k.near = 0.5
	v.add_child(k)
	var weit: bool = entwurf["schleppe"] > 0.3 or entwurf["ueber"] == "schleppe" or entwurf["ueber"] == "wolke" or entwurf["unten"] == "ball" or Entwurf.HAARE[int(entwurf["model"]["haar"])].get("breit", false)
	var hoch := 2.20 if weit else 2.02
	var d := hoch / (2.0 * tan(deg_to_rad(9.0)))
	k.look_at_from_position(Vector3(0, 0.92 + d * 0.02, d), Vector3(0, 0.955 if weit else 0.93, 0))
	_modell = Modell.new()
	v.add_child(_modell)
	_modell.bilder = bilder
	_modell.zeige(entwurf)
	_modell.fertig_jetzt()
	_modell.licht({"licht_stark": 1.08, "kante_stark": 1.25})
	_vorne = Control.new()
	_vorne.size = G
	_vorne.draw.connect(_male_vorne)
	add_child(_vorne)
	drehe(daten["dreh"])


func drehe(w: float) -> void:
	_modell.rotation.y = w


func beschrifte(daten: Dictionary) -> void:
	_daten = daten
	_grund.queue_redraw()
	_vorne.queue_redraw()


func _male_grund() -> void:
	var f: Array = GRUENDE[_daten["grund"]]
	var a := Color(f[0])
	var b := Color(f[1])
	_grund.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(G.x, 0), G, Vector2(0, G.y)]), PackedColorArray([a.lightened(0.10), a, b, b.lightened(0.05)]))
	for i in 26:   # weiches Studiolicht hinter dem Model
		var t := i / 26.0
		_grund.draw_circle(Vector2(G.x * 0.44, G.y * 0.46), lerpf(760.0, 60.0, t), Color(a.lightened(0.5), 0.022))
	for i in 12:   # Schatten auf dem Boden
		_grund.draw_set_transform(Vector2(G.x / 2.0, G.y * 0.955), 0.0, Vector2(1.0, 0.17))
		_grund.draw_circle(Vector2.ZERO, lerpf(430.0, 90.0, i / 12.0), Color(0, 0, 0, 0.035))
	_grund.draw_set_transform(Vector2.ZERO)
	var schrift := UI.gesperrt(6, UI.fett)
	var name := Spiel.haus().to_upper()
	var gross := 60
	while schrift.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x < G.x - 96.0 and gross < 400:
		gross += 4
	var links := (G.x - schrift.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x) / 2.0   # kurze Namen stehen in der Mitte
	_grund.draw_string(schrift, Vector2(links - 2.0, 92 + maxf(gross * 0.66, 120.0)), name, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, Color(f[2]))


func b_unten(f: Array) -> Color:   # dunkler Ton passend zum Hintergrund
	var c := Color(f[1])
	return Color.from_hsv(c.h, minf(c.s * 1.3, 0.8), 0.10)


func _male_vorne() -> void:
	var f: Array = GRUENDE[_daten["grund"]]
	var farbe := Color(f[2])
	var akzent := Color(f[3])
	UI.text(_vorne, Vector2(56, 60), _daten.get("zeile", "MODE AUS DER DACHKAMMER"), 25, farbe, 0.0, UI.gesperrt(4))
	var heft := "NR. %d  ·  WINTER" % int(_daten.get("nummer", 1))
	var breit := UI.gesperrt(4).get_string_size(heft, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	UI.text(_vorne, Vector2(G.x - 56 - breit, 60), heft, 25, farbe, 0.0, UI.gesperrt(4))
	# links: der Stoff, um den es geht
	var haupt: int = _entwurf["stoffe"]["unten"]["stoff"]
	if 5 in Entwurf.benutzt(_entwurf) and haupt != 5 and randi() % 2 == 0:
		haupt = 5
	haupt = _daten.get("stoff", haupt)
	_daten["stoff"] = haupt
	var y := 470.0
	var gr := UI.passend(UI.kursiv, ZEILEN[haupt][0], 250.0, 76)
	for z in ZEILEN[haupt][0].split("\n"):
		UI.text(_vorne, Vector2(56, y), z, gr, farbe, 0.0, UI.kursiv)
		y += 72.0
	UI.text(_vorne, Vector2(58, y - 18), ZEILEN[haupt][1], 30, farbe)
	# rechts: kleine Schlagzeilen
	var rechts := []
	if not _daten.get("schlagzeile", []).is_empty():
		rechts.append([Spiel.eigen(_daten["schlagzeile"][0]).to_upper(), _daten["schlagzeile"][1]])
	if _entwurf["details"].any(func(d): return d["art"] == "tasche"):
		rechts.append(["TASCHEN!", "Was steckt darin?"])
	if not _entwurf["details"].is_empty():
		rechts.append(["VON HAND", "%d Stiche Liebe" % (_entwurf["details"].size() * 137 + 212)])
	rechts.append([Spiel.mein_name.to_upper(), "Der neue Stern"])
	y = 436.0
	for z in rechts.slice(0, 3):
		var b1 := UI.gesperrt(3, UI.fett).get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		var b2 := UI.kursiv.get_string_size(z[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		UI.text(_vorne, Vector2(G.x - 56 - b1, y), z[0], 32, akzent, 0.0, UI.gesperrt(3, UI.fett))
		UI.text(_vorne, Vector2(G.x - 56 - b2, y + 38), z[1], 32, farbe, 0.0, UI.kursiv)
		y += 104.0
	# unten: der Name, auf einem dunklen Verlauf, damit man ihn über jedem Kleid lesen kann
	var dunkel := Color(b_unten(f), 0.0)
	_vorne.draw_polygon(PackedVector2Array([Vector2(0, G.y - 420), Vector2(G.x, G.y - 420), G, Vector2(0, G.y)]), PackedColorArray([dunkel, dunkel, Color(dunkel, 0.88), Color(dunkel, 0.88)]))
	farbe = UI.PAPIER
	var name: String = _daten["name"].strip_edges()
	if name.is_empty():
		name = "Ohne Titel"
	var gross := UI.passend(UI.kursiv, name, G.x - 420.0, 118)
	UI.text(_vorne, Vector2(54, G.y - 104), name, gross, farbe, 0.0, UI.kursiv)
	UI.text(_vorne, Vector2(58, G.y - 54), "ENTWORFEN VON " + Spiel.mein_name.to_upper(), 27, farbe, 0.0, UI.gesperrt(4))
	# Strichcode, wie es sich gehört
	var o := G - Vector2(236, 150)
	_vorne.draw_rect(Rect2(o, Vector2(180, 96)), Color("fbf8f0"))
	var x := 10.0
	var i := 0
	while x < 168.0:
		var b := 2.0 + (i * 7 + hash(name) % 5) % 4
		_vorne.draw_rect(Rect2(o + Vector2(x, 8), Vector2(b, 66)), Color("17120f"))
		x += b + 2.0 + (i * 3) % 4
		i += 1
	UI.text(_vorne, o + Vector2(90, 91), "4 29121 00012 6", 16, Color("17120f"), 170)
