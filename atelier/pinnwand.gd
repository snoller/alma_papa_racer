extends Node
# Hängt ein Titelbild an die Pinnwand der Startseite, dort stimmen alle mit Herzen ab.
# Der Server nimmt nur kleine Päckchen an, darum geht das Bild in Stücken auf die Reise. Der Dienst: web/pinnwand.py
#
# Zum Ausprobieren am Computer:  -- --pinnwand http://127.0.0.1:9191/bestenliste/pinnwand

const STUECK := 3000   # Zeichen pro Päckchen

signal fertig(fehler: String)   # "" = hängt
signal weiter(anteil: float)

var _schluessel := ""


static func adresse() -> String:
	var args := OS.get_cmdline_user_args()
	var stelle := args.find("--pinnwand")
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	if OS.has_feature("web"):
		return "%s//%s/bestenliste/pinnwand" % [JavaScriptBridge.eval("location.protocol"), JavaScriptBridge.eval("location.host")]
	return ""


func haenge_auf(bild: Image, titel: String, wer: String) -> void:
	if adresse().is_empty():
		fertig.emit("Die Pinnwand gibt es nur im Browser.")
		return
	# Dasselbe Zufallswort wie auf der Startseite, damit man den Entwurf dort wieder abnehmen kann
	_schluessel = "nur-zum-ausprobieren"
	if OS.has_feature("web"):
		_schluessel = str(JavaScriptBridge.eval("(function(){try{var s=localStorage.getItem('pinnwand_schluessel')||'';if(s.length<12){s=Array.from(crypto.getRandomValues(new Uint8Array(16)),function(z){return z.toString(16).padStart(2,'0')}).join('');localStorage.setItem('pinnwand_schluessel',s)}return s}catch(e){return ''}})()"))
	bild.resize(420, 560, Image.INTERPOLATE_LANCZOS)
	bild.convert(Image.FORMAT_RGB8)
	var daten := Marshalls.raw_to_base64(bild.save_jpg_to_buffer(0.80))
	var teile := ceili(daten.length() / float(STUECK))
	var a: Dictionary = await _frage({"tu": "entwurf", "name": wer, "titel": titel, "teile": teile})
	for i in teile:
		if a.has("fehler"):
			break
		weiter.emit((i + 1.0) / teile)
		var id: String = a.get("id", "")
		a = await _frage({"tu": "teil", "id": id, "nr": i, "daten": daten.substr(i * STUECK, STUECK)})
		if not a.has("id"):
			a["id"] = id
	fertig.emit(str(a.get("fehler", "")))


func _frage(was: Dictionary) -> Dictionary:
	was["schluessel"] = _schluessel
	var anfrage := HTTPRequest.new()
	anfrage.timeout = 12.0
	anfrage.accept_gzip = false
	add_child(anfrage)
	if anfrage.request(adresse(), ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(was)) != OK:
		anfrage.queue_free()
		return {"fehler": "Keine Verbindung."}
	var e: Array = await anfrage.request_completed
	anfrage.queue_free()
	var a = JSON.parse_string((e[3] as PackedByteArray).get_string_from_utf8())
	return a if a is Dictionary else {"fehler": "Die Pinnwand antwortet nicht."}
