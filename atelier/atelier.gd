extends Control
# ATELIER ZWIRN: Startseite, Geheimauftrag, Entwurfstisch, Enthüllung und Lookbook.
# Der Entwurf selbst steht in entwurf.gd, das Model in modell.gd, die Verzierungen in verzierung.gd.

const UI := preload("res://ui.gd")
const Kino := preload("res://kino.gd")
const Entwurf := preload("res://entwurf.gd")
const Modell := preload("res://modell.gd")
const Muster := preload("res://muster.gd")
const Skizze := preload("res://skizze.gd")
const Verzierung := preload("res://verzierung.gd")
const Hintergrund := preload("res://hintergrund.gd")
const Maler := preload("res://maler.gd")
const Titelbild := preload("res://titelbild.gd")

const Auftraege := preload("res://auftraege.gd")
const Aufstieg := preload("res://aufstieg.gd")
const Naht := preload("res://naht.gd")
const Ateliers := preload("res://ateliers.gd")
const Pinnwand := preload("res://pinnwand.gd")

var seite := ""
var g := Vector2(1280, 720)
var uhr := 0.0
var entwurf := {}
var auftrag := {}                # der Auftrag, an dem Romy gerade näht (leer = freier Entwurf)
var offen := {}                  # der Brief, der gerade gezeigt wird
var ergebnis := {}               # wie gut wurde genäht? {"punkte", "sterne", ...}
var genaeht := 0                 # Kennzahl vom zuletzt genähten Entwurf: unverändert muss er nicht noch einmal unter die Nadel
var naht: Control

var hinter: Control              # Dachkammer oder Bühne
var raum: SubViewport
var raum_name := ""
var rahmen: SubViewportContainer
var platz := Rect2()             # wo das Model auf dem Bildschirm steht
var zu_langsam := false
var _ruckelt := 0.0
var fenster: SubViewport
var kamera: Camera3D
var koepfe: SubViewport      # die Porträts beim Reiter Model
var koepfe_modelle := []
var koepfe_zeigen := {}
var modell: Node3D
var blatt: Control
var verzierung

var seitlich := 0.0              # Model aus der Mitte rücken (Anteil der Bildbreite)
var blick := {"y": 0.98, "hoch": 2.3}   # Kamera: worauf sie schaut und wie viel Höhe sie zeigt
var blick_soll := {"y": 0.98, "hoch": 2.3}
var dreh := 0.35
var dreh_tempo := 0.0
var dreh_ziel := 999.0           # unter 100: dorthin dreht sie sich von allein
var dreht_selbst := 0.0          # Tempo, mit dem sich das Model von allein dreht
var greift := false

# Entwurfstisch
var reiter := "schnitt"
var stoff_teil := "alles"
var karten := []                 # alles, was neu gemalt werden muss, wenn sich der Entwurf ändert
var rolle_merken := {}
var proben: SubViewport
var proben_gitter := []
var werkzeug := "stich"
var garn := "bd9238"
var stich_gross := 0.45
var stich_dreh := 0.0
var spiegeln := true
var wahlbild: Image
var _wartet := []
var _malt := false
var schau_uhr := 0.0
var vorbilder := []
var vorbild_nr := 0


func _ready() -> void:
	theme = Theme.new()
	theme.default_font = UI.schrift
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hinter = Control.new()
	hinter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hinter.draw.connect(func():
		if raum != null:
			hinter.draw_texture_rect(raum.get_texture(), Rect2(Vector2.ZERO, g), false))
	var weich := Shader.new()   # leicht unscharf, wie auf einem Foto
	weich.code = "shader_type canvas_item; void fragment(){ vec4 s = texture(TEXTURE, UV) * 0.2; for (int i = 0; i < 8; i++){ float w = float(i) * 0.785; s += texture(TEXTURE, UV + vec2(cos(w), sin(w)) * TEXTURE_PIXEL_SIZE * (i % 2 == 0 ? 1.1 : 2.2)) * 0.1; } COLOR = vec4(s.rgb, 1.0); }"
	var weich_mat := ShaderMaterial.new()
	weich_mat.shader = weich
	hinter.material = weich_mat
	add_child(hinter)
	rahmen = SubViewportContainer.new()
	rahmen.stretch = true
	rahmen.gui_input.connect(_am_model)
	add_child(rahmen)
	fenster = SubViewport.new()
	fenster.own_world_3d = true
	fenster.transparent_bg = true
	fenster.msaa_3d = Viewport.MSAA_4X
	rahmen.add_child(fenster)
	kamera = Camera3D.new()
	kamera.fov = 20.0
	kamera.near = 0.5
	fenster.add_child(kamera)
	modell = Modell.new()
	fenster.add_child(modell)
	_schatten(fenster)
	verzierung = Verzierung.new()
	add_child(verzierung)
	blatt = Control.new()
	blatt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(blatt)
	entwurf = Spiel.letzter.duplicate(true) if Spiel.letzter.has("stoffe") else Entwurf.neu()
	vorbilder = _vorbilder()
	get_viewport().size_changed.connect(_umbauen)
	_umbauen()
	Spiel.musik("musik_atelier")
	Austausch.geaendert.connect(_vom_anderen_geraet)
	get_window().focus_entered.connect(func(): _schau_nach())
	_schau_nach()
	if Spiel.ateliers.is_empty():   # zum ersten Mal hier: ein eigenes Atelier gründen
		gruenden("")
	else:
		start()


func hoch() -> bool:
	return g.y > g.x


func _umbauen() -> void:
	g = get_viewport_rect().size
	for c in [hinter, blatt]:
		c.size = g
	_hintergrund(raum_name if not raum_name.is_empty() else ort_bild() + "_start", true)
	if seite == "naehspiel" and is_instance_valid(naht):   # mitten in der Naht nicht von vorn anfangen
		naht.neue_groesse(g)
	elif not seite.is_empty():
		call(seite)


# Ein weicher Schatten unter den Füßen
static func _schatten(eltern: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 1.7)
	m.mesh = q
	m.rotation.x = -PI / 2.0
	m.position.y = 0.002
	var s := Shader.new()
	s.code = "shader_type spatial; render_mode unshaded, depth_draw_never; uniform float stark = 0.62; void fragment(){ float d = length(UV - 0.5) * 2.0; ALBEDO = vec3(0.02, 0.012, 0.016); ALPHA = stark * pow(clamp(1.0 - d, 0.0, 1.0), 1.6); }"
	var mat := ShaderMaterial.new()
	mat.shader = s
	mat.render_priority = -10
	m.material_override = mat
	eltern.add_child(m)
	return m


# Den Hintergrund nur einmal malen, danach ist er ein fertiges Bild
func _hintergrund(welcher: String, neu := false) -> void:
	if welcher == raum_name and not neu:
		return
	raum_name = welcher
	var alt := raum
	var gross := g
	raum = Kino.leinwand(self, g, 1.0, _male_raum.bind(welcher, gross))
	for i in 3:
		await get_tree().process_frame
	if alt != null and is_instance_valid(alt):
		alt.queue_free()
	hinter.queue_redraw()


func _male_raum(c: CanvasItem, welcher: String, gross: Vector2) -> void:
	var h := gross.y > gross.x
	var ort: String = Hintergrund.RAEUME[int(Spiel.stand["werkstatt"])]
	var maschine := int(Spiel.stand["maschine"])
	if welcher == "buehne":
		Hintergrund.male(c, "buehne", gross, gross / 2.0, gross.y * (2.12 / 2.35 if h else 2.12 / 2.15))
	elif welcher.ends_with("start"):   # da steht der Name schon groß, darum ohne Schild
		Hintergrund.male(c, ort, gross, Vector2(gross.x * 0.5, gross.y * 0.445) if h else Vector2(gross.x * 0.72, gross.y / 2.0), gross.y * (0.55 if h else 1.0), maschine)
	elif welcher.ends_with("tisch"):   # das Model steht in der Mitte von dem Teil, den das Papier frei lässt
		var frei := gross.y - clampf(gross.y * 0.43, 520.0, 700.0) - 60.0
		Hintergrund.male(c, ort, gross if h else Vector2(gross.x - 560.0, gross.y), Vector2(gross.x * 0.56, 70.0 + frei / 2.0) if h else Vector2((gross.x - 560.0) / 2.0, gross.y / 2.0), frei if h else gross.y, maschine, true)
	else:
		Hintergrund.male(c, ort, gross, gross / 2.0, gross.y * (0.5 if h else 1.0), maschine, true)


func ort_bild() -> String:
	return Auftraege.ORTE[int(Spiel.stand["werkstatt"])]["bild"]


# Die Seiten vom Aufstieg stehen in aufstieg.gd
func ateliers() -> void:
	_hintergrund(ort_bild())
	Ateliers.liste(self)


const RUHIG := ["start", "ateliers", "auftraege", "werkstatt", "lookbook"]   # hier darf sich die Seite von selbst erneuern

func _schau_nach() -> void:   # hat ein anderes Gerät an diesem Atelier weitergearbeitet?
	if seite in RUHIG or seite.is_empty():
		Austausch.gleiche_ab(Spiel.aktiv)


func _vom_anderen_geraet() -> void:
	if seite in RUHIG:
		_neu_anfangen(seite)


func codeseite() -> void:
	_hintergrund(ort_bild())
	Ateliers.code_zeigen(self)


func codeeingabe() -> void:
	_hintergrund(ort_bild())
	Ateliers.code_oeffnen(self)


var gruende_id := ""
var gruende_werte := {}

func gruenden(id: String) -> void:   # id leer = ein neues
	gruende_id = id
	gruende_werte = {"name": "", "wer": Spiel.mein_name if Spiel.name_fest and Spiel.ateliers.is_empty() else "", "farbe": Ateliers.FARBEN[Spiel.ateliers.size() % Ateliers.FARBEN.size()]}
	if not id.is_empty():
		for w in gruende_werte:
			gruende_werte[w] = Spiel.ateliers[id][w]
	gruendung()


func gruendung() -> void:
	_hintergrund(ort_bild())
	Ateliers.gruenden(self)


func eroeffne(name: String, wer: String, farbe: String) -> void:
	Spiel.name_fest = true
	Spiel.gruende(name, wer, farbe)
	Spiel.ton("umzug")
	_neu_anfangen()


func wechsle(id: String) -> void:
	Spiel.waehle(id)
	Spiel.harfe(int(id))
	_neu_anfangen()
	Austausch.gleiche_ab(id)


func _neu_anfangen(wohin := "start") -> void:   # alles vom vorigen Atelier vergessen
	auftrag = {}
	titel = {}
	ergebnis = {}
	genaeht = 0
	entwurf = Spiel.letzter.duplicate(true) if Spiel.letzter.has("stoffe") else Entwurf.neu()
	raum_name = ""
	call(wohin)


func auftraege() -> void:
	_hintergrund(ort_bild())
	Aufstieg.auftraege(self)


func werkstatt() -> void:
	_hintergrund(ort_bild() + "_tisch")
	Aufstieg.werkstatt(self)


func umzug() -> void:
	Aufstieg.umzug(self)


func bilanz() -> void:
	Aufstieg.bilanz(self)


func zeige_letztes() -> void:   # was Romy zuletzt genäht hat, steht in der Werkstatt
	var e: Dictionary = Spiel.letzter if Spiel.letzter.has("stoffe") else vorbilder[0]
	modell.bilder = verzierung.bilder(e)
	verzierung.male_neu(e)
	modell.zeige(e)


func _seite(name: String, wo: Rect2) -> void:
	seite = name
	karten.clear()
	for k in blatt.get_children():
		k.queue_free()
	platz = wo
	_schaerfe()
	rahmen.visible = true
	seitlich = 0.0
	modell.licht({"licht_stark": 1.0, "kante_stark": 1.0})


# Das Model auf guten Bildschirmen schärfer malen. Kommt das Gerät nicht mit, wieder gröber
func _schaerfe() -> void:
	var fein := clampf(get_window().size.x / g.x, 1.0, 1.6) if not zu_langsam else 1.0
	rahmen.position = platz.position
	rahmen.scale = Vector2.ONE / fein
	rahmen.size = platz.size * fein
	fenster.msaa_3d = Viewport.MSAA_2X if zu_langsam or fein > 1.3 else Viewport.MSAA_4X


func zeige() -> void:   # den Entwurf anziehen
	modell.bilder = verzierung.bilder(entwurf)
	verzierung.male_neu(entwurf)
	if not schuhblick:
		modell.zeige(entwurf)
		return
	var e := entwurf.duplicate(true)   # beim Schuhe-Aussuchen hebt sie kurz den Saum
	e["laenge"] = minf(e["laenge"], 0.74 if Entwurf.ist_hose(e) else 0.58)
	e["schleppe"] = 0.0
	e["ueber"] = "ohne"
	modell.zeige(e)


var schuhblick := false      # schaut die Kamera gerade auf die Schuhe?

func _schau_schuhe(an: bool) -> void:
	if schuhblick != an and seite == "tisch" and reiter == "model":
		schuhblick = an
		zeige()
		_schau_hin()


# =================================================================
#  STARTSEITE
# =================================================================

func start() -> void:
	auftrag = {}
	_hintergrund(ort_bild() + "_start")
	var h := hoch()
	_seite("start", Rect2(0, g.y * 0.17, g.x, g.y * 0.55) if h else Rect2(Vector2.ZERO, g))
	seitlich = 0.0 if h else -0.22
	blick_soll = {"y": 0.95, "hoch": 2.18}
	dreht_selbst = 0.35
	schau_uhr = 0.0
	_vorbild()
	if h:
		UI.bild(blatt, Rect2(0, g.y * 0.66, g.x, g.y * 0.34), func(c): _verlauf(c, Rect2(Vector2.ZERO, c.size), Color(0.05, 0.03, 0.04, 0), Color(0.05, 0.03, 0.04, 0.92)))
		UI.bild(blatt, Rect2(0, 0, g.x, 330), func(c): _verlauf(c, Rect2(Vector2.ZERO, c.size), Color(0.05, 0.03, 0.04, 0.86), Color(0.05, 0.03, 0.04, 0)))
	else:
		UI.bild(blatt, Rect2(0, 0, g.x * 0.55, g.y), func(c): _verlauf(c, Rect2(Vector2.ZERO, c.size), Color(0.05, 0.03, 0.04, 0.80), Color(0.05, 0.03, 0.04, 0), true))
	var x := 40.0 if h else 70.0
	var b := g.x - 80.0 if h else 480.0
	var mitte := HORIZONTAL_ALIGNMENT_CENTER if h else HORIZONTAL_ALIGNMENT_LEFT
	UI.schild(blatt, "ATELIER", Rect2(x + 4, 34 if h else 84, b, 40), 30, Color(UI.PAPIER, 0.85), UI.gesperrt(14), mitte)
	UI.schild(blatt, Spiel.haus(), Rect2(x - 4, 58 if h else 112, b, 170), 168, UI.PAPIER, UI.kursiv, mitte)
	var y := g.y * 0.725 if h else 306.0
	var n: Dictionary = Auftraege.naechster(Spiel.stand)
	if not n.is_empty():
		var text: String = "Der Geheimauftrag" if n["id"] == "x1" else ("Ein neuer Brief von X" if n["wer"] == "X" else "Post von " + n["wer"])
		UI.knopf(blatt, text, Rect2(x, y, b, 80), "rot", 26, zeige_brief.bind(n))
	elif Auftraege.darf_umziehen(Spiel.stand):
		UI.knopf(blatt, "Zeit zum Umziehen!", Rect2(x, y, b, 80), "rot", 26, werkstatt)
	else:
		UI.knopf(blatt, "Alle Aufträge geschafft", Rect2(x, y, b, 80), "rot", 26, auftraege)
	UI.knopf(blatt, "Frei entwerfen", Rect2(x, y + 92, b, 70), "hell", 24, func(): _beginne({}))
	var hb := (b - 20.0) / 3.0
	UI.knopf(blatt, "Aufträge", Rect2(x, y + 174, hb, 60), "hell", 20, auftraege)
	UI.knopf(blatt, "Werkstatt", Rect2(x + hb + 10, y + 174, hb, 60), "hell", 20, werkstatt)
	UI.knopf(blatt, "Lookbook", Rect2(x + (hb + 10) * 2.0, y + 174, hb, 60), "hell", 20, lookbook)
	UI.knopf(blatt, "Atelier wechseln", Rect2(x, y + 246, b * 0.56, 60), "hell", 20, ateliers)
	UI.knopf(blatt, "Alle Spiele", Rect2(x + b * 0.56 + 10, y + 246, b * 0.44 - 10, 60), "hell", 20, func():
		if OS.has_feature("web"):
			JavaScriptBridge.eval("location.href = '/'"))
	if Spiel.stand["sterne"].size() > 0:
		Aufstieg.taler(blatt, Rect2(24, 20, 150, 46), Spiel.stand["taler"], UI.PAPIER, 30)
	_ton_knopf(Vector2(g.x - 150, 20))


func _ton_knopf(o: Vector2) -> void:
	var k := UI.knopf(blatt, "", Rect2(o, Vector2(134, 46)), "hell", 17, func():
		var an := not Spiel.toene_an
		Spiel.setze_toene(an)
		Spiel.setze_musik(an))
	var zeig := func(): k.text = "TON AN" if Spiel.toene_an else "TON AUS"
	k.pressed.connect(zeig)
	zeig.call()


static func _verlauf(c: Control, r: Rect2, a: Color, b: Color, quer := false) -> void:
	c.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([a, b, b, a] if quer else [a, a, b, b]))


# Auf der Startseite verwandelt sich ein Kleid ins nächste
func _vorbild() -> void:
	modell.bilder = {}
	modell.zeige(vorbilder[vorbild_nr % vorbilder.size()])
	vorbild_nr += 1


func _vorbilder() -> Array:
	var liste := []
	var st := func(nr: int, farbe: String, muster := "", f2 := "17131a", f3 := "a3121f", gross := 0.45) -> Dictionary:
		var s: Dictionary = Entwurf.neuer_stoff(nr, farbe)
		s.merge({"muster": muster, "farbe2": f2, "farbe3": f3, "gross": gross}, true)
		return s
	for v in [
		[{"ober": "carmen", "aermel": "lang", "unten": "meer", "laenge": 1.0, "schleppe": 0.7, "weite": 0.5, "falten": 0.5}, {"haut": 1, "haar": 15, "haarfarbe": 2, "gesicht": 3, "augen": 0}, {"alle": st.call(1, "10382f")}],
		[{"ober": "herz", "unten": "ball", "laenge": 1.0, "ueber": "wolke", "weite": 0.35, "guertel": "band"}, {"haut": 4, "haar": 13, "haarfarbe": 1, "gesicht": 1, "kopf": 1, "augen": 3, "lippen": "c21a66"}, {"alle": st.call(5, "b9737a"), "unten": st.call(2, "e4bfb4"), "ueber": st.call(4, "f0d4cc"), "guertel": st.call(2, "4d0c1c")}],
		[{"ober": "rund", "aermel": "kurz", "unten": "teller", "laenge": 0.36, "guertel": "band"}, {"haut": 0, "haar": 9, "haarfarbe": 0, "gesicht": 6, "kopf": 2, "augen": 1}, {"alle": st.call(0, "f4efe6", "hahnentritt"), "guertel": st.call(6, "a3121f")}],
		[{"ober": "boot", "aermel": "lang", "unten": "fluss", "laenge": 1.0, "falten": 0.35}, {"haut": 1, "haar": 16, "haarfarbe": 5, "gesicht": 2, "kopf": 5, "augen": 2, "lippen": "b9737a"}, {"alle": st.call(8, "fffaf2"), "ueber": st.call(4, "ffffff")}],
		[{"ober": "neck", "unten": "marlene", "laenge": 1.0, "guertel": "breit"}, {"haut": 5, "haar": 8, "haarfarbe": 0, "gesicht": 7, "kopf": 4, "augen": 3}, {"alle": st.call(2, "f3ebdc"), "guertel": st.call(6, "17131a")}],
		[{"ober": "v", "tief": 0.6, "frei": "links", "aermel": "ballon", "unten": "stufen", "laenge": 0.75, "locker": 0.7}, {"haut": 2, "haar": 12, "haarfarbe": 3, "gesicht": 4, "augen": 4, "lippen": "d98a80"}, {"alle": st.call(2, "f2e6d8", "blumen", "b8324a", "3f6a4a", 0.6)}]]:
		var e: Dictionary = Entwurf.neu()
		e.merge(v[0], true)
		e["model"].merge(v[1], true)
		for t in e["stoffe"]:
			if v[2].has(t):
				e["stoffe"][t] = v[2][t]
			elif t != "ueber" and t != "guertel":
				e["stoffe"][t] = v[2]["alle"].duplicate()
		liste.append(e)
	return liste


# =================================================================
#  EIN BRIEF KOMMT AN
# =================================================================

func zeige_brief(a: Dictionary) -> void:
	offen = a
	brief()


func brief() -> void:
	_hintergrund(ort_bild())
	_seite("brief", Rect2(Vector2.ZERO, Vector2(10, 10)))
	rahmen.visible = false
	UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.03, 0.02, 0.03, 0.72)))
	var b := minf(g.x - 60.0, 620.0)
	var u := Vector2(b, b * 0.62)
	var o := (g - u) / 2.0
	UI.schild(blatt, offen["auftakt"], Rect2(20, o.y - 110, g.x - 40, 60), 38, UI.PAPIER, UI.kursiv)
	var k := Button.new()
	k.flat = true
	k.position = o
	k.size = u
	k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UI.bild(k, Rect2(Vector2.ZERO, u), func(c): Aufstieg.umschlag(c, Rect2(Vector2.ZERO, u), offen))
	k.pressed.connect(_brief_auf.bind(offen["brief"], "Auftrag annehmen", func(): _beginne(offen)))
	blatt.add_child(k)
	UI.schild(blatt, "Antippen, um das Siegel zu brechen", Rect2(20, o.y + u.y + 46, g.x - 40, 40), 26, Color(UI.PAPIER, 0.85))
	UI.knopf(blatt, "Zurück", Rect2(24, 24, 150, 52), "hell", 19, start)
	Spiel.ton("papier")


func _brief_auf(inhalt: String, knopf: String, weiter: Callable, lohn := 0) -> void:
	inhalt = Spiel.eigen(inhalt)
	Spiel.ton("siegel" if lohn == 0 else "papier")
	for k in blatt.get_children():
		k.queue_free()
	UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.03, 0.02, 0.03, 0.72)))
	var h := hoch()
	var b := minf(g.x - 48.0, 620.0)
	var zeilen := inhalt.split("\n")
	var gross := mini(30, int((g.y - (300.0 if h else 170.0)) / zeilen.size() / 1.30))
	gross = UI.passend(UI.kursiv, inhalt, b - 100.0, gross)
	var zh := gross * 1.30
	var hoehe := zeilen.size() * zh + 116.0
	var o := Vector2((g.x - b) / 2.0, maxf((g.y - hoehe - 100.0) / 2.0, 10.0)) if h else Vector2(g.x * 0.40 - b / 2.0, maxf((g.y - hoehe) / 2.0, 10.0))
	UI.bild(blatt, Rect2(o, Vector2(b, hoehe)), func(c):
		c.draw_rect(Rect2(Vector2(10, 14), c.size), Color(0, 0, 0, 0.45))
		_verlauf(c, Rect2(Vector2.ZERO, c.size), Color("fbf6ea"), Color("efe5d0"))
		for i in zeilen.size():
			UI.text(c, Vector2(54, 62 + i * zh), zeilen[i], gross, UI.TINTE, 0.0, UI.kursiv)
		Aufstieg.siegel(c, Vector2(b - 74, hoehe - 66), 42.0, offen))
	var kr := Rect2(g.x / 2.0 - 210, minf(o.y + hoehe + 24, g.y - 84), 420, 72) if h else Rect2(o.x + b + 36, g.y / 2.0 - 36, minf(g.x - o.x - b - 60, 340), 76)
	if lohn > 0:
		Aufstieg.taler(blatt, Rect2(kr.position.x + (60 if not h else 130), o.y - 74 if h and o.y > 80 else kr.position.y - 78, 220, 60), lohn, Color("ffe3a0"), 46)
	UI.knopf(blatt, knopf, kr, "rot", 24, weiter)


# Was gewünscht ist, ob es schon stimmt, und wo man es findet
func wuensche() -> Array:
	return auftrag.get("wuensche", []).map(func(w): return [Auftraege.WUENSCHE[w][0], Auftraege.erfuellt(w, entwurf), Auftraege.WUENSCHE[w][1]])


func _beginne(a: Dictionary) -> void:
	auftrag = a
	genaeht = 0
	titel = {}
	if not a.is_empty() and Spiel.angefangen.has(a["id"]):
		entwurf = Spiel.angefangen[a["id"]].duplicate(true)
	elif a.get("id", "") == "x1":
		entwurf = Entwurf.neu()
		for t in entwurf["stoffe"]:
			entwurf["stoffe"][t] = Entwurf.neuer_stoff(2, Entwurf.RESTE[1]["farbe"])
		entwurf["stoffe"]["ueber"] = Entwurf.neuer_stoff(4, Entwurf.RESTE[3]["farbe"])
	elif a.is_empty() and Spiel.letzter.has("stoffe"):
		entwurf = Spiel.letzter.duplicate(true)
	else:
		entwurf = Entwurf.neu()
		for t in ["ober", "unten", "aermel"]:
			entwurf["stoffe"][t] = Entwurf.neuer_stoff(2, "a3121f" if a.is_empty() else "dcc7a0")
	reiter = "schnitt"
	stoff_teil = "alles"
	rolle_merken.clear()
	_hinweis.call_deferred("Mit dem Finger kannst du sie drehen.")
	dreh_ziel = 0.35
	dreh_tempo = 0.0
	tisch()


# =================================================================
#  DER ENTWURFSTISCH
# =================================================================

const REITER := {"schnitt": "Schnitt", "stoff": "Stoff", "extras": "Extras", "zier": "Verzieren", "model": "Model"}

func tisch() -> void:
	Entwurf.ergaenze(entwurf)
	schuhblick = false
	_hintergrund(ort_bild() + "_tisch")
	var h := hoch()
	var hoehe := clampf(g.y * 0.43, 520.0, 700.0)
	var feld := Rect2(0, g.y - hoehe, g.x, hoehe) if h else Rect2(g.x - 560, 0, 560, g.y)
	_seite("tisch", Rect2(0, 70, g.x, g.y - hoehe - 60) if h else Rect2(0, 0, g.x - 560, g.y))
	dreht_selbst = 0.0
	seitlich = -0.09 if h else 0.0
	zeige()
	_schau_hin()
	# Kopfzeile
	UI.knopf(blatt, "Zurück", Rect2(16, 16, 140, 52), "hell", 18, func():
		_merke()
		start())
	UI.knopf(blatt, "Fertig", Rect2((g.x if h else g.x - 560) - 176, 16, 160, 52), "rot", 21, fertig)
	if not auftrag.is_empty():
		karten.append(UI.bild(blatt, Rect2(20, 84, 300, 150), func(c):
			var w := wuensche()
			c.draw_rect(Rect2(Vector2(-8, -10), Vector2(284, 20 + w.size() * 33.0)), Color(0.05, 0.03, 0.05, 0.62))
			for i in w.size():
				var y := 24.0 + i * 33.0
				c.draw_circle(Vector2(11, y - 8), 10, Color(0, 0, 0, 0.35))
				c.draw_arc(Vector2(11, y - 8), 10, 0, TAU, 20, UI.PAPIER, 1.6, true)
				if w[i][1]:
					c.draw_polyline(PackedVector2Array([Vector2(5, y - 8), Vector2(10, y - 3), Vector2(19, y - 16)]), UI.GOLD, 3.5, true)
				UI.text(c, Vector2(31, y + 1), w[i][0], UI.passend(UI.kursiv, w[i][0], 240.0, 24), Color(0, 0, 0, 0.6), 0.0, UI.kursiv)
				UI.text(c, Vector2(30, y), w[i][0], UI.passend(UI.kursiv, w[i][0], 240.0, 24), UI.PAPIER if not w[i][1] else Color("f0d28a"), 0.0, UI.kursiv)))
	# Das Papier mit den Reitern
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.flach(UI.PAPIER))
	p.position = feld.position
	p.size = feld.size
	blatt.add_child(p)
	var fr := UI.gesperrt(2)
	var breiten := {}
	var summe := 0.0
	for r in REITER:
		breiten[r] = fr.get_string_size(REITER[r].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		summe += breiten[r]
	var luft := (feld.size.x - summe) / REITER.size()
	var x0 := 0.0
	for r in REITER:
		var k := Button.new()
		k.flat = true
		var bt: float = breiten[r] + luft
		k.position = Vector2(x0, 0)
		k.size = Vector2(bt, 64)
		k.text = REITER[r].to_upper()
		k.add_theme_font_override("font", UI.gesperrt(2))
		k.add_theme_font_size_override("font_size", 19)
		var an: bool = r == reiter
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			k.add_theme_color_override(n, UI.ROT if an else UI.TINTE)   # nie grau: Das sähe gesperrt aus
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		k.pressed.connect(func():
			Spiel.ton("klick")
			reiter = r
			_merke()
			if r == "model":
				dreh_ziel = 0.3
			tisch())
		p.add_child(k)
		if an:
			UI.bild(p, Rect2(x0, 58, bt, 4), func(c): c.draw_rect(Rect2(luft / 2.0 - 4.0, -1, bt - luft + 8.0, 5), UI.ROT))
		x0 += bt
	UI.bild(p, Rect2(0, 63, feld.size.x, 2), func(c): c.draw_rect(Rect2(0, 0, c.size.x, 1.5), UI.LINIE))
	var rolle := ScrollContainer.new()
	rolle.position = Vector2(0, 66)
	rolle.size = feld.size - Vector2(0, 66)
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(rolle)
	var inhalt := Control.new()
	inhalt.mouse_filter = Control.MOUSE_FILTER_PASS
	rolle.add_child(inhalt)
	var y: float = call("_reiter_" + reiter, inhalt, feld.size.x)
	inhalt.custom_minimum_size = Vector2(feld.size.x - 2, y + 24)
	var name := reiter
	rolle.set_deferred("scroll_vertical", rolle_merken.get(name, 0))
	var leiste := rolle.get_v_scroll_bar()
	leiste.value_changed.connect(func(w):
		rolle_merken[name] = int(w)
		if name == "model":   # ganz unten sind die Schuhe
			var rest: float = leiste.max_value - leiste.page - w
			if rest < 20.0:
				_schau_schuhe(true)
			elif rest > 140.0:
				_schau_schuhe(false))


func _schau_hin() -> void:
	match reiter:
		"model":
			blick_soll = {"y": 1.655, "hoch": 0.62} if not schuhblick else {"y": 0.17, "hoch": 0.62}
		"zier":
			blick_soll = {"y": 1.02, "hoch": 1.86}
		_:
			blick_soll = {"y": 0.94, "hoch": 2.12}


func _merke() -> void:
	if not auftrag.is_empty():
		Spiel.setze_angefangen(auftrag["id"], entwurf)
	else:
		Spiel.setze_letzten(entwurf)
	Spiel.speichere()


func geaendert() -> void:
	zeige()
	_probe_neu()
	_koepfe_neu()
	for k in karten:
		if is_instance_valid(k):
			k.queue_redraw()


func _ueberschrift(p: Control, y: float, text: String) -> float:
	UI.schild(p, text, Rect2(26, y + 12, p.size.x if p.size.x > 100 else 500, 38), 27, UI.TINTE, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
	return y + 54.0


# Eine Reihe Karten zum seitlich Wischen. eintraege: [[Name, Beschriftung]], malen(c, name, groesse), an(name) -> bool
func _reihe(p: Control, y: float, breit: float, karte: Vector2, eintraege: Array, malen: Callable, an: Callable, waehle: Callable) -> float:
	var s := ScrollContainer.new()
	s.position = Vector2(0, y)
	s.size = Vector2(breit, karte.y + 12)
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(s)
	var z := HBoxContainer.new()
	z.add_theme_constant_override("separation", 10)
	z.mouse_filter = Control.MOUSE_FILTER_PASS
	s.add_child(z)
	var luft := Control.new()
	luft.custom_minimum_size = Vector2(14, 1)
	z.add_child(luft)
	for e in eintraege:
		var k := Button.new()
		k.custom_minimum_size = karte
		k.flat = true
		k.mouse_filter = Control.MOUSE_FILTER_PASS
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var nr := eintraege.find(e)
		var name = e[0]
		var text: String = e[1]
		var c := UI.bild(k, Rect2(Vector2.ZERO, karte), func(c):
			var aktiv: bool = an.call(name)
			c.draw_rect(Rect2(Vector2.ZERO, karte), Color("fffdf8") if aktiv else Color(1, 1, 1, 0.35))
			c.draw_rect(Rect2(Vector2.ZERO, karte).grow(-1), UI.TINTE if aktiv else UI.LINIE, false, 3.0 if aktiv else 1.5)
			malen.call(c, name, karte)
			if not text.is_empty():
				UI.text(c, Vector2(karte.x / 2.0, karte.y - 11), text, 19, UI.TINTE if aktiv else Color("4d443c"), karte.x - 8))
		karten.append(c)
		k.pressed.connect(func():
			Spiel.harfe(nr)
			waehle.call(name)
			_schau_schuhe(false)
			geaendert())
		z.add_child(k)
	if 14.0 + eintraege.size() * (karte.x + 10.0) > breit:   # Platz am Ende, damit der Pfeil nie auf der letzten Karte liegt
		var rand := Control.new()
		rand.custom_minimum_size = Vector2(50, 1)
		z.add_child(rand)
	var merk := "%s%d" % [reiter, int(y)]
	var wohin := 0
	for i in eintraege.size():   # beim ersten Mal so weit blättern, dass man das Ausgesuchte sieht
		if an.call(eintraege[i][0]):
			wohin = maxi(int(24.0 + (i + 1) * (karte.x + 10.0) - breit + karte.x * 0.6), 0)
	s.set_deferred("scroll_horizontal", rolle_merken.get(merk, wohin))
	s.get_h_scroll_bar().value_changed.connect(func(w): rolle_merken[merk] = int(w))
	_blaetterpfeile(p, s, karte)
	s.gui_input.connect(func(ev: InputEvent):   # Mausrad über den Karten: die ganze Seite rollt, mit Umschalttaste die Reihe
		if ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not ev.shift_pressed:
			var aussen := p.get_parent() as ScrollContainer
			if aussen != null:
				if ev.pressed:
					aussen.scroll_vertical += int((70.0 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -70.0) * (ev.factor if ev.factor > 0.0 else 1.0))
				s.accept_event())
	return y + karte.y + 16.0


# Links und rechts eine Fläche zum Weiterblättern, nur wenn dort noch Karten sind. Wischen geht weiterhin
func _blaetterpfeile(p: Control, s: ScrollContainer, karte: Vector2) -> void:
	var leiste := s.get_h_scroll_bar()
	var pfeile := []
	for d: float in [-1.0, 1.0]:
		var k := Button.new()
		k.flat = true
		k.mouse_filter = Control.MOUSE_FILTER_PASS
		k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		k.size = Vector2(58, karte.y)
		k.position = s.position + Vector2(0.0 if d < 0.0 else s.size.x - 58.0, 0)
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		k.visible = false
		var bild := UI.bild(k, Rect2(Vector2.ZERO, k.size), func(c):
			for i in 14:   # das Papier wird zum Rand hin dichter
				var x := i * 58.0 / 14.0
				c.draw_rect(Rect2(x if d > 0.0 else 58.0 - x - 58.0 / 14.0, -2, 58.0 / 14.0 + 0.5, karte.y + 4), Color(UI.PAPIER, minf((i + 1) / 8.0, 1.0)))
			var m := Vector2(29.0 + d * 5.0, karte.y / 2.0)
			c.draw_circle(m, 21.0, UI.ROT if k.is_hovered() else UI.TINTE)
			c.draw_polyline(PackedVector2Array([m + Vector2(-d * 4.0, -9), m + Vector2(d * 5.0, 0), m + Vector2(-d * 4.0, 9)]), UI.PAPIER, 3.4, true))
		k.mouse_entered.connect(bild.queue_redraw)
		k.mouse_exited.connect(bild.queue_redraw)
		k.pressed.connect(func():
			k.set_meta("getippt", Time.get_ticks_msec())
			if k.modulate.a < 0.5:
				return
			Spiel.ton("klick")
			var schritt := maxf(floorf((s.size.x - 90.0) / (karte.x + 10.0)), 1.0) * (karte.x + 10.0)
			var t := s.create_tween()
			t.tween_property(s, "scroll_horizontal", int(clampf(leiste.value + d * schritt, 0.0, leiste.max_value - leiste.page)), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
		p.add_child(k)
		pfeile.append(k)
	var pruefe := func():
		for i in 2:
			var k: Button = pfeile[i]
			var noch: bool = leiste.value > 6.0 if i == 0 else leiste.value < leiste.max_value - leiste.page - 6.0
			var eben: bool = Time.get_ticks_msec() - int(k.get_meta("getippt", -9999)) < 1000
			k.modulate.a = 1.0 if noch else 0.0
			k.visible = noch or eben   # am Ende noch kurz unsichtbar da: Wer schnell weiterklickt, soll nicht die letzte Karte erwischen
	leiste.value_changed.connect(func(_w): pruefe.call())
	leiste.changed.connect(pruefe)
	pruefe.call()
	for k in pfeile:
		k.pressed.connect(func():
			var t: Tween = k.create_tween()
			t.tween_interval(1.05)
			t.tween_callback(pruefe))


func _schieber(p: Control, y: float, breit: float, text: String, was: String, links := "", rechts := "") -> float:
	UI.schild(p, text, Rect2(26, y, 170, 50), 24, UI.TINTE, null, HORIZONTAL_ALIGNMENT_LEFT)
	UI.regler(p, Rect2(200, y + 3, breit - 250, 44), entwurf[was], func(w):
		entwurf[was] = w
		geaendert())
	if not links.is_empty():
		UI.schild(p, links, Rect2(200, y + 43, 120, 22), 18, UI.GRAU, null, HORIZONTAL_ALIGNMENT_LEFT)
		UI.schild(p, rechts, Rect2(breit - 170, y + 43, 120, 22), 18, UI.GRAU, null, HORIZONTAL_ALIGNMENT_RIGHT)
	return y + 72.0


func _namen(katalog: Dictionary) -> Array:
	return katalog.keys().map(func(k): return [k, katalog[k]["name"]])


func _tuch(teil: String) -> Color:   # helle Fassung der Stofffarbe für die Zeichnungen
	return Color(entwurf["stoffe"][teil]["farbe"]).lerp(Color("fffdf8"), 0.35)


func _reiter_schnitt(p: Control, b: float) -> float:
	var y := _ueberschrift(p, 0, "Oberteil")
	y = _reihe(p, y, b, Vector2(124, 142), _namen(Entwurf.OBER), func(c, n, k): Skizze.ober(c, Vector2(k.x / 2.0, 104), 1.2, n, UI.TINTE, _tuch("ober")),
		func(n): return entwurf["ober"] == n, func(n): entwurf["ober"] = n)
	y = _ueberschrift(p, y, "Schultern")
	y = _reihe(p, y, b, Vector2(140, 142), _namen(Entwurf.SCHULTERN), func(c, n, k): Skizze.schultern(c, Vector2(k.x / 2.0, 112), 1.15, n, UI.TINTE, _tuch("ober")),
		func(n): return entwurf["frei"] == n, func(n): entwurf["frei"] = n)
	y = _schieber(p, y, b, "Ausschnitt", "tief", "hoch", "tief")
	y = _schieber(p, y, b, "Rücken", "ruecken", "zu", "frei")
	y = _schieber(p, y, b, "Passform", "locker", "eng", "locker")
	y = _ueberschrift(p, y, "Ärmel")
	y = _reihe(p, y, b, Vector2(104, 142), _namen(Entwurf.AERMEL), func(c, n, k): Skizze.aermel(c, Vector2(k.x / 2.0 - 6, 22), 1.35, n, UI.TINTE, _tuch("aermel")),
		func(n): return entwurf["aermel"] == n, func(n): entwurf["aermel"] = n)
	y = _ueberschrift(p, y, "Rock oder Hose")
	y = _reihe(p, y, b, Vector2(136, 186), _namen(Entwurf.UNTEN), func(c, n, k): Skizze.unten(c, Vector2(k.x / 2.0, 18), minf(1.12, 56.0 / (16.0 + float(Entwurf.UNTEN[n].get("weite", 0.12)) * 100.0)), n, UI.TINTE, _tuch("unten")),
		func(n): return entwurf["unten"] == n, func(n):
			entwurf["unten"] = n
			entwurf["laenge"] = Entwurf.UNTEN[n]["lang"]
			tisch.call_deferred())
	y = _schieber(p, y, b, "Länge", "laenge", "mini", "bodenlang")
	y = _schieber(p, y, b, "Weite", "weite", "schmal", "üppig")
	if not Entwurf.ist_hose(entwurf):
		y = _schieber(p, y, b, "Falten", "falten", "glatt", "viele")
		y = _schieber(p, y, b, "Schlitz", "schlitz", "ohne", "hoch")
		y = _schieber(p, y, b, "Schleppe", "schleppe", "ohne", "lang")
	return y


# ---------- Stoff ----------

const TEILE := {"alles": "Alles", "ober": "Oberteil", "unten": "Rock", "aermel": "Ärmel", "ueber": "Überwurf", "guertel": "Gürtel"}

func _gemeint() -> Array:   # welche Teile bekommen den Stoff?
	return ["ober", "unten", "aermel"] if stoff_teil == "alles" else [stoff_teil]


func _stoff() -> Dictionary:
	return entwurf["stoffe"][_gemeint()[0]]


func _setze_stoff(werte: Dictionary) -> void:
	for t in _gemeint():
		entwurf["stoffe"][t].merge(werte, true)


func _reiter_stoff(p: Control, b: float) -> float:
	var da := ["alles", "ober", "unten"]
	if entwurf["aermel"] != "ohne":
		da.append("aermel")
	if entwurf["ueber"] != "ohne":
		da.append("ueber")
	if entwurf["guertel"] != "ohne":
		da.append("guertel")
	if not stoff_teil in da:
		stoff_teil = "alles"
	var y := 14.0
	y = _reihe(p, y, b, Vector2(112, 46), da.map(func(t): return [t, ""]), func(c, n, k):
			var t: String = TEILE[n] if n != "unten" or not Entwurf.ist_hose(entwurf) else "Hose"
			UI.text(c, Vector2(k.x / 2.0, 31), t, 22, UI.TINTE, k.x - 8),
		func(n): return stoff_teil == n, func(n):
			stoff_teil = n
			tisch.call_deferred())
	_baue_proben()
	var tex := proben.get_texture()
	if auftrag.get("ort", 1) == 0:
		y = _ueberschrift(p, y, "Schätze aus der Dachkammer")
		y = _reihe(p, y, b, Vector2(168, 190), range(5).map(func(i): return [i, Entwurf.RESTE[i]["name"]]), func(c, n, k): c.draw_texture_rect_region(tex, Rect2(7, 7, k.x - 14, 146), Rect2(((n + 9) % 3) * 240 + 46, int((n + 9) / 3.0) * 240 + 46, 156, 148)),
			func(n): return _stoff()["stoff"] == Entwurf.RESTE[n]["stoff"] and _stoff()["farbe"] == Entwurf.RESTE[n]["farbe"], func(n): _setze_stoff({"stoff": Entwurf.RESTE[n]["stoff"], "farbe": Entwurf.RESTE[n]["farbe"], "muster": ""}))
	y = _ueberschrift(p, y, "Alle Stoffe" if auftrag.get("ort", 1) == 0 else "Stoff")
	y = _reihe(p, y, b, Vector2(140, 164), range(9).map(func(i): return [i, Entwurf.STOFFE[i]["name"]]), func(c, n, k): c.draw_texture_rect_region(tex, Rect2(6, 6, k.x - 12, 128), Rect2((n % 3) * 240 + 46, int(n / 3.0) * 240 + 46, 150, 150)),
		func(n): return _stoff()["stoff"] == n, func(n): _setze_stoff({"stoff": n}))
	y = _farbwahl(p, y, b, "Farbe", func(): return _stoff()["farbe"], func(f): _setze_stoff({"farbe": f}))
	y = _ueberschrift(p, y, "Muster")
	var namen := [["", "Uni"]]
	for m in Muster.NAMEN:
		if m != "spitze":
			namen.append([m, Muster.NAMEN[m]])
	y = _reihe(p, y, b, Vector2(116, 134), namen, func(c, n, k):
			if n == "":
				c.draw_rect(Rect2(7, 7, k.x - 14, 96), Color(_stoff()["farbe"])),
		func(n): return _stoff()["muster"] == n, func(n):
			_setze_stoff({"muster": n})
			tisch.call_deferred())
	_musterproben(p)
	if not _stoff()["muster"].is_empty() or _stoff()["stoff"] in [7, 8]:
		UI.schild(p, "Größe", Rect2(26, y, 170, 50), 24, UI.TINTE, null, HORIZONTAL_ALIGNMENT_LEFT)
		UI.regler(p, Rect2(200, y + 3, b - 250, 44), _stoff()["gross"], func(w):
			_setze_stoff({"gross": w})
			geaendert())
		y += 60.0
		y = _farbwahl(p, y, b, "Zweite Farbe", func(): return _stoff()["farbe2"], func(f): _setze_stoff({"farbe2": f}))
		y = _farbwahl(p, y, b, "Dritte Farbe", func(): return _stoff()["farbe3"], func(f): _setze_stoff({"farbe3": f}))
	return y


# Die Muster-Karten bekommen ein kleines Bild, das die gewählten Farben zeigt
func _musterproben(p: Control) -> void:
	for k in p.find_children("*", "HBoxContainer", true, false):
		if k.get_child_count() > 10 and k.get_child(1).custom_minimum_size == Vector2(116, 134):
			var i := 0
			for m in Muster.NAMEN:
				if m == "spitze":
					continue
				i += 1
				var t := TextureRect.new()
				t.texture = Muster.bild(m)
				t.position = Vector2(7, 7)
				t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				t.size = Vector2(102, 96)
				t.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var mat := ShaderMaterial.new()
				mat.shader = preload("res://stoffe/musterprobe.gdshader")
				t.material = mat
				var farben := func():
					for f in [["f1", "farbe"], ["f2", "farbe2"], ["f3", "farbe3"]]:
						mat.set_shader_parameter(f[0], Color(_stoff()[f[1]]))
				farben.call()
				t.draw.connect(farben)
				karten.append(t)
				k.get_child(1 + i).add_child(t)
				t.set_deferred("size", Vector2(102, 96))


func _farbwahl(p: Control, y: float, b: float, titel: String, jetzt: Callable, setze: Callable) -> float:
	y = _ueberschrift(p, y, titel)
	var pro := 12 if b > 640 else 8
	var gr := (b - 52.0) / pro
	for i in Entwurf.FARBEN.size():
		var f: Array = Entwurf.FARBEN[i]
		var k := Button.new()
		k.flat = true
		k.mouse_filter = Control.MOUSE_FILTER_PASS
		k.position = Vector2(26 + (i % pro) * gr, y + int(i / float(pro)) * (gr + 2))
		k.size = Vector2(gr, gr)
		k.tooltip_text = f[0]
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		karten.append(UI.bild(k, Rect2(0, 0, gr, gr), func(c):
			var an: bool = jetzt.call() == f[1]
			var m := Vector2(gr, gr) / 2.0
			c.draw_circle(m, gr * 0.41, Color(f[1]))
			c.draw_arc(m, gr * 0.41, 0, TAU, 40, Color(0, 0, 0, 0.18), 1.2, true)
			if an:
				c.draw_arc(m, gr * 0.48, 0, TAU, 40, UI.TINTE, 2.6, true)))
		k.pressed.connect(func():
			Spiel.harfe(i)
			setze.call(f[1])
			geaendert())
		p.add_child(k)
	return y + ceilf(Entwurf.FARBEN.size() / float(pro)) * (gr + 2) + 4.0


# Echte, in Falten gelegte Stoffstücke für die Karten
func _baue_proben() -> void:
	if proben == null:
		proben = SubViewport.new()
		proben.size = Vector2i(720, 1200)   # neun Stoffe, darunter die fünf Reste
		proben.own_world_3d = true
		proben.msaa_3d = Viewport.MSAA_4X
		add_child(proben)
		var u := Environment.new()
		u.background_mode = Environment.BG_COLOR
		u.background_color = Color("d8cebe")
		var we := WorldEnvironment.new()
		we.environment = u
		proben.add_child(we)
		var k := Camera3D.new()
		k.projection = Camera3D.PROJECTION_ORTHOGONAL
		k.size = 2.5
		k.position = Vector3(0, 0, 3)
		proben.add_child(k)
		for i in 9 + Entwurf.RESTE.size():
			var m = Modell.new()
			m.position = Vector3((i % 3 - 1) * 0.5, (2 - int(i / 3.0)) * 0.5 - 0.27, 0)
			proben.add_child(m)
			proben_gitter.append(m)
			m.licht({"licht_stark": 1.9, "kante_stark": 1.5})
	_probe_neu()


func _probe_neu() -> void:
	if proben == null or reiter != "stoff":
		return
	for i in proben_gitter.size():
		var s: Dictionary
		if i > 8:
			s = Entwurf.neuer_stoff(Entwurf.RESTE[i - 9]["stoff"], Entwurf.RESTE[i - 9]["farbe"])
		else:
			s = _stoff().duplicate()
			s["stoff"] = i
		var w: Dictionary = Entwurf._stoff_werte(s)
		w.merge({"teil": 16, "abstand": 0.0})
		proben_gitter[i]._teil("probe", Modell.HAUCH if s["stoff"] in [4, 8] else Modell.STOFF, 120, 60, w)
	proben.render_target_update_mode = SubViewport.UPDATE_ALWAYS   # die Farben gleiten, darum kurz weitermalen
	var t := uhr
	set_meta("probe_bis", t + 1.2)


# ---------- Extras und Model ----------

func _reiter_extras(p: Control, b: float) -> float:
	var y := _ueberschrift(p, 0, "Überwurf aus Tüll oder Spitze")
	y = _reihe(p, y, b, Vector2(150, 176), _namen(Entwurf.UEBER), func(c, n, k):
			var m := Vector2(k.x / 2.0, 22)
			Skizze.unten(c, m, 0.98, "a", Color(UI.TINTE, 0.55), _tuch("unten"), 0.8)
			var o: Dictionary = Entwurf.UEBER[n]
			for i in o.get("lagen", 0):
				var w: float = (0.20 + float(o["weite"]) * 1.3 + i * 0.035) * 100.0
				var q := PackedVector2Array([m + Vector2(-10, 0), m + Vector2(-16, 18), m + Vector2(-16 - w * 0.95, 116 - i * 8), m + Vector2(16 + w * 0.95 + (26 if n == "schleppe" else 0), 116 - i * 8), m + Vector2(16, 18), m + Vector2(10, 0)])
				c.draw_colored_polygon(q, Color(_tuch("ueber"), 0.40))
				q.append(q[0])
				c.draw_polyline(q, UI.TINTE, 1.8, true),
		func(n): return entwurf["ueber"] == n, func(n): entwurf["ueber"] = n)
	y = _ueberschrift(p, y, "Gürtel")
	y = _reihe(p, y, b, Vector2(150, 120), _namen(Entwurf.GUERTEL), func(c, n, k):
			var m := Vector2(k.x / 2.0, 78)
			Skizze.ober(c, m, 0.85, "rund", Color(UI.TINTE, 0.5), _tuch("ober"))
			if n != "ohne":
				var d := 7.0 if n == "band" else 20.0
				c.draw_rect(Rect2(m + Vector2(-19, -d + 2), Vector2(38, d)), _tuch("guertel"))
				c.draw_rect(Rect2(m + Vector2(-19, -d + 2), Vector2(38, d)), UI.TINTE, false, 2.0),
		func(n): return entwurf["guertel"] == n, func(n): entwurf["guertel"] = n)
	UI.schild(p, "Den Stoff dafür suchst du unter „Stoff“ aus.", Rect2(26, y + 4, b - 52, 36), 21, UI.GRAU, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
	return y + 46.0


func _kreise(p: Control, y: float, b: float, titel: String, farben: Array, was: String, als_nummer: bool) -> float:
	y = _ueberschrift(p, y, titel)
	var gr := minf((b - 52.0) / farben.size(), 74.0)
	for i in farben.size():
		var k := Button.new()
		k.flat = true
		k.position = Vector2(26 + i * gr, y)
		k.size = Vector2(gr, gr)
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var wert = i if als_nummer else farben[i]
		karten.append(UI.bild(k, Rect2(0, 0, gr, gr), func(c):
			if str(farben[i]).is_empty():   # keine
				c.draw_arc(Vector2(gr, gr) / 2.0, gr * 0.36, 0, TAU, 40, UI.TINTE, 1.8, true)
				c.draw_line(Vector2(gr, gr) * 0.27, Vector2(gr, gr) * 0.73, UI.TINTE, 1.8, true)
			else:
				c.draw_circle(Vector2(gr, gr) / 2.0, gr * 0.38, Color(farben[i]))
			if str(entwurf["model"][was]) == str(wert):
				c.draw_arc(Vector2(gr, gr) / 2.0, gr * 0.46, 0, TAU, 40, UI.TINTE, 2.6, true)))
		k.pressed.connect(func():
			Spiel.harfe(i)
			entwurf["model"][was] = wert
			_schau_schuhe(was == "schuhe")
			geaendert())
		p.add_child(k)
	return y + gr + 4.0


func _reiter_model(p: Control, b: float) -> float:
	_baue_koepfe()
	var tex := koepfe.get_texture()
	var bild := func(c, nr, k): c.draw_texture_rect_region(tex, Rect2(6, 6, k.x - 12, k.y - 38), Rect2((nr % KOPF_SPALTEN) * KOPF.x, int(nr / float(KOPF_SPALTEN)) * KOPF.y, KOPF.x, KOPF.y))
	var y := _ueberschrift(p, 0, "Gesicht")
	y = _reihe(p, y, b, Vector2(140, 170), range(Entwurf.GESICHTER.size()).map(func(i): return [i, Entwurf.GESICHTER[i]["name"]]), func(c, n, k): bild.call(c, n, k),
		func(n): return entwurf["model"]["gesicht"] == n, func(n): entwurf["model"]["gesicht"] = n)
	y = _ueberschrift(p, y, "Kopfform")
	y = _reihe(p, y, b, Vector2(140, 170), range(Entwurf.KOPFFORMEN.size()).map(func(i): return [i, Entwurf.KOPFFORMEN[i]["name"]]), func(c, n, k): bild.call(c, n + Entwurf.GESICHTER.size() + Entwurf.HAARE.size(), k),
		func(n): return entwurf["model"]["kopf"] == n, func(n): entwurf["model"]["kopf"] = n)
	y = _ueberschrift(p, y, "Frisur")
	y = _reihe(p, y, b, Vector2(140, 170), FRISUR_REIHE.map(func(i): return [i, Entwurf.HAARE[i]["name"]]), func(c, n, k): bild.call(c, n + Entwurf.GESICHTER.size(), k),
		func(n): return entwurf["model"]["haar"] == n, func(n): entwurf["model"]["haar"] = n)
	y = _kreise(p, y, b, "Haarfarbe", Entwurf.HAARFARBEN, "haarfarbe", true)
	y = _kreise(p, y, b, "Strähnen und Spitzen", Entwurf.SPITZEN, "spitzen", false)
	y = _kreise(p, y, b, "Haut", Entwurf.HAUT, "haut", true)
	y = _kreise(p, y, b, "Augen", Entwurf.AUGEN, "augen", true)
	y = _kreise(p, y, b, "Lidschatten", Entwurf.LIDER, "lider", false)
	y = _kreise(p, y, b, "Lippen", ["a3121f", "4d0c1c", "c21a66", "b9737a", "d98a80", "b06a3c", "3a1436"], "lippen", false)
	y = _kreise(p, y, b, "Schuhe", ["0e0c10", "a3121f", "f3ebdc", "bd9238", "101a3c", "0f5a41", "e4bfb4"], "schuhe", false)
	return y


# Kleine Porträts für die Karten: erst alle Gesichter, dann alle Frisuren und Kopfformen, in einem großen Bild
const KOPF := Vector2(192, 198)
const KOPF_SPALTEN := 7
const FRISUR_REIHE := [5, 9, 7, 6, 12, 3, 16, 10, 13, 8, 11, 17, 15, 14, 1, 2, 0, 4]   # die Neuen und Beliebten zuerst

func _baue_koepfe() -> void:
	if koepfe == null:
		var zahl := Entwurf.GESICHTER.size() + Entwurf.HAARE.size() + Entwurf.KOPFFORMEN.size()
		var zeilen := ceili(zahl / float(KOPF_SPALTEN))
		koepfe = SubViewport.new()
		koepfe.size = Vector2i(int(KOPF.x) * KOPF_SPALTEN, int(KOPF.y) * zeilen)
		koepfe.own_world_3d = true
		koepfe.msaa_3d = Viewport.MSAA_4X
		add_child(koepfe)
		var u := Environment.new()
		u.background_mode = Environment.BG_COLOR
		u.background_color = Color("d8cebe")
		var we := WorldEnvironment.new()
		we.environment = u
		koepfe.add_child(we)
		var k := Camera3D.new()
		k.projection = Camera3D.PROJECTION_ORTHOGONAL
		k.size = 0.5 * zeilen
		k.position = Vector3(0, 0, 3)
		koepfe.add_child(k)
		for i in zahl:
			var m = Modell.new()
			koepfe.add_child(m)
			koepfe_modelle.append(m)
			var gesicht: bool = i < Entwurf.GESICHTER.size() or i >= Entwurf.GESICHTER.size() + Entwurf.HAARE.size()   # von vorne und groß
			var s := 1.9 if gesicht else 1.0
			m.scale = Vector3.ONE * s
			var platz := Vector2((i % KOPF_SPALTEN - (KOPF_SPALTEN - 1) / 2.0) * 0.5 * KOPF.x / KOPF.y, ((zeilen - 1) / 2.0 - int(i / float(KOPF_SPALTEN))) * 0.5)
			m.position = Vector3(platz.x, platz.y - (1.745 if gesicht else 1.700) * s, 0)
			m.rotation.y = (0.12 if i < Entwurf.GESICHTER.size() else 0.0) if gesicht else 0.5
			m.licht({"licht_stark": 1.15, "kante_stark": 1.1})
	_koepfe_neu()


func _koepfe_neu() -> void:
	if koepfe == null or reiter != "model":
		return
	var jetzt: Dictionary = entwurf["model"]
	if jetzt == koepfe_zeigen:
		return
	koepfe_zeigen = jetzt.duplicate()
	var g := Entwurf.GESICHTER.size()
	for i in koepfe_modelle.size():
		var mo := jetzt.duplicate()
		if i >= g + Entwurf.HAARE.size():
			mo["kopf"] = i - g - Entwurf.HAARE.size()
			mo["haar"] = 0
			koepfe_modelle[i].nur_kopf(mo, 1.745 - 0.25 / 1.9 + 0.036)
		elif i < g:
			mo["gesicht"] = i
			mo["haar"] = 0   # streng zurück, damit man das Gesicht gut sieht
			koepfe_modelle[i].nur_kopf(mo, 1.745 - 0.25 / 1.9 + 0.036)
		else:
			mo["haar"] = i - g
			koepfe_modelle[i].nur_kopf(mo, 1.700 - 0.25 + 0.036)
	koepfe.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---------- Verzieren ----------

func _reiter_zier(p: Control, b: float) -> float:
	UI.schild(p, "Such dir etwas aus und tippe oder male damit auf das Kleid.", Rect2(26, 10, b - 52, 36), 23, UI.GRAU, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
	var y := 54.0
	y = _reihe(p, y, b, Vector2(112, 124), Verzierung.ARTEN.keys().map(func(a): return [a, Verzierung.ARTEN[a]]), func(c, n, k):
			var m := Vector2(k.x / 2.0, 50)
			var f := Color(garn)
			c.draw_rect(Rect2(6, 6, k.x - 12, k.y - 40), Color("5d5560") if f.get_luminance() > 0.55 else Color(0, 0, 0, 0.03))
			if n in ["stich", "borte", "perle"]:
				var alt := Vector2.ZERO
				for i in 15:
					var q := m + Vector2(-38 + i * 5.4, sin(i * 0.62) * 15.0)
					match n:
						"perle":
							Verzierung.kugel(c, q, 4.4, f)
						"stich":
							c.draw_line(q + Vector2(-2, -6), q + Vector2(2, 6), f.lightened(0.15 * (i % 2)), 4.0, true)
						"borte":
							c.draw_arc(q + Vector2(0, 4), 5.2, 0, PI, 10, f, 2.0, true)
							if i > 0:
								c.draw_line(alt, q, f, 5.0, true)
					alt = q
			else:
				var s: float = {"knopf": 1900.0, "strass": 2200.0, "bluete": 1150.0, "schleife": 720.0, "tasche": 680.0, "stern": 1500.0, "herz": 1500.0, "falter": 1150.0}[n]
				c.draw_set_transform(m, 0.0, Vector2(s, s))
				Verzierung.stueck(c, n, 1.0, f)
				c.draw_set_transform(Vector2.ZERO),
		func(n): return werkzeug == n, func(n): werkzeug = n)
	UI.schild(p, "Größe", Rect2(26, y, 120, 50), 24, UI.TINTE, null, HORIZONTAL_ALIGNMENT_LEFT)
	UI.regler(p, Rect2(150, y + 3, b - 200, 44), stich_gross, func(w): stich_gross = w)
	y += 54.0
	UI.schild(p, "Drehen", Rect2(26, y, 120, 50), 24, UI.TINTE, null, HORIZONTAL_ALIGNMENT_LEFT)
	UI.regler(p, Rect2(150, y + 3, b - 200, 44), stich_dreh / TAU + 0.5, func(w): stich_dreh = (w - 0.5) * TAU)
	y += 58.0
	var bk := (b - 72.0) / 3.0
	var sp := UI.knopf(p, "", Rect2(26, y, bk, 54), "linie", 17, func(): spiegeln = not spiegeln)
	var zeig := func(): sp.text = "SPIEGELN: " + ("AN" if spiegeln else "AUS")
	sp.pressed.connect(zeig)
	zeig.call()
	UI.knopf(p, "Rückgängig", Rect2(36 + bk, y, bk, 54), "linie", 17, func():
		if not entwurf["details"].is_empty():
			var weg: Dictionary = entwurf["details"].pop_back()
			if weg.get("paar", false) and not entwurf["details"].is_empty():
				entwurf["details"].pop_back()
			geaendert())
	UI.knopf(p, "Alles ab", Rect2(46 + bk * 2.0, y, bk, 54), "linie", 17, func():
		entwurf["details"].clear()
		geaendert())
	y += 60.0
	return _farbwahl(p, y, b, "Garn und Farbe", func(): return garn, func(f): garn = f)


# =================================================================
#  MIT DEM FINGER AM MODEL
# =================================================================

func _am_model(e: InputEvent) -> void:
	if seite == "tisch" and reiter == "zier" and _zieht(e):
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		greift = e.pressed
	elif e is InputEventMouseMotion and greift:
		dreh += e.relative.x * rahmen.scale.x * 0.011
		dreh_tempo = lerpf(dreh_tempo, e.relative.x * rahmen.scale.x * 0.011 / maxf(get_process_delta_time(), 0.004), 0.4)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
		blick_soll["hoch"] = maxf(blick_soll["hoch"] * 0.92, 0.5)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		blick_soll["hoch"] = minf(blick_soll["hoch"] * 1.08, 2.4)


# Verzieren. Gibt false zurück, wenn der Finger neben dem Kleid liegt (dann dreht sich das Model)
func _zieht(e: InputEvent) -> bool:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_malt = true
			_wartet = [e.position]
			wahlbild = null
			dreh_tempo = 0.0
			_lies_wahl()
		else:
			_malt = false
			if wahlbild != null:
				_stich_fertig()
		return true
	if e is InputEventMouseMotion and _malt:
		if greift:   # hat neben das Kleid gegriffen
			return false
		_wartet.append(e.position)
		if wahlbild != null:
			_verarbeite()
		return true
	return e is InputEventMouseMotion and not greift


# Die unsichtbare Zwillingsfigur malen und auslesen, welche Stoffstelle unter welchem Bildpunkt liegt
func _lies_wahl() -> void:
	var v := SubViewport.new()
	v.size = Vector2i((rahmen.size * 0.5).ceil())
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var u := Environment.new()
	u.background_mode = Environment.BG_COLOR
	u.background_color = Color.BLACK
	var we := WorldEnvironment.new()
	we.environment = u
	v.add_child(we)
	var k := Camera3D.new()
	k.fov = kamera.fov
	k.near = kamera.near
	v.add_child(k)
	v.add_child(modell.zwilling())
	add_child(v)
	k.global_transform = kamera.global_transform
	k.h_offset = kamera.h_offset
	for i in 2:
		await RenderingServer.frame_post_draw
	wahlbild = v.get_texture().get_image()
	v.queue_free()
	_verarbeite()
	if not _malt:
		_stich_fertig()


# [Teil, u, v] an dieser Stelle, oder leer
func _stelle(p: Vector2) -> Array:
	var q := Vector2i(p * 0.5)
	if wahlbild == null or q.x < 0 or q.y < 0 or q.x >= wahlbild.get_width() or q.y >= wahlbild.get_height():
		return []
	var f := wahlbild.get_pixelv(q)
	var r := int(f.r * 255.0 / 4.0)
	var gr := int(f.g * 255.0 / 4.0)
	var bl := int(f.b * 255.0 / 4.0)
	var nr := bl % 4
	if nr == 0:
		return []
	var u := r * 4 + int(gr / 16.0)
	var v := (gr % 16) * 16 + int(bl / 4.0)
	return [["", "ober", "unten", "aermel"][nr], (u + 0.5) / 256.0, (v + 0.5) / 256.0]


func _verarbeite() -> void:
	for p in _wartet:
		var s := _stelle(p)
		if verzierung.laufend.is_empty():
			if s.is_empty():
				if p == _wartet[0]:
					greift = _malt   # daneben: drehen
				continue
			if werkzeug in ["stich", "borte", "perle"]:
				verzierung.laufend = {"art": werkzeug, "auf": s[0], "farbe": garn, "gross": lerpf(0.5, 2.2, stich_gross), "punkte": [[s[1], s[2]]]}
			else:
				_setze_stueck(s)
				_malt = false
				break
		elif not s.is_empty() and s[0] == verzierung.laufend["auf"]:
			var alt: Array = verzierung.laufend["punkte"][-1]
			var neu := [lerpf(alt[0], s[1], 0.55), lerpf(alt[1], s[2], 0.55)] if absf(alt[0] - s[1]) < 0.3 else [s[1], s[2]]   # etwas glätten
			verzierung.laufend["punkte"].append(neu)
	_wartet.clear()
	if not verzierung.laufend.is_empty():
		modell.bilder = verzierung.bilder(entwurf)
		verzierung.male_neu(entwurf)
		modell.zeige(entwurf)


# Ärmel und Hosenbeine teilen sich ein Bild, dort erscheint alles sowieso schon doppelt
func _hat_zwei_seiten(teil: String) -> bool:
	return teil != "aermel" and not (teil == "unten" and Entwurf.ist_hose(entwurf))


func _setze_stueck(s: Array) -> void:
	var d := {"art": werkzeug, "auf": s[0], "u": s[1], "v": s[2], "farbe": garn, "gross": lerpf(0.5, 2.4, stich_gross), "dreh": stich_dreh}
	entwurf["details"].append(d)
	# Fast in der Mitte? Dann rutscht es genau dorthin, statt sich mit seinem Spiegelbild zu überlappen
	var halb: float = {"tasche": 0.047, "schleife": 0.044, "falter": 0.034, "bluete": 0.030, "stern": 0.021, "herz": 0.019, "knopf": 0.0105, "strass": 0.0085}[werkzeug] * d["gross"]
	var weg: float = absf(s[1] - 0.5) * Verzierung.GROSS[s[0]].x / verzierung.massstab(entwurf, s[0], s[2]).x
	if spiegeln and _hat_zwei_seiten(s[0]) and weg < halb:
		d["u"] = 0.5
	elif spiegeln and _hat_zwei_seiten(s[0]):
		var z := d.duplicate()
		z["u"] = 1.0 - s[1]
		z["dreh"] = -stich_dreh
		d["paar"] = true
		z["paar"] = true
		entwurf["details"].append(z)
	Spiel.ton("stich")
	geaendert()


func _stich_fertig() -> void:
	var l: Dictionary = verzierung.laufend
	if l.is_empty():
		return
	verzierung.laufend = {}
	entwurf["details"].append(l)
	if spiegeln and _hat_zwei_seiten(l["auf"]):
		var z := l.duplicate(true)
		z["punkte"] = l["punkte"].map(func(p): return [1.0 - p[0], p[1]])
		z["paar"] = true
		l["paar"] = true
		entwurf["details"].append(z)
	Spiel.ton("stich")
	geaendert()


# =================================================================
#  FERTIG: nähen, enthüllen, Titelbild
# =================================================================

func fertig() -> void:
	var fehlt := wuensche().filter(func(w): return not w[1])
	if not fehlt.is_empty():
		_hinweis(fehlt[0][2])
		Spiel.ton("nein")
		return
	_merke()
	if genaeht == _kennzahl():
		enthuellung()
	else:
		naehspiel()


func _kennzahl() -> int:   # ändert sich, sobald am Kleid etwas anders ist (Name und Model zählen nicht)
	var e := entwurf.duplicate(true)
	e.erase("name")
	e.erase("model")
	return hash(e)


# Selbst nähen! Das Spiel dafür steht in naht.gd
func naehspiel() -> void:
	_seite("naehspiel", Rect2(Vector2.ZERO, Vector2(10, 10)))
	rahmen.visible = false
	naht = Naht.new()
	naht.g = g
	naht.entwurf = entwurf
	naht.maschine = int(Spiel.stand["maschine"])
	naht.lampe = int(Spiel.stand["lampe"])
	naht.koennen = Auftraege.stufe(Spiel.stand["erfahrung"])
	naht.schwer = int(auftrag.get("ort", Spiel.stand["werkstatt"]))
	naht.fertig.connect(_genaeht)
	blatt.add_child(naht)


func _genaeht(e: Dictionary) -> void:
	genaeht = _kennzahl()
	if e.is_empty():   # Romy hat allein genäht
		ergebnis = {"punkte": 0, "sterne": 1}
		naehen()
		return
	ergebnis = e
	var vorher: int = Auftraege.stufe(Spiel.stand["erfahrung"])
	for w in e["naehte"]:
		Spiel.stand["erfahrung"] += int(round(w * 12.0))
	ergebnis["aufgestiegen"] = Auftraege.stufe(Spiel.stand["erfahrung"]) > vorher
	ergebnis["rekord"] = e["punkte"] > int(Spiel.stand["rekord"])
	Spiel.stand["rekord"] = maxi(e["punkte"], int(Spiel.stand["rekord"]))
	Spiel.speichere()
	Spiel.ton("applaus" if e["sterne"] == 3 else "glissando")
	bilanz()


func _hinweis(text: String) -> void:
	var b := minf(platz.size.x - 30.0, 600.0)
	var l := UI.schild(blatt, text, Rect2(platz.position.x + (platz.size.x - b) / 2.0, platz.position.y + platz.size.y - 90, b, 60), 26, UI.PAPIER, UI.kursiv)
	l.add_theme_stylebox_override("normal", UI.flach(Color(0.08, 0.05, 0.05, 0.88)))
	var t := create_tween()
	t.tween_interval(3.6)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)


# Romy näht: kurz die Nadel tanzen lassen
func naehen() -> void:
	_seite("naehen", Rect2(Vector2.ZERO, Vector2(10, 10)))
	rahmen.visible = false
	Spiel.ton("naehmaschine")
	var start_uhr := uhr
	var stoff := Color(entwurf["stoffe"]["unten"]["farbe"])
	var bild := UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c):
		var t := uhr - start_uhr
		_male_naehen(c, t, stoff)
		if t > 3.0 and seite == "naehen":
			enthuellung.call_deferred())
	bild.set_meta("lebt", true)


func _male_naehen(c: Control, t: float, stoff: Color) -> void:
	_verlauf(c, Rect2(Vector2.ZERO, g), Color("1c1628"), Color("0c090c"))
	var y := g.y * (0.56 if hoch() else 0.60)
	var x0 := g.x * (0.42 if hoch() else 0.46)
	Maler.weich(c, Vector2(x0 - 60, y - 120), Vector2(620, 520), Color(1.0, 0.70, 0.38, 0.42))   # Lampenlicht
	# Der Stoff wandert Falte für Falte unter der Nadel durch
	var oben := PackedVector2Array()
	var hell := PackedColorArray()
	var unten := PackedColorArray()
	for i in 61:
		var x := g.x * i / 60.0
		var w := sin((x + t * 200.0) * 0.011) * 0.6 + sin((x + t * 200.0) * 0.027 + 1.0) * 0.4
		var fern := clampf(absf(x - x0) / 330.0, 0.0, 1.0)
		oben.append(Vector2(x, y + w * 16.0 * fern))
		var licht := 1.0 - clampf(absf(x - x0 + 60.0) / (g.x * 0.75), 0.0, 1.0)
		hell.append(stoff.lerp(Color("ffe2b8"), 0.10 + 0.20 * licht + 0.10 * w * fern))
		unten.append(stoff.darkened(0.62 - 0.12 * w * fern))
	for i in 60:
		c.draw_polygon(PackedVector2Array([oben[i], oben[i + 1], Vector2(oben[i + 1].x, g.y), Vector2(oben[i].x, g.y)]), PackedColorArray([hell[i], hell[i + 1], unten[i + 1], unten[i]]))
	c.draw_polyline(oben, stoff.lightened(0.35), 2.0, true)
	for i in 60:   # die goldene Naht läuft nach links weg
		var x := x0 - i * 26.0 - fposmod(t * 200.0, 26.0) + 26.0
		if x < x0:
			c.draw_line(Vector2(x, y + 60), Vector2(x - 15, y + 60), Color("e0bb66"), 4.0, true)
	# Omas schwarze Nähmaschine mit Goldverzierung
	var schwarz := Color("17161b")
	var kopf := PackedVector2Array([Vector2(x0 - 62, y - 330), Vector2(x0 - 48, y - 356), Vector2(x0 - 14, y - 368), Vector2(g.x + 10, y - 368), Vector2(g.x + 10, y - 236), Vector2(x0 + 120, y - 230), Vector2(x0 + 70, y - 208), Vector2(x0 + 52, y - 158), Vector2(x0 - 50, y - 158), Vector2(x0 - 62, y - 176)])
	c.draw_colored_polygon(kopf, schwarz)
	c.draw_line(Vector2(x0 - 40, y - 352), Vector2(g.x, y - 358), Color(1, 0.86, 0.66, 0.35), 6.0, true)
	c.draw_line(Vector2(x0 - 54, y - 320), Vector2(x0 - 54, y - 186), Color(1, 0.86, 0.66, 0.30), 6.0, true)
	c.draw_line(Vector2(x0 + 84, y - 248), Vector2(g.x, y - 252), UI.GOLD, 2.5, true)
	c.draw_line(Vector2(x0 + 84, y - 344), Vector2(g.x, y - 346), UI.GOLD, 2.5, true)
	for i in 12:   # Ranken
		var m := Vector2(x0 + 120 + i * 62.0, y - 298)
		if m.x < g.x + 40.0:
			var d := 1.0 if i % 2 == 0 else -1.0
			c.draw_arc(m, 17.0, 0.0, PI * d * 1.5, 20, UI.GOLD, 3.0, true)
			c.draw_arc(m + Vector2(24, 9 * d), 9.0, 0.0, -PI * d * 1.4, 14, UI.GOLD, 2.5, true)
			c.draw_circle(m, 4.0, Color("e8cb80"))
	UI.text(c, Vector2(x0 + 2, y - 250), "Z", 74, UI.GOLD, 90.0, UI.kursiv)
	c.draw_rect(Rect2(x0 - 50, y - 164, 102, 8), UI.GOLD)
	var n := absf(sin(t * 30.0)) * 46.0
	c.draw_line(Vector2(x0 + 22, y - 158), Vector2(x0 + 22, y + 34), Color("8f95a4"), 9.0, true)   # Fuß
	c.draw_colored_polygon(PackedVector2Array([Vector2(x0 - 40, y + 40), Vector2(x0 + 34, y + 32), Vector2(x0 + 62, y + 42), Vector2(x0 + 62, y + 54), Vector2(x0 - 32, y + 54)]), Color("b9bfcc"))
	c.draw_line(Vector2(x0 - 34, y + 42), Vector2(x0 + 58, y + 42), Color(1, 1, 1, 0.7), 2.0, true)
	c.draw_rect(Rect2(x0 - 9, y - 158, 18, 44 + n), Color("aab0be"))   # Nadelstange
	c.draw_line(Vector2(x0, y - 116 + n), Vector2(x0, y - 4 + n), Color("eef2fa"), 5.0, true)
	c.draw_polyline(PackedVector2Array([Vector2(x0 - 38, y - 330), Vector2(x0 - 44, y - 190 + n * 0.5), Vector2(x0 - 16, y - 120 + n), Vector2(x0 - 1, y - 16 + n)]), Color("e8cb80"), 2.5, true)
	UI.text(c, Vector2(g.x / 2.0, g.y - (g.y * 0.14)), Spiel.eigen("{wer} näht die ganze Nacht ..."), 46, UI.PAPIER, g.x - 60, UI.kursiv)


func enthuellung() -> void:
	_hintergrund("buehne")
	_seite("enthuellung", Rect2(Vector2.ZERO, g))
	zeige()
	modell.fertig_jetzt()
	blick = {"y": 0.42, "hoch": 0.9}
	blick_soll = {"y": 0.93, "hoch": 2.35 if hoch() else 2.15}
	dreh = -2.6
	dreht_selbst = 0.62
	Spiel.musik("musik_schau")
	Spiel.ton("applaus")
	modell.licht({"licht_stark": 1.15, "kante_stark": 1.7})
	UI.knopf(blatt, "Aufs Titelbild", Rect2(g.x / 2.0 - 210, g.y - (170 if hoch() else 92), 420, 74), "rot", 25, titelseite)
	UI.knopf(blatt, "Noch ändern", Rect2(20, 20, 200, 52), "hell", 18, noch_aendern)


func noch_aendern() -> void:   # vom Laufsteg oder Titelbild zurück an den Entwurf
	Spiel.musik("musik_atelier")
	dreh_ziel = 0.35
	dreh_tempo = 0.0
	tisch()


# ---------- Das Titelbild ----------

var titel := {}

func titelseite() -> void:
	_seite("titelseite", Rect2(Vector2.ZERO, Vector2(10, 10)))
	rahmen.visible = false
	var ohne_namen := entwurf.duplicate(true)
	ohne_namen.erase("name")
	if titel.get("fuer", 0) != hash(ohne_namen):   # nach dem Ändern: neues Bild, aber derselbe Hintergrund und dieselbe Haltung
		titel = {"fuer": hash(ohne_namen), "grund": titel.get("grund", randi() % Titelbild.GRUENDE.size()), "dreh": titel.get("dreh", 0.38), "name": entwurf["name"], "schlagzeile": auftrag.get("schlagzeile", []),
			"zeile": Auftraege.ORTE[int(Spiel.stand["werkstatt"])]["zeile"], "nummer": Spiel.stand["sterne"].size() + (0 if Spiel.stand["sterne"].has(auftrag.get("id", "")) else 1)}
	UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color("efe8dc")))
	var h := hoch()
	var hoehe := minf(g.y - 484.0, (g.x - 60.0) * 4.0 / 3.0) if h else g.y - 40.0
	var t = Titelbild.new()
	t.baue(entwurf, titel, verzierung.bilder(entwurf))
	add_child(t)
	var bild := TextureRect.new()
	bild.texture = t.get_texture()
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.size = Vector2(hoehe * 0.75, hoehe)
	bild.position = Vector2((g.x - bild.size.x) / 2.0, 24) if h else Vector2(60, 20)
	UI.bild(blatt, Rect2(bild.position + Vector2(10, 14), bild.size), func(c): c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0, 0, 0, 0.25)))
	blatt.add_child(bild)
	bild.tree_exited.connect(t.queue_free)
	bild.gui_input.connect(func(e: InputEvent):   # auch hier kann man sie drehen
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			titel["dreh"] += e.relative.x * 0.012
			t.drehe(titel["dreh"]))
	var x := 40.0 if h else bild.position.x + bild.size.x + 60.0
	var b := g.x - 80.0 if h else minf(g.x - x - 50.0, 520.0)
	var y := bild.position.y + bild.size.y + 22.0 if h else 60.0
	if not h:
		UI.schild(blatt, "Dein Titelbild", Rect2(x, y, b, 60), 50, UI.TINTE, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
		y += 86.0
	var n := UI.eingabe(blatt, Rect2(x, y, b, 60), titel["name"], "Wie heißt dein Entwurf?", 22)
	n.text_changed.connect(func(w):
		titel["name"] = w
		entwurf["name"] = w
		t.beschrifte(titel))
	y += 68.0
	var von := UI.eingabe(blatt, Rect2(x, y, b, 54), Spiel.mein_name if Spiel.name_fest else "", "Und wie heißt du?", 12, 28)
	von.text_changed.connect(func(w):
		Spiel.name_fest = not w.strip_edges().is_empty()
		if Spiel.name_fest:
			Spiel.nenne(w.strip_edges())
		Spiel.speichere()
		t.beschrifte(titel))
	y += 70.0
	var bk := (b - 12.0) / 2.0
	UI.knopf(blatt, "Hintergrund", Rect2(x, y, bk, 62), "linie", 19, func():
		titel["grund"] = (titel["grund"] + 1) % Titelbild.GRUENDE.size()
		t.beschrifte(titel))
	UI.knopf(blatt, "Bild sichern", Rect2(x + bk + 12, y, bk, 62), "linie", 19, func(): _sichere(t))
	y += 72.0
	_abstimmen_knopf(Rect2(x, y, b, 58), t, von)
	y += 68.0
	UI.knopf(blatt, "Ins Lookbook", Rect2(x, y, b, 72), "rot", 24, func():
		_ins_lookbook(t)
		_abrechnen())
	y += 82.0
	UI.knopf(blatt, "Noch ändern", Rect2(x, y, bk, 54), "linie", 19, noch_aendern)
	UI.knopf(blatt, "Laufsteg", Rect2(x + bk + 12, y, bk, 54), "linie", 19, enthuellung)
	Spiel.ton("kamera")


# Alle dürfen Herzen verteilen: Der Entwurf kommt an die Pinnwand auf der Startseite
func _abstimmen_knopf(r: Rect2, t, von: LineEdit) -> void:
	var haengt: bool = titel.get("haengt", "") == str(titel["name"]) + Spiel.mein_name
	var k: Array = [null]
	k[0] = UI.knopf(blatt, "Hängt an der Pinnwand!" if haengt else "Alle abstimmen lassen", r, "voll", 20, func():
		if titel.get("haengt", "") == str(titel["name"]) + Spiel.mein_name or titel.get("laedt", false):
			return
		if not Spiel.name_fest:
			von.grab_focus()
			_melde_gross("Schreib erst deinen Namen dazu.", true)
			return
		titel["laedt"] = true
		var p := Pinnwand.new()
		add_child(p)
		var merk := titel
		p.weiter.connect(func(anteil: float):
			if is_instance_valid(k[0]):
				k[0].text = "WIRD AUFGEHÄNGT, %d %%" % int(anteil * 100.0))
		p.fertig.connect(func(fehler: String):
			merk["laedt"] = false
			if fehler.is_empty():
				merk["haengt"] = str(merk["name"]) + Spiel.mein_name
				Spiel.ton("glissando")
			if is_instance_valid(k[0]):
				k[0].text = "HÄNGT AN DER PINNWAND!" if fehler.is_empty() else "ALLE ABSTIMMEN LASSEN"
				_melde_gross("Auf der Startseite können jetzt alle Herzen geben." if fehler.is_empty() else fehler, true)
			p.queue_free())
		p.haenge_auf(t.get_texture().get_image(), titel["name"], Spiel.mein_name))


# Der Lohn: für einen Auftrag vom Kunden, sonst wird der Entwurf im Schaufenster verkauft
func _abrechnen() -> void:
	var sterne := int(ergebnis.get("sterne", 0))
	if sterne == 0:   # aus dem Lookbook geholt: schon bezahlt
		lookbook()
		return
	ergebnis = {}
	var st: Dictionary = Spiel.stand
	Spiel.setze_letzten(entwurf)
	if auftrag.is_empty():
		var l: int = Auftraege.lohn_frei(int(st["werkstatt"]), sterne)
		st["taler"] += l
		Spiel.speichere()
		Spiel.ton("taler")
		lookbook()
		_melde_gross(Spiel.eigen("Verkauft! {wer} bekommt %d Taler.") % l)
		return
	var id: String = auftrag["id"]
	var l: int = Auftraege.lohn(auftrag, sterne, st["sterne"].has(id))
	st["taler"] += l
	st["sterne"][id] = maxi(sterne, int(st["sterne"].get(id, 0)))
	Spiel.auftrag_fertig(id)
	Spiel.speichere()
	offen = auftrag
	auftrag = {}
	seite = "dank"
	dank_lohn = l
	dank()
	Spiel.ton("taler")


var dank_lohn := 0

func dank() -> void:   # die Antwort auf den Auftrag, mit dem Geld
	_hintergrund(ort_bild())
	_seite("dank", Rect2(Vector2.ZERO, Vector2(10, 10)))
	rahmen.visible = false
	Spiel.musik("musik_atelier")
	_brief_auf(offen["antwort"], "In die Werkstatt", werkstatt, dank_lohn)


func _melde_gross(text: String, oben := false) -> void:   # kurze Nachricht auf jeder Seite
	var l := UI.schild(blatt, text, Rect2(g.x / 2.0 - minf(g.x - 40.0, 640.0) / 2.0, 28.0 if oben else g.y - 110, minf(g.x - 40.0, 640.0), 72), 30, UI.PAPIER, UI.kursiv)
	l.add_theme_stylebox_override("normal", UI.flach(Color(0.08, 0.05, 0.05, 0.94)))
	var t := create_tween()
	t.tween_interval(3.6)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)


func _sichere(t) -> void:
	var png: PackedByteArray = t.get_texture().get_image().save_png_to_buffer()
	var name: String = "zwirn-%s.png" % (titel["name"].to_lower().replace(" ", "-").validate_filename() if not titel["name"].is_empty() else "entwurf")
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(png, name, "image/png")
	else:
		var f := FileAccess.open("user://" + name, FileAccess.WRITE)
		f.store_buffer(png)
	Spiel.ton("kamera")


# =================================================================
#  LOOKBOOK
# =================================================================

func _ins_lookbook(t) -> void:
	DirAccess.make_dir_recursive_absolute(Spiel.lookbook_ordner())
	var id := "%d" % int(Time.get_unix_time_from_system())
	_lookbook_bild(t, id)
	var f := FileAccess.open("%s/%s.json" % [Spiel.lookbook_ordner(), id], FileAccess.WRITE)
	f.store_string(JSON.stringify({"entwurf": entwurf, "titel": titel}))


func _lookbook_bild(t, id: String) -> Image:
	var b: Image = t.get_texture().get_image()
	b.resize(450, 600, Image.INTERPOLATE_LANCZOS)
	b.convert(Image.FORMAT_RGB8)
	b.save_jpg("%s/%s.jpg" % [Spiel.lookbook_ordner(), id], 0.9)
	return b


# Entwürfe vom anderen Gerät kommen ohne Bild an. Hier werden sie nacheinander fotografiert
func _fotografiere(fehlt: Array) -> void:
	for f in fehlt:
		var d := _lies_lookbook(f[0])
		if d.is_empty() or seite != "lookbook":
			return
		var e: Dictionary = d["entwurf"]
		var t = Titelbild.new()
		verzierung.male_neu(e)
		t.baue(e, d["titel"], verzierung.bilder(e))
		add_child(t)
		for i in 4:
			await RenderingServer.frame_post_draw
		var b := _lookbook_bild(t, f[0])
		t.queue_free()
		if is_instance_valid(f[1]):
			f[1].texture_normal = ImageTexture.create_from_image(b)
			f[1].get_child(0).queue_redraw()


func _lies_lookbook(id: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [Spiel.lookbook_ordner(), id]))
	if not d is Dictionary or not d.get("entwurf") is Dictionary:
		return {}
	var e: Dictionary = Entwurf.neu()
	e.merge(d["entwurf"], true)
	for s in e["stoffe"].values():   # aus der Datei kommen nur Kommazahlen
		s["stoff"] = int(s["stoff"])
	Entwurf.ergaenze(e)
	var ti: Dictionary = {"grund": 0, "dreh": 0.38, "name": e["name"]}
	ti.merge(d.get("titel", {}), true)
	for w in ["grund", "stoff"]:
		if ti.has(w):
			ti[w] = int(ti[w])
	return {"entwurf": e, "titel": ti}


func lookbook() -> void:
	_hintergrund(ort_bild())
	_seite("lookbook", Rect2(Vector2.ZERO, Vector2(10, 10)))
	rahmen.visible = false
	Spiel.musik("musik_atelier")
	UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color("efe8dc")))
	UI.schild(blatt, "Lookbook", Rect2(0, 22, g.x, 76), 66, UI.TINTE, UI.kursiv)
	UI.knopf(blatt, "Zurück", Rect2(20, 24, 140, 52), "linie", 18, start)
	var da := []
	if DirAccess.dir_exists_absolute(Spiel.lookbook_ordner()):
		for n in DirAccess.get_files_at(Spiel.lookbook_ordner()):
			if n.ends_with(".json"):
				da.append(n.get_basename())
	da.sort()
	da.reverse()
	if da.is_empty():
		UI.schild(blatt, "Noch leer. Dein erster Entwurf gehört auf Seite eins!", Rect2(30, g.y * 0.42, g.x - 60, 60), 30, UI.GRAU, UI.kursiv)
		return
	var rolle := ScrollContainer.new()
	rolle.position = Vector2(0, 116)
	rolle.size = g - Vector2(0, 116)
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	blatt.add_child(rolle)
	var feld := Control.new()
	feld.mouse_filter = Control.MOUSE_FILTER_PASS
	rolle.add_child(feld)
	var pro := 2 if hoch() else 4
	var b := (g.x - 40.0 - (pro - 1) * 20.0) / pro
	var fehlt := []
	for i in da.size():
		var id: String = da[i]
		var k := TextureButton.new()
		var pfad := "%s/%s.jpg" % [Spiel.lookbook_ordner(), id]
		var bild: Image = Image.load_from_file(pfad) if FileAccess.file_exists(pfad) else null
		if bild != null:
			k.texture_normal = ImageTexture.create_from_image(bild)
		else:
			fehlt.append([id, k])
			UI.bild(k, Rect2(0, 0, b, b * 4.0 / 3.0), func(c):
				if k.texture_normal == null:
					c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("ddd3c2"))
					UI.text(c, c.size / 2.0, "wird fotografiert ...", 24, UI.TINTE, c.size.x - 20, UI.kursiv))
		k.ignore_texture_size = true
		k.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT
		k.mouse_filter = Control.MOUSE_FILTER_PASS
		k.position = Vector2(20 + (i % pro) * (b + 20), int(i / float(pro)) * (b * 4.0 / 3.0 + 22))
		k.size = Vector2(b, b * 4.0 / 3.0)
		k.pressed.connect(_oeffne.bind(id))
		feld.add_child(k)
	feld.custom_minimum_size = Vector2(g.x - 4, ceilf(da.size() / float(pro)) * (b * 4.0 / 3.0 + 22) + 30)
	_fotografiere(fehlt)


func _oeffne(id: String) -> void:
	var d := _lies_lookbook(id)
	if d.is_empty():
		return
	entwurf = d["entwurf"]
	auftrag = {}
	titel = {}
	ergebnis = {}
	genaeht = _kennzahl()
	enthuellung()


# =================================================================
#  JEDES BILD
# =================================================================

func _process(delta: float) -> void:
	uhr += delta
	if not zu_langsam and uhr > 5.0:
		_ruckelt = maxf(_ruckelt + (delta if delta > 0.040 else -delta * 2.0), 0.0)
		if _ruckelt > 2.5:
			zu_langsam = true
			_schaerfe()
	if not greift:
		dreh += (dreh_tempo + dreht_selbst) * delta
		dreh_tempo *= exp(-delta * 2.2)
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		greift = false
	modell.rotation.y = dreh
	var k := 1.0 - exp(-delta * 4.0)
	for w in blick:
		blick[w] = lerpf(blick[w], blick_soll[w], k)
	var weit: float = blick["hoch"] / (2.0 * tan(deg_to_rad(kamera.fov / 2.0)))
	kamera.look_at_from_position(Vector3(0, blick["y"] + weit * 0.055, weit), Vector3(0, blick["y"], 0))
	kamera.h_offset = seitlich * blick["hoch"] * rahmen.size.x / maxf(rahmen.size.y, 1.0)
	if dreh_ziel < 100.0:   # sich zum Betrachter drehen
		dreh = lerp_angle(dreh, dreh_ziel, 1.0 - exp(-delta * 5.0))
		if greift or absf(angle_difference(dreh, dreh_ziel)) < 0.01:
			dreh_ziel = 999.0
	if seite == "start":
		schau_uhr += delta
		if schau_uhr > 4.6:
			schau_uhr = 0.0
			_vorbild()
	if proben != null and uhr > get_meta("probe_bis", 0.0) and proben.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		proben.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for c in blatt.get_children():
		if c.has_meta("lebt"):
			c.queue_redraw()
