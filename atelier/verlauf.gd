extends RefCounted
# FARBVERLÄUFE für gemalte Flächen. (Die Räume selbst stehen in hintergrund.gd und werkzeuge/raum/.)


static func vier(c: CanvasItem, a: Vector2, b: Vector2, d: Vector2, e: Vector2, fa: Color, fb: Color, fd: Color, fe: Color) -> void:
	c.draw_polygon(PackedVector2Array([a, b, d, e]), PackedColorArray([fa, fb, fd, fe]))


static func kasten(c: CanvasItem, r: Rect2, oben: Color, unten: Color) -> void:
	vier(c, r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y), oben, oben, unten, unten)
