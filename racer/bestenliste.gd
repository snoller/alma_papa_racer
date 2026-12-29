extends Node
# DIE GEMEINSAME BESTENLISTE (Autoload namens "Bestenliste"). In allen Handy-Spielen gleich, nur die zwei Werte
# hier unten sind verschieden. Pro Name zählt das beste Ergebnis, einmal für immer und einmal für diese Woche.
# Der Dienst auf dem Server: web/bestenliste_server.py
#
# Zum Ausprobieren am Computer:  -- --bestenliste http://127.0.0.1:9081/bestenliste/spiel

const SPIEL := "racer"   # der Zusatz ist die Strecke, z.B. "-1"
const WENIGER_IST_BESSER := true   # true: Zeiten (in Hundertstelsekunden), sonst Punkte

signal neu(antwort: Dictionary)     # {"liste", "woche", dazu nach dem Melden "platz", "verbessert", "vorher"} oder {"fehler"}

var listen := {}                    # Zusatz -> {"liste": [...], "woche": {"liste": [...]}}. Zusatz ist nur beim Racer nicht leer ("-1")


func _adresse() -> String:
	var args := OS.get_cmdline_user_args()
	var stelle := args.find("--bestenliste")
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	if OS.has_feature("web"):
		return "%s//%s/bestenliste/spiel" % [JavaScriptBridge.eval("location.protocol"), JavaScriptBridge.eval("location.host")]
	return ""   # ohne Browser fehlt die Anmeldung


func hole(zusatz := "") -> void:
	_frage(_adresse() + "?spiel=" + SPIEL + zusatz, HTTPClient.METHOD_GET, "", zusatz, Callable())


# danach: wird mit der Antwort aufgerufen (auch bei Fehlern)
func melde(name: String, punkte: int, danach := Callable(), zusatz := "") -> void:
	_frage(_adresse(), HTTPClient.METHOD_POST, JSON.stringify({"spiel": SPIEL + zusatz, "name": name, "punkte": punkte}), zusatz, danach)


# Der Rekord: {"name", "punkte"} oder leer
func rekord(zusatz := "") -> Dictionary:
	var l: Array = listen.get(zusatz, {}).get("liste", [])
	return l[0] if not l.is_empty() else {}


# Mein bester Eintrag: {"platz", "punkte"} oder leer
func meiner(name: String, zusatz := "") -> Dictionary:
	var l: Array = listen.get(zusatz, {}).get("liste", [])
	for i in l.size():
		if l[i]["name"].to_lower() == name.to_lower():
			return {"platz": i + 1, "punkte": l[i]["punkte"]}
	return {}


# Ist das besser als der Rekord?
func schlaegt_rekord(punkte: float, zusatz := "") -> bool:
	var r := rekord(zusatz)
	return not r.is_empty() and besser(punkte, r["punkte"])


static func besser(a: float, b: float) -> bool:
	return a < b if WENIGER_IST_BESSER else a > b


# Wen kann ich als Nächstes schlagen? {"platz", "name", "punkte"} oder leer (dann bin ich schon ganz vorne)
func naechster(punkte: float, zusatz := "") -> Dictionary:
	var l: Array = listen.get(zusatz, {}).get("liste", [])
	for i in range(l.size() - 1, -1, -1):
		if not besser(punkte, l[i]["punkte"]):
			return {"platz": i + 1, "name": l[i]["name"], "punkte": l[i]["punkte"]}
	return {}


# Für Spielszenen: "Rekord: 807 (Alma)" oder "" (wenn noch keiner da ist)
func rekord_text(zusatz := "") -> String:
	var r := rekord(zusatz)
	return "Rekord: %s (%s)" % [zeige(r["punkte"]), r["name"]] if not r.is_empty() else ""


# So wird ein Ergebnis hingeschrieben: "807" oder "0:17.32"
static func zeige(punkte: float) -> String:
	if WENIGER_IST_BESSER:
		return "%d:%05.2f" % [int(punkte / 6000.0), fmod(punkte / 100.0, 60.0)]
	return str(int(punkte))


func _frage(url: String, wie: HTTPClient.Method, inhalt: String, zusatz: String, danach: Callable) -> void:
	var fertig := func(antwort: Dictionary):
		if antwort.get("liste") is Array:
			listen[zusatz] = antwort
		if danach.is_valid():
			danach.call(antwort)
		neu.emit(antwort)
	if not url.begins_with("http"):
		fertig.call_deferred({"fehler": "Die Bestenliste gibt es nur im Browser."})
		return
	var anfrage := HTTPRequest.new()
	anfrage.timeout = 8.0
	add_child(anfrage)
	anfrage.request_completed.connect(func(ergebnis: int, code: int, _kopf: PackedStringArray, daten: PackedByteArray):
		anfrage.queue_free()
		var antwort = JSON.parse_string(daten.get_string_from_utf8()) if ergebnis == HTTPRequest.RESULT_SUCCESS and code == 200 else null
		if antwort is Dictionary and antwort.get("liste") is Array:
			fertig.call(antwort)
		else:
			fertig.call({"fehler": "Zu viele Einträge, warte kurz." if code == 429 else "Die Bestenliste antwortet nicht."}))
	if anfrage.request(url, ["Content-Type: application/json"], wie, inhalt) != OK:
		anfrage.queue_free()
		fertig.call_deferred({"fehler": "Die Bestenliste antwortet nicht."})
