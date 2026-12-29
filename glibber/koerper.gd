extends RefCounted
# SO BEWEGT SICH EIN GLIBBERLING: laufen, springen, plumpsen, wabbeln.
# Die eigene Figur (und die Computer-Glibberlinge) werden hier berechnet.
# Für die anderen kommen Ort und Tempo übers Netz.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var tempo := 400.0          # wie schnell man läuft
var schwerkraft := 2200.0   # größer = man fällt schneller
var sprung_kraft := 820.0
var doppel_kraft := 700.0   # der zweite Sprung in der Luft
var toaster_kraft := 1180.0
var turbo_dauer := 2.2      # Chili!
var riesen_dauer := 5.0
var schwung_plus := 0.24    # so viel schneller wird man mit vollem Schwung (0.24 = 24 %)
var schwung_dauer := 9.0    # so viele Sekunden ohne Fehler braucht man dafür
var knapp_sterne := 2       # Belohnung, wenn etwas ganz knapp danebengeht
# ================================================================

const HALB := 21.0   # halbe Breite
const HOCH := 40.0

var pos := Vector2.ZERO   # Mitte unten (die "Füße")
var v := Vector2.ZERO
var blick := 1.0
var auf_platte := -1      # auf welcher Platte man steht (-1 = in der Luft)
var doppel_frei := true
var sterne := 0
var ding := ""            # die Überraschung, die man gerade hat

var betaeubt := 0.0
var platt := 0.0
var immun := 0.0
var blase := 0.0          # aus dem Wasser gefischt: schwebt kurz in einer Blase
var turbo := 0.0
var riese := 0.0
var klebt := 0.0
var schwung := 0.0        # 0 bis 1: wächst beim Laufen, ein Treffer macht ihn kaputt
var zweite_chance := true # einmal darf man dem Löffel entwischen
var im_ziel := false
var raus := false

var ereignisse := []      # was gerade passiert ist, z.B. "sprung" (für Töne und Effekte)
var _sicher := Vector2.ZERO
var _sprung_puffer := 0.0
var _kante := 0.0         # kurz nach der Kante darf man noch springen
var _springt := false
var _hat_stern := {}
var _hat_kiste := {}
var _knapp_pause := 0.0
var _knapp_seit := -1.0   # so lange ist die letzte brenzlige Stelle her (-1 = keine)
var _loeffel_nah := false
var _reibung := 1.0
var _keks := {}           # angeknabberte Kekse: Platten-Nummer -> wann berührt


func kasten() -> Rect2:
	return Rect2(pos.x - HALB, pos.y - HOCH, HALB * 2.0, HOCH)


# Jede Runde kann ein Motto haben (siehe strecke.gd)
func stelle_ein(motto: String) -> void:
	match motto:
		"mond":
			schwerkraft *= 0.55
			sprung_kraft *= 0.84
			doppel_kraft *= 0.84
			toaster_kraft *= 0.84
		"butter":
			_reibung = 0.3
		"turbo":
			tempo *= 1.18


# 0 = ganz, bis 1 = zerbröselt
func keks_kaputt(nr: int, zeit: float) -> float:
	if not _keks.has(nr):
		return 0.0
	var seit: float = zeit - _keks[nr]
	if seit > 3.2:
		_keks.erase(nr)
		return 0.0
	return clampf(seit / 0.6, 0.0, 1.0)


# eingabe: {"richtung": -1..1, "sprung": gerade gedrückt?, "haelt": noch gedrückt?}
func schritt(delta: float, eingabe: Dictionary, strecke, zeit: float) -> void:
	ereignisse.clear()
	if raus:
		return
	for name in ["betaeubt", "platt", "immun", "turbo", "riese", "klebt"]:
		set(name, maxf(get(name) - delta, 0.0))
	if blase > 0.0:
		blase -= delta
		pos = pos.lerp(_sicher + Vector2(0, -70), 1.0 - exp(-7.0 * delta))
		v = Vector2.ZERO
		if blase <= 0.0:
			immun = 1.5
			ereignisse.append("plopp")
		return

	var richtung := clampf(eingabe.get("richtung", 0.0), -1.0, 1.0)
	if im_ziel or betaeubt > 0.0:
		richtung = 0.0
	if absf(richtung) > 0.1:
		blick = signf(richtung)

	# Fährt die Platte, fährt man mit
	if auf_platte >= 0 and strecke.platten[auf_platte]["art"] == "fahr":
		pos += strecke.platte(auf_platte, zeit).position - strecke.platte(auf_platte, zeit - delta).position

	if absf(v.x) > tempo * 0.7 and klebt <= 0.0:
		schwung = minf(schwung + delta / schwung_dauer, 1.0)
	elif auf_platte >= 0:
		schwung = maxf(schwung - delta * 0.5, 0.0)
	var hoechst := tempo * (1.6 if turbo > 0.0 else 1.0 + schwung_plus * schwung) * (0.35 if klebt > 0.0 else 1.0)
	var zug := 3200.0 * _reibung if auf_platte >= 0 else 2300.0
	if betaeubt <= 0.0:
		v.x = move_toward(v.x, richtung * hoechst, zug * delta)

	# Springen (mit etwas Nachsicht, damit es sich gut anfühlt)
	_sprung_puffer = maxf(_sprung_puffer - delta, 0.0)
	_kante = 0.1 if auf_platte >= 0 else maxf(_kante - delta, 0.0)
	if eingabe.get("sprung", false) and betaeubt <= 0.0 and not im_ziel:
		_sprung_puffer = 0.12
	if _sprung_puffer > 0.0:
		if _kante > 0.0:
			_huepfe(sprung_kraft, "sprung")
			_springt = true
		elif doppel_frei:
			_huepfe(doppel_kraft, "doppel")
			doppel_frei = false
			_springt = false
	if _springt and v.y < -330.0 and not eingabe.get("haelt", false):
		v.y = -330.0   # kurz getippt = kleiner Hüpfer
		_springt = false

	_bewege(delta, strecke, zeit)
	_sammle(strecke)
	if im_ziel:
		return
	if pos.y > strecke.WASSER_Y + 40.0:
		_in_die_blase(strecke, zeit)
		ereignisse.append("platsch")
		return
	if immun <= 0.0 and riese <= 0.0:
		var autsch: String = strecke.gefahr_bei(kasten(), zeit)
		if not autsch.is_empty():
			v = Vector2(-280.0, -430.0)
			auf_platte = -1
			betaeubt = 0.45
			immun = 1.6
			schwung = 0.0
			_knapp_seit = -1.0
			ereignisse.append("autsch")
	_pruefe_knapp(delta, strecke, zeit)
	if pos.x >= strecke.ziel_x:
		im_ziel = true
		ereignisse.append("ziel")
	elif pos.x < strecke.loeffel_x(zeit):
		if zweite_chance:   # Glück gehabt: der Löffel erwischt nur ein paar Sterne
			zweite_chance = false
			sterne -= int(sterne / 2.0)
			_sicher = pos
			_in_die_blase(strecke, zeit)
			ereignisse.append("entwischt")
		else:
			raus = true
			ereignisse.append("raus")


func _in_die_blase(strecke, zeit: float) -> void:
	blase = 1.0
	schwung = 0.0
	_knapp_seit = -1.0
	_loeffel_nah = false
	_sicher = strecke.rettung(_sicher, zeit)   # nie direkt vor dem Löffel absetzen


# Ging etwas Gemeines um Haaresbreite daneben? Dann gibt es eine Belohnung.
func _pruefe_knapp(delta: float, strecke, zeit: float) -> void:
	_knapp_pause = maxf(_knapp_pause - delta, 0.0)
	if immun > 0.0 or riese > 0.0 or betaeubt > 0.0:
		_loeffel_nah = false
		return
	if _knapp_seit >= 0.0:
		_knapp_seit += delta
		if _knapp_seit > 0.3:   # noch immer nichts passiert: geschafft!
			war_knapp()
	elif _knapp_pause <= 0.0 and absf(v.x) > tempo * 0.5 and not strecke.gefahr_bei(kasten().grow(20.0), zeit).is_empty():
		_knapp_seit = 0.0
	var abstand: float = pos.x - strecke.loeffel_x(zeit)
	if abstand < 130.0:
		_loeffel_nah = true
	elif _loeffel_nah and abstand > 260.0:   # dem Löffel davongelaufen
		_loeffel_nah = false
		war_knapp()


func war_knapp() -> void:
	_knapp_seit = -1.0
	_knapp_pause = 2.0
	sterne += knapp_sterne
	schwung = minf(schwung + 0.2, 1.0)
	ereignisse.append("knapp")


func _huepfe(kraft: float, wie: String) -> void:
	v.y = -kraft
	auf_platte = -1
	_kante = 0.0
	_sprung_puffer = 0.0
	ereignisse.append(wie)


func _bewege(delta: float, strecke, zeit: float) -> void:
	var nahe: Array = strecke.nahe_platten(pos.x)
	# Zur Seite: an hohen Stufen bleibt man hängen
	pos.x += v.x * delta
	for nr in nahe:
		if strecke.platten[nr]["art"] != "boden":
			continue
		var r: Rect2 = strecke.platten[nr]["r"]
		if pos.y > r.position.y + 2.0 and pos.y - HOCH < r.end.y and pos.x + HALB > r.position.x and pos.x - HALB < r.end.x:
			if pos.y - r.position.y < 14.0 and v.y >= 0.0:
				pos.y = r.position.y   # winzige Kante: einfach hochrutschen
			elif pos.x < r.get_center().x:
				pos.x = r.position.x - HALB
				v.x = minf(v.x, 0.0)
			else:
				pos.x = r.end.x + HALB
				v.x = maxf(v.x, 0.0)
	pos.x = maxf(pos.x, -850.0)

	# Nach unten: auf Platten landet man nur von oben
	var alt_y := pos.y
	var war_in_luft := auf_platte < 0
	var fall := v.y
	v.y = minf(v.y + schwerkraft * delta, 1100.0)
	pos.y += v.y * delta
	auf_platte = -1
	if v.y >= 0.0:
		for nr in nahe:
			var r: Rect2 = strecke.platte(nr, zeit)
			if pos.x + HALB * 0.8 < r.position.x or pos.x - HALB * 0.8 > r.end.x:
				continue
			if alt_y > r.position.y + 9.0 or pos.y < r.position.y:
				continue
			if strecke.platten[nr]["art"] == "keks":
				if keks_kaputt(nr, zeit) >= 1.0:
					continue
				if not _keks.has(nr):
					_keks[nr] = zeit
					ereignisse.append("knusper")
			pos.y = r.position.y
			v.y = 0.0
			auf_platte = nr
			doppel_frei = true
			_springt = false
			if strecke.platten[nr]["art"] in ["boden", "brett"]:
				_sicher = Vector2(clampf(pos.x, r.position.x + 45.0, maxf(r.end.x - 60.0, r.position.x + 45.0)), r.position.y)
			if war_in_luft and fall > 250.0:
				ereignisse.append("landung")
			break
	# Toaster!
	for f: Vector2 in strecke.federn:
		if v.y >= 0.0 and absf(pos.x - f.x) < 48.0 and absf(pos.y - f.y) < 30.0 and not im_ziel:
			_huepfe(toaster_kraft, "toaster")
			doppel_frei = true
			_springt = false


func _sammle(strecke) -> void:
	var mitte := pos + Vector2(0, -HOCH / 2.0)
	for i in strecke.sterne.size():
		var s: Vector2 = strecke.sterne[i]
		if s.x < pos.x - 60.0 or _hat_stern.has(i):
			continue
		if s.x > pos.x + 60.0:
			break
		if s.distance_to(mitte) < 46.0:
			_hat_stern[i] = true
			sterne += 1
			ereignisse.append("stern")
	for i in strecke.kisten.size():
		if not _hat_kiste.has(i) and strecke.kisten[i].distance_to(mitte) < 58.0:
			_hat_kiste[i] = true
			ereignisse.append("kiste")


func hat_stern(i: int) -> bool:
	return _hat_stern.has(i)


func hat_kiste(i: int) -> bool:
	return _hat_kiste.has(i)


# Jemand ist einem auf den Kopf gehüpft
func wird_platt() -> bool:
	if immun > 0.0 or riese > 0.0 or blase > 0.0 or im_ziel or raus:
		return false
	platt = 1.1
	betaeubt = 0.6
	immun = 2.2
	schwung = 0.0
	v = Vector2(0, maxf(v.y, 0.0))
	return true
