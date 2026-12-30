extends RefCounted
# SO FÄHRT EIN AUTO: Gas, Bremse, Lenken, Driften, Turbo.
# Das eigene Auto (und die Computer-Autos) werden hier berechnet. Für die anderen kommen Ort und Tempo übers Netz.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var hoechst := 640.0          # Höchstgeschwindigkeit
var beschleunigung := 430.0
var bremskraft := 950.0
var rollen := 200.0           # wie schnell es ohne Gas ausrollt
var lenkung := 2.35           # wie schnell es um die Kurve kommt
var gras_tempo := 0.52        # neben der Straße: nur noch gut halb so schnell
var haftung := 9.0            # klebt das Auto auf der Straße? kleiner = rutschiger
var drift_haftung := 2.6      # beim Driften (Bremse + Lenken)
var turbo_schub := 1.42       # so viel schneller mit Turbo
var turbo_dauer := 1.7
var drift_turbo := 0.9        # Belohnung für einen langen Drift
var sprung_kraft := 8.2       # wie hoch man von einer Rampe fliegt
var fall := 19.0              # wie schnell es wieder nach unten geht
var berg := 520.0             # wie sehr es bergauf bremst und bergab schiebt
# Was die Untergründe machen: [Höchsttempo, Haftung]
var boeden := {"": [1.0, 1.0], "matsch": [0.56, 0.8], "sand": [0.60, 0.9], "eis": [1.0, 0.22], "butter": [0.92, 0.30], "pfuetze": [0.78, 0.6]}
# ================================================================

const RADIUS := 34.0          # so groß ist das Auto beim Rempeln

var pos := Vector2.ZERO
var winkel := 0.0
var v := Vector2.ZERO
var lenk := 0.0               # -1 bis 1, folgt der Eingabe weich
var gas := false
var ding := ""                # die Überraschung, die man gerade hat

var turbo := 0.0
var dreht := 0.0              # schleudert (Ölfleck oder Wasserball)
var schutz := 0.0
var driftet := false
var drift_zeit := 0.0
var auf_gras := false
var punkt := 0                # nächster Messpunkt der Strecke
var bahn := 0                 # 0 = Hauptweg, sonst der Ast einer Weggabelung
var hoch := 0.0               # wie hoch das Auto ist (Meter)
var luft := 0.0               # wie hoch über der Straße
var steigt := 0.0
var flugzeit := 0.0
var stuerzt := 0.0            # fällt gerade von der Strecke
var boden := ""               # worauf es fährt, z.B. "matsch"
var tempo_klasse := 1.0
var uhr := 0.0                # die Rennuhr
var weg := 0.0                # gefahrene Strecke ab der Startlinie, zählt über die Runden weiter
var weiteste := 0             # wie viele Runden schon geschafft sind
var runden_start := 0.0
var beste_runde := INF
var fertig := false
var falsch_herum := 0.0

var ereignisse := []          # was gerade passiert ist, z.B. "turbo" (für Töne und Effekte)
var _hat_kiste := {}          # Kiste -> wann sie wieder da ist
var _feld_pause := 0.0


func setze(platz: Dictionary) -> void:
	pos = platz["p"]
	winkel = platz["winkel"]
	punkt = platz["index"]
	weg = platz["weg"]


# Schnellere Klasse: alles etwas flotter
func setze_klasse(faktor: float) -> void:
	tempo_klasse = faktor
	hoechst *= faktor
	beschleunigung *= faktor
	lenkung *= lerpf(1.0, faktor, 0.7)


func tempo() -> float:
	return v.dot(Vector2.from_angle(winkel))


# eingabe: {"lenk": -1..1, "gas": bool, "bremse": bool}
func schritt(delta: float, eingabe: Dictionary, strecke, zeit: float, runden: int) -> void:
	ereignisse.clear()
	uhr = zeit
	turbo = maxf(turbo - delta, 0.0)
	schutz = maxf(schutz - delta, 0.0)
	dreht = maxf(dreht - delta, 0.0)
	_feld_pause = maxf(_feld_pause - delta, 0.0)
	if stuerzt > 0.0:
		_stuerze(delta, strecke)
		return
	gas = eingabe.get("gas", false) or turbo > 0.0
	var bremse: bool = eingabe.get("bremse", false)
	lenk = move_toward(lenk, clampf(eingabe.get("lenk", 0.0), -1.0, 1.0), delta * 7.0)
	if fertig:   # nach dem Ziel gemütlich ausrollen
		gas = false
		bremse = false
		var ziel: Vector2i = strecke.voraus(bahn, punkt, 8, 0)
		lenk = clampf(Vector2.from_angle(winkel).angle_to(strecke.bahnen[ziel.x].mitte[ziel.y] - pos) * 2.0, -1.0, 1.0)
	if dreht > 0.0:
		gas = false
		bremse = false
		lenk = 0.0

	var vorne := Vector2.from_angle(winkel)
	var schnell := v.dot(vorne)
	var seite := v - vorne * schnell
	var fliegt := luft > 0.05
	var art: Array = boeden.get(boden, boeden[""]) if not fliegt else boeden[""]

	# Driften: bei Tempo bremsen und lenken
	var will_driften: bool = bremse and absf(lenk) > 0.35 and schnell > hoechst * 0.45 and not auf_gras
	if will_driften and not driftet:
		driftet = true
		drift_zeit = 0.0
		ereignisse.append("drift")
	elif driftet and not will_driften:
		driftet = false
		if drift_zeit > 0.75 and dreht <= 0.0:
			turbo = maxf(turbo, drift_turbo * clampf(drift_zeit / 1.5, 0.6, 1.4))
			ereignisse.append("driftturbo")
	if driftet:
		drift_zeit += delta

	# Schneller und langsamer werden
	var grenze := hoechst * (turbo_schub if turbo > 0.0 else 1.0)
	if auf_gras and turbo <= 0.0 and not fliegt:
		grenze *= gras_tempo
	if turbo <= 0.0:
		grenze *= art[0]
	if driftet:
		grenze *= 0.93
		schnell = move_toward(schnell, grenze, beschleunigung * 0.4 * delta)
	elif bremse:
		schnell = move_toward(schnell, -hoechst * 0.3, (bremskraft if schnell > 0.0 else beschleunigung * 0.7) * delta)
	elif gas and schnell < grenze:
		var zug := beschleunigung * (2.6 if turbo > 0.0 else 1.0) * (1.25 - 0.6 * clampf(schnell / hoechst, 0.0, 1.0))
		schnell = minf(schnell + zug * delta, grenze)
	elif not gas:
		schnell = move_toward(schnell, 0.0, rollen * (2.4 if dreht > 0.0 else 1.0) * delta)
	if schnell > grenze:
		schnell = move_toward(schnell, grenze, bremskraft * 0.9 * delta)

	if not fliegt and absf(schnell) > 60.0:   # bergauf schwerer, bergab leichter
		schnell -= strecke.steigung(bahn, punkt) * berg * delta * signf(schnell)
	# Lenken geht nur, wenn das Auto rollt
	var kraft := clampf(schnell / 190.0, -1.0, 1.0) * (1.0 - 0.22 * clampf(schnell / hoechst, 0.0, 1.0))
	winkel += lenk * lenkung * kraft * (1.4 if driftet else 1.0) * (0.45 if fliegt else 1.0) * delta
	var klebt: float = (drift_haftung if driftet else haftung) * strecke.glatt * art[1] * (0.25 if fliegt else 1.0)
	seite *= exp(-klebt * delta)
	# Die Vorwärtsbewegung dreht sich nicht sofort mit: Das gibt den Schwung nach außen
	v = vorne * schnell + seite
	pos += v * delta

	_wo_bin_ich(strecke, zeit, delta, runden)
	_springe(strecke, delta, schnell)
	_felder_und_kisten(strecke, zeit)


func _wo_bin_ich(strecke, zeit: float, delta: float, runden: int) -> void:
	var hier_bin: Vector2i = strecke.finde(pos, bahn, punkt)
	bahn = hier_bin.x
	punkt = hier_bin.y
	var b = strecke.bahnen[bahn]
	var quer: float = strecke.seitlich(pos, punkt, bahn)
	auf_gras = absf(quer) > b.breite / 2.0 + 14.0
	boden = strecke.untergrund(quer, bahn, punkt)
	var bande: float = b.breite / 2.0 + strecke.rand
	if absf(quer) > bande:
		if strecke.abgrund:   # hier ist nichts mehr!
			if luft < 0.4 and not fertig:
				stuerzt = 1.5
				driftet = false
				ereignisse.append("sturz")
		else:   # Die Bande schiebt einen zurück und bremst
			var nach_innen: Vector2 = b.richtung[punkt].orthogonal() * signf(quer)
			pos += nach_innen * (absf(quer) - bande)
			var hinein: float = -v.dot(nach_innen)
			if hinein > 0.0:
				v += nach_innen * hinein * 1.35
				v *= 0.72
				if hinein > 90.0:
					ereignisse.append("bande")
	# Wie weit bin ich in der Runde? (zählt immer weiter, auch über die Startlinie)
	var hier: float = strecke.fortschritt(pos, bahn, punkt)
	var sprung: float = fposmod(hier - weg + strecke.laenge / 2.0, strecke.laenge) - strecke.laenge / 2.0
	weg += sprung
	falsch_herum = falsch_herum + delta if v.length() > 60.0 and v.dot(b.richtung[punkt]) < 0.0 else 0.0
	var geschafft := int(floor(weg / strecke.laenge))
	if geschafft > weiteste and not fertig:
		weiteste = geschafft
		beste_runde = minf(beste_runde, zeit - runden_start)
		runden_start = zeit
		if weiteste >= runden:
			fertig = true
			ereignisse.append("ziel")
		else:
			ereignisse.append("letzte" if weiteste == runden - 1 else "runde")


# Rampen, Fliegen und Landen. Auf der Straße klebt das Auto am Boden
func _springe(strecke, delta: float, schnell: float) -> void:
	var strasse: float = strecke.hoehe_bei(pos, bahn, punkt)
	if luft <= 0.0:
		for r in strecke.rampen:
			if r["b"] == bahn and absi(punkt - r["i"]) <= 2 and pos.distance_squared_to(r["p"]) < 78.0 * 78.0 and schnell > hoechst * 0.35:
				steigt = sprung_kraft * clampf(schnell / (640.0 * tempo_klasse), 0.6, 1.35)
				luft = 0.06
				flugzeit = 0.0
				hoch = strasse + 0.75
				ereignisse.append("sprung")
				return
		hoch = strasse
		return
	flugzeit += delta
	steigt -= fall * strecke.schwer * delta
	hoch += steigt * delta
	luft = hoch - strasse
	if luft <= 0.0:
		luft = 0.0
		hoch = strasse
		steigt = 0.0
		ereignisse.append("landung")
		if flugzeit > 0.45 and not auf_gras and dreht <= 0.0:   # saubere Landung: ein kleiner Schubs
			turbo = maxf(turbo, 0.55)


# Von der Strecke gefallen: kurz stürzen, dann hebt einen der Kran zurück auf die Straße
func _stuerze(delta: float, strecke) -> void:
	stuerzt = maxf(stuerzt - delta, 0.0)
	steigt = 0.0
	if stuerzt > 0.7:
		hoch -= (1.6 - stuerzt) * 26.0 * delta
		pos += v * delta * 0.6
		v *= exp(-2.0 * delta)
		return
	var b = strecke.bahnen[bahn]
	pos = b.mitte[punkt]
	winkel = b.richtung[punkt].angle()
	v = Vector2.ZERO
	luft = 0.0
	hoch = strecke.hoehe_bei(pos, bahn, punkt) + stuerzt * 5.0
	turbo = 0.0
	if stuerzt <= 0.0:
		schutz = 2.6
		auf_gras = false
		ereignisse.append("gerettet")


func _felder_und_kisten(strecke, zeit: float) -> void:
	if luft > 1.2 or stuerzt > 0.0:
		return
	for f in strecke.felder:
		if _feld_pause <= 0.0 and pos.distance_squared_to(f["p"]) < 95.0 * 95.0 and absf(f["h"] - hoch) < 3.0 and dreht <= 0.0:
			_feld_pause = 1.0
			gib_turbo(1.1)
	for i in strecke.kisten.size():
		if ding.is_empty() and pos.distance_squared_to(strecke.kisten[i]) < 46.0 * 46.0 and absf(strecke.kisten_hoch[i] - hoch) < 3.0 and zeit > _hat_kiste.get(i, 0.0) and not fertig:
			_hat_kiste[i] = zeit + 4.0
			ereignisse.append("kiste")


func kiste_weg(i: int, zeit: float) -> bool:
	return zeit < _hat_kiste.get(i, 0.0)


func gib_turbo(dauer: float) -> void:
	turbo = maxf(turbo, dauer)
	ereignisse.append("turbo")


# Ölfleck oder Wasserball. true = es hat gewirkt
func schleudere() -> bool:
	if schutz > 0.0 or dreht > 0.0 or fertig or luft > 1.0 or stuerzt > 0.0:
		return false
	dreht = 1.15
	turbo = 0.0
	driftet = false
	v *= 0.55
	schutz = 2.6   # danach kurz sicher
	return true


# Ein anderes Auto berührt mich: auseinander und ein bisschen Schwung tauschen. true = es hat gekracht
func remple(anderer: Vector2, sein_v: Vector2) -> bool:
	var ab := pos - anderer
	var d := ab.length()
	if d > RADIUS * 2.0 or d < 0.01:
		return false
	var n := ab / d
	pos += n * (RADIUS * 2.0 - d) * 0.6
	var auf := (v - sein_v).dot(n)
	if auf < 0.0:
		v -= n * auf * (0.75 if v.length() > 160.0 else 0.2)   # wer noch steht, wird nicht weggeschoben
	return auf < -70.0


# Kuh, Geist oder Feuerball im Weg? true = getroffen
func pruefe_gefahren(strecke, zeit: float) -> bool:
	for g in strecke.gefahren:
		if g["art"] != "taxi" and (g["b"] != bahn or absi(g["i"] - punkt) > 8):
			continue
		var o: Dictionary = strecke.gefahr_ort(g, zeit)
		if o["b"] == bahn and o["hoch"] < 1.5 + luft and luft < 1.5 and pos.distance_squared_to(o["p"]) < 54.0 * 54.0 and schleudere():
			v = v.limit_length(hoechst * 0.3)
			pos += (pos - o["p"]).normalized() * 14.0
			return true
	return false
