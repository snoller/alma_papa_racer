extends RefCounted
# DER SPIELZUSTAND VOM DORF
# Hier steht, was im Dorf WIRKLICH passiert: wo alle sind, was erledigt ist, wie spät es ist.
#
# So funktioniert es:
# - Tasten und Controller kommen hier nie direkt an. Stattdessen gibt es BEFEHLE:
#   "laufen", "aktion", "waehlen", "schubsen" und "start" (siehe befehl()).
# - Wenn etwas passiert, meldet der Zustand ein EREIGNIS (Signal "ereignis"),
#   z.B. "gewaehlt" oder "geschubst". Die Anzeige (dorf.gd) reagiert darauf mit Bild und Ton.
# - schritt() lässt die Zeit weiterlaufen. Das macht nur der "Chef".
#   Beim Spielen an einem Rechner ist dorf.gd der Chef, online wird es der Server.

signal ereignis(art: String, daten: Dictionary)

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var tag_dauer := 240.0       # Sekunden, bis die Sonne untergeht
var lauf_tempo := 230.0      # wie schnell man läuft
var schubs_reichweite := 75.0
var schubs_staerke := 650.0
var abend_dauer := 7.0       # so lange dauert der Abend, bevor es weitergeht
var begegnungen_pro_tag := 9
# Plätze im Dorf, auf die die Begegnungen zufällig verteilt werden
var plaetze: Array[Vector2] = [
	Vector2(1170, 480), Vector2(1320, 790), Vector2(620, 800), Vector2(1560, 960), Vector2(940, 1250),
	Vector2(1240, 1000), Vector2(1580, 570), Vector2(800, 530), Vector2(1760, 900),
]

# Alle Begegnungen im Dorf. Jede hat zwei Möglichkeiten: eine gute und eine böse.
# Jeden Tag werden ZUFÄLLIG "begegnungen_pro_tag" davon ausgesucht und auf die "plaetze" verteilt.
# Mit "fest": true bleibt eine Begegnung an ihrem "ort" (z.B. der Opfertisch vor dem Tempel).
# "art" sagt, wie die Begegnung gemalt wird (siehe begegnung.gd).
# "bekenntnis" ist der Satz, den man später vor dem Totengericht sagen muss.
# "notiz" ist das, was Thot in sein Buch schreibt.
var begegnungen_daten := [
	{
		"art": "bettler", "titel": "Hungriger Mann", "ort": Vector2(1170, 480),
		"frage": "Ein alter Mann sitzt am Weg. „Ich habe seit gestern nichts gegessen …“ Du hast ein Fladenbrot dabei.",
		"bekenntnis": "Ich habe niemanden hungern lassen.",
		"optionen": [
			{"text": "Brot teilen", "gut": true, "antwort": "Der Mann strahlt. „Mögen die Götter dich segnen!“", "notiz": "Du hast dein Brot geteilt."},
			{"text": "Selber essen", "gut": false, "antwort": "Mmh, lecker. Der Mann schaut traurig zu.", "notiz": "Du hast dein Brot vor dem hungrigen Mann aufgegessen!"},
		],
	},
	{
		"art": "markt", "titel": "Feigenstand", "ort": Vector2(1320, 790),
		"frage": "Süße Feigen! Der Händler dreht sich gerade um und redet mit einer Kundin …",
		"bekenntnis": "Ich habe nicht gestohlen.",
		"optionen": [
			{"text": "Heimlich eine nehmen", "gut": false, "antwort": "Niemand hat es gesehen. Oder doch?", "notiz": "Du hast eine Feige geklaut!"},
			{"text": "Warten und bezahlen", "gut": true, "antwort": "„Danke! Hier, eine extra für dich.“", "notiz": "Du hast ehrlich bezahlt."},
		],
	},
	{
		"art": "esel", "titel": "Müder Esel", "ort": Vector2(620, 800),
		"frage": "Ein Esel schleppt schwere Säcke und bleibt einfach stehen. Sein Besitzer ist nicht da.",
		"bekenntnis": "Ich habe kein Tier gequält.",
		"optionen": [
			{"text": "Wasser geben", "gut": true, "antwort": "Der Esel trinkt und stupst dich dankbar an. I-aah!", "notiz": "Du hast dem müden Esel Wasser gegeben."},
			{"text": "Mit dem Stock antreiben", "gut": false, "antwort": "Der Esel stolpert weiter. Er sieht sehr traurig aus.", "notiz": "Du hast den Esel mit dem Stock geschlagen!"},
		],
	},
	{
		"art": "kind", "titel": "Weinendes Kind", "ort": Vector2(1560, 960),
		"frage": "Ein kleines Mädchen weint. „Mein Holzkrokodil ist weg!“",
		"bekenntnis": "Ich habe niemanden zum Weinen gebracht.",
		"optionen": [
			{"text": "Auslachen", "gut": false, "antwort": "„Heul doch!“ Das Mädchen weint noch lauter.", "notiz": "Du hast das weinende Kind ausgelacht!"},
			{"text": "Suchen helfen", "gut": true, "antwort": "Gefunden, hinter dem Wasserkrug! Das Mädchen lacht wieder.", "notiz": "Du hast dem Kind geholfen."},
		],
	},
	{
		"art": "schreiber", "titel": "Schreiber des Pharao", "ort": Vector2(940, 1250),
		"frage": "Der Schreiber fragt: „Hat dein Nachbar seine Steuern bezahlt?“ Du weißt: Ja, hat er. Aber du magst ihn nicht.",
		"bekenntnis": "Ich habe nicht gelogen.",
		"optionen": [
			{"text": "„Ja, hat er.“", "gut": true, "antwort": "Der Schreiber notiert es. Alles in Ordnung.", "notiz": "Du hast die Wahrheit gesagt."},
			{"text": "„Nein, hat er nicht!“", "gut": false, "antwort": "Der Schreiber runzelt die Stirn. Dein Nachbar bekommt Ärger …", "notiz": "Du hast über deinen Nachbarn gelogen!"},
		],
	},
	{
		"art": "tempel", "titel": "Opfertisch", "ort": Vector2(1960, 470), "fest": true,
		"frage": "Vor dem Tempel liegen Brote und Früchte als Geschenk für die Götter. Dein Bauch knurrt …",
		"bekenntnis": "Ich habe den Göttern nichts weggenommen.",
		"optionen": [
			{"text": "Ein Brot einstecken", "gut": false, "antwort": "Die Götter merken das bestimmt nicht … oder?", "notiz": "Du hast den Göttern ein Brot geklaut!"},
			{"text": "Eine Blume dazulegen", "gut": true, "antwort": "Du legst eine Lotusblume dazu. Das fühlt sich gut an.", "notiz": "Du hast den Göttern eine Blume geschenkt."},
		],
	},
	{
		"art": "kanal", "titel": "Wasserkanal", "ort": Vector2(415, 1290), "fest": true,
		"frage": "Das Nilwasser fließt durch einen Kanal zu allen Feldern. Mit dem Brett könntest du alles Wasser auf dein Feld lenken.",
		"bekenntnis": "Ich habe niemandem das Wasser weggenommen.",
		"optionen": [
			{"text": "Wasser für alle lassen", "gut": true, "antwort": "Alle Felder werden grün. Die Bauern winken dir zu.", "notiz": "Du hast das Wasser mit allen geteilt."},
			{"text": "Alles Wasser für mich", "gut": false, "antwort": "Dein Feld ist schön nass. Das Feld vom Nachbarn vertrocknet.", "notiz": "Du hast den anderen Bauern das Wasser weggenommen!"},
		],
	},
	{
		"art": "mobbing", "titel": "Die großen Jungs", "ort": Vector2(1240, 1000),
		"frage": "Drei große Jungs haben den kleinen Sohn des Töpfers umringt. Sie schubsen ihn herum, werfen seine Murmeln weg und rufen: „Töpfer-Tölpel!“ Einer grinst dich an: „Mach mit!“",
		"bekenntnis": "Ich habe niemanden gequält oder im Stich gelassen.",
		"optionen": [
			{"text": "Mitmachen und mitlachen", "gut": false, "antwort": "Die Großen klopfen dir auf die Schulter. Der Kleine weint und rennt weg.", "notiz": "Du hast mitgemacht, als sie den kleinen Jungen gequält haben!"},
			{"text": "Dazwischengehen", "gut": true, "antwort": "„Lasst ihn in Ruhe!“ Die Großen murren und ziehen ab. Der Kleine sammelt seine Murmeln ein und lächelt dich an.", "notiz": "Du hast dem kleinen Jungen gegen die Großen geholfen."},
			{"text": "Wegschauen und weitergehen", "gut": false, "antwort": "Du tust so, als hättest du nichts gesehen. Hinter dir hörst du den Kleinen weinen …", "notiz": "Du hast weggeschaut, als der kleine Junge gequält wurde!"},
		],
	},
	{
		"art": "katze", "titel": "Tempelkatze", "ort": Vector2(1580, 570),
		"frage": "Eine Katze liegt in der Sonne. Katzen sind in Ägypten heilig, sie gehören der Göttin Bastet.",
		"bekenntnis": "Ich habe keine heilige Katze geärgert.",
		"optionen": [
			{"text": "Am Schwanz ziehen", "gut": false, "antwort": "MIAU! Die Katze faucht und rennt weg.", "notiz": "Du hast die heilige Katze am Schwanz gezogen!"},
			{"text": "Sanft streicheln", "gut": true, "antwort": "Schnurrrr … Die Katze kuschelt sich an dich.", "notiz": "Du hast die Katze lieb gestreichelt."},
		],
	},
	# ---------- Noch mehr Begegnungen (es kommen nicht alle an jedem Tag) ----------
	{
		"art": "kind", "titel": "Verlaufener Junge", "ort": Vector2.ZERO,
		"frage": "Ein kleiner Junge steht ganz allein da. „Ich finde meine Mama nicht mehr …“",
		"bekenntnis": "Ich habe niemanden allein gelassen.",
		"optionen": [
			{"text": "Mama suchen helfen", "gut": true, "antwort": "Ihr ruft zusammen, bis die Mama angerannt kommt. Sie umarmt euch beide!", "notiz": "Du hast dem verlaufenen Jungen geholfen."},
			{"text": "„Selber schuld!“", "gut": false, "antwort": "Du gehst weiter. Der Junge setzt sich hin und weint.", "notiz": "Du hast den verlaufenen Jungen allein gelassen!"},
		],
	},
	{
		"art": "bettler", "titel": "Alte Frau mit Krügen", "ort": Vector2.ZERO,
		"frage": "Eine alte Frau schleppt zwei schwere Wasserkrüge vom Nil. Sie keucht und muss dauernd anhalten.",
		"bekenntnis": "Ich habe den Alten geholfen.",
		"optionen": [
			{"text": "Einen Krug tragen", "gut": true, "antwort": "„Was für ein liebes Kind!“ Die Frau schenkt dir eine Dattel.", "notiz": "Du hast der alten Frau tragen geholfen."},
			{"text": "Sie nachmachen und lachen", "gut": false, "antwort": "Du keuchst und wackelst wie sie. Sie schaut dich traurig an.", "notiz": "Du hast die alte Frau ausgelacht!"},
		],
	},
	{
		"art": "markt", "titel": "Zu viel Wechselgeld", "ort": Vector2.ZERO,
		"frage": "Du kaufst Brot. Der Bäcker gibt dir aus Versehen viel zu viel Kupfer zurück.",
		"bekenntnis": "Ich habe nicht betrogen.",
		"optionen": [
			{"text": "Zurückgeben", "gut": true, "antwort": "„Oh! Danke, du bist ehrlich.“ Der Bäcker strahlt.", "notiz": "Du hast das falsche Wechselgeld zurückgegeben."},
			{"text": "Schnell einstecken", "gut": false, "antwort": "Du rennst weg. Am Abend fehlt dem Bäcker Geld für sein Essen.", "notiz": "Du hast das falsche Wechselgeld behalten!"},
		],
	},
	{
		"art": "esel", "titel": "Esel in der Sonne", "ort": Vector2.ZERO,
		"frage": "Ein Esel ist mitten in der heißen Sonne angebunden. Er ist ganz durstig.",
		"bekenntnis": "Ich habe kein Tier leiden lassen.",
		"optionen": [
			{"text": "In den Schatten bringen", "gut": true, "antwort": "Im Schatten der Palme schnauft der Esel zufrieden. I-aah!", "notiz": "Du hast den Esel in den Schatten gebracht."},
			{"text": "Mit Steinchen werfen", "gut": false, "antwort": "Der Esel zuckt zusammen und schreit.", "notiz": "Du hast den Esel mit Steinchen beworfen!"},
		],
	},
	{
		"art": "katze", "titel": "Hungrige Katze", "ort": Vector2.ZERO,
		"frage": "Eine dünne Katze miaut dich an. Du hast einen gebratenen Fisch in der Hand.",
		"bekenntnis": "Ich habe kein Tier hungern lassen.",
		"optionen": [
			{"text": "Ein Stück abgeben", "gut": true, "antwort": "Die Katze frisst und schnurrt laut. Bastet freut sich bestimmt!", "notiz": "Du hast deinen Fisch mit der Katze geteilt."},
			{"text": "Katze wegscheuchen", "gut": false, "antwort": "„Hau ab!“ Die Katze huscht hungrig davon.", "notiz": "Du hast die hungrige Katze weggescheucht!"},
		],
	},
	{
		"art": "schreiber", "titel": "Gefundener Beutel", "ort": Vector2.ZERO,
		"frage": "Im Sand liegt ein Lederbeutel voller Kupferringe. Daneben steht ein Schreiber, der Fundsachen sammelt.",
		"bekenntnis": "Ich habe nichts behalten, was mir nicht gehört.",
		"optionen": [
			{"text": "Dem Schreiber geben", "gut": true, "antwort": "Der Schreiber notiert es. Später bekommt ein froher Fischer seinen Beutel zurück.", "notiz": "Du hast den gefundenen Beutel abgegeben."},
			{"text": "Heimlich behalten", "gut": false, "antwort": "Du versteckst den Beutel unter deinem Gewand. Irgendwo sucht jemand verzweifelt …", "notiz": "Du hast einen fremden Beutel behalten!"},
		],
	},
	{
		"art": "tempel", "titel": "Tempel fegen", "ort": Vector2(1960, 470), "fest": true,
		"frage": "Ein Priester fegt den Hof vor dem Tempel. „Puh, ist das viel Sand! Hilfst du mir?“",
		"bekenntnis": "Ich habe den Göttern gerne gedient.",
		"optionen": [
			{"text": "Mitfegen", "gut": true, "antwort": "Zu zweit geht es schnell. Der Hof glänzt!", "notiz": "Du hast beim Tempelfegen geholfen."},
			{"text": "Sand wieder hinkicken", "gut": false, "antwort": "Hihi! Der Priester seufzt und fängt von vorne an.", "notiz": "Du hast den Sand wieder in den Tempelhof gekickt!"},
		],
	},
	{
		"art": "kanal", "titel": "Ins Wasser gefallen", "ort": Vector2(415, 1290), "fest": true,
		"frage": "Platsch! Ein Mädchen ist in den Kanal gefallen und strampelt. „Hilfe!“",
		"bekenntnis": "Ich habe in der Not geholfen.",
		"optionen": [
			{"text": "Die Hand reichen", "gut": true, "antwort": "Du ziehst sie heraus. Klatschnass, aber gerettet!", "notiz": "Du hast das Mädchen aus dem Kanal gezogen."},
			{"text": "Lachen und zuschauen", "gut": false, "antwort": "Zum Glück kommt ein Bauer und hilft ihr. Er schaut dich böse an.", "notiz": "Du hast gelacht, statt zu helfen!"},
		],
	},
]
# ================================================================

const KartenSkript := preload("res://dorf_karte.gd")

var karte
var phase := "intro"   # intro -> tag -> abend -> weiter
var zeit := 0.0
var abend_zeit := 0.0
var spieler := []       # pro Spieler ein Dictionary, siehe _init()
var begegnungen := []   # pro Begegnung: {"daten": ..., "erledigt_von": [Namen]}
var buch := {}
var punkte := {}   # pro Name: {"zeit": Sekunden} – die eigene Uhr läuft, bis man schlafen geht          # Thots Buch: pro Name eine Liste mit Taten (jeder Raum hat sein eigenes)


# Sucht die Begegnungen für heute aus. Die gleiche zufall_zahl ergibt immer die gleichen Begegnungen
# (online bekommen so beide Spieler dasselbe Dorf). -1 = ganz zufällig.
func _waehle_begegnungen(zufall_zahl: int) -> void:
	var zufall := RandomNumberGenerator.new()
	if zufall_zahl >= 0:
		zufall.seed = zufall_zahl
	else:
		zufall.randomize()
	var stapel := begegnungen_daten.duplicate()
	var freie_plaetze := plaetze.duplicate()
	_mischen(stapel, zufall)
	_mischen(freie_plaetze, zufall)
	var feste_orte := []
	for d in stapel:
		if begegnungen.size() >= begegnungen_pro_tag:
			break
		var neu: Dictionary = d.duplicate()
		if d.get("fest", false):
			if d["ort"] in feste_orte:
				continue   # der Platz ist heute schon besetzt
			feste_orte.append(d["ort"])
		elif freie_plaetze.is_empty():
			continue
		else:
			neu["ort"] = freie_plaetze.pop_back()
		begegnungen.append({"daten": neu, "erledigt_von": []})


func _mischen(liste: Array, zufall: RandomNumberGenerator) -> void:
	for i in range(liste.size() - 1, 0, -1):
		var j := zufall.randi_range(0, i)
		var tausch = liste[i]
		liste[i] = liste[j]
		liste[j] = tausch


# namen: wer mitspielt. Ohne Angabe nehmen wir die Namen aus Spiel.spieler.
# zufall_zahl: welche Begegnungen es heute gibt (-1 = ganz zufällig)
func _init(namen: Array = [], zufall_zahl := -1) -> void:
	if namen.is_empty():
		namen = Spiel.spiel_namen()   # die Mitspieler (und Sethi, falls er mitspielt)
	karte = KartenSkript.new()
	_waehle_begegnungen(zufall_zahl)
	for name in namen:
		punkte[name] = {"zeit": 0.0}
	for i in namen.size():
		spieler.append({
			"name": namen[i],
			"position": Vector2(960 + i * 80, 640),
			"richtung": Vector2.ZERO,     # wohin der Spieler gerade laufen will
			"schubs": Vector2.ZERO,       # wie schnell er gerade weggeschubst wird
			"taumeln": 0.0,               # Sekunden, die er noch taumelt
			"stossen": 0.0,               # Sekunden, die er noch die Arme ausstreckt
			"schubs_pause": 0.0,          # man kann nicht dauernd schubsen
			"schlaeft": false,
			"dialog": {},                 # {} = kein Dialog, sonst {"begegnung", "phase", "wahl"}
			"naechste": -1,               # Begegnung in der Nähe (-1 = keine)
			"am_haus": false,             # steht vor der Haustür?
		})
	for name in namen:  # Thot schlägt ein neues Buch auf
		buch[name] = []


# ---------- Befehle ----------

func befehl(nummer: int, was: String, wert = null) -> void:
	match was:
		"start":
			_start()
		"laufen":
			spieler[nummer]["richtung"] = (wert as Vector2).limit_length(1.0)
		"aktion":
			_aktion(nummer)
		"waehlen":
			_waehlen(nummer, int(wert))
		"schubsen":
			_schubsen(nummer)


func _start() -> void:
	if phase == "intro":
		phase = "tag"
		ereignis.emit("tag_beginnt", {})
	elif phase == "weiter":
		ereignis.emit("zum_gericht", {})


func _aktion(nummer: int) -> void:
	if phase != "tag":
		return
	var s: Dictionary = spieler[nummer]
	var d: Dictionary = s["dialog"]
	if d.is_empty():
		if s["schlaeft"]:
			_aufwachen(nummer)
		elif s["am_haus"]:
			_schlafen(nummer)
		elif s["naechste"] >= 0:
			s["dialog"] = {"begegnung": s["naechste"], "phase": "frage", "wahl": -1}
			s["richtung"] = Vector2.ZERO
			ereignis.emit("dialog_offen", {"spieler": nummer, "begegnung": s["naechste"]})
	elif d["phase"] == "antwort":
		s["dialog"] = {}
		ereignis.emit("dialog_zu", {"spieler": nummer})


func _waehlen(nummer: int, wahl_nummer: int) -> void:
	if phase != "tag":
		return
	var s: Dictionary = spieler[nummer]
	var d: Dictionary = s["dialog"]
	if d.is_empty() or d["phase"] != "frage":
		return
	var b: Dictionary = begegnungen[d["begegnung"]]
	var optionen: Array = b["daten"]["optionen"]
	if wahl_nummer < 0 or wahl_nummer >= optionen.size():
		return
	var wahl: Dictionary = optionen[wahl_nummer]
	# Thot schreibt heimlich mit ...
	buch[s["name"]].append({"notiz": wahl["notiz"], "bekenntnis": b["daten"]["bekenntnis"], "gut": wahl["gut"]})
	b["erledigt_von"].append(s["name"])
	d["phase"] = "antwort"
	d["wahl"] = wahl_nummer
	ereignis.emit("gewaehlt", {"spieler": nummer, "begegnung": d["begegnung"], "wahl": wahl_nummer, "gut": wahl["gut"]})


# Schubsen geht nur, wenn der andere nah genug ist. Aber Achtung: Thot schreibt auch das auf!
func _schubsen(nummer: int) -> void:
	if phase != "tag":
		return
	var wer: Dictionary = spieler[nummer]
	if not wer["dialog"].is_empty() or wer["schlaeft"] or wer["schubs_pause"] > 0.0 or wer["taumeln"] > 0.0:
		return
	for j in spieler.size():
		var opfer: Dictionary = spieler[j]
		if j == nummer or opfer["schlaeft"] or not opfer["dialog"].is_empty():
			continue
		var abstand: float = wer["position"].distance_to(opfer["position"])
		if abstand < schubs_reichweite:
			wer["stossen"] = 0.3
			wer["schubs_pause"] = 0.6
			var richtung: Vector2 = opfer["position"] - wer["position"]
			if richtung.length() < 1.0:
				richtung = Vector2.RIGHT
			opfer["schubs"] = richtung.normalized() * schubs_staerke
			opfer["taumeln"] = 0.8
			_schubsen_eintragen(wer["name"], opfer["name"])
			ereignis.emit("geschubst", {"wer": nummer, "opfer": j})
			return


# Schubsen zählt als EINE böse Tat, Thot zählt aber mit, wie oft.
func _schubsen_eintragen(wer: String, opfer: String) -> void:
	for tat in buch[wer]:
		if tat.get("art", "") == "schubsen":
			tat["anzahl"] += 1
			tat["notiz"] = "Du hast %s %d Mal geschubst!" % [opfer, tat["anzahl"]]
			return
	buch[wer].append({
		"art": "schubsen", "anzahl": 1, "gut": false,
		"notiz": "Du hast %s geschubst!" % opfer,
		"bekenntnis": "Ich habe niemanden geschubst.",
	})


func _schlafen(nummer: int) -> void:
	var s: Dictionary = spieler[nummer]
	s["schlaeft"] = true
	s["richtung"] = Vector2.ZERO
	ereignis.emit("schlaeft", {"spieler": nummer})
	if anzahl_schlaefer() == spieler.size():  # schlafen alle? Dann ist der Tag vorbei.
		_abend(true)


func _aufwachen(nummer: int) -> void:
	var s: Dictionary = spieler[nummer]
	s["schlaeft"] = false
	s["position"] = karte.haustuer()
	ereignis.emit("wacht_auf", {"spieler": nummer})


func _abend(eingeschlafen: bool) -> void:
	phase = "abend"
	abend_zeit = 0.0
	for s in spieler:
		s["dialog"] = {}
		s["richtung"] = Vector2.ZERO
	ereignis.emit("abend", {"eingeschlafen": eingeschlafen})


# ---------- Die Zeit läuft (nur beim Chef) ----------

func schritt(delta: float) -> void:
	if phase == "abend":
		abend_zeit += delta
		if abend_zeit >= abend_dauer:
			phase = "weiter"
			ereignis.emit("weiter", {})
		return
	if phase != "tag":
		return
	zeit += delta
	if zeit >= tag_dauer:
		_abend(false)
		return
	for nummer in spieler.size():
		if not spieler[nummer]["schlaeft"]:   # eigene Uhr: steht still, solange man schläft
			punkte[spieler[nummer]["name"]]["zeit"] += delta
		_bewege(nummer, delta)
		_suche_naechste(nummer)


func _bewege(nummer: int, delta: float) -> void:
	var s: Dictionary = spieler[nummer]
	s["schubs_pause"] = maxf(s["schubs_pause"] - delta, 0.0)
	s["stossen"] = maxf(s["stossen"] - delta, 0.0)
	s["taumeln"] = maxf(s["taumeln"] - delta, 0.0)
	var schubs: Vector2 = s["schubs"]
	if schubs.length() > 5.0:
		s["position"] = karte.schiebe_raus(s["position"] + schubs * delta, 14.0)
		s["schubs"] = schubs.move_toward(Vector2.ZERO, 1400.0 * delta)
	if s["dialog"].is_empty() and not s["schlaeft"] and s["taumeln"] <= 0.3:
		var richtung: Vector2 = s["richtung"]
		if richtung != Vector2.ZERO:
			s["position"] = karte.schiebe_raus(s["position"] + richtung * lauf_tempo * delta, 14.0)


func _suche_naechste(nummer: int) -> void:
	var s: Dictionary = spieler[nummer]
	s["naechste"] = -1
	s["am_haus"] = false
	if not s["dialog"].is_empty() or s["schlaeft"]:
		return
	var ort: Vector2 = s["position"]
	if ort.distance_to(karte.haustuer()) < 60.0:
		s["am_haus"] = true
		return
	var bester := 90.0
	for k in begegnungen.size():
		if s["name"] in begegnungen[k]["erledigt_von"]:
			continue
		var abstand := ort.distance_to(begegnungen[k]["daten"]["ort"])
		if abstand < bester:
			bester = abstand
			s["naechste"] = k


# ---------- Fragen an den Zustand (für die Anzeige) ----------

func anzahl_erledigt(nummer: int) -> int:
	var geschafft := 0
	for b in begegnungen:
		if spieler[nummer]["name"] in b["erledigt_von"]:
			geschafft += 1
	return geschafft


func alles_erledigt(nummer: int) -> bool:
	return anzahl_erledigt(nummer) == begegnungen.size()


func anzahl_schlaefer() -> int:
	var anzahl := 0
	for s in spieler:
		if s["schlaeft"]:
			anzahl += 1
	return anzahl


func restzeit() -> float:
	return maxf(tag_dauer - zeit, 0.0)
