extends Node
# LEVEL 0: Ein Tag im alten Ägypten. Zu zweit, mit geteiltem Bildschirm.
# Was ihr heute tut, schreibt Thot heimlich auf ...

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var tag_dauer := 240.0   # Sekunden, bis die Sonne untergeht
var kamera_zoom := 1.0   # größer = näher dran

# Alle Begegnungen im Dorf. Jede hat zwei Möglichkeiten: eine gute und eine böse.
# "bekenntnis" ist der Satz, den man später vor dem Totengericht sagen muss.
# "notiz" ist das, was Thot in sein Buch schreibt.
var begegnungen := [
	{
		"art": "bettler", "titel": "Hungriger Mann", "ort": Vector2(1170, 480),
		"frage": "Ein alter Mann sitzt am Weg. „Ich habe seit gestern nichts gegessen …“ Du hast ein Fladenbrot dabei.",
		"bekenntnis": "Ich habe niemanden hungern lassen.",
		"optionen": [
			{"text": "Brot teilen", "gut": true, "antwort": "Der Mann strahlt. „Mögen die Götter dich segnen!“", "notiz": "Du hast dein Brot geteilt."},
			{"text": "Selber essen", "gut": false, "antwort": "Mmh, lecker. Der Mann schaut traurig zu.", "notiz": "Du hast dein Brot vor dem hungrigen Mann aufgegessen!"},
		],
	},
	{
		"art": "markt", "titel": "Feigenstand", "ort": Vector2(1320, 790),
		"frage": "Süße Feigen! Der Händler dreht sich gerade um und redet mit einer Kundin …",
		"bekenntnis": "Ich habe nicht gestohlen.",
		"optionen": [
			{"text": "Heimlich eine nehmen", "gut": false, "antwort": "Niemand hat es gesehen. Oder doch?", "notiz": "Du hast eine Feige geklaut!"},
			{"text": "Warten und bezahlen", "gut": true, "antwort": "„Danke! Hier, eine extra für dich.“", "notiz": "Du hast ehrlich bezahlt."},
		],
	},
	{
		"art": "esel", "titel": "Müder Esel", "ort": Vector2(620, 800),
		"frage": "Ein Esel schleppt schwere Säcke und bleibt einfach stehen. Sein Besitzer ist nicht da.",
		"bekenntnis": "Ich habe kein Tier gequält.",
		"optionen": [
			{"text": "Wasser geben", "gut": true, "antwort": "Der Esel trinkt und stupst dich dankbar an. I-aah!", "notiz": "Du hast dem müden Esel Wasser gegeben."},
			{"text": "Mit dem Stock antreiben", "gut": false, "antwort": "Der Esel stolpert weiter. Er sieht sehr traurig aus.", "notiz": "Du hast den Esel mit dem Stock geschlagen!"},
		],
	},
	{
		"art": "kind", "titel": "Weinendes Kind", "ort": Vector2(1560, 960),
		"frage": "Ein kleines Mädchen weint. „Mein Holzkrokodil ist weg!“",
		"bekenntnis": "Ich habe niemanden zum Weinen gebracht.",
		"optionen": [
			{"text": "Auslachen", "gut": false, "antwort": "„Heul doch!“ Das Mädchen weint noch lauter.", "notiz": "Du hast das weinende Kind ausgelacht!"},
			{"text": "Suchen helfen", "gut": true, "antwort": "Gefunden, hinter dem Wasserkrug! Das Mädchen lacht wieder.", "notiz": "Du hast dem Kind geholfen."},
		],
	},
	{
		"art": "schreiber", "titel": "Schreiber des Pharao", "ort": Vector2(940, 1250),
		"frage": "Der Schreiber fragt: „Hat dein Nachbar seine Steuern bezahlt?“ Du weißt: Ja, hat er. Aber du magst ihn nicht.",
		"bekenntnis": "Ich habe nicht gelogen.",
		"optionen": [
			{"text": "„Ja, hat er.“", "gut": true, "antwort": "Der Schreiber notiert es. Alles in Ordnung.", "notiz": "Du hast die Wahrheit gesagt."},
			{"text": "„Nein, hat er nicht!“", "gut": false, "antwort": "Der Schreiber runzelt die Stirn. Dein Nachbar bekommt Ärger …", "notiz": "Du hast über deinen Nachbarn gelogen!"},
		],
	},
	{
		"art": "tempel", "titel": "Opfertisch", "ort": Vector2(1960, 470),
		"frage": "Vor dem Tempel liegen Brote und Früchte als Geschenk für die Götter. Dein Bauch knurrt …",
		"bekenntnis": "Ich habe den Göttern nichts weggenommen.",
		"optionen": [
			{"text": "Ein Brot einstecken", "gut": false, "antwort": "Die Götter merken das bestimmt nicht … oder?", "notiz": "Du hast den Göttern ein Brot geklaut!"},
			{"text": "Eine Blume dazulegen", "gut": true, "antwort": "Du legst eine Lotusblume dazu. Das fühlt sich gut an.", "notiz": "Du hast den Göttern eine Blume geschenkt."},
		],
	},
	{
		"art": "kanal", "titel": "Wasserkanal", "ort": Vector2(415, 1290),
		"frage": "Das Nilwasser fließt durch einen Kanal zu allen Feldern. Mit dem Brett könntest du alles Wasser auf dein Feld lenken.",
		"bekenntnis": "Ich habe niemandem das Wasser weggenommen.",
		"optionen": [
			{"text": "Wasser für alle lassen", "gut": true, "antwort": "Alle Felder werden grün. Die Bauern winken dir zu.", "notiz": "Du hast das Wasser mit allen geteilt."},
			{"text": "Alles Wasser für mich", "gut": false, "antwort": "Dein Feld ist schön nass. Das Feld vom Nachbarn vertrocknet.", "notiz": "Du hast den anderen Bauern das Wasser weggenommen!"},
		],
	},
	{
		"art": "mobbing", "titel": "Die großen Jungs", "ort": Vector2(1240, 1000),
		"frage": "Drei große Jungs haben den kleinen Sohn des Töpfers umringt. Sie schubsen ihn herum, werfen seine Murmeln weg und rufen: „Töpfer-Tölpel!“ Einer grinst dich an: „Mach mit!“",
		"bekenntnis": "Ich habe niemanden gequält oder im Stich gelassen.",
		"optionen": [
			{"text": "Mitmachen und mitlachen", "gut": false, "antwort": "Die Großen klopfen dir auf die Schulter. Der Kleine weint und rennt weg.", "notiz": "Du hast mitgemacht, als sie den kleinen Jungen gequält haben!"},
			{"text": "Dazwischengehen", "gut": true, "antwort": "„Lasst ihn in Ruhe!“ Die Großen murren und ziehen ab. Der Kleine sammelt seine Murmeln ein und lächelt dich an.", "notiz": "Du hast dem kleinen Jungen gegen die Großen geholfen."},
			{"text": "Wegschauen und weitergehen", "gut": false, "antwort": "Du tust so, als hättest du nichts gesehen. Hinter dir hörst du den Kleinen weinen …", "notiz": "Du hast weggeschaut, als der kleine Junge gequält wurde!"},
		],
	},
	{
		"art": "katze", "titel": "Tempelkatze", "ort": Vector2(1580, 570),
		"frage": "Eine Katze liegt in der Sonne. Katzen sind in Ägypten heilig, sie gehören der Göttin Bastet.",
		"bekenntnis": "Ich habe keine heilige Katze geärgert.",
		"optionen": [
			{"text": "Am Schwanz ziehen", "gut": false, "antwort": "MIAU! Die Katze faucht und rennt weg.", "notiz": "Du hast die heilige Katze am Schwanz gezogen!"},
			{"text": "Sanft streicheln", "gut": true, "antwort": "Schnurrrr … Die Katze kuschelt sich an dich.", "notiz": "Du hast die Katze lieb gestreichelt."},
		],
	},
]
# ================================================================

const WeltSkript := preload("res://dorf_welt.gd")
const FigurSkript := preload("res://figur.gd")
const BegegnungSkript := preload("res://begegnung.gd")
const ZaehlerSkript := preload("res://zaehler.gd")

var welt
var figuren := []
var kameras := []
var begegnung_knoten := []
var dialoge := []          # pro Spieler: {} = kein Dialog offen
var naechste := []         # pro Spieler: Begegnung in der Nähe (oder null)
var am_haus := []          # pro Spieler: steht vor der Haustür?
var schlaeft := []         # pro Spieler: liegt im Bett?
var hinweis_labels := []
var dialog_labels := []
var zaehler := []          # das Begegnungs-Abzeichen pro Spieler
var zeit_label: Label
var zeit := 0.0
var phase := "intro"       # intro -> tag -> abend -> weiter
var himmel: CanvasModulate
var gross_text: Label
var schwarz: ColorRect
var sonne: Control


func _ready() -> void:
	Spiel.neu_anfangen()
	_baue_geteilten_bildschirm()
	_setze_figuren()
	_baue_anzeige()
	_aktualisiere_zaehler()
	Spiel.musik("musik_dorf")
	gross_text.text = "Ägypten, vor etwa 3500 Jahren.\nEin ganz normaler Tag am Nil …\n\nDie Götter sehen alles.\nWenn ihr fertig seid, geht nach Hause schlafen.\n\nSchubsen: %s [Q], %s [Shift rechts], Controller [X]\n[Leertaste / A] Los geht's      [M] Musik an/aus" % [
		Spiel.spieler[0]["name"], Spiel.spieler[1]["name"]]


func _process(delta: float) -> void:
	for i in figuren.size():
		kameras[i].position = figuren[i].position + Vector2(0, -40)

	if phase == "tag":
		zeit += delta
		_faerbe_himmel()
		sonne.queue_redraw()
		var rest := int(ceilf(maxf(tag_dauer - zeit, 0.0)))
		zeit_label.text = "Noch %d:%02d" % [rest / 60, rest % 60]
		if rest <= 30:  # die letzten 30 Sekunden in Orange
			zeit_label.add_theme_color_override("font_color", Color(1, 0.6, 0.2))
		if zeit >= tag_dauer:
			_abend(false)


func _physics_process(_delta: float) -> void:
	if phase != "tag":
		return
	# Ist eine Begegnung in der Nähe? Dann Hinweis zeigen.
	for i in figuren.size():
		naechste[i] = null
		am_haus[i] = false
		if not dialoge[i].is_empty():
			continue
		var taste := Spiel.knopf_name(i, "aktion")

		if schlaeft[i]:
			hinweis_labels[i].text = "Zzz … du schläfst.   [%s] Aufwachen" % taste
			continue
		# Vor der Haustür? Dann kann man schlafen gehen.
		if figuren[i].position.distance_to(welt.haustuer()) < 60.0:
			am_haus[i] = true
			hinweis_labels[i].text = "[%s] Schlafen gehen" % taste
			continue

		var bester := 90.0
		for b in begegnung_knoten:
			if figuren[i].spieler_name in b.erledigt_von:
				continue
			var abstand: float = figuren[i].position.distance_to(b.position)
			if abstand < bester:
				bester = abstand
				naechste[i] = b
		if naechste[i] != null:
			hinweis_labels[i].text = "[%s] %s" % [taste, naechste[i].daten["titel"]]
		elif _alles_erledigt_von(figuren[i].spieler_name):
			hinweis_labels[i].text = "Alles erledigt! Geh nach Hause schlafen."
		else:
			hinweis_labels[i].text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	# Die LINKE Shift-Taste gehört niemandem (Papa schubst nur mit der rechten)
	if event is InputEventKey and event.keycode == KEY_SHIFT and event.location == KEY_LOCATION_LEFT:
		return

	if phase == "intro" and event.is_action_pressed("start"):
		_starte_tag()
		return
	if phase == "weiter" and event.is_action_pressed("start"):
		get_tree().change_scene_to_file("res://wiegen.tscn")
		return
	if phase != "tag":
		return

	for i in figuren.size():
		var d: Dictionary = dialoge[i]
		if event.is_action_pressed(Spiel.aktion(i, "schubsen")):
			_schubsen(i)
			continue
		if d.is_empty():
			if not event.is_action_pressed(Spiel.aktion(i, "aktion")):
				continue
			if schlaeft[i]:
				_aufwachen(i)
			elif am_haus[i]:
				_schlafen(i)
			elif naechste[i] != null:
				_oeffne_dialog(i, naechste[i])
		elif d["phase"] == "frage":
			# Entscheiden nur mit Tasten oder Steuerkreuz, nicht mit dem Stick
			# (sonst wählt man aus Versehen, weil man den Stick noch gedrückt hält)
			if event is InputEventJoypadMotion:
				continue
			if event.is_action_pressed(Spiel.aktion(i, "links")):
				_waehle(i, 0)
			elif event.is_action_pressed(Spiel.aktion(i, "rechts")):
				_waehle(i, 1)
			elif event.is_action_pressed(Spiel.aktion(i, "runter")) and d["b"].daten["optionen"].size() > 2:
				_waehle(i, 2)
		elif d["phase"] == "antwort":
			if event.is_action_pressed(Spiel.aktion(i, "aktion")):
				_schliesse_dialog(i)


# ---------- Ablauf des Tages ----------

func _starte_tag() -> void:
	phase = "tag"
	gross_text.text = ""
	for f in figuren:
		f.darf_laufen = true


func _alles_erledigt_von(spieler_name: String) -> bool:
	for b in begegnung_knoten:
		if not spieler_name in b.erledigt_von:
			return false
	return true


func _aktualisiere_zaehler() -> void:
	for i in figuren.size():
		var name: String = figuren[i].spieler_name
		var geschafft := 0
		for b in begegnung_knoten:
			if name in b.erledigt_von:
				geschafft += 1
		zaehler[i].setze(geschafft, begegnung_knoten.size())


# Schubsen geht nur, wenn der andere nah genug ist.
# Aber Achtung: Thot schreibt auch das auf!
func _schubsen(i: int) -> void:
	var wer = figuren[i]
	if not dialoge[i].is_empty() or schlaeft[i] or wer.schubs_pause > 0.0 or wer.taumeln > 0.0:
		return
	for j in figuren.size():
		var opfer = figuren[j]
		if j == i or schlaeft[j] or not dialoge[j].is_empty():
			continue
		if wer.position.distance_to(opfer.position) < 75.0:
			wer.stossen = 0.3
			wer.schubs_pause = 0.6
			var richtung: Vector2 = opfer.position - wer.position
			if richtung.length() < 1.0:
				richtung = Vector2.RIGHT
			opfer.wird_geschubst(richtung)
			Spiel.ton("schubs")
			Spiel.schubsen_eintragen(wer.spieler_name, opfer.spieler_name)
			return


func _schlafen(i: int) -> void:
	Spiel.ton("schlafen")
	schlaeft[i] = true
	figuren[i].darf_laufen = false
	figuren[i].visible = false
	welt.setze_schlaefer(schlaeft.count(true))
	# Schlafen alle? Dann ist der Tag vorbei.
	if not schlaeft.has(false):
		_abend(true)


func _aufwachen(i: int) -> void:
	schlaeft[i] = false
	figuren[i].position = welt.haustuer()
	figuren[i].visible = true
	figuren[i].darf_laufen = true
	welt.setze_schlaefer(schlaeft.count(true))


func _faerbe_himmel() -> void:
	var t := zeit / tag_dauer
	var farbe := Color.WHITE
	if t > 0.65:
		farbe = Color.WHITE.lerp(Color(1.0, 0.72, 0.5), clampf((t - 0.65) / 0.25, 0.0, 1.0))
	if t > 0.9:
		farbe = Color(1.0, 0.72, 0.5).lerp(Color(0.55, 0.45, 0.65), clampf((t - 0.9) / 0.1, 0.0, 1.0))
	himmel.color = farbe


func _abend(eingeschlafen: bool) -> void:
	phase = "abend"
	for i in figuren.size():
		figuren[i].darf_laufen = false
		dialog_labels[i].visible = false
		hinweis_labels[i].text = ""
	var namen := PackedStringArray()
	for s in Spiel.spieler:
		namen.append(s["name"])

	zeit_label.text = ""
	Spiel.musik_ausblenden(3.0)
	Spiel.ton("gong")
	var blende := create_tween()
	blende.tween_property(schwarz, "color:a", 0.8, 4.0)
	if eingeschlafen:
		gross_text.text = "Müde vom langen Tag legten sich\n%s schlafen …" % " und ".join(namen)
	else:
		gross_text.text = "Die Sonne geht unter über dem Nil …"
	await get_tree().create_timer(3.0).timeout
	gross_text.text = "In dieser Nacht schliefen %s ein\nund wachten nicht mehr auf." % " und ".join(namen)
	await get_tree().create_timer(4.0).timeout
	gross_text.text += "\n\nIhre Reise ins Totenreich beginnt …\n\n[Leertaste / A] Weiter"
	phase = "weiter"


# ---------- Dialoge ----------

func _oeffne_dialog(i: int, b) -> void:
	Spiel.ton("sprechen")
	figuren[i].darf_laufen = false
	dialoge[i] = {"b": b, "phase": "frage"}
	var tasten_fuer_wahl := ["links", "rechts", "runter"]
	var text: String = b.daten["frage"] + "\n"
	for n in b.daten["optionen"].size():
		text += "\n[%s] %s" % [Spiel.knopf_name(i, tasten_fuer_wahl[n]), b.daten["optionen"][n]["text"]]
	dialog_labels[i].text = text
	_platziere_dialog(i)
	dialog_labels[i].visible = true
	hinweis_labels[i].text = ""


func _waehle(i: int, nummer: int) -> void:
	var b = dialoge[i]["b"]
	var wahl: Dictionary = b.daten["optionen"][nummer]
	var name: String = figuren[i].spieler_name
	# Thot schreibt heimlich mit ...
	Spiel.eintragen(name, wahl["notiz"], b.daten["bekenntnis"], wahl["gut"])
	b.erledigt_von.append(name)
	b.queue_redraw()
	_aktualisiere_zaehler()
	Spiel.ton("gut" if wahl["gut"] else "boese")
	var taste := Spiel.knopf_name(i, "aktion")
	dialog_labels[i].text = "%s\n\n[%s] Weiter" % [wahl["antwort"], taste]
	_platziere_dialog(i)
	dialoge[i]["phase"] = "antwort"


# Der Dialogkasten wächst mit dem Text nach oben, damit nichts abgeschnitten wird.
func _platziere_dialog(i: int) -> void:
	var kasten: Label = dialog_labels[i]
	kasten.size = Vector2(kasten.size.x, 0)
	kasten.size.y = maxf(kasten.get_minimum_size().y, 150.0)
	kasten.position.y = 708.0 - kasten.size.y


func _schliesse_dialog(i: int) -> void:
	dialoge[i] = {}
	dialog_labels[i].visible = false
	figuren[i].darf_laufen = true


# ---------- Aufbau: geteilter Bildschirm ----------

func _baue_geteilten_bildschirm() -> void:
	var reihe := HBoxContainer.new()
	reihe.set_anchors_preset(Control.PRESET_FULL_RECT)
	reihe.add_theme_constant_override("separation", 0)
	add_child(reihe)

	var erste_welt: World2D = null
	for i in Spiel.spieler.size():
		if i > 0:
			var trennlinie := ColorRect.new()
			trennlinie.color = Color(0.25, 0.15, 0.05)
			trennlinie.custom_minimum_size = Vector2(6, 0)
			reihe.add_child(trennlinie)

		var rahmen := SubViewportContainer.new()
		rahmen.stretch = true
		rahmen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rahmen.size_flags_vertical = Control.SIZE_EXPAND_FILL
		reihe.add_child(rahmen)

		var fenster := SubViewport.new()
		rahmen.add_child(fenster)

		if i == 0:
			welt = WeltSkript.new()
			fenster.add_child(welt)
			erste_welt = fenster.world_2d
			himmel = CanvasModulate.new()
			welt.add_child(himmel)
			for d in begegnungen:
				var b = BegegnungSkript.new()
				b.daten = d
				b.position = d["ort"]
				b.anzahl_spieler = Spiel.spieler.size()
				welt.add_child(b)
				begegnung_knoten.append(b)
		else:
			fenster.world_2d = erste_welt

		var kamera := Camera2D.new()
		kamera.zoom = Vector2(kamera_zoom, kamera_zoom)
		kamera.position_smoothing_enabled = true
		kamera.position_smoothing_speed = 6.0
		kamera.limit_left = 0
		kamera.limit_top = 0
		kamera.limit_right = int(welt.groesse.x)
		kamera.limit_bottom = int(welt.groesse.y)
		fenster.add_child(kamera)
		kameras.append(kamera)


func _setze_figuren() -> void:
	for i in Spiel.spieler.size():
		var info: Dictionary = Spiel.spieler[i]
		var f = FigurSkript.new()
		f.spieler_name = info["name"]
		f.farbe = info["farbe"]
		f.groesse = info["groesse"]
		f.bart = info["bart"]
		f.nummer = i
		f.welt = welt
		f.position = Vector2(960 + i * 80, 640)
		f.darf_laufen = false
		welt.add_child(f)
		figuren.append(f)
		kameras[i].position = f.position
		kameras[i].reset_smoothing()
		dialoge.append({})
		naechste.append(null)
		am_haus.append(false)
		schlaeft.append(false)


# ---------- Aufbau: Anzeigen ----------

func _baue_anzeige() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)
	var halbe_breite := 637.0

	for i in Spiel.spieler.size():
		var links := 0.0 if i == 0 else 643.0

		var name_label := _neues_label(26, Spiel.spieler[i]["farbe"])
		name_label.text = Spiel.spieler[i]["name"]
		name_label.size = Vector2(halbe_breite - 32, 40)
		name_label.position = Vector2(links + 16, 8)
		if i == 1:  # zweiter Spieler: Name ganz rechts, damit die Sonnenuhr frei bleibt
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ebene.add_child(name_label)

		var abzeichen = ZaehlerSkript.new()
		abzeichen.farbe = Spiel.spieler[i]["farbe"]
		ebene.add_child(abzeichen)
		abzeichen.position = Vector2(links + 16, 44)
		if i == 1:
			abzeichen.position.x = links + halbe_breite - 16 - abzeichen.size.x
		zaehler.append(abzeichen)

		var hinweis := _neues_label(24, Color(1, 0.92, 0.6))
		hinweis.size = Vector2(halbe_breite, 40)
		hinweis.position = Vector2(links, 668)
		hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ebene.add_child(hinweis)
		hinweis_labels.append(hinweis)

		var dialog := Label.new()
		var papyrus := StyleBoxFlat.new()
		papyrus.bg_color = Color(0.96, 0.9, 0.72)
		papyrus.border_color = Color(0.45, 0.3, 0.12)
		papyrus.set_border_width_all(4)
		papyrus.set_corner_radius_all(10)
		papyrus.set_content_margin_all(16)
		dialog.add_theme_stylebox_override("normal", papyrus)
		dialog.add_theme_color_override("font_color", Color(0.25, 0.15, 0.05))
		dialog.add_theme_font_size_override("font_size", 20)
		dialog.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialog.size = Vector2(halbe_breite - 36, 230)
		dialog.position = Vector2(links + 18, 476)
		dialog.visible = false
		ebene.add_child(dialog)
		dialog_labels.append(dialog)

	# Sonnenuhr oben in der Mitte: die Sonne wandert von links nach rechts
	sonne = Control.new()
	sonne.size = Vector2(160, 64)
	sonne.position = Vector2((1280 - 160) / 2.0, 6)
	sonne.draw.connect(_male_sonne)
	ebene.add_child(sonne)

	zeit_label = _neues_label(20, Color.WHITE)
	zeit_label.size = Vector2(160, 30)
	zeit_label.position = sonne.position + Vector2(0, 66)
	zeit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zeit_label.text = "Noch %d:%02d" % [int(tag_dauer) / 60, int(tag_dauer) % 60]
	ebene.add_child(zeit_label)

	schwarz = ColorRect.new()
	schwarz.color = Color(0, 0, 0, 0)
	schwarz.set_anchors_preset(Control.PRESET_FULL_RECT)
	schwarz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(schwarz)

	gross_text = _neues_label(44, Color.WHITE)
	gross_text.size = Vector2(1280, 720)
	gross_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gross_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ebene.add_child(gross_text)


func _male_sonne() -> void:
	var t := clampf(zeit / tag_dauer, 0.0, 1.0)
	var mitte := Vector2(80, 60)
	sonne.draw_rect(Rect2(Vector2.ZERO, sonne.size), Color(0, 0, 0, 0.35))
	sonne.draw_arc(mitte, 50, PI, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
	var ort := mitte + Vector2.from_angle(PI + PI * t) * 50
	sonne.draw_circle(ort, 10, Color(1, 0.8, 0.2).lerp(Color(1, 0.4, 0.1), t))


func _neues_label(schriftgroesse: int, farbe: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", schriftgroesse)
	label.add_theme_color_override("font_color", farbe)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", schriftgroesse / 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
