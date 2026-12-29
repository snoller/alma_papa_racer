extends RefCounted
# WAS IN DER SPIEL-ERKLÄRUNG STEHT. Texte hier ändern, die Bilder malt male().

const Maler := preload("res://maler.gd")

var hintergrund := Color("ffd9b0")
var seiten := [
	{"titel": "Lauf um dein Leben!", "text": "Du bist ein Wackelpudding auf der Flucht.\nErreiche das Ziel, bevor dich der Riesenlöffel vernascht!"},
	{"titel": "So steuerst du", "text": "Linker Daumen: laufen. Rechter Daumen: springen.\nIn der Luft nochmal tippen gibt einen Doppelsprung.",
		"text_tastatur": "Pfeiltasten: laufen. Leertaste: springen, in der Luft nochmal.\nMit E benutzt du deine Überraschung."},
	{"titel": "Sei frech!", "text": "Hüpf anderen auf den Kopf, dann sind sie platt und du klaust Sterne.\nIn den ?-Kisten stecken Überraschungen für den lila Knopf."},
	{"titel": "Pass auf!", "text": "Roter Schatten? Schnell weg, gleich klatscht es!\nWer ohne Fehler läuft, bekommt Schwung und wird immer schneller."}]


func _boden(c: CanvasItem, x: float, b: float, y := 300.0) -> void:
	c.draw_rect(Rect2(x, y, b, 366 - y), Color("ef8354"))
	c.draw_rect(Rect2(x, y, b, 18), Color("fff1d6"))


func male(c: CanvasItem, nr: int, zeit: float, touch: bool) -> void:
	var hopp := absf(sin(zeit * 5.0))
	match nr:
		0:
			_boden(c, 4, 1112)
			Maler.loeffel(c, Vector2(120 + sin(zeit * 2.0) * 26.0, 190), 0.62, zeit, true)
			for i in 3:
				var h := absf(sin(zeit * 5.0 + i))
				Maler.glibber(c, Vector2(420 + i * 130, 300 - h * 46.0), 1.7, [0, 3, 2][i], {"zeit": zeit + i, "stauch": 0.9 + h * 0.25, "neig": -0.3, "gesicht": "autsch" if i == 0 else "froh"})
			for i in 6:
				for k in 2:
					c.draw_rect(Rect2(920 + i * 24, 80 + k * 24, 24, 24), Color.WHITE if (i + k) % 2 == 0 else Maler.DUNKEL)
			c.draw_rect(Rect2(914, 80, 12, 220), Color.WHITE)
			c.draw_rect(Rect2(1058, 80, 12, 220), Color.WHITE)
			Maler.text(c, Vector2(992, 66), "ZIEL", 44, Color("ffe45c"), 240)
		1:
			var dran := int(zeit * 0.8) % 3   # welcher Knopf gerade gezeigt wird
			if not touch:
				_boden(c, 4, 1112)
				_taste(c, Vector2(180, 150), "<", dran == 0, 90)
				_taste(c, Vector2(290, 150), ">", dran == 0, 90)
				Maler.text(c, Vector2(280, 230), "laufen", 34, Color.WHITE, 260)
				_taste(c, Vector2(560, 150), "Leertaste", dran == 1, 270)
				Maler.text(c, Vector2(560, 230), "springen", 34, Color.WHITE, 260)
				_taste(c, Vector2(860, 150), "E", dran == 2, 90)
				Maler.text(c, Vector2(860, 230), "Überraschung", 34, Color.WHITE, 260)
				return
			_boden(c, 4, 1112, 330)
			Maler.glibber(c, Vector2(480 + sin(zeit * 1.4) * 50.0, 330 - (hopp * 110.0 if dran == 1 else 0.0)), 2.0, 2, {"zeit": zeit, "blick": 1.0 if cos(zeit * 1.4) > 0 else -1.0})
			for d in [-1.0, 1.0]:
				var m := Vector2(170 + d * 80, 200)
				c.draw_circle(m, 70, Color(1, 1, 1, 0.95 if dran == 0 else 0.5))
				c.draw_colored_polygon(PackedVector2Array([m + Vector2(d * 36, 0), m + Vector2(-d * 20, -32), m + Vector2(-d * 20, 32)]), Color("ff4f79"))
			Maler.text(c, Vector2(170, 110), "laufen", 36, Color.WHITE, 260)
			var s := Vector2(960, 200)
			c.draw_circle(s, 92 + (6 if dran == 1 else 0), Color("ff4f79"))
			c.draw_arc(s, 92 + (6 if dran == 1 else 0), 0, TAU, 40, Color.WHITE, 6)
			c.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -48), s + Vector2(44, 4), s + Vector2(-44, 4)]), Color.WHITE)
			c.draw_rect(Rect2(s + Vector2(-17, 2), Vector2(34, 40)), Color.WHITE)
			Maler.text(c, Vector2(960, 88), "springen", 36, Color.WHITE, 260)
			var q := Vector2(750, 226)
			c.draw_circle(q, 56 + (6 if dran == 2 else 0), Color("a35cff"))
			c.draw_arc(q, 56 + (6 if dran == 2 else 0), 0, TAU, 40, Color.WHITE, 5)
			Maler.ding(c, q, 1.7, "chili")
			Maler.text(c, Vector2(750, 146), "Überraschung", 28, Color.WHITE, 260)
		2:
			_boden(c, 4, 1112)
			var h := absf(sin(zeit * 3.0))
			Maler.glibber(c, Vector2(280, 300), 2.2, 0, {"zeit": zeit, "stauch": 0.4 if h < 0.35 else 0.9, "gesicht": "platt" if h < 0.35 else "autsch"})
			Maler.glibber(c, Vector2(280, 250 - h * 130.0), 2.2, 3, {"zeit": zeit, "stauch": 0.85 + h * 0.3, "gesicht": "jubel"})
			for i in 3:
				var t := fposmod(zeit * 0.95 + i * 0.12, 1.0)
				Maler.stern(c, Vector2(350 + i * 44 + t * 40.0, 230 - t * 130.0), 22.0 * (1.0 - t * 0.6), Color("ffe45c"))
			Maler.ding(c, Vector2(640, 190 + sin(zeit * 3.0) * 8.0), 2.4, "?")
			for i in 4:
				Maler.ding(c, Vector2(790 + (i % 2) * 150, 120 + int(i / 2.0) * 120), 1.6, ["chili", "sahne", "riese", "gummi"][i])
		3:
			_boden(c, 4, 1112)
			var t := fposmod(zeit, 2.2)
			var zu := t > 1.4
			c.draw_set_transform(Vector2(80 + 300, 100 + 302), 0.0, Vector2(1.0, 0.26))
			c.draw_circle(Vector2.ZERO, 50 + 60 * minf(t / 1.4, 1.0), Color(0.6, 0, 0.15, 0.5))
			c.draw_arc(Vector2.ZERO, 112, 0, TAU, 36, Color(1, 0.1, 0.2, 0.9), 10)
			c.draw_set_transform(Vector2(80, 100))
			var y := 300.0 if zu else 96.0 + sin(zeit * 30.0) * 4.0
			c.draw_line(Vector2(320, y - 16), Vector2(320 + (y - 8) * 0.22, 8), Color("e0574f"), 20)
			c.draw_rect(Rect2(200, y - 28, 200, 28), Color("3b1645"))
			c.draw_rect(Rect2(206, y - 22, 188, 16), Color("aab6cf"))
			Maler.glibber(c, Vector2(300 + 190 * smoothstep(0.6, 1.3, t), 300), 2.0, 1, {"zeit": zeit, "neig": -0.3, "gesicht": "autsch" if t < 1.4 else "jubel"})
			if zu:
				Maler.text(c, Vector2(500, 170), "KNAPP!", 46, Color("ffe45c"), 240)
			for i in 9:
				var x := 1090.0 - fposmod(zeit * 700.0 + i * 90.0, 420.0)
				c.draw_line(Vector2(x - 40, 110 + i * 20), Vector2(minf(x + 40, 1100), 110 + i * 20), Color(1, 1, 1, 0.7), 5)
			Maler.glibber(c, Vector2(900, 300 - hopp * 20.0), 2.2, 4, {"zeit": zeit, "neig": -0.6, "gesicht": "jubel"})
			c.draw_rect(Rect2(790, 60, 220, 24), Color(0.23, 0.09, 0.28, 0.6))
			c.draw_rect(Rect2(794, 64, 212.0 * minf(fposmod(zeit * 0.4, 1.3), 1.0), 16), Color("5ff0ff"))
			Maler.text(c, Vector2(900, 48), "Schwung", 30, Color.WHITE, 240)


func _taste(c: CanvasItem, m: Vector2, t: String, an: bool, breit: float) -> void:
	c.draw_rect(Rect2(m - Vector2(breit / 2.0, 40), Vector2(breit, 88)), Color("3b1645"))
	c.draw_rect(Rect2(m - Vector2(breit / 2.0 - 4, 44 if not an else 36), Vector2(breit - 8, 80)), Color.WHITE if not an else Color("ffe45c"))
	c.draw_string(ThemeDB.fallback_font, m + Vector2(-breit / 2.0, 10 if not an else 18), t, HORIZONTAL_ALIGNMENT_CENTER, breit, 38, Color("3b1645"))
