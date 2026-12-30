extends Node2D
# ZU HAUSE BEIM FAMILIEN-TIER: Hier sieht man es, streichelt, füttert, badet und bringt es ins Bett.
# Was wirklich passiert, entscheidet der Server (web/tier.py). Hier wird es nur schön gezeigt.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Kino := preload("res://kino.gd")
const Zimmer := preload("res://zimmer.gd")
const Leute := preload("res://leute.gd")
const Blaetter := preload("res://blaetter.gd")
const Minispiel := {"fangen": preload("res://spiel_fangen.gd"), "huepfen": preload("res://spiel_huepfen.gd"), "singen": preload("res://spiel_singen.gd")}

# ================================================================
#  HIER DARFST DU AUSPROBIEREN! Was es so vor sich hin plappert
# ================================================================
const PLAPPERN := {
	"hunger": ["Mein Bauch brummt!", "Gibt's bald was?", "Ich könnte ein Sofa essen.", "Hunger! Hunger! Hunger!"],
	"schmutzig": ["Ich muffel ein bisschen.", "Wer hat hier so gestunken? Ich.", "Baden? Vielleicht?"],
	"langweilig": ["Spielst du mit mir?", "Mir ist sooo langweilig.", "Ich zähle schon Staubkörner."],
	"muede": ["*gääähn*", "Nur noch fünf Minuten ...", "Meine Augen fallen zu."],
	"haufen": ["Das war ich nicht.", "Da liegt was. Keine Ahnung, von wem.", "Oh. Schon wieder."],
	"krank": ["Mir ist gar nicht gut ...", "Hatschi!", "Hast du Medizin?"],
	"froh": ["Schön, dass du da bist!", "Hihi!", "Ich hab dich lieb.", "Heute ist ein guter Tag.", "Guck mal, was ich kann!", "Was machen wir jetzt?"],
	"garten": ["Pfff.", "Ich red nicht mit euch.", "Hier gibt's wenigstens Käfer.", "Ich komm nie wieder. Vielleicht."],
}
# ================================================================

var uhr := 0.0
var ort := ""                # "start", "ei", "da", "oma", "garten", "himmel"
var hinter: Node2D
var figuren: Node2D
var hud: Control
var knoepfe: Control
var blaetter                 # alle Menü-Blätter, siehe blaetter.gd
var oben: CanvasLayer        # Minispiele und Feiern
var wand: SubViewport
var wand_name := ""
var knopf_name := ""

# Das Tier auf dem Bildschirm
var px := 0.0                # wo es steht (0 = Mitte)
var ziel := 0.0
var wander_uhr := 3.0
var huepf := 0.0             # Höhe in der Luft
var schwung := 0.0
var stauch := 1.0
var neig := 0.0
var gesicht := ""            # gerade ein besonderes Gesicht ...
var gesicht_uhr := 0.0       # ... so lange noch
var blick := Vector2.ZERO
var im_bett := 0.0           # 0 = steht im Zimmer, 1 = liegt im Körbchen

var blase := ""              # Sprechblase
var blase_uhr := 0.0
var plapper_uhr := 5.0
var teilchen := []
var meldungen := []          # was die anderen tun: [{"text", "uhr"}]
var fliegt := {}             # Essen im Flug
var baden := false
var schaum := 0.0
var gestreichelt := 0.0
var kuschel_pause := 0.0
var ei_warm := 0.0
var ei_uhr := 0.0
var ei_ruhe := 9.0            # so lange hat niemand mehr gerieben (dann zeigt eine Hand, wie es geht)
var finger := Vector2(-1000, -1000)
var gedrueckt := false
var weg := 0.0               # wie weit der Finger seit dem Antippen gewandert ist
var gegruesst := false
var weggeputzt := {}         # Haufen, die ich schon angetippt habe


func _ready() -> void:
	hinter = Node2D.new()
	hinter.draw.connect(func():
		if wand != null:
			hinter.draw_texture_rect(wand.get_texture(), Rect2(Vector2.ZERO, _g()), false))
	add_child(hinter)
	figuren = Node2D.new()
	figuren.draw.connect(_male_figuren)
	add_child(figuren)
	var ebene := CanvasLayer.new()
	add_child(ebene)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_male_hud)
	ebene.add_child(hud)
	knoepfe = Control.new()
	knoepfe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(knoepfe)
	oben = CanvasLayer.new()
	oben.layer = 2
	add_child(oben)
	blaetter = Blaetter.new()
	blaetter.haus = self
	var ganz_oben := CanvasLayer.new()
	ganz_oben.layer = 3
	add_child(ganz_oben)
	ganz_oben.add_child(blaetter)
	get_viewport().size_changed.connect(func():
		knopf_name = ""
		_erneuere())
	Leben.neu.connect(_neu)
	Leben.ereignis.connect(_andere)
	Leben.fehler.connect(func(text):
		melde(text)
		if text.begins_with("Diesen Code") and ort == "start" and not blaetter.offen():   # das Tier gibt es nicht mehr
			Leben.merke("")
			blaetter.start()
			Leben.frage_meine(_kennt_mich))
	Leben.schau = true
	_erneuere()
	if not Spiel.name_fest:
		blaetter.name_fragen()
	elif Leben.code.is_empty():
		blaetter.start()
		Leben.frage_meine(_kennt_mich)


# Kennt das Gerät genau ein Tier, geht es gleich dorthin. Bei mehreren (oder nach "Anderes Tier") stehen sie zur Auswahl
func _kennt_mich() -> void:
	if Leben.code.is_empty() and blaetter.name_blatt == "start" and not Leben.meine.is_empty():
		if Leben.meine.size() == 1 and not Leben.gewechselt:
			Leben.merke(Leben.meine[0]["code"])
			blaetter.zu()
			Leben.tue("schau")
		else:
			blaetter.start()


func _g() -> Vector2:
	return get_viewport_rect().size


func hochkant() -> bool:
	return _g().y > _g().x


func boden() -> float:
	return _g().y * (0.55 if hochkant() else 0.6)


func _t() -> Dictionary:
	return Leben.z.get("tier", {})


# =================================================================
#  NEUES VOM SERVER
# =================================================================

func _neu(_antwort: Dictionary) -> void:
	_erneuere()
	if ort in ["da", "garten", "himmel"] and not _t().is_empty():
		_pruefe_grosses()


func _erneuere() -> void:
	var t := _t()
	var vorher := ort
	if Leben.code.is_empty() or t.is_empty():
		ort = "start"
	else:
		ort = "oma" if t["urlaub"] > 0.0 else t["ort"]
	if ort != vorher:
		baden = false
		schaum = 0.0
		px = 0.0
		ziel = 0.0
		blase_uhr = 0.0
		Spiel.musik("musik_garten" if ort in ["garten", "himmel"] else "musik_haus")
	_baue_wand()
	_baue_knoepfe()


# Der Hintergrund wird nur neu gemalt, wenn sich etwas geändert hat (oder eine Viertelstunde vergangen ist)
func _baue_wand() -> void:
	var g := _g()
	var an: Dictionary = Leben.z.get("an", {})
	var bilder: Dictionary = Leben.z.get("bilder", {})
	var stunde: float = snappedf(Leben.z.get("stunde", 14.0), 0.25)
	var name := str([ort, g, stunde, an.get("tapete", ""), an.get("boden", ""), hash(bilder)])
	if name == wand_name:
		return
	wand_name = name
	var b := boden()
	var jetzt := ort
	var fein := clampf(get_window().size.y / g.y, 1.0, 2.0)
	var neue := Kino.leinwand(self, g, fein, _male_wand.bind(jetzt, g, b, stunde, an.duplicate(), bilder.duplicate()))
	for i in 3:
		await get_tree().process_frame
	if not is_instance_valid(neue):
		return
	if name != wand_name:   # inzwischen kam schon etwas Neueres
		neue.queue_free()
		return
	if wand != null:
		wand.queue_free()
	wand = neue
	hinter.queue_redraw()


func _male_wand(c: Node2D, wo: String, g: Vector2, b: float, stunde: float, an: Dictionary, bilder: Dictionary) -> void:
	match wo:
		"start":
			Zimmer.garten(c, g, b, 14.0, false)
		"ei":
			Zimmer.garten(c, g, b, stunde, false)
		"garten":
			Zimmer.garten(c, g, b, stunde, true)
		"himmel":
			Zimmer.sternenhimmel(c, g)
		"oma":
			Zimmer.bei_oma(c, g, b, stunde)
		_:
			Zimmer.zimmer(c, g, b, stunde, an.get("tapete", ""), an.get("boden", ""), bilder)


# Etwas Großes ist passiert, seit ich zuletzt da war: gewachsen, ausgezogen, zurück, gestorben
func _pruefe_grosses() -> void:
	var t := _t()
	var jetzt := "%s/%s/%s" % [t["ort"], t["stufe"], t["form"]]
	var alt: String = Spiel.gesehen.get(Leben.code, "")
	if alt == jetzt or blaetter.offen() or oben.get_child_count() > 0:
		return
	Spiel.gesehen[Leben.code] = jetzt
	Spiel.speichere()
	var name: String = t["name"]
	if t["ort"] == "garten":
		blaetter.abschiedsbrief()
	elif t["ort"] == "himmel":
		blaetter.himmel_text()
	elif alt.begins_with("garten"):
		_feier("%s ist wieder da!" % name, "Alles vergeben und vergessen. Fast alles.")
	elif alt.is_empty() or alt.begins_with("ei") or alt.begins_with("himmel"):
		if t["stufe"] == "baby":
			_feier("%s ist geschlüpft!" % name, "Willkommen in der Familie!")
	elif alt.split("/")[1] != t["stufe"]:
		match t["stufe"]:
			"kind":
				_feier("%s ist jetzt ein Kind!" % name, "Es kann laufen und stellt viele Fragen.")
			"teenie":
				_feier("%s ist jetzt ein Teenager!" % name, "Es findet jetzt manches peinlich.")
			"gross":
				_feier("%s ist %s!" % [name, Maler.FORM_NAMEN.get(t["form"], "groß")], Maler.FORM_TEXTE.get(t["form"], ""))


# Die anderen Familienmitglieder machen gerade etwas
func _andere(e: Dictionary) -> void:
	var wer: String = e["wer"]
	var name: String = _t().get("name", "")
	match e["art"]:
		"fuettern":
			melde("%s füttert: %s" % [wer, Maler.ESSEN_NAMEN.get(e.get("was", ""), "")])
			_iss(e.get("was", "keks"), e.get("wie", "lecker"))
		"kuscheln":
			melde("%s kuschelt mit %s" % [wer, name])
			zeige_gesicht("jubel", 1.5)
			_herzen(5)
		"putzen":
			melde("%s macht sauber" % wer)
		"waschen":
			melde("%s badet %s" % [wer, name])
			_funkeln(20)
		"licht":
			melde("%s macht das Licht %s" % [wer, "an" if e.get("an", true) else "aus"])
			Spiel.ton("licht")
		"medizin":
			melde("%s gibt Medizin" % wer)
		"spielen":
			melde("%s hat mit %s gespielt" % [wer, name])
		"waermen":
			melde("%s wärmt das Ei" % wer)
			neig = 0.12
		"entschuldigen":
			melde("%s entschuldigt sich" % wer)
			_herzen(4)
		"spruch":
			sage(e.get("text", ""), 4.0)
		"anziehen", "muster":
			melde("%s hat %s schick gemacht" % [wer, name])
			_funkeln(16)
		"name":
			melde("%s hat es umbenannt: %s" % [wer, e.get("text", "")])
		"zimmer":
			melde("%s hat ein Bild aufgehängt" % wer)
		"lied":
			melde("%s hat ein neues Lied komponiert" % wer)
			singe_lied()


# =================================================================
#  KNÖPFE
# =================================================================

func _baue_knoepfe() -> void:
	var t := _t()
	var name := str([ort, hochkant(), _g(), t.get("krank", false), t.get("licht", true), t.get("schlaeft", false), baden])
	if name == knopf_name:
		return
	knopf_name = name
	for k in knoepfe.get_children():
		k.queue_free()
	var liste := []
	match ort:
		"da":
			if baden:
				liste = [["Fertig gebadet", Color("38b449"), "herz", func(): _bade_ende()]]
			else:
				liste = [["Füttern", Color("f28a1c"), "essen", blaetter.essen.bind("fuettern")], ["Spielen", Color("ff4f79"), "ball", blaetter.spiele],
					["Baden", Color("2f9fe0"), "seife", _bade_los], ["Licht an" if not t["licht"] else ("Licht aus" if t["schlaeft"] else "Schlafen"), Color("5a4fd0"), "mond" if t["licht"] else "lampe", _licht]]
				if t["krank"]:
					liste.append(["Medizin", Color("e8404f"), "medizin", _medizin])
				liste += [["Gestalten", Color("a050d8"), "pinsel", blaetter.gestalten], ["Tagebuch", Color("8a6a4a"), "buch", blaetter.tagebuch], ["Familie", Color("38a06a"), "leute", blaetter.familie]]
		"ei":
			liste = [["Wärmen", Color("ff6a3a"), "herz", _waerme_knopf], ["Ei bemalen", Color("a050d8"), "pinsel", blaetter.fell_malen], ["Familie", Color("38a06a"), "leute", blaetter.familie]]
		"garten":
			liste = [["Entschuldigen", Color("ff4f79"), "herz", blaetter.entschuldigen], ["Tagebuch", Color("8a6a4a"), "buch", blaetter.tagebuch], ["Familie", Color("38a06a"), "leute", blaetter.familie]]
		"oma":
			liste = [["Abholen", Color("ff4f79"), "herz", func(): Leben.tue("urlaub", {"tage": 0})], ["Tagebuch", Color("8a6a4a"), "buch", blaetter.tagebuch], ["Familie", Color("38a06a"), "leute", blaetter.familie]]
		"himmel":
			liste = [["Neues Ei", Color("ff4f79"), "ei", blaetter.neues_ei], ["Tagebuch", Color("8a6a4a"), "buch", blaetter.tagebuch], ["Familie", Color("38a06a"), "leute", blaetter.familie]]
	var g := _g()
	var hoch := hochkant()
	var pro_reihe := (4 if liste.size() > 3 else 3) if hoch else 8
	var b := minf((g.x - 24.0) / pro_reihe if hoch else minf((g.x - 24.0) / liste.size(), 190.0) if not liste.is_empty() else 100.0, 260.0)
	var h := 128.0 if hoch else 100.0
	var reihen := ceili(liste.size() / float(pro_reihe))
	for i in liste.size():
		var reihe := int(i / float(pro_reihe))
		var in_reihe := mini(pro_reihe, liste.size() - reihe * pro_reihe)
		var o := Vector2(g.x / 2.0 + (i % pro_reihe - in_reihe / 2.0) * b, g.y - (reihen - reihe) * (h + 12.0) - (46.0 if hoch else 8.0))
		var l: Array = liste[i]
		var k := UI.knopf(knoepfe, "", Rect2(o + Vector2(5, 0), Vector2(b - 10, h)), l[1], 20, l[3])
		var bild := Control.new()
		bild.size = Vector2(b - 10, h)
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bild.draw.connect(func():
			_symbol(bild, l[2], Vector2((b - 10) / 2.0, h * 0.4), h / 128.0)
			Maler.text(bild, Vector2((b - 10) / 2.0, h - 15), l[0], 23, Color.WHITE, b - 8))
		k.add_child(bild)
	if OS.has_feature("web") or "--touch" in OS.get_cmdline_user_args():
		UI.knopf(knoepfe, "Alle\nSpiele", Rect2(g.x - 104, 14, 90, 70), Color("6a5ad0"), 21, func():
			if OS.has_feature("web"):
				JavaScriptBridge.eval("location.href = '/'"))


func _symbol(c: CanvasItem, was: String, m: Vector2, s: float) -> void:
	match was:
		"essen":
			Maler.essen(c, "apfel", m, s * 0.95)
		"ball":
			Maler.ovalflaeche(c, m, Vector2(30, 30) * s, Color("ffd21f"), 3 * s)
			Maler.bogen(c, m, Vector2(12, 29) * s, -PI / 2.0, PI / 2.0, Color("e8404f"), 6 * s)
			Maler.bogen(c, m, Vector2(12, 29) * s, PI / 2.0, PI * 1.5, Color("e8404f"), 6 * s)
		"seife":
			for e in [[-16, 6, 19], [15, 9, 16], [2, -13, 21]]:
				Maler.scheibe(c, m + Vector2(e[0], e[1]) * s, e[2] * s, Color(1, 1, 1, 0.92))
				Maler.scheibe(c, m + Vector2(e[0], e[1]) * s, (e[2] - 4) * s, Color("bfe8ff"))
				Maler.scheibe(c, m + Vector2(e[0] - e[2] * 0.3, e[1] - e[2] * 0.35) * s, 4 * s, Color.WHITE)
		"mond":
			Maler.scheibe(c, m, 29 * s, Color("ffe45c"))
			Maler.scheibe(c, m + Vector2(13, -7) * s, 25 * s, Color("5a4fd0"))
			Maler.stern(c, m + Vector2(17, -8) * s, 9 * s, Color.WHITE)
		"lampe":
			Maler.weich(c, m, Vector2(54, 54) * s, Color(1, 1, 0.6, 0.7))
			Maler.scheibe(c, m - Vector2(0, 5) * s, 24 * s, Color("ffe45c"))
			c.draw_rect(Rect2(m + Vector2(-10, 15) * s, Vector2(20, 14) * s), Color("b0b8c8"))
		"medizin":
			c.draw_rect(Rect2(m - Vector2(26, 26) * s, Vector2(52, 52) * s), Color.WHITE)
			c.draw_rect(Rect2(m - Vector2(7, 19) * s, Vector2(14, 38) * s), Color("e8404f"))
			c.draw_rect(Rect2(m - Vector2(19, 7) * s, Vector2(38, 14) * s), Color("e8404f"))
		"pinsel":
			c.draw_line(m + Vector2(24, -26) * s, m + Vector2(-4, 4) * s, Color("ffd8a0"), 11 * s, true)
			c.draw_line(m + Vector2(0, 0) * s, m + Vector2(-9, 9) * s, Color("c8d0e0"), 14 * s, true)
			Maler.ovalflaeche(c, m + Vector2(-17, 17) * s, Vector2(12, 12) * s, Color("ff6fc0"), 2.5 * s)
		"buch":
			for d: float in [-1.0, 1.0]:
				Maler.form(c, PackedVector2Array([m + Vector2(0, -18) * s, m + Vector2(d * 32, -24) * s, m + Vector2(d * 32, 20) * s, m + Vector2(0, 26) * s]), Color("fff6e0"), 3 * s)
				for i in 3:
					c.draw_line(m + Vector2(d * 7, -9 + i * 11) * s, m + Vector2(d * 25, -13 + i * 11) * s, Color("b89a78"), 3 * s, true)
		"leute":
			for e in [[-19, 4, 0.85, Color("ffd8a0")], [19, 4, 0.85, Color("c98c5e")], [0, 0, 1.0, Color("ffe8c8")]]:
				var o: Vector2 = m + Vector2(e[0], e[1]) * s
				Maler.ovalflaeche(c, o + Vector2(0, 20) * s * e[2], Vector2(19, 15) * s * e[2], [Color("ff8fa8"), Color("6fb4ff"), Color("ffd21f")][int(e[0] / 19.0) + 1], 2.4 * s)
				Maler.ovalflaeche(c, o - Vector2(0, 9) * s * e[2], Vector2(14, 15) * s * e[2], e[3], 2.4 * s)
		"ei":
			Maler.ei(c, m + Vector2(0, 30) * s, 0.31 * s, {"farbe": 2})
		_:
			Maler.herz(c, m, 28 * s, Color.WHITE)


# =================================================================
#  TUN
# =================================================================

# Eine Tat an den Server melden und zeigen, was es gebracht hat
func tue(was: String, daten := {}, danach := Callable()) -> void:
	Leben.tue(was, daten, func(a: Dictionary):
		if a.has("fehler"):
			melde(a["fehler"])
		var p := int(a.get("punkte", 0))
		if p > 0:
			_teil(_tier_ort() - Vector2(0, 230), Vector2(0, -60), Color("ffd21f"), 26, 1.8, "taler", "+%d" % p)
		match a.get("art", ""):
			"schlaeft":
				sage("Zzz ... *schnarch*", 2.5)
			"weg":
				melde("Es ist gerade nicht da.")
		if danach.is_valid():
			danach.call(a))


func fuettere(was: String) -> void:
	tue("fuettern", {"was": was}, func(a):
		if a["art"] == "platzt":
			zeige_gesicht("sauer", 2.0)
			sage(["Ich platze gleich!", "Nix geht mehr rein.", "Uff. Später."].pick_random(), 2.5)
			Spiel.ton("grummel")
		elif a["art"] in ["lecker", "liebling", "baeh"]:
			_iss(was, a["art"]))


func _iss(was: String, wie: String) -> void:
	fliegt = {"was": was, "wie": wie, "uhr": 0.0, "von": Vector2(_g().x / 2.0, _g().y - 80.0), "bissen": 0}
	ziel = px
	wander_uhr = 5.0


func _medizin() -> void:
	tue("medizin", {}, func(a):
		if a["art"] in ["medizin", "geheilt"]:
			zeige_gesicht("sauer", 1.2)
			Spiel.ton("baeh")
			sage("Bäääh! Bitter!" if a["art"] == "medizin" else "Bäh ... oh! Mir geht's viel besser!", 3.0)
			if a["art"] == "geheilt":
				_funkeln(30)
				Spiel.ton("jubel"))


func _licht() -> void:
	var an: bool = not _t()["licht"]
	Spiel.ton("licht")
	Leben.z["tier"]["licht"] = an
	_baue_knoepfe()
	tue("licht", {"an": an}, _licht_antwort)


func _licht_antwort(a: Dictionary) -> void:
	match a.get("art", ""):
		"nicht_muede":
			zeige_gesicht("staunt", 1.5)
			sage("Ich bin doch gar nicht müde!", 3.0)
			Spiel.ton("kicher")
		"nickerchen":
			sage("Gääähn. Nur ein kleines Nickerchen ...", 3.0)
			Spiel.ton("gaehn")
		"wach":
			sage("Bin wieder wach!", 2.5)
			Spiel.ton("froh")
		_:
			if a.get("punkte", 0) > 0:
				sage("Gute Nacht, %s." % Spiel.mein_name, 3.0)
				Spiel.ton("gaehn")


func _bade_los() -> void:
	if _t()["schlaeft"]:
		sage("Zzz ...", 2.0)
		return
	baden = true
	schaum = 0.0
	ziel = 0.0
	sage("Wasser marsch! Reib mich mit dem Schwamm ab.", 4.0)
	_baue_knoepfe()


func _bade_ende() -> void:
	baden = false
	if schaum > 0.35:
		Spiel.ton("wisch")
		zeige_gesicht("jubel", 2.0)
		sage("Blitzblank!", 2.5)
		_funkeln(40)
		tue("waschen")
	schaum = 0.0
	_baue_knoepfe()


func spiele(welches: String) -> void:
	var t := _t()
	if t["schlaeft"] or t["energie"] < 8.0:
		sage("Zu müde ...", 2.5)
		zeige_gesicht("muede", 2.5)
		return
	_minispiel(welches, func(punkte: int):
		tue("gespielt", {"spiel": welches, "punkte": punkte}, func(a):
			if a.has("fehler"):
				return
			zeige_gesicht("jubel", 3.0)
			var alt = a.get("vorher")
			if a.get("rekord", false):
				_feier("Neuer Familien-Rekord!", "%d Punkte%s" % [punkte, ". Bisher: %d von %s" % [alt["punkte"], alt["name"]] if alt != null else ""])
			else:
				sage(["Nochmal! Nochmal!", "Das war lustig!", "Puh, bin ich aus der Puste."].pick_random(), 3.0)))


func entschuldige_mit_lied() -> void:
	_minispiel("singen", func(punkte: int):
		entschuldige({"wie": "lied", "gut": minf(punkte / 4.0, 1.0)}))


func entschuldige(daten: Dictionary) -> void:
	tue("entschuldigen", daten, _entschuldigt)


func _entschuldigt(a: Dictionary) -> void:
	match a["art"]:
		"zurueck":
			pass   # das große Fest kommt über _pruefe_grosses()
		"geruehrt":
			sage(["Hm. Das war ... ganz nett.", "*schnief* Wirklich?", "Na gut, red weiter."].pick_random(), 3.5)
			_herzen(8)
			Spiel.ton("frage")
		"schon":
			sage("Das hatten wir schon. Fällt dir noch was anderes ein?", 3.5)
			Spiel.ton("grummel")
		"naja":
			sage(["Das kannst du besser.", "Pfff. Na ja.", "War das alles?"].pick_random(), 3.5)
			Spiel.ton("grummel")


func _minispiel(welches: String, danach: Callable) -> void:
	var s = Minispiel[welches].new()
	s.tier = aussehen()
	s.rekord = Leben.z.get("rekorde", {}).get(welches, {})
	s.lied = Leben.z.get("lied", [])
	oben.add_child(s)
	Spiel.musik("musik_spiel")
	s.fertig.connect(func(punkte: int):
		s.queue_free()
		Spiel.musik("musik_garten" if ort == "garten" else "musik_haus")
		if punkte >= 0:
			danach.call(punkte))


# =================================================================
#  ZEIGEN
# =================================================================

func aussehen() -> Dictionary:
	var t := _t()
	return {"stufe": t.get("stufe", "kind"), "form": t.get("form", ""), "farbe": t.get("farbe", 0), "muster": t.get("muster", ""), "an": Leben.z.get("an", {})}


func zeige_gesicht(was: String, dauer: float) -> void:
	gesicht = was
	gesicht_uhr = dauer


func sage(text: String, dauer := 3.0) -> void:
	blase = text
	blase_uhr = dauer
	plapper_uhr = maxf(plapper_uhr, dauer + 5.0)


func melde(text: String) -> void:
	if not meldungen.is_empty() and meldungen[-1]["text"] == text:
		meldungen[-1]["uhr"] = 0.0
		return
	meldungen.append({"text": text, "uhr": 0.0})
	if meldungen.size() > 3:
		meldungen.pop_front()


func _teil(p: Vector2, v: Vector2, farbe: Color, r: float, zeit: float, art := "herz", text := "") -> void:
	teilchen.append({"p": p, "v": v, "farbe": farbe, "r": r, "zeit": zeit, "lang": zeit, "art": art, "text": text})


func _herzen(n: int) -> void:
	for i in n:
		_teil(_tier_ort() - Vector2(randf_range(-90, 90), randf_range(90, 220)), Vector2(randf_range(-30, 30), randf_range(-130, -60)), Color("ff5f8a"), randf_range(12, 24), 1.4)


func _funkeln(n: int) -> void:
	for i in n:
		_teil(_tier_ort() - Vector2(randf_range(-150, 150), randf_range(10, 300)), Vector2(randf_range(-40, 40), randf_range(-60, 20)), [Color.WHITE, Color("ffe45c"), Color("a8e8ff")][i % 3], randf_range(8, 18), randf_range(0.7, 1.6), "stern")


# Das Familienlied: Noten steigen auf, und es wippt dazu
func singe_lied() -> void:
	var lied: Array = Leben.z.get("lied", [])
	var gibt_es := lied.any(func(n): return n >= 0)
	if not gibt_es or ort != "da" or _t()["schlaeft"]:
		return
	for i in lied.size():
		if int(lied[i]) >= 0:
			var hoehe: float = tonhoehe(int(lied[i]))
			get_tree().create_timer(0.25 * i).timeout.connect(func():
				if ort != "da" or oben.get_child_count() > 0:
					return
				Spiel.ton("note", hoehe)
				zeige_gesicht("staunt", 0.22)
				stauch = 0.9
				_teil(_tier_ort() + Vector2(randf_range(-60, 60), -260), Vector2(randf_range(-40, 40), -110), Maler.FARBEN[int(lied[i])], 20, 1.5, "note"))


# Acht Töne der Tonleiter, als Tonhöhe für den Klang "note"
static func tonhoehe(n: int) -> float:
	return pow(2.0, [0, 2, 4, 5, 7, 9, 11, 12][clampi(n, 0, 7)] / 12.0)


# Großer Auftritt mit Strahlen und Konfetti
func _feier(titel: String, text: String) -> void:
	var c := Control.new()
	c.size = _g()
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	oben.add_child(c)
	Spiel.ton("jubel")
	Spiel.brumm(200)
	var start := uhr
	var konfetti := []
	for i in 80:
		konfetti.append([Vector2(randf() * c.size.x, randf_range(-c.size.y, 0)), randf_range(140, 330), Color.from_hsv(randf(), 0.6, 1.0), randf_range(7, 14)])
	c.draw.connect(func():
		var t := uhr - start
		var g := c.size
		var m := Vector2(g.x / 2.0, g.y * (0.7 if g.x > g.y else 0.6))
		c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.22, 0.1, 0.42, 0.93 * minf(t * 3.0, 1.0)))
		for i in 14:
			var w := i * TAU / 14.0 + t * 0.3
			c.draw_colored_polygon(PackedVector2Array([m - Vector2(0, 100), m - Vector2(0, 100) + Vector2.from_angle(w) * 1700.0, m - Vector2(0, 100) + Vector2.from_angle(w + 0.2) * 1700.0]), Color(1, 0.85, 0.4, 0.12))
		var a := aussehen()
		a.merge({"gesicht": "jubel", "zeit": t}, true)
		var auf := minf(t * 1.6, 1.0)
		Maler.wesen(c, m + Vector2(0, 60 - absf(sin(t * 5.0)) * 34.0), (1.2 if g.x > g.y else 2.0) * (1.0 + 0.4 * sin(auf * PI)) * auf, a)
		var gross := 62
		while ThemeDB.fallback_font.get_string_size(titel, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x > g.x - 50.0:
			gross -= 2
		Maler.text(c, Vector2(g.x / 2.0, g.y * (0.13 if g.x > g.y else 0.16)), titel, gross, Color("ffe45c"), g.x)
		Maler.text(c, Vector2(g.x / 2.0, g.y * (0.20 if g.x > g.y else 0.2)), text, 28 if g.x > g.y else 26, Color.WHITE, g.x)
		for k in konfetti:
			var y: float = fposmod(k[0].y + t * k[1], g.y + 40.0) - 20.0
			c.draw_rect(Rect2(Vector2(k[0].x + sin(t * 2.0 + k[3]) * 20.0, y), Vector2(k[3], k[3] * (0.35 + 0.65 * absf(sin(t * 5.0 + k[3]))))), k[2]))
	c.set_meta("lebt", true)
	var unten := c.size.y - (110.0 if not hochkant() else 220.0)
	UI.knopf(c, "Juhu!", Rect2(c.size.x / 2.0 - 150, unten, 300, 92), Color("ff4f79"), 44, c.queue_free)


# Wo die Füße des Tiers gerade sind
func _tier_ort() -> Vector2:
	var g := _g()
	var b := boden()
	var steht := Vector2(g.x / 2.0 + px, b + (g.y - b) * (0.32 if hochkant() else 0.5))
	if ort in ["start", "ei"]:
		return Vector2(g.x / 2.0, b + (g.y - b) * (0.3 if hochkant() else 0.48))
	if ort == "garten":
		return Vector2(g.x / 2.0, b + (g.y - b) * (0.32 if hochkant() else 0.5) - 6)
	if ort == "himmel":
		return Vector2(g.x / 2.0, g.y * 0.62 + sin(uhr) * 12.0)
	return steht.lerp(Vector2(g.x - (150 if hochkant() else 165), b + 52), smoothstep(0.0, 1.0, im_bett)) - Vector2(0, huepf)


func _tier_gross() -> float:
	if ort in ["start", "ei"]:
		return 1.75 if hochkant() else 1.45
	if ort == "garten":
		return 0.82
	if ort == "himmel":
		return 1.3
	var s := 1.75 if hochkant() else 1.35
	return lerpf(s, s * 0.58, smoothstep(0.0, 1.0, im_bett))


func _stimmung() -> String:
	var t := _t()
	if gesicht_uhr > 0.0:
		return gesicht
	if t.is_empty():
		return "froh"
	if ort == "garten":
		return "traurig" if t["gesund"] < 40.0 else "sauer"
	if ort in ["himmel", "oma"]:
		return "froh"
	if t["schlaeft"]:
		return "schlaeft"
	if t["krank"]:
		return "krank"
	if t["groll"] > 35.0:
		return "sauer"
	if t["satt"] < 25.0 or t["laune"] < 25.0 or t["sauber"] < 18.0:
		return "traurig"
	return "muede" if t["energie"] < 20.0 else "froh"


func _process(delta: float) -> void:
	uhr += delta
	hud.size = _g()
	gesicht_uhr -= delta
	blase_uhr -= delta
	kuschel_pause -= delta
	for m in meldungen:
		m["uhr"] += delta
	meldungen = meldungen.filter(func(m): return m["uhr"] < 4.0)
	for p in teilchen:
		p["zeit"] -= delta
		p["p"] += p["v"] * delta
	teilchen = teilchen.filter(func(p): return p["zeit"] > 0.0)
	stauch = lerpf(stauch, 1.0, minf(delta * 9.0, 1.0))
	neig = lerpf(neig, 0.0, minf(delta * 3.0, 1.0))
	schwung -= 1500.0 * delta
	huepf = maxf(huepf + schwung * delta, 0.0)
	if huepf <= 0.0:
		if schwung < -200.0:
			stauch = 0.84
		schwung = 0.0
	var t := _t()
	if ort == "da" and not t.is_empty():
		im_bett = move_toward(im_bett, 1.0 if t["schlaeft"] else 0.0, delta * 0.9)
		_wandere(delta, t)
		_plappere(delta, t)
		if not gegruesst and not t["schlaeft"] and not blaetter.offen() and oben.get_child_count() == 0 and uhr > 1.2:
			gegruesst = true
			sage("Hallo %s!" % Spiel.mein_name, 3.0)
			schwung = 420.0
			Spiel.ton("froh")
			get_tree().create_timer(1.0).timeout.connect(singe_lied)
	else:
		im_bett = 0.0
		if ort == "garten":
			_plappere(delta, t)
	if ort == "ei":
		_bruete(delta, t)
	_essen_fliegt(delta)
	figuren.queue_redraw()
	hud.queue_redraw()
	for c in oben.get_children():
		if c.has_meta("lebt"):
			c.queue_redraw()


func _wandere(delta: float, t: Dictionary) -> void:
	wander_uhr -= delta
	if wander_uhr <= 0.0 and not baden and fliegt.is_empty() and not gedrueckt:
		wander_uhr = randf_range(2.5, 6.0)
		ziel = randf_range(-1.0, 1.0) * minf(_g().x * 0.24, 250.0)
	var tempo := 40.0 if t["energie"] < 25.0 or t["krank"] else (190.0 if t["form"] == "flitzer" else 95.0)
	var alt := px
	if im_bett <= 0.0:
		px = move_toward(px, ziel, tempo * delta)
	if absf(px - alt) > 0.01:   # beim Laufen watschelt es
		neig = sin(uhr * 11.0) * 0.07
		blick = blick.lerp(Vector2(signf(px - alt), 0.1), delta * 6.0)
	else:
		var hin := (finger - (_tier_ort() - Vector2(0, 200))) / 260.0 if gedrueckt else Vector2(sin(uhr * 0.7), sin(uhr * 0.43) * 0.5)
		blick = blick.lerp(hin.limit_length(1.0), delta * 4.0)


func _plappere(delta: float, t: Dictionary) -> void:
	plapper_uhr -= delta
	if plapper_uhr > 0.0 or t["schlaeft"] or blaetter.offen() or oben.get_child_count() > 0:
		return
	plapper_uhr = randf_range(9.0, 15.0)
	var was := "froh"
	if ort == "garten":
		was = "garten"
	elif t["krank"]:
		was = "krank"
	elif t["satt"] < 35.0:
		was = "hunger"
	elif not t["haufen"].is_empty() and randf() < 0.6:
		was = "haufen"
	elif t["sauber"] < 35.0:
		was = "schmutzig"
	elif t["energie"] < 22.0:
		was = "muede"
	elif t["laune"] < 45.0:
		was = "langweilig"
	var saetze: Array = PLAPPERN[was]
	var eigene: Array = Leben.z.get("sprueche", [])
	if not eigene.is_empty() and ort == "da" and randf() < (0.65 if was == "froh" else 0.3):   # das habt ihr ihm beigebracht
		saetze = eigene.map(func(s): return s["text"])
	sage(saetze.pick_random(), 3.6)
	Spiel.ton({"froh": "froh", "garten": "grummel", "hunger": "frage", "langweilig": "frage", "muede": "gaehn", "krank": "traurig"}.get(was, "frage"), randf_range(0.95, 1.15))


# Wärme sammeln (geht einmal pro Sekunde an den Server) und den Balken gleich mitwachsen lassen
func _waerme(wieviel: float) -> void:
	ei_warm += wieviel
	ei_ruhe = 0.0
	Leben.z["tier"]["waerme"] = minf(_t()["waerme"] + wieviel * 1.4, 99.0)


func _waerme_knopf() -> void:
	_waerme(2.5)
	neig = randf_range(-0.09, 0.09)
	Spiel.ton("schnurr", randf_range(1.0, 1.3))
	for i in 5:
		_teil(_tier_ort() - Vector2(randf_range(-90, 90), randf_range(60, 240)), Vector2(randf_range(-30, 30), -90), Color("ff8a5a"), randf_range(9, 16), 0.9)


# Eine Hand macht vor, was zu tun ist
func _male_reib_hilfe(c: CanvasItem, o: Vector2, s: float) -> void:
	var a := clampf(ei_ruhe - 1.6, 0.0, 1.0)
	if a <= 0.0 or blaetter.offen():
		return
	var h := o + Vector2(sin(uhr * 5.0) * 66.0, -86.0 + cos(uhr * 2.5) * 16.0) * s
	for i in 3:
		Maler.bogen(c, h, Vector2(34 + i * 13, 34 + i * 13), PI * 1.15, PI * 1.85, Color(1, 1, 1, a * (0.7 - i * 0.2)), 5.0)
	Maler.zeigehand(c, h, 1.0, a)
	Maler.text(c, o - Vector2(0, 262 * s), "Reib das Ei warm!", 44, Color(Color("ffe45c"), a), 620)


func _bruete(delta: float, t: Dictionary) -> void:
	ei_uhr -= delta
	ei_ruhe += delta
	if ei_warm > 0.0 and ei_uhr <= 0.0:
		ei_uhr = 1.0
		var wieviel := minf(ei_warm, 12.0)
		ei_warm = 0.0
		Leben.tue("waermen", {"wieviel": wieviel})
	if t.get("waerme", 0.0) > 40.0 and randf() < delta * 0.7:
		neig = randf_range(-0.14, 0.14)
		Spiel.ton("knack", randf_range(0.9, 1.3))


func _essen_fliegt(delta: float) -> void:
	if fliegt.is_empty():
		return
	fliegt["uhr"] += delta
	var u: float = fliegt["uhr"]
	if u > 0.55 and int((u - 0.55) / 0.42) >= fliegt["bissen"] and fliegt["bissen"] < 3:
		fliegt["bissen"] += 1
		zeige_gesicht("isst", 0.5)
		Spiel.ton("happs", randf_range(0.9, 1.15))
		stauch = 1.06
		for i in 5:
			_teil(_mund(), Vector2(randf_range(-120, 120), randf_range(-60, 80)), Color("e8b060"), randf_range(4, 8), 0.5, "punkt")
	if u > 1.9:
		var wie: String = fliegt["wie"]
		fliegt = {}
		match wie:
			"liebling":
				zeige_gesicht("jubel", 2.5)
				sage("MEIN LIEBLINGSESSEN!", 3.0)
				schwung = 520.0
				_herzen(10)
				Spiel.ton("kicher")
			"baeh":
				zeige_gesicht("sauer", 2.5)
				sage("Bäh! Das mag ich gar nicht!", 3.0)
				Spiel.ton("baeh")
				for i in 14:
					_teil(_mund(), Vector2(randf_range(-260, 260), randf_range(-200, 60)), Color("8fc860"), randf_range(5, 11), 0.8, "punkt")
			_:
				sage(["Mjam!", "Lecker!", "Mehr!", "*rülps* Tschuldigung."].pick_random(), 2.0)
				Spiel.ton("froh")


func _mund() -> Vector2:
	return _tier_ort() - Vector2(0, 100.0 * _tier_gross())


# =================================================================
#  FINGER
# =================================================================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			finger = event.position
			gedrueckt = true
			weg = 0.0
		else:
			gedrueckt = false
			if weg < 24.0:
				_tippe(event.position)
	elif event is InputEventMouseMotion and not gedrueckt and ort == "ei":   # am Computer reicht es, mit der Maus darüberzufahren
		finger = event.position
		_reibe(event.relative.length() * 0.7)
	elif event is InputEventMouseMotion and gedrueckt:
		var laenge: float = event.relative.length()
		weg += laenge
		finger = event.position
		_reibe(laenge)


func _auf_tier(p: Vector2) -> bool:
	var s := _tier_gross()
	return Rect2(_tier_ort() - Vector2(110, 235) * s, Vector2(220, 250) * s).has_point(p)


func _reibe(laenge: float) -> void:
	if not _auf_tier(finger):
		return
	if ort == "ei":
		_waerme(laenge / 170.0)
		if randf() < 0.12:
			_teil(finger, Vector2(randf_range(-30, 30), -90), Color("ff8a5a"), randf_range(9, 16), 0.9)
			neig = randf_range(-0.05, 0.05)
	elif ort == "da" and baden:
		schaum = minf(schaum + laenge / 4200.0, 1.0)
		if randf() < 0.18:
			_teil(finger + Vector2(randf_range(-30, 30), 0), Vector2(randf_range(-40, 40), randf_range(-110, -30)), Color(1, 1, 1, 0.9), randf_range(8, 20), 1.1, "blubb")
			if randf() < 0.3:
				Spiel.ton("blubber", randf_range(0.9, 1.3))
		if schaum >= 1.0 and gesicht_uhr <= 0.0:
			zeige_gesicht("jubel", 0.6)
	elif ort == "da" and not _t()["schlaeft"]:
		gestreichelt += laenge
		if randf() < 0.05:
			_herzen(1)
		if gestreichelt > 520.0 and kuschel_pause <= 0.0:
			gestreichelt = 0.0
			kuschel_pause = 1.3
			zeige_gesicht("jubel", 1.4)
			Spiel.ton("schnurr")
			_herzen(4)
			wander_uhr = 3.0
			ziel = px
			tue("kuscheln")


func _tippe(p: Vector2) -> void:
	var t := _t()
	if ort == "da":
		for h in t["haufen"]:
			if not weggeputzt.has(h["nr"]) and _haufen_ort(h).distance_to(p + Vector2(0, 26)) < 62.0:
				weggeputzt[h["nr"]] = true
				Spiel.ton("wisch")
				for i in 12:
					_teil(_haufen_ort(h) - Vector2(0, 26), Vector2.from_angle(i * TAU / 12.0) * 150.0, Color(1, 1, 1, 0.9), 12, 0.6, "blubb")
				tue("putzen", {"nr": h["nr"]})
				return
	if not _auf_tier(p):
		return
	match ort:
		"da":
			if t["schlaeft"]:
				tue("wecken", {}, func(a):
					if a["art"] == "grummel":
						sage("Mmmpf. Lass mich schlafen ...", 2.5)
						Spiel.ton("grummel")
					elif a["art"] == "wach":
						sage("Was? Wie? Ist schon Frühstück?", 3.0)
						Spiel.ton("gaehn"))
				return
			schwung = 460.0
			stauch = 0.85
			Spiel.ton("kicher", randf_range(0.9, 1.2))
			zeige_gesicht("jubel", 0.8)
			if blase_uhr <= 0.0:
				sage(["Hihi, das kitzelt!", "Boing!", "Hey!", "Nochmal!"].pick_random(), 1.8)
		"garten":
			Spiel.ton("grummel")
			neig = 0.08
			sage(PLAPPERN["garten"].pick_random(), 2.5)
		"ei":
			neig = 0.1
			_waerme(1.5)
			Spiel.ton("plopp", 0.7)
			sage("Reib mich mit dem Finger warm!", 2.5)
		"himmel":
			_funkeln(20)
			Spiel.ton("stern")


func _haufen_ort(h: Dictionary) -> Vector2:
	var g := _g()
	var b := boden()
	var x: float = h["x"]
	return Vector2(g.x / 2.0 + x * minf(g.x * 0.4, 480.0), b + (g.y - b) * ((0.40 if hochkant() else 0.6) - 0.16 * fposmod(h["nr"] * 0.618, 1.0)))


# =================================================================
#  MALEN
# =================================================================

func _male_figuren() -> void:
	var c := figuren
	var g := _g()
	var t := _t()
	var o := _tier_ort()
	var s := _tier_gross()
	match ort:
		"start":
			for i in 3:
				Maler.ei(c, o + Vector2((i - 1) * minf(g.x * 0.3, 280.0), 26.0 if i == 1 else 0.0), s * (0.8 if i == 1 else 0.62), {"farbe": [0, 3, 5][i], "neig": sin(uhr * 1.5 + i) * 0.05})
		"ei":
			var warm: float = t.get("waerme", 0.0)
			Maler.weich(c, o - Vector2(0, 150 * s), Vector2(240, 240) * s, Color(1, 0.7, 0.3, 0.15 + warm * 0.005))
			var a := aussehen()
			a.merge({"waerme": warm, "neig": neig + sin(uhr * 2.0) * 0.02}, true)
			Maler.ei(c, o, s, a)
			_male_reib_hilfe(c, o, s)
		"himmel":
			for i in 6:
				Maler.oval(c, o + Vector2((i - 2.5) * 74, 18 + absf(i - 2.5) * 9), Vector2(76, 46), Color(1, 1, 1, 0.92))
			for d: float in [-1.0, 1.0]:
				for i in 3:
					Maler.oval(c, o + Vector2(d * (100 + i * 34), -150 + i * 22 - sin(uhr * 3.0) * 12), Vector2(46 - i * 6, 26 - i * 3), Color(1, 1, 1, 0.9))
			var a := aussehen()
			a.merge({"zeit": uhr, "gesicht": "froh", "blick": Vector2(0, 0.4)}, true)
			Maler.wesen(c, o, s, a)
			Maler.ring(c, o - Vector2(0, 265), Vector2(62, 15), Color("ffe45c"), 9)
		"garten":
			var a := aussehen()
			a.merge({"zeit": uhr, "gesicht": _stimmung(), "neig": neig, "blick": Vector2(sin(uhr * 0.5) * 0.8, -0.2)}, true)
			Maler.wesen(c, o, s, a)
			# Zeltplanen davor: es guckt nur heraus
			for d: float in [-1.0, 1.0]:
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(d * 126, 8), o + Vector2(d * 92, -118), o + Vector2(d * 40, -222), o + Vector2(d * 58, -110), o + Vector2(d * 50, 8)]), Color("c85a26").darkened(0.35 if Leben.z.get("nacht", false) else 0.0))
			if Leben.z.get("nacht", false):
				Maler.weich(c, o + Vector2(0, -90), Vector2(260, 220), Color(1, 0.7, 0.3, 0.25))
		"da", "oma":
			for h in t.get("haufen", []):
				if not weggeputzt.has(h["nr"]):
					Maler.haufen(c, _haufen_ort(h), 1.15 if hochkant() else 0.95, uhr + h["nr"])
			if ort == "oma":   # Oma mit Kuchen
				var om := Vector2(o.x - minf(g.x * 0.27, 330.0), o.y - 20)
				Leute.oma(c, om, 1.45, 0, Vector2.RIGHT, uhr)
				Maler.form(c, PackedVector2Array([om + Vector2(-120, -6), om + Vector2(120, -6), om + Vector2(108, 96), om + Vector2(-108, 96)]), Color("fff4e0"), 3.0)
				for i in 6:
					Maler.scheibe(c, om + Vector2(-100 + i * 40, 6), 11, Color("ff8fa0"))
				Maler.essen(c, "keks", om + Vector2(70, -26), 0.7)
			if baden:
				_male_wanne(c, o, s, false)
			var a := aussehen()
			a.merge({"zeit": uhr, "gesicht": _stimmung(), "stauch": stauch, "neig": neig, "blick": blick, "schaum": schaum}, true)
			Maler.wesen(c, o, s, a)
			if baden:
				_male_wanne(c, o, s, true)
			elif t["sauber"] < 40.0:   # Schmutzflecken und Fliegen
				for i in int((40.0 - t["sauber"]) / 8.0) + 1:
					Maler.weich(c, o + Vector2(sin(i * 2.4) * 58, -60 - fposmod(i * 47.0, 110.0)) * s, Vector2(24, 18) * s, Color(0.35, 0.22, 0.08, 0.65))
					var f := o + Vector2(cos(uhr * 2.3 + i * 2.0) * 120, -190 + sin(uhr * 3.1 + i) * 60) * s
					Maler.scheibe(c, f, 4, Color("2a2140"))
			if im_bett > 0.7:   # Bettdecke
				Maler.ovalflaeche(c, o + Vector2(0, -4), Vector2(104, 34), Color("7a9af0"), 3.0)
				for i in 3:
					Maler.stern(c, o + Vector2(-46 + i * 46, -4), 10, Color("ffe45c"))
			if ort == "da" and not t["licht"]:
				c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.04, 0.04, 0.2, 0.6))
	if not fliegt.is_empty():
		var u: float = fliegt["uhr"]
		var p := clampf(u / 0.55, 0.0, 1.0)
		var wo: Vector2 = fliegt["von"].lerp(_mund(), p) - Vector2(0, sin(p * PI) * 130.0)
		var rest: float = 1.0 - fliegt["bissen"] * 0.3
		if rest > 0.15:
			Maler.essen(c, fliegt["was"], wo, 1.35 * rest)
	if baden and gedrueckt:   # Schwamm
		Maler.ovalflaeche(c, finger, Vector2(48, 32), Color("ffd84a"), 3.0)
		for i in 5:
			Maler.scheibe(c, finger + Vector2(-26 + i * 13, sin(i * 2.0) * 11), 5, Color("d8a820"))
	_male_teilchen(c)
	if t.get("schlaeft", false) and ort == "da":
		for i in 3:
			var z := fposmod(uhr * 0.35 + i / 3.0, 1.0)
			Maler.text(c, o + Vector2(-40 - z * 60, -150 - z * 110), "Z", int(26 + z * 26), Color(1, 1, 1, sin(z * PI)))
	if blase_uhr > 0.0 and not blase.is_empty():
		_male_blase(c, o - Vector2(0, {"garten": 250.0, "ei": 330.0}.get(ort, 235.0 * s) if ort in ["garten", "ei"] else (258.0 if t.get("stufe", "") == "gross" else 215.0) * s))


func _male_wanne(c: CanvasItem, o: Vector2, s: float, vorne: bool) -> void:
	if not vorne:
		Maler.ovalflaeche(c, o + Vector2(0, -54) * s, Vector2(142, 24) * s, Color("bfe4f4"), 3.0)
		return
	Maler.form(c, PackedVector2Array([o + Vector2(-142, -54) * s, o + Vector2(-70, -36) * s, o + Vector2(70, -36) * s, o + Vector2(142, -54) * s, o + Vector2(118, 22) * s, o + Vector2(-118, 22) * s]), Color("ff9ac0"), 4.0)
	for i in 9:
		Maler.scheibe(c, o + Vector2(-124 + i * 31, -50 + sin(uhr * 2.0 + i) * 4 + 12 * sin(i * PI / 8.0)) * s, (15 + i % 3 * 5) * s, Color(1, 1, 1, 0.95))
	Maler.ovalflaeche(c, o + Vector2(92, -72 + sin(uhr * 2.0) * 4) * s, Vector2(20, 14) * s, Color("ffe04a"), 2.4)   # Quietscheente
	Maler.ovalflaeche(c, o + Vector2(102, -92 + sin(uhr * 2.0) * 4) * s, Vector2(12, 12) * s, Color("ffe04a"), 2.4)
	Maler.scheibe(c, o + Vector2(105, -95 + sin(uhr * 2.0) * 4) * s, 2.6 * s, Maler.DUNKEL)
	Maler.oval(c, o + Vector2(116, -90 + sin(uhr * 2.0) * 4) * s, Vector2(8, 4) * s, Color("ff8a2a"))


func _male_teilchen(c: CanvasItem) -> void:
	for p in teilchen:
		var a := clampf(p["zeit"] / p["lang"] * 1.8, 0.0, 1.0)
		var f := Color(p["farbe"], a)
		match p["art"]:
			"herz":
				Maler.herz(c, p["p"], p["r"], f)
			"stern":
				Maler.stern(c, p["p"], p["r"] * (0.6 + 0.4 * sin(p["zeit"] * 9.0)), f, p["zeit"] * 2.0)
			"blubb":
				Maler.scheibe(c, p["p"], p["r"], Color(f, a * 0.45))
				Maler.scheibe(c, p["p"] - Vector2(p["r"], p["r"]) * 0.3, p["r"] * 0.28, f)
			"note":
				Maler.scheibe(c, p["p"], p["r"] * 0.55, f)
				c.draw_line(p["p"] + Vector2(p["r"] * 0.5, 0), p["p"] + Vector2(p["r"] * 0.5, -p["r"] * 2.0), f, 5, true)
				c.draw_line(p["p"] + Vector2(p["r"] * 0.5, -p["r"] * 2.0), p["p"] + Vector2(p["r"] * 1.2, -p["r"] * 1.5), f, 6, true)
			"taler":
				Maler.taler(c, p["p"] - Vector2(38, 10), p["r"] * a)
				Maler.text(c, p["p"], p["text"], 40, f)
			_:
				Maler.scheibe(c, p["p"], p["r"] * a, f)


func _male_blase(c: CanvasItem, spitze: Vector2) -> void:
	var g := _g()
	var schrift := ThemeDB.fallback_font
	var gross := 31
	var breit := minf(schrift.get_string_size(blase, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x, minf(g.x - 110.0, 520.0)) + 4.0
	var hoch := schrift.get_multiline_string_size(blase, HORIZONTAL_ALIGNMENT_CENTER, breit, gross).y
	var auf := minf(blase_uhr * 6.0, 1.0)
	var r := Rect2(spitze.x - breit / 2.0 - 26, spitze.y - hoch - 58, breit + 52, hoch + 30)
	r.position.x = clampf(r.position.x, 14.0, g.x - r.size.x - 14.0)
	r.position.y = maxf(r.position.y, 178.0 if hochkant() else 14.0)
	if not hochkant() and r.position.y < 176.0 and ort != "start":   # nicht unter die Anzeige oben links
		r.position.x = maxf(r.position.x, 496.0)
	var weiss := Color(1, 1, 1, 0.97 * auf)
	var x := clampf(spitze.x, r.position.x + 40, r.end.x - 40)
	c.draw_style_box(UI.kasten(weiss, 26, Color(Maler.DUNKEL, auf), 4), r)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x - 17, r.end.y - 5), Vector2(x + 17, r.end.y - 5), Vector2(x + 4, r.end.y + 24)]), weiss)
	c.draw_polyline(PackedVector2Array([Vector2(x - 17, r.end.y - 3), Vector2(x + 4, r.end.y + 24), Vector2(x + 17, r.end.y - 3)]), Color(Maler.DUNKEL, auf), 4, true)
	c.draw_multiline_string(schrift, Vector2(r.position.x + 26, r.position.y + 15 + schrift.get_ascent(gross)), blase, HORIZONTAL_ALIGNMENT_CENTER, breit, gross, -1, Color(Maler.DUNKEL, auf))


func _male_hud() -> void:
	var g := _g()
	var t := _t()
	if ort == "start" or t.is_empty():
		_male_meldungen(g, 40.0)
		return
	var hoch := hochkant()
	var b := g.x - 128.0 if hoch else 470.0
	hud.draw_style_box(UI.kasten(Color(0.16, 0.1, 0.28, 0.72), 26, Color(1, 1, 1, 0.45), 3), Rect2(12, 12, b, 152))
	var tage: float = t["alter"]
	var alter: String = "Ei" if ort == "ei" else ("ganz neu" if tage < 0.05 else "%d Stunden" % ceili(tage * 24.0) if tage < 1.0 else ("1 Tag" if tage < 2.0 else "%d Tage" % int(tage)))
	var schrift := ThemeDB.fallback_font
	var platz := b - 32.0 - 16.0 - 104.0 - schrift.get_string_size(alter, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x   # so breit darf der Name sein
	var gross := UI.passend(t["name"], platz, 40)
	Maler.text(hud, Vector2(32, 56), t["name"], gross, Color("ffe45c"))
	var name_breit := schrift.get_string_size(t["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x
	Maler.text(hud, Vector2(32 + name_breit + 16, 54), alter, 23)
	Maler.taler(hud, Vector2(b - 74, 44), 17)
	Maler.text(hud, Vector2(b - 50, 54), str(int(Leben.z["taler"])), 27, Color("ffd21f"))
	match ort:
		"da":
			for i in 5:
				_male_wert(Vector2(60 + i * minf((b - 60) / 5.0, 100.0), 114), i, t[["satt", "laune", "sauber", "energie", "gesund"][i]])
		"ei":
			_balken(b, "Wärme: fast da, weiterreiben!" if t["waerme"] > 65.0 else ("Wärme: es knackt schon!" if t["waerme"] > 35.0 else "Wärme"), t["waerme"] / 100.0, Color("ff8a4a"))
		"garten":
			_balken(b, "Verzeiht euch", t["reue"] / 100.0, Color("ff6f9a"))
		"oma":
			Maler.text(hud, Vector2(32, 116), "Noch %d Tage Urlaub bei Oma" % maxi(ceili(t["urlaub"]), 1), 27)
		"himmel":
			Maler.text(hud, Vector2(32, 116), "Es passt jetzt von oben auf euch auf.", 25)
	# Wer ist gerade noch da?
	var da: Array = Leben.z["da"].filter(func(n): return n != Spiel.mein_name)
	var y := 196.0
	if not da.is_empty():
		var text := "%s ist auch da" % da[0] if da.size() == 1 else "%s sind auch da" % " und ".join(da)
		Maler.scheibe(hud, Vector2(34, y - 8), 9, Color("7aff6a"))
		Maler.text(hud, Vector2(52, y), text, 24)
		y += 38.0
	if ort == "garten" and t["gesund"] < 45.0:
		Maler.text(hud, Vector2(g.x / 2.0, g.y * (0.24 if hoch else 0.34)), "%s geht es gar nicht gut. Holt es schnell zurück!" % t["name"], 30 if hoch else 34, Color("ff8a7a") if fmod(uhr, 1.0) < 0.6 else Color.WHITE, g.x)
	_male_meldungen(g, y)


func _male_meldungen(_groesse: Vector2, y: float) -> void:
	for m in meldungen:
		var a := minf(minf(m["uhr"] * 5.0, (4.0 - m["uhr"]) * 2.0), 1.0)
		var b := ThemeDB.fallback_font.get_string_size(m["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		hud.draw_style_box(UI.kasten(Color(0.16, 0.1, 0.28, 0.75 * a), 18, Color(1, 1, 1, 0.3 * a), 2), Rect2(12, y - 24, b + 44, 44))
		Maler.text(hud, Vector2(34, y + 7), m["text"], 24, Color(1, 1, 1, a))
		y += 52.0


func _balken(b: float, text: String, wert: float, farbe: Color) -> void:
	Maler.text(hud, Vector2(32, 98), text, 23)
	hud.draw_style_box(UI.kasten(Color(0, 0, 0, 0.4), 13, Color(1, 1, 1, 0.5), 2), Rect2(32, 110, b - 44, 30))
	if wert > 0.02:
		hud.draw_style_box(UI.kasten(farbe, 11, farbe.lightened(0.3), 2), Rect2(35, 113, maxf((b - 50) * clampf(wert, 0.0, 1.0), 24.0), 24))


# Runder Anzeiger: Bauch, Laune, Sauberkeit, Schlaf, Gesundheit
func _male_wert(m: Vector2, was: int, wert: float) -> void:
	var farbe := Color("6fe05a") if wert > 55.0 else (Color("ffd23f") if wert > 28.0 else Color("ff5a4a"))
	var r := 34.0 + (3.0 * sin(uhr * 8.0) if wert < 28.0 else 0.0)
	Maler.scheibe(hud, m, r, Color(0, 0, 0, 0.45))
	hud.draw_arc(m, r - 4, -PI / 2.0, -PI / 2.0 + TAU * maxf(wert, 2.0) / 100.0, 36, farbe, 7, true)
	match was:
		0:
			Maler.essen(hud, "apfel", m, 0.55)
		1:
			Maler.scheibe(hud, m, 17, Color("ffe04a"))
			for d: float in [-1.0, 1.0]:
				Maler.scheibe(hud, m + Vector2(d * 6, -4), 2.6, Maler.DUNKEL)
			if wert > 40.0:
				Maler.bogen(hud, m + Vector2(0, 2), Vector2(8, 7), 0.3, PI - 0.3, Maler.DUNKEL, 3)
			else:
				Maler.bogen(hud, m + Vector2(0, 11), Vector2(8, 6), PI + 0.3, TAU - 0.3, Maler.DUNKEL, 3)
		2:
			_symbol(hud, "seife", m, 0.55)
		3:
			Maler.scheibe(hud, m, 16, Color("ffe45c"))
			Maler.scheibe(hud, m + Vector2(8, -4), 14, Color(0.13, 0.09, 0.2))
		4:
			Maler.herz(hud, m, 16, Color("ff5f7a"))
