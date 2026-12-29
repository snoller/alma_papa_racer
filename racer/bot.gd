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


# vorsprung: wie weit er vor (+) oder hinter (-) dem besten Menschen ist
func denke(k, strecke, delta: float, vorsprung: float) -> Dictionary:
	_spur_uhr -= delta
	if _spur_uhr <= 0.0:
		_spur_uhr = randf_range(1.5, 4.0)
		_spur = randf_range(-0.55, 0.55)
		if randf() < (1.0 - koennen) * 0.3:   # kurz nicht aufgepasst
			_schlaeft = randf_range(0.2, 0.5)
	_schlaeft -= delta
	var n: int = strecke.mitte.size()
	var schnell: float = k.tempo()
	var voraus := int(4.0 + schnell / 62.0)
	var i: int = (k.punkt + voraus) % n
	var ziel: Vector2 = strecke.mitte[i] + strecke.richtung[i].orthogonal() * _spur * strecke.breite * 0.5
	var fehler := Vector2.from_angle(k.winkel).angle_to(ziel - k.pos)
	# Wie eng wird es gleich? Danach richtet sich das Tempo
	var eng := 0.0
	for s in range(2, 14 + int(schnell / 60.0), 2):
		eng = maxf(eng, absf(strecke.kurve[(k.punkt + s) % n]))
	var wunsch: float = k.hoechst * clampf(1.22 - eng * (2.1 - 0.75 * koennen), 0.42, 1.0) * (0.86 + 0.14 * koennen)
	# Damit es spannend bleibt: Wer weit vorne ist, trödelt, wer hinten ist, gibt alles
	wunsch *= clampf(1.0 - vorsprung / 9000.0, 0.9, 1.07)
	var e := {"lenk": clampf(fehler * 2.6, -1.0, 1.0), "gas": schnell < wunsch, "bremse": schnell > wunsch * 1.16}
	if _schlaeft > 0.0:
		e["lenk"] *= 0.2
	# Festgefahren? Rückwärts raus
	_haengt = _haengt + delta if absf(schnell) < 40.0 and k.dreht <= 0.0 else maxf(_haengt - delta * 2.0, 0.0)
	if _haengt > 1.2:
		e = {"lenk": -signf(fehler), "gas": false, "bremse": true}
		if _haengt > 2.2:
			_haengt = 0.0
	return e
