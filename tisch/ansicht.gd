extends Node2D
# DER ESSTISCH auf dem Bildschirm: Ich sitze vorne, alle anderen und Oma gegenüber.
# Die Regeln stehen in partie.gd. Hier wird nur gemalt und gemeldet, was gedrückt wird.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Rekordtafel := preload("res://rekordtafel.gd")
const Kino := preload("res://kino.gd")
const Partie := preload("res://partie.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN! (Vorschläge für Ausnahmen)
# ================================================================
var ideen := ["Oma will ein Foto vom Nachtisch.", "Ich muss googeln, ob Dinos Spaghetti mochten.",
	"Mein Handy friert und braucht einen warmen Teller.", "Wir brauchen dringend Tischmusik.",
	"Ich muss nachschauen, wer recht hat.", "Es ist ein Notfall: Die Katze hat geschrieben.",
	"Ich will den schönsten Klecks fotografieren.", "Ich muss Opa zeigen, wie man ein Video macht.",
	"Ich habe schon drei Erbsen gegessen!", "Wir müssen den nächsten Urlaub planen."]
var bildschirm := ["Katzenvideo Nr. 412", "Hund fährt Skateboard", "Ente trägt Hut", "Pfannkuchen-Rekord", "Hamster im Weltall"]
# ================================================================

const TISCH := Vector2(640, 560)
const TISCH_R := Vector2(790, 310)

var regel = Partie.new()       # nur zum Nachschlagen der Punkte und Zeiten
var platz := 0
var gaeste := []               # {"nr", "name", "farbe"}
var werte := []                # pro Gast: {"punkte", "teller", "geschafft", "handy", "korb", "erlaubt", "isst"}
var uhr := 0.0
var gang := 0
var gang_dauer := 60.0
var oma_wen := -1
var oma_phase := 0
var oma_blick := Vector2.DOWN
var dunkel := 0.0
var verdient := 0.0
var nachricht := 0.0
var sperre := 0.0
var kein_antrag := false
var bild_uhr := 0.0

var antrag := {}               # läuft gerade der Familienrat? {"platz", "text", "alle", "uhr", "gestimmt", "urteil"}
var regeln := []
var herzen := []               # auf meinem Handy: {"p", "zeit", "r"}
var teilchen := []
var sprueche := []
var ansage := ""
var ansage_uhr := 9.0
var ansage_farbe := Color("ffe45c")
var wackeln := 0.0
var haelt_handy := false
var handy_finger := -99
var letzte_zahl := 9
var happs_druck := 0.0
var ton_uhr := 0.0
var tabelle := []
var tabelle_uhr := 0.0
var rekord_gebrochen := false
var mein_ergebnis := 0
var pause_offen := false
var schreibt := false
var entwurf := ""              # angefangene Ausrede (falls der Familienrat dazwischenkommt)
var video := 0

var welt: Node2D
var ebenen := {}               # siehe _baue_welt()
var kino                       # malt die Figuren, siehe kino.gd (die letzte Nummer ist Oma)
var hud_figuren: Control
var hud: Control
var knoepfe: Control
var antrag_knopf: Button


func _ready() -> void:
	var d: Dictionary = Spiel.spiel_daten
	platz = d["platz"]
	gaeste = d["gaeste"]
	uhr = d["uhr"]
	gang_dauer = d["gang_dauer"]
	for g in gaeste:
		werte.append({"punkte": 0, "teller": 0.0, "geschafft": 0, "handy": -1.0, "korb": 0.0, "erlaubt": 0.0, "isst": 0.0})
	Bestenliste.hole()
	_baue_welt()
	var ebene := CanvasLayer.new()
	add_child(ebene)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_male_hud)
	ebene.add_child(hud)
	hud_figuren = Control.new()
	hud_figuren.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_figuren.material = Kino.klebstoff()
	hud_figuren.draw.connect(_male_hud_figuren)
	ebene.add_child(hud_figuren)
	knoepfe = Control.new()
	knoepfe.size = Vector2(1280, 720)
	knoepfe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(knoepfe)
	Spiel.nachricht_da.connect(_nachricht)
	Netz.raum_neu.connect(func():
		if is_inside_tree() and not tabelle.is_empty() and knoepfe.get_child_count() > 0:
			_ergebnis_knoepfe())
	Spiel.musik("musik_spiel")
	_spiel_knoepfe()


func _rand() -> Vector2:
	return ((get_viewport_rect().size - Vector2(1280, 720)) / 2.0).round()


# Wo ein Gast sitzt (Tischkante vor ihm). Oma sitzt in der Mitte, ich selbst unten.
func _ort(wer: int) -> Vector2:
	var andere := range(gaeste.size())
	andere.erase(platz)
	var i := andere.find(wer)
	var links := ceili(andere.size() / 2.0)
	var x: float
	if i < links:
		x = 640.0 - 145.0 - (links - 1 - i) * minf(118.0, 440.0 / maxf(links - 1, 1))
	else:
		x = 640.0 + 145.0 + (i - links) * minf(118.0, 440.0 / maxf(andere.size() - links - 1, 1))
	return Vector2(x, _kante(x))


func _kante(x: float) -> float:
	return TISCH.y - TISCH_R.y * sqrt(maxf(1.0 - pow((x - TISCH.x) / TISCH_R.x, 2.0), 0.0))


func _oma_ort() -> Vector2:
	return Vector2(640, _kante(640))


# =================================================================
#  NACHRICHTEN VON DER PARTIE
# =================================================================

func _nachricht(art: String, d: Dictionary) -> void:
	if not is_inside_tree():
		return
	match art:
		"oma":
			Spiel.ton("hm", 1.0 if d["wen"] != platz else 0.85)
			if d["wen"] == platz and werte[platz]["handy"] >= 0.0:
				Spiel.brumm(80)
		"oma_weg":
			_sage_an("Oma holt den Nachtisch-Löffel. Sie ist kurz weg!" if gang > 0 else "Oma holt das Salz. Sie ist kurz weg!", Color("9dff8a"))
			Spiel.ton("tuer")
		"dunkel":
			_sage_an("Stromausfall!", Color("8fe0ff"))
			Spiel.ton("strom")
		"klingel":
			if werte[platz]["handy"] < 0.0:
				Spiel.ton("summ")
				Spiel.brumm(120)
		"laut":
			_spruch(_oder_ich(d["platz"]) - Vector2(0, 130), "DÜDELDÜ!", Color("ff9f4f"), 34)
			Spiel.ton("klingelton")
		"gelesen":
			_spruch(_handy_ort() + Vector2(0, -60), "Nachricht gelesen! +%d" % d["plus"], Color("9dff8a"), 28)
			Spiel.ton("stern")
		"teller":
			if d["platz"] == platz:
				_spruch(Vector2(640, 520), "Satt!" if d["satt"] else "Aufgegessen!", Color("9dff8a"), 40)
				Spiel.ton("teller")
		"erwischt":
			_erwischt(d)
		"falsch":
			var o := _oder_ich(d["wen"])
			_spruch(o - Vector2(0, 130), "Ich hab gar nix gemacht!", Color.WHITE, 26)
			if d["wer"] == platz:
				_sage_an("Falscher Alarm! -%d" % d["minus"], Color("ff9f4f"))
				Spiel.ton("falsch")
			elif d["wen"] == platz:
				_sage_an("%s verdächtigt dich!" % gaeste[d["wer"]]["name"], Color.WHITE)
		"antrag":
			_handy(false)
			antrag = {"platz": d["platz"], "text": d["text"], "alle": d["alle"], "uhr": d["zeit"], "waehler": d["waehler"], "gestimmt": {}, "urteil": {}}
			Spiel.ton("gong")
			_rat_knoepfe()
		"gestimmt":
			if not antrag.is_empty():
				antrag["gestimmt"][d["platz"]] = true
				Spiel.ton("klick", 0.8)
		"urteil":
			if antrag.is_empty():
				antrag = {"platz": d["platz"], "text": d["text"], "alle": d["alle"], "gestimmt": {}}
			antrag["urteil"] = d
			antrag["uhr"] = d["zeit"]
			_leere_knoepfe()
			if d["genehmigt"]:
				regeln.append(d["text"])
				Spiel.ton("jubel")
				_konfetti(40)
			else:
				Spiel.ton("abgelehnt")
		"gang":
			antrag = {}
			gang = d["gang"]
			uhr = d["uhr"]
			_handy(false)
			schreibt = false
			if not pause_offen:
				_spiel_knoepfe()
			Spiel.ton("jubel" if platz in d["brave"] else "gong")
			if platz in d["brave"]:
				_spruch(Vector2(640, 560), "Brav gewesen! +%d" % d["plus"], Color("9dff8a"), 40)
		"gegangen":
			if d["platz"] < gaeste.size():
				gaeste[d["platz"]]["nr"] = 0
		"ergebnis":
			_handy(false)
			antrag = {}
			schreibt = false
			_schliesse_pause()
			_leere_knoepfe()
			tabelle = d["tabelle"]
			regeln = d["regeln"]
			for t in tabelle:
				if t["nr"] == Spiel.meine_nr():
					mein_ergebnis = maxi(t["punkte"], 0)
					Bestenliste.melde(Spiel.mein_name, mein_ergebnis, _rekord_da)
			tabelle_uhr = 0.0
			for i in tabelle.size():
				kino.setze(i, func(c, o, teil): Maler.gast(c, o, 1.0, tabelle[i]["farbe"], {"zeit": bild_uhr + i, "jubel": i == 0, "handy": -1.0, "teil": teil}))
			Spiel.ton("gong")
			get_tree().create_timer(4.5).timeout.connect(_ergebnis_knoepfe)


# Die Bestenliste hat geantwortet: erst das Ergebnis anschauen, dann kommt die Rekord-Tafel
func _rekord_da(antwort: Dictionary) -> void:
	if antwort.has("platz") and is_inside_tree():
		get_tree().create_timer(6.0).timeout.connect(func():
			if is_inside_tree() and not tabelle.is_empty():
				Rekordtafel.oeffne(knoepfe, antwort, Spiel.mein_name, mein_ergebnis))


# Wen aus der Bestenliste kann ich gerade einholen? Und Jubel, wenn der Rekord fällt
func _male_rekord_jagd(o: Vector2, punkte: int) -> void:
	if Bestenliste.rekord().is_empty():
		return
	var n: Dictionary = Bestenliste.naechster(punkte)
	hud.draw_style_box(UI.kasten(Color(0.16, 0.13, 0.25, 0.78), 14, Color("ffd21f"), 2), Rect2(o - Vector2(112, 23), Vector2(224, 32 if n.is_empty() else 54)))
	if n.is_empty():
		Maler.text(hud, o, "NEUER REKORD!", 23, Color("9dff8a") if fmod(bild_uhr, 0.6) < 0.3 else Color("ffe45c"), 240)
		if not rekord_gebrochen:
			rekord_gebrochen = true
			_sage_an("NEUER REKORD!", Color("ffd21f"))
			_konfetti(40)
			Spiel.ton("jubel")
	else:
		Maler.text(hud, o, "%s: %d" % ["Rekord" if n["platz"] == 1 else "Nächstes Ziel", int(n["punkte"])], 20, Color("ffd21f"), 220)
		Maler.text(hud, o + Vector2(0, 22), "%s (Platz %d)" % [n["name"], n["platz"]], 17, Color.WHITE, 220)


func _oder_ich(wer: int) -> Vector2:
	return Vector2(640, 600) if wer == platz else _ort(wer)


func _erwischt(d: Dictionary) -> void:
	var wer: String = "Oma" if d["von"] < 0 else gaeste[d["von"]]["name"]
	var o := _oder_ich(d["platz"])
	for i in 10:
		_teil(o - Vector2(0, 80), Vector2.from_angle(i * TAU / 10.0) * 230.0, Color("ff4f5f") if i % 2 else Color("ffe45c"), 9, 0.5)
	if d["platz"] == platz:
		verdient = 0.0
		_handy(false)
		_sage_an("%s hat dich erwischt! -%d" % [wer, d["weg"]], Color("ff6a6a"))
		wackeln = 16.0
		Spiel.ton("erwischt")
		Spiel.brumm(250)
	else:
		_spruch(o - Vector2(0, 130), "ERWISCHT!", Color("ff6a6a"), 32)
		if d["von"] == platz:
			_sage_an("Erwischt! +%d" % d["plus"], Color("9dff8a"))
			Spiel.ton("petz")
		else:
			Spiel.ton("erwischt", 1.3)


func _sage_an(t: String, farbe: Color) -> void:
	ansage = t
	ansage_uhr = 0.0
	ansage_farbe = farbe


func _spruch(o: Vector2, t: String, farbe: Color, gross: int) -> void:
	if sprueche.size() < 10:
		sprueche.append({"p": Vector2(clampf(o.x, 140, 1140), maxf(o.y, 90)), "text": t, "zeit": 0.0, "farbe": farbe, "gross": gross})


func _teil(p: Vector2, v: Vector2, farbe: Color, r: float, zeit: float, art := "punkt") -> void:
	if teilchen.size() < 120:
		teilchen.append({"p": p, "v": v, "farbe": farbe, "r": r, "zeit": zeit, "lang": zeit, "art": art})


func _konfetti(n: int) -> void:
	for i in n:
		_teil(Vector2(randf_range(0, 1280), randf_range(-60, 200)), Vector2(randf_range(-60, 60), randf_range(20, 160)), Maler.FARBEN[i % 10], randf_range(5, 10), 2.2, "konfetti")


# =================================================================
#  EINGABE
# =================================================================

func _happs_ort(g: Vector2) -> Vector2:
	return Vector2(132, g.y - 132)


func _handyknopf_ort(g: Vector2) -> Vector2:
	return Vector2(g.x - 132, g.y - 132)


func _handy_ort() -> Vector2:   # wo mein Handy auf dem Bildschirm liegt (in Tisch-Koordinaten)
	return Vector2(770, 470)


func _input(event: InputEvent) -> void:
	# Finger: jeder zählt einzeln, damit man das Handy halten und gleichzeitig Herzen antippen kann
	if event is InputEventScreenTouch:
		if event.pressed:
			_gedrueckt(event.position, event.index)
		elif event.index == handy_finger:
			_handy(false)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:
			_gedrueckt(event.position, -1)
		elif handy_finger == -1:
			_handy(false)
	elif event is InputEventKey and not event.echo and not schreibt:
		match event.keycode:
			KEY_SPACE:
				if event.pressed:
					_happs()
			KEY_H, KEY_SHIFT:
				if event.pressed:
					handy_finger = -2
				_handy(event.pressed)
			KEY_ESCAPE:
				if event.pressed and tabelle.is_empty():
					if pause_offen:
						_schliesse_pause()
						_spiel_knoepfe()
					else:
						_oeffne_pause()


func _notification(was: int) -> void:   # Fenster gewechselt: Finger ist sicher weg
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_handy(false)


func _gedrueckt(p: Vector2, finger: int) -> void:
	if pause_offen or schreibt or not tabelle.is_empty():
		return
	var g := get_viewport_rect().size
	if p.distance_to(Vector2(54, 48)) < 50.0:
		_oeffne_pause()
		return
	if uhr < 0.0 or not antrag.is_empty():
		return
	if p.distance_to(_handyknopf_ort(g)) < 120.0:
		handy_finger = finger
		_handy(true)
		return
	if p.distance_to(_happs_ort(g)) < 120.0:
		_happs()
		return
	var t := p - _rand()
	if haelt_handy and Rect2(_handy_ort() - Vector2(150, 230), Vector2(300, 460)).has_point(t):
		for h in herzen:
			if t.distance_to(h["p"]) < 48.0:
				herzen.erase(h)
				Spiel.tue("herz")
				Spiel.ton("stern", randf_range(1.0, 1.4))
				for i in 5:
					_teil(h["p"], Vector2(randf_range(-120, 120), randf_range(-200, -60)), Color("ff4f79"), 7, 0.5, "herz")
				return
		return
	# Jemanden beschuldigen
	for i in gaeste.size():
		if i != platz and Rect2(_ort(i) - Vector2(56, 130), Vector2(112, 165)).has_point(t):
			if sperre <= 0.0:
				Spiel.tue("petz", {"platz": i})
				_teil(_ort(i) - Vector2(0, 60), Vector2.ZERO, Color("ff4f5f"), 46, 0.4, "ring")
			return


func _happs() -> void:
	if uhr < 0.0 or not antrag.is_empty() or haelt_handy or not tabelle.is_empty() or pause_offen:
		return
	if werte[platz]["geschafft"] >= regel.portionen:
		_spruch(Vector2(640, 520), "Uff, ich bin satt.", Color.WHITE, 30)
		return
	Spiel.tue("happs")
	happs_druck = 1.0
	if ton_uhr <= 0.0:
		ton_uhr = 0.2
		Spiel.ton("happs", randf_range(0.85, 1.2))


func _handy(an: bool) -> void:
	if not an:
		handy_finger = -99
	if an == haelt_handy:
		return
	if an and (werte[platz]["korb"] > 0.0 or uhr < 0.0 or not antrag.is_empty() or not tabelle.is_empty()):
		return
	haelt_handy = an
	herzen.clear()
	Spiel.tue("handy", {"an": an})
	if an:
		video = randi() % bildschirm.size()
		Spiel.ton("handy_an")
	else:
		if verdient >= 1.0:
			_spruch(Vector2(640, 540), "+%d gerettet" % int(verdient), Color("8fe0ff"), 32)
		Spiel.ton("handy_aus")


# =================================================================
#  JEDES BILD
# =================================================================

func _process(delta: float) -> void:
	if not Spiel.pause:
		bild_uhr += delta
		if antrag.is_empty():
			uhr += delta
		else:
			antrag["uhr"] -= delta
			if antrag["uhr"] < -0.3 and not antrag["urteil"].is_empty():
				antrag = {}
				_spiel_knoepfe()
	ansage_uhr += delta
	ton_uhr -= delta
	happs_druck = maxf(happs_druck - delta * 6.0, 0.0)
	wackeln = maxf(wackeln - delta * 30.0, 0.0)
	if not tabelle.is_empty():
		tabelle_uhr += delta
	_lies_werte()
	_zaehle_an()
	var ziel := Vector2.DOWN
	if oma_wen >= 0:
		ziel = (_oder_ich(oma_wen) - Vector2(0, 60) - (_oma_ort() - Vector2(0, 80))).normalized()
	oma_blick = oma_blick.lerp(ziel, 1.0 - exp(-9.0 * delta))
	if haelt_handy:
		if randf() < delta * 1.7 and herzen.size() < 4:
			herzen.append({"p": _handy_ort() + Vector2(randf_range(-95, 95), randf_range(-60, 150)), "zeit": 0.0})
		for h in herzen:
			h["zeit"] += delta
			h["p"].y -= 34.0 * delta
		herzen = herzen.filter(func(h): return h["zeit"] < 2.6)
	var bleiben := []
	for t in teilchen:
		t["zeit"] -= delta
		if t["zeit"] > 0.0:
			t["p"] += t["v"] * delta
			bleiben.append(t)
	teilchen = bleiben
	for s in sprueche:
		s["zeit"] += delta
	sprueche = sprueche.filter(func(s): return s["zeit"] < 1.7)
	if antrag_knopf != null and is_instance_valid(antrag_knopf):
		antrag_knopf.disabled = kein_antrag or uhr < 0.0
	hud.size = get_viewport_rect().size
	knoepfe.position = _rand()
	welt.position = _rand() + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * wackeln
	for name in ebenen:
		if not name in ["raum", "tisch"]:   # die bewegen sich nicht
			ebenen[name].queue_redraw()
	hud_figuren.queue_redraw()
	hud.queue_redraw()


func _lies_werte() -> void:
	var b := Spiel.bewegung()
	if b.size() < 9 + gaeste.size() * 7:
		return
	if absf(b[0] - uhr) > 0.4 and int(b[1]) == gang:
		uhr = b[0]
	oma_wen = int(b[2])
	oma_phase = int(b[3])
	dunkel = b[4]
	verdient = b[5]
	nachricht = b[6]
	sperre = b[7]
	kein_antrag = b[8] > 0.5
	for i in gaeste.size():
		var s := 9 + i * 7
		var w: Dictionary = werte[i]
		w["punkte"] = int(b[s])
		w["teller"] = b[s + 1]
		w["geschafft"] = int(b[s + 2])
		w["handy"] = b[s + 3]
		w["korb"] = b[s + 4]
		w["erlaubt"] = b[s + 5]
		w["isst"] = 0.35 if b[s + 6] > 0.5 else maxf(w["isst"] - get_process_delta_time(), 0.0)


func _zaehle_an() -> void:
	var zahl := int(ceil(-uhr))
	if zahl != letzte_zahl and zahl >= 0 and zahl < 4 and antrag.is_empty() and tabelle.is_empty():
		Spiel.ton("los" if zahl == 0 else "zaehlen")
	letzte_zahl = zahl


# =================================================================
#  MALEN: ESSZIMMER UND TISCH
# =================================================================
# Von hinten nach vorne, jedes ist ein eigener Knoten:
#   raum (Wand, Möbel) -> hinten (Fenster, Tafel, Lampe) -> koerper (Oma, Gäste mit Stuhl) -> tisch (Decke, Deko)
#   -> arme (mit Teller) -> vorne (Namen, Kerzen, mein Platz) -> dunkelheit
# raum und tisch bewegen sich nicht: Sie werden nur einmal auf eine Leinwand gemalt. Die Figuren kommen aus dem Kino.

const BUEHNE := Rect2(-460, -40, 2200, 800)   # so viel vom Zimmer passt auch auf das breiteste Handy

func _baue_welt() -> void:
	kino = Kino.new(gaeste.size() + 1)
	add_child(kino)
	for i in gaeste.size():
		kino.setze(i, _male_gast.bind(i))
	kino.setze(gaeste.size(), _male_oma)
	welt = Node2D.new()
	add_child(welt)
	var fein := clampf(get_window().size.y / 720.0, 1.0, 1.6)
	for name in ["raum", "hinten", "koerper", "tisch", "arme", "vorne"]:
		var n := Node2D.new()
		welt.add_child(n)
		ebenen[name] = n
		if name in ["raum", "tisch"]:
			var malen: Callable = _male_raum if name == "raum" else _male_tisch
			var bild: SubViewport = Kino.leinwand(self, BUEHNE.size, fein, func(c):
				c.position = -BUEHNE.position * fein
				malen.call(c))
			n.draw.connect(func(): n.draw_texture_rect(bild.get_texture(), BUEHNE, false))
		else:
			n.draw.connect(Callable(self, "_male_" + name).bind(n))
		if name in ["raum", "koerper", "tisch", "arme"]:
			n.material = Kino.klebstoff()
	var schatten := Node2D.new()
	schatten.draw.connect(_male_dunkelheit.bind(schatten))
	add_child(schatten)
	ebenen["dunkelheit"] = schatten


func _male_raum(c: Node2D) -> void:
	var l := -700.0   # der Raum ist breiter als jeder Bildschirm
	var b := 2680.0
	c.draw_polygon(PackedVector2Array([Vector2(l, -400), Vector2(l + b, -400), Vector2(l + b, 340), Vector2(l, 340)]),
		PackedColorArray([Color("2f7d78"), Color("2f7d78"), Color("4fa598"), Color("4fa598")]))
	for i in int(b / 64.0):   # Tapete mit Streifen und kleinen Ranken
		var x := l + i * 64.0
		c.draw_rect(Rect2(x, -400, 32, 740), Color(1, 1, 1, 0.045))
		for k in 7:
			var m := Vector2(x + 48.0, -90.0 + k * 64.0 + (i % 2) * 32.0)
			for d in [-1.0, 1.0]:
				Maler.ovalflaeche(c, m + Vector2(d * 5.0, 0), Vector2(4.6, 2.4), Color(1, 1, 1, 0.16), 0.0, 0.0)
			c.draw_line(m + Vector2(0, -9), m + Vector2(0, 9), Color(1, 1, 1, 0.14), 1.6)
	# Holzvertäfelung unten
	c.draw_rect(Rect2(l, 322, b, 500), Color("7a4a34"))
	c.draw_rect(Rect2(l, 322, b, 12), Color("c08a60"))
	c.draw_rect(Rect2(l, 334, b, 5), Color("55301f"))
	for i in int(b / 130.0):
		c.draw_rect(Rect2(l + 12 + i * 130, 352, 106, 240), Color("8a583e"))
		c.draw_rect(Rect2(l + 12 + i * 130, 352, 106, 240), Color("55301f"), false, 3.0)
	# Schrank mit Geschirr (sieht man auf breiten Handys)
	for x in [-205.0, 1345.0]:
		_male_schrank(c, Vector2(x, 340))
	# Familienfotos
	for f in [[420, 92, 0, 2], [505, 74, 5, 4], [1090, 146, 8, 6], [1172, 128, 3, 7]]:
		var r := Rect2(f[0] - 34, f[1] - 30, 68, 62)
		Maler.weich(c, r.get_center() + Vector2(5, 9), Vector2(52, 48), Color(0, 0, 0, 0.3))
		c.draw_rect(r.grow(5), Color("8a5a1f"))
		c.draw_rect(r.grow(3), Color("d8a040"))
		c.draw_rect(r, Color("f4ead2"))
		for k in 2:
			Maler.gast(c, Vector2(f[0] - 13 + k * 26, f[1] + 34), 0.36, f[2 + k], {"zeit": 1.0, "teil": "koerper"})
		c.draw_rect(Rect2(r.position.x - 5, r.end.y, 78, 5), Color("8a5a1f"))
	# Vorhänge am Fenster (das Fenster selbst malt _male_hinten, weil es Abend wird)
	c.draw_line(Vector2(78, 34), Vector2(352, 34), Color("d8a040"), 7.0, true)
	for x in [78.0, 352.0]:
		Maler.scheibe(c, Vector2(x, 34), 8, Color("f0c050"))
	Maler.weich(c, Vector2(640, 90), Vector2(520, 330), Color(1, 0.9, 0.6, 0.3))   # Lampenschein an der Wand


func _male_schrank(c: Node2D, o: Vector2) -> void:
	Maler.weich(c, o + Vector2(10, -120), Vector2(150, 190), Color(0, 0, 0, 0.3))
	c.draw_rect(Rect2(o + Vector2(-98, -262), Vector2(196, 272)), Color("6a3a22"))
	c.draw_rect(Rect2(o + Vector2(-88, -250), Vector2(176, 150)), Color("3a1f14"))
	c.draw_rect(Rect2(o + Vector2(-106, -272), Vector2(212, 16)), Color("8a5232"))
	for k in 2:
		c.draw_rect(Rect2(o + Vector2(-88, -178 + k * 74), Vector2(176, 7)), Color("8a5232"))
		for i in 4:
			var m := o + Vector2(-64 + i * 43, -200 + k * 74)
			Maler.ovalflaeche(c, m, Vector2(17, 19), [Color("fdfdff"), Color("bcd8f0")][(i + k) % 2], 1.5)
			c.draw_arc(m, 11, 0, TAU, 20, Color("5a8fd0"), 1.8, true)
	for d in [-1.0, 1.0]:
		c.draw_rect(Rect2(o + Vector2(-46 + d * 44 - 40, -90), Vector2(82, 92)), Color("8a5232"))
		c.draw_rect(Rect2(o + Vector2(-46 + d * 44 - 40, -90), Vector2(82, 92)), Color("4a2616"), false, 2.5)
		Maler.scheibe(c, o + Vector2(d * 8, -44), 4.5, Color("f0c050"))


func _male_fenster(c: Node2D) -> void:
	var spaet := clampf((gang + maxf(uhr, 0.0) / gang_dauer) / 3.0, 0.0, 1.0)
	var oben := Color("7fc4ee").lerp(Color("1b1c4a"), spaet)
	var unten := Color("ffe0a8").lerp(Color("5a3f7a"), spaet)
	c.draw_rect(Rect2(108, 50, 214, 146), Color("f4e8d0"))
	c.draw_polygon(PackedVector2Array([Vector2(118, 60), Vector2(312, 60), Vector2(312, 186), Vector2(118, 186)]), PackedColorArray([oben, oben, unten, unten]))
	Maler.scheibe(c, Vector2(268, 88 + 70 * minf(spaet * 1.6, 1.0)), 15, Color(Color("fff0a0"), 1.0 - spaet))
	if spaet > 0.45:   # Mond und Sterne
		var a := (spaet - 0.45) / 0.55
		Maler.scheibe(c, Vector2(160, 92), 14, Color(1, 1, 0.85, a))
		Maler.scheibe(c, Vector2(166, 88), 12, Color(oben, a))
		for i in 9:
			Maler.scheibe(c, Vector2(130 + (i * 53) % 172, 70 + (i * 29) % 70), 1.4 + 0.7 * sin(bild_uhr * 3.0 + i), Color(1, 1, 0.9, a))
	for i in 3:   # Hügel
		Maler.oval(c, Vector2(150 + i * 66, 192), Vector2(52, 26 + i * 5), Color("5a9a4a").lerp(Color("1f2f4a"), spaet).darkened(i * 0.08))
	c.draw_rect(Rect2(108, 184, 214, 14), Color("fff6e4"))
	c.draw_rect(Rect2(211, 58, 8, 128), Color("f4e8d0"))
	c.draw_rect(Rect2(116, 118, 198, 6), Color("f4e8d0"))
	for d in [-1.0, 1.0]:   # Vorhänge
		var x: float = 215.0 + d * 112.0
		var p := PackedVector2Array([Vector2(x + d * 24, 36), Vector2(x - d * 42, 36), Vector2(x - d * 28, 90), Vector2(x - d * 4, 142), Vector2(x - d * 14, 206), Vector2(x + d * 26, 206)])
		Maler.form(c, p, Color("d8503f"), 2.0, 0.12)
		for i in 3:
			c.draw_line(Vector2(x + d * (14 - i * 14), 40), Vector2(x + d * (16 - i * 7), 200), Color(0.4, 0.08, 0.08, 0.35), 3.0, true)
		c.draw_line(Vector2(x - d * 5, 142), Vector2(x + d * 25, 136), Color("f0c050"), 6.0, true)


func _male_hinten(c: Node2D) -> void:
	_male_fenster(c)
	_male_regeltafel(c, Vector2(872, 82))
	# Lampe über dem Tisch, sie schwingt ein bisschen
	var schwing := sin(bild_uhr * 0.9) * 0.03 + (sin(bild_uhr * 24.0) * 0.05 if dunkel > 8.0 else 0.0)
	var haken := Vector2(640, -60)
	var la := haken + Vector2(0, 92).rotated(schwing)
	c.draw_line(haken, la, Color("3a2a22"), 4.0, true)
	if dunkel <= 0.0:
		Maler.weich(c, la + Vector2(0, 26), Vector2(190, 120), Color(1, 0.93, 0.65, 0.55))
	Maler.flaeche(c, la, 1.0, [Vector2(-14, -16), Vector2(14, -16), Vector2(36, 6), Vector2(62, 24), Vector2(0, 30), Vector2(-62, 24), Vector2(-36, 6)], Color("e8503a"), 2.4)
	Maler.ovalflaeche(c, la + Vector2(0, 26), Vector2(58, 7), Color("fff2b8") if dunkel <= 0.0 else Color("4a4048"), 0.0, 0.0)


# Das malt das Kino: Stuhl und Körper kommen hinter den Tisch, Teller und Arme davor
func _male_gast(c: Node2D, o: Vector2, teil: String, i: int) -> void:
	if i == platz:
		return
	if teil == "koerper":
		_male_stuhl(c, o, 1.08)
	elif antrag.is_empty():   # im Familienrat ohne Teller
		var w: Dictionary = werte[i]
		Maler.teller(c, o + Vector2(0, 43), 0.74, gang, 1.0 - w["teller"] / 100.0 if w["geschafft"] < regel.portionen else 0.0, bild_uhr + i)
	Maler.gast(c, o, 1.0, gaeste[i]["farbe"], _aussehen(i, teil))


func _male_oma(c: Node2D, o: Vector2, teil: String) -> void:
	if teil == "koerper":
		_male_stuhl(c, o, 1.25)
	else:
		Maler.teller(c, o + Vector2(0, 42), 0.72, gang, 0.6, bild_uhr)
		Maler.glas(c, o + Vector2(62, 46), 0.8)
	if oma_phase != 3:   # sonst ist sie gerade kurz weg, nur der Stuhl ist da
		Maler.oma(c, o, 1.0, oma_phase, oma_blick, bild_uhr, teil)


func _male_koerper(c: Node2D) -> void:
	kino.zeige(c, gaeste.size(), _oma_ort(), 1.0, "koerper")
	for i in gaeste.size():
		if i != platz:
			kino.zeige(c, i, _ort(i), 0.92, "koerper")


func _male_arme(c: Node2D) -> void:
	for i in gaeste.size():
		if i != platz:
			kino.zeige(c, i, _ort(i), 0.92, "arme")
	kino.zeige(c, gaeste.size(), _oma_ort(), 1.0, "arme")


func _male_stuhl(c: Node2D, o: Vector2, s: float) -> void:
	for d in [-1.0, 1.0]:
		c.draw_line(o + Vector2(d * 39, 10) * s, o + Vector2(d * 36, -62) * s, Color("4a2616"), 9.0 * s, true)
		c.draw_line(o + Vector2(d * 39, 10) * s, o + Vector2(d * 36, -62) * s, Color("9a6038"), 5.5 * s, true)
	Maler.flaeche(c, o + Vector2(0, -56) * s, s, [Vector2(-42, -4), Vector2(0, -16), Vector2(42, -4), Vector2(38, 10), Vector2(0, 2), Vector2(-38, 10)], Color("a86a3e"), 2.0 * s)


# Wie ein Gast gerade aussieht (siehe Maler.gast)
func _aussehen(i: int, teil: String) -> Dictionary:
	var w: Dictionary = werte[i]
	return {"zeit": bild_uhr + i * 1.7, "handy": w["handy"], "erlaubt": w["erlaubt"] > 0.0, "isst": w["isst"] > 0.0, "tisch": true, "teil": teil,
		"traurig": w["korb"] > 0.0, "blick": sin(bild_uhr * 0.6 + i * 2.0) * 0.8, "dunkel": dunkel > 0.0, "essen": Maler.ESSEN_FARBEN[mini(gang, 2)]}


func _male_tisch(c: Node2D) -> void:
	Maler.weich(c, TISCH + Vector2(0, 40), TISCH_R * 1.12, Color(0.12, 0.05, 0.05, 0.55))
	Maler.ovalflaeche(c, TISCH + Vector2(0, 16), TISCH_R, Color("a89ab4"), 0.0)
	Maler.ovalflaeche(c, TISCH, TISCH_R, Color("fbf6ec"), 2.0, 0.035)
	# Karierte Bordüre, die dem Tischrand folgt
	for ring in 2:
		for i in 96:
			if (i + ring) % 2:
				continue
			var a := TAU * i / 96.0
			var e := TAU * (i + 1) / 96.0
			var r1 := TISCH_R - Vector2(16 + ring * 17, 9 + ring * 10)
			var r2 := TISCH_R - Vector2(33 + ring * 17, 19 + ring * 10)
			c.draw_colored_polygon(PackedVector2Array([TISCH + Vector2(cos(a), sin(a)) * r1, TISCH + Vector2(cos(e), sin(e)) * r1,
				TISCH + Vector2(cos(e), sin(e)) * r2, TISCH + Vector2(cos(a), sin(a)) * r2]), Color(0.86, 0.26, 0.2, 0.72))
	Maler.weich(c, Vector2(640, 420), Vector2(520, 170), Color(1, 0.95, 0.75, 0.6))   # Lampenlicht auf der Decke
	_male_brotkorb(c, Vector2(475, 432))
	# Kerzen und Wasserkrug
	var k := Vector2(800, 424)
	Maler.weich(c, k + Vector2(4, 6), Vector2(36, 13), Color(0.25, 0.15, 0.3, 0.4))
	Maler.flaeche(c, k, 1.0, [Vector2(-13, -52), Vector2(13, -52), Vector2(12, -40), Vector2(22, -14), Vector2(18, 4), Vector2(-18, 4), Vector2(-22, -14), Vector2(-12, -40)], Color("7fb8e8"), 2.2, 0.25)
	c.draw_arc(k + Vector2(22, -26), 12, -PI / 2.0, PI / 2.0, 12, Color("4a80b8"), 5.0, true)
	c.draw_line(k + Vector2(-11, -34), k + Vector2(-13, -8), Color(1, 1, 1, 0.7), 4.0, true)


func _male_brotkorb(c: Node2D, o: Vector2) -> void:
	Maler.weich(c, o + Vector2(4, 9), Vector2(62, 17), Color(0.25, 0.15, 0.3, 0.42))
	for i in 3:
		var m := o + Vector2(-22 + i * 22, -15 - (6 if i == 1 else 0))
		Maler.flaeche(c, m, 1.0, [Vector2(-19, 3), Vector2(-12, -9), Vector2(0, -12), Vector2(12, -9), Vector2(19, 3), Vector2(0, 9)], Color("d8924a"), 2.0, 0.24)
		for d in [-7.0, 0.0, 7.0]:
			c.draw_line(m + Vector2(d - 3, -5), m + Vector2(d + 3, 0), Color("f8d8a0"), 2.6, true)
	_male_geflecht(c, o, 46.0)


# Korb aus Weidenruten
func _male_geflecht(c: Node2D, o: Vector2, b: float) -> void:
	Maler.flaeche(c, o, 1.0, [Vector2(-b, -9), Vector2(b, -9), Vector2(b * 0.82, 13), Vector2(0, 17), Vector2(-b * 0.82, 13)], Color("b87a42"), 2.2)
	for r in 3:
		for i in int(b / 5.5):
			var x := -b * 0.86 + i * 10.6 + (r % 2) * 5.0
			if absf(x) < b * (0.86 - r * 0.05):
				c.draw_arc(o + Vector2(x, -2 + r * 6.5), 5.0, PI, TAU, 6, Color("e0a868") if (i + r) % 2 else Color("8a5628"), 2.4, true)
	c.draw_line(o + Vector2(-b, -9), o + Vector2(b, -9), Color("e0a868"), 4.0, true)


func _male_vorne(c: Node2D) -> void:
	var om := _oma_ort()
	for i in gaeste.size():
		if i == platz:
			continue
		var p := _ort(i)
		Maler.text(c, p + Vector2(0, 84), gaeste[i]["name"], 20, Color.WHITE, 170)
		Maler.text(c, p + Vector2(0, 106), str(werte[i]["punkte"]), 18, Color("ffe45c"), 100)
		if werte[i]["erlaubt"] > 0.0:
			Maler.text(c, p - Vector2(0, 122), "erlaubt", 20, Color("9dff8a"), 120)
	if oma_phase == 2 and oma_wen >= 0:   # strenger Blick als Lichtkegel
		var von := om - Vector2(0, 88)
		var nach := _oder_ich(oma_wen) - Vector2(0, 50 if oma_wen != platz else -40)
		var quer := (nach - von).normalized().orthogonal() * 66.0
		c.draw_polygon(PackedVector2Array([von, nach + quer, nach - quer]), PackedColorArray([Color(1, 0.3, 0.2, 0.5), Color(1, 0.2, 0.15, 0.12), Color(1, 0.2, 0.15, 0.12)]))
	if oma_phase == 1:
		Maler.text(c, om - Vector2(0, 158), "Hm?", 36, Color("ffe45c"), 200)
	_male_kerze(c, Vector2(562, 428))
	_male_kerze(c, Vector2(718, 428))
	_male_korb(c, Vector2(640, 424))
	_male_meinen_platz(c)


func _male_kerze(c: Node2D, o: Vector2) -> void:
	Maler.weich(c, o + Vector2(3, 4), Vector2(22, 8), Color(0.25, 0.15, 0.3, 0.4))
	Maler.ovalflaeche(c, o, Vector2(13, 5), Color("d8a040"), 1.6)
	c.draw_rect(Rect2(o + Vector2(-4.5, -36), Vector2(9, 36)), Color("fff6e4"))
	c.draw_rect(Rect2(o + Vector2(1.5, -36), Vector2(3, 36)), Color("e4d4bc"))
	var f := o + Vector2(sin(bild_uhr * 7.0 + o.x) * 1.4, -46)
	Maler.weich(c, f, Vector2(34, 34), Color(1, 0.75, 0.3, 0.4 + 0.08 * sin(bild_uhr * 11.0 + o.x)))
	Maler.flaeche(c, f, 1.0, [Vector2(0, -12), Vector2(5, 1), Vector2(0, 8), Vector2(-5, 1)], Color("ffa52f"), 0.0)
	Maler.scheibe(c, f + Vector2(0, 3), 2.6, Color("fff6c8"))


# Mein eigener Teller, ganz groß, und meine Hand mit dem Löffel
func _male_meinen_platz(c: Node2D) -> void:
	var mein: Dictionary = werte[platz]
	var o := Vector2(640, 612)
	# Serviette mit Gabel
	Maler.weich(c, Vector2(440, 560), Vector2(66, 62), Color(0.25, 0.15, 0.3, 0.3))
	Maler.form(c, PackedVector2Array([Vector2(400, 520), Vector2(462, 512), Vector2(474, 588), Vector2(410, 598)]), Color("e8604a"), 2.0, 0.12)
	c.draw_polyline(PackedVector2Array([Vector2(406, 527), Vector2(456, 520), Vector2(466, 582), Vector2(416, 590)]), Color(1, 1, 1, 0.5), 2.0, true)
	c.draw_line(Vector2(434, 596), Vector2(426, 546), Color("7f8ba0"), 8.0, true)
	c.draw_line(Vector2(434, 596), Vector2(426, 546), Color("e6ecf4"), 5.0, true)
	for i in 4:
		c.draw_line(Vector2(416 + i * 6, 546 - i), Vector2(413 + i * 6, 522 - i), Color("7f8ba0"), 5.0, true)
		c.draw_line(Vector2(416 + i * 6, 546 - i), Vector2(413 + i * 6, 522 - i), Color("e6ecf4"), 2.8, true)
	c.draw_line(Vector2(414, 545), Vector2(437, 541), Color("d8e0ea"), 7.0, true)
	Maler.teller(c, o, 2.35, gang, 1.0 - mein["teller"] / 100.0 if mein["geschafft"] < regel.portionen else 0.0, bild_uhr)
	Maler.glas(c, Vector2(838, 552), 2.0)
	var sorte := posmod(gaeste[platz]["farbe"], 10)
	var haut: Color = Maler.HAUT[sorte]
	var eintauchen := sin(clampf(happs_druck, 0.0, 1.0) * PI)
	var h := Vector2(868 - 92 * eintauchen, 668 - 34 * eintauchen)
	if haelt_handy:   # die Hand ist gerade unterm Tisch
		Maler.loeffel(c, Vector2(852, 660), Vector2(806, 600), 2.3)
		return
	Maler.arm(c, Vector2(1010, 860), h, 2.6, Maler.FARBEN[sorte], haut, 1.0, 0.55)
	Maler.loeffel(c, h, h + Vector2(-62, -46 + 22 * eintauchen), 2.4, Maler.ESSEN_FARBEN[mini(gang, 2)] if eintauchen > 0.4 else Color.TRANSPARENT)
	Maler.hand(c, h, Vector2(-0.8, -0.6), 2.6, haut, "faust")


func _male_dunkelheit(c: Node2D) -> void:
	var g := get_viewport_rect().size
	var o := welt.position
	# Die Ecken sind immer etwas dunkler, das macht es gemütlich
	for ecke in [Vector2.ZERO, Vector2(g.x, 0)]:
		Maler.weich(c, ecke, Vector2(g.x * 0.42, g.y * 0.7), Color(0.08, 0.02, 0.12, 0.5))
	if dunkel <= 0.0:
		return
	# Stromausfall: nur die Handys und die Kerzen leuchten
	c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.02, 0.02, 0.12, minf(dunkel, 0.8) * 0.95))
	for x in [562.0, 718.0]:
		Maler.weich(c, o + Vector2(x, 382), Vector2(110, 90), Color(1, 0.65, 0.25, 0.34 + 0.05 * sin(bild_uhr * 9.0 + x)))
	for i in gaeste.size():
		if i != platz and werte[i]["handy"] >= 0.0:
			Maler.weich(c, o + _ort(i) - Vector2(0, 55), Vector2(92, 92), Color(0.45, 0.82, 1.0, 0.85))


# Das Handy-Körbchen in der Tischmitte
func _male_korb(c: Node2D, o: Vector2) -> void:
	var drin := 0
	for w in werte:
		if w["korb"] > 0.0:
			drin += 1
	Maler.weich(c, o + Vector2(4, 10), Vector2(80, 19), Color(0.25, 0.15, 0.3, 0.42))
	for i in drin:
		Maler.handybild(c, o + Vector2((i - (drin - 1) / 2.0) * 22.0, -22), 0.62)
	_male_geflecht(c, o, 60.0)
	if drin == 0:
		Maler.text(c, o + Vector2(0, 9), "Handys", 18, Color("fff4e0"), 120)


func _male_regeltafel(c: Node2D, o: Vector2) -> void:
	Maler.weich(c, o + Vector2(6, 54), Vector2(200, 124), Color(0, 0, 0, 0.32))
	c.draw_rect(Rect2(o + Vector2(-154, -46), Vector2(308, 180)), Color("6a3a1f"))
	c.draw_rect(Rect2(o + Vector2(-151, -43), Vector2(302, 174)), Color("b87a42"))
	c.draw_polygon(PackedVector2Array([o + Vector2(-144, -36), o + Vector2(144, -36), o + Vector2(144, 124), o + Vector2(-144, 124)]),
		PackedColorArray([Color("3a6450"), Color("2c4a3c"), Color("243e32"), Color("2f5242")]))
	Maler.weich(c, o + Vector2(-40, 60), Vector2(120, 40), Color(1, 1, 1, 0.07))   # weggewischte Kreide
	c.draw_line(o + Vector2(60, 128), o + Vector2(92, 128), Color.WHITE, 5.0, true)
	var schrift := ThemeDB.fallback_font
	c.draw_string(schrift, o + Vector2(-144, -10), "KEIN HANDY BEI TISCH!", HORIZONTAL_ALIGNMENT_CENTER, 288, 21, Color("ffd0c0"))
	if regeln.is_empty():
		c.draw_string(schrift, o + Vector2(-144, 26), "Ausnahmen: keine.", HORIZONTAL_ALIGNMENT_CENTER, 288, 18, Color(1, 1, 1, 0.8))
	else:
		c.draw_string(schrift, o + Vector2(-144, 16), "Außer:", HORIZONTAL_ALIGNMENT_CENTER, 288, 18, Color("ffe45c"))
		var letzte: Array = regeln.slice(-2)
		for i in letzte.size():
			c.draw_multiline_string(schrift, o + Vector2(-134, 38 + i * 42), letzte[i], HORIZONTAL_ALIGNMENT_LEFT, 270, 16, 2, Color.WHITE)


# =================================================================
#  MALEN: ANZEIGEN
# =================================================================

func _male_hud() -> void:
	var g := hud.size
	var o := _rand()
	if not tabelle.is_empty():
		_male_ergebnis(g)
		return
	var ich: Dictionary = werte[platz]
	# Oma guckt mich an: roter Rand
	if oma_wen == platz and oma_phase in [1, 2] and uhr > 0.0:
		var rot := (0.35 if oma_phase == 1 else 0.6) * (0.7 + 0.3 * sin(bild_uhr * 14.0))
		for i in 6:
			hud.draw_rect(Rect2(i * 7, i * 7, g.x - i * 14, g.y - i * 14), Color(1, 0.1, 0.1, rot * (1.0 - i / 6.0)), false, 8)
	hud.draw_circle(Vector2(54, 48), 34, Color(0.16, 0.13, 0.25, 0.65))
	for d in [-12.0, 4.0]:
		hud.draw_rect(Rect2(54 + d, 33, 8, 30), Color.WHITE)
	Maler.text(hud, Vector2(104, 44), "%s  %d/%d" % [Partie.GAENGE[mini(gang, 2)], gang + 1, Partie.GAENGE.size()], 26, Color("ffe45c"))
	var rest := maxf(gang_dauer - maxf(uhr, 0.0), 0.0)
	hud.draw_rect(Rect2(104, 56, 170, 14), Color(0, 0, 0, 0.45))
	hud.draw_rect(Rect2(106, 58, 166.0 * rest / gang_dauer, 10), Color("8fe0ff") if rest > 10.0 else Color("ff6a6a"))
	# Meine Punkte und mein Rang
	var rang := 1
	for i in werte.size():
		if i != platz and werte[i]["punkte"] > ich["punkte"]:
			rang += 1
	Maler.text(hud, Vector2(g.x - 125, 52), str(ich["punkte"]), 50, Color("ffe45c"), 240)
	Maler.text(hud, Vector2(g.x - 125, 82), "Platz %d von %d" % [rang, werte.size()], 21, Color.WHITE, 240)
	_male_rekord_jagd(Vector2(g.x - 125, 116), ich["punkte"])

	if haelt_handy:
		_male_mein_handy(o)
	if antrag.is_empty() and uhr > -0.5:
		_male_happs(_happs_ort(g), ich)
		_male_handyknopf(_handyknopf_ort(g), ich)
	for t in teilchen:
		var a: float = clampf(t["zeit"] / t["lang"] * 1.6, 0.0, 1.0)
		var f := Color(t["farbe"], a)
		match t["art"]:
			"konfetti":
				hud.draw_rect(Rect2(o + t["p"], Vector2(t["r"] * 1.6, t["r"] * absf(sin(t["zeit"] * 9.0)) + 2.0)), f)
			"herz":
				Maler.herz(hud, o + t["p"], t["r"], f)
			"ring":
				hud.draw_arc(o + t["p"], t["r"] * (1.5 - a * 0.5), 0, TAU, 32, f, 6)
			_:
				hud.draw_circle(o + t["p"], t["r"] * a, f)
	for s in sprueche:
		Maler.text(hud, o + s["p"] - Vector2(0, s["zeit"] * 26.0), s["text"], int(s["gross"] * minf(0.5 + s["zeit"] * 5.0, 1.0)), Color(s["farbe"], minf((1.7 - s["zeit"]) * 2.5, 1.0)), 460)
	if not antrag.is_empty():
		_male_familienrat(g, o)
	elif uhr < 0.0:
		_male_vorspann(g)
	elif uhr < 0.8:
		Maler.text(hud, Vector2(g.x / 2.0, g.y * 0.5), "Guten Appetit!", int(80 + 30 * uhr), Color("9dff8a"), g.x)
	elif ansage_uhr < 2.4:
		Maler.text(hud, Vector2(g.x / 2.0, g.y * 0.66), ansage, int((64 if ansage.length() < 28 else 44) * minf(0.6 + ansage_uhr * 4.0, 1.0)), Color(ansage_farbe, minf((2.4 - ansage_uhr) * 3.0, 1.0)), g.x)
	if schreibt:
		hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.1, 0.08, 0.18, 0.86))
	if pause_offen:
		hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.1, 0.08, 0.18, 0.8))
		Maler.text(hud, Vector2(g.x / 2.0, g.y / 2.0 - 230.0), "Pause" if not Spiel.ist_online() else "Menü", 76, Color("ffe45c"), 700)


func _male_happs(m: Vector2, ich: Dictionary) -> void:
	var satt: bool = ich["geschafft"] >= regel.portionen
	var r := 98.0 - happs_druck * 9.0
	hud.draw_circle(m + Vector2(0, 7), r, Color("1f5a2a"))
	hud.draw_circle(m, r, Color("4fae4a") if not satt and not haelt_handy else Color("7a8a7a"))
	hud.draw_arc(m, r, 0, TAU, 48, Color.WHITE, 6)
	hud.draw_arc(m, r - 12, -PI / 2.0, -PI / 2.0 + TAU * ich["teller"] / 100.0, 48, Color("ffe45c"), 9)
	Maler.text(hud, m + Vector2(0, 14), "Happs!" if not satt else "Satt!", 40, Color.WHITE, 220)


func _male_handyknopf(m: Vector2, ich: Dictionary) -> void:
	var weg: bool = ich["korb"] > 0.0
	var neu: bool = nachricht > 0.0 and not haelt_handy and not weg
	var wo := m + (Vector2(sin(bild_uhr * 60.0) * 5.0, 0) if neu else Vector2.ZERO)
	var erlaubt: bool = ich["erlaubt"] > 0.0
	hud.draw_circle(wo + Vector2(0, 7), 98, Maler.DUNKEL)
	hud.draw_circle(wo, 98 if not haelt_handy else 90, Color("6a6478") if weg else (Color("38b449") if erlaubt else Color("5a4fd0")))
	hud.draw_arc(wo, 98 if not haelt_handy else 90, 0, TAU, 48, Color.WHITE, 6)
	Maler.handybild(hud, wo + Vector2(0, -18), 1.25)
	if weg:
		Maler.text(hud, wo + Vector2(0, 58), "Körbchen %d" % int(ceil(ich["korb"])), 25, Color("ffb0a0"), 220)
	elif erlaubt:
		Maler.text(hud, wo + Vector2(0, 58), "Erlaubt! %d" % int(ceil(ich["erlaubt"])), 27, Color.WHITE, 220)
	else:
		Maler.text(hud, wo + Vector2(0, 58), "halten", 27, Color.WHITE, 220)
	if neu:
		hud.draw_circle(wo + Vector2(62, -66), 25, Color("ff3a4f"))
		Maler.text(hud, wo + Vector2(62, -56), "1", 30, Color.WHITE, 60)


func _male_mein_handy(o: Vector2) -> void:
	var m := o + _handy_ort()
	hud.draw_style_box(UI.kasten(Color("14101f"), 34, Color("4a4460"), 6), Rect2(m - Vector2(150, 230), Vector2(300, 460)))
	hud.draw_rect(Rect2(m - Vector2(134, 204), Vector2(268, 404)), Color("8fdcff"))
	hud.draw_rect(Rect2(m - Vector2(134, 204), Vector2(268, 40)), Color("3f7fbf"))
	Maler.text(hud, m + Vector2(0, -176), bildschirm[video], 20, Color.WHITE, 260)
	# eine tanzende Katze, was sonst
	var k := m + Vector2(sin(bild_uhr * 5.0) * 26.0, -60 - absf(sin(bild_uhr * 10.0)) * 14.0)
	var fell: Color = [Color("f2a03a"), Color("6b7a90"), Color("f4ead8"), Color("a8623a"), Color("4a4460")][video]
	Maler.oval(hud, k + Vector2(0, 46), Vector2(30, 34), fell)
	for d in [-1.0, 1.0]:
		hud.draw_colored_polygon(PackedVector2Array([k + Vector2(d * 30, -8), k + Vector2(d * 26, -40), k + Vector2(d * 6, -24)]), fell)
		hud.draw_line(k + Vector2(d * 22, 36), k + Vector2(d * 50, 14 + sin(bild_uhr * 10.0 + d) * 16.0), fell, 13)
	hud.draw_circle(k, 32, fell)
	for d in [-1.0, 1.0]:
		hud.draw_circle(k + Vector2(d * 12, -4), 5, Maler.DUNKEL)
	hud.draw_arc(k + Vector2(0, 6), 8, 0.2, PI - 0.2, 10, Maler.DUNKEL, 3)
	for h in herzen:
		var auf := minf(h["zeit"] * 6.0, 1.0)
		Maler.herz(hud, o + h["p"], 27.0 * auf, Color(Color("ff4f79"), minf((2.6 - h["zeit"]) * 3.0, 1.0)))
	Maler.text(hud, m + Vector2(0, 186), "+%d" % int(verdient), 54, Color("ffe45c"), 260)


func _male_vorspann(g: Vector2) -> void:
	var m := Vector2(g.x / 2.0, g.y * 0.45)
	var zahl := int(ceil(-uhr))
	if zahl > 3:
		Maler.text(hud, m, "Es gibt %s!" % Partie.GAENGE[mini(gang, 2)], 88, Color("ffe45c"), g.x)
		Maler.text(hud, m + Vector2(0, 66), "Essen, spicken, nicht erwischen lassen." if gang == 0 else ["", "Der Strom ist heute etwas wackelig ...", "Letzter Gang! Oma passt jetzt besser auf."][gang], 38, Color.WHITE, g.x)
	else:
		Maler.text(hud, m + Vector2(0, 40), str(zahl), int(140 + 80 * fposmod(-uhr, 1.0)), Color("ffe45c"), g.x)


# Der Familienrat stimmt ab
func _male_familienrat(g: Vector2, o: Vector2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.1, 0.08, 0.18, 0.82))
	var wer: Dictionary = gaeste[antrag["platz"]]
	Maler.text(hud, Vector2(g.x / 2.0, 70), "Familienrat!", 62, Color("ffe45c"), g.x)
	Maler.gast(hud, o + Vector2(170, 330), 1.6, wer["farbe"], {"zeit": bild_uhr, "jubel": not antrag["urteil"].is_empty() and antrag["urteil"]["genehmigt"],
		"traurig": not antrag["urteil"].is_empty() and not antrag["urteil"]["genehmigt"], "handy": -1.0})
	hud.draw_style_box(UI.kasten(Color.WHITE, 34, Maler.DUNKEL, 6), Rect2(o + Vector2(300, 118), Vector2(860, 220)))
	var satz := "%s möchte eine Ausnahme %s:" % [wer["name"], "für ALLE" if antrag["alle"] else "nur für sich"]
	var schrift := ThemeDB.fallback_font
	hud.draw_string(schrift, o + Vector2(330, 160), satz, HORIZONTAL_ALIGNMENT_CENTER, 800, 27, Color("6a5a8a"))
	hud.draw_multiline_string(schrift, o + Vector2(330, 218), "„" + antrag["text"] + "“", HORIZONTAL_ALIGNMENT_CENTER, 800, 42 if antrag["text"].length() < 44 else 32, 3, Maler.DUNKEL)
	var u: Dictionary = antrag["urteil"]
	if u.is_empty():
		Maler.text(hud, Vector2(g.x / 2.0, 392), "%d von %d haben abgestimmt  (%d s)" % [antrag["gestimmt"].size(), antrag["waehler"], maxi(int(ceil(antrag["uhr"])), 0)], 28, Color.WHITE, g.x)
		if antrag["platz"] == platz:
			Maler.text(hud, Vector2(g.x / 2.0, 540), "Überzeuge die anderen!", 46, Color("9dff8a"), g.x)
		elif antrag["gestimmt"].has(platz):
			Maler.text(hud, Vector2(g.x / 2.0, 540), "Deine Stimme ist drin.", 40, Color("9dff8a"), g.x)
		return
	# Urteil: wer hat wie gestimmt?
	var i := 0
	for p in u["stimmen"]:
		var m := o + Vector2(640 + (i - (u["stimmen"].size() - 1) / 2.0) * minf(120.0, 1100.0 / u["stimmen"].size()), 470)
		var ja: bool = u["stimmen"][p]
		if p == platz:
			Maler.gast(hud, m - Vector2(0, 8), 0.62, gaeste[p]["farbe"], {"zeit": bild_uhr, "handy": -1.0})
		Maler.text(hud, m + Vector2(0, 44), "Ja" if ja else "Nein", 27, Color("9dff8a") if ja else Color("ff8a7a"), 110)
		i += 1
	Maler.text(hud, Vector2(g.x / 2.0, 600), "GENEHMIGT!  +%d" % u["plus"] if u["genehmigt"] else "ABGELEHNT!", 76, Color("9dff8a") if u["genehmigt"] else Color("ff7a6a"), g.x)
	var folge := ("Alle dürfen jetzt %d Sekunden ans Handy!" % regel.erlaubt_zeit if u["alle"] else "%s darf jetzt %d Sekunden ans Handy." % [wer["name"], regel.erlaubt_zeit]) if u["genehmigt"] else "Oma sagt: „Papperlapapp!“"
	Maler.text(hud, Vector2(g.x / 2.0, 652), folge, 32, Color.WHITE, g.x)


# Die kleinen Figuren auf Abstimmung und Ergebnis (über dem hud, aus dem Kino)
func _male_hud_figuren() -> void:
	var g := hud.size
	if not tabelle.is_empty():
		var hoch := minf(78.0, 500.0 / tabelle.size())
		for i in tabelle.size():
			var da := clampf(tabelle_uhr * 3.0 - (tabelle.size() - 1 - i) * 0.5, 0.0, 1.0)
			if da > 0.0:
				kino.zeige(hud_figuren, i, Vector2(g.x / 2.0 - 522.0 - (1.0 - da) * 700.0, 92.0 + (i + 1) * hoch - 22.0), hoch / 170.0)
	elif not antrag.is_empty() and not antrag["urteil"].is_empty():
		var stimmen: Array = antrag["urteil"]["stimmen"].keys()
		for i in stimmen.size():
			if stimmen[i] == platz:   # mich selbst malt das Kino am Tisch nicht mit
				continue
			kino.zeige(hud_figuren, stimmen[i], _rand() + Vector2(640 + (i - (stimmen.size() - 1) / 2.0) * minf(120.0, 1100.0 / stimmen.size()), 462), 0.62)


func _male_ergebnis(g: Vector2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, g), Color(0.13, 0.1, 0.25, 0.95))
	for i in 36:
		var k := Vector2(fposmod(i * 197.0 + sin(bild_uhr + i) * 30.0, g.x), fposmod(bild_uhr * (90.0 + i * 5.0) + i * 83.0, g.y + 40.0) - 20.0)
		hud.draw_rect(Rect2(k, Vector2(12, 4.0 + 8.0 * absf(sin(bild_uhr * 5.0 + i)))), Maler.FARBEN[i % 10])
	Maler.text(hud, Vector2(g.x / 2.0, 62), "%s gewinnt das Familienessen!" % tabelle[0]["name"], 50, Color("ffe45c"), g.x)
	var links := g.x / 2.0 - 610.0
	var breit := 720.0
	var hoch := minf(78.0, 500.0 / tabelle.size())
	for i in tabelle.size():
		var t: Dictionary = tabelle[i]
		var da := clampf(tabelle_uhr * 3.0 - (tabelle.size() - 1 - i) * 0.5, 0.0, 1.0)
		if da <= 0.0:
			continue
		var x := links - (1.0 - da) * 700.0
		var y := 92.0 + i * hoch
		var meins: bool = t["nr"] == Spiel.meine_nr()
		hud.draw_style_box(UI.kasten(Color(Maler.FARBEN[posmod(t["farbe"], 10)].darkened(0.35), 0.95), 16, Color("ffe45c") if meins else Color(1, 1, 1, 0.3), 4 if meins else 2), Rect2(x, y, breit, hoch - 6))
		var m := y + hoch / 2.0
		Maler.text(hud, Vector2(x + 16, m + 7), "%d." % (i + 1), 28)
		var preise: String = ", ".join(t["preise"])
		Maler.text(hud, Vector2(x + 130, m + (7 if preise.is_empty() else -2)), t["name"], 27)
		if not preise.is_empty():
			Maler.text(hud, Vector2(x + 130, m + 23), preise, 19, Color("9dff8a"))
		Maler.text(hud, Vector2(x + breit - 80, m + 12), str(t["punkte"]), 38, Color("ffe45c"), 150)
	# Die neuen Hausregeln
	var o := Vector2(links + breit + 24, 92)
	hud.draw_rect(Rect2(o, Vector2(476, 490)), Color("8a5a2a"))
	hud.draw_rect(Rect2(o + Vector2(10, 10), Vector2(456, 470)), Color("2c4a3c"))
	var schrift := ThemeDB.fallback_font
	hud.draw_string(schrift, o + Vector2(10, 52), "KEIN HANDY BEI TISCH!", HORIZONTAL_ALIGNMENT_CENTER, 456, 30, Color("ffd0c0"))
	hud.draw_string(schrift, o + Vector2(10, 88), "Außer:" if not regeln.is_empty() else "Und zwar ohne Ausnahme.", HORIZONTAL_ALIGNMENT_CENTER, 456, 23, Color("ffe45c"))
	for i in mini(regeln.size(), 5):
		hud.draw_multiline_string(schrift, o + Vector2(28, 122 + i * 61), regeln[-1 - i], HORIZONTAL_ALIGNMENT_LEFT, 420, 21, 2, Color.WHITE)


# =================================================================
#  KNÖPFE
# =================================================================

func _leere_knoepfe() -> void:
	antrag_knopf = null
	for k in knoepfe.get_children():
		k.queue_free()


func _spiel_knoepfe() -> void:
	_leere_knoepfe()
	antrag_knopf = UI.knopf(knoepfe, "Ausnahme!", Rect2(258, 612, 196, 76), Color("f28a1c"), 29, _schreibe_antrag)


# Eine Ausnahme formulieren: selbst schreiben oder eine Idee würfeln
func _schreibe_antrag() -> void:
	if schreibt or uhr < 0.0 or not antrag.is_empty() or pause_offen:
		return
	_handy(false)
	schreibt = true
	_leere_knoepfe()
	UI.schild(knoepfe, "Ich darf ans Handy, weil ...", Rect2(0, 16, 1280, 60), 44, Color("ffe45c"))
	var feld := LineEdit.new()
	feld.max_length = 80
	feld.text = entwurf
	feld.text_changed.connect(func(t): entwurf = t)
	feld.placeholder_text = "Hier deine Ausrede schreiben"
	feld.alignment = HORIZONTAL_ALIGNMENT_CENTER
	feld.position = Vector2(90, 88)
	feld.size = Vector2(1100, 92)
	feld.add_theme_font_size_override("font_size", 38)
	feld.add_theme_color_override("font_color", Color.WHITE)
	feld.add_theme_stylebox_override("normal", UI.kasten(Color("3a2f5a"), 24, Color("ffe45c"), 4))
	feld.add_theme_stylebox_override("focus", UI.kasten(Color("4a3f70"), 24, Color.WHITE, 6))
	feld.text_submitted.connect(func(_t): feld.release_focus())
	knoepfe.add_child(feld)
	UI.knopf(knoepfe, "Idee würfeln", Rect2(90, 204, 330, 88), Color("8a5cd0"), 34, func():
		feld.text = ideen.pick_random()
		entwurf = feld.text)
	var schick := func(alle: bool):
		if feld.text.strip_edges().length() < 3:
			feld.placeholder_text = "Erst schreiben oder würfeln!"
			Spiel.ton("falsch")
			return
		Spiel.tue("antrag", {"text": feld.text, "alle": alle})
		entwurf = ""
		_schliesse_schreiben()
	UI.knopf(knoepfe, "Nur für mich  +%d" % regel.ausnahme_punkte, Rect2(444, 204, 360, 88), Color("ff4f79"), 34, schick.bind(false))
	UI.knopf(knoepfe, "Für alle  +%d" % regel.ausnahme_alle_punkte, Rect2(828, 204, 362, 88), Color("38b449"), 34, schick.bind(true))
	UI.schild(knoepfe, "Für alle bekommst du leichter ein Ja.", Rect2(440, 300, 760, 44), 26)
	UI.knopf(knoepfe, "Doch nicht", Rect2(90, 316, 220, 70), Color("2f8fd8"), 28, _schliesse_schreiben)


func _schliesse_schreiben() -> void:
	schreibt = false
	_spiel_knoepfe()


func _rat_knoepfe() -> void:
	schreibt = false
	_schliesse_pause()
	_leere_knoepfe()
	if antrag["platz"] == platz:
		return
	var stimme := func(ja: bool):
		Spiel.tue("stimme", {"ja": ja})
		_leere_knoepfe()
	UI.knopf(knoepfe, "Ja, genehmigt!", Rect2(220, 450, 400, 150), Color("38b449"), 44, stimme.bind(true))
	UI.knopf(knoepfe, "Nein, niemals!", Rect2(660, 450, 400, 150), Color("e8503a"), 44, stimme.bind(false))


func _ergebnis_knoepfe() -> void:
	if not is_inside_tree() or tabelle.is_empty():
		return
	if knoepfe.get_child_count() == 0:
		Spiel.ton("jubel" if tabelle[0]["nr"] == Spiel.meine_nr() else "gong")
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
	if pause_offen or not antrag.is_empty():
		return
	_handy(false)
	pause_offen = true
	_leere_knoepfe()
	if not Spiel.ist_online():
		Spiel.pause = true
	UI.knopf(knoepfe, "Weiter", Rect2(440, 200, 400, 104), Color("ff4f79"), 46, func():
		_schliesse_pause()
		_spiel_knoepfe())
	var m := UI.knopf(knoepfe, "", Rect2(440, 326, 192, 96), Color("8a5cd0"), 28, func(): Spiel.setze_musik(not Spiel.musik_an))
	var t := UI.knopf(knoepfe, "", Rect2(648, 326, 192, 96), Color("8a5cd0"), 28, func(): Spiel.setze_toene(not Spiel.toene_an))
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
