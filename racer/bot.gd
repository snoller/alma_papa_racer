extends RefCounted
# EIN COMPUTER-FAHRER. Er schaut ein Stück voraus und lenkt dorthin.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var koennen := 0.6     # 0 = Sonntagsfahrer, 1 = Profi (wird beim Start gewürfelt)
# ================================================================

var _spur := randf_range(-0.5, 0.5)      # welche Seite der Straße er mag
var _spur_uhr := 0.0
var _schlaeft := 0.0
var _haengt := 0.0
var _lieber := 0                          # welchen Weg er an der nächsten Gabelung nimmt
var _runde := -1


# vorsprung: wie weit er vor (+) oder hinter (-) dem besten Menschen ist
func denke(k, strecke, delta: float, vorsprung: float) -> Dictionary:
	_spur_uhr -= delta
	if _spur_uhr <= 0.0:
		_spur_uhr = randf_range(1.5, 4.0)
		_spur = randf_range(-0.55, 0.55)
		if randf() < (1.0 - koennen) * 0.3:   # kurz nicht aufgepasst
			_schlaeft = randf_range(0.2, 0.5)
	_schlaeft -= delta
	if k.weiteste != _runde:   # jede Runde neu entscheiden
		_runde = k.weiteste
		_lieber = randi() % strecke.bahnen.size()
	if k.bahn == 0 and _lieber > 0 and k.punkt > strecke.bahnen[_lieber].von + 40 and strecke.bahnen.size() > 2:   # für die nächste Gabelung
		_lieber = _lieber % (strecke.bahnen.size() - 1) + 1 if randf() < 0.6 else 0
	var schnell: float = k.tempo()
	var voraus := int(4.0 + schnell / 62.0)
	var z: Vector2i = strecke.voraus(k.bahn, k.punkt, voraus, _lieber)
	var bahn = strecke.bahnen[z.x]
	var spur := _spur * (0.6 if strecke.abgrund else 1.0) + _weiche_aus(k, strecke)
	var ziel: Vector2 = bahn.mitte[z.y] + bahn.richtung[z.y].orthogonal() * clampf(spur, -0.75, 0.75) * bahn.breite * 0.5
	var fehler := Vector2.from_angle(k.winkel).angle_to(ziel - k.pos)
	# Wie eng wird es gleich? Danach richtet sich das Tempo
	var eng := 0.0
	for s in range(2, 14 + int(schnell / 60.0), 2):
		var q: Vector2i = strecke.voraus(k.bahn, k.punkt, s, _lieber)
		eng = maxf(eng, absf(strecke.bahnen[q.x].kurve[q.y]))
	var wunsch: float = k.hoechst * clampf(1.22 - eng * (2.1 - 0.75 * koennen), 0.42, 1.0) * (0.86 + 0.14 * koennen)
	if strecke.abgrund:   # lieber vorsichtig
		wunsch *= 0.96
	# Damit es spannend bleibt: Wer weit vorne ist, trödelt, wer hinten ist, gibt alles
	wunsch *= clampf(1.0 - vorsprung / 9000.0, 0.9, 1.07)
	var e := {"lenk": clampf(fehler * 2.6, -1.0, 1.0), "gas": schnell < wunsch, "bremse": schnell > wunsch * 1.16}
	if _schlaeft > 0.0:
		e["lenk"] *= 0.2
	# Festgefahren? Rückwärts raus
	_haengt = _haengt + delta if absf(schnell) < 40.0 and k.dreht <= 0.0 else maxf(_haengt - delta * 2.0, 0.0)
	if _haengt > 1.2 and k.stuerzt <= 0.0:
		e = {"lenk": -signf(fehler), "gas": false, "bremse": true}
		if _haengt > 2.2:
			_haengt = 0.0
	return e


# Steht oder rollt da gleich etwas im Weg? Gute Fahrer sehen es früher
func _weiche_aus(k, strecke) -> float:
	for g in strecke.gefahren:
		if g["art"] != "taxi" and (g["b"] != k.bahn or absi(g["i"] - k.punkt) > 30):
			continue
		var o: Dictionary = strecke.gefahr_ort(g, k.uhr + 0.35)
		if o["b"] != k.bahn or o["i"] < k.punkt or o["i"] - k.punkt > 9 + int(koennen * 14.0) or o["hoch"] > 3.0:
			continue
		var quer: float = -strecke.seitlich(o["p"], o["i"], o["b"]) / (strecke.bahnen[k.bahn].breite * 0.5)   # wie "_spur": + ist links
		if absf(quer) < 0.95:
			return -0.7 * signf(quer) * (0.4 + koennen * 0.6)
	for f in strecke.flecken:   # Matsch und Eis: auf die andere Seite
		if f["b"] == k.bahn and k.punkt > f["von"] - 16 and k.punkt < f["bis"]:
			return 0.55 * f["seite"] * koennen
	return 0.0
