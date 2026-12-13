extends Node2D
# Ein Rennauto. Es fährt, lenkt, bremst und malt sich selbst.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!  Ändere die Zahlen und starte neu.
# ================================================================
var hoechstgeschwindigkeit := 420.0  # wie schnell das Auto maximal fährt
var beschleunigung := 300.0          # wie schnell es schneller wird
var bremskraft := 600.0              # wie stark es bremst
var lenkung := 3.2                   # wie schnell es um die Kurve kommt
var rollwiderstand := 150.0          # wie schnell es ausrollt ohne Gas
var gras_tempo := 0.45               # auf dem Gras: 0.45 = nur knapp halb so schnell
# ================================================================

# Diese Werte setzt das Spiel (main.gd) beim Start:
var spieler_name := ""
var farbe := Color.WHITE
var tasten := {}
var welt_groesse := Vector2(1280, 720)

# Diese Werte ändern sich während des Rennens:
var tempo := 0.0          # aktuelle Geschwindigkeit (negativ = rückwärts)
var auf_gras := false     # steht das Auto gerade im Gras?
var darf_fahren := false  # erst nach dem Countdown!
var runde := 0            # wie viele Runden schon geschafft
var ziel_punkt := 1       # welcher Streckenpunkt als Nächstes angefahren werden muss


func _physics_process(delta: float) -> void:
	# Welche Tasten sind gerade gedrückt?
	var gas := false
	var bremse := false
	var lenk_richtung := 0.0
	if darf_fahren:
		gas = Input.is_key_pressed(tasten["gas"])
		bremse = Input.is_key_pressed(tasten["bremse"])
		if Input.is_key_pressed(tasten["links"]):
			lenk_richtung -= 1.0
		if Input.is_key_pressed(tasten["rechts"]):
			lenk_richtung += 1.0

	# Gas geben, bremsen oder ausrollen
	if gas:
		tempo += beschleunigung * delta
	elif bremse:
		tempo -= bremskraft * delta
	else:
		tempo = move_toward(tempo, 0.0, rollwiderstand * delta)

	# Im Gras wird man langsamer
	var max_tempo := hoechstgeschwindigkeit
	if auf_gras:
		max_tempo = hoechstgeschwindigkeit * gras_tempo
	if tempo > max_tempo:
		tempo = move_toward(tempo, max_tempo, bremskraft * 2.0 * delta)
	tempo = clampf(tempo, -hoechstgeschwindigkeit * 0.4, hoechstgeschwindigkeit)

	# Lenken geht nur, wenn das Auto rollt (wie bei einem echten Auto)
	var lenk_staerke := clampf(tempo / 150.0, -1.0, 1.0)
	rotation += lenk_richtung * lenkung * lenk_staerke * delta

	# Nach vorne fahren (vorne = die Richtung, in die das Auto schaut)
	position += Vector2.RIGHT.rotated(rotation) * tempo * delta

	# Nicht aus der Welt fahren
	position = position.clamp(Vector2(20, 20), welt_groesse - Vector2(20, 20))


func _draw() -> void:
	# Das Auto schaut nach rechts. Es wird mit Rechtecken gemalt.
	var reifen := Color(0.1, 0.1, 0.1)
	draw_rect(Rect2(-18, -15, 10, 6), reifen)   # Reifen hinten links
	draw_rect(Rect2(-18, 9, 10, 6), reifen)     # Reifen hinten rechts
	draw_rect(Rect2(8, -15, 10, 6), reifen)     # Reifen vorne links
	draw_rect(Rect2(8, 9, 10, 6), reifen)       # Reifen vorne rechts
	draw_rect(Rect2(-22, -11, 44, 22), farbe)   # Karosserie
	draw_rect(Rect2(2, -8, 8, 16), Color(0.6, 0.85, 1.0))   # Windschutzscheibe
	draw_rect(Rect2(-16, -8, 6, 16), Color(0.6, 0.85, 1.0)) # Heckscheibe
	draw_rect(Rect2(-22, -3, 44, 6), farbe.lightened(0.5))  # Rennstreifen
