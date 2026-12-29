extends RefCounted
# EIN COMPUTER-GAST: isst, spickt, petzt, stellt Anträge und stimmt ab.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var mut := 0.5         # wie oft und wie lange er aufs Handy schaut
var adlerauge := 0.4   # wie gut er andere erwischt
const AUSREDEN := ["Meine Katze hat mir geschrieben.", "Ich muss nachsehen, ob es in die Suppe regnet.",
	"Ich brauche Licht, um die Erbsen zu finden.", "Mein Akku hat auch Hunger.", "Ich will den Nachtisch fotografieren.",
	"Ich muss stoppen, wie lange ich kaue.", "Ich suche ein Rezept gegen Brokkoli.", "Wir brauchen dringend Tischmusik.",
	"Mein Handy hat heute Geburtstag.", "Ich muss Opas Witz im Lexikon nachschlagen."]
# ================================================================

var _spickt_noch := 0.0
var _merkt := 0.0
var _will_antrag := randf_range(12.0, 60.0)
var _denkt := 0.0


func schritt(p, platz: int, delta: float) -> void:
	var g: Dictionary = p.tisch[platz]
	if g["handy"] >= 0.0:
		_spickt_noch -= delta
		# Oma hebt den Kopf? Schnell weg damit (wenn man es merkt)
		if p.oma["wen"] == platz and p.oma["phase"] == 1 and g["erlaubt"] <= 0.0 and randf() < delta * 2.2:
			_spickt_noch = 0.0
		if _spickt_noch <= 0.0:
			p.tue(platz, "handy", {"an": false})
		elif randf() < delta * 1.5:
			p.tue(platz, "herz", {})
		return
	if randf() < delta * 2.6:
		p.tue(platz, "happs", {})
	var lust := 0.05 + 0.13 * mut
	if g["nachricht"] > 0.0 or g["geschafft"] >= p.portionen:
		lust += 0.2
	if g["erlaubt"] > 1.0:
		lust = 3.0
	elif p.oma["wen"] == platz:
		lust = 0.0
	if g["korb"] <= 0.0 and randf() < lust * delta:
		_spickt_noch = g["erlaubt"] - 0.3 if g["erlaubt"] > 1.0 else randf_range(1.0, 2.0 + 5.0 * mut)
		p.tue(platz, "handy", {"an": true})
	# Leuchtet da ein Gesicht?
	_merkt -= delta
	if _merkt <= 0.0:
		_merkt = 0.5
		for i in p.tisch.size():
			var o: Dictionary = p.tisch[i]
			if i != platz and o["handy"] > 1.2 and o["erlaubt"] <= 0.0 and randf() < adlerauge * minf(o["handy"] / 5.0, 1.0) * (1.6 if p.dunkel > 0.0 else 1.0) * 0.9 / p.tisch.size():
				p.tue(platz, "petz", {"platz": i})
				break
		if randf() < 0.003:   # Verguckt!
			p.tue(platz, "petz", {"platz": randi() % p.tisch.size()})
	_will_antrag -= delta
	if _will_antrag <= 0.0:
		_will_antrag = randf_range(70.0, 160.0)
		p.tue(platz, "antrag", {"text": AUSREDEN.pick_random(), "alle": randf() < 0.5})


func stimme(p, platz: int, delta: float) -> void:
	if p.antrag["stimmen"].has(platz) or p.antrag["platz"] == platz:
		_denkt = randf_range(1.5, 5.0)
		return
	_denkt -= delta
	if _denkt <= 0.0:
		# Für alle sagt man eher Ja. Und wer sich Mühe mit der Ausrede gibt, hat bessere Karten
		var ja := 0.35 + (0.35 if p.antrag["alle"] else 0.0) + minf(p.antrag["text"].length() / 300.0, 0.2)
		p.tue(platz, "stimme", {"ja": randf() < ja})
