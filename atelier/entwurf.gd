extends RefCounted
# DER ENTWURF: Was hat Romy gezeichnet? Hier stehen alle Schnitte, Stoffe und Farben, und wie daraus Regler für die Formeln werden.
# Neue Schnitte sind schnell gemacht: einfach eine Zeile dazu und mit den Zahlen spielen!

const Muster := preload("res://muster.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const OBER := {
	"herz": {"name": "Herz", "nr": 2}, "traeger": {"name": "Spaghettiträger", "nr": 8}, "v": {"name": "V-Ausschnitt", "nr": 0}, "rund": {"name": "Rundhals", "nr": 1},
	"boot": {"name": "U-Boot", "nr": 3}, "carmen": {"name": "Carmen", "nr": 7}, "schulter": {"name": "Eine Schulter", "nr": 5}, "neck": {"name": "Neckholder", "nr": 4}, "kragen": {"name": "Stehkragen", "nr": 6}}
const AERMEL := {
	"ohne": {"name": "Ohne"}, "fluegel": {"name": "Flügel", "lang": 0.24, "oben": 0.55, "unten": 0.55}, "kurz": {"name": "Kurz", "lang": 0.36, "unten": 0.16},
	"puff": {"name": "Puff", "lang": 0.40, "oben": 1.05, "mitte": 0.7, "bund": 0.85}, "lang": {"name": "Schmal", "lang": 1.0}, "keule": {"name": "Keule", "lang": 1.0, "oben": 1.05},
	"ballon": {"name": "Ballon", "lang": 0.97, "mitte": 1.0, "unten": 0.45, "bund": 0.92}, "trompete": {"name": "Trompete", "lang": 0.96, "unten": 1.0}}
# lang: vorgeschlagene Länge (0 = sehr kurz, 1 = bis zum Boden)
const UNTEN := {
	"bleistift": {"name": "Bleistift", "lang": 0.40, "weite": 0.006, "form": 1.6, "eng": 0.012, "falten": 0.12, "zahl": 7},
	"a": {"name": "A-Linie", "lang": 0.45, "weite": 0.17, "form": 1.15, "falten": 0.45, "zahl": 10},
	"teller": {"name": "Tellerrock", "lang": 0.36, "weite": 0.29, "form": 0.85, "falten": 0.7, "zahl": 12},
	"ball": {"name": "Ballkleid", "lang": 1.0, "weite": 0.50, "form": 0.58, "falten": 0.75, "zahl": 15},
	"meer": {"name": "Meerjungfrau", "lang": 1.0, "weite": 0.36, "form": 5.0, "eng": 0.014, "falten": 0.7, "zahl": 10},
	"fluss": {"name": "Fließend", "lang": 1.0, "weite": 0.22, "form": 1.25, "falten": 0.62, "zahl": 9},
	"stufen": {"name": "Volants", "lang": 0.72, "weite": 0.27, "form": 0.9, "falten": 0.75, "zahl": 13, "stufen": 3},
	"plissee": {"name": "Plissee", "lang": 0.55, "weite": 0.15, "form": 1.05, "falten": 0.9, "zahl": 18, "plissee": 1.0},
	"zigarette": {"name": "Zigarette", "hose": true, "lang": 0.84, "oben": 0.15, "unten": 0.02},
	"marlene": {"name": "Marlene", "hose": true, "lang": 1.0, "oben": 0.6, "unten": 0.46},
	"schlag": {"name": "Schlaghose", "hose": true, "lang": 1.0, "oben": 0.10, "unten": 0.34},
	"shorts": {"name": "Shorts", "hose": true, "lang": 0.16, "oben": 0.7, "unten": 0.9}}
const UEBER := {"ohne": {"name": "Ohne"}, "hauch": {"name": "Ein Hauch", "lagen": 1, "weite": 0.05}, "wolke": {"name": "Wolke", "lagen": 3, "weite": 0.15}, "schleppe": {"name": "Schleppe", "lagen": 2, "weite": 0.08, "hinten": 0.45}}
const GUERTEL := {"ohne": {"name": "Ohne"}, "band": {"name": "Band"}, "breit": {"name": "Mieder"}}

const STOFFE := [
	{"name": "Baumwolle", "farbe": "efe6d6"}, {"name": "Samt", "farbe": "4a0d20"}, {"name": "Seide", "farbe": "d9c39a"}, {"name": "Jeans", "farbe": "2b4470"}, {"name": "Tüll", "farbe": "e8d8dc"},
	{"name": "Pailletten", "farbe": "b8923a"}, {"name": "Leder", "farbe": "1a171c"}, {"name": "Tweed", "farbe": "8a7a6a"}, {"name": "Spitze", "farbe": "fffaf2"}]
const FARBEN := [
	["Elfenbein", "f3ebdc"], ["Champagner", "dcc7a0"], ["Puder", "e4bfb4"], ["Altrosa", "b9737a"], ["Fuchsia", "c21a66"], ["Karmin", "a3121f"], ["Bordeaux", "4d0c1c"], ["Aubergine", "3a1436"],
	["Cognac", "9a5424"], ["Kupfer", "b06a3c"], ["Gold", "bd9238"], ["Zitrone", "e6cf4a"], ["Salbei", "93a488"], ["Smaragd", "0f5a41"], ["Flaschengrün", "10302a"], ["Türkis", "2a9a9c"],
	["Himmel", "9fc4dd"], ["Kobalt", "1c3fae"], ["Nachtblau", "101a3c"], ["Flieder", "b4a2d2"], ["Silber", "b4b8c0"], ["Taube", "77757c"], ["Anthrazit", "2c2a30"], ["Schwarz", "0e0c10"]]
const HAUT := ["f6dcc8", "ecc1a2", "d49e79", "b07750", "85523a", "573223"]
const HAARE := [["Chignon", 0], ["Bob", 1], ["Lang", 2], ["Locken", 3], ["Pixie", 4]]
const HAARFARBEN := ["15100f", "3a2016", "6b3418", "a3401a", "c79a5c", "ead9b6", "b9b6b8", "8a2f52"]
# ================================================================

# Die fünf Reste aus der Dachkammer: beim Geheimauftrag liegen sie ganz oben
const RESTE := [
	{"name": "Omas Samtvorhang", "stoff": 1, "farbe": "10382f"}, {"name": "Opas Smokingfutter", "stoff": 2, "farbe": "141d42"}, {"name": "Eine alte Jeans", "stoff": 3, "farbe": "2b4470"},
	{"name": "Die Tüllgardine", "stoff": 4, "farbe": "efe6d8"}, {"name": "Zirkus-Glitzer", "stoff": 5, "farbe": "b08428"}]


static func neuer_stoff(nr: int, farbe := "") -> Dictionary:
	return {"stoff": nr, "farbe": farbe if not farbe.is_empty() else STOFFE[nr]["farbe"], "farbe2": "17131a", "farbe3": "a3121f", "muster": "", "gross": 0.45}


static func neu() -> Dictionary:
	return {"name": "", "ober": "herz", "tief": 0.4, "ruecken": 0.35, "locker": 0.0, "aermel": "ohne", "unten": "a", "laenge": 0.45, "weite": 0.5, "falten": 0.5, "schlitz": 0.0, "schleppe": 0.0,
		"ueber": "ohne", "guertel": "ohne", "details": [], "model": {"haut": 2, "haar": 0, "haarfarbe": 0, "lippen": "a3121f", "schuhe": "0e0c10"},
		"stoffe": {"ober": neuer_stoff(0), "unten": neuer_stoff(0), "aermel": neuer_stoff(0), "ueber": neuer_stoff(4), "guertel": neuer_stoff(2, "0e0c10")}}


static func ist_hose(e: Dictionary) -> bool:
	return UNTEN[e["unten"]].has("hose")


static func saum_hoehe(e: Dictionary) -> float:   # über dem Boden, in Metern
	return lerpf(0.86, 0.015, e["laenge"])


# Kurze Röcke brauchen weniger Weite, sonst stehen sie ab wie ein Teller
static func wie_weit(e: Dictionary) -> float:
	return lerpf(0.35, 1.65, e["weite"]) * (1.0 if ist_hose(e) else lerpf(0.62, 1.0, clampf(e["laenge"] / 0.5, 0.0, 1.0)))


# Bis zu welcher Höhe sieht man die Beine? (9 = ganz, zum Beispiel bei Tüll oder einem Schlitz)
static func bein_ab(e: Dictionary) -> float:
	if e["schlitz"] > 0.02 or e["stoffe"]["unten"]["stoff"] in [4, 8]:
		return 9.0
	return saum_hoehe(e) + 0.10


# Einen Stoff in Regler übersetzen
static func _stoff_werte(s: Dictionary) -> Dictionary:
	var w := {"stoff": s["stoff"], "farbe": Color(s["farbe"]), "farbe2": Color(s["farbe2"]), "farbe3": Color(s["farbe3"]), "muster_an": 0.0}
	if s["stoff"] == 8:
		w["muster"] = Muster.bild("spitze")
		w["muster_gross"] = lerpf(0.09, 0.30, s["gross"])
	elif not s["muster"].is_empty() and not s["stoff"] in [4, 5]:
		w["muster"] = Muster.bild(s["muster"])
		w["muster_an"] = 1.0
		w["muster_gross"] = lerpf(0.06, 0.42, s["gross"]) * ({"hahnentritt": 0.32, "streifen": 0.6, "vichy": 0.7}.get(s["muster"], 1.0) as float)
	return w


const DICKE := [0.006, 0.007, 0.0045, 0.008, 0.005, 0.0065, 0.007, 0.010, 0.005]


# Der ganze Entwurf als Teile für das Model: Name -> Regler
static func teile(e: Dictionary) -> Dictionary:
	var t := {}
	var st: Dictionary = e["stoffe"]
	var ober := _stoff_werte(st["ober"])
	var dick: float = DICKE[st["ober"]["stoff"]]
	ober.merge({"teil": 10, "abstand": dick, "ausschnitt": OBER[e["ober"]]["nr"], "tief": e["tief"], "ruecken": e["ruecken"], "ober_weit": e["locker"]})
	if st["ober"]["stoff"] in [4, 8]:   # durchsichtige Oberteile bekommen ein Futter
		ober["abstand"] = dick + 0.004
		var futter := {"stoff": 2, "farbe": Color(st["ober"]["farbe"]).lerp(Color("e8d2c0"), 0.35), "muster_an": 0.0, "teil": 10, "abstand": 0.003, "ausschnitt": 2, "tief": 0.6, "ruecken": 0.5, "ober_weit": 0.0}
		if e["ober"] in ["herz", "traeger", "carmen", "neck", "schulter", "v"]:   # hier darf das Futter nicht herausschauen
			futter.merge({"ausschnitt": ober["ausschnitt"], "tief": e["tief"], "ruecken": e["ruecken"]}, true)
		t["futter"] = futter
	t["ober"] = ober
	if e["aermel"] != "ohne" and not e["ober"] in ["neck"]:
		var a: Dictionary = AERMEL[e["aermel"]]
		for s: float in [1.0, -1.0]:
			if e["ober"] == "schulter" and s < 0.0:
				continue
			var w := _stoff_werte(st["aermel"])
			w.merge({"teil": 12, "seite": s, "abstand": DICKE[st["aermel"]["stoff"]], "aermel_lang": a["lang"], "aermel_oben": a.get("oben", 0.0), "aermel_mitte": a.get("mitte", 0.0),
				"aermel_unten": a.get("unten", 0.0), "aermel_bund": a.get("bund", 0.0)})
			t["aermel%d" % s] = w
	var u: Dictionary = UNTEN[e["unten"]]
	var saum := saum_hoehe(e)
	var viel: float = wie_weit(e)
	if u.has("hose"):
		for s: float in [1.0, -1.0]:
			var w := _stoff_werte(st["unten"])
			w.merge({"teil": 13, "seite": s, "abstand": DICKE[st["unten"]["stoff"]], "hose_saum": maxf(saum, 0.03), "hose_oben": u["oben"], "hose_unten": u["unten"] * viel})
			t["hose%d" % s] = w
	else:
		var w := _stoff_werte(st["unten"])
		var r := {"rock_saum": saum, "rock_weite": u["weite"] * viel, "rock_form": float(u["form"]), "rock_eng": u.get("eng", 0.0), "rock_falten": u["falten"] * lerpf(0.15, 1.7, e["falten"]),
			"rock_zahl": float(u["zahl"]), "rock_plissee": u.get("plissee", 0.0), "rock_stufen": float(u.get("stufen", 0)), "rock_hinten": e["schleppe"] * 0.55}
		w.merge(r)
		w.merge({"teil": 11, "abstand": DICKE[st["unten"]["stoff"]], "schlitz": e["schlitz"]})
		if st["unten"]["stoff"] in [4, 8]:
			w["abstand"] = 0.013
			var f := {"stoff": 2, "farbe": Color(st["unten"]["farbe"]).lerp(Color("e8d2c0"), 0.35), "muster_an": 0.0, "teil": 11, "abstand": 0.004, "schlitz": e["schlitz"]}
			f.merge(r)
			f["rock_saum"] = minf(saum + (0.42 if st["unten"]["stoff"] == 4 else 0.02), 0.84)
			f["rock_weite"] = r["rock_weite"] * 0.8
			f["rock_hinten"] = 0.0
			t["rockfutter"] = f
		t["rock"] = w
	if e["ueber"] != "ohne":
		var o: Dictionary = UEBER[e["ueber"]]
		var grund: Dictionary = u if not u.has("hose") else {"weite": 0.24, "form": 1.0, "falten": 0.6, "zahl": 11}
		for i in o["lagen"]:
			var w := _stoff_werte(st["ueber"])
			w.merge({"teil": 11, "abstand": 0.016 + i * 0.004, "lage": float(i + 1), "schlitz": e["schlitz"] if not u.has("hose") else 0.0, "rock_saum": maxf(saum + 0.012 + i * 0.05 - (0.10 if e["ueber"] == "schleppe" else 0.0), 0.018),
				"rock_weite": grund["weite"] * viel + o["weite"] + i * 0.035, "rock_form": lerpf(float(grund["form"]), 1.0, 0.5 if grund["form"] > 2.0 else 0.0), "rock_eng": 0.0, "rock_falten": maxf(grund["falten"], 0.6) * 1.25,
				"rock_zahl": float(grund["zahl"]) + 3.0 - i * 2.0, "rock_plissee": 0.0, "rock_stufen": 0.0, "rock_hinten": o.get("hinten", 0.0) + e["schleppe"] * 0.4})
			t["ueber%d" % i] = w
	if e["guertel"] != "ohne":
		var w := _stoff_werte(st["guertel"])
		w.merge({"teil": 14, "abstand": dick + 0.0075 + e["locker"] * 0.012, "guertel_hoch": 0.030 if e["guertel"] == "band" else 0.085})
		t["guertel"] = w
	return t


# Wie weit müssen die Arme vom Körper weg, damit die Hände nicht im Rock verschwinden?
static func arm_haltung(e: Dictionary) -> Dictionary:
	var weit := 0.0
	var u: Dictionary = UNTEN[e["unten"]]
	if not u.has("hose") or e["ueber"] != "ohne":
		var form: float = u.get("form", 1.0)
		var viel: float = wie_weit(e)
		var saum := saum_hoehe(e)
		var ab := lerpf(1.0, 1.158, clampf((1.5 - form) / 0.7, 0.0, 1.0))
		var t := clampf((ab - 0.90) / maxf(ab - saum, 0.05), 0.0, 1.0)
		weit = (float(u.get("weite", 0.24)) * viel + float(UEBER[e["ueber"]].get("weite", 0.0))) * pow(t, form) + 0.02 * e["falten"]
	return {"arm_b": Vector3(0.212 + weit * 0.42, 1.225 + weit * 0.06, -0.035), "arm_c": Vector3(0.226 + weit * 1.0, 0.99 + weit * 0.22, 0.040 + weit * 0.10)}


# Farbe eines Stoffes im Überblick (für Wünsche wie "dunkel")
static func helligkeit(e: Dictionary) -> float:
	var a := Color(e["stoffe"]["ober"]["farbe"]).get_luminance()
	var b := Color(e["stoffe"]["unten"]["farbe"]).get_luminance()
	return a * 0.4 + b * 0.6


static func benutzt(e: Dictionary) -> Array:   # welche Stoffarten kommen vor?
	var l := [e["stoffe"]["ober"]["stoff"], e["stoffe"]["unten"]["stoff"]]
	if e["aermel"] != "ohne":
		l.append(e["stoffe"]["aermel"]["stoff"])
	if e["ueber"] != "ohne":
		l.append(e["stoffe"]["ueber"]["stoff"])
	if e["guertel"] != "ohne":
		l.append(e["stoffe"]["guertel"]["stoff"])
	return l
