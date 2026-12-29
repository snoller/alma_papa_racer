extends RefCounted
# WAS IN DER SPIEL-ERKLÄRUNG STEHT. Texte hier ändern, die Bilder malt male().

const Maler := preload("res://maler.gd")

var hintergrund := Color("ffe1a0")
var seiten := [
	{"titel": "Hilfe, Mäuse!", "text": "Euer Haus ist voller Mäuse. Welche Familie hat es zuerst sauber?\nWer in deiner Familie ist, räumt mit dir im selben Haus auf."},
	{"titel": "Einfach antippen", "text": "Tippe an, was zu tun ist: Deine Figur läuft hin und macht es.\nBeim Arbeiten ganz oft auf „Schneller!“ tippen.",
		"text_tastatur": "Klicke an, was zu tun ist: Deine Figur läuft hin und macht es.\nMit der Leertaste arbeitet sie schneller, so oft du drückst."},
	{"titel": "Löcher und Fallen", "text": "Löcher: Ein Lappen geht schnell, ein Brett hält für immer.\nFallen: auf den Boden tippen und aussuchen."},
	{"titel": "So gewinnt ihr", "text": "Es gibt vier Wertungen. Nett ist, wer Mäuse auf die Wiese bringt.\nPutzen bringt Taler, damit schmückt ihr saubere Zimmer."}]


func _boden(c: CanvasItem) -> void:
	c.draw_rect(Rect2(4, 300, 1112, 66), Color("7a4a2a"))
	c.draw_rect(Rect2(4, 300, 1112, 10), Color("c98c4a"))


func _finger(c: CanvasItem, o: Vector2, zeit: float) -> void:
	var tief := absf(sin(zeit * 4.0)) * 14.0
	c.draw_arc(o, 20.0 + tief, 0, TAU, 28, Color(1, 1, 1, 0.9), 5)
	c.draw_line(o + Vector2(10, 14 + tief), o + Vector2(44, 74 + tief), Maler.DUNKEL, 32)
	c.draw_circle(o + Vector2(10, 14 + tief), 16, Maler.DUNKEL)
	c.draw_line(o + Vector2(10, 14 + tief), o + Vector2(44, 74 + tief), Color("f6cfa6"), 24)
	c.draw_circle(o + Vector2(10, 14 + tief), 12, Color("f6cfa6"))


func male(c: CanvasItem, nr: int, zeit: float, _touch: bool) -> void:
	_boden(c)
	match nr:
		0:
			for i in 6:
				var x := fposmod(zeit * 170.0 + i * 150.0, 1000.0) + 60.0
				Maler.maus(c, Vector2(x, 300), 1.9, zeit + i, 1.0, [Color("8f8790"), Color("a88a70"), Color("b9b2b8")][i % 3])
			Maler.loch(c, Vector2(70, 300), 0, 1.0)
			for i in 2:
				Maler.mensch(c, Vector2(420 + i * 240, 300), 2.4, [3, 5][i], {"zeit": zeit + i, "arbeitet": true, "blick": 1.0 if i == 0 else -1.0})
			Maler.koettel(c, Vector2(545, 292), zeit)
		1:
			var t := fposmod(zeit, 4.0)
			var x := lerpf(180.0, 470.0, smoothstep(0.7, 1.8, t))
			Maler.mensch(c, Vector2(x, 300), 2.2, 3, {"zeit": zeit, "laeuft": t > 0.7 and t < 1.8, "arbeitet": t >= 1.8 and t < 3.5})
			if t < 3.5:
				Maler.koettel(c, Vector2(540, 288), zeit)
			else:
				Maler.text(c, Vector2(540, 250), "Weg damit!", 36, Color("9dff8a"), 300)
			if t < 1.8:
				_finger(c, Vector2(540, 280), zeit)
			var m := Vector2(900, 180)
			var r := 92.0 + 5.0 * sin(zeit * 10.0)
			c.draw_circle(m + Vector2(0, 7), r, Color("8a1f3a"))
			c.draw_circle(m, r, Color("ff4f79"))
			c.draw_arc(m, r, 0, TAU, 48, Color.WHITE, 6)
			c.draw_arc(m, r - 13, -PI / 2.0, -PI / 2.0 + TAU * clampf((t - 1.8) / 1.7, 0.0, 1.0), 48, Color("8fff6a"), 9)
			Maler.text(c, m + Vector2(0, 10), "Schneller!", 32, Color.WHITE, 220)
			if t >= 1.8:
				_finger(c, m + Vector2(20, 44), zeit * 2.5)
		2:
			for i in 4:
				var x := 160.0 + i * 265.0
				c.draw_set_transform(Vector2(80 + x, 100 + 250), 0.0, Vector2.ONE * 2.6)
				match i:
					0: Maler.loch(c, Vector2.ZERO, 1, zeit)
					1: Maler.loch(c, Vector2.ZERO, 2, zeit)
					2: Maler.falle(c, Vector2.ZERO, 1.0, "lebend", fposmod(zeit, 3.0) > 1.5, zeit)
					3: Maler.falle(c, Vector2.ZERO, 1.0, "tot", fposmod(zeit, 3.0) > 1.5, zeit)
				c.draw_set_transform(Vector2(80, 100))
				Maler.text(c, Vector2(x, 92), ["Lappen", "Brett", "Lebendfalle", "Totfalle"][i], 34, Color.WHITE, 260)
				Maler.text(c, Vector2(x, 130), ["schnell gemacht", "hält für immer", "Maus wegbringen", "wirkt gut, gibt Matsch"][i], 24, Color("ffe45c"), 280)
				if i == 3 and fposmod(zeit, 3.0) > 1.5:
					Maler.matsch(c, Vector2(x + 20, 296))
		3:
			for i in 4:
				var x := 160.0 + i * 265.0
				match i:
					0:
						Maler.mensch(c, Vector2(x, 300), 1.9, 1, {"zeit": zeit, "laeuft": true})
					1:
						Maler.text(c, Vector2(x, 215), "Eine Woche", 28, Color.WHITE, 260)
						Maler.text(c, Vector2(x, 250), "später ...", 28, Color.WHITE, 260)
					2:
						Maler.mensch(c, Vector2(x - 20, 300), 1.9, 5, {"zeit": zeit, "laeuft": true, "traegt": true})
					3:
						c.draw_set_transform(Vector2(80 + x - 105, 100 + 296), 0.0, Vector2(0.7, 0.75))
						c.draw_rect(Rect2(0, -190, 300, 190), Maler.TAPETEN[1])
						for k in 3:
							Maler.schmuck(c, 3 + k, 1, Vector2.ZERO, zeit)
						c.draw_set_transform(Vector2(80, 100))
				Maler.text(c, Vector2(x, 70), ["Schnell", "Dauerhaft", "Nett", "Schön"][i], 42, Color("ffe45c"), 260)
				Maler.text(c, Vector2(x, 108), ["zuerst sauber sein", "bleiben sie weg?", "Mäuse freilassen", "Zimmer schmücken"][i], 24, Color.WHITE, 280)
