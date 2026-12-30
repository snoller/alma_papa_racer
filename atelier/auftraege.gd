extends RefCounted
# DIE AUFTRÄGE: wer schreibt an Romy, was wird gewünscht und was gibt es dafür.
# Ein neuer Auftrag ist ein neuer Block in LISTE. Die Wünsche stehen unten in WUENSCHE.
# Das Spiel prüft nur, ob die Wünsche erfüllt sind. Ob es schön ist, entscheiden die Menschen davor.

const Entwurf := preload("res://entwurf.gd")

# ort: ab welcher Werkstatt (0 Dachkammer, 1 Laden, 2 Salon, 3 Modehaus)   siegel: Buchstabe und Farbe   papier: Umschlag
const LISTE := [
	{"id": "x1", "ort": 0, "wer": "X", "titel": "Ein Kleid für eine Nacht", "siegel": "X", "farbe": "a81624", "papier": "26222a", "taler": 140,
		"auftakt": "Kurz nach Mitternacht raschelt es an der Tür.",
		"brief": "Verehrtes Atelier {haus},\n\nich weiß, was Sie mit einem alten Vorhang\nanstellen können. Nähen Sie mir ein Kleid\nfür eine einzige Nacht.\n\nEs soll bis zum Boden reichen.\nEs soll dunkel sein wie der Himmel\nüber den Dächern.\nUnd irgendwo soll es funkeln.\n\nVergessen Sie die Tasche nicht.\nIch muss etwas verstecken.\n\nFragen Sie nicht, wer ich bin.",
		"wuensche": ["lang", "dunkel", "funkelt", "tasche"], "schlagzeile": ["GEHEIM", "Wer trug dieses Kleid?"],
		"antwort": "Verehrtes Atelier {haus},\n\nniemand hat mich erkannt.\nAber alle haben geschaut.\n\nKaufen Sie sich von dem Geld\neine bessere Lampe.\nSie werden sie brauchen."},
	{"id": "blaschke", "ort": 0, "wer": "Frau Blaschke", "titel": "Miete in Stoff", "siegel": "B", "farbe": "2f6a4a", "papier": "c8b48e", "taler": 110,
		"auftakt": "Frau Blaschke klopft mit dem Besenstiel.",
		"brief": "{wer}!\n\nDrei Monatsmieten sind offen.\nABER am Samstag ist Hausball, und ich\nhabe nichts anzuziehen.\n\nMach mir was in Rot. So ein Rot, dass dem\nHausmeister die Leiter umfällt.\n\nMit Ärmeln, im Treppenhaus zieht es.\nUnd mit Gürtel, ich will ja tanzen.\n\nDann reden wir nicht mehr\nüber die Miete.\n\nErna Blaschke, zweiter Stock",
		"wuensche": ["rot", "aermel", "guertel"], "schlagzeile": ["HAUSBALL", "Die Leiter fiel wirklich"],
		"antwort": "{wer}!\n\nDie Leiter ist umgefallen.\nDer Hausmeister auch.\n\nWir haben bis drei Uhr getanzt.\nHier ist noch etwas Geld für dich,\nund die Miete ist vergessen.\n\nErna"},
	{"id": "lou", "ort": 0, "wer": "Lou vom Kontrabass", "titel": "Große Töne", "siegel": "L", "farbe": "b8862c", "papier": "3a3358", "taler": 130,
		"auftakt": "Aus dem Keller brummt ein Kontrabass.",
		"brief": "Hallo {wer} da oben,\n\nich spiele Kontrabass. Im Rock geht das nicht,\nder Bass steht immer drauf.\n\nIch brauche eine Hose für mein erstes\ngroßes Konzert. Eine mit Schwung!\n\nMeine Arme müssen frei sein,\nsonst kratze ich nur herum.\n\nUnd bitte stick irgendwas drauf.\nWenn ich Angst habe, schau ich da hin.\n\nLou",
		"wuensche": ["hose", "armfrei", "gestickt"], "schlagzeile": ["KONZERT", "Drei Zugaben im Keller"],
		"antwort": "{wer}!!!\n\nDrei Zugaben!\n\nBeim Solo hatte ich kurz Angst.\nDann hab ich auf deine Stickerei geschaut\nund einfach weitergespielt.\n\nIch erzähl allen von dir.\n\nLou"},
	{"id": "mehl", "ort": 1, "wer": "Bäckerei Mehlhorn", "titel": "Hochzeit um sechs Uhr früh", "siegel": "M", "farbe": "c4788a", "papier": "f0e4d2", "taler": 230,
		"auftakt": "Es duftet nach frischen Brötchen.",
		"brief": "Liebes Atelier {haus},\n\nich heirate! Um sechs Uhr früh,\ndanach muss ich die Brezeln machen.\n\nDas Kleid soll hell sein wie Mehl\nund bis zum Boden gehen.\n\nIrgendwo hätte ich gern Spitze oder Tüll,\nso leicht wie Zuckerwatte.\n\nBezahlt wird in Talern und Torte.\n\nIhre Karla Mehlhorn",
		"wuensche": ["hell", "lang", "zart"], "schlagzeile": ["JA!", "Hochzeit vor dem Frühstück"],
		"antwort": "Liebes Atelier {haus},\n\nalle haben geweint, sogar die Gesellen.\nDie Brezeln waren deshalb etwas salzig.\n\nDie Torte steht vor Ihrer Tür.\nBitte schnell essen.\n\nIhre Karla"},
	{"id": "x2", "ort": 1, "wer": "X", "titel": "Etwas, das fliegt", "siegel": "X", "farbe": "a81624", "papier": "26222a", "taler": 260,
		"auftakt": "Der Umschlag steckt im Briefkasten. Ohne Marke.",
		"brief": "Verehrtes Atelier {haus},\n\nein eigener Laden. Ich habe es gewusst.\n\nDiesmal muss ich über einen Platz laufen,\nsehr schnell, und alle sollen nur\ndas Kleid sehen und nicht mich.\n\nMachen Sie es grün wie ein Flaschenhals.\nDer Rock muss fliegen, also bitte weit.\nUnd der Rücken bleibt frei.\nDort sitzt mein Erkennungszeichen.\n\nVerbrennen Sie diesen Brief.\nOder essen Sie ihn, er ist aus Oblate.",
		"wuensche": ["gruen", "weit", "ruecken"], "schlagzeile": ["GESEHEN?", "Grün, schnell, spurlos weg"],
		"antwort": "Verehrtes Atelier {haus},\n\nzwölf Zeugen haben ein Kleid beschrieben.\nKeiner ein Gesicht.\n\nBesser geht es nicht.\n\nIch melde mich wieder,\nwenn Sie Kronleuchter haben."},
	{"id": "zirkus", "ort": 1, "wer": "Zirkus Trallala", "titel": "Manege frei", "siegel": "T", "farbe": "d08a1e", "papier": "8a1f2c", "taler": 240,
		"auftakt": "Vor dem Laden trompetet ein Elefant.",
		"brief": "Sehr verehrtes Atelier {haus}!\n\nUnsere Direktorin braucht ein Kostüm.\nDas alte hat der Elefant gegessen.\n\nEs MUSS ein Muster haben.\nEs MUSS mindestens drei Knöpfe haben,\ndenn sie zählt damit bis zum Salto.\nUnd es MUSS so kurz sein,\ndass man die Stiefel sieht.\n\nDer Rest: Trommelwirbel!\n\nIhr Zirkus Trallala",
		"wuensche": ["muster", "knoepfe", "kurz"], "schlagzeile": ["SALTO!", "Eins, zwei, drei Knöpfe"],
		"antwort": "Sehr verehrtes Atelier {haus}!\n\nDer Salto ging bis vier.\nVielleicht noch einen Knopf mehr?\n\nDer Elefant durfte nur schauen.\nEr hat sehr geseufzt.\n\nIhr Zirkus Trallala"},
	{"id": "diva", "ort": 2, "wer": "Donna Fortissima", "titel": "Das hohe C", "siegel": "F", "farbe": "7a2a6a", "papier": "e8c9b4", "taler": 440,
		"auftakt": "Das Fensterglas zittert ganz leise.",
		"brief": "Carissima!\n\nIch singe die Königin der Nacht,\nund das Opernhaus hat mir einen\nBademantel hingelegt. Einen BADEMANTEL!\n\nIch will Samt. Viel Samt.\nIch will eine Schleppe, über die\nder Tenor stolpern kann.\nUnd ich will Perlen.\n\nWenn es gelingt, singe ich für Sie\ndas hohe C. Nehmen Sie bitte vorher\ndie Gläser vom Tisch.\n\nDonna Fortissima",
		"wuensche": ["samt", "schleppe", "perlen"], "schlagzeile": ["DAS HOHE C", "Tenor gestolpert, Applaus"],
		"antwort": "Carissima!\n\nEr IST gestolpert.\nZweimal!\n\nDas Publikum stand auf den Stühlen.\nDas hohe C hebe ich mir für Ihren\nGeburtstag auf.\n\nIhre Donna"},
	{"id": "pilotin", "ort": 2, "wer": "Rennteam Wiesenring", "titel": "Volle Kurve", "siegel": "R", "farbe": "1f5aa0", "papier": "d8dde2", "taler": 420,
		"auftakt": "Reifen quietschen. Dann ist es still.",
		"brief": "Hi {wer},\n\nich habe das Rennen am Wiesenring gewonnen,\nund jetzt soll ich zur Siegerparty.\nIm Overall lassen die mich nicht rein.\n\nAlso: Leder muss sein, das bin ich.\nEine Hose auch.\nUnd ein Kragen, der steht\nwie eine Eins.\n\nIch parke um acht vor der Tür.\nIn zweiter Reihe.\n\nDie Nummer 7",
		"wuensche": ["leder", "hose", "kragen"], "schlagzeile": ["NUMMER 7", "Vollgas auf dem Teppich"],
		"antwort": "Hi {wer},\n\nder Türsteher hat salutiert.\n\nAlle wollten wissen, wer das genäht hat.\nIch hab deine Adresse aufs Auto geklebt,\nauf beide Seiten.\n\nDie Nummer 7"},
	{"id": "x3", "ort": 2, "wer": "X", "titel": "Der Maskenball", "siegel": "X", "farbe": "a81624", "papier": "26222a", "taler": 480,
		"auftakt": "Am Kronleuchter hängt ein schwarzer Umschlag.",
		"brief": "Verehrtes Atelier {haus},\n\nmorgen ist Maskenball.\nEiner der Gäste hat etwas gestohlen,\ndas mir gehört.\n\nIch brauche ein Kleid ganz aus Pailletten.\nWer mich ansieht, soll geblendet sein.\nEine Schulter bleibt frei,\nfür die Maske auf der anderen Seite.\n\nUnd wieder eine Tasche.\nDiesmal nehme ich etwas mit.",
		"wuensche": ["pailletten", "schulter", "tasche"], "schlagzeile": ["GEBLENDET", "Was fehlt seit dem Ball?"],
		"antwort": "Verehrtes Atelier {haus},\n\nich habe es zurück.\nEs ist klein, aus Silber,\nund es passt in eine Nähmaschine.\n\nEinmal noch werde ich schreiben.\nDann wissen Sie alles."},
	{"id": "astro", "ort": 3, "wer": "Station Wolke 9", "titel": "Gala im Weltraum", "siegel": "9", "farbe": "4a5ad0", "papier": "11152e", "taler": 760,
		"auftakt": "Auf dem Dach landet etwas sehr leise.",
		"brief": "Hallo Erde, hallo {wer},\n\nhier oben feiern wir hundert Jahre\nohne Schwerkraft. Es gibt Suppe in Kugeln.\n\nIch möchte aussehen wie die Milchstraße.\nBitte in Silber oder Nachtblau.\nMindestens drei Sterne.\nUnd ein Überwurf, der schwebt.\n\nHier oben schwebt er wirklich.\n\nKommandantin Juri",
		"wuensche": ["weltraum", "sterne", "ueberwurf"], "schlagzeile": ["SCHWERELOS", "Dieses Kleid schwebt echt"],
		"antwort": "Hallo {wer},\n\nder Überwurf schwebt immer noch.\nWir fangen ihn morgen wieder ein.\n\nVon hier oben sieht man dein Modehaus.\nEs leuchtet am hellsten.\n\nJuri"},
	{"id": "koenigin", "ort": 3, "wer": "Ihre Majestät", "titel": "Der große Ball", "siegel": "K", "farbe": "b8903f", "papier": "4a0d20", "taler": 880,
		"auftakt": "Eine Kutsche hält. Der Kutscher niest vornehm.",
		"brief": "An das Modehaus {haus}.\n\nWir sind die Königin und haben\nseit vierzig Jahren dasselbe Kleid an.\nEs kratzt.\n\nWir wünschen ein Ballkleid aus Seide.\nWir wünschen Verzierungen,\nzehn Stück oder mehr.\n\nDie Krone bringen wir selbst mit.\n\nSollte es gefallen, dürfen Sie\neinmal auf dem Thron schaukeln.",
		"wuensche": ["ballkleid", "seide", "reich"], "schlagzeile": ["MAJESTÄT!", "Es kratzt nicht mehr"],
		"antwort": "An das Modehaus {haus}.\n\nEs kratzt nicht.\n\nWir haben getanzt, bis die Krone\nin der Bowle lag.\n\nDer Thron steht bereit.\nBitte nicht zu wild schaukeln.\n\nDie Königin"},
	{"id": "x4", "ort": 3, "wer": "X", "titel": "Das Kleid für dich", "siegel": "X", "farbe": "e6bf62", "papier": "26222a", "taler": 1000,
		"auftakt": "Der letzte Umschlag trägt ein goldenes Siegel.",
		"brief": "Für {wer},\n\ndu hast für alle genäht.\nFür mich, für die Königin,\nsogar für den Weltraum.\n\nJetzt näh ein Kleid für dich.\nKeine Wünsche, keine Regeln.\nNur eine Naht, so fein,\nwie du sie noch nie genäht hast.\n\nIch lege dir etwas in den Umschlag.\nEs ist klein und aus Silber:\nder Fingerhut deiner Großmutter.",
		"wuensche": ["herz"], "schlagzeile": ["{wer}", "Endlich selbst getragen"],
		"antwort": "Für {wer},\n\nschau heute Abend aus dem Fenster,\nhinüber zu der alten Dachkammer.\n\nDort brennt wieder Licht.\nJemand Neues sitzt an der\nTretmaschine und fängt gerade an.\n\nSchreib doch mal einen Brief.\nSchwarzer Umschlag, rotes Siegel.\n\nDein X"}]


static func finde(id: String) -> Dictionary:
	for a in LISTE:
		if a["id"] == id:
			return a
	return {}


# ---------- Die Wünsche: Name, Hinweis und wie man sie prüft ----------

const WUENSCHE := {
	"lang": ["Bodenlang", "Bodenlang wird es unter „Schnitt“ mit dem Regler Länge."],
	"dunkel": ["Dunkel wie die Nacht", "Dunkler wird es unter „Stoff“, zum Beispiel mit Samt."],
	"funkelt": ["Etwas, das funkelt", "Zum Funkeln nimm Zirkus-Glitzer, Perlen oder Strass."],
	"tasche": ["Eine Tasche", "Die Tasche findest du unter „Verzieren“."],
	"rot": ["Leuchtend rot", "Rot färbst du unter „Stoff“ bei Farbe."],
	"aermel": ["Mit Ärmeln", "Ärmel gibt es unter „Schnitt“."],
	"guertel": ["Mit Gürtel", "Den Gürtel findest du unter „Extras“."],
	"hose": ["Eine Hose", "Hosen stehen unter „Schnitt“ bei Rock oder Hose."],
	"armfrei": ["Arme frei", "Nimm unter „Schnitt“ keine oder nur kurze Ärmel."],
	"gestickt": ["Etwas Gesticktes", "Sticken geht unter „Verzieren“, mit dem Finger aufs Kleid."],
	"hell": ["Hell wie Mehl", "Nimm unter „Stoff“ eine ganz helle Farbe."],
	"zart": ["Spitze oder Tüll", "Spitze und Tüll gibt es unter „Stoff“ oder als Überwurf unter „Extras“."],
	"gruen": ["Grün", "Grün färbst du unter „Stoff“ bei Farbe."],
	"weit": ["Ein weiter Rock", "Nimm einen schwingenden Rock und schieb die Weite nach rechts."],
	"ruecken": ["Freier Rücken", "Schieb unter „Schnitt“ den Rücken auf frei."],
	"muster": ["Mit Muster", "Muster gibt es unter „Stoff“, ganz unten."],
	"knoepfe": ["Mindestens drei Knöpfe", "Knöpfe findest du unter „Verzieren“."],
	"kurz": ["Kurz", "Schieb unter „Schnitt“ die Länge nach links."],
	"samt": ["Samt", "Samt gibt es unter „Stoff“."],
	"schleppe": ["Eine lange Schleppe", "Die Schleppe ist unter „Schnitt“ ganz unten."],
	"perlen": ["Perlen", "Perlen findest du unter „Verzieren“."],
	"leder": ["Leder", "Leder gibt es unter „Stoff“."],
	"kragen": ["Ein Stehkragen", "Den Stehkragen gibt es unter „Schnitt“ bei Oberteil."],
	"pailletten": ["Ganz aus Pailletten", "Wähl unter „Stoff“ Alles und dann Pailletten."],
	"schulter": ["Eine Schulter frei", "Such unter „Schnitt“ bei Schultern Links frei oder Rechts frei aus."],
	"weltraum": ["Silber oder Nachtblau", "Die Farben findest du unter „Stoff“."],
	"sterne": ["Mindestens drei Sterne", "Sterne findest du unter „Verzieren“."],
	"ueberwurf": ["Ein Überwurf", "Den Überwurf gibt es unter „Extras“."],
	"ballkleid": ["Ein Ballkleid", "Das Ballkleid gibt es unter „Schnitt“ bei Rock oder Hose."],
	"seide": ["Seide", "Seide gibt es unter „Stoff“."],
	"reich": ["Zehn Verzierungen", "Verziere weiter! Mit Spiegeln zählt alles doppelt."],
	"herz": ["Ganz nach deinem Herzen", ""]}


static func _zahl(e: Dictionary, arten: Array) -> int:
	return e["details"].filter(func(d): return d["art"] in arten).size()


static func _farbe(e: Dictionary, welche: Array) -> bool:   # Oberteil oder Rock in einer dieser Farben?
	return e["stoffe"]["ober"]["farbe"] in welche or e["stoffe"]["unten"]["farbe"] in welche


static func erfuellt(wunsch: String, e: Dictionary) -> bool:
	var st: Dictionary = e["stoffe"]
	var da := Entwurf.benutzt(e)
	match wunsch:
		"lang": return e["laenge"] > 0.9
		"kurz": return e["laenge"] < 0.42
		"dunkel": return Entwurf.helligkeit(e) < 0.24
		"hell": return Entwurf.helligkeit(e) > 0.62
		"funkelt": return 5 in da or _zahl(e, ["strass", "perle"]) > 0
		"tasche": return _zahl(e, ["tasche"]) > 0
		"gestickt": return _zahl(e, ["stich", "borte"]) > 0
		"knoepfe": return _zahl(e, ["knopf"]) >= 3
		"sterne": return _zahl(e, ["stern"]) >= 3
		"perlen": return _zahl(e, ["perle"]) > 0
		"reich": return e["details"].size() >= 10
		"rot": return _farbe(e, ["a3121f", "4d0c1c"])
		"gruen": return _farbe(e, ["0f5a41", "10302a", "93a488", "10382f"])
		"weltraum": return _farbe(e, ["b4b8c0", "101a3c", "141d42"])
		"aermel": return e["aermel"] != "ohne" and e["ober"] != "neck"
		"armfrei": return e["aermel"] in ["ohne", "fluegel", "kurz", "puff"] or e["ober"] == "neck"
		"guertel": return e["guertel"] != "ohne"
		"hose": return Entwurf.ist_hose(e)
		"zart": return 4 in da or 8 in da
		"weit": return not Entwurf.ist_hose(e) and Entwurf.UNTEN[e["unten"]].get("weite", 0.0) * Entwurf.wie_weit(e) > 0.26
		"ruecken": return e["ruecken"] > 0.68
		"muster": return not str(st["ober"]["muster"]).is_empty() or not str(st["unten"]["muster"]).is_empty()
		"samt": return 1 in da
		"seide": return st["unten"]["stoff"] == 2
		"leder": return 6 in da
		"pailletten": return st["ober"]["stoff"] == 5 and st["unten"]["stoff"] == 5
		"kragen": return e["ober"] == "kragen"
		"schulter": return e.get("frei", "") in ["links", "rechts"] or (e["ober"] == "schulter" and e.get("frei", "") == "")
		"schleppe": return (e["schleppe"] > 0.5 and not Entwurf.ist_hose(e)) or e["ueber"] == "schleppe"
		"ueberwurf": return e["ueber"] != "ohne"
		"ballkleid": return e["unten"] == "ball"
	return true


# ---------- Der Aufstieg ----------

const ORTE := [
	{"name": "Die Dachkammer", "bild": "male", "zeile": "MODE AUS DER DACHKAMMER", "preis": 0, "text": "Hier fängt alles an."},
	{"name": "Der Laden an der Ecke", "bild": "laden", "zeile": "MODE VON DER ECKE", "preis": 100, "text": "Mit Schaufenster! Alle können hereinschauen."},
	{"name": "Der Salon am Park", "bild": "salon", "zeile": "MODE AUS DEM SALON", "preis": 300, "text": "Kronleuchter, Spiegel und sehr viel Marmor."},
	{"name": "Das Modehaus {haus}", "bild": "modehaus", "zeile": "HAUTE COUTURE", "preis": 750, "text": "Ganz oben. Mit eigenem Schriftzug aus Licht."}]
const STUFEN := [["Lehrling", 0], ["Nadelprofi", 60], ["Schneidertalent", 170], ["Meisterhand", 310], ["Couture-Star", 480], ["Legende", 720]]


static func stufe(erfahrung: int) -> int:
	var s := 0
	for i in STUFEN.size():
		if erfahrung >= STUFEN[i][1]:
			s = i
	return s


static func von_hier(ort: int) -> Array:
	return LISTE.filter(func(a): return a["ort"] == ort)


# Umziehen darf Romy, wenn alle Aufträge von hier fertig sind
static func darf_umziehen(stand: Dictionary) -> bool:
	var ort := int(stand["werkstatt"])
	return ort < ORTE.size() - 1 and von_hier(ort).all(func(a): return stand["sterne"].has(a["id"]))


static func naechster(stand: Dictionary) -> Dictionary:   # der erste offene Auftrag
	for a in LISTE:
		if a["ort"] <= int(stand["werkstatt"]) and not stand["sterne"].has(a["id"]):
			return a
	return {}


# Lohn: beim ersten Mal der ganze Betrag plus Naht-Zulage, beim Wiederholen ein Viertel
static func lohn(a: Dictionary, sterne: int, schon_mal: bool) -> int:
	var l := float(a["taler"]) * (1.0 + 0.15 * (sterne - 1))
	return int(round(l * (0.25 if schon_mal else 1.0) / 5.0)) * 5


static func lohn_frei(ort: int, sterne: int) -> int:   # was der Verkauf eines freien Entwurfs bringt
	return int((40 + ort * 40) * (2 + sterne) / 15.0) * 5
