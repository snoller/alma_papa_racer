extends RefCounted
# PIXEL-BILDER aus dem Ordner bilder/ (Paket "Pixel Art Ancient Egypt").
# Aufruf z.B.: Bilder.male(self, "palme", Vector2(300, 400), 160)
#   -> malt eine Palme, die unten bei (300, 400) steht und 160 Pixel hoch ist.
# Wer malt, sollte texture_filter = TEXTURE_FILTER_NEAREST haben, damit die Pixel scharf bleiben.
#
# Eigene Bilder dazu? PNG in bilder/ legen und unten bei BILDER eintragen.

# Name -> [Datei, Ausschnitt]. Ausschnitt Rect2() = das ganze Bild.
const BILDER := {
	"sphinx": ["res://bilder/sphinx.png", Rect2()],
	"ammit": ["res://bilder/ammit.webp", Rect2()],   # schaut nach links
	"anubis": ["res://bilder/anubis.png", Rect2()],   # schaut nach links
	"thot": ["res://bilder/thot.png", Rect2()],       # schaut nach links
	"osiris": ["res://bilder/osiris.png", Rect2()],   # schaut nach links
	# Figuren aus dem Wandfries (schauen alle nach rechts)
	"frau_rosa": ["res://bilder/frau_rosa.png", Rect2()],
	"frau_rot": ["res://bilder/frau_rot.png", Rect2()],
	"pharao": ["res://bilder/pharao.png", Rect2()],
	"opfertraeger": ["res://bilder/opfertraeger.png", Rect2()],
	"obelisk": ["res://bilder/obelisk.png", Rect2()],
	"pyramide": ["res://bilder/pyramide.png", Rect2()],
	"pyramide_tuer": ["res://bilder/pyramide_tuer.png", Rect2()],
	"palme": ["res://bilder/umgebung.png", Rect2(100, 350, 390, 200)],        # nur die Krone mit Stamm-Anfang
	"palme_ganz": ["res://bilder/umgebung.png", Rect2(100, 350, 390, 520)],
	"vase_rot": ["res://bilder/vasen.png", Rect2(0, 0, 64, 64)],
	"vase_blau": ["res://bilder/vasen.png", Rect2(64, 0, 64, 64)],
	"vase_orange": ["res://bilder/vasen.png", Rect2(0, 64, 64, 64)],
	"vase_gruen": ["res://bilder/vasen.png", Rect2(64, 64, 64, 64)],
	"hieroglyphen": ["res://bilder/umgebung.png", Rect2(30, 60, 420, 250)],
}

static var _cache := {}


# Liefert [Textur, Ausschnitt ohne durchsichtigen Rand]
static func _hole(name: String) -> Array:
	if _cache.has(name):
		return _cache[name]
	var eintrag: Array = BILDER[name]
	var textur: Texture2D = load(eintrag[0])
	var ausschnitt: Rect2 = eintrag[1]
	if ausschnitt == Rect2():
		ausschnitt = Rect2(Vector2.ZERO, textur.get_size())
	var bild := textur.get_image()
	if bild != null:
		var benutzt := bild.get_region(Rect2i(ausschnitt)).get_used_rect()
		if benutzt.size.x > 0:
			ausschnitt = Rect2(ausschnitt.position + Vector2(benutzt.position), Vector2(benutzt.size))
	_cache[name] = [textur, ausschnitt]
	return _cache[name]


# Malt das Bild so, dass es unten mittig bei "fuss" steht und "hoehe" hoch ist.
static func male(ci: CanvasItem, name: String, fuss: Vector2, hoehe: float, spiegeln := false, farbe := Color.WHITE) -> void:
	var t := _hole(name)
	var ausschnitt: Rect2 = t[1]
	var breite := ausschnitt.size.x * hoehe / ausschnitt.size.y
	var ziel := Rect2(fuss - Vector2(breite / 2.0, hoehe), Vector2(breite, hoehe))
	if spiegeln:
		ziel = Rect2(ziel.position, Vector2(-breite, hoehe))   # (negative Breite = gespiegelt, Godot malt trotzdem ab position nach rechts)
	ci.draw_texture_rect_region(t[0], ziel, ausschnitt, farbe)


# Wie breit wird das Bild bei dieser Höhe?
static func breite(name: String, hoehe: float) -> float:
	var ausschnitt: Rect2 = _hole(name)[1]
	return ausschnitt.size.x * hoehe / ausschnitt.size.y


# Malt nur den oberen Teil (anteil 0.4 = die oberen 40 %) genau dort, wo male() das ganze Bild malen würde.
# Praktisch für Baumkronen, die ÜBER den Figuren liegen sollen.
static func male_oben(ci: CanvasItem, name: String, fuss: Vector2, hoehe: float, anteil: float) -> void:
	var t := _hole(name)
	var ausschnitt: Rect2 = t[1]
	var breite := ausschnitt.size.x * hoehe / ausschnitt.size.y
	var ziel := Rect2(fuss - Vector2(breite / 2.0, hoehe), Vector2(breite, hoehe * anteil))
	var quelle := Rect2(ausschnitt.position, Vector2(ausschnitt.size.x, ausschnitt.size.y * anteil))
	ci.draw_texture_rect_region(t[0], ziel, quelle)
