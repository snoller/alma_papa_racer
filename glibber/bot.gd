extends RefCounted
# EIN COMPUTER-GLIBBERLING. Er drückt dieselben "Knöpfe" wie du: links, rechts, springen.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var koennen := 0.8   # 0 = tollpatschig, 1 = Profi (wird beim Start gewürfelt)
# ================================================================

var _ziel := -1        # auf welche Platte er springen will
var _pause := 0.0
var _haelt := 0.0
var _traeumt := 0.0
var _patzer := false   # dieser Sprung geht daneben


func denke(k, strecke, zeit: float, delta: float) -> Dictionary:
	_pause = maxf(_pause - delta, 0.0)
	_haelt = maxf(_haelt - delta, 0.0)
	_traeumt = maxf(_traeumt - delta, 0.0)
	var e := {"richtung": 0.68 + 0.32 * koennen, "sprung": false, "haelt": _haelt > 0.0}
	if k.auf_platte >= 0:
		_am_boden(k, strecke, zeit, delta, e)
	else:
		_in_der_luft(k, strecke, zeit, e)
	return e


func _springe(e: Dictionary, lange: float) -> void:
	if _pause <= 0.0:
		e["sprung"] = true
		e["haelt"] = true
		_haelt = lange
		_pause = 0.18


# Die nächste Platte rechts von einer Stelle (bei mehreren die erreichbarste)
func _naechste_platte(k, strecke, zeit: float, ab_x: float) -> int:
	var beste := -1
	var bester_x := INF
	for zelle in [0.0, 400.0]:
		for nr in strecke.nahe_platten(ab_x + zelle):
			if nr == k.auf_platte or k.keks_kaputt(nr, zeit) >= 0.5:
				continue
			var r: Rect2 = strecke.platte(nr, zeit)
			if r.position.x >= ab_x - 8.0 and r.position.x < bester_x and r.position.y > k.pos.y - 245.0:
				beste = nr
				bester_x = r.position.x
	return beste


func _am_boden(k, strecke, zeit: float, delta: float, e: Dictionary) -> void:
	if _traeumt > 0.0:   # auch Computer passen mal nicht auf
		e["richtung"] = 0.0
		return
	if randf() < (1.0 - koennen) * 0.25 * delta:
		_traeumt = randf_range(0.2, 0.6)
	_ziel = -1
	var hier: Rect2 = strecke.platte(k.auf_platte, zeit)
	# Gemeines voraus?
	for g in strecke.gefahren:
		if absf(g["y"] - k.pos.y) > 30.0:
			continue
		var gx: float = strecke.tomate_x(g, zeit) if g["art"] == "tomate" else g["x"]
		var nah: float = gx - k.pos.x
		var ab := 150.0 if g["art"] == "tomate" else (125.0 if g["art"] == "herd" else 95.0)
		if nah > 0.0 and nah < ab:
			if g["art"] == "tomate" or strecke.ausschlag(g, zeit + 0.25) > 0.0 or strecke.ausschlag(g, zeit + 0.5) > 0.0:
				_springe(e, 0.35)
				return
	var bis_kante: float = hier.end.x - k.pos.x
	var naechste := _naechste_platte(k, strecke, zeit, hier.end.x)
	if naechste < 0:
		return
	var n: Rect2 = strecke.platte(naechste, zeit)
	var luecke := n.position.x - hier.end.x
	if luecke < 10.0:
		if n.position.y < k.pos.y - 14.0 and bis_kante < 75.0:   # hohe Stufe
			_ziel = naechste
			_springe(e, 0.4)
		return
	if bis_kante < 24.0 + 30.0 * koennen:
		if luecke < 300.0:
			_ziel = naechste
			_patzer = randf() < (1.0 - koennen) * 0.12
			_springe(e, 0.03 if _patzer else 0.4 if luecke > 90.0 or n.position.y < k.pos.y - 40.0 else 0.12)
		elif strecke.platten[k.auf_platte]["art"] != "keks":
			e["richtung"] = -0.3 if bis_kante < 15.0 else 0.0   # warten, bis die Platte kommt


func _in_der_luft(k, strecke, zeit: float, e: Dictionary) -> void:
	if _ziel < 0:
		# ohne Plan in der Luft (z.B. nach dem Toaster): nach rechts, und notfalls Doppelsprung
		if k.v.y > 250.0 and k.doppel_frei and not _etwas_drunter(k, strecke, zeit):
			_ziel = _naechste_platte(k, strecke, zeit, k.pos.x)
			_springe(e, 0.3)
		return
	var z: Rect2 = strecke.platte(_ziel, zeit)
	if k.pos.x > z.end.x + 12.0:   # drüber hinweggeflogen: neuer Plan
		_ziel = -1
		return
	var mitte := z.position.x + minf(z.size.x * 0.5, 90.0)
	var landet: float = k.pos.x + k.v.x * 0.12
	if landet > mitte + 30.0 and z.size.x < 300.0:
		e["richtung"] = -0.6
	elif landet > mitte:
		e["richtung"] = 0.2 if z.size.x < 300.0 else 1.0
	else:
		e["richtung"] = 1.0
	var drueber: bool = k.pos.x > z.position.x - 15.0 and k.pos.x < z.end.x + 15.0
	if k.v.y > 60.0 and k.doppel_frei and not _patzer:
		if not drueber and k.pos.y > z.position.y - 70.0:
			_springe(e, 0.3)


func _etwas_drunter(k, strecke, zeit: float) -> bool:
	for nr in strecke.nahe_platten(k.pos.x):
		var r: Rect2 = strecke.platte(nr, zeit)
		if r.position.y >= k.pos.y - 5.0 and k.pos.x + 60.0 > r.position.x and k.pos.x < r.end.x:
			return true
	return false
