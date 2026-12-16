extends RefCounted
# DER ABLAUF DES TOTENGERICHTS
# Hier wird aus Thots Buch ein "Drehbuch" gemacht: eine Liste von Schritten.
# Jeder Schritt sagt, was passiert: welcher Text erscheint, wie schwer das Herz ist,
# welcher Ton kommt und wie lange der Schritt dauert.
# wiegen.gd spielt dieses Drehbuch dann mit Bild und Ton ab.
# (Online schreibt später der Server das Drehbuch und schickt es an beide.)

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var boese_tat_gewicht := 1.0   # so viel schwerer macht eine böse Tat das Herz
var gute_tat_gewicht := 0.5    # so viel leichter macht eine gute Tat das Herz
var sekunden_pro_zeichen := 0.075   # so lange braucht die Stimme ungefähr pro Buchstabe
# ================================================================

# Mögliche Angaben in einem Schritt:
#   "text", "titel", "dauer" (Sekunden), "ton", "musik",
#   "herz" (Gewicht, an dem sich die Waage ausrichtet), "neues_herz" (true),
#   "licht" (true = goldenes Leuchten an, false = aus), "ammit" (true = Ammit frisst),
#   "ende" (true = fertig, jetzt kann man neu starten)


func erstelle(buch: Dictionary, namen: Array) -> Array:
	var schritte := []
	schritte.append({"titel": "Die Halle der zwei Wahrheiten", "musik": "musik_gericht", "ton": "gong",
		"text": "Hier wird entschieden, wer ins ewige Leben darf.", "dauer": 3.0})
	schritte.append({"text": "Auf der rechten Seite der Waage liegt die Feder der Maat.\nSie steht für Wahrheit und Gerechtigkeit.", "dauer": 4.0})

	var ergebnisse := PackedStringArray()
	for nummer in namen.size():
		var name: String = namen[nummer]
		var herz := 0.0
		schritte.append({"titel": Spiel.genitiv(name) + " Herz", "neues_herz": true, "spieler": nummer, "herz": 0.0, "licht": false,
			"text": "Anubis legt %s Herz auf die Waage.\nThot, der Schreiber der Götter, schlägt sein Buch auf." % Spiel.genitiv(name), "dauer": 3.5})

		var taten: Array = buch.get(name, [])
		if taten.is_empty():
			schritte.append({"text": "%s hat den ganzen Tag nichts getan …\nThot findet keine einzige Zeile." % name, "dauer": 3.5})

		for tat in taten:
			schritte.append({"text": "%s: „%s“" % [name, tat["bekenntnis"]], "dauer": 2.2})
			if tat["gut"]:
				herz -= gute_tat_gewicht
				schritte.append({"herz": herz, "ton": "gut", "text": "Thot nickt: „Das stimmt. %s“" % tat["notiz"], "dauer": 2.6})
			else:
				herz += boese_tat_gewicht
				schritte.append({"herz": herz, "ton": "boese", "text": "Thot: „GELOGEN! %s“" % tat["notiz"], "dauer": 3.0})

		schritte.append({"text": "Die Waage schwankt …", "dauer": 2.0})
		if herz <= 0.0:
			schritte.append({"licht": true, "ton": "fanfare", "text": "Das Herz ist leicht wie die Feder!", "dauer": 2.5})
			schritte.append({"text": "Horus nimmt %s an die Hand. Gemeinsam gehen die beiden zu Osiris …" % name, "dauer": 3.0})
			# Das große Tor zum Binsengefilde öffnet sich (Animation in wiegen.gd)
			schritte.append({"tor": nummer, "titel": "Das Binsengefilde", "ton": "tor",
				"text": "Das Tor zum Binsengefilde öffnet sich:\ndas ewige, schöne Land!", "dauer": 10.0})
			ergebnisse.append("%s lebt für immer im Binsengefilde." % name)
		else:
			schritte.append({"text": "Oh oh … das Herz ist schwerer als die Feder!", "dauer": 2.5})
			schritte.append({"ammit": true, "dauer": 2.5})
			schritte.append({"text": "MAMPF! Ammit hat %s Herz verschluckt.\n%s ist für immer verschwunden." % [Spiel.genitiv(name), name], "dauer": 4.0})
			ergebnisse.append("%s wurde von Ammit gefressen." % name)
		schritte.append({"licht": false, "dauer": 0.8})

	schritte.append({"titel": "Das Urteil", "ton": "gong", "ende": true, "dauer": 0.0,
		"text": "\n".join(ergebnisse) + "\n[Leertaste / A] Nochmal leben"})
	_genug_zeit_zum_vorlesen(schritte)
	return schritte


# Jeder Text bleibt mindestens so lange stehen, wie man zum Vorlesen braucht.
# (wiegen.gd wartet zusätzlich, bis die Stimme wirklich fertig ist)
func _genug_zeit_zum_vorlesen(schritte: Array) -> void:
	for schritt in schritte:
		if not schritt.has("text") or schritt.get("ende", false):
			continue
		var gesprochen: String = schritt["text"].get_slice("[", 0)
		var mindestens := 1.2 + gesprochen.length() * sekunden_pro_zeichen
		schritt["dauer"] = maxf(float(schritt["dauer"]), mindestens)
