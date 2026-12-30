extends Control
# ALLE MENÜ-BLÄTTER: Name, neues Ei, Essen, Spiele, Gestalten, Laden, Sprüche, Lied, Tagebuch, Familie ...
# Jedes Blatt ist 680 breit und liegt in der Mitte. So passt es im Hoch- und im Querformat.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Malen := preload("res://malen.gd")
const Zimmer := preload("res://zimmer.gd")
const LILA := Color("7a5ad8")
const PINK := Color("ff4f79")
const GRUEN := Color("38a85a")
const BLAU := Color("2f8fe0")
const ORANGE := Color("f28a1c")
const GELB := Color("ffe45c")
const BREIT := 680.0

# Der Laden: was es gibt und was es kostet, muss zu LADEN in web/tier.py passen
const LADEN := {
	"kopf": ["Hüte", {"schleife": 20, "partyhut": 30, "wollmuetze": 40, "blumenkranz": 50, "piratenhut": 80, "zauberhut": 100, "krone": 200}],
	"gesicht": ["Gesicht", {"brille": 25, "sonnenbrille": 50, "schnurrbart": 60, "augenklappe": 70, "herzbrille": 80}],
	"hals": ["Hals", {"schal": 25, "fliege": 40, "perlenkette": 60, "medaille": 90, "superumhang": 150}],
	"tapete": ["Tapete", {"streifen": 0, "punkte": 20, "wolken": 40, "dschungel": 60, "weltraum": 100, "unterwasser": 100}],
	"boden": ["Boden", {"holz": 0, "karo": 20, "wiese": 40, "wolke": 60, "regenbogen": 90}],
}

var haus
var uhr := 0.0
var name_blatt := ""         # welches Blatt gerade offen ist
var _inhalt: Control
var _bei_drehen := Callable()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(func():
		if _bei_drehen.is_valid():
			_bei_drehen.call())


func offen() -> bool:
	return _inhalt != null


func zu() -> void:
	name_blatt = ""
	_bei_drehen = Callable()
	for k in get_children():
		k.queue_free()
	_inhalt = null


func _process(delta: float) -> void:
	uhr += delta
	for k in find_children("*", "Control", true, false):
		if k.has_meta("lebt"):
			k.queue_redraw()


# Ein neues Blatt. zurueck: was der Knopf oben links macht (leer = kein Knopf)
func _blatt(titel: String, hoch: float, zurueck := zu, dunkel := 0.45) -> Control:
	zu()
	var g := get_viewport_rect().size
	size = g
	var schatten := ColorRect.new()
	schatten.color = Color(0.1, 0.05, 0.2, dunkel)
	schatten.size = g
	schatten.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(schatten)
	var h := minf(hoch, g.y - 12.0)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.kasten(Color(0.27, 0.17, 0.46, 0.97), 34, Color(1, 1, 1, 0.6), 4))
	p.size = Vector2(BREIT, h)
	p.position = ((g - p.size) / 2.0).round()
	add_child(p)
	_inhalt = p
	if not titel.is_empty():
		UI.schild(p, titel, Rect2(130, 14, BREIT - 260, 62), 38 if titel.length() < 20 else 31, GELB)
	if zurueck.is_valid():
		UI.knopf(p, "Zu" if zurueck == zu else "Zurück", Rect2(18, 16, 112, 56), BLAU, 24, zurueck)
	return p


func _bild(eltern: Control, r: Rect2, malen: Callable, lebt := true) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): malen.call(c))
	if lebt:
		c.set_meta("lebt", true)
	eltern.add_child(c)
	return c


func _feld(eltern: Control, r: Rect2, text: String, tipp: String, laenge: int, gross := 40) -> LineEdit:
	var f := LineEdit.new()
	f.text = text
	f.max_length = laenge
	f.placeholder_text = tipp
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.position = r.position
	f.size = r.size
	f.add_theme_font_size_override("font_size", gross)
	f.add_theme_color_override("font_color", Color.WHITE)
	f.add_theme_stylebox_override("normal", UI.kasten(Color("33205a"), 22, GELB, 4))
	f.add_theme_stylebox_override("focus", UI.kasten(Color("4a3280"), 22, Color.WHITE, 6))
	f.text_submitted.connect(func(_t): f.release_focus())
	eltern.add_child(f)
	return f


func _hinweis(eltern: Control, r: Rect2) -> Label:
	return UI.schild(eltern, "", r, 24, Color("ffb0a0"))


# =================================================================
#  ANFANG: Name, neues Ei oder dazukommen
# =================================================================

func name_fragen(danach := Callable()) -> void:
	var p := _blatt("Wie heißt du?", 420, Callable() if not Spiel.name_fest else familie)
	var f := _feld(p, Rect2(90, 110, 500, 90), Spiel.mein_name if Spiel.name_fest else "", "Hier tippen", 12, 46)
	UI.schild(p, "So heißt du dann in allen Spielen der Spielekiste.\nUnd das Tier merkt sich, wer lieb zu ihm ist.", Rect2(30, 212, 620, 80), 24)
	UI.knopf(p, "Fertig", Rect2(200, 308, 280, 88), PINK, 40, func():
		var name := f.text.strip_edges()
		if name.is_empty():
			f.placeholder_text = "Erst einen Namen!"
			return
		Spiel.mein_name = name
		Spiel.name_fest = true
		Spiel.speichere()
		if danach.is_valid():
			danach.call()
		elif Leben.code.is_empty():
			start()
		else:
			zu())


func start() -> void:
	name_blatt = "start"
	_blatt_start()


func _blatt_start() -> void:
	var meine: Array = Leben.meine
	var tiefer := 200.0 if not meine.is_empty() else 0.0
	var p := _blatt("Deine Tiere" if tiefer > 0.0 else "Familien-Tier", 560 + (100.0 if tiefer > 0.0 else 0.0), Callable(), 0.0)
	name_blatt = "start"
	_bei_drehen = _blatt_start
	if tiefer > 0.0:   # dieses Gerät kennt schon Tiere: antippen genügt
		var b := minf(640.0 / meine.size(), 210.0)
		for i in meine.size():
			var m: Dictionary = meine[i]
			var r := Rect2(340 + (i - meine.size() / 2.0) * b + 4, 88, b - 8, 236)
			var k := UI.knopf(p, "", r, Color("5a3f98"), 20, func():
				Leben.merke(m["code"])
				zu()
				Leben.tue("schau"))
			_bild(k, Rect2(Vector2.ZERO, r.size), func(c):
				var a := m.duplicate()
				a["zeit"] = uhr + i
				Maler.wesen(c, Vector2(r.size.x / 2.0, 180), minf(0.62, b / 260.0), a)
				Maler.text(c, Vector2(r.size.x / 2.0, 218), m["name"], 27, GELB, r.size.x - 6))
	else:
		UI.schild(p, "Ein Tier für die ganze Familie. Es lebt immer weiter,\nauch wenn ihr nicht spielt. Kümmert euch gut!", Rect2(20, 84, 640, 76), 26)
	var y := 184.0 if tiefer <= 0.0 else 346.0
	UI.knopf(p, "Neues Ei holen", Rect2(70, y, 540, 106 if tiefer <= 0.0 else 88), PINK, 46 if tiefer <= 0.0 else 36, neues_ei)
	UI.knopf(p, "Zum Tier meiner Familie" if tiefer <= 0.0 else "Noch ein Tier (mit Code)", Rect2(70, y + (130 if tiefer <= 0.0 else 104), 540, 96 if tiefer <= 0.0 else 80), GRUEN, 36 if tiefer <= 0.0 else 30, code_eingeben)
	UI.knopf(p, "So geht's", Rect2(70, y + (256 if tiefer <= 0.0 else 202), 260, 78), LILA, 28, erklaerung.bind(0, start))
	UI.knopf(p, "Alle Spiele", Rect2(350, y + (256 if tiefer <= 0.0 else 202), 260, 78), BLAU, 28, func():
		if OS.has_feature("web"):
			JavaScriptBridge.eval("location.href = '/'"))


func neues_ei() -> void:
	var erstes: bool = Leben.z.is_empty()
	var p := _blatt("Sucht ein Ei aus", 640, start if erstes else zu)
	var wahl := [randi() % 10]
	for i in 10:
		var r := Rect2(24 + (i % 5) * 128, 88 + int(i / 5.0) * 152, 120, 146)
		var k := UI.knopf(p, "", r, Color("4a3280"), 20, func(): wahl[0] = i)
		_bild(k, Rect2(Vector2.ZERO, r.size), func(c):
			var an: bool = wahl[0] == i
			if an:
				c.draw_style_box(UI.kasten(Color(1, 0.9, 0.4, 0.25), 30, GELB, 7), Rect2(Vector2.ZERO, r.size))
			Maler.ei(c, Vector2(60, 132), 0.5, {"farbe": i, "neig": sin(uhr * 6.0) * 0.08 if an else 0.0}))
	UI.schild(p, "Wie soll es heißen?", Rect2(24, 398, 300, 40), 26)
	var n := _feld(p, Rect2(24, 438, 300, 76), Spiel.tier_namen.pick_random(), "Name", 12, 32)
	UI.knopf(p, "?", Rect2(332, 442, 62, 66), ORANGE, 34, func(): n.text = Spiel.tier_namen.pick_random())
	var fam: LineEdit = null
	if erstes:
		UI.schild(p, "Eure Familie", Rect2(410, 398, 246, 40), 26)
		fam = _feld(p, Rect2(410, 438, 246, 76), "", "Familie ...", 16, 26)
	var h := _hinweis(p, Rect2(20, 514, 640, 30))
	UI.knopf(p, "Das ist unser Ei!", Rect2(140, 546, 400, 80), PINK, 38, func():
		if n.text.strip_edges().is_empty():
			n.placeholder_text = "Erst ein Name!"
			return
		Leben.tue("neu" if erstes else "neues_ei", {"tiername": n.text.strip_edges(), "farbe": wahl[0]}, func(a):
			if a.has("fehler"):
				if is_instance_valid(h):
					UI.beschrifte(h, a["fehler"])
				return
			if fam != null and not fam.text.strip_edges().is_empty():
				Leben.tue("familie", {"familie": fam.text.strip_edges()})
			if Spiel.erklaert:
				zu()
			else:
				erklaerung(0, zu)))


func code_eingeben() -> void:
	var p := _blatt("Wie ist der Code?", 660, start)
	var code := [""]
	UI.schild(p, "Vier Ziffern. Sie stehen bei den anderen unter „Familie“.", Rect2(20, 80, 640, 40), 23)
	var zahl := UI.schild(p, "_ _ _ _", Rect2(90, 116, 500, 92), 76, GELB)
	var h := _hinweis(p, Rect2(20, 206, 640, 32))
	var ziffer := func(z: String):
		code[0] = code[0].left(-1) if z.is_empty() else (code[0] + z).left(4)
		zahl.text = " ".join(Array((code[0] + "____").left(4).split("")))
		h.text = ""
		if code[0].length() == 4:
			Leben.merke(code[0])
			Leben.tue("schau", {}, func(a):
				if a.has("fehler"):
					Leben.merke("")
					if is_instance_valid(h):
						UI.beschrifte(h, a["fehler"])
						code[0] = ""
						zahl.text = "_ _ _ _"
				elif Spiel.erklaert:
					zu()
				else:
					erklaerung(0, zu))
	for i in 12:
		var t: String = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "<"][i]
		if not t.is_empty():
			UI.knopf(p, t, Rect2(110 + (i % 3) * 156, 246 + int(i / 3.0) * 100, 146, 88), ORANGE if t == "<" else LILA, 46, ziffer.bind("" if t == "<" else t))


const ERKLAERUNG := [
	["Erst einmal: ausbrüten!", "Reibt das Ei mit dem Finger, bis es ganz warm ist.\nDas dauert keine halbe Minute, dann schlüpft euer Tier.\nZu zweit geht es schneller!"],
	["Es braucht euch!", "Unter dem Namen seht ihr, wie es ihm geht:\nBauch, Laune, Sauberkeit, Schlaf und Gesundheit.\nEs lebt nach echter Uhrzeit und schläft nachts."],
	["Kümmert euch!", "Füttern, spielen, baden. Mit dem Finger streicheln.\nHäufchen antippen, dann sind sie weg.\nJeder findet heraus, was es am liebsten isst!"],
	["Macht es zu eurem Tier!", "Fürs Kümmern gibt es Taler für alle, zum Beispiel\nfür Hüte und Tapeten. Ihr könnt sein Fell bemalen, ihm\nSätze beibringen und ein eigenes Lied komponieren."],
	["Vorsicht, es kann schmollen!", "Kümmert sich tagelang niemand, zieht es ins Zelt.\nDann heißt es entschuldigen. Kommt eine Woche\nkeiner, kann es sterben. Im Urlaub passt Oma auf!"]]

func _male_erklaerung(c: Control, nr: int) -> void:
	c.draw_style_box(UI.kasten(Color("8fc8e8"), 26, Color.WHITE, 3), Rect2(0, 0, 640, 270))
	match nr:
		0:
			var w := fposmod(uhr * 16.0, 110.0)
			Maler.weich(c, Vector2(320, 150), Vector2(190, 150), Color(1, 0.6, 0.25, 0.15 + w * 0.004))
			if w < 98.0:
				Maler.ei(c, Vector2(320, 254), 1.08, {"farbe": 1, "waerme": w, "neig": sin(uhr * 9.0) * 0.03})
				for i in 3:
					Maler.herz(c, Vector2(230 + i * 90, 120 - fposmod(uhr * 60.0 + i * 40.0, 100.0)), 13, Color("ff8a5a"))
				Maler.zeigehand(c, Vector2(320 + sin(uhr * 6.0) * 66, 138), 0.85)
			else:
				Maler.wesen(c, Vector2(320, 252), 1.0, {"stufe": "baby", "farbe": 1, "zeit": uhr, "gesicht": "jubel"})
		1:
			Maler.wesen(c, Vector2(320, 252), 0.95, {"stufe": "kind", "farbe": 4, "zeit": uhr, "gesicht": ["froh", "traurig", "muede", "jubel"][int(uhr / 1.4) % 4]})
			for i in 4:
				Maler.essen(c, ["apfel", "eis", "fisch", "pizza"][i], Vector2([80, 170, 480, 570][i], 120 + sin(uhr * 2.0 + i) * 12), 0.95)
		2:
			Maler.wesen(c, Vector2(220, 252), 0.95, {"stufe": "kind", "farbe": 1, "zeit": uhr, "gesicht": "jubel"})
			for i in 4:
				var t := fposmod(uhr * 0.6 + i * 0.25, 1.0)
				Maler.herz(c, Vector2(150 + i * 45, 120 - t * 90), 14, Color(1, 0.3, 0.5, 1.0 - t))
			Maler.haufen(c, Vector2(480, 236), 1.4, uhr)
		3:
			var an := [{"kopf": "krone", "hals": "superumhang"}, {"gesicht": "herzbrille", "kopf": "blumenkranz"}, {"kopf": "piratenhut", "gesicht": "augenklappe"}]
			for i in 3:
				Maler.wesen(c, Vector2(115 + i * 205, 252), 0.8, {"stufe": "gross", "form": ["flitzer", "knuddel", "zottel"][i], "farbe": [5, 7, 3][i], "zeit": uhr + i, "an": an[i]})
		4:
			Maler.wesen(c, Vector2(220, 252), 0.9, {"stufe": "teenie", "farbe": 6, "zeit": uhr, "gesicht": "sauer"})
			Maler.form(c, PackedVector2Array([Vector2(400, 250), Vector2(478, 80), Vector2(502, 80), Vector2(580, 250)]), Color("e8763a"), 4.0)
			c.draw_colored_polygon(PackedVector2Array([Vector2(452, 250), Vector2(490, 116), Vector2(528, 250)]), Color("4a2030"))


func erklaerung(nr: int, danach: Callable) -> void:
	if nr >= ERKLAERUNG.size():
		Spiel.erklaert = true
		Spiel.speichere()
		danach.call()
		return
	var p := _blatt(ERKLAERUNG[nr][0], 620, Callable())
	_bild(p, Rect2(20, 86, 640, 270), _male_erklaerung.bind(nr))
	UI.schild(p, ERKLAERUNG[nr][1], Rect2(24, 366, 632, 130), 26)
	UI.knopf(p, "Weiter" if nr < ERKLAERUNG.size() - 1 else "Alles klar!", Rect2(190, 516, 300, 82), PINK, 38, erklaerung.bind(nr + 1, danach))


# =================================================================
#  ESSEN, SPIELE, ENTSCHULDIGEN
# =================================================================

func essen(wofuer: String) -> void:
	var p := _blatt("Was soll's geben?", 440, zu if wofuer == "fuettern" else entschuldigen)
	var t: Dictionary = Leben.z["tier"]
	var alle: Array = Maler.ESSEN_NAMEN.keys()
	for i in alle.size():
		var was: String = alle[i]
		var r := Rect2(22 + (i % 4) * 161, 92 + int(i / 4.0) * 168, 152, 156)
		var k := UI.knopf(p, "", r, Color("5a3f98"), 20, func():
			zu()
			if wofuer == "fuettern":
				haus.fuettere(was)
			else:
				haus.entschuldige({"wie": "essen", "was": was}))
		_bild(k, Rect2(Vector2.ZERO, r.size), func(c):
			Maler.essen(c, was, Vector2(76, 66), 1.05)
			Maler.text(c, Vector2(76, 140), Maler.ESSEN_NAMEN[was], 24, Color.WHITE, 150)
			if t["liebling"] == was:
				Maler.herz(c, Vector2(128, 26), 17, Color("ff5f8a"))
			elif t["hasst"] == was:
				for d: float in [-1.0, 1.0]:
					c.draw_line(Vector2(128 - 12 * d, 14), Vector2(128 + 12 * d, 38), Color("ff5a4a"), 7, true), false)


func spiele() -> void:
	var p := _blatt("Was spielen wir?", 470)
	var auswahl := [["fangen", "Fangen", "Essen fangen,\nSocken ausweichen", ORANGE], ["huepfen", "Seilhüpfen", "Tippen, wenn das\nSeil unten ist", PINK], ["singen", "Nachsingen", "Merk dir\ndie Melodie", BLAU]]
	var rekorde: Dictionary = Leben.z.get("rekorde", {})
	var a: Dictionary = haus.aussehen()
	for i in 3:
		var s: Array = auswahl[i]
		var r := Rect2(20 + i * 216, 96, 208, 350)
		var k := UI.knopf(p, "", r, s[3], 20, func():
			zu()
			haus.spiele(s[0]))
		_bild(k, Rect2(Vector2.ZERO, r.size), func(c):
			Maler.text(c, Vector2(104, 46), s[1], 32, Color.WHITE, 204)
			var h := absf(sin(uhr * 4.0)) * 24.0 if i == 1 else 0.0
			var b := a.duplicate()
			b.merge({"zeit": uhr + i, "gesicht": ["isst", "jubel", "staunt"][i]}, true)
			Maler.wesen(c, Vector2(104, 218 - h), 0.6, b)
			for z in 2:
				Maler.text(c, Vector2(104, 254 + z * 26), s[2].split("\n")[z], 20, Color.WHITE, 204)
			if rekorde.has(s[0]):
				Maler.text(c, Vector2(104, 312), "Rekord: %d" % rekorde[s[0]]["punkte"], 23, GELB, 204)
				Maler.text(c, Vector2(104, 337), rekorde[s[0]]["name"], 19, GELB, 204)
			else:
				Maler.text(c, Vector2(104, 320), "Noch kein Rekord", 20, GELB, 204))


func entschuldigen() -> void:
	var p := _blatt("Tut uns leid!", 500)
	UI.schild(p, "Am besten macht jeder aus der Familie mit.\nJedes Mal etwas anderes zählt am meisten.", Rect2(20, 82, 640, 70), 25)
	var arten := [["Blume bringen", PINK, func():
			zu()
			haus.entschuldige({"wie": "blume"})], ["Lied singen", BLAU, func():
			zu()
			haus.entschuldige_mit_lied()], ["Essen hinstellen", ORANGE, essen.bind("entschuldigen")], ["Brief schreiben", GRUEN, brief]]
	for i in 4:
		UI.knopf(p, arten[i][0], Rect2(24 + (i % 2) * 322, 172 + int(i / 2.0) * 154, 310, 140), arten[i][1], 33, arten[i][2])


func brief() -> void:
	var p := _blatt("Entschuldigungsbrief", 400, entschuldigen)
	var name: String = Leben.z["tier"]["name"]
	var f := _feld(p, Rect2(24, 100, 632, 84), "", "Liebes Tier ...", 110, 27)
	UI.schild(p, "Schreib, was euch leidtut. Schöne Worte helfen!", Rect2(20, 194, 640, 40), 24)
	UI.knopf(p, "Hilf mir", Rect2(60, 262, 220, 86), ORANGE, 32, func():
		f.text = [("%s, es tut uns leid! Wir vermissen dich." % name), ("Lieber %s, verzeih uns! Es gibt auch Pizza." % name), ("Entschuldigung, %s! Ohne dich ist es viel zu still." % name),
			("%s, komm heim! Wir haben dich lieb." % name)].pick_random())
	UI.knopf(p, "Abschicken", Rect2(300, 262, 320, 86), PINK, 38, func():
		var text := f.text.strip_edges()
		if text.length() < 4:
			f.placeholder_text = "Erst etwas schreiben!"
			return
		zu()
		haus.entschuldige({"wie": "brief", "text": text}))


func abschiedsbrief() -> void:
	var t: Dictionary = Leben.z["tier"]
	var p := _blatt("", 600, Callable())
	var grund: String = {"hunger": "mein Bauch war leer. Sooo leer!", "langweilig": "keiner hat mit mir gespielt. KEINER!", "schmutzig": "ich habe gemüffelt, und es war euch egal!"}.get(t["grund"], "das war nicht nett!")
	var zeilen := ["Liebe Familie,", "", grund, "Darum wohne ich jetzt im Zelt.", "Im Garten. Bei den Käfern.", "Ihr braucht mich gar nicht zu suchen!", "(Ich bin gleich hinter dem Haus.)", "", "Beleidigte Grüße, %s" % t["name"], "PS: Die Kekse habe ich mitgenommen."]
	_bild(p, Rect2(40, 26, 600, 460), func(c):
		c.draw_set_transform(Vector2(300, 230), -0.02)
		c.draw_rect(Rect2(-285, -222, 570, 440), Color(0, 0, 0, 0.3))
		c.draw_rect(Rect2(-290, -228, 570, 440), Color("fffaf0"))
		for i in 10:
			c.draw_line(Vector2(-270, -172 + i * 41), Vector2(262, -172 + i * 41), Color("a8c8e8"), 2)
			c.draw_string(ThemeDB.fallback_font, Vector2(-262, -180 + i * 41), zeilen[i], HORIZONTAL_ALIGNMENT_LEFT, 530, 27, Color("3a3a7a"))
		c.draw_set_transform(Vector2.ZERO), false)
	Spiel.ton("grummel")
	UI.knopf(p, "Oh nein!", Rect2(200, 502, 280, 80), PINK, 38, zu)


func himmel_text() -> void:
	var t: Dictionary = Leben.z["tier"]
	var p := _blatt("Mach's gut, %s" % t["name"], 440, Callable(), 0.0)
	Spiel.ton("traurig")
	UI.schild(p, "%s war zu lange allein und ist gestorben.\nJetzt sitzt es auf einer Wolke und passt auf euch auf.\n\nEs wurde %d Tage alt und hatte euch lieb.\n\nWenn ihr so weit seid, wartet ein neues Ei auf euch." % [t["name"], maxi(int(t["alter"]), 1)], Rect2(20, 86, 640, 240), 27)
	UI.knopf(p, "Tschüss, %s" % t["name"], Rect2(170, 338, 340, 80), LILA, 32, zu)


# =================================================================
#  GESTALTEN
# =================================================================

func gestalten() -> void:
	var p := _blatt("Macht es besonders!", 520)
	var a: Dictionary = haus.aussehen()
	var liste := [["Fell bemalen", Color("d858a8"), fell_malen], ["Anziehen", ORANGE, laden.bind("kopf")], ["Zimmer", GRUEN, laden.bind("tapete")],
		["Bild malen", BLAU, bilder], ["Sätze beibringen", LILA, sprueche], ["Familienlied", Color("e85a5a"), lied]]
	for i in 6:
		var r := Rect2(22 + (i % 3) * 214, 92 + int(i / 3.0) * 208, 206, 196)
		var k := UI.knopf(p, "", r, liste[i][1], 20, liste[i][2])
		_bild(k, Rect2(Vector2.ZERO, r.size), _male_gestalten.bind(i, liste[i][0], a), i < 2 or i == 5)
		if i == 2:
			for z in 4:
				_muster(k, Rect2(28 + (z % 2) * 78, 14 + int(z / 2.0) * 66, 72, 60), "tapete", ["wolken", "punkte", "weltraum", "unterwasser"][z])


func _male_gestalten(c: Control, i: int, titel: String, a: Dictionary) -> void:
	var m := Vector2(103, 142)
	match i:
		0:
			Maler.wesen(c, m, 0.55, {"stufe": "gross", "form": "moppel", "farbe": 4, "zeit": uhr, "muster": MUSTER_BEISPIEL})
		1:
			var b := a.duplicate()
			b.merge({"zeit": uhr, "an": [{"kopf": "krone"}, {"kopf": "zauberhut"}, {"gesicht": "herzbrille", "kopf": "partyhut"}][int(uhr / 1.5) % 3]}, true)
			Maler.wesen(c, m, 0.5, b)
		2:
			for z in 4:
				c.draw_rect(Rect2(28 + (z % 2) * 78, 14 + int(z / 2.0) * 66, 72, 60).grow(3), Color.WHITE)
		3:
			c.draw_rect(Rect2(46, 18, 114, 114).grow(9), Color("e8a83a"))
			c.draw_texture_rect(Maler.pixelbild(MUSTER_BEISPIEL), Rect2(46, 18, 114, 114), false)
		4:
			c.draw_style_box(UI.kasten(Color.WHITE, 22, Maler.DUNKEL, 4), Rect2(20, 26, 166, 66))
			c.draw_colored_polygon(PackedVector2Array([Vector2(88, 89), Vector2(118, 89), Vector2(108, 114)]), Color.WHITE)
			c.draw_string(ThemeDB.fallback_font, Vector2(20, 68), "Alles Käse!", HORIZONTAL_ALIGNMENT_CENTER, 166, 24, Maler.DUNKEL)
		5:
			for z in 5:
				var o := Vector2(34 + z * 34, 100 - [0, 24, 46, 24, 58][z] + sin(uhr * 4.0 + z) * 5)
				Maler.scheibe(c, o, 13, Maler.FARBEN[z + 1])
				c.draw_line(o + Vector2(11, 0), o + Vector2(11, -40), Color.WHITE, 5, true)
	Maler.text(c, Vector2(103, 180), titel, 24, Color.WHITE, 202)


const MUSTER_BEISPIEL := "e..cccce.cccc.e...cccccccccccc...cccccccccccccc..cccccccccccccc..cccccccccccccc..cccccccccccccc..cccccccccccccc...cccccccccccc....cccccccccccc.....cccccccccc.......cccccccc.........cccccc...........cccc.......e......e......ee......e......e.......e......e.."


func fell_malen() -> void:
	var t: Dictionary = Leben.z["tier"]
	var p := _blatt("Euer Fell-Muster", 600, gestalten if t["ort"] == "da" else zu)
	var m := Malen.new(t["muster"], haus.aussehen())
	m.position = Vector2(20, 88)
	p.add_child(m)
	UI.knopf(p, "Fertig", Rect2(548, 516, 112, 58), PINK, 27, func():
		var bild: String = m.als_text()
		zu()
		haus.tue("muster", {"bild": bild}, func(a):
			if not a.has("fehler"):
				haus.sage("Guckt mal, wie schick ich bin!" if t["ort"] == "da" else "", 3.0)
				haus._funkeln(30)
				Spiel.ton("stern")))


func bilder() -> void:
	var p := _blatt("Bilder an der Wand", 380, gestalten)
	UI.schild(p, "Welchen Rahmen willst du bemalen?", Rect2(20, 82, 640, 40), 26)
	var da: Dictionary = Leben.z["bilder"]
	for i in 3:
		var b: Dictionary = da.get(str(i), {})
		var r := Rect2(30 + i * 212, 132, 196, 222)
		var k := UI.knopf(p, "", r, Color("5a3f98"), 20, _bild_malen.bind(i))
		_bild(k, Rect2(Vector2.ZERO, r.size), func(c):
			c.draw_rect(Rect2(28, 20, 140, 140).grow(9), [Color("e8a83a"), Color("5fb4e8"), Color("8fdc72")][i])
			c.draw_texture_rect(Maler.pixelbild(b.get("bild", "")), Rect2(28, 20, 140, 140), false)
			Maler.text(c, Vector2(98, 206), "von %s" % b["von"] if b.has("von") else "noch leer", 23, Color.WHITE, 190), false)


func _bild_malen(platz: int) -> void:
	var p := _blatt("Dein Bild", 600, bilder)
	var m := Malen.new(Leben.z["bilder"].get(str(platz), {}).get("bild", ""))
	m.position = Vector2(20, 88)
	p.add_child(m)
	UI.knopf(p, "Fertig", Rect2(548, 516, 112, 58), PINK, 27, func():
		var bild: String = m.als_text()
		zu()
		haus.tue("bild", {"platz": platz, "bild": bild}, func(a):
			if not a.has("fehler"):
				haus.sage("Oooh, Kunst!", 3.0)
				Spiel.ton("stern")))


# Anziehen und Zimmer einrichten: antippen kauft (mit Familien-Talern) und zieht an
func laden(platz: String) -> void:
	var p := _blatt("Anziehen" if platz in ["kopf", "gesicht", "hals"] else "Zimmer", 676, gestalten)
	name_blatt = "laden"
	var z: Dictionary = Leben.z
	_bild(p, Rect2(BREIT - 160, 20, 150, 50), func(c):
		Maler.taler(c, Vector2(30, 25), 19)
		Maler.text(c, Vector2(56, 35), str(int(Leben.z["taler"])), 31, GELB))
	var reiter: Array = LADEN.keys()
	for i in reiter.size():
		UI.knopf(p, LADEN[reiter[i]][0], Rect2(18 + i * 130, 86, 124, 54), PINK if reiter[i] == platz else LILA, 23, laden.bind(reiter[i]))
	var sachen: Dictionary = LADEN[platz][1]
	var namen: Array = sachen.keys()
	var kleidung := platz in ["kopf", "gesicht", "hals"]
	if kleidung:
		namen = [""] + namen
	var h := _hinweis(p, Rect2(20, 640, 640, 30))
	var hat: String = z["an"].get(platz, "")
	if hat.is_empty() and not kleidung:
		hat = namen[0]
	for i in namen.size():
		var was: String = namen[i]
		var preis: int = sachen.get(was, 0)
		var gehoert: bool = preis == 0 or was in z["besitz"]
		var r := Rect2(20 + (i % 4) * 161, 154 + int(i / 4.0) * 244, 154, 234)
		var k := UI.knopf(p, "", r, Color("3f9a5a") if was == hat else Color("5a3f98"), 20, func():
			if not gehoert and Leben.z["taler"] < preis:
				UI.beschrifte(h, "Dafür fehlen euch noch %d Taler. Kümmert euch gut!" % (preis - int(Leben.z["taler"])))
				Spiel.ton("frage")
				return
			haus.tue("anziehen", {"platz": platz, "was": was}, func(a):
				if a.has("fehler") or name_blatt != "laden":
					return
				Spiel.ton("kauf" if a["art"] == "gekauft" else "plopp")
				laden(platz)))
		_bild(k, Rect2(Vector2.ZERO, r.size), func(c):
			if kleidung:
				var a: Dictionary = haus.aussehen()
				a["an"] = a["an"].duplicate()
				a["an"][platz] = was
				a["zeit"] = uhr + i
				var s := 0.52 if platz != "hals" else 0.56
				Maler.wesen(c, Vector2(77, 178), s, a)
			else:
				c.draw_rect(Rect2(14, 16, 126, 150).grow(4), Color.WHITE)
			if was == hat:
				Maler.text(c, Vector2(77, 218), "hat es an" if kleidung and was != "" else ("ohne" if kleidung else "ist da"), 21, GELB, 150)
			elif gehoert:
				Maler.text(c, Vector2(77, 218), "ohne" if was.is_empty() else "gehört euch", 21, Color.WHITE, 150)
			else:
				Maler.taler(c, Vector2(48, 211), 14)
				Maler.text(c, Vector2(68, 220), str(preis), 26, GELB if Leben.z["taler"] >= preis else Color("ff9a8a")), kleidung)
		if not kleidung:
			_muster(k, Rect2(14, 16, 126, 150), platz, was)


# Ein Stück Tapete oder Boden zum Aussuchen
func _muster(eltern: Control, r: Rect2, platz: String, was: String) -> void:
	var m := _bild(eltern, r, func(c):
		if platz == "tapete":
			Zimmer.male_tapete(c, Rect2(Vector2.ZERO, r.size), was)
		else:
			Zimmer.male_boden(c, Rect2(Vector2.ZERO, r.size), was), false)
	m.clip_contents = true


func sprueche() -> void:
	var p := _blatt("Sätze beibringen", 676, gestalten)
	name_blatt = "sprueche"
	var name: String = Leben.z["tier"]["name"]
	UI.schild(p, "Was soll %s nachplappern? Eure besten Sprüche!" % name, Rect2(20, 78, 640, 36), 22)
	var f := _feld(p, Rect2(20, 120, 452, 72), "", "Satz schreiben", 46, 25)
	var alle: Array = Leben.z["sprueche"]
	UI.knopf(p, "Lernen!", Rect2(484, 122, 176, 66), PINK, 29, func():
		var text := f.text.strip_edges()
		if text.is_empty():
			return
		haus.tue("spruch", {"text": text}, func(a):
			if a.has("fehler"):
				return
			if a["art"] == "voll":
				f.text = ""
				f.placeholder_text = "Zwölf Sätze reichen, lösch erst einen!"
				return
			Spiel.ton("froh")
			haus.sage(text, 4.0)
			if name_blatt == "sprueche":
				sprueche()))
	if alle.is_empty():
		UI.schild(p, "Es kann noch keinen Satz von euch.\nDen ersten bringst du ihm bei!", Rect2(20, 300, 640, 100), 28)
	for i in alle.size():
		var s: Dictionary = alle[i]
		var spalte := i % 2
		var r := Rect2(20 + spalte * 324, 208 + int(i / 2.0) * 76, 316, 68)
		var kasten := Panel.new()
		kasten.add_theme_stylebox_override("panel", UI.kasten(Color("3a2468"), 16, Color(1, 1, 1, 0.3), 2))
		kasten.position = r.position
		kasten.size = r.size
		kasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(kasten)
		var l := UI.schild(kasten, s["text"], Rect2(10, 3, 252, 62), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size = Vector2(252, 62)
		UI.knopf(kasten, "x", Rect2(266, 10, 42, 44), Color("a04a6a"), 22, func():
			Leben.tue("spruch", {"weg": s["text"]}, func(_a):
				if name_blatt == "sprueche":
					sprueche()))


func lied() -> void:
	var p := _blatt("Euer Familienlied", 660, gestalten)
	UI.schild(p, "Tippt Töne an. Das singt es euch zur Begrüßung vor.", Rect2(20, 76, 640, 36), 23)
	var noten := []
	var alt: Array = Leben.z["lied"]
	for i in 12:
		noten.append(int(alt[i]) if i < alt.size() else -1)
	var stand := {"spielt": -1.0}
	var feld := _bild(p, Rect2(28, 122, 624, 400), func(c):
		if stand["spielt"] >= 0.0:
			var vorher := int(stand["spielt"] * 4.0)
			stand["spielt"] += get_process_delta_time()
			var s := int(stand["spielt"] * 4.0)
			if s != vorher and s < 12 and noten[s] >= 0:
				Spiel.ton("note", haus.tonhoehe(noten[s]))
			if s >= 12:
				stand["spielt"] = -1.0
		for x in 12:
			for y in 8:
				var r := Rect2(x * 52, y * 50, 48, 46)
				var an: bool = noten[x] == 7 - y
				var dran: bool = stand["spielt"] >= 0.0 and int(stand["spielt"] * 4.0) == x
				c.draw_style_box(UI.kasten(Maler.FARBEN[7 - y] if an else Color(1, 1, 1, 0.2 if dran else (0.13 if int(x / 4.0) % 2 == 0 else 0.07)), 12, Color.WHITE if an else Color(1, 1, 1, 0.15), 4 if an else 1), r))
	feld.mouse_filter = Control.MOUSE_FILTER_STOP
	feld.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			var x := clampi(int(e.position.x / 52.0), 0, 11)
			var y := 7 - clampi(int(e.position.y / 50.0), 0, 7)
			noten[x] = -1 if noten[x] == y else y
			if noten[x] >= 0:
				Spiel.ton("note", haus.tonhoehe(y)))
	var anhoeren := func():
		stand["spielt"] = 0.0
		if noten[0] >= 0:
			Spiel.ton("note", haus.tonhoehe(noten[0]))
	UI.knopf(p, "Anhören", Rect2(28, 552, 196, 84), BLAU, 32, anhoeren)
	UI.knopf(p, "Zufall", Rect2(240, 552, 170, 84), ORANGE, 32, func():
		var n := randi_range(1, 5)
		for i in 12:
			n = clampi(n + randi_range(-2, 2), 0, 7)
			noten[i] = n if i % 4 == 0 or randf() < 0.62 else -1
		noten[11] = 0
		anhoeren.call())
	UI.knopf(p, "Das ist unser Lied!", Rect2(426, 552, 226, 84), PINK, 23, func():
		zu()
		haus.tue("lied", {"noten": noten}, func(a):
			if not a.has("fehler"):
				haus.singe_lied()))


# =================================================================
#  TAGEBUCH, RANGLISTEN, FAMILIE
# =================================================================

func tagebuch(seite := 0) -> void:
	var p := _blatt("Tagebuch", 676)
	name_blatt = "tagebuch"
	for i in 4:
		UI.knopf(p, ["Was war los?", "Wer hilft mit?", "Bestenliste", "Älteste Tiere"][i], Rect2(16 + i * 163, 84, 158, 54), PINK if i == seite else LILA, 18, tagebuch.bind(i))
	match seite:
		0:
			var rolle := ScrollContainer.new()
			rolle.position = Vector2(20, 152)
			rolle.size = Vector2(640, 504)
			rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			p.add_child(rolle)
			var spalte := VBoxContainer.new()
			spalte.custom_minimum_size.x = 616
			spalte.add_theme_constant_override("separation", 7)
			spalte.mouse_filter = Control.MOUSE_FILTER_PASS
			rolle.add_child(spalte)
			for e in Leben.z["tagebuch"]:
				var l := Label.new()
				l.text = "%s%s\n%s" % [e["text"], "  (%d mal)" % e["mal"] if e.has("mal") else "", vor_wann(e["vor"])]
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size.x = 616
				l.add_theme_font_size_override("font_size", 23)
				var k := UI.kasten({"auszug": Color("9a4a3a"), "himmel": Color("3a3a7a"), "gewachsen": Color("3a8a5a"), "schluepfen": Color("3a8a5a"), "zurueck": Color("3a8a5a"), "krank": Color("9a4a3a"), "rekord": Color("9a7a1a"), "brief": Color("8a4a8a")}.get(e["art"], Color("3a2468")), 14, Color(1, 1, 1, 0.2), 2)
				k.set_content_margin_all(9)
				l.add_theme_stylebox_override("normal", k)
				l.mouse_filter = Control.MOUSE_FILTER_PASS
				spalte.add_child(l)
		1:
			var pflege: Array = Leben.z["pflege"]
			_liste(p, "Diese Woche", pflege.map(func(e): return {"name": e["name"], "wert": "%d" % e["punkte"], "klein": "insgesamt %d" % e["immer"]}))
			var freund: String = Leben.z["tier"]["freund"]
			if not freund.is_empty():
				UI.schild(p, "%s mag gerade %s am liebsten." % [Leben.z["tier"]["name"], freund], Rect2(20, 618, 640, 44), 25, Color("ff9ac0"))
		2:
			var platz := Control.new()
			platz.size = p.size
			platz.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(platz)
			var zeige := func(antwort: Dictionary):
				if not is_instance_valid(platz):
					return
				for k in platz.get_children():
					k.queue_free()
				var liste: Array = antwort.get("liste", [])
				var eintraege := liste.slice(0, 9).map(func(e): return {"name": e["name"], "wert": Bestenliste.zeige(e["punkte"]), "klein": e.get("datum", "").left(6)})
				_liste(platz, "Beste Pflege-Woche aller Zeiten", eintraege, antwort.get("fehler", "Noch niemand."))
			_liste(platz, "Beste Pflege-Woche aller Zeiten", [], "Moment ...")
			Bestenliste.hole()
			Bestenliste.neu.connect(zeige, CONNECT_ONE_SHOT)
		3:
			var platz := Control.new()
			platz.size = p.size
			platz.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(platz)
			_liste(platz, "Aus allen Familien", [], "Moment ...")
			Leben.tue("liste", {}, func(a):
				if not is_instance_valid(platz) or a.has("fehler"):
					return
				for k in platz.get_children():
					k.queue_free()
				var alle: Array = Leben.z.get("aelteste", [])
				_liste(platz, "Aus allen Familien", alle.slice(0, 9).map(func(e): return {"name": e["name"], "tier": e, "wert": "%s Tage" % str(snappedf(e["tage"], 0.1)).replace(".", ","), "klein": "" if e["lebt"] else "ein Stern"})))


func _liste(p: Control, titel: String, eintraege: Array, leer := "Noch niemand.") -> void:
	_bild(p, Rect2(20, 150, 640, 500), func(c):
		Maler.text(c, Vector2(320, 34), titel, 28, GELB, 640)
		if eintraege.is_empty():
			Maler.text(c, Vector2(320, 200), leer, 27, Color.WHITE, 640)
		for i in mini(eintraege.size(), 9):
			var e: Dictionary = eintraege[i]
			var y := 52.0 + i * 47.0
			var ich: bool = e["name"].to_lower() == Spiel.mein_name.to_lower()
			c.draw_style_box(UI.kasten(PINK if ich and not e.has("tier") else Color(1, 1, 1, 0.1), 13, Color(1, 1, 1, 0.25), 2), Rect2(0, y, 640, 42))
			if i < 3:
				Maler.scheibe(c, Vector2(26, y + 21), 16, [Color("ffd21f"), Color("dfe7f5"), Color("f0a060")][i])
				c.draw_string(ThemeDB.fallback_font, Vector2(6, y + 29), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 21, Color("4a2600"))
			else:
				Maler.text(c, Vector2(26, y + 29), "%d." % (i + 1), 21, Color.WHITE, 60)
			var x := 58.0
			if e.has("tier"):
				var a: Dictionary = e["tier"].duplicate()
				a["zeit"] = uhr + i
				Maler.wesen(c, Vector2(80, y + 40), 0.17, a)
				x = 112.0
			Maler.text(c, Vector2(x, y + 30), e["name"], 25)
			Maler.text(c, Vector2(410, y + 28), e["klein"], 19, Color(1, 1, 1, 0.7), 170)
			Maler.text(c, Vector2(562, y + 31), e["wert"], 26, Color("9dff8a") if not ich or e.has("tier") else Color.WHITE, 150))


static func vor_wann(sekunden: float) -> String:
	if sekunden < 90.0:
		return "gerade eben"
	if sekunden < 5400.0:
		return "vor %d Minuten" % int(sekunden / 60.0)
	if sekunden < 86400.0:
		return "vor %d Stunden" % int(round(sekunden / 3600.0))
	return "gestern" if sekunden < 172800.0 else "vor %d Tagen" % int(sekunden / 86400.0)


func familie() -> void:
	var p := _blatt("Familie %s" % Leben.z["familie"] if not Leben.z["familie"].is_empty() else "Unsere Familie", 660)
	UI.schild(p, "Euer Code", Rect2(24, 84, 190, 70), 30)
	UI.schild(p, Leben.code, Rect2(204, 78, 230, 82), 70, GELB)
	var info := UI.schild(p, "Damit kommen die anderen zu eurem Tier.", Rect2(20, 158, 640, 34), 22)
	UI.knopf(p, "Einladen", Rect2(452, 88, 204, 66), ORANGE, 30, func(): UI.beschrifte(info, _einladen()))
	var da: bool = Leben.z["tier"]["ort"] == "da"
	var liste := [["Urlaub: Oma passt auf", GRUEN, urlaub if da else func(): UI.beschrifte(info, "Dafür muss es erst zu Hause sein.")], ["Namen ändern", LILA, familienname], ["Ich heiße %s" % Spiel.mein_name, LILA, name_fragen.bind(familie)],
		["So geht's", BLAU, erklaerung.bind(0, familie)], ["Musik", Color("8a6a9a"), func(): pass], ["Töne", Color("8a6a9a"), func(): pass], ["Unsere Sterne", Color("4a4a9a"), sterne], ["Anderes Tier", Color("8a6a9a"), anderes_tier]]
	for i in liste.size():
		var k := UI.knopf(p, liste[i][0], Rect2(24 + (i % 2) * 322, 210 + int(i / 2.0) * 108, 310, 94), liste[i][1], 26, liste[i][2])
		if i in [4, 5]:
			var zeig := func(): UI.beschrifte(k, ("Musik ist " + ("an" if Spiel.musik_an else "aus")) if i == 4 else ("Töne sind " + ("an" if Spiel.toene_an else "aus")))
			k.pressed.connect(func():
				if i == 4:
					Spiel.setze_musik(not Spiel.musik_an)
				else:
					Spiel.setze_toene(not Spiel.toene_an)
				zeig.call())
			zeig.call()


func _einladen() -> String:
	if not OS.has_feature("web"):
		return "Das geht nur im Browser."
	var name: String = Leben.z["tier"]["name"]
	var wie := str(JavaScriptBridge.eval("""(function(){
		var link = location.origin + location.pathname + '?tier=%s';
		if (navigator.share) { navigator.share({title:'Familien-Tier', text:%s, url:link}).catch(function(){}); return 'teilen'; }
		if (navigator.clipboard) { navigator.clipboard.writeText(link).catch(function(){}); return 'kopiert'; }
		return ''; })()""" % [Leben.code, JSON.stringify("Hilf mit bei %s!" % name)]))
	return "Link kopiert! Schick ihn deiner Familie." if wie == "kopiert" else "Oder sagt ihnen einfach den Code."


func urlaub() -> void:
	var p := _blatt("Ab in den Urlaub?", 420, familie)
	var tage := [7]
	UI.schild(p, "Dann passt Oma auf, und es fehlt ihm an nichts.\nWie viele Tage seid ihr weg?", Rect2(20, 84, 640, 74), 26)
	var zahl := UI.schild(p, "7", Rect2(260, 166, 160, 110), 84, GELB)
	var um := func(d: int):
		tage[0] = clampi(tage[0] + d, 1, 21)
		zahl.text = str(tage[0])
	UI.knopf(p, "-", Rect2(130, 176, 116, 92), LILA, 58, um.bind(-1))
	UI.knopf(p, "+", Rect2(434, 176, 116, 92), LILA, 52, um.bind(1))
	UI.knopf(p, "Zu Oma bringen", Rect2(150, 306, 380, 88), GRUEN, 36, func():
		zu()
		Leben.tue("urlaub", {"tage": tage[0]}, func(a):
			if a["art"] == "urlaub":
				haus.sage("Juhu, Oma! Da gibt's immer Kuchen!", 4.0)
				Spiel.ton("froh")))


func familienname() -> void:
	var p := _blatt("Namen ändern", 500, familie)
	UI.schild(p, "So heißt euer Tier", Rect2(90, 88, 500, 40), 26)
	var n := _feld(p, Rect2(90, 130, 500, 82), Leben.z["tier"]["name"], "Name", 12, 40)
	UI.schild(p, "So heißt eure Familie", Rect2(90, 226, 500, 40), 26)
	var f := _feld(p, Rect2(90, 268, 500, 82), Leben.z["familie"], "Familie ...", 16, 36)
	UI.knopf(p, "Fertig", Rect2(200, 384, 280, 88), PINK, 40, func():
		var alt: String = Leben.z["tier"]["name"]
		var neu := n.text.strip_edges()
		Leben.tue("familie", {"familie": f.text.strip_edges(), "tiername": neu}, func(a):
			if a.has("fehler") or neu.is_empty() or neu == alt:
				familie()
				return
			zu()
			haus.sage("Ich heiße jetzt %s? Schön!" % neu, 4.0)
			Spiel.ton("froh")))


func sterne() -> void:
	var ahnen: Array = Leben.z["ahnen"]
	var p := _blatt("Unsere Sterne", 520, familie)
	if ahnen.is_empty():
		UI.schild(p, "Hier stehen einmal die Tiere, die ihr früher hattet.\nZum Glück ist noch keins gestorben!", Rect2(20, 180, 640, 110), 28)
	for i in mini(ahnen.size(), 6):
		var a: Dictionary = ahnen[i]
		_bild(p, Rect2(26 + (i % 3) * 212, 90 + int(i / 3.0) * 210, 200, 204), func(c):
			c.draw_style_box(UI.kasten(Color("20204a"), 22, Color(1, 1, 1, 0.4), 3), Rect2(0, 0, 200, 204))
			var b := a.duplicate()
			b["zeit"] = uhr + i
			Maler.wesen(c, Vector2(100, 140), 0.45, b)
			Maler.text(c, Vector2(100, 170), a["name"], 25, GELB, 196)
			Maler.text(c, Vector2(100, 194), "%d Tage" % maxi(int(a["tage"]), 1), 19, Color.WHITE, 196))


func anderes_tier() -> void:
	var p := _blatt("Anderes Tier?", 400, familie)
	UI.schild(p, "%s lebt weiter und bleibt auf diesem Gerät gespeichert.\nDu kommst jederzeit mit einem Tippen zurück." % Leben.z["tier"]["name"], Rect2(20, 96, 640, 100), 27)
	UI.knopf(p, "Hierbleiben", Rect2(60, 250, 270, 96), GRUEN, 34, familie)
	UI.knopf(p, "Ja, wechseln", Rect2(350, 250, 270, 96), Color("8a6a9a"), 34, func():
		Leben.gewechselt = true
		Leben.merke("")
		haus._erneuere()
		start()
		Leben.frage_meine(haus._kennt_mich))
