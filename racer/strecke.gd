extends RefCounted
# DIE RENNSTRECKEN (ohne Grafik, nur wo die Straße ist). Wie sie aussehen, steht in welt.gd.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
# Jede Strecke ist eine Reihe von Punkten auf einem Blatt, das 1280 breit und 720 hoch ist.
# Sie werden der Reihe nach rund verbunden, der letzte wieder mit dem ersten.
# Der erste Punkt ist Start und Ziel, gefahren wird Richtung zweiter Punkt.
# "felder" = Turbo-Felder, "kisten" = Überraschungen, "rampen" = Sprungschanzen: wie weit um die Runde (0 bis 1).
# "huegel": [wie weit um die Runde, Höhe in Metern]. "flecken": [was, von, bis] = Matsch, Sand, Butter, Eis auf der halben Straße.
# "gefahren": [was, wo, wie schnell]. Wie sie sich bewegen, steht unten in gefahr_ort(), wie sie aussehen, in welten.gd.
# "aeste": Weggabelungen. Der zweite Weg läuft von "von" bis "bis" neben dem ersten her, "weit" = Abstand (+ = links), "hoch" = so viel höher.
#   In einem Ast zählen alle Stellen von 0 (Gabelung) bis 1 (wieder zusammen).
# "abgrund": Wer hier von der Straße kommt, fällt hinunter und wird zurückgesetzt.
const STRECKEN := [
	{
		"name": "Wiesenring", "aussehen": "wiese",   # unsere allererste Strecke!
		"punkte": [Vector2(420, 610), Vector2(720, 612), Vector2(1000, 610), Vector2(1140, 520), Vector2(1160, 350), Vector2(1130, 180),
			Vector2(1000, 100), Vector2(820, 120), Vector2(720, 240), Vector2(640, 310), Vector2(560, 240), Vector2(460, 120),
			Vector2(270, 100), Vector2(130, 210), Vector2(115, 370), Vector2(180, 560)],
		"felder": [0.13, 0.62], "kisten": [0.2, 0.52, 0.85],
		"gefahren": [["kuh", 0.40, 0.09]],
	},
	{
		"name": "Sonnenbucht", "aussehen": "strand",
		"punkte": [Vector2(300, 620), Vector2(560, 640), Vector2(760, 560), Vector2(900, 620), Vector2(1100, 610), Vector2(1190, 480),
			Vector2(1100, 360), Vector2(920, 380), Vector2(800, 280), Vector2(930, 180), Vector2(860, 80), Vector2(660, 90),
			Vector2(560, 220), Vector2(560, 380), Vector2(420, 440), Vector2(320, 330), Vector2(330, 180), Vector2(200, 100),
			Vector2(100, 210), Vector2(90, 420), Vector2(140, 580)],
		"felder": [0.05, 0.45, 0.78], "kisten": [0.14, 0.38, 0.66, 0.92],
		"gefahren": [["krabbe", 0.30, 0.16], ["krabbe", 0.72, 0.13]],
	},
	{
		"name": "Winternacht", "aussehen": "winter",
		"punkte": [Vector2(640, 630), Vector2(900, 630), Vector2(1120, 600), Vector2(1180, 440), Vector2(1040, 340), Vector2(880, 420),
			Vector2(720, 460), Vector2(620, 350), Vector2(760, 240), Vector2(980, 210), Vector2(1080, 110), Vector2(900, 60),
			Vector2(600, 90), Vector2(400, 70), Vector2(210, 100), Vector2(120, 230), Vector2(220, 340), Vector2(390, 330),
			Vector2(430, 450), Vector2(270, 480), Vector2(170, 570), Vector2(300, 640)],
		"felder": [0.08, 0.5, 0.88], "kisten": [0.18, 0.42, 0.68, 0.95],
		"glatt": 0.8, "gefahren": [["pinguin", 0.26, 0.2], ["pinguin", 0.56, 0.24]], "flecken": [["eis", 0.47, 0.52]],
	},
	{
		"name": "Zuckertal", "aussehen": "zucker", "massstab": 3.6, "breite": 215.0, "rand": 150.0,   # von oben ein Herz
		"punkte": [Vector2(830, 545), Vector2(970, 440), Vector2(1100, 310), Vector2(1130, 180), Vector2(1030, 85), Vector2(870, 85), Vector2(740, 165),
			Vector2(640, 270), Vector2(540, 165), Vector2(410, 85), Vector2(250, 85), Vector2(150, 180), Vector2(180, 310), Vector2(310, 440),
			Vector2(450, 545), Vector2(570, 640), Vector2(710, 640)],
		"huegel": [[0.10, 0.0], [0.24, 6.0], [0.40, 1.5], [0.50, 0.0], [0.64, 5.0], [0.84, 0.0]],
		"felder": [0.08, 0.56], "kisten": [0.18, 0.44, 0.76], "rampen": [0.72],
		"gefahren": [["gummibaer", 0.34, 0.5], ["gummibaer", 0.36, 0.42]],
		"aeste": [{"von": 0.59, "bis": 0.80, "weit": 300.0, "hoch": 3.5, "rampen": [0.55], "kisten": [0.3]}],
	},
	{
		"name": "Dschungelpfad", "aussehen": "dschungel", "massstab": 3.9, "breite": 195.0, "rand": 110.0,
		"punkte": [Vector2(260, 635), Vector2(480, 645), Vector2(690, 610), Vector2(850, 540), Vector2(1010, 600), Vector2(1150, 550), Vector2(1190, 410),
			Vector2(1060, 330), Vector2(900, 380), Vector2(760, 330), Vector2(800, 210), Vector2(980, 205), Vector2(1130, 125), Vector2(1010, 45),
			Vector2(740, 55), Vector2(590, 150), Vector2(610, 300), Vector2(540, 430), Vector2(390, 440), Vector2(330, 310), Vector2(420, 190),
			Vector2(330, 80), Vector2(160, 90), Vector2(90, 230), Vector2(170, 370), Vector2(110, 520)],
		"huegel": [[0.10, 0.0], [0.22, 4.0], [0.34, 9.0], [0.46, 5.0], [0.58, 10.0], [0.70, 3.0], [0.84, 6.0], [0.93, 0.0]],
		"felder": [0.06, 0.52], "kisten": [0.12, 0.33, 0.62, 0.88], "rampen": [0.525],
		"flecken": [["matsch", 0.24, 0.27], ["matsch", 0.75, 0.785]], "gefahren": [["baumstamm", 0.40, 0.22], ["baumstamm", 0.67, 0.27]],
		"aeste": [{"von": 0.125, "bis": 0.27, "weit": 300.0, "hoch": 5.0, "rampen": [0.44], "kisten": [0.3]},
			{"von": 0.79, "bis": 0.93, "weit": 270.0, "hoch": -1.0, "felder": [0.55], "flecken": [["matsch", 0.25, 0.42]]}],
	},
	{
		"name": "Pharaonenwüste", "aussehen": "wueste", "massstab": 4.0, "breite": 205.0, "rand": 120.0,
		"punkte": [Vector2(300, 645), Vector2(620, 650), Vector2(930, 640), Vector2(1150, 600), Vector2(1200, 480), Vector2(1080, 405), Vector2(860, 430),
			Vector2(660, 445), Vector2(560, 355), Vector2(660, 265), Vector2(900, 275), Vector2(1120, 250), Vector2(1190, 135), Vector2(1060, 60),
			Vector2(820, 90), Vector2(560, 125), Vector2(400, 60), Vector2(230, 85), Vector2(170, 215), Vector2(280, 330), Vector2(350, 440),
			Vector2(240, 520), Vector2(105, 470), Vector2(70, 570), Vector2(150, 640)],
		"huegel": [[0.12, 0.0], [0.24, 3.0], [0.38, 8.0], [0.50, 2.0], [0.60, 11.0], [0.72, 4.0], [0.86, 0.0]],
		"felder": [0.05, 0.30, 0.64], "kisten": [0.13, 0.42, 0.68, 0.90], "rampen": [0.32, 0.66],
		"flecken": [["sand", 0.15, 0.18]], "gefahren": [["felskugel", 0.22, 0.26], ["felskugel", 0.47, 0.3], ["skarabaeus", 0.80, 0.2]],
		"aeste": [{"von": 0.53, "bis": 0.68, "weit": 300.0, "hoch": -4.0, "felder": [0.35, 0.7], "gefahren": [["skarabaeus", 0.5, 0.3]]}],
	},
	{
		"name": "Riesenküche", "aussehen": "kueche", "massstab": 4.0, "breite": 190.0, "rand": 95.0,
		"punkte": [Vector2(260, 645), Vector2(520, 645), Vector2(760, 640), Vector2(880, 560), Vector2(890, 430), Vector2(1010, 365), Vector2(1140, 430),
			Vector2(1215, 330), Vector2(1160, 180), Vector2(1010, 105), Vector2(860, 175), Vector2(815, 310), Vector2(685, 345), Vector2(620, 235),
			Vector2(650, 105), Vector2(520, 55), Vector2(385, 110), Vector2(400, 260), Vector2(475, 380), Vector2(400, 495), Vector2(260, 480),
			Vector2(225, 340), Vector2(245, 195), Vector2(160, 85), Vector2(75, 190), Vector2(80, 420), Vector2(110, 590)],
		"huegel": [[0.12, 0.0], [0.24, 6.0], [0.36, 2.0], [0.48, 9.0], [0.60, 3.0], [0.74, 8.0], [0.88, 0.0]],
		"felder": [0.06, 0.40, 0.86], "kisten": [0.15, 0.38, 0.60, 0.83], "rampen": [0.88],
		"flecken": [["butter", 0.27, 0.31], ["butter", 0.66, 0.69]], "gefahren": [["erbse", 0.20, 0.33], ["erbse", 0.45, 0.4], ["erbse", 0.56, 0.36]],
		"aeste": [{"von": 0.255, "bis": 0.40, "weit": 300.0, "hoch": 4.0, "rampen": [0.6], "felder": [0.35]}],
	},
	{
		"name": "Geisterwald", "aussehen": "geister", "massstab": 4.0, "breite": 182.0, "rand": 90.0,
		"punkte": [Vector2(340, 655), Vector2(600, 645), Vector2(820, 660), Vector2(1040, 640), Vector2(1190, 570), Vector2(1170, 450), Vector2(1010, 440),
			Vector2(850, 500), Vector2(730, 420), Vector2(820, 315), Vector2(1000, 330), Vector2(1160, 280), Vector2(1200, 140), Vector2(1060, 60),
			Vector2(900, 115), Vector2(760, 190), Vector2(640, 95), Vector2(490, 60), Vector2(430, 180), Vector2(540, 290), Vector2(530, 420),
			Vector2(410, 490), Vector2(290, 400), Vector2(300, 250), Vector2(240, 110), Vector2(110, 90), Vector2(70, 240), Vector2(140, 380),
			Vector2(90, 530), Vector2(180, 640)],
		"huegel": [[0.12, 0.0], [0.22, 5.0], [0.34, 1.0], [0.46, 8.0], [0.58, 12.0], [0.68, 4.0], [0.80, 7.0], [0.92, 0.0]],
		"felder": [0.05, 0.60], "kisten": [0.11, 0.34, 0.56, 0.78], "rampen": [0.26],
		"flecken": [["matsch", 0.29, 0.32], ["matsch", 0.72, 0.75]], "gefahren": [["geist", 0.18, 0.2], ["geist", 0.55, 0.24], ["geist", 0.86, 0.22]],
		"aeste": [{"von": 0.37, "bis": 0.51, "weit": 300.0, "hoch": -3.0, "felder": [0.6], "gefahren": [["geist", 0.5, 0.26]]}],
	},
	{
		"name": "Vulkaninsel", "aussehen": "vulkan", "massstab": 4.1, "breite": 190.0, "rand": 62.0, "abgrund": true,
		"punkte": [Vector2(320, 645), Vector2(600, 655), Vector2(880, 645), Vector2(1110, 610), Vector2(1210, 500), Vector2(1100, 405), Vector2(910, 435),
			Vector2(720, 500), Vector2(550, 440), Vector2(560, 325), Vector2(740, 290), Vector2(940, 310), Vector2(1120, 270), Vector2(1190, 140),
			Vector2(1050, 60), Vector2(880, 120), Vector2(720, 170), Vector2(570, 85), Vector2(400, 60), Vector2(340, 185), Vector2(420, 310),
			Vector2(370, 440), Vector2(240, 465), Vector2(180, 340), Vector2(210, 200), Vector2(140, 95), Vector2(60, 200), Vector2(65, 420), Vector2(130, 595)],
		"huegel": [[0.12, 0.0], [0.24, 7.0], [0.36, 3.0], [0.46, 12.0], [0.56, 16.0], [0.68, 8.0], [0.80, 11.0], [0.92, 0.0]],
		"felder": [0.07, 0.42, 0.90], "kisten": [0.14, 0.33, 0.58, 0.77], "rampen": [0.27, 0.555],
		"gefahren": [["feuerball", 0.10, 0.42], ["feuerball", 0.29, 0.5], ["feuerball", 0.50, 0.46], ["feuerball", 0.70, 0.52], ["feuerball", 0.86, 0.44]],
		"aeste": [{"von": 0.40, "bis": 0.54, "weit": 330.0, "hoch": -5.0, "rampen": [0.31], "felder": [0.12], "gefahren": [["feuerball", 0.7, 0.55]]}],
	},
	{
		"name": "Korallenriff", "aussehen": "wasser", "massstab": 4.2, "breite": 185.0, "rand": 95.0, "schwer": 0.55,   # unter Wasser fliegt man weiter
		"punkte": [Vector2(300, 650), Vector2(540, 625), Vector2(740, 660), Vector2(950, 635), Vector2(1140, 640), Vector2(1220, 530), Vector2(1110, 430),
			Vector2(1190, 300), Vector2(1190, 150), Vector2(1060, 70), Vector2(930, 150), Vector2(960, 290), Vector2(880, 405), Vector2(720, 435),
			Vector2(650, 320), Vector2(750, 200), Vector2(690, 75), Vector2(530, 60), Vector2(470, 180), Vector2(530, 310), Vector2(500, 460),
			Vector2(360, 500), Vector2(265, 400), Vector2(340, 270), Vector2(310, 120), Vector2(165, 70), Vector2(80, 190), Vector2(150, 330),
			Vector2(90, 480), Vector2(140, 620)],
		"huegel": [[0.10, 0.0], [0.20, 8.0], [0.32, 2.0], [0.44, 13.0], [0.56, 5.0], [0.68, 11.0], [0.80, 3.0], [0.92, 0.0]],
		"felder": [0.05, 0.46, 0.72], "kisten": [0.12, 0.35, 0.60, 0.84], "rampen": [0.38, 0.51, 0.76],
		"gefahren": [["qualle", 0.17, 0.28], ["qualle", 0.29, 0.33], ["qualle", 0.46, 0.3], ["qualle", 0.55, 0.36], ["qualle", 0.68, 0.31]],
		"aeste": [{"von": 0.17, "bis": 0.33, "weit": 320.0, "hoch": -3.0, "rampen": [0.63], "kisten": [0.25], "gefahren": [["qualle", 0.45, 0.3]]}],
	},
	{
		"name": "Neonstadt", "aussehen": "neon", "massstab": 4.3, "breite": 196.0, "rand": 70.0,
		"punkte": [Vector2(320, 650), Vector2(660, 650), Vector2(960, 650), Vector2(1040, 575), Vector2(1055, 510), Vector2(1140, 445), Vector2(1205, 370),
			Vector2(1205, 175), Vector2(1125, 90), Vector2(970, 90), Vector2(885, 170), Vector2(870, 250), Vector2(790, 310), Vector2(700, 355), Vector2(660, 440),
			Vector2(570, 500), Vector2(480, 450), Vector2(445, 330), Vector2(440, 170), Vector2(350, 90), Vector2(180, 90), Vector2(90, 175),
			Vector2(90, 350), Vector2(200, 420), Vector2(235, 500), Vector2(100, 530), Vector2(100, 620), Vector2(190, 650)],
		"huegel": [[0.14, 0.0], [0.26, 7.0], [0.38, 7.0], [0.48, 0.5], [0.60, 10.0], [0.74, 10.0], [0.86, 0.0]],
		"felder": [0.08, 0.30, 0.70], "kisten": [0.13, 0.36, 0.58, 0.82], "rampen": [0.48, 0.90],
		"gefahren": [["taxi", 0.15, 190.0], ["taxi", 0.45, 210.0], ["taxi", 0.80, 170.0], ["taxi", 0.62, 230.0]],
		"aeste": [{"von": 0.22, "bis": 0.40, "weit": 380.0, "hoch": 6.0, "rampen": [0.49], "felder": [0.25]},
			{"von": 0.64, "bis": 0.80, "weit": 340.0, "hoch": -5.0, "felder": [0.4, 0.65], "flecken": [["pfuetze", 0.2, 0.32]]}],
	},
	{
		"name": "Regenbogenbahn", "aussehen": "weltall", "massstab": 4.6, "breite": 205.0, "rand": 26.0, "abgrund": true, "schwer": 0.7,
		"punkte": [Vector2(320, 655), Vector2(520, 630), Vector2(700, 520), Vector2(860, 370), Vector2(1010, 220), Vector2(1140, 110), Vector2(1235, 200),
			Vector2(1150, 340), Vector2(1235, 490), Vector2(1130, 630), Vector2(940, 600), Vector2(780, 445), Vector2(620, 290), Vector2(480, 145),
			Vector2(310, 60), Vector2(120, 100), Vector2(85, 255), Vector2(240, 340), Vector2(270, 450), Vector2(120, 500), Vector2(90, 600), Vector2(180, 660)],
		"huegel": [[0.045, 0.0], [0.125, 10.0], [0.19, 14.0], [0.30, 6.0], [0.40, 10.0], [0.55, 0.0], [0.68, 9.0], [0.80, 3.0], [0.91, 0.0]],   # oben drüber und unten durch
		"felder": [0.04, 0.26, 0.50, 0.74], "kisten": [0.11, 0.33, 0.57, 0.86], "rampen": [0.23, 0.64],
		"gefahren": [["komet", 0.14, 0.34], ["komet", 0.37, 0.4], ["komet", 0.60, 0.37], ["ufo", 0.46, 0.3], ["ufo", 0.80, 0.34]],
		"aeste": [{"von": 0.64, "bis": 0.82, "weit": 340.0, "hoch": 5.0, "rampen": [0.5], "felder": [0.25]},
			{"von": 0.21, "bis": 0.38, "weit": 285.0, "hoch": -5.0, "kisten": [0.3], "gefahren": [["komet", 0.6, 0.45]]}],
	},
]
# Vier Pokale, jeder ein bisschen schwerer als der davor. Die Zahlen sind die Strecken von oben (0 = Wiesenring).
const POKALE := [
	{"name": "Sonnen-Pokal", "strecken": [0, 3, 1], "farbe": Color("f2a81c")},
	{"name": "Abenteuer-Pokal", "strecken": [4, 5, 2], "farbe": Color("3f9e4a")},
	{"name": "Grusel-Pokal", "strecken": [6, 7, 8], "farbe": Color("8a4fd0")},
	{"name": "Sternen-Pokal", "strecken": [9, 10, 11], "farbe": Color("2f6fe0")}]
# Wie schnell wird gefahren? koennen: wie gut die Computer-Gegner sind (von, bis)
const KLASSEN := [
	{"name": "Gemütlich", "tempo": 0.84, "koennen": [0.0, 0.45], "text": "Zum Üben, mit Leitplanken"},
	{"name": "Flott", "tempo": 1.0, "koennen": [0.25, 0.8], "text": "Hier zählen die Bestzeiten"},
	{"name": "Rasant", "tempo": 1.16, "koennen": [0.5, 1.0], "text": "Schnell und mit starken Gegnern"},
	{"name": "Spiegel", "tempo": 1.16, "koennen": [0.6, 1.0], "text": "Rasant, und alles ist seitenverkehrt"}]
const REKORD_KLASSE := 1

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
var kisten_hoch := PackedFloat32Array()
var rampen := []           # Sprungschanzen: {"p", "winkel", "i"}
var flecken := []          # {"art", "von", "bis" (Messpunkte), "seite" (-1 oder 1)}
var gefahren := []         # {"art", "b", "i", "tempo", "nr"}
var bahnen := []           # 0 = der Hauptweg, danach die Äste. Siehe Bahn unten
var hoehe := PackedFloat32Array()       # Höhe der Straße in Metern an jedem Messpunkt
var abgrund := false
var schwer := 1.0          # Schwerkraft: kleiner = weiter fliegen
var klasse := 1


# So viele Runden sind es auf dieser Strecke (auf den langen reichen zwei)
static func runden_auf(welche: int) -> int:
	return 3 if welche < 4 else 2


# Die zwölf Strecken in Pokal-Reihenfolge
static func reihenfolge() -> Array:
	var r := []
	for p in POKALE:
		r += p["strecken"]
	return r


func _init(neue_nr: int, neue_klasse := 1) -> void:
	nr = posmod(neue_nr, STRECKEN.size())
	klasse = clampi(neue_klasse, 0, KLASSEN.size() - 1)
	var d: Dictionary = STRECKEN[nr]
	name = d["name"]
	aussehen = d["aussehen"]
	glatt = d.get("glatt", 1.0)
	massstab = d.get("massstab", massstab)
	breite = d.get("breite", breite)
	rand = d.get("rand", rand)
	abgrund = d.get("abgrund", false) and klasse > 0   # beim gemütlichen Fahren gibt es Leitplanken
	schwer = d.get("schwer", 1.0)
	groesse = Vector2(1280, 720) * massstab
	var punkte: Array = d["punkte"]
	if klasse == 3:   # Spiegel: links wird rechts
		punkte = punkte.map(func(p): return Vector2(1280.0 - p.x, p.y))
	_baue_mittellinie(punkte)
	_baue_hoehen(d.get("huegel", []))
	var haupt := Bahn.new()
	haupt.mitte = mitte
	haupt.richtung = richtung
	haupt.kurve = kurve
	haupt.hoehe = hoehe
	haupt.breite = breite
	haupt.bis = mitte.size()
	bahnen.append(haupt)
	_dinge(d, 0)
	for a in d.get("aeste", []):
		bahnen.append(_baue_ast(a))
		_dinge(a, bahnen.size() - 1)


# Was liegt auf dieser Bahn?
func _dinge(d: Dictionary, b: int) -> void:
	var bahn: Bahn = bahnen[b]
	var n := bahn.mitte.size()
	for t in d.get("rampen", []):
		var i := int(t * n)
		rampen.append({"p": bahn.mitte[i], "winkel": bahn.richtung[i].angle(), "i": i, "b": b, "h": bahn.hoehe[i]})
	for f in d.get("flecken", []):
		flecken.append({"art": f[0], "von": int(f[1] * n), "bis": int(f[2] * n), "seite": 1.0 if flecken.size() % 2 == 0 else -1.0, "b": b})
	for g in d.get("gefahren", []):
		gefahren.append({"art": g[0], "i": int(g[1] * n), "tempo": g[2], "nr": gefahren.size(), "b": b})
	for t in d.get("felder", []):
		var i := int(t * n)
		felder.append({"p": bahn.mitte[i], "winkel": bahn.richtung[i].angle(), "h": bahn.hoehe[i], "b": b, "i": i})
	for t in d.get("kisten", []):
		var i := int(t * n)
		var viele := 4 if b == 0 else 3
		for k in viele:
			kisten.append(bahn.mitte[i] + bahn.richtung[i].orthogonal() * (k - (viele - 1) / 2.0) * bahn.breite * 0.21)
			kisten_hoch.append(bahn.hoehe[i])


class Bahn:
	var mitte := PackedVector2Array()
	var richtung := PackedVector2Array()
	var kurve := PackedFloat32Array()
	var hoehe := PackedFloat32Array()
	var breite := 200.0
	var von := 0          # Messpunkt auf dem Hauptweg, an dem der Ast abgeht
	var bis := 0          # und wo er wieder ankommt


const VEREINT := 34       # so viele Messpunkte lang kann man zwischen beiden Wegen wechseln

func _baue_ast(d: Dictionary) -> Bahn:
	var b := Bahn.new()
	var n := mitte.size()
	b.von = int(d["von"] * n)
	b.bis = int(d["bis"] * n)
	b.breite = breite * 0.86
	var weit: float = d["weit"] * (-1.0 if klasse == 3 else 1.0)
	var roh := PackedVector2Array()
	var h := PackedFloat32Array()
	for i in range(b.von, b.bis + 1):
		var t := float(i - b.von) / (b.bis - b.von)
		var rein := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.68, 1.0, t))
		roh.append(mitte[i % n] + richtung[i % n].orthogonal() * weit * rein)
		h.append(hoehe[i % n] + float(d.get("hoch", 0.0)) * 0.8 * smoothstep(0.21, 0.47, t) * (1.0 - smoothstep(0.53, 0.79, t)))   # erst wenn die Wege getrennt sind
	for mal in 90:   # Ecken rund bügeln (Anfang und Ende bleiben auf dem Hauptweg)
		var glatt_gemacht := roh.duplicate()
		for i in range(3, roh.size() - 3):
			glatt_gemacht[i] = roh[i] * 0.4 + (roh[i - 1] + roh[i + 1]) * 0.3
		roh = glatt_gemacht
	# gleichmäßig neu aufteilen
	var ganz := 0.0
	for i in roh.size() - 1:
		ganz += roh[i].distance_to(roh[i + 1])
	var anzahl := int(ganz / SCHRITT)
	var weg := 0.0
	var k := 0
	for i in anzahl:
		var ziel := ganz * i / (anzahl - 1.0)
		while k < roh.size() - 2 and weg + roh[k].distance_to(roh[k + 1]) < ziel:
			weg += roh[k].distance_to(roh[k + 1])
			k += 1
		var w := clampf((ziel - weg) / maxf(roh[k].distance_to(roh[k + 1]), 0.001), 0.0, 1.0)
		b.mitte.append(roh[k].lerp(roh[k + 1], w))
		b.hoehe.append(lerpf(h[k], h[k + 1], w))
	for i in anzahl:
		b.richtung.append((b.mitte[mini(i + 1, anzahl - 1)] - b.mitte[maxi(i - 1, 0)]).normalized())
	for i in anzahl:
		b.kurve.append(b.richtung[maxi(i - 2, 0)].angle_to(b.richtung[mini(i + 2, anzahl - 1)]))
	return b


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


# Auf welcher Bahn und an welchem Messpunkt bin ich? Gesucht wird nur in der Nähe von vorher (b, ab).
# So kann man nicht quer über die Wiese abkürzen. An den Gabelungen gilt die Bahn, deren Mitte näher ist.
func finde(ort: Vector2, b: int, ab: int) -> Vector2i:
	var bester := Vector2i(b, ab)
	var kleinster := INF
	var n := mitte.size()
	var suche := [[b, ab]]
	if b == 0:
		for a in range(1, bahnen.size()):
			var ast: Bahn = bahnen[a]
			if ab >= ast.von - 4 and ab <= ast.von + VEREINT:
				suche.append([a, maxi(ab - ast.von, 0)])
			elif ab >= ast.bis - VEREINT and ab <= ast.bis:   # auch rückwärts wieder hinein
				suche.append([a, ast.mitte.size() - 1 - (ast.bis - ab)])
	else:
		var ast: Bahn = bahnen[b]
		if ab <= VEREINT:
			suche.append([0, ast.von + ab])
		if ab >= ast.mitte.size() - VEREINT:
			suche.append([0, ast.bis - (ast.mitte.size() - 1 - ab)])
	for s in suche:
		var bahn: Bahn = bahnen[s[0]]
		var viele := bahn.mitte.size()
		for k in range(-14, 15):
			var i: int = s[1] + k
			if s[0] == 0:
				i = posmod(i, n)
			elif i < 0 or i >= viele:
				continue
			var d := ort.distance_squared_to(bahn.mitte[i]) * (1.0 if s[0] == b else 1.12)   # nicht hin und her springen
			if d < kleinster:
				kleinster = d
				bester = Vector2i(s[0], i)
	if bester.x > 0 and (bester.y <= 0 or bester.y >= bahnen[bester.x].mitte.size() - 1):   # am Ende vom Ast geht es auf dem Hauptweg weiter
		bester = Vector2i(0, posmod(bahnen[bester.x].von if bester.y <= 0 else bahnen[bester.x].bis, n))
	return bester


# Wie weit neben der Mitte (negativ = links)
func seitlich(ort: Vector2, i: int, b := 0) -> float:
	return -bahnen[b].richtung[i].orthogonal().dot(ort - bahnen[b].mitte[i])


# Wie weit um die Runde bin ich? (auf einem Ast umgerechnet auf den Hauptweg)
func fortschritt(ort: Vector2, b: int, i: int) -> float:
	var bahn: Bahn = bahnen[b]
	var schritt := laenge / mitte.size()
	var genau := i + bahn.richtung[i].dot(ort - bahn.mitte[i]) / schritt
	if b > 0:
		genau = bahn.von + genau / (bahn.mitte.size() - 1.0) * (bahn.bis - bahn.von)
	return genau * schritt


# So viele Messpunkte weiter vorne. lieber = welchen Ast man an der nächsten Gabelung nimmt (0 = Hauptweg)
func voraus(b: int, i: int, schritte: int, lieber: int) -> Vector2i:
	i += schritte
	if b > 0:
		var ende: int = bahnen[b].mitte.size() - 1
		return Vector2i(b, i) if i < ende else Vector2i(0, posmod(bahnen[b].bis + i - ende, mitte.size()))
	if lieber > 0 and lieber < bahnen.size() and i >= bahnen[lieber].von and i - schritte <= bahnen[lieber].von + 6:
		var im_ast: int = i - bahnen[lieber].von
		if im_ast < bahnen[lieber].mitte.size():
			return Vector2i(lieber, im_ast)
	return Vector2i(0, posmod(i, mitte.size()))


# Startplatz Nummer 0, 1, 2 ...: immer zwei nebeneinander, hinter der Linie
func startplatz(platz: int) -> Dictionary:
	var zurueck := 90.0 + int(platz / 2.0) * 95.0 + (platz % 2) * 40.0
	var i := posmod(-int(zurueck / laenge * mitte.size()), mitte.size())
	return {"p": mitte[i] + richtung[i].orthogonal() * (44.0 if platz % 2 == 0 else -44.0), "winkel": richtung[i].angle(), "index": i, "weg": -zurueck}


# ---------- Berg und Tal ----------

func _baue_hoehen(huegel: Array) -> void:
	var n := mitte.size()
	hoehe.resize(n)
	hoehe.fill(0.0)
	if huegel.is_empty():
		return
	for i in n:
		var t := float(i) / n
		var a: Array = huegel[-1]
		var b: Array = huegel[0]
		for k in huegel:
			if k[0] <= t:
				a = k
		for k in range(huegel.size() - 1, -1, -1):
			if huegel[k][0] > t:
				b = huegel[k]
		var von: float = a[0] if a[0] <= t else a[0] - 1.0
		var bis: float = b[0] if b[0] > t else b[0] + 1.0
		var w := clampf((t - von) / maxf(bis - von, 0.001), 0.0, 1.0)
		hoehe[i] = lerpf(a[1], b[1], w * w * (3.0 - 2.0 * w))


# Höhe der Straße neben dem Messpunkt i
func hoehe_bei(ort: Vector2, b: int, i: int) -> float:
	var bahn: Bahn = bahnen[b]
	var n := bahn.mitte.size()
	var vor := bahn.richtung[i].dot(ort - bahn.mitte[i]) / SCHRITT
	var j := i + (1 if vor > 0.0 else -1)
	j = posmod(j, n) if b == 0 else clampi(j, 0, n - 1)
	return lerpf(bahn.hoehe[i], bahn.hoehe[j], clampf(absf(vor), 0.0, 1.0))


# Wie steil geht es hier bergauf? (0.1 = 10 Prozent)
func steigung(b: int, i: int) -> float:
	var h: PackedFloat32Array = bahnen[b].hoehe
	var n := h.size()
	var vor := posmod(i + 2, n) if b == 0 else mini(i + 2, n - 1)
	var zurueck := posmod(i - 2, n) if b == 0 else maxi(i - 2, 0)
	return (h[vor] - h[zurueck]) / (4.0 * SCHRITT * 0.05)


# Worauf fährt man hier? "" = Straße
func untergrund(quer: float, b: int, i: int) -> String:
	for f in flecken:
		if f["b"] == b and i >= f["von"] and i <= f["bis"] and quer * f["seite"] > -8.0 and absf(quer) < bahnen[b].breite / 2.0:
			return f["art"]
	return ""


# ---------- Gefahren: Wo ist sie zu dieser Zeit? Hängt nur von der Rennuhr ab, darum sehen online alle dasselbe ----------
# Gibt {"p": Ort, "hoch": Meter über der Straße, "winkel", "i"} zurück

func gefahr_ort(g: Dictionary, zeit: float) -> Dictionary:
	var bahn: Bahn = bahnen[g["b"]]
	var i: int = g["i"]
	var n := mitte.size()
	var breit := bahn.breite
	var t: float = maxf(zeit, 0.0)
	if g["art"] == "taxi":   # fährt langsam mit
		var weit: float = i + t * float(g["tempo"]) * [1.0, 0.92, 1.06, 0.97][g["nr"] % 4] / (laenge / n)
		var a := int(weit) % n
		var spur := (0.27 if g["nr"] % 2 == 0 else -0.27) * breit
		var p := mitte[a].lerp(mitte[(a + 1) % n], fmod(weit, 1.0))
		return {"p": p + richtung[a].orthogonal() * spur, "hoch": 0.0, "winkel": richtung[a].angle(), "i": a, "b": 0}
	var takt: float = t * float(g["tempo"]) + float(g["nr"]) * 0.37
	var quer := bahn.richtung[i].orthogonal()
	match g["art"]:
		"feuerball":   # springt aus der Lava und schlägt immer woanders ein
			var wurf := int(takt)
			var x := fmod(takt, 1.0)
			var platz := (fposmod(sin(wurf * 12.9 + g["nr"] * 7.1) * 43758.5, 1.0) - 0.5) * breit * 0.75
			return {"p": bahn.mitte[i] + quer * platz, "hoch": 14.0 * 4.0 * x * (1.0 - x), "winkel": 0.0, "i": i, "b": g["b"]}
		"gummibaer", "qualle":   # hüpft oder schwebt auf und ab
			var platz := sin(takt * 1.7 + g["nr"]) * breit * 0.30
			return {"p": bahn.mitte[i] + quer * platz, "hoch": absf(sin(takt * PI)) * (3.4 if g["art"] == "gummibaer" else 4.2), "winkel": bahn.richtung[i].angle() + PI, "i": i, "b": g["b"]}
	# alle anderen laufen oder rollen quer über die Straße, hin und zurück
	var weg := sin(takt * TAU)
	var weit := breite * 0.5 + 30.0
	return {"p": bahn.mitte[i] + quer * weg * weit, "hoch": 0.0, "winkel": quer.angle() + (0.0 if cos(takt * TAU) > 0.0 else PI), "i": i, "b": g["b"]}
