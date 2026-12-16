extends RefCounted
# Hilfsfunktionen zum Laufen in einem Raum mit Hindernissen.
# Benutzt von mumie_zustand.gd und duat_zustand.gd.


# Schiebt einen Punkt in den Raum zurück und aus allen Hindernissen heraus.
static func schiebe_raus(p: Vector2, radius: float, raum: Rect2, hindernisse: Array) -> Vector2:
	p = p.clamp(raum.position + Vector2(radius, radius), raum.end - Vector2(radius, radius))
	for h in hindernisse:
		var g: Rect2 = (h as Rect2).grow(radius)
		if g.has_point(p):
			var links := p.x - g.position.x
			var rechts := g.end.x - p.x
			var oben := p.y - g.position.y
			var unten := g.end.y - p.y
			var kleinster := minf(minf(links, rechts), minf(oben, unten))
			if kleinster == links:
				p.x = g.position.x
			elif kleinster == rechts:
				p.x = g.end.x
			elif kleinster == oben:
				p.y = g.position.y
			else:
				p.y = g.end.y
	return p


# Wie weit ist ein Punkt von einem Rechteck weg? (0 = drin)
static func abstand_zu(p: Vector2, r: Rect2) -> float:
	var naechster := p.clamp(r.position, r.end)
	return p.distance_to(naechster)
