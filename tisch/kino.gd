extends Node
# DAS KINO spart Rechenkraft auf dem Handy: Figuren bestehen aus sehr vielen kleinen Formen. Statt alle in
# jedem Bild neu zu malen, malt das Kino sie auf unsichtbare Leinwände und erneuert reihum immer nur eine.
# Auf den Bildschirm kommen dann nur noch fertige Bildchen.
#
#   kino.setze(2, func(ci, o, teil): Maler.gast(ci, o, 1.0, 5, {"teil": teil}))   # Figur Nummer 2
#   kino.zeige(self, 2, Vector2(300, 400), 0.9, "koerper")                        # in _draw()
#
# Wer zeigt, braucht als "material" Kino.klebstoff(), sonst bekommen die Bildchen dunkle Ränder.

const BREIT := 240.0            # Platz für eine Figur
const HOCH := 250.0
const FUSS := Vector2(120, 172) # wo die Figur in ihrem Feld steht
const PRO_WAND := 3

var _waende := []               # {"bild": SubViewport, "maler": {Platz: Callable}}
var _dran := 0
var _fein := 1.0


func _init(anzahl: int) -> void:
	for i in ceili(float(anzahl) / PRO_WAND):
		_waende.append({"maler": {}})


func _ready() -> void:
	_fein = clampf(get_window().size.y / 720.0, 1.0, 2.0)
	for w in _waende:
		w["bild"] = leinwand(self, Vector2(BREIT * PRO_WAND, HOCH * 2.0), _fein, _male_wand.bind(w))


# Eine unsichtbare Leinwand, die einmal bemalt wird
static func leinwand(eltern: Node, groesse: Vector2, fein: float, malen: Callable) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i((groesse * fein).ceil())
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Node2D.new()
	n.scale = Vector2.ONE * fein
	n.draw.connect(malen.bind(n))
	v.add_child(n)
	eltern.add_child(v)
	return v


static func klebstoff() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return m


func setze(nr: int, malen: Callable) -> void:
	_waende[int(nr / float(PRO_WAND))]["maler"][nr % PRO_WAND] = malen


func _male_wand(n: Node2D, w: Dictionary) -> void:
	for k in w["maler"]:
		var o := FUSS + Vector2(k * BREIT, 0)
		w["maler"][k].call(n, o, "koerper")
		w["maler"][k].call(n, o + Vector2(0, HOCH), "arme")


func _process(_delta: float) -> void:
	_dran = (_dran + 1) % _waende.size()
	var v: SubViewport = _waende[_dran]["bild"]
	v.get_child(0).queue_redraw()
	v.render_target_update_mode = SubViewport.UPDATE_ONCE


# teil: "koerper", "arme" oder leer für beides
func zeige(ci: CanvasItem, nr: int, o: Vector2, s: float, teil := "") -> void:
	var v: SubViewport = _waende[int(nr / float(PRO_WAND))]["bild"]
	for t in ["koerper", "arme"]:
		if teil.is_empty() or teil == t:
			var feld := Rect2(Vector2((nr % PRO_WAND) * BREIT, HOCH if t == "arme" else 0.0) * _fein, Vector2(BREIT, HOCH) * _fein)
			ci.draw_texture_rect_region(v.get_texture(), Rect2(o - FUSS * s, Vector2(BREIT, HOCH) * s), feld)
