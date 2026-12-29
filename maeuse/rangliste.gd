extends Node
# DIE RANGLISTE zum "Haus des Tages" (Autoload namens "Rangliste").
# Alle Familien bekommen am selben Tag dasselbe Haus und können spielen, wann sie wollen.
# Der Dienst auf dem Server: web/bestenliste_server.py (Adresse /bestenliste/maeuse)
#
# Zum Ausprobieren am Computer:  -- --bestenliste http://127.0.0.1:9081/bestenliste/maeuse

signal neu(antwort: Dictionary)      # {"liste": [...], "platz", "verbessert"}, bei Fehlern {"fehler": "..."}

var liste := []                      # die Familien von heute, beste zuerst


func _adresse() -> String:
	var args := OS.get_cmdline_user_args()
	var stelle := args.find("--bestenliste")
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	if OS.has_feature("web"):
		return "%s//%s/bestenliste/maeuse" % [JavaScriptBridge.eval("location.protocol"), JavaScriptBridge.eval("location.host")]
	return ""   # ohne Browser fehlt die Anmeldung


# Der heutige Tag (Weltzeit, damit er auf allen Geräten gleich ist)
static func heute() -> String:
	return Time.get_date_string_from_system(true)


func hole(tag: String) -> void:
	_frage(_adresse() + "?tag=" + tag, HTTPClient.METHOD_GET, "")


func melde(eintrag: Dictionary) -> void:
	_frage(_adresse(), HTTPClient.METHOD_POST, JSON.stringify(eintrag))


func _frage(url: String, wie: HTTPClient.Method, inhalt: String) -> void:
	if not url.begins_with("http"):
		neu.emit.call_deferred({"fehler": "Die Rangliste gibt es nur im Browser."})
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
			neu.emit({"fehler": "Zu viele Versuche, warte kurz." if code == 429 else "Die Rangliste antwortet nicht."}))
	if anfrage.request(url, ["Content-Type: application/json"], wie, inhalt) != OK:
		anfrage.queue_free()
		neu.emit.call_deferred({"fehler": "Die Rangliste antwortet nicht."})
