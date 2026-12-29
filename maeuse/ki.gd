extends RefCounted
# EINE COMPUTER-FAMILIE. Sie tippt dieselben Sachen an wie du, nur denkt sie zwischendurch nach.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var fleiss := 0.6      # 0 = trödelt, 1 = Putzteufel
var frech := 0.2       # wie oft sie Mäuse zum Nachbarn schmuggelt
var grob := 0.4        # wie oft sie eine Totfalle nimmt
# ================================================================

var _pause := 2.0


func schritt(h, nr: int, delta: float) -> void:
	var p: Dictionary = h.leute[nr]
	if p["arbeit"] >= 0.0 and randf() < delta * 5.0 * fleiss:
		h.auftrag(nr, "tipp", {})
	if not p["auftraege"].is_empty():
		return
	_pause -= delta
	if _pause > 0.0:
		return
	_pause = randf_range(0.3, 2.6 - 1.9 * fleiss)
	if p["traegt"]:
		h.auftrag(nr, "freilassen", {"wo": 1 if randf() < frech else 0})
		return
	for f in h.fallen:
		if f["voll"]:
			h.auftrag(nr, "holen" if f["art"] == "lebend" else "leeren", {"wo": f["id"]})
			return
	# Fallen dorthin, wo Mäuse sind
	if not h.maeuse.is_empty() and h.fallen.size() < 4 and randf() < 0.6:
		var art := 1 if randf() < grob else 0
		if h.vorrat["lebend" if art == 0 else "tot"] > 0:
			var m: Dictionary = h.maeuse.pick_random()
			h.auftrag(nr, "falle", {"wo": art, "x": m["x"] + randf_range(-60, 60), "e": m["nach"]})
			return
	var offen := []
	for i in h.loecher.size():
		if h.loecher[i]["zu"] < 2:
			offen.append(i)
	if not offen.is_empty() and randf() < 0.65:
		h.auftrag(nr, "brett" if randf() < 0.4 + fleiss * 0.5 else "lappen", {"wo": offen.pick_random()})
		return
	if not h.matsch.is_empty():
		h.auftrag(nr, "wischen", {"wo": h.matsch.pick_random()["id"]})
	elif not h.koettel.is_empty():
		h.auftrag(nr, "putzen", {"wo": h.koettel.pick_random()["id"]})
	elif h.taler >= h.deko_kosten:
		h.auftrag(nr, "deko", {"wo": randi() % 27})
