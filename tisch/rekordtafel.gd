extends Control
# DIE REKORD-TAFEL nach dem Spiel (in allen Handy-Spielen gleich): Wo stehe ich, wen kann ich als Nächstes schlagen?
# Links "Diese Woche", rechts "Für immer". Gezeigt werden die ersten drei und die Plätze rund um meinen.
#
#   Rekordtafel.oeffne(knoepfe, antwort, Spiel.mein_name, 269)     # antwort kommt von Bestenliste.melde()

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")

const GOLD := Color("ffd21f")
const MEDAILLEN := [Color("ffd21f"), Color("dfe7f5"), Color("f0a060")]

var _antwort := {}
var _name := ""
var _ergebnis := 0
var _unter_titel := ""
var _uhr := 0.0
var _konfetti := []
var _weiter: Button


# Legt die Tafel über die Knöpfe. titel: steht klein über allem, z.B. der Name der Strecke
static func oeffne(knoepfe: Control, antwort: Dictionary, name: String, ergebnis: int, titel := "") -> void:
	var tafel = load("res://rekordtafel.gd").new()
	tafel._antwort = antwort
	tafel._name = name
	tafel._ergebnis = ergebnis
	tafel._unter_titel = titel
	knoepfe.get_parent().add_child(tafel)


func _ready() -> void:
	# Füllt den ganzen Bildschirm, auch auf breiten Handys (die Knöpfe liegen in einem 1280x720-Feld in der Mitte)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var neuer_rekord := _rekord()
	_weiter = UI.knopf(self, "Weiter", Rect2(460, 616, 360, 86), Color("ff4f79"), 42, queue_free)
	_weiter.disabled = true   # erst nach einem Moment, damit niemand die Tafel aus Versehen wegtippt
	if neuer_rekord or _wochen_rekord() or _antwort.get("verbessert", false):
		for i in 90 if neuer_rekord else 36:
			_konfetti.append([Vector2(randf_range(-150, 1430), randf_range(-700, -10)), Vector2(randf_range(-40, 40), randf_range(130, 320)),
				Color.from_hsv(randf(), 0.65, 1.0), randf_range(6, 13)])
		Spiel.ton("sieg" if ResourceLoader.exists("res://sounds/sieg.wav") else "jubel")
		Spiel.brumm(200)


func _rekord() -> bool:
	return _antwort.get("verbessert", false) and int(_antwort.get("platz", 0)) == 1


func _wochen_rekord() -> bool:
	var woche: Dictionary = _antwort.get("woche", {})
	return woche.get("verbessert", false) and int(woche.get("platz", 0)) == 1


func _process(delta: float) -> void:
	_uhr += delta
	_weiter.disabled = _uhr < 0.8
	position = (get_viewport_rect().size - Vector2(1280, 720)) / 2.0
	for k in _konfetti:
		k[0] += k[1] * delta
		if k[0].y > 760.0:
			k[0].y = -20.0
	queue_redraw()


func _draw() -> void:
	var a := minf(_uhr * 4.0, 1.0)
	draw_rect(Rect2(-600, -200, 2480, 1120), Color(0.07, 0.04, 0.16, 0.9 * a))
	for i in 16 if _rekord() else 0:   # goldene Strahlen beim Rekord
		var w := i * TAU / 16.0 + _uhr * 0.25
		draw_colored_polygon(PackedVector2Array([Vector2(640, 70), Vector2(640, 70) + Vector2.from_angle(w) * 1300.0, Vector2(640, 70) + Vector2.from_angle(w + 0.16) * 1300.0]), Color(1, 0.82, 0.2, 0.09))
	var platz := int(_antwort.get("platz", 0))
	var titel := "NEUER REKORD!" if _rekord() else ("Rekord der Woche!" if _wochen_rekord() else ("Neue Bestleistung!" if _antwort.get("verbessert", false) else "Bestenliste"))
	var puls := 1.0 + (0.05 * sin(_uhr * 6.0) if _rekord() else 0.0)
	Maler.text(self, Vector2(640, 82), titel, int((78 if _rekord() else 60) * puls * minf(0.5 + _uhr * 3.0, 1.0)), GOLD, 1280)
	var text := "Dein Ergebnis: %s" % Bestenliste.zeige(_ergebnis)
	var vorher = _antwort.get("vorher")
	if vorher != null:
		text += "     Bisher: %s" % Bestenliste.zeige(vorher) if _antwort.get("verbessert", false) else "     Deine Bestleistung: %s" % Bestenliste.zeige(vorher)
	if not _unter_titel.is_empty():
		text = _unter_titel + "     " + text
	Maler.text(self, Vector2(640, 126), text, 27, Color.WHITE, 1280)
	_male_liste(Vector2(60, 146), "Diese Woche", _antwort.get("woche", {}), 0.25)
	_male_liste(Vector2(660, 146), "Für immer", _antwort, 0.45)
	Maler.text(self, Vector2(640, 596), _ansporn(platz), 29, Color("9dff8a"), 1280)
	for k in _konfetti:
		draw_rect(Rect2(k[0], Vector2(k[3], k[3] * (0.35 + 0.65 * absf(sin(_uhr * 5.0 + k[3]))))), k[2])


# Was fehlt noch bis zum nächsten Platz?
func _ansporn(platz: int) -> String:
	var liste: Array = _antwort.get("liste", [])
	if platz == 1:
		return "Du bist auf Platz 1! Wer schafft es, dich zu schlagen?" if liste.size() > 1 else "Platz 1! Jetzt müssen die anderen erst mal nachziehen."
	if platz < 2 or platz - 2 >= liste.size() or platz - 1 >= liste.size():
		return "Spiel weiter und kletter nach oben!"
	var vor: Dictionary = liste[platz - 2]
	var fehlt := absf(vor["punkte"] - liste[platz - 1]["punkte"])
	if Bestenliste.WENIGER_IST_BESSER:
		return ("Nur noch %.2f Sekunden bis Platz %d (%s)!" % [fehlt / 100.0 + 0.01, platz - 1, vor["name"]]).replace(".", ",")
	return "Nur noch %d Punkte bis Platz %d (%s)!" % [int(fehlt) + 1, platz - 1, vor["name"]]


func _male_liste(o: Vector2, titel: String, daten: Dictionary, ab: float) -> void:
	draw_style_box(UI.kasten(Color(0.2, 0.13, 0.36, 0.95), 26, Color(1, 1, 1, 0.35), 3), Rect2(o, Vector2(560, 412)))
	Maler.text(self, o + Vector2(280, 42), titel, 30, GOLD, 540)
	var liste: Array = daten.get("liste", [])
	var platz := int(daten.get("platz", 0))
	# Die ersten drei, dann die Plätze um mich herum. Dazwischen drei Pünktchen
	var zeilen := []
	for i in mini(3, liste.size()):
		zeilen.append(i)
	for i in range(maxi(platz - 2, 3), liste.size()):
		if zeilen.size() < 6:
			zeilen.append(i)
	if zeilen.size() < 6:   # noch Platz: einfach von oben auffüllen
		zeilen = range(mini(6, liste.size()))
	if zeilen.is_empty():
		Maler.text(self, o + Vector2(280, 220), "Noch niemand", 28, Color(1, 1, 1, 0.7), 540)
	for n in zeilen.size():
		var i: int = zeilen[n]
		var e: Dictionary = liste[i]
		var meins: bool = i + 1 == platz and e["name"].to_lower() == _name.to_lower()
		var da := clampf((_uhr - ab - (zeilen.size() - n) * 0.12) * 4.0, 0.0, 1.0)
		if da <= 0.0:
			continue
		var y := 58.0 + n * 58.0
		var r := Rect2(o + Vector2(14 + (1.0 - da) * 60.0, y), Vector2(532, 51))
		if n > 0 and i > zeilen[n - 1] + 1:
			for k in 3:
				draw_circle(o + Vector2(264 + k * 16, y - 3.5), 2.5, Color(1, 1, 1, 0.7))
		if meins:
			draw_style_box(UI.kasten(Color("ff4f79"), 14, Color.WHITE, 3 + int(1.5 + 1.5 * sin(_uhr * 7.0))), r)
		else:
			draw_style_box(UI.kasten(Color(1, 1, 1, 0.09), 14, Color(1, 1, 1, 0.14), 1), r)
		var m := r.position + Vector2(32, 25.5)
		if i < 3:
			draw_circle(m, 18, MEDAILLEN[i].darkened(0.35))
			draw_circle(m, 15.5, MEDAILLEN[i])
			draw_string(ThemeDB.fallback_font, m + Vector2(-20, 8), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 23, Color("3a2050"))
		else:
			Maler.text(self, m + Vector2(0, 9), "%d." % (i + 1), 24, Color.WHITE, 60)
		Maler.text(self, r.position + Vector2(66, 35), e["name"], 28, Color.WHITE if meins or i > 0 else GOLD)
		Maler.text(self, r.position + Vector2(454, 36), Bestenliste.zeige(e["punkte"]), 30, Color("9dff8a") if not meins else Color.WHITE, 150)
