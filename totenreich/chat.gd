extends CanvasLayer
# DER CHAT (nur online)
# T öffnet das Eingabefeld (Enter = senden, Esc = abbrechen).
# Y am Controller oder 1–6 auf der Tastatur: Schnellnachrichten.
# Nachrichten erscheinen unten links im Verlauf. dorf.gd zeigt sie zusätzlich als Sprechblase.

signal nachricht(platz: int, text: String)

# ================================================================
#  HIER DARFST DU AUSPROBIEREN! (eigene Schnellnachrichten)
# ================================================================
var schnellnachrichten := [
	"Hallo!", "Komm mal her!", "Warte auf mich!", "Gut gemacht!", "Ich gehe schlafen.", "Hihi!",
]
# ================================================================

var offen := false
var verlauf: VBoxContainer
var eingabe_flaeche: Control
var feld: LineEdit
var knoepfe := []


func _ready() -> void:
	layer = 40
	Netz.chat_empfangen.connect(_empfangen)

	verlauf = VBoxContainer.new()
	verlauf.position = Vector2(16, 360)
	verlauf.size = Vector2(520, 250)
	verlauf.alignment = BoxContainer.ALIGNMENT_END
	verlauf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(verlauf)

	eingabe_flaeche = Control.new()
	eingabe_flaeche.visible = false
	add_child(eingabe_flaeche)

	var kasten := Panel.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.22, 0.08, 0.38, 0.95)
	stil.border_color = Color(1, 0.82, 0.15)
	stil.set_border_width_all(4)
	stil.set_corner_radius_all(14)
	kasten.add_theme_stylebox_override("panel", stil)
	kasten.position = Vector2(340, 150)
	kasten.size = Vector2(600, 440)
	eingabe_flaeche.add_child(kasten)

	var titel := Label.new()
	titel.text = "Nachricht an deinen Mitspieler"
	titel.size = Vector2(600, 40)
	titel.position = Vector2(0, 12)
	titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titel.add_theme_font_size_override("font_size", 24)
	titel.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	kasten.add_child(titel)

	for n in schnellnachrichten.size():
		var knopf := Button.new()
		knopf.text = "%d  %s" % [n + 1, schnellnachrichten[n]]
		knopf.size = Vector2(270, 50)
		knopf.position = Vector2(20 + (n % 2) * 290, 64 + (n / 2) * 62)
		knopf.add_theme_font_size_override("font_size", 20)
		knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
		knopf.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
		knopf.add_theme_color_override("font_focus_color", Color(1, 1, 0.8))
		knopf.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
		for art in ["normal", "hover", "focus", "pressed"]:
			var knopf_stil := StyleBoxFlat.new()
			knopf_stil.bg_color = Color(0.3, 0.12, 0.48) if art == "normal" else Color(0.42, 0.18, 0.62)
			knopf_stil.border_color = Color(1, 0.82, 0.15, 0.6) if art == "normal" else Color(1, 0.95, 0.55)
			knopf_stil.set_border_width_all(2 if art == "normal" else 4)
			knopf_stil.set_corner_radius_all(10)
			knopf_stil.content_margin_left = 14
			knopf.add_theme_stylebox_override(art, knopf_stil)
		knopf.pressed.connect(_sende.bind(schnellnachrichten[n]))
		kasten.add_child(knopf)
		knoepfe.append(knopf)

	feld = LineEdit.new()
	feld.placeholder_text = "Oder selbst tippen … (Enter = senden)"
	feld.max_length = 80
	feld.position = Vector2(20, 270)
	feld.size = Vector2(560, 56)
	feld.add_theme_font_size_override("font_size", 22)
	feld.text_submitted.connect(_sende)
	kasten.add_child(feld)

	var hilfe := Label.new()
	hilfe.text = "Esc oder B = schließen"
	hilfe.size = Vector2(600, 30)
	hilfe.position = Vector2(0, 390)
	hilfe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hilfe.add_theme_font_size_override("font_size", 16)
	hilfe.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	kasten.add_child(hilfe)


# mit_tastatur: Eingabefeld gleich bereit zum Tippen, sonst die Schnellnachrichten
func oeffnen(mit_tastatur: bool) -> void:
	if offen:
		return
	offen = true
	feld.text = ""
	eingabe_flaeche.visible = true
	if mit_tastatur:
		feld.grab_focus()
	else:
		knoepfe[0].grab_focus()


func schliessen() -> void:
	offen = false
	eingabe_flaeche.visible = false
	var fokus := get_viewport().gui_get_focus_owner()
	if fokus:
		fokus.release_focus()


func _sende(text: String) -> void:
	text = text.strip_edges()
	if not text.is_empty():
		Netz.sende_chat(text)
	schliessen()


func _input(event: InputEvent) -> void:
	if not offen:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		schliessen()
		return
	# Zahlen 1–6: Schnellnachricht (nur, wenn man nicht gerade tippt)
	if event is InputEventKey and event.pressed and not event.echo and feld.text.is_empty():
		var nummer: int = event.keycode - KEY_1
		if nummer >= 0 and nummer < schnellnachrichten.size():
			get_viewport().set_input_as_handled()
			_sende(schnellnachrichten[nummer])


func _empfangen(platz: int, text: String) -> void:
	var zeile := Label.new()
	zeile.text = "%s: %s" % [Spiel.spieler[platz]["name"], text]
	zeile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zeile.custom_minimum_size = Vector2(520, 0)
	zeile.add_theme_font_size_override("font_size", 20)
	zeile.add_theme_color_override("font_color", Spiel.spieler[platz]["farbe"].lightened(0.3))
	zeile.add_theme_color_override("font_outline_color", Color.BLACK)
	zeile.add_theme_constant_override("outline_size", 6)
	verlauf.add_child(zeile)
	while verlauf.get_child_count() > 5:
		verlauf.get_child(0).queue_free()
		verlauf.remove_child(verlauf.get_child(0))
	# Nach 12 Sekunden langsam ausblenden
	var blende := zeile.create_tween()
	blende.tween_interval(12.0)
	blende.tween_property(zeile, "modulate:a", 0.0, 2.0)
	blende.tween_callback(zeile.queue_free)
	Spiel.ton("sprechen")
	nachricht.emit(platz, text)
