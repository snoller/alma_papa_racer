extends Node
# DIE VERBINDUNG ZUM TIER (Autoload namens "Leben"). Das Tier lebt auf dem Server weiter, auch wenn niemand spielt.
# Der Dienst dazu: web/tier.py. Hier wird nur nachgefragt, wie es ihm geht, und gemeldet, was man tut.
#
# Zum Ausprobieren am Computer:  -- --tier http://127.0.0.1:9081/bestenliste/tier

signal neu(antwort: Dictionary)      # der Zustand z ist frisch. antwort: was meine Tat bewirkt hat ({"art": ...}) oder {}
signal ereignis(e: Dictionary)       # jemand anderes hat gerade etwas getan
signal fehler(text: String)

var code := ""
var z := {}                          # der ganze Zustand, siehe zustand() in web/tier.py
var gewechselt := false
var meine := []                      # Tiere, die dieses Gerät schon kennt (merkt sich der Server mit einem Ausweis-Cookie)
var schau := false                   # alle paar Sekunden nachschauen?

var _uhr := 0.0
var _nr := 0
var _letzte := 0
var _ereignis_nr := -1
var _gemerkt := false


func _ready() -> void:
	if OS.has_feature("web"):
		var js := "(function(){var c=new URLSearchParams(location.search).get('tier')||'';if(/^[0-9]{4}$/.test(c))return c;try{return localStorage.getItem('familientier_code')||''}catch(e){return ''}})()"
		code = str(JavaScriptBridge.eval(js))
		gewechselt = code == "-"   # wollte absichtlich zu einem anderen Tier
		if gewechselt:
			code = ""


func merke(neuer_code: String) -> void:
	code = neuer_code
	_ereignis_nr = -1
	if code.is_empty():
		z = {}
	if OS.has_feature("web"):   # die Startseite der Spielekiste zeigt damit, wie es dem Tier geht
		JavaScriptBridge.eval("try{localStorage.setItem('familientier_code','%s')}catch(e){};history.replaceState(null,'',location.pathname)" % (code if code.is_valid_int() else "-"))


func _process(delta: float) -> void:
	_uhr -= delta
	if schau and _uhr <= 0.0 and not code.is_empty():
		tue("schau")


func _adresse() -> String:
	var args := OS.get_cmdline_user_args()
	var stelle := args.find("--tier")
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	if OS.has_feature("web"):
		return "%s//%s/bestenliste/tier" % [JavaScriptBridge.eval("location.protocol"), JavaScriptBridge.eval("location.host")]
	return ""


# Welche Tiere kennt dieses Gerät schon? danach wird aufgerufen, wenn "meine" gefüllt ist (oder leer bleibt)
func frage_meine(danach: Callable) -> void:
	var url := _adresse()
	var anfrage := HTTPRequest.new()
	anfrage.timeout = 6.0
	anfrage.accept_gzip = false
	add_child(anfrage)
	anfrage.request_completed.connect(func(_e: int, _s: int, _k: PackedStringArray, roh: PackedByteArray):
		anfrage.queue_free()
		var a = JSON.parse_string(roh.get_string_from_utf8())
		meine = a["meine"] if a is Dictionary and a.get("meine") is Array else []
		if danach.is_valid():
			danach.call())
	if url.is_empty() or anfrage.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify({"tu": "meine"})) != OK:
		anfrage.queue_free()
		danach.call_deferred()


# was: siehe TATEN in web/tier.py. danach bekommt {"art": ..., "punkte": ...} oder {"fehler": "..."}
func tue(was: String, daten := {}, danach := Callable()) -> void:
	_uhr = 3.0
	var url := _adresse()
	if url.is_empty():
		_kaputt.call_deferred("Das Tier wohnt auf dem Server. Spiel bitte im Browser.", danach, was)
		return
	_nr += 1
	var nr := _nr
	var inhalt := {"code": code, "name": Spiel.mein_name, "tu": was}
	inhalt.merge(daten)
	var anfrage := HTTPRequest.new()
	anfrage.timeout = 10.0
	anfrage.accept_gzip = false   # der Browser packt schon selbst aus
	add_child(anfrage)
	anfrage.request_completed.connect(func(ergebnis: int, status: int, _kopf: PackedStringArray, roh: PackedByteArray):
		anfrage.queue_free()
		var a = JSON.parse_string(roh.get_string_from_utf8()) if ergebnis == HTTPRequest.RESULT_SUCCESS else null
		if status == 401:
			_kaputt("Bitte lade die Seite neu und melde dich an.", danach, was)
		elif not a is Dictionary:
			_kaputt("Keine Verbindung. Ich versuche es weiter.", danach, was)
		elif a.has("fehler"):
			_kaputt(a["fehler"], danach, was)
		else:
			_da(a, nr, danach))
	if anfrage.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(inhalt)) != OK:
		anfrage.queue_free()
		_kaputt.call_deferred("Keine Verbindung.", danach, was)


func _kaputt(text: String, danach: Callable, was: String) -> void:
	if danach.is_valid():
		danach.call({"fehler": text, "art": ""})
	else:
		fehler.emit(text if was != "schau" or z.is_empty() or not text.begins_with("Keine") else "Keine Verbindung ...")


func _da(a: Dictionary, nr: int, danach: Callable) -> void:
	if code != a["code"] or not _gemerkt:   # auch wer über einen Einladungslink kam, soll beim nächsten Mal gleich hierher finden
		_gemerkt = true
		merke(a["code"])
	if nr > _letzte:   # Antworten können sich überholen: nur die neueste gilt
		_letzte = nr
		z = a
	var antwort: Dictionary = a.get("antwort", {})
	if danach.is_valid():
		danach.call(antwort)
	neu.emit(antwort)
	# Was haben die anderen gemacht, seit ich zuletzt geschaut habe?
	var alte_nr := _ereignis_nr
	for e in a["ereignisse"]:
		if e["nr"] > _ereignis_nr:
			_ereignis_nr = int(e["nr"])
			if alte_nr >= 0 and e["wer"] != Spiel.mein_name:
				ereignis.emit(e)
	if alte_nr < 0:
		_ereignis_nr = maxi(_ereignis_nr, 0)
