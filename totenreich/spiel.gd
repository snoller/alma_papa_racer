extends Node
# Dieses Skript ist in JEDER Szene da (ein "Autoload" namens Spiel).
# Es kennt die Spieler und merkt sich heimlich alle Taten.
# Thot, der Schreiber der Götter, schreibt alles auf!

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var spieler := [
	{
		"name": "Alma",
		"farbe": Color(0.95, 0.3, 0.6),
		"groesse": 0.85,
		"bart": false,
		"tasten": {"hoch": KEY_W, "runter": KEY_S, "links": KEY_A, "rechts": KEY_D, "aktion": KEY_E},
	},
	{
		"name": "Papa",
		"farbe": Color(0.2, 0.55, 0.95),
		"groesse": 1.0,
		"bart": true,
		"tasten": {"hoch": KEY_UP, "runter": KEY_DOWN, "links": KEY_LEFT, "rechts": KEY_RIGHT, "aktion": KEY_ENTER},
	},
]
# ================================================================

# Thots Buch: für jeden Spieler eine Liste mit Taten
var buch := {}


func neu_anfangen() -> void:
	buch.clear()
	for s in spieler:
		buch[s["name"]] = []


func eintragen(spieler_name: String, notiz: String, bekenntnis: String, gut: bool) -> void:
	buch[spieler_name].append({"notiz": notiz, "bekenntnis": bekenntnis, "gut": gut})


func taten_von(spieler_name: String) -> Array:
	return buch.get(spieler_name, [])


# Schöner Name für eine Taste, z.B. für "[E] Sprechen"
func taste_name(taste: int) -> String:
	match taste:
		KEY_LEFT:
			return "←"
		KEY_RIGHT:
			return "→"
		KEY_UP:
			return "↑"
		KEY_DOWN:
			return "↓"
		KEY_ENTER:
			return "Enter"
	return OS.get_keycode_string(taste)


func ist_taste(gedrueckt: int, erwartet: int) -> bool:
	if gedrueckt == erwartet:
		return true
	# Die Enter-Taste am Ziffernblock zählt auch
	return erwartet == KEY_ENTER and gedrueckt == KEY_KP_ENTER
