extends RefCounted
# DIE NEUEN WELTEN: womit Zuckertal, Dschungel, Wüste, Küche, Geisterwald, Vulkan, Riff, Neonstadt und Weltall geschmückt sind.
# Straße, Boden und Himmel macht welt.gd ("w" ist immer die Welt). Gebaut wird mit dem 3D-Baukasten (bau.gd).

const Bau := preload("res://bau.gd")

var w
var z: RandomNumberGenerator


func schmuecke(welt) -> void:
	w = welt
	z = w._z
	call("_" + w._strecke.aussehen)


# ---------- Helfer ----------

# Viele Dinge zufällig in die Landschaft stellen. sorten = Modelle
func _streue(sorten: Array, anzahl: int, luft: float, gross_von := 0.8, gross_bis := 1.4, versenkt := 0.1) -> void:
	var lagen := []
	for s in sorten:
		lagen.append([])
	var weit: float = w._strecke.breite / 2.0 + w._strecke.rand + luft
	var da := 0
	if not w._schoen:
		anzahl = int(anzahl * 0.6)
	for versuch in anzahl * 12:
		if da >= anzahl:
			break
		var p := Vector2(z.randf_range(-600, w._strecke.groesse.x + 600), z.randf_range(-600, w._strecke.groesse.y + 600))
		var d: float = w._abstand(p)
		if d < weit:
			continue
		var g := z.randf_range(gross_von, gross_bis)
		lagen[da % sorten.size()].append(Transform3D(Basis(Vector3.UP, z.randf() * TAU).scaled(Vector3.ONE * g), w.ort(p, w._hoehe(p, d) - versenkt)))
		da += 1
	for i in sorten.size():
		Bau.viele(sorten[i], lagen[i], w)


# Kleine Dinge direkt neben der Straße, damit man das Tempo spürt
func _saum(modell: Mesh, dicht: float, schatten := false) -> void:
	var lagen := []
	for bahn in w._strecke.bahnen:
		for i in range(0, bahn.mitte.size(), 2):
			for s in [-1.0, 1.0]:
				if z.randf() < dicht:
					var p: Vector2 = bahn.mitte[i] - bahn.richtung[i].orthogonal() * s * z.randf_range(bahn.breite / 2.0 + 40.0, bahn.breite / 2.0 + maxf(w._strecke.rand - 12.0, 46.0))
					if w._abstand(p) > bahn.breite / 2.0 + 30.0:
						lagen.append(Transform3D(Basis(Vector3.UP, z.randf() * TAU).scaled(Vector3.ONE * z.randf_range(0.7, 1.4)), w.ort(p, bahn.hoehe[i] - 0.1)))
	Bau.viele(modell, lagen, w, schatten)


# Etwas in gleichmäßigen Abständen an den Straßenrand stellen, zur Straße gedreht
func _allee(modell: Mesh, abstand: int, luft: float, leuchtet: Mesh = null) -> void:
	var lagen := []
	var nr := 0
	for bahn in w._strecke.bahnen:
		for i in range(4, bahn.mitte.size() - 2, abstand):
			nr += 1
			var s := 1.0 if nr % 2 else -1.0
			var p: Vector2 = bahn.mitte[i] - bahn.richtung[i].orthogonal() * s * (bahn.breite / 2.0 + luft)
			if w._abstand(p) > bahn.breite / 2.0 + luft - 12.0:
				lagen.append(Transform3D(Basis(Vector3.UP, -bahn.richtung[i].angle() + (PI if s > 0.0 else 0.0)), w.ort(p, bahn.hoehe[i] - 0.1)))
	Bau.viele(modell, lagen, w)
	if leuchtet != null:
		leuchtet.surface_set_material(0, Bau.stoff(true))
		Bau.viele(leuchtet, lagen, w, false)


func _leuchtend(modell: ArrayMesh) -> ArrayMesh:
	modell.surface_set_material(0, Bau.stoff(true))
	return modell


func _ring(b, m: Vector3, r: float, dick: float, farbe: Color, ecken := 14, drehung := Basis.IDENTITY) -> void:   # Reifen, Donut
	for i in ecken:
		var a := TAU * i / ecken
		var c := TAU * (i + 1) / ecken
		for k in 6:
			var e := TAU * k / 6.0
			var f := TAU * (k + 1) / 6.0
			var q := func(um: float, auf: float) -> Vector3: return m + drehung * (Vector3(cos(um), 0, sin(um)) * (r + cos(auf) * dick) + Vector3(0, sin(auf) * dick, 0))
			b.viereck(q.call(a, e), q.call(c, e), q.call(c, f), q.call(a, f), farbe.lightened(0.12 * sin(e)) if sin(e) > 0 else farbe.darkened(-0.18 * sin(e)), drehung * (Vector3(cos(a), 0, sin(a)) * cos(e + 0.5) + Vector3(0, sin(e + 0.5), 0)))


# =================================================================
#  ZUCKERTAL
# =================================================================

func _zucker() -> void:
	var sorten := []
	for i in 4:   # Lollis
		var b = Bau.new()
		var f: Color = [Color("ff4f8f"), Color("5fd0ff"), Color("ffd21f"), Color("9a6aff")][i]
		b.saeule(Vector3.ZERO, 0.16, 0.16, 3.6, Color.WHITE, 7)
		b.saeule(Vector3(0, 4.9, -0.3), 1.7, 1.7, 0.6, f, 18, Basis(Vector3.RIGHT, PI / 2.0))
		for k in 16:   # Kringel
			var a := k * 0.62
			b.kugel(Vector3(cos(a) * k * 0.095, 4.9 + sin(a) * k * 0.095, 0.32), Vector3(0.2, 0.2, 0.08), Color.WHITE, 3, 6)
			b.kugel(Vector3(cos(a) * k * 0.095, 4.9 + sin(a) * k * 0.095, -0.32), Vector3(0.2, 0.2, 0.08), Color.WHITE, 3, 6)
		sorten.append(b.fertig())
	var eis = Bau.new()   # Eistüte als Tanne
	eis.saeule(Vector3(0, 2.4, 0), 0.05, 1.25, 0.05, Color("e8a858"), 10)
	eis.saeule(Vector3.ZERO, 0.1, 1.3, 2.5, Color("e8a858"), 10)
	eis.kugel(Vector3(0, 3.0, 0), Vector3(1.5, 1.2, 1.5), Color("ffd0e4"), 6, 10, 0.05)
	eis.kugel(Vector3(0, 4.5, 0), Vector3(1.2, 1.0, 1.2), Color("c8f0d0"), 6, 10, 0.05, 2)
	eis.kugel(Vector3(0, 5.6, 0), Vector3(0.35, 0.35, 0.35), Color("e8203a"), 5, 8)
	sorten.append(eis.fertig())
	_streue(sorten, 120, 80.0, 0.8, 1.6)
	var stange = Bau.new()   # Zuckerstangen am Rand
	for k in 8:
		stange.saeule(Vector3(0, k * 0.45, 0), 0.17, 0.17, 0.45, Color.WHITE if k % 2 else Color("e8304a"), 8)
	for k in 6:
		var a := PI * k / 5.0
		stange.kugel(Vector3(0, 3.6 + sin(a) * 0.6, 0.6 - cos(a) * 0.6), Vector3(0.2, 0.2, 0.2), Color("e8304a") if k % 2 else Color.WHITE, 4, 7)
	_allee(stange.fertig(), 14, 96.0)
	var klein = Bau.new()   # Schokolinsen
	for k in 4:
		klein.kugel(Vector3(cos(k * 2.0) * 0.6, 0.12, sin(k * 1.4) * 0.6), Vector3(0.26, 0.15, 0.26), [Color("ff5f4a"), Color("ffd21f"), Color("5fd06a"), Color("5f9aff")][k], 4, 8)
	_saum(klein.fertig(), 0.45)
	for i in 5:   # Riesige Donuts, halb in den Boden gesteckt
		var b = Bau.new()
		_ring(b, Vector3(0, 2.6, 0), 3.0, 1.35, Color("c88a4a"), 18, Basis(Vector3.RIGHT, PI / 2.0))
		_ring(b, Vector3(0, 2.6, 0.35), 3.0, 1.25, [Color("ff7ab0"), Color("6a3a24"), Color("8ae0d0")][i % 3], 18, Basis(Vector3.RIGHT, PI / 2.0))
		for k in 22:
			var a := k * 2.4
			b.kasten(Vector3(cos(a) * (2.3 + k % 4 * 0.45), 2.6 + sin(a) * (2.3 + k % 4 * 0.45), 1.58), Vector3(0.42, 0.12, 0.12), Color.from_hsv(k * 0.17, 0.6, 1.0), Basis(Vector3.BACK, k * 1.1))
		w._setze(b, w._platz(170.0))
	for i in 4:   # Törtchen-Häuser
		var b = Bau.new()
		b.saeule(Vector3.ZERO, 2.4, 3.2, 3.0, Color("ffcf7a"), 14)
		for k in 14:
			b.kasten(Vector3(cos(k * TAU / 14.0) * 2.85, 1.5, sin(k * TAU / 14.0) * 2.85), Vector3(0.3, 3.0, 0.3), Color("ff9ac0"))
		for k in 4:
			b.kugel(Vector3(0, 3.4 + k * 0.95, 0), Vector3(3.3 - k * 0.8, 0.9, 3.3 - k * 0.8), Color("fff0f6") if k % 2 == 0 else Color("ffc8de"), 5, 14)
		b.kugel(Vector3(0, 7.2, 0), Vector3(0.7, 0.7, 0.7), Color("e8203a"), 6, 10)
		b.kasten(Vector3(0, 0.9, 2.7), Vector3(1.2, 1.8, 0.5), Color("7a4426"))
		w._setze(b, w._platz(170.0))
	for i in 3:
		w._ballon(i)


# =================================================================
#  DSCHUNGELPFAD
# =================================================================

func _dschungel() -> void:
	var sorten := []
	for i in 3:   # Urwaldriesen mit Lianen
		var b = Bau.new()
		var hoch := 6.0 + i * 2.0
		b.saeule(Vector3.ZERO, 0.75, 0.4, hoch, Color("5a4030"), 8)
		for k in 5:
			b.saeule(Vector3(cos(k * 1.26) * 0.55, 0, sin(k * 1.26) * 0.55), 0.35, 0.05, 1.5, Color("4a3428"), 5, Basis(Vector3(-sin(k * 1.26), 0, cos(k * 1.26)), 0.5))
		for k in 4:
			var o := Vector3(cos(k * 1.7) * 2.0, hoch + (k % 2) * 0.8, sin(k * 1.7) * 2.0)
			b.kugel(o, Vector3(2.7, 1.1, 2.7), [Color("2f7a34"), Color("3f9440"), Color("267034")][k % 3], 4, 9, 0.12, i * 7 + k)
			b.kasten(o + Vector3(0.8, -1.7, 0.4), Vector3(0.08, 2.6, 0.08), Color("4a7a34"))
		sorten.append(b.fertig())
	sorten.append(w._palme(3))
	var farn = Bau.new()
	for k in 7:
		var a := TAU * k / 7.0
		var r := Vector3(cos(a), 0, sin(a))
		var q := Vector3(-r.z, 0, r.x) * 0.35
		farn.viereck(Vector3.ZERO, r * 1.2 + q + Vector3(0, 1.1, 0), r * 2.3 + Vector3(0, 0.7, 0), r * 1.2 - q + Vector3(0, 1.1, 0), Color("58b848") if k % 2 else Color("3f9a3a"), Vector3.UP)
		farn.viereck(Vector3.ZERO, r * 1.2 + q + Vector3(0, 1.05, 0), r * 2.3 + Vector3(0, 0.65, 0), r * 1.2 - q + Vector3(0, 1.05, 0), Color("2c6a2a"), Vector3.DOWN)
	_streue(sorten, 250, 40.0, 0.75, 1.35)
	_streue([farn.fertig()], 120, 40.0, 0.8, 1.6)
	var bluete = Bau.new()
	bluete.kasten(Vector3(0, 0.3, 0), Vector3(0.07, 0.6, 0.07), Color("3f8a2e"))
	for k in 6:
		bluete.kugel(Vector3(cos(k * 1.05) * 0.26, 0.7, sin(k * 1.05) * 0.26), Vector3(0.22, 0.08, 0.22), Color("ff4f9a"), 3, 6)
	bluete.kugel(Vector3(0, 0.74, 0), Vector3(0.14, 0.12, 0.14), Color("ffe45c"), 3, 6)
	_saum(bluete.fertig(), 0.4)
	for i in 2:   # Tempel mit Stufen und Steingesicht
		var b = Bau.new()
		var stein := Color("8a9078")
		for k in 6:
			b.kasten(Vector3(0, 0.8 + k * 1.6, 0), Vector3(15 - k * 2.3, 1.6, 15 - k * 2.3), stein.darkened(0.07 * (k % 2)))
			b.kasten(Vector3(0, 0.8 + k * 1.6, 7.6 - k * 1.15), Vector3(3.0, 1.6, 1.0), stein.lightened(0.14))
		b.kasten(Vector3(0, 11.0, 0), Vector3(4.6, 3.0, 4.6), stein)
		b.kasten(Vector3(0, 10.7, 2.35), Vector3(1.5, 2.2, 0.2), Color("2a2a24"))
		for s in [-1.0, 1.0]:
			b.kasten(Vector3(s * 1.5, 13.2, 0), Vector3(1.0, 1.4, 4.0), Color("c8a040"))
		w._setze(b, w._platz(260.0), 0.6 + i * 2.0)
	for i in 5:   # Steinköpfe
		var b = Bau.new()
		var stein := Color("7a8070")
		b.kasten(Vector3(0, 2.2, 0), Vector3(2.4, 4.4, 2.2), stein)
		b.kasten(Vector3(0, 3.5, 1.2), Vector3(2.5, 0.5, 0.5), stein.darkened(0.15))
		b.kasten(Vector3(0, 2.6, 1.3), Vector3(0.6, 1.4, 0.7), stein.lightened(0.08))
		b.kasten(Vector3(0, 1.4, 1.15), Vector3(1.4, 0.35, 0.3), Color("3a3c34"))
		b.kugel(Vector3(0, 4.6, 0), Vector3(1.5, 0.5, 1.4), Color("4a8a3a"), 4, 8, 0.15)
		w._setze(b, w._platz(80.0))
	for i in 5:   # bunte Papageien ziehen ihre Kreise
		var b = Bau.new()
		var f: Color = [Color("ff3f3a"), Color("3f8cff"), Color("ffc21f")][i % 3]
		b.kugel(Vector3.ZERO, Vector3(0.8, 0.35, 0.35), f, 5, 8)
		b.kasten(Vector3(-1.1, 0, 0), Vector3(1.0, 0.06, 0.24), Color("3fd06a"))
		for s in [-1.0, 1.0]:
			b.viereck(Vector3(0.3, 0.1, s * 0.2), Vector3(-0.4, 0.1, s * 0.2), Vector3(-0.5, 0.55, s * 1.7), Vector3(0.1, 0.55, s * 1.7), f.lightened(0.15), Vector3.UP)
		var o: Vector3 = w.ort(Vector2(z.randf_range(400, w._strecke.groesse.x - 400), z.randf_range(300, w._strecke.groesse.y - 300)), 17.0 + i * 2.0)
		w.schweber.append([Bau.knoten(b.fertig(), w, o), o, 0.7 + i * 0.09])


# =================================================================
#  PHARAONENWÜSTE
# =================================================================

func _wueste() -> void:
	var kaktus = Bau.new()
	kaktus.saeule(Vector3.ZERO, 0.42, 0.36, 3.2, Color("4a9a48"), 8)
	kaktus.kugel(Vector3(0, 3.2, 0), Vector3(0.36, 0.36, 0.36), Color("4a9a48"), 4, 8)
	for s in [-1.0, 1.0]:
		kaktus.kasten(Vector3(s * 0.7, 1.5 + s * 0.3, 0), Vector3(0.9, 0.36, 0.36), Color("3f8a40"))
		kaktus.saeule(Vector3(s * 1.05, 1.4 + s * 0.3, 0), 0.24, 0.2, 1.3, Color("4a9a48"), 7)
	kaktus.kugel(Vector3(0, 3.6, 0), Vector3(0.18, 0.14, 0.18), Color("ff5f9a"), 3, 6)
	var stein = Bau.new()
	stein.kugel(Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 1.3), Color("c89058"), 4, 7, 0.25, 5)
	_streue([kaktus.fertig(), stein.fertig(), w._palme(7)], 85, 60.0, 0.7, 1.5)
	var klein = Bau.new()
	klein.kugel(Vector3(0, 0.1, 0), Vector3(0.3, 0.2, 0.25), Color("d8a868"), 3, 6, 0.2)
	klein.kasten(Vector3(0.5, 0.18, 0), Vector3(0.05, 0.36, 0.05), Color("a89048"))
	_saum(klein.fertig(), 0.35)
	for i in 4:   # Pyramiden mit goldener Spitze
		var b = Bau.new()
		var g := [15.0, 11.0, 18.0, 9.0][i] as float
		for k in 9:
			b.saeule(Vector3(0, k * g * 0.085, 0), g * (1.0 - k * 0.105), g * (1.0 - (k + 1) * 0.105) + g * 0.03, g * 0.085, Color("e8b868").darkened(0.05 * (k % 2)), 4)
		b.saeule(Vector3(0, 9 * g * 0.085, 0), g * 0.09, 0.0, g * 0.12, Color("ffd84a"), 4)
		w._setze(b, w._platz(g * 14.0 + 60.0) if i < 3 else w._platz(170.0), 0.4)
	var sp = Bau.new()   # die Sphinx
	var f := Color("e0b070")
	sp.kasten(Vector3(-2.0, 1.7, 0), Vector3(9.0, 3.0, 3.4), f)
	for s in [-1.0, 1.0]:
		sp.kasten(Vector3(4.2, 0.6, s * 1.2), Vector3(5.0, 1.2, 1.0), f.darkened(0.06))
	sp.kasten(Vector3(2.4, 4.6, 0), Vector3(2.0, 2.6, 2.0), f.lightened(0.06))
	sp.profil([Vector2(0.9, 3.2), Vector2(2.6, 3.2), Vector2(2.9, 6.2), Vector2(1.6, 6.6)], 3.6, Color("3f7ab8"), 2.6)
	for k in 4:
		sp.kasten(Vector3(2.0, 3.5 + k * 0.7, 0), Vector3(1.9, 0.2, 3.5 - k * 0.2), Color("ffd84a"))
	for s in [-1.0, 1.0]:
		sp.kasten(Vector3(3.42, 5.0, s * 0.45), Vector3(0.1, 0.3, 0.4), Color("2a2430"))
	w._setze(sp, w._platz(190.0), 0.9)
	for i in 8:   # Obelisken
		var b = Bau.new()
		b.kasten(Vector3(0, 0.3, 0), Vector3(1.8, 0.6, 1.8), Color("c89858"))
		b.saeule(Vector3(0, 0.6, 0), 0.8, 0.5, 6.4, Color("e8c080"), 4)
		b.saeule(Vector3(0, 7.0, 0), 0.5, 0.0, 0.8, Color("ffd84a"), 4)
		for k in 5:
			b.kasten(Vector3(0, 1.4 + k * 1.05, 0.52 - k * 0.035), Vector3(0.3, 0.4, 0.08), Color("8a5a34"))
		w._setze(b, w._platz(45.0))
	for i in 7:   # Kamele
		var b = Bau.new()
		var k := Color("c8905a")
		b.kasten(Vector3(0, 1.7, 0), Vector3(2.0, 0.8, 0.8), k)
		for x in [-0.4, 0.45]:
			b.kugel(Vector3(x, 2.25, 0), Vector3(0.45, 0.55, 0.36), k.darkened(0.06), 4, 7)
		for x in [-0.8, 0.8]:
			for s in [-0.26, 0.26]:
				b.kasten(Vector3(x, 0.7, s), Vector3(0.17, 1.4, 0.17), k.darkened(0.1))
		b.kasten(Vector3(1.3, 2.4, 0), Vector3(0.26, 1.5, 0.26), k, Basis(Vector3.BACK, -0.5))
		b.kasten(Vector3(1.85, 3.05, 0), Vector3(0.75, 0.36, 0.32), k.lightened(0.05))
		b.kasten(Vector3(0, 2.0, 0), Vector3(0.6, 0.34, 0.94), Color("d8304a"))
		w._setze(b, w._platz(40.0))


# =================================================================
#  RIESENKÜCHE
# =================================================================

func _kueche() -> void:
	var m := Vector3(w._strecke.groesse.x * 0.025, 0, w._strecke.groesse.y * 0.025)
	var wand = Bau.new()   # Küchenwände mit Fliesen und Schränken ringsum
	for s in 4:
		var dreh := Basis(Vector3.UP, s * PI / 2.0)
		var weit: float = (m.z if s % 2 == 0 else m.x) + 62.0
		var breit: float = (m.x if s % 2 == 0 else m.z) + 66.0
		wand.lage(Transform3D(dreh, m + dreh * Vector3(0, 0, -weit)))
		wand.kasten(Vector3(0, 45, -1), Vector3(breit * 2.0, 100, 2), Color("d8b080"))
		wand.kasten(Vector3(0, 10, 0.4), Vector3(breit * 2.0, 20, 1), Color("7ac0b8"))
		for k in int(breit / 9.0):
			var x := -breit + k * 18.0 + 9.0
			wand.kasten(Vector3(x, 56, 6), Vector3(16, 26, 12), Color("e8604a") if k % 2 else Color("f07858"))
			wand.kugel(Vector3(x + 5.5, 47, 12.5), Vector3(0.9, 0.9, 0.9), Color("ffd84a"), 4, 8)
			wand.kasten(Vector3(x, 10, 1.0), Vector3(0.5, 20, 0.2), Color("f4fffc"))
		wand.kasten(Vector3(0, 13, 1.0), Vector3(breit * 2.0, 0.5, 0.2), Color("f4fffc"))
		wand.kasten(Vector3(0, 6.5, 1.0), Vector3(breit * 2.0, 0.5, 0.2), Color("f4fffc"))
	Bau.knoten(wand.fertig(), w).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var zeug := []
	for i in 3:   # Tassen
		var b = Bau.new()
		var f: Color = [Color("ff6a5a"), Color("4fb0e8"), Color("ffc83a")][i]
		b.saeule(Vector3.ZERO, 3.0, 4.0, 6.0, f, 18)
		b.saeule(Vector3(0, 6.0, 0), 3.7, 3.7, 0.1, Color("6a3a22"), 18)
		_ring(b, Vector3(4.6, 3.2, 0), 1.6, 0.42, f.darkened(0.1), 12, Basis(Vector3.RIGHT, PI / 2.0))
		for k in 6:
			b.kugel(Vector3(cos(k * 1.05) * 3.62, 3.2, sin(k * 1.05) * 3.62), Vector3(0.5, 0.5, 0.5), Color.WHITE, 4, 7)
		zeug.append(b)
	var kaese = Bau.new()
	kaese.profil([Vector2(-5, 0), Vector2(5, 0), Vector2(5, 4.4), Vector2(-5, 4.4)], 9.0, Color("ffd04a"), 9.0)
	for k in 9:
		kaese.kugel(Vector3(-4.0 + (k % 3) * 4.0, 1.2 + int(k / 3.0) * 1.2, 4.4), Vector3(0.7, 0.6, 0.4), Color("e0a020"), 4, 8)
	zeug.append(kaese)
	var torte = Bau.new()
	torte.saeule(Vector3.ZERO, 6.4, 6.4, 0.4, Color("f4f6fa"), 20)
	for k in 3:
		torte.saeule(Vector3(0, 0.4 + k * 2.4, 0), 5.2 - k * 1.3, 5.2 - k * 1.3, 2.4, Color("ffd8e8") if k % 2 == 0 else Color("a8683a"), 20)
		for q in 12:
			torte.kugel(Vector3(cos(q * TAU / 12) * (5.1 - k * 1.3), 2.8 + k * 2.4, sin(q * TAU / 12) * (5.1 - k * 1.3)), Vector3(0.6, 0.6, 0.6), Color("fffaf4"), 4, 7)
	for q in 5:
		torte.saeule(Vector3(cos(q * 1.26) * 1.5, 7.6, sin(q * 1.26) * 1.5), 0.16, 0.16, 2.0, Color("5fc0ff"), 6)
		torte.saeule(Vector3(cos(q * 1.26) * 1.5, 9.6, sin(q * 1.26) * 1.5), 0.2, 0.0, 0.7, Color("ffb020"), 6)
	zeug.append(torte)
	for i in 2:   # Milch und Saft
		var b = Bau.new()
		b.kasten(Vector3(0, 5, 0), Vector3(5, 10, 5), Color("f4f8ff") if i == 0 else Color("ff9a2a"))
		b.kasten(Vector3(0, 4.4, 0), Vector3(5.1, 3.4, 5.1), Color("3f8ce8") if i == 0 else Color("fff0d0"))
		b.profil([Vector2(-2.5, 10), Vector2(2.5, 10), Vector2(0.2, 12.6), Vector2(-0.2, 12.6)], 5.0, Color("dfe8f4") if i == 0 else Color("e88a1a"))
		b.kasten(Vector3(0, 13.1, 0), Vector3(0.4, 1.2, 5.0), Color("c8d4e4") if i == 0 else Color("d87a10"))
		zeug.append(b)
	for i in 3:   # Obst
		var b = Bau.new()
		var f: Color = [Color("e8303a"), Color("ff9a20"), Color("8ad03a")][i]
		b.kugel(Vector3(0, 3.2, 0), Vector3(3.6, 3.3, 3.6), f, 9, 14)
		b.saeule(Vector3(0, 6.2, 0), 0.24, 0.18, 1.4, Color("6a4426"), 6)
		b.viereck(Vector3(0, 7.0, 0), Vector3(1.2, 7.6, 0.6), Vector3(2.4, 7.2, 0), Vector3(1.2, 7.1, -0.6), Color("4fb040"), Vector3.UP)
		zeug.append(b)
	var modelle := zeug.map(func(b): return b.fertig())
	for i in modelle.size() * 2:   # so groß wie Häuser!
		var p: Vector2 = w._platz(190.0)
		var n: MeshInstance3D = Bau.knoten(modelle[i % modelle.size()], w, w.ort(p, w._hoehe(p, w._abstand(p)) - 0.1))
		n.rotation.y = z.randf() * TAU
		n.scale = Vector3.ONE * z.randf_range(1.5, 2.3)
	var besteck := []
	for i in 2:   # Löffel und Gabel, im Boden steckend
		var b = Bau.new()
		var stahl := Color("c8d0dc")
		b.kasten(Vector3(0, 4.5, 0), Vector3(0.7, 9.0, 0.25), stahl)
		if i == 0:
			b.kugel(Vector3(0, 10.4, 0), Vector3(1.6, 2.2, 0.5), stahl.lightened(0.15), 6, 12)
		else:
			b.kasten(Vector3(0, 9.4, 0), Vector3(2.6, 0.9, 0.28), stahl)
			for k in 4:
				b.kasten(Vector3(-1.05 + k * 0.7, 11.2, 0), Vector3(0.34, 3.0, 0.26), stahl.lightened(0.1))
		besteck.append(b.fertig())
	_streue(besteck, 30, 70.0, 0.9, 1.6, 0.4)
	var wuerfel = Bau.new()
	wuerfel.kasten(Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), Color("fffdf8"))
	wuerfel.kasten(Vector3(1.1, 0.5, 0.9), Vector3(1.0, 1.0, 1.0), Color("f4f0e8"), Basis(Vector3.UP, 0.6))
	_streue([wuerfel.fertig()], 40, 20.0, 0.7, 1.4)
	var nudel = Bau.new()   # Krümel und Nudeln
	nudel.saeule(Vector3(-0.4, 0.14, 0), 0.13, 0.13, 0.8, Color("ffd870"), 6, Basis(Vector3.BACK, -PI / 2.0))
	nudel.kugel(Vector3(0.7, 0.1, 0.4), Vector3(0.16, 0.14, 0.16), Color("c88a4a"), 3, 6, 0.2)
	_saum(nudel.fertig(), 0.45)


# =================================================================
#  GEISTERWALD
# =================================================================

func _geister() -> void:
	var sorten := []
	for i in 3:   # kahle, krumme Bäume
		var b = Bau.new()
		var f := Color("3a2c40")
		b.saeule(Vector3.ZERO, 0.6, 0.34, 3.4, f, 7, Basis(Vector3.BACK, 0.10 * (i - 1)))
		for k in 6:
			var a := k * 1.05 + i
			var o := Vector3(0, 2.4 + k * 0.35, 0)
			var r := Basis(Vector3(-sin(a), 0, cos(a)), -0.9 + k * 0.05)
			b.saeule(o, 0.2, 0.06, 2.2 - k * 0.15, f.lightened(0.05), 5, r)
			b.saeule(o + r * Vector3(0, 1.9 - k * 0.15, 0), 0.08, 0.0, 1.2, f, 4, Basis(Vector3(-sin(a + 0.8), 0, cos(a + 0.8)), -0.3))
		sorten.append(b.fertig())
	sorten.append(w._tanne(false))
	_streue(sorten, 190, 60.0, 0.8, 1.7)
	var grab = Bau.new()
	grab.kasten(Vector3(0, 0.7, 0), Vector3(1.1, 1.4, 0.3), Color("8a90a0"))
	grab.saeule(Vector3(0, 1.4, -0.15), 0.55, 0.55, 0.3, Color("8a90a0"), 12, Basis(Vector3.RIGHT, PI / 2.0))
	grab.kasten(Vector3(0, 1.1, 0.17), Vector3(0.12, 0.7, 0.06), Color("5a5f70"))
	grab.kasten(Vector3(0, 1.25, 0.17), Vector3(0.46, 0.12, 0.06), Color("5a5f70"))
	grab.kugel(Vector3(0, 0, 0.6), Vector3(0.7, 0.18, 0.9), Color("4a3a30"), 3, 8)
	_streue([grab.fertig()], 70, 26.0, 0.8, 1.3)
	var kuerbis = Bau.new()
	for k in 6:
		kuerbis.kugel(Vector3(cos(k * 1.05) * 0.24, 0.5, sin(k * 1.05) * 0.24), Vector3(0.42, 0.5, 0.42), Color("f08020") if k % 2 else Color("e07018"), 5, 7)
	kuerbis.saeule(Vector3(0, 0.9, 0), 0.1, 0.07, 0.35, Color("4a7a30"), 5)
	var gesicht = Bau.new()
	for s in [-1.0, 1.0]:
		gesicht.dreieck(Vector3(s * 0.1, 0.58, 0.68), Vector3(s * 0.34, 0.58, 0.64), Vector3(s * 0.22, 0.82, 0.62), Color("fff08a"), Vector3.BACK)
	for k in 5:
		gesicht.viereck(Vector3(-0.36 + k * 0.14, 0.32 + (k % 2) * 0.05, 0.70), Vector3(-0.22 + k * 0.14, 0.32 + (k % 2) * 0.05, 0.70), Vector3(-0.22 + k * 0.14, 0.44, 0.70), Vector3(-0.36 + k * 0.14, 0.44, 0.70), Color("fff08a"), Vector3.BACK)
	_allee(kuerbis.fertig(), 11, 62.0, gesicht.fertig())
	_schloss(w._platz(260.0))
	for i in 3:   # Gruften
		var b = Bau.new()
		b.kasten(Vector3(0, 1.8, 0), Vector3(4.4, 3.6, 5.4), Color("6a6a7c"))
		b.lage(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 3.6, 0)))
		b.profil([Vector2(-3.0, 0), Vector2(3.0, 0), Vector2(0, 1.9)], 5.0, Color("4a4a5c"))
		b.lage()
		b.kasten(Vector3(0, 1.3, 2.72), Vector3(1.5, 2.6, 0.1), Color("18141f"))
		for s in [-1.0, 1.0]:
			b.saeule(Vector3(s * 1.5, 0, 2.9), 0.26, 0.26, 3.5, Color("8a8a9c"), 8)
		w._setze(b, w._platz(110.0))
	for i in 9:   # Fledermäuse
		var b = Bau.new()
		b.kugel(Vector3.ZERO, Vector3(0.35, 0.28, 0.24), Color("1a1426"), 4, 6)
		for s in [-1.0, 1.0]:
			b.dreieck(Vector3(0.2, 0.05, s * 0.15), Vector3(-0.3, 0.05, s * 0.15), Vector3(-0.1, 0.4, s * 1.4), Color("241c34"), Vector3.UP)
			b.dreieck(Vector3(-0.3, 0.05, s * 0.15), Vector3(-0.7, 0.1, s * 0.9), Vector3(-0.1, 0.4, s * 1.4), Color("241c34"), Vector3.UP)
		var o: Vector3 = w.ort(Vector2(z.randf_range(300, w._strecke.groesse.x - 300), z.randf_range(200, w._strecke.groesse.y - 200)), z.randf_range(9.0, 16.0))
		w.schweber.append([Bau.knoten(b.fertig(), w, o), o, 0.9 + i * 0.11])
	_sterne(110, true)


func _schloss(p: Vector2) -> void:
	var b = Bau.new()
	var fenster = Bau.new()
	var stein := Color("4a4260")
	b.kasten(Vector3(0, 5, 0), Vector3(16, 10, 10), stein)
	for k in 9:
		b.kasten(Vector3(-7.4 + k * 1.85, 10.6, 5.0), Vector3(1.0, 1.4, 0.8), stein.lightened(0.05))
	for t in [[-8, 4, 16, 2.6], [8, 4, 20, 2.8], [0, -4, 26, 3.4], [-6, -5, 13, 2.2], [7, -5, 15, 2.2]]:
		b.saeule(Vector3(t[0], 0, t[1]), t[3], t[3] * 0.92, t[2], stein.darkened(0.06), 10)
		b.saeule(Vector3(t[0], t[2], t[1]), t[3] * 1.35, 0.0, t[3] * 2.6, Color("3a2050"), 10)
		for k in 3:
			var y: float = t[2] * (0.45 + k * 0.17)
			fenster.kasten(Vector3(t[0], y, t[1] + t[3] * 0.96), Vector3(0.7, 1.4, 0.2), Color("ffe07a"))
	for k in 5:
		if k != 2:
			fenster.kasten(Vector3(-5.4 + k * 2.7, 6.0, 5.06), Vector3(1.0, 2.0, 0.1), Color("ffd060"))
	b.kasten(Vector3(0, 2.2, 5.1), Vector3(3.2, 4.4, 0.3), Color("2a1a18"))
	var o: Vector3 = w.ort(p, w._hoehe(p, w._abstand(p)) - 0.3)
	for modell in [b.fertig(), _leuchtend(fenster.fertig())]:
		var n: MeshInstance3D = Bau.knoten(modell, w, o)
		n.rotation.y = 0.5
		n.scale = Vector3.ONE * 0.9


func _sterne(anzahl: int, mit_mond: bool) -> void:
	var b = Bau.new()
	for i in anzahl:
		var a := z.randf() * TAU
		var h := z.randf_range(0.12, 1.35) if mit_mond else z.randf_range(-0.9, 1.4)
		b.kasten(Vector3(cos(a) * cos(h), sin(h), sin(a) * cos(h)) * 390.0, Vector3.ONE * z.randf_range(0.8, 2.2), Color("fffbe8").lerp(Color("a8c8ff"), z.randf() * 0.7))
	if mit_mond:
		b.kugel(Vector3(-170, 170, -250), Vector3(34, 34, 34), Color("fff2b8"), 10, 18)
		for k in 5:
			b.kugel(Vector3(-170, 170, -250) + Vector3(13 + k * 3, -10 + k * 7, 26 - k * 2), Vector3(5, 4, 3), Color("e8d890"), 4, 8)
	var n: MeshInstance3D = Bau.knoten(b.fertig(), w, Vector3(w._strecke.groesse.x * 0.025, 0, w._strecke.groesse.y * 0.025))
	var stoff: StandardMaterial3D = Bau.stoff(true).duplicate()
	stoff.disable_fog = true
	n.material_override = stoff
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# =================================================================
#  VULKANINSEL
# =================================================================

func _vulkan() -> void:
	var lava := MeshInstance3D.new()   # der Lavasee: langsam wandernde Glut
	var platte := PlaneMesh.new()
	platte.size = Vector2(900, 700)
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded;
varying vec3 ort;
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float r(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1, 0)), f.x), mix(z(i + vec2(0, 1)), z(i + vec2(1, 1)), f.x), f.y); }
void vertex() { ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = ort.xz * 0.11;
	float a = r(p + TIME * 0.10) * 0.6 + r(p * 2.3 - TIME * 0.16) * 0.4;
	float ader = smoothstep(0.10, 0.0, abs(a - 0.5));
	vec3 f = mix(vec3(0.42, 0.05, 0.02), vec3(1.0, 0.36, 0.05), smoothstep(0.35, 0.75, a));
	ALBEDO = mix(f, vec3(1.0, 0.86, 0.35), ader * 0.9);
}"""
	var stoff := ShaderMaterial.new()
	stoff.shader = s
	platte.material = stoff
	lava.mesh = platte
	lava.position = Vector3(w._strecke.groesse.x * 0.025, -3.4, w._strecke.groesse.y * 0.025)
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(lava)
	var spitze = Bau.new()
	spitze.kugel(Vector3(0, 0.8, 0), Vector3(1.8, 2.4, 1.6), Color("3a2c34"), 4, 6, 0.25, 4)
	spitze.saeule(Vector3(0.8, 0, 0.6), 1.0, 0.0, 4.4, Color("4a3840"), 5, Basis(Vector3.BACK, 0.2))
	spitze.saeule(Vector3(-0.9, 0, 0.2), 0.8, 0.0, 3.2, Color("5a444c"), 5, Basis(Vector3.BACK, -0.25))
	_streue([spitze.fertig()], 60, 190.0, 1.0, 2.6, -5.5)
	# Der große Vulkan in der Mitte der Insel und zwei kleine
	for i in 3:
		var p: Vector2 = w._platz([330.0, 210.0, 210.0][i])
		var g := [1.0, 0.5, 0.42][i] as float
		var b = Bau.new()
		for k in 5:
			b.saeule(Vector3(0, k * 6.0, 0), 19.0 - k * 3.2, 15.8 - k * 3.2, 6.0, Color("4a343a").lightened(0.03 * (k % 2)), 12)
		var glut = Bau.new()
		glut.saeule(Vector3(0, 29.6, 0), 2.9, 2.9, 0.6, Color("ffb030"), 12)
		for k in 7:   # Lavaströme
			var a := k * 0.9 + i
			for q in 5:
				var r1 := 19.1 - q * 3.2
				glut.viereck(Vector3(cos(a) * r1, q * 6.0, sin(a) * r1), Vector3(cos(a + 0.09) * r1, q * 6.0, sin(a + 0.09) * r1), Vector3(cos(a + 0.07) * (r1 - 3.1), q * 6.0 + 6.1, sin(a + 0.07) * (r1 - 3.1)), Vector3(cos(a) * (r1 - 3.1), q * 6.0 + 6.1, sin(a) * (r1 - 3.1)), Color("ff6a1a") if q % 2 else Color("ff9a2a"), Vector3(cos(a), 0.4, sin(a)))
		for modell in [b.fertig(), _leuchtend(glut.fertig())]:
			Bau.knoten(modell, w, w.ort(p, -7.0)).scale = Vector3.ONE * g
		for k in 5:   # Rauch
			var r = Bau.new()
			r.kugel(Vector3.ZERO, Vector3(5.5, 4.0, 5.5) * (0.7 + k * 0.22), Color("4a3a44").lightened(k * 0.05), 5, 9, 0.15, k)
			var o: Vector3 = w.ort(p, (24.0 + k * 6.5) * g + k * 2.0) + Vector3(k * 2.2, 0, k * 1.1)
			w.schweber.append([Bau.knoten(r.fertig(), w, o), o, 0.12 + k * 0.03])
	var fackel = Bau.new()
	fackel.saeule(Vector3.ZERO, 0.12, 0.16, 2.2, Color("3a2a26"), 6)
	fackel.saeule(Vector3(0, 2.2, 0), 0.3, 0.42, 0.4, Color("5a4a48"), 8)
	var feuer = Bau.new()
	feuer.saeule(Vector3(0, 2.55, 0), 0.34, 0.0, 1.1, Color("ff8a1f"), 7)
	feuer.saeule(Vector3(0, 2.55, 0), 0.2, 0.0, 0.7, Color("fff08a"), 6, Basis(Vector3.BACK, 0.2))
	_allee(fackel.fertig(), 12, 40.0, feuer.fertig())


# =================================================================
#  KORALLENRIFF
# =================================================================

func _wasser() -> void:
	var sorten := []
	for i in 4:   # Korallen
		var b = Bau.new()
		var f: Color = [Color("ff5f7a"), Color("ff9a3a"), Color("b06aff"), Color("ffd85a")][i]
		if i % 2 == 0:
			for k in 7:   # verzweigt
				var a := k * 0.9
				var r := Basis(Vector3(-sin(a), 0, cos(a)), -0.5 - (k % 3) * 0.15)
				b.saeule(Vector3.ZERO, 0.34, 0.2, 2.6, f, 6, r)
				b.saeule(r * Vector3(0, 2.4, 0), 0.2, 0.12, 1.4, f.lightened(0.1), 5, Basis(Vector3(cos(a), 0, sin(a)), 0.4))
				b.kugel(r * Vector3(0, 2.6, 0), Vector3(0.24, 0.24, 0.24), f.lightened(0.2), 3, 6)
		else:
			for k in 5:   # Röhren und Fächer
				b.saeule(Vector3(cos(k * 1.3) * 0.8, 0, sin(k * 1.3) * 0.8), 0.4, 0.55, 1.4 + k * 0.5, f, 8)
				b.saeule(Vector3(cos(k * 1.3) * 0.8, 1.4 + k * 0.5, sin(k * 1.3) * 0.8), 0.42, 0.42, 0.03, f.darkened(0.5), 8)
		sorten.append(b.fertig())
	var tang = Bau.new()
	for k in 4:
		var o := Vector3(cos(k * 1.7) * 0.4, 0, sin(k * 1.7) * 0.4)
		for q in 7:
			tang.kasten(o + Vector3(sin(q * 0.9 + k) * 0.25, 0.5 + q * 0.95, 0), Vector3(0.45, 1.05, 0.08), Color("2f9a5a").lightened(q * 0.03), Basis(Vector3.BACK, cos(q * 0.9 + k) * 0.25))
	sorten.append(tang.fertig())
	_streue(sorten, 210, 45.0, 0.8, 2.0)
	var klein = Bau.new()   # Seesterne und Muscheln
	for k in 5:
		klein.kasten(Vector3(cos(k * 1.257) * 0.28, 0.06, sin(k * 1.257) * 0.28), Vector3(0.6, 0.1, 0.18), Color("ff7a4a"), Basis(Vector3.UP, -k * 1.257))
	klein.kugel(Vector3(1.0, 0.08, 0.5), Vector3(0.26, 0.16, 0.22), Color("fff0e8"), 4, 8)
	_saum(klein.fertig(), 0.42)
	# Das gesunkene Schiff
	var b = Bau.new()
	var holz := Color("7a5a3c")
	b.profil([Vector2(-11, 4.4), Vector2(-9, 0), Vector2(8, 0), Vector2(12, 5.4), Vector2(9, 4.2), Vector2(-7, 3.8)], 6.0, holz, 7.0)
	b.kasten(Vector3(-8, 5.6, 0), Vector3(5.0, 3.4, 6.2), holz.darkened(0.1))
	for x in [-2.0, 4.5]:
		b.saeule(Vector3(x, 3.5, 0), 0.4, 0.26, 11.0, holz.darkened(0.2), 7, Basis(Vector3.BACK, 0.14))
		b.kasten(Vector3(x - 1.0, 10.5, 0), Vector3(0.3, 0.3, 8.0), holz.darkened(0.2))
		b.viereck(Vector3(x - 0.9, 10.3, -3.6), Vector3(x - 0.9, 10.3, 3.4), Vector3(x + 0.6, 6.4, 2.2), Vector3(x + 0.4, 5.8, -3.2), Color("d8d0b8"), Vector3.RIGHT)
		b.viereck(Vector3(x - 0.95, 10.3, -3.6), Vector3(x - 0.95, 10.3, 3.4), Vector3(x + 0.55, 6.4, 2.2), Vector3(x + 0.35, 5.8, -3.2), Color("b8b09a"), Vector3.LEFT)
	w._setze(b, w._platz(230.0), 0.7)
	for i in 3:   # Schatztruhen
		var t = Bau.new()
		t.kasten(Vector3(0, 0.8, 0), Vector3(2.4, 1.6, 1.6), Color("8a5a30"))
		t.kasten(Vector3(0, 2.1, -0.9), Vector3(2.4, 1.2, 0.3), Color("9a6a3a"), Basis(Vector3.RIGHT, -0.5))
		for k in 9:
			t.kugel(Vector3(-0.9 + (k % 5) * 0.45, 1.65, -0.4 + (k % 3) * 0.4), Vector3(0.26, 0.16, 0.26), Color("ffd84a"), 3, 7)
		w._setze(t, w._platz(40.0))
	for i in 14:   # Fischschwärme
		var f = Bau.new()
		var farbe: Color = [Color("ffb020"), Color("ff6a8a"), Color("5fe0ff"), Color("fff27a")][i % 4]
		for k in 6:
			var o := Vector3(-(k % 3) * 1.7 - (k / 3) * 0.8, (k % 2) * 0.8 - 0.4, (k / 3) * 1.6 - 0.8 + (k % 3) * 0.3)
			f.kugel(o, Vector3(0.62, 0.36, 0.16), farbe if k % 2 else farbe.lightened(0.2), 5, 8)
			f.kasten(o + Vector3(0.1, 0, 0), Vector3(0.14, 0.6, 0.34), Color.WHITE)
			f.dreieck(o + Vector3(-0.5, 0, 0), o + Vector3(-1.0, 0.36, 0), o + Vector3(-1.0, -0.36, 0), farbe.darkened(0.1), Vector3.BACK)
			f.dreieck(o + Vector3(-0.5, 0, -0.01), o + Vector3(-1.0, 0.36, -0.01), o + Vector3(-1.0, -0.36, -0.01), farbe.darkened(0.1), Vector3.FORWARD)
		var p := Vector2(z.randf_range(200, w._strecke.groesse.x - 200), z.randf_range(200, w._strecke.groesse.y - 200))
		var o: Vector3 = w.ort(p, w._hoehe(p, w._abstand(p)) + z.randf_range(5.0, 13.0))
		w.schweber.append([Bau.knoten(f.fertig(), w, o), o, 0.35 + i * 0.03])
	var wal = Bau.new()   # ganz oben zieht ein Wal vorbei
	wal.kugel(Vector3.ZERO, Vector3(13, 5, 5), Color("3a6a9a"), 9, 14)
	wal.kugel(Vector3(1, -1.4, 0), Vector3(11, 4, 4.4), Color("a8c8dc"), 8, 14)
	for s in [-1.0, 1.0]:
		wal.kasten(Vector3(3, -2.5, s * 5.4), Vector3(3.0, 0.5, 4.4), Color("2f5a88"), Basis(Vector3.RIGHT, s * 0.4))
		wal.kasten(Vector3(-13.5, 1.0, s * 2.4), Vector3(3.0, 0.6, 4.8), Color("2f5a88"), Basis(Vector3.UP, s * 0.5))
		wal.kugel(Vector3(9.4, 0.2, s * 3.0), Vector3(0.6, 0.6, 0.3), Color("101828"), 4, 7)
	var wo := Vector3(w._strecke.groesse.x * 0.025, 40, w._strecke.groesse.y * 0.025)
	w.schweber.append([Bau.knoten(wal.fertig(), w, wo), wo, 0.06])
	# Lichtstrahlen von oben
	var licht = Bau.new()
	for i in 12:
		var p: Vector2 = Vector2(z.randf_range(0, w._strecke.groesse.x), z.randf_range(0, w._strecke.groesse.y))
		var o: Vector3 = w.ort(p)
		licht.viereck(o + Vector3(0, 0, -2.5), o + Vector3(0, 0, 2.5), o + Vector3(16, 46, 5), o + Vector3(16, 46, -1), Color(0.75, 0.97, 1.0, 0.07), Vector3.RIGHT)
	var m: ArrayMesh = licht.fertig()
	m.surface_set_material(0, Bau.stoff(true, true))
	Bau.knoten(m, w).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# =================================================================
#  NEONSTADT
# =================================================================

func _neon() -> void:
	var haeuser := []
	var fenster := []
	for i in 5:   # Hochhäuser. Die Fenster leuchten
		var b = Bau.new()
		var f = Bau.new()
		var g := Vector3([9.0, 7.5, 11.0, 8.0, 10.0][i], [26.0, 38.0, 20.0, 52.0, 31.0][i], [9.0, 8.0, 9.0, 8.0, 10.0][i])
		var farbe: Color = [Color("2f2a4a"), Color("28304a"), Color("3a2a48"), Color("242440"), Color("30364e")][i]
		b.kasten(Vector3(0, g.y / 2.0, 0), g, farbe)
		b.kasten(Vector3(0, g.y + 1.2, 0), Vector3(g.x * 0.6, 2.4, g.z * 0.6), farbe.lightened(0.06))
		b.saeule(Vector3(0, g.y + 2.4, 0), 0.16, 0.05, 6.0, Color("8a90b0"), 5)
		f.kugel(Vector3(0, g.y + 8.4, 0), Vector3(0.36, 0.36, 0.36), Color("ff3a4a"), 3, 6)
		var an: Color = [Color("ffe08a"), Color("8ae0ff"), Color("ffb0e0"), Color("ffe8b0"), Color("a8ffd8")][i]
		for stock in int(g.y / 3.0) - 1:
			for k in 4:
				for s in 4:
					if (stock * 7 + k * 5 + s * 3 + i + stock * k) % 5 < 3:
						continue
					var x := (k - 1.5) * g.x / 4.4
					var zz := (k - 1.5) * g.z / 4.4
					var y := 3.0 + stock * 3.0
					match s:
						0: f.viereck(Vector3(x - 0.7, y, g.z / 2 + 0.04), Vector3(x + 0.7, y, g.z / 2 + 0.04), Vector3(x + 0.7, y + 1.5, g.z / 2 + 0.04), Vector3(x - 0.7, y + 1.5, g.z / 2 + 0.04), an, Vector3.BACK)
						1: f.viereck(Vector3(x - 0.7, y, -g.z / 2 - 0.04), Vector3(x + 0.7, y, -g.z / 2 - 0.04), Vector3(x + 0.7, y + 1.5, -g.z / 2 - 0.04), Vector3(x - 0.7, y + 1.5, -g.z / 2 - 0.04), an, Vector3.FORWARD)
						2: f.viereck(Vector3(g.x / 2 + 0.04, y, zz - 0.7), Vector3(g.x / 2 + 0.04, y, zz + 0.7), Vector3(g.x / 2 + 0.04, y + 1.5, zz + 0.7), Vector3(g.x / 2 + 0.04, y + 1.5, zz - 0.7), an, Vector3.RIGHT)
						3: f.viereck(Vector3(-g.x / 2 - 0.04, y, zz - 0.7), Vector3(-g.x / 2 - 0.04, y, zz + 0.7), Vector3(-g.x / 2 - 0.04, y + 1.5, zz + 0.7), Vector3(-g.x / 2 - 0.04, y + 1.5, zz - 0.7), an, Vector3.LEFT)
		for s in [-1.0, 1.0]:   # Leuchtstreifen an den Ecken
			f.kasten(Vector3(s * g.x / 2.0, g.y / 2.0, g.z / 2.0), Vector3(0.22, g.y, 0.22), [Color("ff3fb0"), Color("3fe0ff"), Color("b06aff"), Color("5fff9a"), Color("ff8a3f")][i])
		haeuser.append(b.fertig())
		fenster.append(_leuchtend(f.fertig()))
	var lagen := [[], [], [], [], []]
	var nr := 0
	for reihe in [150.0, 420.0]:   # Straßenschluchten: Häuser entlang der Strecke, dahinter noch eine Reihe
		for bahn in w._strecke.bahnen:
			for i in range(0, bahn.mitte.size(), 11):
				for s in [-1.0, 1.0]:
					var p: Vector2 = bahn.mitte[i] - bahn.richtung[i].orthogonal() * s * (bahn.breite / 2.0 + w._strecke.rand + reihe)
					if w._abstand(p) < bahn.breite / 2.0 + w._strecke.rand + 128.0 or lagen.any(func(l): return l.any(func(q): return Vector2(q.origin.x - p.x * 0.05, q.origin.z - p.y * 0.05).length() < 12.5)):
						continue
					nr += 1
					var hoch: float = z.randf_range(0.7, 1.2)
					lagen[(nr * 3 + z.randi() % 2) % 5].append(Transform3D(Basis(Vector3.UP, -bahn.richtung[i].angle()).scaled(Vector3(1, hoch, 1)), w.ort(p, w._hoehe(p, w._abstand(p)) - 0.4)))
	for i in 5:
		Bau.viele(haeuser[i], lagen[i], w, false)
		Bau.viele(fenster[i], lagen[i], w, false)
	var mast = Bau.new()
	mast.saeule(Vector3.ZERO, 0.14, 0.1, 5.4, Color("4a4a68"), 7)
	mast.kasten(Vector3(0, 5.4, 0.8), Vector3(0.12, 0.12, 1.7), Color("4a4a68"))
	var lampe = Bau.new()
	lampe.kasten(Vector3(0, 5.3, 1.5), Vector3(0.5, 0.14, 1.0), Color("d8f4ff"))
	_allee(mast.fertig(), 13, 44.0, lampe.fertig())
	var texte := ["ALMA", "PAPA", "TURBO", "PIZZA", "KINO", "EIS", "VOLLGAS", "HOTEL"]
	var bahn = w._strecke.bahnen[0]
	for k in texte.size():   # Leuchtreklamen
		var i: int = int((k + 0.6) / texte.size() * bahn.mitte.size())
		var s := 1.0 if k % 2 else -1.0
		var p: Vector2 = bahn.mitte[i] - bahn.richtung[i].orthogonal() * s * (bahn.breite / 2.0 + w._strecke.rand + 34.0)
		if w._abstand(p) < bahn.breite / 2.0 + w._strecke.rand + 10.0:
			continue
		var farbe := Color.from_hsv(k * 0.31, 0.65, 1.0)
		var b = Bau.new()
		for x in [-2.2, 2.2]:
			b.saeule(Vector3(x, 0, 0), 0.14, 0.14, 5.4, Color("4a4a68"), 6)
		b.kasten(Vector3(0, 6.6, 0), Vector3(7.6, 2.8, 0.3), Color("120f22"))
		var o: Vector3 = w.ort(p, bahn.hoehe[i])
		var dreh: float = -bahn.richtung[i].angle() - PI / 2.0 + s * 0.35
		Bau.knoten(b.fertig(), w, o).rotation.y = dreh
		var l := Label3D.new()
		l.text = texte[k]
		l.font_size = 190
		l.pixel_size = 0.0095
		l.modulate = farbe
		l.outline_modulate = farbe.darkened(0.6)
		l.outline_size = 26
		l.position = o + Basis(Vector3.UP, dreh) * Vector3(0, 6.6, 0.2)
		l.rotation.y = dreh
		w.add_child(l)
	for i in 9:   # fliegende Autos zwischen den Türmen
		var b = Bau.new()
		b.kasten(Vector3.ZERO, Vector3(3.0, 0.7, 1.4), Color.from_hsv(i * 0.13, 0.7, 1.0))
		b.kasten(Vector3(-0.2, 0.55, 0), Vector3(1.5, 0.5, 1.2), Color("bff4ff"))
		b.kasten(Vector3(1.55, 0, 0), Vector3(0.12, 0.24, 1.2), Color("fff8c0"))
		b.kasten(Vector3(-1.55, 0, 0), Vector3(0.12, 0.24, 1.2), Color("ff3a4a"))
		var o: Vector3 = w.ort(Vector2(z.randf_range(200, w._strecke.groesse.x - 200), z.randf_range(200, w._strecke.groesse.y - 200)), z.randf_range(17.0, 34.0))
		w.schweber.append([Bau.knoten(_leuchtend(b.fertig()), w, o), o, 0.5 + i * 0.06])
	_sterne(60, false)


# =================================================================
#  REGENBOGENBAHN
# =================================================================

func _weltall() -> void:
	_sterne(340, false)
	var m := Vector3(w._strecke.groesse.x * 0.025, 0, w._strecke.groesse.y * 0.025)
	var planeten := [[Vector3(-150, 46, -150), 34.0, Color("e8a060"), true], [Vector3(180, 70, -110), 22.0, Color("6ac0e8"), false], [Vector3(120, -50, 190), 46.0, Color("c86ad8"), false], [Vector3(-190, -20, 120), 26.0, Color("7ad89a"), true], [Vector3(20, 110, -240), 14.0, Color("f0f0e8"), false]]
	for i in planeten.size():
		var d: Array = planeten[i]
		var b = Bau.new()
		b.kugel(Vector3.ZERO, Vector3.ONE * float(d[1]), d[2], 14, 22)
		for k in 7:   # Krater und Streifen
			var a := k * 1.9 + i
			var h := sin(k * 1.3) * 0.7
			b.kugel(Vector3(cos(a) * cos(h), sin(h), sin(a) * cos(h)) * float(d[1]) * 0.93, Vector3.ONE * float(d[1]) * (0.16 + 0.05 * (k % 3)), (d[2] as Color).darkened(0.16), 5, 9)
		if d[3]:
			_ring(b, Vector3.ZERO, float(d[1]) * 1.75, float(d[1]) * 0.13, Color("ffe8b8"), 30, Basis(Vector3.RIGHT, 0.35))
			_ring(b, Vector3.ZERO, float(d[1]) * 2.1, float(d[1]) * 0.07, Color("ffb0d8"), 30, Basis(Vector3.RIGHT, 0.35))
		var n: MeshInstance3D = Bau.knoten(b.fertig(), w, m + (d[0] as Vector3))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.create_tween().set_loops().tween_property(n, "rotation:y", TAU, 90.0 + i * 25.0).from(0.0)
	var brocken = Bau.new()
	brocken.kugel(Vector3.ZERO, Vector3(2.0, 1.5, 1.7), Color("7a6a90"), 5, 8, 0.25, 6)
	for i in 40:   # Asteroiden rundherum
		var p := Vector2(z.randf_range(-500, w._strecke.groesse.x + 500), z.randf_range(-500, w._strecke.groesse.y + 500))
		if w._abstand(p) > 260.0:
			var o: Vector3 = w.ort(p, z.randf_range(-14, 22))
			var n: MeshInstance3D = Bau.knoten(brocken.fertig() if i == 0 else w.get_meta("brocken"), w, o)
			if i == 0 or not w.has_meta("brocken"):
				w.set_meta("brocken", n.mesh)
			n.scale = Vector3.ONE * z.randf_range(0.5, 2.6)
			n.rotation = Vector3(z.randf(), z.randf(), z.randf()) * TAU
			w.schweber.append([n, o, 0.05 + z.randf() * 0.06])
		elif i == 0:
			w.set_meta("brocken", brocken.fertig())
	var stern = Bau.new()   # leuchtende Sterne säumen die Bahn
	for k in 5:
		var a := TAU * k / 5.0 + PI / 2.0
		stern.dreieck(Vector3(cos(a) * 0.9, 1.6 + sin(a) * 0.9, 0.06), Vector3(cos(a + 0.63) * 0.38, 1.6 + sin(a + 0.63) * 0.38, 0.06), Vector3(cos(a - 0.63) * 0.38, 1.6 + sin(a - 0.63) * 0.38, 0.06), Color("fff27a"), Vector3.BACK)
		stern.dreieck(Vector3(cos(a) * 0.9, 1.6 + sin(a) * 0.9, -0.06), Vector3(cos(a + 0.63) * 0.38, 1.6 + sin(a + 0.63) * 0.38, -0.06), Vector3(cos(a - 0.63) * 0.38, 1.6 + sin(a - 0.63) * 0.38, -0.06), Color("fff27a"), Vector3.FORWARD)
	stern.saeule(Vector3(0, 1.6, -0.06), 0.4, 0.4, 0.12, Color("fff27a"), 5, Basis(Vector3.RIGHT, PI / 2.0))
	_allee(_leuchtend(stern.fertig()), 9, 36.0)
	for i in 2:   # Raumstation und Rakete
		var b = Bau.new()
		if i == 0:
			_ring(b, Vector3.ZERO, 11.0, 1.7, Color("d8dcec"), 24)
			b.saeule(Vector3(0, -4, 0), 2.6, 2.6, 8.0, Color("f0f2fa"), 12)
			for k in 4:
				b.kasten(Vector3(cos(k * PI / 2) * 6, 0, sin(k * PI / 2) * 6), Vector3(9, 0.7, 0.7), Color("a8b0c8"), Basis(Vector3.UP, -k * PI / 2))
			for s in [-1.0, 1.0]:
				b.kasten(Vector3(0, 7.5 * s, 0), Vector3(16, 0.2, 4.6), Color("3f6ad8"))
		else:
			b.saeule(Vector3(0, -5, 0), 2.0, 2.0, 9.0, Color("f8f8ff"), 12)
			b.saeule(Vector3(0, 4, 0), 2.0, 0.0, 4.0, Color("ff4a3a"), 12)
			for k in 3:
				b.kasten(Vector3(cos(k * 2.1) * 2.6, -4.4, sin(k * 2.1) * 2.6), Vector3(2.4, 3.0, 0.3), Color("ff4a3a"), Basis(Vector3.UP, -k * 2.1))
			b.kugel(Vector3(0, 1.6, 1.8), Vector3(0.9, 0.9, 0.4), Color("5fc8ff"), 5, 9)
			b.saeule(Vector3(0, -8.4, 0), 0.2, 1.3, 3.4, Color("ffb020"), 9)
		var o := m + Vector3([-30, 46][i], [24, 30][i], [-20, 30][i])
		var n: MeshInstance3D = Bau.knoten(b.fertig(), w, o)
		n.rotation.z = [0.3, -0.7][i]
		w.schweber.append([n, o, 0.07 + i * 0.03])


# =================================================================
#  GEFAHREN: was sich über die Straße bewegt
# =================================================================

static func gefahr(art: String, nr: int) -> ArrayMesh:
	var b = Bau.new()
	match art:
		"kuh":
			b.kasten(Vector3(0, 1.15, 0), Vector3(2.1, 1.05, 1.0), Color("fbfaf6"))
			b.kasten(Vector3(0.35, 1.4, 0.05), Vector3(0.75, 0.62, 0.98), Color("33292a"))
			b.kasten(Vector3(-0.7, 1.1, -0.05), Vector3(0.55, 0.6, 0.98), Color("33292a"))
			for x in [-0.75, 0.75]:
				for z in [-0.32, 0.32]:
					b.kasten(Vector3(x, 0.35, z), Vector3(0.22, 0.75, 0.22), Color("fbfaf6"))
			b.kasten(Vector3(1.35, 1.75, 0), Vector3(0.7, 0.62, 0.6), Color("fbfaf6"))
			b.kasten(Vector3(1.75, 1.62, 0), Vector3(0.25, 0.36, 0.52), Color("ffb0b8"))
			for z in [-0.4, 0.4]:
				b.kasten(Vector3(1.25, 2.12, z), Vector3(0.18, 0.15, 0.32), Color("33292a"))
				b.kugel(Vector3(1.68, 1.95, z * 0.5), Vector3(0.08, 0.1, 0.08), Color("1c1a24"), 3, 5)
			b.kugel(Vector3(1.2, 1.2, 0), Vector3(0.2, 0.22, 0.2), Color("ffc21f"), 4, 7)
		"krabbe":
			b.kugel(Vector3(0, 0.75, 0), Vector3(1.05, 0.6, 1.25), Color("ff5f3a"), 6, 10)
			for z in [-1.0, 1.0]:
				for k in 3:
					b.kasten(Vector3(-0.5 + k * 0.5, 0.4, z * 1.35), Vector3(0.14, 0.14, 0.9), Color("e04a2a"), Basis(Vector3.RIGHT, z * 0.6))
				b.kasten(Vector3(1.0, 0.9, z * 1.1), Vector3(0.8, 0.2, 0.2), Color("e04a2a"))
				b.kugel(Vector3(1.6, 1.15, z * 1.05), Vector3(0.45, 0.35, 0.26), Color("ff7a4a"), 5, 8)
				b.saeule(Vector3(0.5, 1.2, z * 0.35), 0.06, 0.06, 0.5, Color("e04a2a"), 5)
				b.kugel(Vector3(0.52, 1.75, z * 0.35), Vector3(0.18, 0.2, 0.18), Color.WHITE, 4, 7)
				b.kugel(Vector3(0.66, 1.78, z * 0.35), Vector3(0.08, 0.1, 0.08), Color("1c1a24"), 3, 5)
		"pinguin":
			b.kugel(Vector3(0, 0.95, 0), Vector3(0.62, 0.95, 0.62), Color("23283c"), 7, 10)
			b.kugel(Vector3(0.16, 0.9, 0), Vector3(0.52, 0.8, 0.48), Color("fafcff"), 7, 10)
			b.kugel(Vector3(0.05, 1.95, 0), Vector3(0.44, 0.42, 0.42), Color("23283c"), 6, 9)
			b.saeule(Vector3(0.42, 1.9, 0), 0.13, 0.0, 0.42, Color("ffa020"), 6, Basis(Vector3.BACK, -PI / 2.0))
			for z in [-1.0, 1.0]:
				b.kugel(Vector3(0.36, 2.06, z * 0.17), Vector3(0.09, 0.1, 0.07), Color.WHITE, 3, 6)
				b.kasten(Vector3(-0.05, 1.05, z * 0.66), Vector3(0.36, 0.9, 0.1), Color("23283c"), Basis(Vector3.RIGHT, -z * 0.4))
				b.kasten(Vector3(0.24, 0.06, z * 0.26), Vector3(0.5, 0.12, 0.3), Color("ffa020"))
		"gummibaer":
			var f: Color = [Color("ff3f5a"), Color("4fd04a"), Color("ffb01f")][nr % 3]
			b.kugel(Vector3(0, 0.95, 0), Vector3(0.75, 0.95, 0.72), f, 7, 10)
			b.kugel(Vector3(0.08, 2.0, 0), Vector3(0.62, 0.58, 0.62), f.lightened(0.08), 6, 10)
			for z in [-1.0, 1.0]:
				b.kugel(Vector3(-0.05, 2.5, z * 0.42), Vector3(0.24, 0.24, 0.2), f, 4, 7)
				b.kugel(Vector3(0.42, 1.2, z * 0.62), Vector3(0.36, 0.24, 0.24), f.lightened(0.05), 4, 7)
				b.kugel(Vector3(0.42, 0.24, z * 0.4), Vector3(0.42, 0.28, 0.28), f.darkened(0.06), 4, 7)
				b.kugel(Vector3(0.6, 2.12, z * 0.22), Vector3(0.08, 0.1, 0.08), Color("2a1a24"), 3, 5)
			b.kugel(Vector3(0.68, 1.88, 0), Vector3(0.14, 0.1, 0.16), f.darkened(0.2), 3, 6)
		"baumstamm":
			b.saeule(Vector3(0, 0, -2.3), 0.85, 0.85, 4.6, Color("7a5434"), 11, Basis(Vector3.RIGHT, PI / 2.0))
			for z in [-2.32, 2.32]:
				for k in 3:
					b.saeule(Vector3(0, 0, z), 0.7 - k * 0.22, 0.7 - k * 0.22, 0.04 + k * 0.02, Color("d8b078") if k % 2 == 0 else Color("a87a48"), 10, Basis(Vector3.RIGHT, PI / 2.0 * signf(z)))
			for k in 5:
				b.kugel(Vector3(cos(k * 1.5) * 0.8, sin(k * 1.5) * 0.8, -1.6 + k * 0.8), Vector3(0.3, 0.3, 0.42), Color("4a8a3a"), 3, 6)
		"felskugel":
			b.kugel(Vector3.ZERO, Vector3(1.55, 1.55, 1.55), Color("b8884e"), 7, 10, 0.09, 3)
			for k in 7:
				b.kugel(Vector3(cos(k * 2.2), sin(k * 1.3), sin(k * 2.2)).normalized() * 1.42, Vector3(0.32, 0.32, 0.32), Color("8a6034"), 3, 6)
		"skarabaeus":
			b.kugel(Vector3.ZERO, Vector3(1.3, 1.3, 1.3), Color("9a7040"), 6, 9, 0.08, 2)
			b.kugel(Vector3(-0.9, 0.9, 0.0), Vector3(0.5, 0.4, 0.4), Color("2f8fb8"), 5, 8)
			b.kugel(Vector3(0.9, -0.9, 0.0), Vector3(0.5, 0.4, 0.4), Color("ffd84a"), 5, 8)
		"erbse":
			b.kugel(Vector3.ZERO, Vector3(1.15, 1.15, 1.15), [Color("5fc840"), Color("e8403a"), Color("ffb020")][nr % 3], 8, 12)
			b.kugel(Vector3(0.5, 0.75, 0.5), Vector3(0.36, 0.3, 0.36), Color(1, 1, 1), 4, 7)
			b.kugel(Vector3(-0.6, -0.7, 0.4), Vector3(0.4, 0.4, 0.4), Color("3a8a2a"), 4, 7)
		"geist":
			b.kugel(Vector3(0, 1.75, 0), Vector3(0.95, 1.0, 0.95), Color("eef4ff"), 7, 11)
			b.saeule(Vector3(0, 0.45, 0), 1.05, 0.95, 1.3, Color("eef4ff"), 11)
			for k in 7:
				b.kugel(Vector3(cos(k * 0.9) * 0.72, 0.42, sin(k * 0.9) * 0.72), Vector3(0.34, 0.3, 0.34), Color("dce6fa"), 4, 6)
			for z in [-1.0, 1.0]:
				b.kugel(Vector3(0.82, 1.95, z * 0.34), Vector3(0.14, 0.26, 0.18), Color("241c34"), 4, 7)
				b.kugel(Vector3(0.35, 1.35, z * 1.0), Vector3(0.42, 0.22, 0.22), Color("eef4ff"), 4, 7)
			b.kugel(Vector3(0.86, 1.45, 0), Vector3(0.12, 0.24, 0.2), Color("7a2a4a"), 4, 7)
		"feuerball":
			b.kugel(Vector3.ZERO, Vector3(1.15, 1.15, 1.15), Color("ff7a1a"), 6, 9, 0.12, 4)
			b.kugel(Vector3(0.1, 0.35, 0.1), Vector3(0.85, 0.85, 0.85), Color("fff08a"), 5, 8, 0.1, 2)
			for k in 6:
				b.saeule(Vector3(cos(k * 1.05), 0.2, sin(k * 1.05)) * 0.8, 0.4, 0.0, 1.5, Color("ff4a1a"), 5, Basis(Vector3(-sin(k * 1.05), 0, cos(k * 1.05)), -0.5))
		"komet":
			b.kugel(Vector3.ZERO, Vector3(1.2, 1.2, 1.2), Color("a8e8ff"), 6, 9, 0.14, 5)
			b.kugel(Vector3(0.2, 0.4, 0.2), Vector3(0.8, 0.8, 0.8), Color("ffffff"), 5, 8, 0.1, 2)
			for k in 6:
				b.kugel(Vector3(cos(k * 1.05), sin(k * 2.0) * 0.6, sin(k * 1.05)) * 1.1, Vector3(0.34, 0.34, 0.34), Color("ffd0f8"), 3, 6)
		"qualle":
			b.kugel(Vector3(0, 1.7, 0), Vector3(1.15, 0.8, 1.15), Color("ff8ad8"), 7, 12)
			b.saeule(Vector3(0, 1.4, 0), 1.12, 1.12, 0.12, Color("ffd0f0"), 12)
			for k in 7:
				for q in 3:
					b.kasten(Vector3(cos(k * 0.9) * 0.7 + sin(q * 1.5 + k) * 0.12, 1.1 - q * 0.42, sin(k * 0.9) * 0.7), Vector3(0.1, 0.44, 0.1), Color("e8b0ff"))
			for z in [-0.35, 0.35]:
				b.kugel(Vector3(1.0, 1.75, z), Vector3(0.12, 0.18, 0.13), Color("3a1a4a"), 4, 6)
		"ufo":
			b.saeule(Vector3(0, 0.5, 0), 1.0, 1.7, 0.3, Color("a8b0d0"), 16)
			b.saeule(Vector3(0, 0.8, 0), 1.7, 0.9, 0.3, Color("d0d6ec"), 16)
			b.kugel(Vector3(0, 1.15, 0), Vector3(0.75, 0.7, 0.75), Color("8affc8"), 6, 10)
			for k in 8:
				b.kugel(Vector3(cos(k * TAU / 8) * 1.5, 0.8, sin(k * TAU / 8) * 1.5), Vector3(0.17, 0.17, 0.17), Color("ffe45c") if k % 2 else Color("ff5fa8"), 3, 6)
		"taxi":
			var f: Color = [Color("ffc21f"), Color("ff4f79"), Color("3fd0e0"), Color("9a6aff")][nr % 4]
			b.kasten(Vector3(0, 0.65, 0), Vector3(3.5, 0.75, 1.6), f)
			b.profil([Vector2(-1.2, 1.0), Vector2(0.9, 1.0), Vector2(0.45, 1.65), Vector2(-0.9, 1.65)], 1.45, Color("23283c"), 1.2)
			b.kasten(Vector3(-0.2, 1.68, 0), Vector3(1.2, 0.08, 1.15), f)
			b.kasten(Vector3(-0.2, 1.88, 0), Vector3(0.4, 0.3, 0.8), Color("fff8c8"))
			for x in [-1.1, 1.1]:
				for z in [-0.8, 0.8]:
					b.saeule(Vector3(x, 0.38, z - 0.12), 0.38, 0.38, 0.24, Color("1c1a24"), 10, Basis(Vector3.RIGHT, PI / 2.0))
			for z in [-0.55, 0.55]:
				b.kasten(Vector3(1.77, 0.72, z), Vector3(0.06, 0.22, 0.32), Color("fffbd0"))
				b.kasten(Vector3(-1.77, 0.72, z), Vector3(0.06, 0.22, 0.32), Color("ff2a3a"))
	return b.fertig()
