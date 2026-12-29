extends Node2D
# DAS HAUS auf dem Bildschirm: antippen, was zu tun ist, dazu alle Figuren, Effekte und Anzeigen.
# Die Regeln stehen in haus.gd. Hier wird nur gemalt und gemeldet, was angetippt wurde.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Rekordtafel := preload("res://rekordtafel.gd")
const Kino := preload("res://kino.gd")
const Haus := preload("res://haus.gd")
const Partie := preload("res://partie.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var tipps := ["Tippe auf ein Mauseloch: Ein Lappen geht schnell, ein Brett hält für immer.",
	"Tippe auf den Boden, um eine Falle aufzustellen.",
	"Köttel gefunden? Antippen und wegputzen. Dafür gibt es Taler.",
	"Lebendfallen: Die Maus muss bis auf die Wiese gebracht werden. Das ist nett!",
	"In einem sauberen Zimmer darfst du schmücken. Das kostet 3 Taler.",
	"Tippe beim Arbeiten auf „Schneller!“, so oft du kannst."]
# ================================================================

const ETAGE := Vector2(940, 214)
const HAUS := Rect2(50, -10, 1020, 690)   # dieser Ausschnitt wird als Bild gemerkt

var boden0 := 262.0            # Fußboden der obersten Etage, jede weitere ist 190 tiefer
var ich := 1
var familie := 0
var mein_platz := -1
var z := {}                    # Zustand vom Haus (Löcher, Köttel, Fallen ...)
var stand := {}                # wie weit die anderen Familien sind
var dauer := 240.0
var uhr := 0.0
var bild_uhr := 0.0
var maeuse := {}               # id -> {"p", "ziel", "blick", "da"}
var leute := {}                # Platz -> {"p", "ziel", "blick", "laeuft", "traegt", "anteil", "arbeit", "auftraege"}
var teilchen := []
var sprueche := []
var wackeln := 0.0
var ansage := ""
var ansage_uhr := 9.0
var arbeits_uhr := 0.0
var letzte_zahl := 9
var auswahl := {}              # {"o", "wahl": [{"t", "bild", "tun", "an"}]}
var gedrueckt := 0.0           # "Schneller!" wackelt beim Tippen
var tabelle := []
var tabelle_uhr := 0.0
var pause_offen := false
var tages := false             # Haus des Tages: andere Familien laufen als Geister mit
var tag := ""
var rang := {}                 # Antwort der Rangliste nach dem Spiel
var gemeldet := false

var welt: Node2D
var etagen := []               # Leinwände für die Dinge im Haus
var garten: SubViewport
var garten_uhr := 0.0
var bild_nr := 0
var figuren: Node2D
var hud: Control
var knoepfe: Control


func _ready() -> void:
	var d: Dictionary = Spiel.spiel_daten
	ich = Spiel.meine_nr()
	familie = d["familie"]
	dauer = d["dauer"]
	uhr = d["uhr"]
	stand = d["stand"]
	tages = d.get("tages", false)
	tag = d.get("tag", "")
	Rangliste.neu.connect(_rangliste_da)
	Bestenliste.hole()
	if tages:
		Rangliste.liste = []
		Rangliste.hole(tag)
	welt = Node2D.new()
	add_child(welt)
	# Das Haus ändert sich nie: Es wird einmal auf eine Leinwand gemalt und ist dann nur noch ein Bild
	var haus := Node2D.new()
	haus.material = Kino.klebstoff()
	var fein := clampf(get_window().size.y / 720.0, 1.0, 2.0)
	var leinwand: SubViewport = Kino.leinwand(self, HAUS.size, fein, func(c):
		c.position = -HAUS.position * fein
		_male_haus(c))
	haus.draw.connect(func(): haus.draw_texture_rect(leinwand.get_texture(), HAUS, false))
	welt.add_child(haus)
	# Schmuck, Löcher, Fallen und Schmutz: jede Etage hat eine Leinwand, in jedem Bild wird eine davon erneuert
	for e in 3:
		etagen.append(Kino.leinwand(self, ETAGE, fein, _male_dinge.bind(e)))
	var dinge := Node2D.new()
	dinge.material = Kino.klebstoff()
	dinge.draw.connect(func():
		for e in 3:
			dinge.draw_texture_rect(etagen[e].get_texture(), Rect2(Vector2(90, boden(e) - 192.0), ETAGE), false))
	welt.add_child(dinge)
	# Der Garten verändert sich nur langsam (es wird Abend), den malen wir alle anderthalb Sekunden neu
	var g := get_viewport_rect().size
	var garten_fein := minf(fein, 1.5)
	garten = Kino.leinwand(self, g, garten_fein, _male_garten)
	get_viewport().size_changed.connect(func():   # Handy gedreht oder Fenster verändert
		garten.size = Vector2i((get_viewport_rect().size * garten_fein).ceil())
		_erneuere(garten))
	figuren = Node2D.new()
	figuren.draw.connect(_male_figuren)
	welt.add_child(figuren)
	var ebene := CanvasLayer.new()
	add_child(ebene)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_male_hud)
	ebene.add_child(hud)
	knoepfe = Control.new()
	knoepfe.size = Vector2(1280, 720)
	knoepfe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(knoepfe)
	_neuer_zustand(d["zustand"])
	Spiel.nachricht_da.connect(_nachricht)
	Netz.raum_neu.connect(func():
		if is_inside_tree() and not tabelle.is_empty() and tabelle_uhr > 1.0:
			_ergebnis_knoepfe())
	Spiel.musik("musik_spiel")


func _rangliste_da(antwort: Dictionary) -> void:
	if tages and gemeldet:
		rang = antwort


# Ergebnis vom Haus des Tages eintragen. Online macht das nur das Handy vom Chef.
func _melde_tageshaus() -> void:
	gemeldet = true
	var w: Dictionary = tabelle[0]
	if Spiel.ist_online() and not Netz.bin_chef():
		get_tree().create_timer(5.0).timeout.connect(func(): Rangliste.hole(tag))   # bis dahin hat der Chef eingetragen
		return
	Rangliste.melde({"tag": tag, "name": _familienname(), "leute": clampi(w["leute"].size(), 1, 10), "schnell": w["schnell"],
		"dauerhaft": w["dauerhaft"], "nett": w["nett"], "schoen": w["schoen"], "kurve": w["kurve"].slice(0, 60)})


# In die Bestenliste kommt jeder unter dem eigenen Namen, mit den Punkten vom eigenen Haus (höchstens 4 Minuten, sonst wäre es unfair)
func _melde_bestenliste() -> void:
	for w in tabelle:
		if w["familie"] == familie and mein_platz >= 0 and dauer <= 240.0:
			Bestenliste.melde(Spiel.mein_name, w["summe"], _rekord_da.bind(int(w["summe"])))


func _rekord_da(antwort: Dictionary, punkte: int) -> void:
	if antwort.has("platz") and is_inside_tree() and not tages:   # beim Haus des Tages steht schon die Rangliste da
		get_tree().create_timer(11.0).timeout.connect(func():
			if is_inside_tree() and not tabelle.is_empty():
				Rekordtafel.oeffne(knoepfe, antwort, Spiel.mein_name, punkte))


func _familienname() -> String:
	return Spiel.familien_name if not Spiel.familien_name.is_empty() else "von " + Spiel.mein_name


func _neuer_zustand(neu: Dictionary) -> void:
	z = neu
	mein_platz = z["leute"].get(ich, {"platz": -1})["platz"]


func boden(e: float) -> float:
	return boden0 + 190.0 * e


# =================================================================
#  NACHRICHTEN VON DER PARTIE
# =================================================================

func _nachricht(art: String, daten: Dictionary) -> void:
	if not is_inside_tree():
		return
	match art:
		"haus":
			_neuer_zustand(daten)
		"stand":
			stand = daten["stand"]
			if absf(daten["uhr"] - uhr) > 0.5:
				uhr = daten["uhr"]
		"ereignisse":
			for e in daten["liste"]:
				_ereignis(e)
		"ergebnis":
			_schliesse_pause()
			auswahl = {}
			tabelle = daten["tabelle"]
			tabelle_uhr = 0.0
			tages = daten.get("tages", false)
			if tages:
				_melde_tageshaus()
			_melde_bestenliste()
			Spiel.ton("gong")
			get_tree().create_timer(9.0).timeout.connect(_ergebnis_knoepfe)


func _ereignis(e: Dictionary) -> void:
	var o := Vector2(e["x"], boden(e["e"]))
	var text: String = e["text"]
	match e["art"]:
		"maus":
			Spiel.ton("quiek", randf_range(1.1, 1.4))
		"quiek" when randf() < 0.35:
			Spiel.ton("quiek", randf_range(0.9, 1.3))
		"koettel":
			_spruch(o - Vector2(0, 80), "Köttel %s!" % text, Color("d9e86a"), 24)
			Spiel.ton("pups", randf_range(0.8, 1.3))
		"geputzt":
			_spruch(o - Vector2(0, 80), ["Bäh! Weg damit.", "Igitt, igitt!", "Wieder sauber!", "Pfui, aber geschafft!"].pick_random(), Color.WHITE, 26)
			_glitzer(o - Vector2(0, 40))
			Spiel.ton("blitz")
		"gewischt":
			_glitzer(o - Vector2(0, 10))
			Spiel.ton("blitz", 0.9)
		"lappen", "brett":
			_spruch(o - Vector2(0, 50), "Lappen drin!" if e["art"] == "lappen" else "Zugenagelt!", Color.WHITE, 26)
			Spiel.ton("plopp" if e["art"] == "lappen" else "hammer")
		"durchgeknabbert":
			_spruch(o - Vector2(0, 50), "Durchgeknabbert!", Color("ff8a6a"), 28)
			Spiel.ton("knabber")
		"gestellt":
			Spiel.ton("klick")
		"gefangen":
			_spruch(o - Vector2(0, 50), "Gefangen!", Color("8fe0ff"), 32)
			Spiel.ton("schnapp")
		"matsch":
			_spruch(o - Vector2(0, 50), ["MATSCH!", "KNACKS!", "ÖRKS!"].pick_random(), Color("ff5a6a"), 38)
			for i in 14:
				_teil(o - Vector2(0, 8), Vector2(randf_range(-190, 190), randf_range(-330, -60)), Color("c62536"), randf_range(3, 7), 0.8)
			wackeln = 7.0
			Spiel.ton("matsch")
		"geholt":
			Spiel.ton("quiek" if text == "voll" else "klick")
		"geleert":
			_spruch(o - Vector2(0, 50), "Bäääh!", Color("d9e86a"), 30)
			Spiel.ton("pups", 0.7)
		"frei":
			_spruch(o - Vector2(60, 90), "Tschüss, kleine Maus!", Color("9dff8a"), 28)
			for i in 8:
				_teil(o + Vector2(randf_range(-30, 30), -30), Vector2(randf_range(-50, 50), randf_range(-130, -60)), Color("ff6f8f"), 9, 1.3, "herz")
			Spiel.ton("frei")
		"rueber":
			_spruch(o + Vector2(70, -100), "Hihi! Ab zum Nachbarn!", Color("ffb84f"), 28)
			Spiel.ton("kichern")
		"besuch":
			_sage_an("Familie %s hat euch eine Maus geschickt!" % text)
			wackeln = 6.0
			Spiel.ton("kichern", 0.8)
		"ueberfall":
			_sage_an("Die Mäuse-Verwandtschaft kommt!")
			for i in 12:
				_teil(o - Vector2(0, 14), Vector2(randf_range(-200, 200), randf_range(-260, -40)), Color("c9a98a"), randf_range(4, 9), 0.9)
			wackeln = 12.0
			Spiel.ton("alarm")
			Spiel.brumm(150)
		"deko":
			_spruch(o - Vector2(0, 110), ["Wie hübsch!", "Schick!", "Gemütlich!"].pick_random(), Color("ffe45c"), 28)
			_glitzer(o - Vector2(0, 80))
			Spiel.ton("deko")
		"geknabbert":
			_spruch(o - Vector2(0, 110), "Angeknabbert!", Color("ff8a6a"), 26)
			Spiel.ton("knabber")
		"sauber":
			_sage_an("BLITZBLANK!")
			for i in 60:
				_teil(Vector2(randf_range(110, 1010), randf_range(80, 300)), Vector2(randf_range(-60, 60), randf_range(-160, 60)), Maler.FARBEN[i % 10], randf_range(5, 9), 2.0, "konfetti")
			Spiel.ton("sieg")


func _sage_an(t: String) -> void:
	ansage = t
	ansage_uhr = 0.0


func _spruch(o: Vector2, t: String, farbe: Color, gross: int) -> void:
	if sprueche.size() < 10:
		sprueche.append({"p": Vector2(clampf(o.x, 150, 1130), o.y), "text": t, "zeit": 0.0, "farbe": farbe, "gross": gross})


func _teil(p: Vector2, v: Vector2, farbe: Color, r: float, zeit: float, art := "punkt") -> void:
	if teilchen.size() < 130:
		teilchen.append({"p": p, "v": v, "farbe": farbe, "r": r, "zeit": zeit, "lang": zeit, "art": art})


func _glitzer(o: Vector2) -> void:
	for i in 8:
		_teil(o, Vector2.from_angle(i * TAU / 8.0) * randf_range(60, 130), Color("fff6a0") if i % 2 else Color("a5f3ff"), 8, 0.6, "glitzer")


# =================================================================
#  EINGABE: antippen
# =================================================================

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if pause_offen:
				_schliesse_pause()
			elif not auswahl.is_empty():
				auswahl = {}
			elif tabelle.is_empty():
				_oeffne_pause()
		elif event.keycode == KEY_SPACE:
			_schneller()
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if pause_offen or not tabelle.is_empty():
		return
	var g := get_viewport_rect().size
	if event.position.distance_to(Vector2(54, 48)) < 52.0:
		_oeffne_pause()
		return
	if uhr < 0.0:
		return
	if _ich().get("anteil", -1.0) >= 0.0 and event.position.distance_to(_schneller_ort(g)) < 105.0:
		_schneller()
		return
	_tippe(event.position - _rand())


func _rand() -> Vector2:
	return ((get_viewport_rect().size - Vector2(1280, 720)) / 2.0).round()


func _schneller_ort(g: Vector2) -> Vector2:
	return Vector2(g.x - 118.0, g.y - 118.0)


func _schneller() -> void:
	if _ich().get("anteil", -1.0) >= 0.0:
		Spiel.tue("tipp")
		gedrueckt = 1.0   # nur der Knopf wackelt, ein Ton bei jedem Tippen nervt


func _ich() -> Dictionary:
	return leute.get(mein_platz, {})


func _tippe(p: Vector2) -> void:
	# Ein offenes Auswahl-Menü?
	if not auswahl.is_empty():
		var alt := auswahl
		auswahl = {}
		for i in alt["wahl"].size():
			if p.distance_to(_wahl_ort(alt, i)) < 60.0:
				var w: Dictionary = alt["wahl"][i]
				if w["an"]:
					Spiel.ton("klick")
					w["tun"].call()
				else:
					Spiel.ton("quiek", 0.5)
				return
		return
	var traegt: bool = _ich().get("traegt", false)
	if p.y > 440.0 and p.x > 1040.0:
		Spiel.tue("freilassen" if traegt else "geh", {"wo": 0, "x": p.x, "e": 2})
		return
	if p.y > 440.0 and p.x < 100.0:
		Spiel.tue("freilassen" if traegt else "geh", {"wo": 1, "x": p.x, "e": 2})
		return
	# Was liegt am nächsten?
	var bestes := {}
	var naechst := 52.0
	for f in z["fallen"]:
		var d := p.distance_to(Vector2(f["x"], boden(f["e"]) - 14.0)) - (14.0 if f["voll"] else 0.0)
		if d < naechst:
			naechst = d
			bestes = {"art": "leeren" if f["voll"] and f["art"] == "tot" else "holen", "wo": f["id"]}
	for m in z["matsch"]:
		var d := p.distance_to(Vector2(m["x"], boden(m["e"]) - 6.0))
		if d < naechst:
			naechst = d
			bestes = {"art": "wischen", "wo": m["id"]}
	for k in z["koettel"]:
		var ort: Array = Haus.KOETTEL_ORTE[k["ort"]]
		var d := p.distance_to(Vector2(ort[0], boden(ort[2]) - ort[1]))
		if d < naechst:
			naechst = d
			bestes = {"art": "putzen", "wo": k["id"]}
	for i in z["loecher"].size():
		var l: Dictionary = z["loecher"][i]
		var d := p.distance_to(Vector2(l["x"], boden(l["e"]) - 14.0))
		if l["zu"] < 2 and d < naechst:
			naechst = d
			bestes = {"art": "loch", "wo": i}
	if not bestes.is_empty():
		if bestes["art"] == "loch":
			_frage_loch(bestes["wo"])
		else:
			Spiel.tue(bestes["art"], {"wo": bestes["wo"]})
			_teil(p, Vector2.ZERO, Color.WHITE, 26, 0.35, "ring")
			Spiel.ton("klick")
		return
	if p.x > Haus.LINKS and p.x < Haus.RECHTS and p.y > 72.0 and p.y < 680.0:
		var e := clampi(int((p.y - 72.0) / 190.0), 0, 2)
		Spiel.tue("geh", {"x": p.x, "e": e})
		_frage_boden(p.x, e)


# zahl: wie viele man noch hat (oder was es kostet), -1 = keine Plakette
func _wahl(t: String, bild: String, an: bool, tun: Callable, zahl := -1) -> Dictionary:
	return {"t": t, "bild": bild, "an": an, "tun": tun, "zahl": zahl}


func _frage_loch(i: int) -> void:
	var l: Dictionary = z["loecher"][i]
	auswahl = {"o": Vector2(l["x"], boden(l["e"]) - 112.0), "wahl": [
		_wahl("Lappen", "lappen", l["zu"] == 0, func(): Spiel.tue("lappen", {"wo": i})),
		_wahl("Brett", "brett", true, func(): Spiel.tue("brett", {"wo": i}))]}
	Spiel.ton("klick")


func _frage_boden(x: float, e: int) -> void:
	var zimmer := Haus.zimmer_bei(x, e)
	auswahl = {"o": Vector2(x, boden(e) - 112.0), "wahl": [
		_wahl("Lebendfalle", "lebend", z["vorrat"]["lebend"] > 0, func(): Spiel.tue("falle", {"wo": 0, "x": x, "e": e}), z["vorrat"]["lebend"]),
		_wahl("Totfalle", "tot", z["vorrat"]["tot"] > 0, func(): Spiel.tue("falle", {"wo": 1, "x": x, "e": e}), z["vorrat"]["tot"]),
		_wahl("Schmücken", "deko", true, _frage_deko.bind(zimmer, x, e))]}


func _frage_deko(zimmer: int, x: float, e: int) -> void:
	if _dreckig(zimmer):
		_spruch(Vector2(x, boden(e) - 90.0), "Erst putzen, dann schmücken!", Color("ffb84f"), 28)
		return
	if z["taler"] < 3:
		_spruch(Vector2(x, boden(e) - 90.0), "Zu wenig Taler!", Color("ffb84f"), 28)
		return
	var w := []
	for k in 3:
		var platz := zimmer * 3 + k
		w.append(_wahl(["Bild", "Teppich", "Girlande"][k], ["wand", "teppich", "girlande"][k], z["deko"].get(platz, 0) != 1,
			func(): Spiel.tue("deko", {"wo": platz})))
	auswahl = {"o": Vector2(x, boden(e) - 112.0), "wahl": w}


func _dreckig(zimmer: int) -> bool:
	return z["koettel"].any(func(k): return Haus.zimmer_bei(Haus.KOETTEL_ORTE[k["ort"]][0], Haus.KOETTEL_ORTE[k["ort"]][2]) == zimmer) \
		or z["matsch"].any(func(m): return Haus.zimmer_bei(m["x"], m["e"]) == zimmer)


func _wahl_ort(a: Dictionary, i: int) -> Vector2:
	var n: int = a["wahl"].size()
	var mitte := clampf(a["o"].x, 20.0 + n * 68.0, 1260.0 - n * 68.0)
	return Vector2(mitte + (i - (n - 1) / 2.0) * 136.0, clampf(a["o"].y, 130.0, 610.0))


# =================================================================
#  JEDES BILD
# =================================================================

func _process(delta: float) -> void:
	if not Spiel.pause:
		bild_uhr += delta
		uhr += delta
	ansage_uhr += delta
	gedrueckt = maxf(gedrueckt - delta * 5.0, 0.0)
	wackeln = maxf(wackeln - delta * 25.0, 0.0)
	if not tabelle.is_empty():
		tabelle_uhr += delta
	_zaehle_an()
	_lies_bewegung(delta)
	_arbeits_ton(delta)
	var bleiben := []
	for t in teilchen:
		t["zeit"] -= delta
		if t["zeit"] > 0.0:
			t["p"] += t["v"] * delta
			if t["art"] in ["punkt", "konfetti"]:
				t["v"].y += (900.0 if t["art"] == "punkt" else 160.0) * delta
			bleiben.append(t)
	teilchen = bleiben
	for s in sprueche:
		s["zeit"] += delta
	sprueche = sprueche.filter(func(s): return s["zeit"] < 1.7)
	welt.position = _rand() + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * wackeln
	hud.size = get_viewport_rect().size
	knoepfe.position = _rand()
	bild_nr += 1
	_erneuere(etagen[bild_nr % 3])
	garten_uhr += delta
	if garten_uhr > 1.5:
		garten_uhr = 0.0
		_erneuere(garten)
	queue_redraw()
	figuren.queue_redraw()
	hud.queue_redraw()


func _erneuere(leinwand: SubViewport) -> void:
	leinwand.get_child(0).queue_redraw()
	leinwand.render_target_update_mode = SubViewport.UPDATE_ONCE


func _zaehle_an() -> void:
	var zahl := int(ceil(-uhr))
	if zahl != letzte_zahl and zahl >= 0:
		letzte_zahl = zahl
		if zahl == 0:
			Spiel.ton("los")
		elif zahl <= 3:
			Spiel.ton("zaehlen")
	# Die letzten zehn Sekunden ticken
	var rest := int(ceil(dauer - uhr))
	if rest <= 10 and rest > 0 and tabelle.is_empty() and letzte_zahl != -rest:
		letzte_zahl = -rest
		Spiel.ton("zaehlen", 1.3)


# Mäuse und Leute kommen als Zahlenreihe (siehe haus.gd, bewegung()). Dazwischen gleiten sie weich.
func _lies_bewegung(delta: float) -> void:
	var b := Spiel.bewegung()
	if b.size() >= 2:
		uhr = lerpf(uhr, b[0], 0.1) if uhr > 0.0 and absf(b[0] - uhr) < 0.5 else uhr
		var n := int(b[1])
		var da := {}
		for i in n:
			var s := 2 + i * 3
			var id := int(b[s])
			var ziel := Vector2(b[s + 1], b[s + 2])
			da[id] = true
			if not maeuse.has(id):
				maeuse[id] = {"p": ziel, "blick": 1.0, "rennt": false, "ziel": ziel}
			var m: Dictionary = maeuse[id]
			m["rennt"] = m["p"].distance_to(ziel) > 0.4
			if absf(ziel.x - m["p"].x) > 0.5:
				m["blick"] = signf(ziel.x - m["p"].x)
			m["ziel"] = ziel
		for id in maeuse.keys():
			if not da.has(id):
				maeuse.erase(id)
		var platz_da := {}
		var s := 2 + n * 3
		while s + 7 < b.size():
			var platz := int(b[s])
			platz_da[platz] = true
			if not leute.has(platz):
				leute[platz] = {"p": Vector2(b[s + 1], b[s + 2])}
			var l: Dictionary = leute[platz]
			l["ziel"] = Vector2(b[s + 1], b[s + 2])
			l["blick"] = b[s + 3]
			l["laeuft"] = int(b[s + 4]) & 1 != 0
			l["traegt"] = int(b[s + 4]) & 2 != 0
			l["anteil"] = b[s + 5]
			l["arbeit"] = int(b[s + 6])
			l["auftraege"] = int(b[s + 7])
			s += 8
		for platz in leute.keys():
			if not platz_da.has(platz):
				leute.erase(platz)
	var weich := 1.0 if not Spiel.ist_online() else 1.0 - exp(-14.0 * delta)
	for m in maeuse.values():
		m["p"] = m["p"].lerp(m["ziel"], weich)
	for l in leute.values():
		l["p"] = l["p"].lerp(l["ziel"], weich)


func _arbeits_ton(delta: float) -> void:
	arbeits_uhr -= delta
	var l := _ich()
	if arbeits_uhr > 0.0 or l.is_empty() or l["anteil"] < 0.0:
		return
	arbeits_uhr = 0.45
	var art: String = ["lappen", "brett", "putzen", "wischen", "falle", "holen", "leeren", "deko", "freilassen", "geh"][l["arbeit"]]
	if art == "brett":
		Spiel.ton("hammer", randf_range(0.9, 1.1), -9.0)
	elif art in ["putzen", "wischen", "leeren"]:
		Spiel.ton("schrubb", randf_range(0.9, 1.1), -9.0)
		var o := Vector2(l["p"].x + l["blick"] * 22.0, boden(l["p"].y) - 40.0)
		for i in 3:
			_teil(o, Vector2(randf_range(-60, 60), randf_range(-90, -20)), Color(1, 1, 1, 0.9), randf_range(4, 9), 0.7, "blase")


# =================================================================
#  MALEN: HAUS UND GARTEN
# =================================================================

func _draw() -> void:   # Garten als Bild, dazu ziehende Wolken und Blumen im Wind
	var g := get_viewport_rect().size
	var o := _rand()
	var spaet := clampf(uhr / dauer, 0.0, 1.0)
	draw_texture_rect(garten.get_texture(), Rect2(Vector2.ZERO, g), false)
	for i in 5:
		var x := fposmod(i * 390.0 + bild_uhr * 9.0, g.x + 300.0) - 150.0
		var y := 110.0 + (i * 71) % 170
		for k in 4:
			Maler.weich(self, Vector2(x + k * 27, y - (13 if k in [1, 2] else 0)), Vector2(40, 32), Color(Color.WHITE.lerp(Color("ffc8a8"), spaet), 0.95))
	var y := o.y + boden(2)
	# Wiese rechts mit Blumen, die sich im Wind wiegen
	for i in 22:
		var b := Vector2(o.x + 1062 + i * 24.0, y + 3)
		var weht := Vector2(sin(bild_uhr * 1.5 + i) * 3.0, -18 - (i * 7) % 17)
		draw_line(b, b + weht, Color("3f8a2e"), 2.6, true)
		draw_line(b + Vector2(5, 0), b + Vector2(5, 0) + weht * 0.6, Color("5fae3e"), 2.2, true)
		if i % 2:
			for k in 5:
				Maler.scheibe(self, b + weht + Vector2.from_angle(k * TAU / 5.0) * 4.4, 3.3, Maler.FARBEN[(i * 3) % 10].lightened(0.25))
			Maler.scheibe(self, b + weht, 2.8, Color("ffe45c"))


# Himmel, Hügel, Bäume und Nachbar (auf eine Leinwand, füllt auch breite Handys)
func _male_garten(c: Node2D) -> void:
	var g := get_viewport_rect().size
	var o := _rand()
	var spaet := clampf(uhr / dauer, 0.0, 1.0)   # es wird langsam Abend
	var oben := Color("5fb8ec").lerp(Color("3a2f78"), spaet)
	var unten := Color("e4f6ff").lerp(Color("ffb070"), spaet)
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(g.x, 0), g, Vector2(0, g.y)]), PackedColorArray([oben, oben, unten, unten]))
	if spaet > 0.55:
		for i in 26:
			Maler.scheibe(c, Vector2(fposmod(i * 197.0, g.x), 20 + (i * 71) % 260), 1.3 + 0.7 * sin(bild_uhr * 2.0 + i), Color(1, 1, 0.9, (spaet - 0.55) * 1.6))
	var sonne := Vector2(g.x - 150, 200 + 330 * spaet)
	Maler.weich(c, sonne, Vector2(190, 190), Color(Color("fff0a0").lerp(Color("ff7a3f"), spaet), 0.7))
	Maler.ovalflaeche(c, sonne, Vector2(44, 44), Color("fff6b8").lerp(Color("ff9a5f"), spaet), 0.0)
	var y := o.y + boden(2)
	# Hügel, Bäume, Wiese
	Maler.ovalflaeche(c, Vector2(g.x - 60, y + 190), Vector2(350, 330), Color("8ccf64").lerp(Color("4a7a4a"), spaet * 0.6), 0.0)
	Maler.ovalflaeche(c, Vector2(20, y + 240), Vector2(340, 330), Color("74bb54").lerp(Color("3f6a44"), spaet * 0.6), 0.0)
	_male_baum(c, Vector2(g.x - 58, y - 92), 1.0, spaet)
	_male_baum(c, Vector2(g.x - 178, y - 104), 0.62, spaet)
	c.draw_polygon(PackedVector2Array([Vector2(0, y + 8), Vector2(g.x, y + 8), g, Vector2(0, g.y)]), PackedColorArray([Color("7a4e2c"), Color("7a4e2c"), Color("4a2c18"), Color("4a2c18")]))
	for i in 22:   # Steinchen in der Erde
		Maler.ovalflaeche(c, Vector2(fposmod(i * 91.0, g.x), y + 30 + (i * 37) % 44), Vector2(6 + i % 4, 4), Color("a08468"), 1.0)
	c.draw_rect(Rect2(0, y, g.x, 14), Color("5fae3e").lerp(Color("3f7a3a"), spaet * 0.6))
	c.draw_rect(Rect2(0, y, g.x, 4), Color("9adf68").lerp(Color("5a9a4a"), spaet * 0.6))
	_male_nachbar(c, Vector2(o.x - 150, y), spaet)


func _male_baum(c: Node2D, fuss: Vector2, s: float, spaet: float) -> void:
	c.draw_line(fuss, fuss - Vector2(0, 74) * s, Color("5a3a20"), 17.0 * s, true)
	c.draw_line(fuss - Vector2(2, 0) * s, fuss - Vector2(2, 74) * s, Color("8a5c34"), 9.0 * s, true)
	var laub := Color("4fa53c").lerp(Color("2f5f38"), spaet * 0.6)
	for p in [[-26, -86, 25], [26, -86, 25], [0, -78, 28], [-13, -110, 25], [15, -112, 23]]:
		Maler.ovalflaeche(c, fuss + Vector2(p[0] + sin(bild_uhr + p[0]) * 1.2, p[1]) * s, Vector2(p[2], p[2] * 0.92) * s, laub, 2.0 * s, 0.24)
	for p in [[-18, -92], [14, -84], [24, -104], [-6, -114], [2, -96]]:
		Maler.ovalflaeche(c, fuss + Vector2(p[0], p[1]) * s, Vector2(4.4, 4.4) * s, Color("e8402f"), 1.0 * s)


# Das Haus vom Nachbarn und der Zaun, über den man Mäuse schmuggeln kann
func _male_nachbar(c: Node2D, m: Vector2, spaet: float) -> void:
	Maler.kiste(c, Rect2(m.x - 110, m.y - 150, 220, 150), Color("e0b4cc"))
	Maler.flaeche_eckig(c, [m + Vector2(-136, -146), m + Vector2(0, -236), m + Vector2(136, -146)], Color("a4505f"), 2.6)
	for r in 4:
		for i in 9 - r * 2:
			c.draw_arc(m + Vector2(-88 + r * 22 + i * 22, -154 - r * 20), 11.0, 0.1, PI - 0.1, 8, Color("7a3442"), 2.0, true)
	for x in [-62.0, 34.0]:
		Maler.kiste(c, Rect2(m + Vector2(x, -112), Vector2(40, 40)), Color("fff6e4"))
		c.draw_rect(Rect2(m + Vector2(x + 5, -107), Vector2(30, 30)), Color("9fd8f0").lerp(Color("ffd870"), clampf(spaet * 2.0 - 0.6, 0.0, 1.0)))
		c.draw_rect(Rect2(m + Vector2(x + 18, -107), Vector2(4, 30)), Color("fff6e4"))
	for i in 8:
		var x := m.x + 98 + i * 17.0
		Maler.flaeche_eckig(c, [Vector2(x, m.y), Vector2(x, m.y - 60), Vector2(x + 6.5, m.y - 72), Vector2(x + 13, m.y - 60), Vector2(x + 13, m.y)], Color("fff4de"), 1.6)
	for h in [48.0, 20.0]:
		Maler.kiste(c, Rect2(m.x + 94, m.y - h, 142, 7), Color("f0dfc0"), 1.4)


# Schnitt durch das Haus. Wird nur einmal gemalt (siehe _ready).
func _male_haus(c: Node2D) -> void:
	var oben := boden(0) - 190.0
	# Dach mit Ziegeln, Schornstein
	Maler.kiste(c, Rect2(842, oben - 74, 46, 60), Color("b86a50"))
	for i in 3:
		c.draw_line(Vector2(844, oben - 62 + i * 14), Vector2(886, oben - 62 + i * 14), Color("8a4634"), 1.6, true)
	Maler.kiste(c, Rect2(836, oben - 80, 58, 10), Color("8a4634"))
	Maler.flaeche_eckig(c, [Vector2(68, oben), Vector2(150, oben - 50), Vector2(970, oben - 50), Vector2(1052, oben)], Color("cc4a36"), 3.0)
	for z in 3:
		var y := oben - 46 + z * 17.0
		var weit := 72.0 - z * 26.0
		for i in int((900.0 - 2.0 * weit + 60.0) / 24.0):
			c.draw_arc(Vector2(110 + weit * 0.62 + i * 24.0 + (z % 2) * 12.0, y), 12.0, 0.1, PI - 0.1, 8, Color("93301f"), 2.4, true)
	Maler.holz(c, Rect2(92, oben - 7, 936, 13), Color("8a5632"))
	# Mauern
	c.draw_rect(Rect2(95, oben, 930, 586), Color("6a3f22"))
	for nr in 9:
		Maler.zimmer(c, nr, Vector2(Haus.LINKS + (nr % 3) * 300.0, boden(int(nr / 3.0))))
	for e in 3:
		Maler.holz(c, Rect2(95, boden(e), 930, 13), Color("a06a3c"))
		c.draw_rect(Rect2(110, boden(e), 900, 3), Color("e8b878"))
		if e < 2:
			Maler.weich(c, Vector2(560, boden(e) + 18), Vector2(560, 14), Color(0.1, 0.03, 0.05, 0.5))
		for x in [410.0, 710.0]:   # Zimmerwände mit offenem Durchgang
			Maler.holz(c, Rect2(x - 7, boden(e) - 190, 14, 86), Color("a06a3c"))
			Maler.holz(c, Rect2(x - 10, boden(e) - 107, 20, 7), Color("c98c4a"))
	for x in [95.0, 1010.0]:
		for i in 24:   # Ziegelmauer außen
			Maler.kiste(c, Rect2(x + 1, oben + 4 + i * 23.6, 13, 20), Color("c07a5a") if i % 2 else Color("b06a4c"), 1.0)
		c.draw_rect(Rect2(x, boden(2) - 104, 15, 104), Color("fff0d0"))   # Haustür steht offen
		Maler.kiste(c, Rect2(x - 3, boden(2) - 111, 21, 8), Color("e8c890"), 1.6)
	# Leiter
	Maler.weich(c, Vector2(Haus.LEITER + 6, boden(1) - 30), Vector2(38, 260), Color(0.1, 0.03, 0.05, 0.25))
	for i in 21:
		Maler.holz(c, Rect2(Haus.LEITER - 15, boden(0) - 26 + i * 20, 30, 5), Color("e0a860"))
	for d in [-16.0, 16.0]:
		Maler.holz(c, Rect2(Haus.LEITER + d - 3.5, boden(0) - 36, 7, 416), Color("a8703c"))


# Alles, was in einer Etage herumhängt oder -liegt (auf die Leinwand der Etage)
func _male_dinge(c: Node2D, e: int) -> void:
	var weg := Vector2(-90, 192.0 - boden(e))   # die Leinwand fängt links oben in der Etage an
	for platz in z["deko"]:
		var nr := int(platz / 3.0)
		if int(nr / 3.0) == e:
			Maler.schmuck(c, platz, z["deko"][platz], Vector2(Haus.LINKS + (nr % 3) * 300.0, boden(e)) + weg, bild_uhr)
	for l in z["loecher"]:
		if l["e"] == e:
			Maler.loch(c, Vector2(l["x"], boden(e)) + weg, l["zu"], bild_uhr)
	for m in z["matsch"]:
		if m["e"] == e:
			Maler.matsch(c, Vector2(m["x"], boden(e)) + weg)
	for k in z["koettel"]:
		var ort: Array = Haus.KOETTEL_ORTE[k["ort"]]
		if ort[2] == e:
			Maler.koettel(c, Vector2(ort[0], boden(e) - ort[1]) + weg, bild_uhr + k["id"])
	for f in z["fallen"]:
		if f["e"] == e:
			Maler.falle(c, Vector2(f["x"], boden(e)) + weg, 1.0, f["art"], f["voll"], bild_uhr)


func _male_figuren() -> void:
	var c := figuren
	for f in z["fallen"]:
		if f["voll"]:
			_zeiger(c, Vector2(f["x"], boden(f["e"]) - 40))
	for id in maeuse:
		var m: Dictionary = maeuse[id]
		var e: float = m["p"].y
		if absf(e - roundf(e)) > 0.06:   # klettert in der Wand: man sieht nur Augen wandern
			for d in [-4.0, 4.0]:
				Maler.scheibe(c, Vector2(m["p"].x + d, boden(e) - 12), 2.6, Color("fff36b"))
			continue
		Maler.maus(c, Vector2(m["p"].x, boden(e)), 1.0, bild_uhr + id, m["blick"], [Color("8f8790"), Color("a88a70"), Color("b9b2b8")][id % 3], m["rennt"])
	if _ich().get("traegt", false):
		var h := absf(sin(bild_uhr * 5.0)) * 10.0
		_zeiger(c, Vector2(1180, boden(2) - 100 - h))
		Maler.text(c, Vector2(1160, boden(2) - 150), "Wiese", 34, Color("9dff8a"), 220)
		Maler.text(c, Vector2(1160, boden(2) - 124), "nett, aber weit", 20, Color.WHITE, 220)
		_zeiger(c, Vector2(44, boden(2) - 100 - h))
		Maler.text(c, Vector2(56, boden(2) - 150), "Nachbar", 30, Color("ffb84f"), 200)
		Maler.text(c, Vector2(56, boden(2) - 124), "frech!", 20, Color.WHITE, 200)
	for nr in z["leute"]:
		var wer: Dictionary = z["leute"][nr]
		if not leute.has(wer["platz"]):
			continue
		var l: Dictionary = leute[wer["platz"]]
		var o := Vector2(l["p"].x, boden(l["p"].y))
		Maler.mensch(c, o, 1.12, wer["farbe"], {"zeit": bild_uhr, "blick": l["blick"], "laeuft": l["laeuft"], "traegt": l["traegt"], "arbeitet": l["anteil"] >= 0.0,
			"werkzeug": {1: "hammer", 2: "schwamm", 3: "schwamm", 6: "schwamm"}.get(int(l["arbeit"]), "")})
		Maler.text(c, o - Vector2(0, 116), wer["name"], 19, Color("ffe45c") if nr == ich else Color.WHITE, 200)
		if l["anteil"] >= 0.0:
			c.draw_arc(o - Vector2(0, 148), 14, 0, TAU, 28, Color(0, 0, 0, 0.45), 8)
			c.draw_arc(o - Vector2(0, 148), 14, -PI / 2.0, -PI / 2.0 + TAU * minf(l["anteil"], 1.0), 28, Color("8fff6a"), 6)
		if nr == ich and l["auftraege"] > 1:
			Maler.text(c, o - Vector2(-26, 141), "+%d" % (l["auftraege"] - 1), 20, Color("8fe0ff"))
	for t in teilchen:
		var a: float = clampf(t["zeit"] / t["lang"] * 1.6, 0.0, 1.0)
		var f := Color(t["farbe"], a)
		match t["art"]:
			"konfetti":
				c.draw_rect(Rect2(t["p"], Vector2(t["r"] * 1.6, t["r"] * absf(sin(t["zeit"] * 9.0)) + 2.0)), f)
			"glitzer":
				c.draw_line(t["p"] - Vector2(t["r"] * a, 0), t["p"] + Vector2(t["r"] * a, 0), f, 3)
				c.draw_line(t["p"] - Vector2(0, t["r"] * a), t["p"] + Vector2(0, t["r"] * a), f, 3)
			"blase":
				c.draw_arc(t["p"], t["r"], 0, TAU, 12, f, 2)
			"ring":
				c.draw_arc(t["p"], t["r"] * (1.6 - a), 0, TAU, 24, f, 4)
			"herz":
				for d in [-0.5, 0.5]:
					Maler.scheibe(c, t["p"] + Vector2(d * t["r"], 0), t["r"] * 0.56, f)
				c.draw_colored_polygon(PackedVector2Array([t["p"] + Vector2(-t["r"], 2), t["p"] + Vector2(t["r"], 2), t["p"] + Vector2(0, t["r"] * 1.4)]), f)
			_:
				Maler.scheibe(c, t["p"], t["r"], f)
	for s in sprueche:
		Maler.text(c, s["p"] - Vector2(0, s["zeit"] * 26.0), s["text"], int(s["gross"] * minf(0.5 + s["zeit"] * 5.0, 1.0)), Color(s["farbe"], minf((1.7 - s["zeit"]) * 2.5, 1.0)), 460)
	if not auswahl.is_empty():
		_male_auswahl(c)


func _zeiger(c: Node2D, o: Vector2) -> void:
	var h := absf(sin(bild_uhr * 6.0)) * 7.0
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-15, -22 - h), o + Vector2(15, -22 - h), o + Vector2(0, -h)]), Maler.DUNKEL)
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-10, -20 - h), o + Vector2(10, -20 - h), o + Vector2(0, -5 - h)]), Color("ffe45c"))


# Runde Knöpfe mit Bild, darunter ein Schildchen mit dem Namen, oben rechts die Anzahl
func _male_auswahl(c: Node2D) -> void:
	var schrift := ThemeDB.fallback_font
	for i in auswahl["wahl"].size():
		var w: Dictionary = auswahl["wahl"][i]
		var o := _wahl_ort(auswahl, i)
		var an: bool = w["an"]
		Maler.weich(c, o + Vector2(0, 10), Vector2(76, 74), Color(0.1, 0.05, 0.05, 0.6))
		Maler.ovalflaeche(c, o, Vector2(52, 52), Color.WHITE if an else Color("bdb4ab"), 2.0, 0.05)
		Maler.ovalflaeche(c, o, Vector2(46, 46), Color("fff0cf") if an else Color("cfc6bd"), 0.0)
		match w["bild"]:
			"lappen":
				Maler.loch(c, o + Vector2(0, 14), 1, 0.0)
			"brett":
				Maler.loch(c, o + Vector2(0, 14), 2, 0.0)
			"lebend", "tot":
				Maler.falle(c, o + Vector2(0, 16), 1.35, w["bild"], false, 0.0)
			"deko":
				for k in 6:
					Maler.ovalflaeche(c, o + Vector2.from_angle(k * TAU / 6.0) * 15.0, Vector2(11, 11), Color("ef7fa8"), 1.6)
				Maler.ovalflaeche(c, o, Vector2(9, 9), Color("ffe45c"), 1.6)
			"wand":
				Maler.kiste(c, Rect2(o + Vector2(-27, -21), Vector2(54, 42)), Color("d8a030"))
				c.draw_rect(Rect2(o + Vector2(-21, -15), Vector2(42, 30)), Color("8fd0f0"))
				Maler.scheibe(c, o + Vector2(9, -4), 6, Color("ffe45c"))
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-21, 15), o + Vector2(-6, -5), o + Vector2(9, 15)]), Color("4fae4a"))
			"teppich":
				Maler.ovalflaeche(c, o, Vector2(35, 15), Color("e8503a"), 2.0)
				Maler.oval(c, o, Vector2(25, 9.5), Color("ffd88a"))
				Maler.oval(c, o, Vector2(14, 5), Color("e8503a"))
			"girlande":
				for k in 4:
					var q := o + Vector2(-30 + k * 20, -10 + sin(k * PI / 3.0) * 8.0)
					Maler.flaeche_eckig(c, [q + Vector2(-9, 0), q + Vector2(9, 0), q + Vector2(0, 20)], Maler.FARBEN[k * 2 + 1], 1.4)
		if not an:
			Maler.scheibe(c, o, 47, Color(0.75, 0.7, 0.66, 0.55))
		# Schildchen: immer mittig unter dem Kreis und immer gleich hoch
		var text: String = w["t"]
		var breit := maxf(schrift.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 22.0, 84.0)
		c.draw_style_box(UI.kasten(Color("3a2416"), 13, Color("ffe0a0") if an else Color("a89c90"), 2), Rect2(o + Vector2(-breit / 2.0, 50), Vector2(breit, 29)))
		c.draw_string(schrift, o + Vector2(-breit / 2.0, 71), text, HORIZONTAL_ALIGNMENT_CENTER, breit, 19, Color.WHITE if an else Color("c8bdb2"))
		if w["zahl"] >= 0:
			Maler.ovalflaeche(c, o + Vector2(38, -36), Vector2(16, 16), Color("ff4f79") if an else Color("8a8078"), 2.4)
			c.draw_string(schrift, o + Vector2(22, -28.5), str(w["zahl"]), HORIZONTAL_ALIGNMENT_CENTER, 32, 22, Color.WHITE)


# =================================================================
#  MALEN: ANZEIGEN
# =================================================================

func _zeit(sekunden: float) -> String:
	var s := maxi(int(ceil(sekunden)), 0)
	return "%d:%02d" % [int(s / 60.0), s % 60]


func _male_hud() -> void:
	var g := hud.size
	if not tabelle.is_empty():
		_male_ergebnis(g)
		return
	# Pause und Uhr
	hud.draw_circle(Vector2(54, 48), 34, Color(0.23, 0.14, 0.09, 0.65))
	for d in [-12.0, 4.0]:
		hud.draw_rect(Rect2(54 + d, 33, 8, 30), Color.WHITE)
	var rest := dauer - maxf(uhr, 0.0)
	Maler.text(hud, Vector2(104, 64), _zeit(rest), 46, Color.WHITE if rest > 30.0 or fmod(bild_uhr, 0.6) < 0.3 else Color("ff6a5a"))
	# Wie sauber ist unser Haus?
	var sauber: int = z["sauber"]
	var b := 440.0
	var x := g.x / 2.0 - b / 2.0
	hud.draw_style_box(UI.kasten(Color(0.23, 0.14, 0.09, 0.8), 18, Color.WHITE, 3), Rect2(x - 4, 10, b + 8, 44))
	var farbe := Color("d8503a").lerp(Color("5fd84f"), sauber / 100.0)
	hud.draw_style_box(UI.kasten(farbe, 14, farbe.lightened(0.3), 2), Rect2(x + 2, 16, maxf((b - 4) * sauber / 100.0, 28), 32))
	Maler.text(hud, Vector2(g.x / 2.0, 43), ("Haus des Tages: %d %% sauber" % sauber) if tages else "Familie %s: %d %% sauber" % [Partie.FAMILIEN[familie], sauber], 25, Color.WHITE, b)
	# Taler
	var t := Vector2(g.x - 118, 40)
	hud.draw_circle(t, 21, Color("b87a10"))
	hud.draw_circle(t, 17, Color("ffd23f"))
	Maler.text(hud, t + Vector2(0, 9), "T", 24, Color("b87a10"), 40, Color("ffe88a"))
	Maler.text(hud, t + Vector2(32, 15), str(z["taler"]), 42, Color("ffe45c"))
	# Die anderen Familien
	var y := 92.0
	for f in stand:
		if f == familie:
			continue
		var s: Dictionary = stand[f]
		hud.draw_style_box(UI.kasten(Color(0.23, 0.14, 0.09, 0.72), 12, Maler.FAMILIEN_FARBEN[f], 3), Rect2(g.x - 216, y, 202, 52))
		Maler.text(hud, Vector2(g.x - 204, y + 22), Partie.FAMILIEN[f], 20)
		Maler.text(hud, Vector2(g.x - 74, y + 22), "%d %%" % s["sauber"], 20, Color("ffe45c"))
		hud.draw_rect(Rect2(g.x - 204, y + 32, 178, 9), Color(0, 0, 0, 0.5))
		hud.draw_rect(Rect2(g.x - 204, y + 32, 178.0 * s["sauber"] / 100.0, 9), Maler.FAMILIEN_FARBEN[f])
		y += 60.0
	if tages:   # Die Besten von heute als Geister: So sauber war es bei ihnen nach derselben Zeit
		for i in mini(Rangliste.liste.size(), 4):
			var geist: Dictionary = Rangliste.liste[i]
			var k: Array = geist.get("kurve", [])
			var s: float = k[clampi(int(maxf(uhr, 0.0) / 5.0), 0, k.size() - 1)] if not k.is_empty() else 0.0
			var f: Color = Maler.FAMILIEN_FARBEN[i % 5]
			hud.draw_style_box(UI.kasten(Color(0.23, 0.14, 0.09, 0.6), 12, Color(f, 0.8), 3), Rect2(g.x - 216, y, 202, 52))
			Maler.text(hud, Vector2(g.x - 204, y + 22), "%d. %s" % [i + 1, geist["name"].left(9)], 18)
			Maler.text(hud, Vector2(g.x - 70, y + 22), "%d %%" % s, 19, Color("ffe45c"))
			hud.draw_rect(Rect2(g.x - 204, y + 32, 178, 9), Color(0, 0, 0, 0.5))
			hud.draw_rect(Rect2(g.x - 204, y + 32, 178.0 * s / 100.0, 9), f)
			y += 60.0
	# "Schneller!"
	if _ich().get("anteil", -1.0) >= 0.0:
		var o := _schneller_ort(g)
		var r := 82.0 + 5.0 * sin(bild_uhr * 10.0) - gedrueckt * 12.0
		hud.draw_circle(o + Vector2(0, 7), r, Color("8a1f3a"))
		hud.draw_circle(o, r, Color("ff4f79"))
		hud.draw_arc(o, r, 0, TAU, 48, Color.WHITE, 6)
		hud.draw_arc(o, r - 12, -PI / 2.0, -PI / 2.0 + TAU * minf(_ich()["anteil"], 1.0), 48, Color("8fff6a"), 9)
		Maler.text(hud, o + Vector2(0, 10), "Schneller!", 29, Color.WHITE, 200)
	elif uhr > 0.0 and uhr < 60.0:   # kleine Hilfe am Anfang
		Maler.text(hud, Vector2(g.x / 2.0, g.y - 22.0), tipps[int(uhr / 10.0) % tipps.size()], 26, Color("ffe45c"), g.x)
	# Große Schrift in der Mitte
	var m := Vector2(g.x / 2.0, g.y * 0.42)
	if uhr < 0.0:
		var zahl := int(ceil(-uhr))
		if zahl > 3:
			Maler.text(hud, m, "Mäuse-Alarm!", 96, Color("ffe45c"), g.x)
			Maler.text(hud, m + Vector2(0, 70), "Stopfen, fangen, putzen, schmücken!", 42, Color.WHITE, g.x)
			if not tages and dauer <= 240.0:
				Maler.text(hud, m + Vector2(0, 124), Bestenliste.rekord_text(), 32, Color("ffd21f"), g.x)
		else:
			Maler.text(hud, m + Vector2(0, 50), str(zahl), int(150 + 80 * fposmod(-uhr, 1.0)), Color("ffe45c"), g.x)
	elif uhr < 0.9:
		Maler.text(hud, m + Vector2(0, 30), "LOS!", int(150 + 60 * uhr), Color("8fff6a"), g.x)
	elif ansage_uhr < 2.6:
		Maler.text(hud, m, ansage, int((86 if ansage.length() < 14 else 50) * minf(0.6 + ansage_uhr * 3.0, 1.0)), Color(Color("ffe45c"), minf((2.6 - ansage_uhr) * 3.0, 1.0)), g.x)
	if pause_offen:
		hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.15, 0.08, 0.05, 0.75))
		Maler.text(hud, Vector2(g.x / 2.0, g.y / 2.0 - 230.0), "Pause" if not Spiel.ist_online() else "Menü", 76, Color("ffe45c"), 700)


# Erst "Eine Woche später", dann die vier Preise nacheinander, dann rutscht der Sieger nach oben
func _male_ergebnis(g: Vector2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.17, 0.1, 0.22, minf(tabelle_uhr * 2.0, 0.93)))
	var t := tabelle_uhr
	if t < 2.6:
		Maler.text(hud, Vector2(g.x / 2.0, g.y * 0.45), "Zeit um!" if t < 1.0 else "Eine Woche später ...", 90 if t < 1.0 else 72, Color("ffe45c"), g.x)
		if t > 1.0:
			for i in 9:
				Maler.maus(hud, Vector2(fposmod(t * 420.0 - i * 90.0, g.x + 900.0) - 100.0, g.y * 0.68), 1.7, bild_uhr + i)
		return
	t -= 2.6
	var links := g.x / 2.0 - 600.0
	var spalten := ["schnell", "dauerhaft", "nett", "schoen"]
	var fertig := t > 5.2
	var hoch := minf(108.0, 470.0 / tabelle.size())
	var titel := "Familie %s gewinnt!" % Partie.FAMILIEN[tabelle[0]["familie"]] if fertig else "Wer hat das schönste Haus?"
	if tages:
		titel = "Haus des Tages"
		if fertig and rang.has("platz"):
			titel = "Platz %d heute!" % rang["platz"] if rang.get("verbessert", true) else "Heute wart ihr schon mal besser!"
	Maler.text(hud, Vector2(g.x / 2.0, 62), titel, 54, Color("ffe45c"), g.x)
	for k in 4:
		Maler.text(hud, Vector2(links + 390 + k * 180, 112), ["Schnell", "Dauerhaft", "Nett", "Schön"][k], 28, Color.WHITE, 180)
	Maler.text(hud, Vector2(links + 1110, 112), "Punkte", 28, Color("ffe45c"), 180)
	var reihe := range(tabelle.size())
	reihe.sort_custom(func(a, b): return tabelle[a]["familie"] < tabelle[b]["familie"])
	for i in tabelle.size():
		var w: Dictionary = tabelle[i]
		var auf := smoothstep(5.0, 5.8, t)
		var y := 126.0 + lerpf(reihe.find(i), i, auf) * hoch
		var mitte := y + hoch / 2.0
		var farbe: Color = Maler.FAMILIEN_FARBEN[w["familie"]]
		hud.draw_style_box(UI.kasten(Color(farbe.darkened(0.45), 0.92), 18, Color("ffe45c") if i == 0 and fertig else farbe, 5 if w["familie"] == familie else 2), Rect2(links, y, 1200, hoch - 8))
		Maler.text(hud, Vector2(links + 20, mitte - 4), Partie.FAMILIEN[w["familie"]] if not tages else "Euer Haus", 30, Color("ffe45c") if w["familie"] == familie else Color.WHITE)
		for n in mini(w["leute"].size(), 6):
			Maler.mensch(hud, Vector2(links + 36 + n * 34, y + hoch - 14), minf(hoch / 210.0, 0.45), w["leute"][n]["farbe"], {"zeit": bild_uhr + n, "laeuft": i == 0 and fertig})
		for k in 4:
			var da := clampf(t - k * 1.15, 0.0, 1.0)
			if da <= 0.0:
				continue
			var x := links + 390 + k * 180
			var wert: int = w[spalten[k]]
			hud.draw_rect(Rect2(x - 70, mitte + 2, 140, 10), Color(0, 0, 0, 0.45))
			hud.draw_rect(Rect2(x - 70, mitte + 2, 140.0 * wert / 100.0 * da, 10), Color("8fff6a") if wert > 60 else (Color("ffd23f") if wert > 30 else Color("ff7a5a")))
			Maler.text(hud, Vector2(x, mitte - 6), str(int(wert * da)), 32, Color.WHITE, 160)
			var satz: String = ["sauber nach %s" % _zeit(w["sauber_zeit"]) if w["sauber_zeit"] >= 0.0 else "nie ganz sauber",
				"keine Maus mehr!" if w["spaeter"] == 0 else ("wieder 1 Maus" if w["spaeter"] == 1 else "wieder %d Mäuse" % w["spaeter"]),
				"%d frei, %d platt%s" % [w["frei"], w["erledigt"], ", %d rüber" % w["rueber"] if w["rueber"] > 0 else ""],
				"%d mal geputzt" % w["geputzt"]][k]
			Maler.text(hud, Vector2(x, mitte + 34), satz, 18, Color(1, 1, 1, 0.9), 200)
		if t > 4.7:
			Maler.text(hud, Vector2(links + 1110, mitte + 14), str(w["summe"]), 50, Color("ffe45c"), 180)
	if tages and fertig:
		_male_rangliste(g)
	if fertig:
		for i in 40:
			var o := Vector2(fposmod(i * 197.0 + sin(bild_uhr + i) * 30.0, g.x), fposmod(bild_uhr * (90.0 + i * 5.0) + i * 83.0, g.y + 40.0) - 20.0)
			hud.draw_rect(Rect2(o, Vector2(12, 4.0 + 8.0 * absf(sin(bild_uhr * 5.0 + i)))), Maler.FARBEN[i % 10])


# Die besten Familien von heute (zwei Spalten)
func _male_rangliste(g: Vector2) -> void:
	if Rangliste.liste.is_empty():
		Maler.text(hud, Vector2(g.x / 2.0, 400), rang.get("fehler", "Ich hole die Rangliste ..."), 34, Color.WHITE, g.x)
		return
	for i in mini(Rangliste.liste.size(), 10):
		var e: Dictionary = Rangliste.liste[i]
		var o := Vector2(g.x / 2.0 - 600.0 + int(i / 5.0) * 606.0, 262 + (i % 5) * 64.0)
		var meins: bool = int(rang.get("platz", 0)) == i + 1
		hud.draw_style_box(UI.kasten(Color(0.3, 0.2, 0.36, 0.95), 14, Color("ffe45c") if meins else Color(1, 1, 1, 0.25), 4 if meins else 2), Rect2(o, Vector2(594, 56)))
		Maler.text(hud, o + Vector2(18, 38), "%d." % (i + 1), 28)
		Maler.text(hud, o + Vector2(76, 38), e["name"], 28, Color("ffe45c") if meins else Color.WHITE)
		Maler.text(hud, o + Vector2(330, 37), "%d %s" % [e["leute"], "Leute" if e["leute"] > 1 else "Person"], 21, Color(1, 1, 1, 0.8))
		Maler.text(hud, o + Vector2(524, 40), str(int(e["punkte"])), 34, Color("9dff8a"), 120)


# =================================================================
#  KNÖPFE: PAUSE UND ERGEBNIS
# =================================================================

func _leere_knoepfe() -> void:
	for k in knoepfe.get_children():
		k.queue_free()


func _ergebnis_knoepfe() -> void:
	if not is_inside_tree() or tabelle.is_empty():
		return
	if knoepfe.get_child_count() == 0:
		Spiel.ton("sieg" if tages or tabelle[0]["familie"] == familie else "frei")
	_leere_knoepfe()
	if Spiel.ist_online():
		if Netz.bin_chef():
			UI.knopf(knoepfe, "Zur Lobby", Rect2(300, 612, 300, 88), Color("2f8fd8"), 36, func(): Netz.wuensche("lobby"))
			UI.knopf(knoepfe, "Nochmal!", Rect2(630, 612, 350, 88), Color("ff4f79"), 44, func(): Netz.wuensche("start"))
		else:
			UI.schild(knoepfe, "Gleich geht es weiter ...", Rect2(240, 612, 720, 88), 38)
			UI.knopf(knoepfe, "Raus", Rect2(1010, 616, 200, 80), Color("2f8fd8"), 32, _raus)
	else:
		UI.knopf(knoepfe, "Zum Start", Rect2(300, 612, 300, 88), Color("2f8fd8"), 36, _raus)
		UI.knopf(knoepfe, "Nochmal!", Rect2(630, 612, 350, 88), Color("ff4f79"), 44, func(): Spiel.partie.start())


func _oeffne_pause() -> void:
	if pause_offen:
		return
	pause_offen = true
	auswahl = {}
	if not Spiel.ist_online():   # online machen die anderen weiter
		Spiel.pause = true
	UI.knopf(knoepfe, "Weiter", Rect2(440, 200, 400, 104), Color("ff4f79"), 46, _schliesse_pause)
	var m := UI.knopf(knoepfe, "", Rect2(440, 326, 192, 96), Color("b8703a"), 28, func(): Spiel.setze_musik(not Spiel.musik_an))
	var t := UI.knopf(knoepfe, "", Rect2(648, 326, 192, 96), Color("b8703a"), 28, func(): Spiel.setze_toene(not Spiel.toene_an))
	var beschrifte := func():
		m.text = "Musik an" if Spiel.musik_an else "Musik aus"
		t.text = "Töne an" if Spiel.toene_an else "Töne aus"
	m.pressed.connect(beschrifte)
	t.pressed.connect(beschrifte)
	beschrifte.call()
	UI.knopf(knoepfe, "Raus hier", Rect2(440, 444, 400, 96), Color("2f8fd8"), 40, _raus)


func _schliesse_pause() -> void:
	if pause_offen:
		pause_offen = false
		Spiel.pause = false
		_leere_knoepfe()


func _raus() -> void:
	Spiel.pause = false
	if Spiel.ist_online():
		Netz.trenne()
	else:
		Spiel.beende_alleine()
	get_tree().change_scene_to_file("res://menu.tscn")
