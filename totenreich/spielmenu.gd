extends CanvasLayer
# DAS SPIELMENÜ (Esc oder Menü-Knopf am Controller)
# Weiterspielen, Musik an/aus, Töne an/aus, zurück zum Hauptmenü, Spiel beenden.
# dorf.gd und wiegen.gd fügen es ein. Ob das Spiel währenddessen anhält, entscheiden die.

signal geschlossen

const Anleitung := preload("res://anleitung.gd")

var offen := false
var musik_knopf: Button
var toene_knopf: Button
var stimmen_knopf: Button
var stimme_knopf: Button   # welche Stimme vorliest
var erster_knopf: Button
var flaeche: Control


func _ready() -> void:
	layer = 50
	flaeche = Control.new()
	flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	flaeche.visible = false
	add_child(flaeche)

	var abdunkeln := ColorRect.new()
	abdunkeln.color = Color(0, 0, 0, 0.6)
	abdunkeln.size = Vector2(1280, 720)
	flaeche.add_child(abdunkeln)

	var kasten := Panel.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.22, 0.08, 0.38, 0.97)
	stil.border_color = Color(1, 0.82, 0.15)
	stil.set_border_width_all(5)
	stil.set_corner_radius_all(20)
	kasten.add_theme_stylebox_override("panel", stil)
	var hoehe := 608.0 if OS.has_feature("web") else 676.0
	kasten.size = Vector2(460, hoehe)
	kasten.position = Vector2((1280 - 460) / 2.0, (720 - hoehe) / 2.0)
	flaeche.add_child(kasten)

	var titel := Label.new()
	titel.text = "Pause"
	titel.size = Vector2(460, 60)
	titel.position = Vector2(0, 16)
	titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titel.add_theme_font_size_override("font_size", 40)
	titel.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	kasten.add_child(titel)

	var y := 88.0
	var abstand := 68.0
	erster_knopf = _knopf(kasten, "Weiterspielen", y, schliessen)
	y += abstand
	_knopf(kasten, "So geht's", y, _zeige_anleitung)
	y += abstand
	musik_knopf = _knopf(kasten, "", y, func(): Spiel.setze_musik(not Spiel.musik_an); _beschrifte())
	y += abstand
	toene_knopf = _knopf(kasten, "", y, func(): Spiel.setze_toene(not Spiel.toene_an); _beschrifte(); Spiel.ton("sprechen"))
	y += abstand
	stimmen_knopf = _knopf(kasten, "", y, func(): Spiel.setze_stimmen(not Spiel.stimmen_an); _beschrifte(); Spiel.sprich("Hallo!"))
	y += abstand
	stimme_knopf = _knopf(kasten, "", y, _andere_stimme)
	y += abstand
	_knopf(kasten, "Zum Hauptmenü", y, _zum_hauptmenue)
	if not OS.has_feature("web"):  # im Browser schließt man einfach den Tab
		y += abstand
		_knopf(kasten, "Spiel beenden", y, func(): get_tree().quit())
	_beschrifte()


func _knopf(kasten: Control, text: String, y: float, wenn_gedrueckt: Callable) -> Button:
	var knopf := Button.new()
	knopf.text = text
	knopf.position = Vector2(40, y)
	knopf.size = Vector2(380, 60)
	knopf.add_theme_font_size_override("font_size", 26)
	knopf.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	knopf.add_theme_color_override("font_focus_color", Color(1, 1, 0.8))
	knopf.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
	for art in ["normal", "hover", "focus", "pressed"]:
		var stil := StyleBoxFlat.new()
		stil.bg_color = Color(0.22, 0.08, 0.38) if art == "normal" else Color(0.38, 0.15, 0.58)
		stil.border_color = Color(1, 0.82, 0.15) if art == "normal" else Color(1, 0.95, 0.55)
		stil.set_border_width_all(3 if art == "normal" else 6)
		stil.set_corner_radius_all(14)
		knopf.add_theme_stylebox_override(art, stil)
	knopf.pressed.connect(wenn_gedrueckt)
	kasten.add_child(knopf)
	return knopf


func _beschrifte() -> void:
	musik_knopf.text = "Musik: AN" if Spiel.musik_an else "Musik: AUS"
	toene_knopf.text = "Töne: AN" if Spiel.toene_an else "Töne: AUS"
	stimmen_knopf.text = "Stimmen: AN" if Spiel.stimmen_an else "Stimmen: AUS"
	stimme_knopf.text = "Stimme: %s" % Spiel.stimmen_name()
	stimme_knopf.disabled = Spiel.stimmen_liste().size() < 2


# Nächste Stimme: sie stellt sich gleich vor
func _andere_stimme() -> void:
	Spiel.naechste_stimme()
	_beschrifte()
	if not Spiel.stimmen_an:   # wer eine Stimme aussucht, will sie auch hören
		Spiel.setze_stimmen(true)
		_beschrifte()
	Spiel.sprich("Hallo, ich bin %s. Soll ich vorlesen?" % Spiel.stimmen_name())


# Die Spiel-Erklärung über dem Pause-Menü
func _zeige_anleitung() -> void:
	var a = Anleitung.new()
	a.fertig.connect(func():
		a.queue_free()
		erster_knopf.grab_focus())
	flaeche.add_child(a)


func oeffnen() -> void:
	if offen:
		return
	offen = true
	_beschrifte()
	flaeche.visible = true
	erster_knopf.grab_focus()
	Spiel.ton("sprechen")


func schliessen() -> void:
	if not offen:
		return
	offen = false
	flaeche.visible = false
	var fokus := get_viewport().gui_get_focus_owner()
	if fokus:
		fokus.release_focus()
	geschlossen.emit()


func _zum_hauptmenue() -> void:
	offen = false
	if Netz.ist_online():
		Netz.trennen()
	Spiel.still()
	Spiel.musik("musik_dorf")
	get_tree().change_scene_to_file("res://titel.tscn")


func _unhandled_input(event: InputEvent) -> void:
	# Esc / Menü-Knopf / B schließt das Menü wieder
	if offen and (event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		schliessen()
