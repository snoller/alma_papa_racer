extends RefCounted
# WAS IN DER SPIEL-ERKLÄRUNG STEHT. Texte hier ändern, die Bilder malt male().

const Maler := preload("res://maler.gd")

var hintergrund := Color("479a90")
var seiten := [
	{"titel": "Familienessen!", "text": "Drei Gänge, eine Regel: Kein Handy bei Tisch!\nWer am Ende die meisten Punkte hat, gewinnt."},
	{"titel": "Essen oder spicken?", "text": "„Happs!“ antippen: aufessen gibt sichere Punkte.\nHandy gedrückt halten: gibt immer mehr Punkte, ist aber verboten!",
		"text_tastatur": "Leertaste: essen, das gibt sichere Punkte.\nH gedrückt halten: heimlich ans Handy. Mehr Punkte, aber verboten!"},
	{"titel": "Nicht erwischen lassen!", "text": "Sagt Oma „Hm?“, schnell das Handy weg!\nLeuchtet bei jemandem das Gesicht blau? Antippen und erwischen!"},
	{"titel": "Gute Ausrede?", "text": "Mit „Ausnahme!“ schreibst du, warum du ans Handy musst.\nSagt die Mehrheit Ja, gibt es Punkte und du darfst offiziell."}]


func _tisch(c: CanvasItem) -> void:
	c.draw_rect(Rect2(4, 268, 1112, 98), Color("fbf7ef"))
	for i in 28:
		c.draw_circle(Vector2(24 + i * 40, 278), 6, Color("e8503a"))


func male(c: CanvasItem, nr: int, zeit: float, _touch: bool) -> void:
	match nr:
		0:
			for i in 4:
				Maler.gast(c, Vector2([190, 370, 750, 930][i], 270), 1.45, [1, 3, 5, 2][i], {"zeit": zeit + i, "isst": i % 2 == 0, "handy": -1.0, "blick": sin(zeit + i)})
			Maler.oma(c, Vector2(560, 270), 1.35, 0, Vector2.DOWN, zeit)
			_tisch(c)
			for i in 3:
				Maler.teller(c, Vector2(280 + i * 280, 322), 0.95, i, 1.0)
		1:
			Maler.gast(c, Vector2(300, 270), 1.9, 2, {"zeit": zeit, "isst": true, "handy": -1.0})
			Maler.gast(c, Vector2(800, 270), 1.9, 3, {"zeit": zeit, "handy": fposmod(zeit, 5.0)})
			_tisch(c)
			Maler.teller(c, Vector2(300, 318), 1.2, 1, 1.0 - fposmod(zeit * 0.3, 1.0))
			c.draw_circle(Vector2(120, 170), 66, Color("4fae4a"))
			c.draw_arc(Vector2(120, 170), 66, 0, TAU, 40, Color.WHITE, 5)
			Maler.text(c, Vector2(120, 180), "Happs!", 30, Color.WHITE, 160)
			c.draw_circle(Vector2(1000, 170), 66, Color("5a4fd0"))
			c.draw_arc(Vector2(1000, 170), 66, 0, TAU, 40, Color.WHITE, 5)
			Maler.handybild(c, Vector2(1000, 158), 0.95)
			Maler.text(c, Vector2(1000, 218), "halten", 24, Color.WHITE, 160)
			Maler.text(c, Vector2(800, 62), "+%d" % int(fposmod(zeit, 5.0) * (3.0 + fposmod(zeit, 5.0))), 46, Color("ffe45c"), 200)
		2:
			var t := fposmod(zeit, 4.0)
			var phase := 0 if t < 1.0 else (1 if t < 2.0 else 2)
			if phase == 2:
				c.draw_colored_polygon(PackedVector2Array([Vector2(300, 150), Vector2(560, 90), Vector2(560, 250)]), Color(1, 0.25, 0.2, 0.35))
			Maler.oma(c, Vector2(280, 270), 1.6, phase, Vector2.RIGHT, zeit)
			if phase == 1:
				Maler.text(c, Vector2(280, 48), "Hm?", 44, Color("ffe45c"), 200)
			Maler.gast(c, Vector2(600, 270), 1.6, 1, {"zeit": zeit, "handy": t + 1.0 if t < 1.6 else -1.0})
			Maler.gast(c, Vector2(900, 270), 1.6, 5, {"zeit": zeit, "handy": 6.0 if t < 2.8 else -1.0, "traurig": t >= 2.8})
			_tisch(c)
			if t >= 2.8:
				Maler.text(c, Vector2(900, 60), "ERWISCHT!", 44, Color("ff6a6a"), 300)
			elif t > 1.4:
				var r := 90.0 - 30.0 * (t - 1.4)
				c.draw_arc(Vector2(900, 170), r, 0, TAU, 40, Color("ff4f5f"), 8)
		3:
			Maler.gast(c, Vector2(170, 270), 1.7, 0, {"zeit": zeit, "handy": -1.0, "jubel": fposmod(zeit, 5.0) > 2.6})
			for i in 3:
				Maler.gast(c, Vector2(620 + i * 170, 270), 1.15, [3, 2, 7][i], {"zeit": zeit + i, "handy": -1.0})
				if fposmod(zeit, 5.0) > 1.0 + i * 0.5:
					Maler.text(c, Vector2(620 + i * 170, 118), "Nein" if i == 1 else "Ja!", 36, Color("ff8a7a") if i == 1 else Color("9dff8a"), 160)
			_tisch(c)
			c.draw_rect(Rect2(270, 30, 640, 52), Color.WHITE)
			c.draw_colored_polygon(PackedVector2Array([Vector2(290, 80), Vector2(330, 80), Vector2(250, 124)]), Color.WHITE)
			c.draw_string(ThemeDB.fallback_font, Vector2(270, 67), "Die Katze hat mir geschrieben!", HORIZONTAL_ALIGNMENT_CENTER, 640, 32, Maler.DUNKEL)
			if fposmod(zeit, 5.0) > 2.6:
				Maler.text(c, Vector2(400, 335), "GENEHMIGT! +40", 44, Color("9dff8a"), 460)
