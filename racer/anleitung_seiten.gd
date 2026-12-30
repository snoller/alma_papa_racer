extends RefCounted
# WAS IN DER SPIEL-ERKLÄRUNG STEHT. Texte hier ändern, die Bilder malt male().

const Maler := preload("res://maler.gd")
const Auto := preload("res://auto.gd")

var hintergrund := Color("8fd06a")
var seiten := [
	{"titel": "Gib Gas!", "text": "Vier Pokale mit je drei Strecken warten auf dich.\nNach drei Rennen gewinnt, wer die meisten Punkte hat."},
	{"titel": "So steuerst du", "text": "Linker Daumen: lenken. Gas gibt das Auto von alleine.\nMit dem roten Knopf bremst du.",
		"text_tastatur": "Spieler 1: W, A, S, D und E. Spieler 2: Pfeiltasten und Enter.\nAlleine gehen beide. Der Knopf rechts ist für die Überraschung."},
	{"titel": "Driften", "text": "In der Kurve bremsen und lenken: Dein Auto driftet!\nWer lange driftet, bekommt danach einen Turbo geschenkt."},
	{"titel": "Überraschungen", "text": "Fahr durch die Kisten. Hinten im Feld gibt es die besten Sachen.\nOrange Felder machen dich schneller, blaue Rampen lassen dich fliegen."}]


func male(c: CanvasItem, nr: int, zeit: float, touch: bool) -> void:
	if nr != 3:
		c.draw_rect(Rect2(4, 150, 1112, 150), Color("5c5f6c"))
		for y in [142.0, 300.0]:
			for i in 28:
				c.draw_rect(Rect2(4 + i * 40, y, 40, 10), Color("e8402f") if i % 2 else Color.WHITE)
		for i in 15:
			c.draw_rect(Rect2(fposmod(i * 80.0 - zeit * (420.0 if nr != 1 else 200.0), 1180.0) - 50.0, 221, 44, 7), Color(1, 1, 1, 0.85))
	match nr:
		0:
			for i in 3:
				Maler.auto(c, Vector2(280 + i * 210 + sin(zeit * (1.1 + i * 0.3) + i) * 50.0, 190 + (i % 2) * 66), 2.3, Auto.FARBEN[[4, 1, 2][i]])
			for i in 6:
				for k in 6:
					c.draw_rect(Rect2(960 + k * 14, 152 + i * 24.6, 14, 24.6), Color.WHITE if (i + k) % 2 else Color("1c1a24"))
			Maler.pokal(c, Vector2(1000, 74 + sin(zeit * 3.0) * 5.0), 1.1)
		1:
			if touch:
				var dran := int(zeit * 0.8) % 2
				for d in [-1.0, 1.0]:
					var m := Vector2(180 + d * 84, 200)
					c.draw_circle(m, 72, Color(1, 1, 1, 0.95 if dran == 0 else 0.55))
					c.draw_colored_polygon(PackedVector2Array([m + Vector2(d * 38, 0), m + Vector2(-d * 20, -34), m + Vector2(-d * 20, 34)]), Color("ff4f3a"))
				Maler.text(c, Vector2(180, 104), "lenken", 36, Color.WHITE, 260)
				c.draw_circle(Vector2(970, 200), 92 + (6 if dran == 1 else 0), Color("ff4f3a"))
				c.draw_arc(Vector2(970, 200), 92 + (6 if dran == 1 else 0), 0, TAU, 40, Color.WHITE, 6)
				Maler.text(c, Vector2(970, 212), "Bremse", 38, Color.WHITE, 220)
				c.draw_circle(Vector2(780, 240), 54, Color("a35cff"))
				c.draw_arc(Vector2(780, 240), 54, 0, TAU, 40, Color.WHITE, 5)
				Maler.ding(c, Vector2(780, 240), 1.5, "turbo")
				Maler.text(c, Vector2(770, 166), "Überraschung", 25, Color.WHITE, 260)
				Maler.auto(c, Vector2(520 + sin(zeit * 1.5) * 40.0, 228), 2.6, Auto.FARBEN[4])
				return
			for i in 2:
				var x := 290.0 + i * 540.0
				Maler.auto(c, Vector2(x - 170, 228), 1.8, Auto.FARBEN[i])
				for k in 5:
					var t: String = [["W", "A", "S", "D", "E"], ["", "", "", "", "Enter"]][i][k]
					var o: Vector2 = Vector2(x, 226) + [Vector2(0, -44), Vector2(-60, 14), Vector2(0, 14), Vector2(60, 14), Vector2(156, 14)][k]
					var b := 96.0 if t == "Enter" else 54.0
					c.draw_rect(Rect2(o - Vector2(b / 2.0, 24), Vector2(b, 54)), Color("1c1a3a"))
					c.draw_rect(Rect2(o - Vector2(b / 2.0 - 3, 26), Vector2(b - 6, 48)), Color.WHITE if k < 4 else Color("d8b8ff"))
					if t.is_empty():
						var r: Vector2 = [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT][k]
						c.draw_colored_polygon(PackedVector2Array([o + r * 14.0, o - r * 9.0 + r.orthogonal() * 12.0, o - r * 9.0 - r.orthogonal() * 12.0]), Color("1c1a3a"))
					else:
						c.draw_string(ThemeDB.fallback_font, o + Vector2(-b / 2.0, 9), t, HORIZONTAL_ALIGNMENT_CENTER, b, 28, Color("1c1a3a"))
		2:
			var t := fposmod(zeit, 3.4)
			var drift := t < 2.0
			var m := Vector2(300 + t * 190.0, 235 - sin(minf(t / 2.0, 1.0) * PI) * 26.0)
			c.draw_set_transform(m, -0.38 * sin(minf(t / 2.0, 1.0) * PI) if drift else 0.0)
			if not drift:
				for i in 3:
					c.draw_colored_polygon(PackedVector2Array([Vector2(-78, -8 + i * 5), Vector2(-78, 8), Vector2(-150 - randf() * 50.0, 2)]), [Color("ff7a1f"), Color("ffc21f"), Color("fff2a0")][i])
			Maler.auto(c, Vector2.ZERO, 2.7, Auto.FARBEN[1])
			c.draw_set_transform(Vector2.ZERO)
			if drift:
				for i in 7:
					c.draw_circle(m + Vector2(-70 - i * 24, 26 - i * 3), 11.0 + i * 4.0, Color(1, 1, 1, 0.7 - i * 0.09))
				c.draw_rect(Rect2(420, 60, 280, 24), Color("1c1a3a"))
				c.draw_rect(Rect2(424, 64, 272.0 * t / 2.0, 16), Color("ffe45c") if t > 1.0 else Color.WHITE)
			else:
				Maler.text(c, Vector2(560, 90), "Super-Drift!", 50, Color("5ff0ff"), 500)
		3:
			for i in 4:
				var x := 170.0 + i * 260.0
				c.draw_circle(Vector2(x, 130 + sin(zeit * 2.5 + i) * 6.0), 74, Color("a35cff"))
				c.draw_arc(Vector2(x, 130 + sin(zeit * 2.5 + i) * 6.0), 74, 0, TAU, 48, Color.WHITE, 6)
				Maler.ding(c, Vector2(x, 130 + sin(zeit * 2.5 + i) * 6.0), 2.2, ["turbo", "oel", "ball", "schutz"][i])
				Maler.text(c, Vector2(x, 258), ["Turbo", "Ölfleck", "Wasserball", "Schutzblase"][i], 34, Color.WHITE, 260)
				Maler.text(c, Vector2(x, 296), ["ab die Post!", "für die hinter dir", "trifft den vor dir", "nichts kann passieren"][i], 23, Color("ffe45c"), 270)
