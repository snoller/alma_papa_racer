extends RefCounted
# WAS IN DER SPIEL-ERKLÄRUNG STEHT. Texte hier ändern, die Bilder malt male().

const Maler := preload("res://maler.gd")

var hintergrund := Color("1a1650")
var seiten := [
	{"titel": "Rettet den Weltraumwal!", "text": "Er hat Bauchweh, weil fiese Kerne in ihm stecken.\nFliegt hin, hinein und schaltet alle drei Bosse aus."},
	{"titel": "So fliegst du", "text": "Finger irgendwo auflegen und ziehen: Das Schiff fliegt mit.\nGeschossen wird von ganz allein.",
		"text_tastatur": "Pfeiltasten oder W A S D: fliegen. Geschossen wird von ganz allein.\nNur die Mitte vom Schiff ist empfindlich."},
	{"titel": "Kapseln und Extras", "text": "Jede rote Kapsel schiebt das Licht in der Leiste eins weiter.\nLeuchtet das, was du willst? Dann schnell „NEHMEN“ tippen!",
		"text_tastatur": "Jede rote Kapsel schiebt das Licht in der Leiste eins weiter.\nLeuchtet das, was du willst? Dann Leertaste drücken!"},
	{"titel": "Gut zu wissen", "text": "Ganze Staffeln abschießen bringt Kapseln. Blaue räumen alles weg.\nBeim Absturz treiben deine Begleiter davon: Sammle sie wieder ein!"}]


func male(c: CanvasItem, nr: int, zeit: float, touch: bool) -> void:
	for i in 40:
		var tief := 0.3 + fposmod(i * i * 0.0713 + i * 0.31, 1.0) * 0.7
		var o := Vector2(fposmod(i * 845.5 - zeit * 120.0 * tief, 1120.0), fposmod(i * 0.5698, 1.0) * 370.0)
		c.draw_line(o, o + Vector2(14.0 * tief, 0), Color(1, 1, 1, 0.5 * tief), 2.0)
	match nr:
		0:
			Maler.walfisch(c, Vector2(740, 190 + sin(zeit) * 12), 0.95, zeit)
			Maler.schiff(c, Vector2(180 + sin(zeit * 1.3) * 30, 130 + sin(zeit * 2.0) * 24), 1.3, Maler.FARBEN[3], sin(zeit * 2.0))
			Maler.schiff(c, Vector2(110 + sin(zeit * 1.1 + 2.0) * 30, 260 + sin(zeit * 1.7) * 20), 1.3, Maler.FARBEN[0], sin(zeit * 1.7))
		1:
			var b := Vector2(sin(zeit * 1.6) * 130, cos(zeit * 2.3) * 70)
			var o := Vector2(330, 180) + b
			for i in 6:
				var x := fposmod(zeit * 900.0 + i * 130.0, 780.0)
				Maler.oval(c, o + Vector2(80 + x, 6), Vector2(16, 4), Color("b8f4ff"))
			Maler.schiff(c, o, 1.7, Maler.FARBEN[1], clampf(-sin(zeit * 2.3), -1, 1))
			if touch:
				var f := Vector2(820, 220) + b * 0.75
				c.draw_arc(f, 42 + sin(zeit * 6.0) * 4, 0, TAU, 40, Color(1, 1, 1, 0.8), 5, true)
				Maler.scheibe(c, f, 24, Color(1, 1, 1, 0.6))
			else:
				for i in 4:
					var m: Vector2 = Vector2(820, 220) + [Vector2(0, -62), Vector2(-62, 0), Vector2(0, 0), Vector2(62, 0)][i]
					var an: bool = [b.y < -20, b.x < -30, b.y > 20, b.x > 30][i]
					c.draw_rect(Rect2(m - Vector2(28, 28), Vector2(56, 56)), Color("ffb02a") if an else Color(1, 1, 1, 0.25))
					var d: Vector2 = [Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0)][i] * 14.0
					c.draw_colored_polygon(PackedVector2Array([m + d, m - d * 0.7 + d.orthogonal() * 0.9, m - d * 0.7 - d.orthogonal() * 0.9]), Color.WHITE)
		2:
			var dran := int(zeit * 0.9) % 6
			for i in 4:
				Maler.kapsel(c, Vector2(1060 - fposmod(zeit * 130.0 + i * 260.0, 1040.0), 110), 1.3, false, zeit)
			Maler.schiff(c, Vector2(150, 110), 1.4, Maler.FARBEN[2])
			for i in 6:
				var r := Rect2(70 + i * 164, 250, 156, 56)
				c.draw_rect(r, Color("ffb02a") if i == dran else Color(0.12, 0.18, 0.42))
				c.draw_rect(r, Color.WHITE if i == dran else Color(0.6, 0.75, 1, 0.5), false, 4)
				Maler.text(c, r.get_center() + Vector2(0, 9), ["Tempo", "Rakete", "Doppel", "Laser", "Begleiter", "Schild"][i], 26, Color.WHITE, 150)
		3:
			for i in 5:
				Maler.faecher(c, Vector2(500 + i * 90, 100 + sin(zeit * 3.0 + i * 0.6) * 46), 1.2, fposmod(zeit * 1.4, 1.0))
			Maler.kapsel(c, Vector2(1010, 100), 1.6, false, zeit)
			Maler.kapsel(c, Vector2(1010, 260), 1.6, true, zeit)
			Maler.schiff(c, Vector2(220, 190 + sin(zeit * 2.0) * 40), 1.5, Maler.FARBEN[0], cos(zeit * 2.0))
			for i in 2:
				Maler.begleiter(c, Vector2(90 - i * 50, 190 + sin(zeit * 2.0 - 0.5 - i * 0.5) * 40), 1.3, zeit)
			for i in 3:
				Maler.begleiter(c, Vector2(420 + i * 120, 280 + sin(zeit * 1.6 + i) * 20), 1.4, zeit)
