extends Node
# LEVEL 0: Ein Tag im alten Ägypten. Zu zweit.
# - An einem Rechner: geteilter Bildschirm, beide Spieler hier.
# - Online: jeder sieht seine eigene Figur im Vollbild, der Server ist der Chef.
#
# Diese Datei ist nur für ANZEIGE und EINGABE zuständig:
# - Tasten und Controller werden zu Befehlen (an den Spielzustand oder online an den Server).
# - Wenn im Spielzustand etwas passiert (Ereignis), zeigen wir es an und spielen Töne.
# Was im Dorf WIRKLICH passiert und alle Begegnungen stehen in dorf_zustand.gd.
# Wo Häuser und Tempel stehen, steht in dorf_karte.gd.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var kamera_zoom := 1.0   # größer = näher dran
# ================================================================

const ZustandSkript := preload("res://dorf_zustand.gd")
const WeltSkript := preload("res://dorf_welt.gd")
const FigurSkript := preload("res://figur.gd")
const BegegnungSkript := preload("res://begegnung.gd")
const ZaehlerSkript := preload("res://zaehler.gd")
const PunkteSkript := preload("res://punkte_anzeige.gd")
const SethiSkript := preload("res://sethi_ki.gd")
const MinikarteSkript := preload("res://dorf_minikarte.gd")
const MenuSkript := preload("res://spielmenu.gd")
const ChatSkript := preload("res://chat.gd")

var zustand                # der Spielzustand (dorf_zustand.gd)
var online := false        # spielen wir übers Netz?
var meine_plaetze := []    # welche Spieler auf DIESEM Bildschirm zu sehen sind

var welt
var figuren := []
var begegnung_knoten := []
# Diese Anzeigen gibt es nur für "meine" Spieler, darum nach Spieler-Platz sortiert:
var kameras := {}
var hinweis_labels := {}
var dialog_labels := {}
var zaehler := {}          # das Begegnungs-Abzeichen
var zeit_label: Label
var himmel: CanvasModulate
var gross_text: Label
var schwarz: ColorRect
var sonne: Control
var menu         # das Spielmenü (Esc)
var chat = null  # der Chat (nur online)
var sethi = null # der Computer-Gegner (nur beim Alleine-Spielen, wenn eingeschaltet)


func _ready() -> void:
	Spiel.extras = {}   # ein neuer Durchgang beginnt
	online = Netz.ist_online()
	zustand = ZustandSkript.new([], Netz.dorf_zufall if online else -1)
	zustand.ereignis.connect(_bei_ereignis)
	if online:
		meine_plaetze = [Netz.mein_platz]
		Netz.spiel_zustand = zustand
		if not Netz.letzter_stand.is_empty():
			Netz.wende_an(zustand, Netz.letzter_stand)
	else:
		meine_plaetze = range(Spiel.anzahl)
	_baue_bildschirm()
	_setze_figuren()
	_baue_anzeige()
	_aktualisiere_zaehler()
	menu = MenuSkript.new()
	add_child(menu)
	Touch.setze_modus("spiel")
	if Spiel.mit_sethi():
		sethi = SethiSkript.new(zustand, Spiel.anzahl)
	if online:
		chat = ChatSkript.new()
		add_child(chat)
		chat.nachricht.connect(func(platz, text): figuren[platz].sage(text))
	Spiel.musik("musik_dorf")
	gross_text.text = "Ägypten, vor etwa 3500 Jahren.\nEin ganz normaler Tag am Nil …\n\nDie Götter sehen alles.\n%s\n\n%s\n[Leertaste / A] Los geht's      [Esc] Menü" % [
		("Wenn du fertig bist, geh nach Hause schlafen." if Spiel.anzahl == 1 else "Wenn ihr fertig seid, geht nach Hause schlafen.") \
			+ ("\n\nSethi, der freche Lehrling des Seth, spielt gegen dich!\nWer hat am Ende mehr Punkte?" if Spiel.mit_sethi() else ""),
		_steuerung_text()]


func _steuerung_text() -> String:
	if Spiel.anzahl == 1:
		return "Laufen: WASD / Pfeile / Stick   Sprechen: E / Enter / A"
	if online:
		return "Laufen: WASD / Pfeile / Stick   Sprechen: E / Enter / A\nSchubsen: Q / X   Chat: T / Y"
	return "Schubsen: %s [Q], %s [Shift rechts], Controller [X]" % [
		Spiel.spieler[0]["name"], Spiel.spieler[1]["name"]]


# ---------- Eingabe -> Befehle ----------

# Welche Tasten-Sätze steuern welchen Spieler? [Tasten-Satz, Spieler-Platz]
# An einem Rechner: Satz 0 -> Spieler 0, Satz 1 -> Spieler 1.
# Online und alleine: beide Sätze (und jeder Controller) steuern die eigene Figur.
func _eingaben() -> Array:
	if online:
		return [[0, Netz.mein_platz], [1, Netz.mein_platz]]
	if Spiel.anzahl == 1:
		return [[0, 0], [1, 0]]
	return [[0, 0], [1, 1]]


func _befehl(platz: int, was: String, wert = null) -> void:
	if online:
		Netz.sende_befehl(was, wert)
	else:
		zustand.befehl(platz, was, wert)


func _richtung(satz: int) -> Vector2:
	return Input.get_vector(
		Spiel.aktion(satz, "links"), Spiel.aktion(satz, "rechts"),
		Spiel.aktion(satz, "hoch"), Spiel.aktion(satz, "runter"))


# Name der Taste für Hinweise (online zeigen wir immer den ersten Tasten-Satz)
func _knopf(platz: int, was: String) -> String:
	if Touch.an and platz == _touch_platz():  # auf dem Touchscreen: A und nummerierte Antworten
		match was:
			"aktion":
				return "A"
			"links":
				return "1"
			"rechts":
				return "2"
			"runter":
				return "3"
	return Spiel.knopf_name(0 if online else platz, was)


func _physics_process(delta: float) -> void:
	var gesperrt: bool = menu.offen or (chat != null and chat.offen)
	if online:  # online läuft das Spiel weiter, nur die eigene Figur bleibt stehen
		var richtung := Vector2.ZERO if gesperrt else (_richtung(0) + _richtung(1)).limit_length(1.0)
		Netz.sende_laufen(richtung, delta)
		return
	if gesperrt:  # an einem Rechner: Pause
		return
	if Spiel.anzahl == 1:   # alleine: alle Tasten und Controller steuern die eine Figur
		zustand.befehl(0, "laufen", (_richtung(0) + _richtung(1)).limit_length(1.0))
	else:
		for i in Spiel.anzahl:
			zustand.befehl(i, "laufen", _richtung(i))
	if sethi != null:
		sethi.denke(delta)   # Sethi überlegt, was er als Nächstes tut
	zustand.schritt(delta)  # an einem Rechner sind wir selbst der Chef


func _process(_delta: float) -> void:
	for i in kameras:
		kameras[i].position = figuren[i].position + Vector2(0, -40)
	welt.setze_schlaefer(zustand.anzahl_schlaefer())

	if zustand.phase == "tag":
		_faerbe_himmel()
		sonne.queue_redraw()
		var rest := int(ceilf(zustand.restzeit()))
		zeit_label.text = "Noch %d:%02d" % [rest / 60, rest % 60]
		if rest <= 30:  # die letzten 30 Sekunden in Orange
			zeit_label.add_theme_color_override("font_color", Color(1, 0.6, 0.2))
		_aktualisiere_hinweise()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or menu.offen or (chat != null and chat.offen):
		return
	# Spielmenü: Esc jederzeit, Menü-Knopf am Controller während des Tages
	if event.is_action_pressed("menu") and (zustand.phase == "tag" or event is InputEventKey):
		get_viewport().set_input_as_handled()
		menu.oeffnen()
		return
	if chat != null and event.is_action_pressed("chat"):
		get_viewport().set_input_as_handled()
		chat.oeffnen(event is InputEventKey)
		return
	# Die LINKE Shift-Taste gehört niemandem (Spieler 2 schubst nur mit der rechten)
	if event is InputEventKey and event.keycode == KEY_SHIFT and event.location == KEY_LOCATION_LEFT:
		return
	if event.is_action_pressed("start"):
		_befehl(-1, "start")
	if zustand.phase != "tag":
		return

	for paar in _eingaben():
		var satz: int = paar[0]
		var i: int = paar[1]
		if event.is_action_pressed(Spiel.aktion(satz, "schubsen")):
			_befehl(i, "schubsen")
			return
		if event.is_action_pressed(Spiel.aktion(satz, "aktion")):
			_befehl(i, "aktion")
			return
		var dialog: Dictionary = zustand.spieler[i]["dialog"]
		if dialog.is_empty() or dialog["phase"] != "frage":
			continue
		# Entscheiden nur mit Tasten oder Steuerkreuz, nicht mit dem Stick
		# (sonst wählt man aus Versehen, weil man den Stick noch gedrückt hält)
		if event is InputEventJoypadMotion:
			continue
		if event.is_action_pressed(Spiel.aktion(satz, "links")):
			_befehl(i, "waehlen", 0)
			return
		elif event.is_action_pressed(Spiel.aktion(satz, "rechts")):
			_befehl(i, "waehlen", 1)
			return
		elif event.is_action_pressed(Spiel.aktion(satz, "runter")):
			_befehl(i, "waehlen", 2)
			return


# ---------- Ereignisse aus dem Spielzustand ----------

func _bei_ereignis(art: String, daten: Dictionary) -> void:
	var meins: bool = daten.has("spieler") and daten["spieler"] in meine_plaetze
	match art:
		"tag_beginnt":
			gross_text.text = ""
		"dialog_offen":
			if meins:
				Spiel.ton("sprechen")
				_zeige_frage(daten["spieler"])
			if daten["spieler"] == _touch_platz():  # Antworten zum Antippen
				var texte := []
				for option in zustand.begegnungen[daten["begegnung"]]["daten"]["optionen"]:
					texte.append("%d  %s" % [texte.size() + 1, option["text"]])
				Touch.zeige_wahl(texte)
		"gewaehlt":
			if sethi != null and daten["spieler"] == sethi.platz:
				figuren[sethi.platz].sage(sethi.spruch(daten["gut"]))
			if daten["spieler"] == _touch_platz():
				Touch.verstecke_wahl()
			begegnung_knoten[daten["begegnung"]].queue_redraw()
			_aktualisiere_zaehler()
			if meins:
				Spiel.ton("gut" if daten["gut"] else "boese")
				_zeige_antwort(daten["spieler"])
		"dialog_zu":
			if meins:
				dialog_labels[daten["spieler"]].visible = false
		"geschubst":
			if sethi != null and daten["wer"] == sethi.platz:
				figuren[sethi.platz].sage("Aus dem Weg!")
			Spiel.ton("schubs")
		"schlaeft":
			if meins:
				Spiel.ton("schlafen")
		"abend":
			Touch.verstecke_wahl()
			_zeige_abend(daten["eingeschlafen"])
		"weiter":
			gross_text.text = _nacht_text() + "\n\nDie Reise ins Totenreich beginnt …\n\n[Leertaste / A] Weiter"
			Spiel.sprich(_nacht_text() + " Die Reise ins Totenreich beginnt.")
		"zum_gericht":
			Spiel.still()
			Spiel.buch = zustand.buch   # Thots Buch fürs Gericht mitnehmen
			var menschen := []
			for s in Spiel.mitspieler():
				menschen.append(s["name"])
			Spiel.zeit_dazu(menschen, zustand.zeit)   # wie lange der Tag gedauert hat (Sethi bekommt keinen Zeitbonus)
			get_tree().change_scene_to_file("res://mumie.tscn")


# Wen steuert die Touch-Steuerung? Online die eigene Figur, an einem Rechner Spieler 1.
func _touch_platz() -> int:
	return Netz.mein_platz if online else 0


func _aktualisiere_hinweise() -> void:
	for i in meine_plaetze:
		var s: Dictionary = zustand.spieler[i]
		var taste := _knopf(i, "aktion")
		if not s["dialog"].is_empty():
			hinweis_labels[i].text = ""
		elif s["schlaeft"]:
			hinweis_labels[i].text = "Zzz … du schläfst.   [%s] Aufwachen" % taste
		elif s["am_haus"]:
			hinweis_labels[i].text = "[%s] Schlafen gehen" % taste
		elif s["naechste"] >= 0:
			hinweis_labels[i].text = "[%s] %s" % [taste, zustand.begegnungen[s["naechste"]]["daten"]["titel"]]
		elif zustand.alles_erledigt(i):
			hinweis_labels[i].text = "Alles erledigt! Geh nach Hause schlafen."
		else:
			hinweis_labels[i].text = ""


func _aktualisiere_zaehler() -> void:
	for i in meine_plaetze:
		zaehler[i].setze(zustand.anzahl_erledigt(i), zustand.begegnungen.size())


func _faerbe_himmel() -> void:
	var t: float = zustand.zeit / zustand.tag_dauer
	var farbe := Color.WHITE
	if t > 0.65:
		farbe = Color.WHITE.lerp(Color(1.0, 0.72, 0.5), clampf((t - 0.65) / 0.25, 0.0, 1.0))
	if t > 0.9:
		farbe = Color(1.0, 0.72, 0.5).lerp(Color(0.55, 0.45, 0.65), clampf((t - 0.9) / 0.1, 0.0, 1.0))
	himmel.color = farbe


func _zeige_abend(eingeschlafen: bool) -> void:
	for i in meine_plaetze:
		dialog_labels[i].visible = false
		hinweis_labels[i].text = ""
	var namen := PackedStringArray()
	for s in zustand.spieler:
		namen.append(s["name"])
	zeit_label.text = ""
	Spiel.musik_ausblenden(3.0)
	Spiel.ton("gong")
	var blende := create_tween()
	blende.tween_property(schwarz, "color:a", 0.8, 4.0)
	if eingeschlafen:
		gross_text.text = "Müde vom langen Tag %s sich\n%s schlafen …" % ["legte" if namen.size() == 1 else "legten", " und ".join(namen)]
	else:
		gross_text.text = "Die Sonne geht unter über dem Nil …"
	await get_tree().create_timer(3.0).timeout
	if zustand.phase == "abend":  # (falls es nicht schon weitergeht)
		gross_text.text = _nacht_text()


func _nacht_text() -> String:
	var namen := PackedStringArray()
	for s in zustand.spieler:
		namen.append(s["name"])
	if namen.size() == 1:
		return "In dieser Nacht schlief %s ein\nund wachte nicht mehr auf." % namen[0]
	return "In dieser Nacht schliefen %s ein\nund wachten nicht mehr auf." % " und ".join(namen)


# ---------- Dialoge anzeigen ----------

func _zeige_frage(i: int) -> void:
	var b: Dictionary = zustand.begegnungen[zustand.spieler[i]["dialog"]["begegnung"]]["daten"]
	var tasten_fuer_wahl := ["links", "rechts", "runter"]
	var text: String = b["frage"] + "\n"
	for n in b["optionen"].size():
		text += "\n[%s] %s" % [_knopf(i, tasten_fuer_wahl[n]), b["optionen"][n]["text"]]
	dialog_labels[i].text = text
	_platziere_dialog(i)
	dialog_labels[i].visible = true
	Spiel.sprich(b["frage"], "kind" if b["art"] == "kind" else "erzaehler")


func _zeige_antwort(i: int) -> void:
	var dialog: Dictionary = zustand.spieler[i]["dialog"]
	var wahl: Dictionary = zustand.begegnungen[dialog["begegnung"]]["daten"]["optionen"][dialog["wahl"]]
	dialog_labels[i].text = "%s\n\n[%s] Weiter" % [wahl["antwort"], _knopf(i, "aktion")]
	Spiel.sprich(wahl["antwort"])
	_platziere_dialog(i)


# Der Dialogkasten wächst mit dem Text nach oben, damit nichts abgeschnitten wird.
func _platziere_dialog(i: int) -> void:
	var kasten: Label = dialog_labels[i]
	kasten.size = Vector2(kasten.size.x, 0)
	kasten.size.y = maxf(kasten.get_minimum_size().y, 150.0)
	kasten.position.y = 708.0 - kasten.size.y


# ---------- Aufbau: Bildschirm (geteilt oder Vollbild) ----------

# Wo auf dem Bildschirm ist die Ansicht Nummer v? (links, Breite)
func _bereich(v: int) -> Vector2:
	var anzahl := meine_plaetze.size()
	var breite := (1280.0 - 6.0 * (anzahl - 1)) / anzahl
	return Vector2(v * (breite + 6.0), breite)


func _baue_bildschirm() -> void:
	var reihe := HBoxContainer.new()
	reihe.set_anchors_preset(Control.PRESET_FULL_RECT)
	reihe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reihe.add_theme_constant_override("separation", 0)
	add_child(reihe)

	var erste_welt: World2D = null
	for v in meine_plaetze.size():
		if v > 0:
			var trennlinie := ColorRect.new()
			trennlinie.color = Color(0.25, 0.15, 0.05)
			trennlinie.custom_minimum_size = Vector2(6, 0)
			reihe.add_child(trennlinie)

		var rahmen := SubViewportContainer.new()
		rahmen.stretch = true
		rahmen.focus_mode = Control.FOCUS_NONE           # die Spielansicht soll nie den Fokus holen
		rahmen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rahmen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rahmen.size_flags_vertical = Control.SIZE_EXPAND_FILL
		reihe.add_child(rahmen)

		var fenster := SubViewport.new()
		rahmen.add_child(fenster)

		if v == 0:
			welt = WeltSkript.new()
			welt.karte = zustand.karte
			fenster.add_child(welt)
			erste_welt = fenster.world_2d
			himmel = CanvasModulate.new()
			welt.add_child(himmel)
			for k in zustand.begegnungen.size():
				var b = BegegnungSkript.new()
				b.zustand = zustand
				b.nummer = k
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
		kamera.limit_right = int(zustand.karte.groesse.x)
		kamera.limit_bottom = int(zustand.karte.groesse.y)
		fenster.add_child(kamera)
		kameras[meine_plaetze[v]] = kamera


func _setze_figuren() -> void:
	for i in zustand.spieler.size():   # die Mitspieler und (falls an) Sethi
		var info: Dictionary = Spiel.info(i)
		var f = FigurSkript.new()
		f.zustand = zustand
		f.nummer = i
		f.farbe = info["farbe"]
		f.groesse = info["groesse"]
		f.bart = info["bart"]
		f.weich = online   # online gleitet die Figur zwischen den Nachrichten vom Server
		welt.add_child(f)
		figuren.append(f)
		if kameras.has(i):
			kameras[i].position = f.position
			kameras[i].reset_smoothing()


# ---------- Aufbau: Anzeigen ----------

func _baue_anzeige() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)

	for v in meine_plaetze.size():
		var i: int = meine_plaetze[v]
		var bereich := _bereich(v)
		var links := bereich.x
		var breite := bereich.y
		var rechts_buendig := v == 1   # die zweite Ansicht hat ihre Anzeigen rechts

		var name_label := _neues_label(26, Spiel.spieler[i]["farbe"])
		name_label.text = Spiel.spieler[i]["name"]
		name_label.size = Vector2(breite - 32, 40)
		name_label.position = Vector2(links + 16, 8)
		if rechts_buendig:  # Name ganz rechts, damit die Sonnenuhr frei bleibt
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ebene.add_child(name_label)

		var abzeichen = ZaehlerSkript.new()
		abzeichen.farbe = Spiel.spieler[i]["farbe"]
		ebene.add_child(abzeichen)
		abzeichen.position = Vector2(links + 16, 44)
		if rechts_buendig:
			abzeichen.position.x = links + breite - 16 - abzeichen.size.x
		zaehler[i] = abzeichen

		# Punkte-Abzeichen gleich daneben (Punkte, Zeit, Zeitbonus)
		var punkte = PunkteSkript.new()
		punkte.zustand = zustand
		punkte.platz = i
		ebene.add_child(punkte)
		punkte.position = Vector2(abzeichen.position.x + abzeichen.size.x + 12, 50)
		if rechts_buendig:
			punkte.position.x = abzeichen.position.x - 12 - punkte.size.x

		# Minikarte mit den Aufgaben, unter dem Zähler
		var minikarte = MinikarteSkript.new()
		minikarte.zustand = zustand
		minikarte.nummer = i
		ebene.add_child(minikarte)
		minikarte.position = Vector2(links + 20, abzeichen.position.y + abzeichen.size.y + 16)
		if rechts_buendig:
			minikarte.position.x = links + breite - 20 - minikarte.size.x

		var hinweis := _neues_label(24, Color(1, 0.92, 0.6))
		hinweis.size = Vector2(breite, 40)
		hinweis.position = Vector2(links, 668)
		hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ebene.add_child(hinweis)
		hinweis_labels[i] = hinweis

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
		dialog.size = Vector2(minf(breite - 36, 700), 230)
		dialog.position = Vector2(links + (breite - dialog.size.x) / 2.0, 476)
		dialog.visible = false
		ebene.add_child(dialog)
		dialog_labels[i] = dialog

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
	var dauer := int(zustand.tag_dauer)
	zeit_label.text = "Noch %d:%02d" % [dauer / 60, dauer % 60]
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
	gross_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ebene.add_child(gross_text)


func _male_sonne() -> void:
	var t := clampf(zustand.zeit / zustand.tag_dauer, 0.0, 1.0)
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
