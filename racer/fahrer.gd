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


func tempo() -> float:
	return v.dot(Vector2.from_angle(winkel))


# eingabe: {"lenk": -1..1, "gas": bool, "bremse": bool}
func schritt(delta: float, eingabe: Dictionary, strecke, zeit: float, runden: int) -> void:
	ereignisse.clear()
	turbo = maxf(turbo - delta, 0.0)
	schutz = maxf(schutz - delta, 0.0)
	dreht = maxf(dreht - delta, 0.0)
	_feld_pause = maxf(_feld_pause - delta, 0.0)
	gas = eingabe.get("gas", false) or turbo > 0.0
	var bremse: bool = eingabe.get("bremse", false)
	lenk = move_toward(lenk, clampf(eingabe.get("lenk", 0.0), -1.0, 1.0), delta * 7.0)
	if fertig:   # nach dem Ziel gemütlich ausrollen
		gas = false
		bremse = false
		lenk = clampf(Vector2.from_angle(winkel).angle_to(strecke.mitte[(punkt + 8) % strecke.mitte.size()] - pos) * 2.0, -1.0, 1.0)
	if dreht > 0.0:
		gas = false
		bremse = false
		lenk = 0.0

	var vorne := Vector2.from_angle(winkel)
	var schnell := v.dot(vorne)
	var seite := v - vorne * schnell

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
	if auf_gras and turbo <= 0.0:
		grenze *= gras_tempo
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

	# Lenken geht nur, wenn das Auto rollt
	var kraft := clampf(schnell / 190.0, -1.0, 1.0) * (1.0 - 0.22 * clampf(schnell / hoechst, 0.0, 1.0))
	winkel += lenk * lenkung * kraft * (1.4 if driftet else 1.0) * delta
	var klebt: float = (drift_haftung if driftet else haftung) * strecke.glatt
	seite *= exp(-klebt * delta)
	# Die Vorwärtsbewegung dreht sich nicht sofort mit: Das gibt den Schwung nach außen
	v = vorne * schnell + seite
	pos += v * delta

	_wo_bin_ich(strecke, zeit, delta, runden)
	_felder_und_kisten(strecke, zeit)


func _wo_bin_ich(strecke, zeit: float, delta: float, runden: int) -> void:
	punkt = strecke.naechster_punkt(pos, punkt)
	var quer: float = strecke.seitlich(pos, punkt)
	auf_gras = absf(quer) > strecke.breite / 2.0 + 14.0
	# Die Bande schiebt einen zurück und bremst
	var bande: float = strecke.breite / 2.0 + strecke.rand
	if absf(quer) > bande:
		var nach_innen: Vector2 = strecke.richtung[punkt].orthogonal() * signf(quer)
		pos += nach_innen * (absf(quer) - bande)
		var hinein: float = -v.dot(nach_innen)
		if hinein > 0.0:
			v += nach_innen * hinein * 1.35
			v *= 0.72
			if hinein > 90.0:
				ereignisse.append("bande")
	# Wie weit bin ich in der Runde? (zählt immer weiter, auch über die Startlinie)
	var hier: float = strecke.laenge * punkt / strecke.mitte.size() + strecke.richtung[punkt].dot(pos - strecke.mitte[punkt])
	var sprung: float = fposmod(hier - weg + strecke.laenge / 2.0, strecke.laenge) - strecke.laenge / 2.0
	weg += sprung
	falsch_herum = falsch_herum + delta if v.length() > 60.0 and v.dot(strecke.richtung[punkt]) < 0.0 else 0.0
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


func _felder_und_kisten(strecke, zeit: float) -> void:
	for f in strecke.felder:
		if _feld_pause <= 0.0 and pos.distance_squared_to(f["p"]) < 95.0 * 95.0 and dreht <= 0.0:
			_feld_pause = 1.0
			gib_turbo(1.1)
	for i in strecke.kisten.size():
		if ding.is_empty() and pos.distance_squared_to(strecke.kisten[i]) < 46.0 * 46.0 and zeit > _hat_kiste.get(i, 0.0) and not fertig:
			_hat_kiste[i] = zeit + 4.0
			ereignisse.append("kiste")


func kiste_weg(i: int, zeit: float) -> bool:
	return zeit < _hat_kiste.get(i, 0.0)


func gib_turbo(dauer: float) -> void:
	turbo = maxf(turbo, dauer)
	ereignisse.append("turbo")


# Ölfleck oder Wasserball. true = es hat gewirkt
func schleudere() -> bool:
	if schutz > 0.0 or dreht > 0.0 or fertig:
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
		v -= n * auf * 0.75
	return auf < -70.0
