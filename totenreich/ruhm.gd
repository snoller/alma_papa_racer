extends Node
# GEMEINSAME BESTENLISTE (Autoload namens "Ruhm")
# Holt die "Halle der Ewigen" vom Server und schickt neue Punkte hin.
# Im Browser ist der Server die Seite selbst (https://.../bestenliste, mit dem Passwort der Seite).
# Klappt es nicht (z.B. keine Verbindung), zeigt das Spiel einfach die Liste dieses Geräts.
# Der Dienst auf dem Server: web/bestenliste_server.py
#
# Zum Ausprobieren am Computer:  -- --bestenliste http://127.0.0.1:9081/bestenliste

signal liste_da(liste: Array)

const WELT := "https://totenreich.no-net.de/bestenliste"

var welt_liste := []     # die gemeinsame Liste (leer, solange nichts vom Server kam)
var geladen := false


func adresse() -> String:
	var args := OS.get_cmdline_user_args()
	var stelle := args.find("--bestenliste")
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	if OS.has_feature("web"):   # dieselbe Seite, von der das Spiel kommt
		return "%s//%s/bestenliste" % [JavaScriptBridge.eval("location.protocol"), JavaScriptBridge.eval("location.host")]
	var server := str(Spiel.einstellung("server", ""))
	if server.begins_with("wss://"):   # der Server, mit dem man online spielt
		return "https://%s/bestenliste" % server.trim_prefix("wss://").get_slice("/", 0)
	return WELT


# Liste vom Server holen. Wenn sie da ist, kommt das Signal liste_da.
func hole() -> void:
	if Netz.modus == "server":
		return
	var anfrage := HTTPRequest.new()
	anfrage.timeout = 6.0
	add_child(anfrage)
	anfrage.request_completed.connect(_angekommen.bind(anfrage))
	if anfrage.request(adresse()) != OK:
		anfrage.queue_free()


# Neue Punkte an den Server schicken. Die Antwort enthält die neue Liste.
func sende(name: String, punkte: int, sekunden: float, art: String) -> void:
	if Netz.modus == "server":
		return
	var anfrage := HTTPRequest.new()
	anfrage.timeout = 6.0
	add_child(anfrage)
	anfrage.request_completed.connect(_angekommen.bind(anfrage))
	var inhalt := JSON.stringify({"name": name, "punkte": punkte, "zeit": sekunden, "art": art})
	if anfrage.request(adresse(), ["Content-Type: application/json"], HTTPClient.METHOD_POST, inhalt) != OK:
		anfrage.queue_free()


func _angekommen(ergebnis: int, code: int, _kopf: PackedStringArray, inhalt: PackedByteArray, anfrage: HTTPRequest) -> void:
	anfrage.queue_free()
	if ergebnis != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var daten = JSON.parse_string(inhalt.get_string_from_utf8())
	if daten is Dictionary and daten.has("liste"):
		daten = daten["liste"]
	if daten is Array:
		welt_liste = daten
		geladen = true
		liste_da.emit(welt_liste)
