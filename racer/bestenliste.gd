extends Node
# DIE GEMEINSAME BESTENLISTE (Autoload namens "Bestenliste"). Beim Racer hat jede Strecke ihre eigene Liste mit den schnellsten Runden.
# Pro Name zählt das beste Ergebnis. Der Dienst auf dem Server: web/bestenliste_server.py
#
# Zum Ausprobieren am Computer:  -- --bestenliste http://127.0.0.1:9081/bestenliste/spiel

const SPIEL := "racer"   # dahinter kommt die Nummer der Strecke, z.B. "racer-1"

signal neu(antwort: Dictionary)   # {"liste", "platz", "verbessert"} oder {"fehler": "..."}

var liste := []                   # [{"name", "punkte", "datum"}], beste zuerst


func _adresse() -> String:
	var args := OS.get_cmdline_user_args()
	var stelle := args.find("--bestenliste")
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	if OS.has_feature("web"):
		return "%s//%s/bestenliste/spiel" % [JavaScriptBridge.eval("location.protocol"), JavaScriptBridge.eval("location.host")]
	return ""   # ohne Browser fehlt die Anmeldung


func hole(strecke: int) -> void:
	_frage(_adresse() + "?spiel=%s-%d" % [SPIEL, strecke + 1], HTTPClient.METHOD_GET, "")


# punkte = Rundenzeit in Hundertstelsekunden
func melde(strecke: int, name: String, punkte: int) -> void:
	_frage(_adresse(), HTTPClient.METHOD_POST, JSON.stringify({"spiel": "%s-%d" % [SPIEL, strecke + 1], "name": name, "punkte": punkte}))


func _frage(url: String, wie: HTTPClient.Method, inhalt: String) -> void:
	if not url.begins_with("http"):
		neu.emit.call_deferred({"fehler": "Die Bestenliste gibt es nur im Browser."})
		return
	var anfrage := HTTPRequest.new()
	anfrage.timeout = 8.0
	add_child(anfrage)
	anfrage.request_completed.connect(func(ergebnis: int, code: int, _kopf: PackedStringArray, daten: PackedByteArray):
		anfrage.queue_free()
		var antwort = JSON.parse_string(daten.get_string_from_utf8()) if ergebnis == HTTPRequest.RESULT_SUCCESS and code == 200 else null
		if antwort is Dictionary and antwort.get("liste") is Array:
			liste = antwort["liste"]
			neu.emit(antwort)
		else:
			neu.emit({"fehler": "Zu viele Einträge, warte kurz." if code == 429 else "Die Bestenliste antwortet nicht."}))
	if anfrage.request(url, ["Content-Type: application/json"], wie, inhalt) != OK:
		anfrage.queue_free()
		neu.emit.call_deferred({"fehler": "Die Bestenliste antwortet nicht."})
