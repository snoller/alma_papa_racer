extends Control
# Wartebildschirm fürs Online-Spielen: "Verbinde …", "Warte auf Mitspieler …"
# Der Text kommt vom Netz (netz.gd).

var text: Label
var zeit := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var hintergrund := ColorRect.new()
	hintergrund.color = Color(0.12, 0.05, 0.2)
	hintergrund.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(hintergrund)

	text = Label.new()
	text.size = Vector2(1280, 720)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 40)
	text.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	text.add_theme_color_override("font_outline_color", Color.BLACK)
	text.add_theme_constant_override("outline_size", 10)
	add_child(text)

	Netz.status_geaendert.connect(_neuer_text)
	_neuer_text(Netz.status_text)


func _neuer_text(neu: String) -> void:
	text.text = neu


func _process(delta: float) -> void:
	zeit += delta
	text.modulate.a = 0.75 + 0.25 * sin(zeit * 3.0)  # sanftes Pulsieren
