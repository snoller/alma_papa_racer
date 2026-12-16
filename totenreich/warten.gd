extends Control
# Wartebildschirm fürs Online-Spielen: "Verbinde …", "Raum-Code: IBIS-42, warte auf Mitspieler …"
# Der Text kommt vom Netz (netz.gd). Mit Esc (oder B am Controller) geht es zurück.

var text: Label
var zeit := 0.0


func _ready() -> void:
	size = Vector2(1280, 720)
	var hintergrund := ColorRect.new()
	hintergrund.color = Color(0.12, 0.05, 0.2)
	hintergrund.size = Vector2(1280, 720)
	add_child(hintergrund)

	text = Label.new()
	text.size = Vector2(1280, 620)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 40)
	text.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	text.add_theme_color_override("font_outline_color", Color.BLACK)
	text.add_theme_constant_override("outline_size", 10)
	add_child(text)

	Touch.setze_modus("aus")
	var zurueck := Button.new()   # zum Antippen (oder Esc / B)
	zurueck.text = "Zurück zum Menü"
	zurueck.size = Vector2(300, 56)
	zurueck.position = Vector2((1280 - 300) / 2.0, 640)
	zurueck.add_theme_font_size_override("font_size", 22)
	zurueck.focus_mode = Control.FOCUS_NONE
	zurueck.pressed.connect(_zurueck)
	add_child(zurueck)

	Netz.status_geaendert.connect(_neuer_text)
	_neuer_text(Netz.status_text)


func _neuer_text(neu: String) -> void:
	text.text = neu.replace("\n\n[Esc] Zurück", "")


func _process(delta: float) -> void:
	zeit += delta
	text.modulate.a = 0.75 + 0.25 * sin(zeit * 3.0)  # sanftes Pulsieren


func _unhandled_input(event: InputEvent) -> void:
	var zurueck: bool = event.is_action_pressed("ui_cancel") \
		or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)
	if zurueck and Netz.modus != "server":
		_zurueck()


func _zurueck() -> void:
	Netz.trennen()
	get_tree().change_scene_to_file("res://titel.tscn")
