extends RefCounted
# DIE RENNSTRECKEN (ohne Grafik, nur wo die Straße ist). Wie sie aussehen, steht in welt.gd.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
# Jede Strecke ist eine Reihe von Punkten auf einem Blatt, das 1280 breit und 720 hoch ist.
# Sie werden der Reihe nach rund verbunden, der letzte wieder mit dem ersten.
# Der erste Punkt ist Start und Ziel, gefahren wird Richtung zweiter Punkt.
# "felder" = Turbo-Felder und "kisten" = Überraschungen: wie weit um die Runde (0 bis 1).
const STRECKEN := [
	{
		"name": "Wiesenring", "aussehen": "wiese",   # unsere allererste Strecke!
		"punkte": [Vector2(420, 610), Vector2(720, 612), Vector2(1000, 610), Vector2(1140, 520), Vector2(1160, 350), Vector2(1130, 180),
			Vector2(1000, 100), Vector2(820, 120), Vector2(720, 240), Vector2(640, 310), Vector2(560, 240), Vector2(460, 120),
			Vector2(270, 100), Vector2(130, 210), Vector2(115, 370), Vector2(180, 560)],
		"felder": [0.13, 0.62], "kisten": [0.2, 0.52, 0.85],
	},
	{
		"name": "Sonnenbucht", "aussehen": "strand",
		"punkte": [Vector2(300, 620), Vector2(560, 640), Vector2(760, 560), Vector2(900, 620), Vector2(1100, 610), Vector2(1190, 480),
			Vector2(1100, 360), Vector2(920, 380), Vector2(800, 280), Vector2(930, 180), Vector2(860, 80), Vector2(660, 90),
			Vector2(560, 220), Vector2(560, 380), Vector2(420, 440), Vector2(320, 330), Vector2(330, 180), Vector2(200, 100),
			Vector2(100, 210), Vector2(90, 420), Vector2(140, 580)],
		"felder": [0.05, 0.45, 0.78], "kisten": [0.14, 0.38, 0.66, 0.92],
	},
	{
		"name": "Winternacht", "aussehen": "winter",
		"punkte": [Vector2(640, 630), Vector2(900, 630), Vector2(1120, 600), Vector2(1180, 440), Vector2(1040, 340), Vector2(880, 420),
			Vector2(720, 460), Vector2(620, 350), Vector2(760, 240), Vector2(980, 210), Vector2(1080, 110), Vector2(900, 60),
			Vector2(600, 90), Vector2(400, 70), Vector2(210, 100), Vector2(120, 230), Vector2(220, 340), Vector2(390, 330),
			Vector2(430, 450), Vector2(270, 480), Vector2(170, 570), Vector2(300, 640)],
		"felder": [0.08, 0.5, 0.88], "kisten": [0.18, 0.42, 0.68, 0.95],
	},
]
var massstab := 3.4        # wie groß die ganze Welt ist
var breite := 210.0        # Straßenbreite
var rand := 170.0          # so weit neben der Straße steht die Bande
# ================================================================

const SCHRITT := 24.0      # Abstand der Messpunkte auf der Mittellinie

var nr := 0
var name := ""
var aussehen := ""
var glatt := 1.0           # 1 = normal, kleiner = rutschig
var mitte := PackedVector2Array()       # Messpunkte auf der Straßenmitte
var richtung := PackedVector2Array()    # wohin die Straße dort zeigt
var kurve := PackedFloat32Array()       # wie eng die Kurve dort ist (0 = gerade)
var laenge := 0.0
var groesse := Vector2.ZERO
var felder := []           # Turbo-Felder: {"p", "winkel"}
var kisten := []           # Überraschungen: Vector2


func _init(neue_nr: int) -> void:
	nr = posmod(neue_nr, STRECKEN.size())
	var d: Dictionary = STRECKEN[nr]
	name = d["name"]
	aussehen = d["aussehen"]
	glatt = 0.8 if aussehen == "winter" else 1.0
	groesse = Vector2(1280, 720) * massstab
	_baue_mittellinie(d["punkte"])
	for t in d["felder"]:
		var i := int(t * mitte.size())
		felder.append({"p": mitte[i], "winkel": richtung[i].angle()})
	for t in d["kisten"]:
		var i := int(t * mitte.size())
		for k in 4:
			kisten.append(mitte[i] + richtung[i].orthogonal() * (k - 1.5) * breite * 0.21)


# Runde Kurven durch die Punkte, danach in gleichmäßige Schritte geteilt
func _baue_mittellinie(punkte: Array) -> void:
	var fein := PackedVector2Array()
	var n := punkte.size()
	for i in n:
		for k in 20:
			fein.append(Vector2(punkte[i]).cubic_interpolate(punkte[(i + 1) % n], punkte[posmod(i - 1, n)], punkte[(i + 2) % n], k / 20.0) * massstab)
	fein.append(fein[0])
	var ganz := 0.0
	for i in fein.size() - 1:
		ganz += fein[i].distance_to(fein[i + 1])
	var anzahl := int(ganz / SCHRITT)
	laenge = ganz
	var schritt := ganz / anzahl
	var weg := 0.0
	var naechster := 0.0
	for i in fein.size() - 1:
		var stueck := fein[i].distance_to(fein[i + 1])
		while naechster <= weg + stueck and mitte.size() < anzahl:
			mitte.append(fein[i].lerp(fein[i + 1], (naechster - weg) / maxf(stueck, 0.001)))
			naechster += schritt
		weg += stueck
	for i in anzahl:
		richtung.append((mitte[(i + 1) % anzahl] - mitte[posmod(i - 1, anzahl)]).normalized())
	for i in anzahl:
		kurve.append(richtung[posmod(i - 2, anzahl)].angle_to(richtung[(i + 2) % anzahl]))


# Der nächste Messpunkt. Gesucht wird nur in der Nähe von "ab" (ab = -1: überall).
# So kann man nicht quer über die Wiese abkürzen.
func naechster_punkt(ort: Vector2, ab := -1) -> int:
	var n := mitte.size()
	var bester := 0
	var kleinster := INF
	if ab < 0:
		for i in n:
			var d := ort.distance_squared_to(mitte[i])
			if d < kleinster:
				kleinster = d
				bester = i
		return bester
	for k in range(-14, 15):
		var i := posmod(ab + k, n)
		var d := ort.distance_squared_to(mitte[i])
		if d < kleinster:
			kleinster = d
			bester = i
	return bester


# Wie weit neben der Mitte (negativ = links)
func seitlich(ort: Vector2, i: int) -> float:
	return -richtung[i].orthogonal().dot(ort - mitte[i])


# Startplatz Nummer 0, 1, 2 ...: immer zwei nebeneinander, hinter der Linie
func startplatz(platz: int) -> Dictionary:
	var zurueck := 90.0 + int(platz / 2.0) * 95.0 + (platz % 2) * 40.0
	var i := posmod(-int(zurueck / laenge * mitte.size()), mitte.size())
	return {"p": mitte[i] + richtung[i].orthogonal() * (44.0 if platz % 2 == 0 else -44.0), "winkel": richtung[i].angle(), "index": i, "weg": -zurueck}
