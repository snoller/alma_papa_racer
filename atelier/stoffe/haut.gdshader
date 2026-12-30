shader_type spatial;
render_mode unshaded, cull_disabled;
// Die Figur selbst: glatt und ein wenig glänzend wie eine teure Schaufensterfigur, mit Make-up und Haaren.

#include "res://stoffe/figur.gdshaderinc"
#include "res://stoffe/licht.gdshaderinc"

uniform float richtung = 1.0;
uniform vec3 farbe : source_color = vec3(0.78, 0.55, 0.42);
uniform vec3 lippen : source_color = vec3(0.62, 0.03, 0.07);
uniform vec3 lider : source_color = vec3(0.20, 0.10, 0.10);
uniform float glanz = 0.35;
// Gesicht (die Zahlen dazu stehen in entwurf.gd bei GESICHTER)
uniform float auge = 0.0;          // 0 geschlossen, 1 weit offen
uniform float auge_schraeg = 0.3;  // äußere Augenwinkel nach oben
uniform float zwinkert = 0.0;      // 1 = ein Auge ist zu
uniform float katze = 0.0;         // langer Lidstrich
uniform float wimpern = 0.5;
uniform float laecheln = 0.2;
uniform float zaehne = 0.0;
uniform float voll = 0.5;          // volle Lippen
uniform float braue_hoch = 0.5;
uniform float braue_dick = 0.5;
uniform float sommer = 0.0;        // Sommersprossen
uniform float rouge = 0.5;
uniform float lid_stark = 0.55;
uniform vec3 iris : source_color = vec3(0.25, 0.42, 0.30);
uniform vec3 brauen : source_color = vec3(0.08, 0.05, 0.05);
// Haare: Teil 5 ist die Kappe auf dem Kopf, Teil 6 eine Strähne oder ein Zopf, Teil 7 ein Knoten
uniform float haarart = 0.0;    // Kappe: 0 streng zurück, 1 Bob, 2 lang, 3 Locken, 4 ganz kurz
uniform float pony = 0.0;       // 0 keiner, 1 gerade, 2 Vorhang, 3 Seitenscheitel
uniform float haar_lang = 1.0;
uniform float glatt = 0.0;      // lange Haare: 0 Wellen, 1 spiegelglatt
uniform float kraus = 0.0;      // Locken: 0 groß, 1 winzig (Afro)
uniform float tolle = 0.0;      // vorne hochgeföhnt
uniform vec3 farbe2 : source_color = vec3(0.8, 0.2, 0.5);   // Strähnen und Spitzen
uniform float spitzen = 0.0;
uniform vec3 st_a = vec3(0.0);
uniform vec3 st_b = vec3(0.0);
uniform vec3 st_c = vec3(0.0);
uniform vec3 st_d = vec3(0.0);
uniform vec3 st_r = vec3(0.02, 0.03, 0.01);   // Dicke am Anfang, in der Mitte, am Ende
uniform float flecht = 0.0;
uniform float welle = 0.0;
uniform float ab_hoehe = -9.0;  // für die kleinen Kärtchen: darunter wird nichts gemalt
uniform vec3 k_ort = vec3(0.0);
uniform vec3 k_gross = vec3(0.04);
uniform float dick = 0.0;
uniform float bein_ab = 9.0;       // darüber ist das Bein unter dem Stoff versteckt und wird nicht gemalt
uniform float nur_schwarz = 0.0;   // beim Antippen: verdeckt nur
uniform vec3 waesche : source_color = vec3(0.80, 0.74, 0.66);

varying vec3 v_n;
varying vec3 v_p;
varying vec3 v_w;
varying vec3 v_t;

// Große weiche Locken: rund um den Kopf verteilte Kringel. Gibt Abstand zur Mitte und Richtung darin zurück
vec3 locke(vec2 uv) {
	vec2 zahl = kraus > 0.5 ? vec2(46.0, 27.0) : vec2(20.0, 13.0);
	vec2 q = uv * zahl;
	vec2 z = floor(q);
	vec3 best = vec3(9.0, 0.0, 0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = z + vec2(float(x), float(y));
		vec2 k = vec2(mod(c.x, zahl.x), c.y);
		vec2 o = fract(sin(vec2(dot(k, vec2(12.98, 78.23)), dot(k, vec2(39.34, 11.13)))) * 4375.85) * 0.7 + 0.15;
		vec2 d = q - c - o;
		float l = length(d);
		if (l < best.x) best = vec3(l, atan(d.y, d.x), fract(o.x * 17.0));
	}
	return best;
}

vec3 haar(vec2 uv) {
	vec3 p = kopf(uv, 0.011);
	vec3 m = vec3(0.0, 1.785, 0.012);
	vec3 e = normalize(p - m);
	float hinten = smoothstep(0.35, -0.6, e.z);
	vec2 rundum = normalize(mix(normalize(e.xz + 1e-4), vec2(sin(uv.x * PI2), -cos(uv.x * PI2)), smoothstep(0.45, 0.65, uv.y)));
	vec2 fuell = vec2(max(kopf_breit, 1.0) + 0.10 * wangen, 1.0 + 0.05 * wangen);   // breite Gesichter brauchen mehr Haar an den Seiten
	if (haarart < 0.5) {   // streng zurückgekämmt
		p += e * 0.004 * hinten;
	} else if (haarart < 1.5) {   // Bob: fällt glatt bis zum Kinn
		float t = smoothstep(0.42, 0.95, uv.y);
		p.xz = mix(p.xz, rundum * fuell * vec2(0.095, 0.098) + vec2(0.0, 0.006), smoothstep(0.10, 0.58, uv.y));
		p.y = mix(p.y, 1.785 + 0.05 - (uv.y - 0.42) * 0.31, smoothstep(0.36, 0.52, uv.y));
		p.xz *= 1.0 - 0.16 * smoothstep(0.62, 1.02, uv.y);
		p.z += 0.007 * step(0.5, pony) * step(pony, 1.5) * smoothstep(0.4, 0.9, e.z);
	} else if (haarart < 2.5) {   // lange Wellen
		float w = uv.x * PI2;
		p.xz = mix(p.xz, rundum * fuell * vec2(0.096, 0.097), smoothstep(0.10, 0.56, uv.y));
		p.y = mix(p.y, 1.835 - (uv.y - 0.42) * 0.88 * haar_lang, smoothstep(0.36, 0.5, uv.y));
		float l = smoothstep(0.55, 1.0, uv.y);
		p.z -= 0.045 * l; p.x *= 1.0 + (0.30 - 0.12 * glatt) * l;
		p.xz += rundum * 0.010 * (1.0 - glatt) * (1.0 + 0.5 * step(2.5, pony)) * sin(uv.y * 26.0 + sin(w * 2.0) * 1.4) * smoothstep(0.45, 0.65, uv.y);
		p.z += 0.007 * step(0.5, pony) * step(pony, 1.5) * smoothstep(0.4, 0.9, e.z) * smoothstep(0.62, 0.5, uv.y);
	} else if (haarart < 3.5) {   // große Lockenpracht
		vec3 k = locke(uv);
		p = m + vec3(0.0, 0.026 + 0.016 * kraus, -0.012) + e * vec3(0.138, 0.134, 0.130) * (1.0 + 0.07 * kraus) * (0.90 + 0.16 * (1.0 - 0.62 * kraus) * sqrt(max(1.0 - k.x * k.x * 1.1, 0.0)) + 0.03 * k.z);
	} else {
		p -= e * 0.006;
		float ob = smoothstep(0.35, 0.95, e.y) * smoothstep(-0.5, 0.55, e.z);   // Tolle: vorne hoch und nach hinten geschwungen
		p += tolle * ob * (vec3(0.0, 0.040, 0.010) + e * 0.012) * (0.86 + 0.14 * sin(e.x * 90.0 + e.z * 30.0));
	}
	return p;
}

float zopf_lang() {   // ungefähre Länge, damit alle Zöpfe gleich große Glieder haben
	return (length(st_b - st_a) + length(st_c - st_b) + length(st_d - st_c) + length(st_d - st_a)) * 0.5;
}

vec3 _faden(float t) {
	float s = 1.0 - t;
	return st_a * s * s * s + st_b * 3.0 * s * s * t + st_c * 3.0 * s * t * t + st_d * t * t * t;
}

vec3 straehne(vec2 uv) {
	float t = uv.y, w = uv.x * PI2;
	vec3 r1 = normalize(_faden(t + 0.01) - _faden(t - 0.01) + vec3(0.0, 1e-6, 0.0));
	vec3 q = normalize(cross(r1, vec3(0.13, 0.0, 1.0))), n = cross(q, r1);
	float s = 1.0 - t, r = st_r.x * s * s + st_r.y * 2.0 * s * t + st_r.z * t * t;
	r *= sqrt(clamp(t * 26.0, 0.0, 1.0)) * sqrt(clamp((1.0 - t) * 14.0, 0.0, 1.0));
	vec3 m = _faden(t);
	float lang = zopf_lang();
	m += q * welle * 0.012 * sin(t * 15.0) * t + n * welle * 0.008 * cos(t * 13.0) * t;
	if (flecht > 0.5) {   // geflochten: links und rechts wechseln sich dicke Glieder ab
		float ph = t * lang * 95.0, si = sign(cos(w));
		float glied = pow(abs(sin(ph * 0.5 + si * 0.785 + abs(sin(w)) * 0.9)), 0.55);
		r *= 0.66 + 0.46 * glied - 0.16 * pow(abs(sin(w)), 8.0);
		return m + (q * cos(w) * 1.12 + n * sin(w) * 0.82) * r;
	}
	return m + (q * cos(w) + n * sin(w) * 0.8) * r * (1.0 + 0.05 * sin(w * 5.0));
}

vec3 knoten(vec2 uv) {
	float w = uv.x * PI2, h = uv.y * 3.14159265;
	vec3 e = vec3(sin(h) * sin(w), cos(h), -sin(h) * cos(w));
	if (kraus > 0.5) {
		vec3 k = locke(uv);
		return k_ort + e * k_gross * (0.93 + 0.10 * sqrt(max(1.0 - k.x * k.x * 1.1, 0.0)) + 0.03 * k.z);
	}
	return k_ort + e * k_gross * (1.0 + 0.045 * sin(w * 2.0 + uv.y * 16.0));
}

vec3 punkt(vec2 uv) {
	if (teil == 0) return rumpf(uv.x * PI2, mix(1.735, 0.875, uv.y), dick) * vec3(1.0);
	if (teil == 1) return kopf(uv, 0.0);
	if (teil == 2) return arm(uv);
	if (teil == 3) return bein(uv);
	if (teil == 4) return schuh(uv);
	if (teil == 6) return straehne(uv);
	if (teil == 8) return absatz(uv);
	if (teil == 7) return knoten(uv);
	return haar(uv);
}

void vertex() {
	vec2 e = vec2(0.003, 0.0);
	vec3 p = punkt(UV);
	vec3 du = punkt(UV + e.xy) - punkt(UV - e.xy);
	vec3 dv = punkt(UV + e.yx) - punkt(UV - e.yx);
	vec3 n = cross(du, dv) * richtung;
	n = length(n) > 1e-9 ? normalize(n) : vec3(0.0, UV.y < 0.5 ? 1.0 : -1.0, 0.0);
	v_p = p;
	if (teil == 1 || (teil >= 5 && teil < 8)) p.y -= 0.036;   // der Kopf sitzt etwas tiefer, sonst wird der Hals zum Schwanenhals
	VERTEX = p;
	NORMAL = n;
	v_n = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	v_t = normalize((MODEL_MATRIX * vec4(dv + vec3(0.0, 1e-6, 0.0), 0.0)).xyz);
	v_w = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
}

// Alles, was auf dem Gesicht gemalt ist: Augen, Brauen, Mund, Rouge, Sommersprossen
void gesicht(inout vec3 f, inout float g, inout float rauh, inout float ao) {
	vec2 q = vec2(abs(v_p.x), v_p.y - 1.785);
	float px = max(fwidth(q.y), 0.00012);
	float vorn = smoothstep(0.02, 0.05, v_p.z);
	vec3 haut = f;
	f *= mix(vec3(1.0), vec3(1.16, 0.80, 0.78), exp(-dot((q - vec2(0.043, -0.024)) * vec2(0.8, 1.15), (q - vec2(0.043, -0.024)) * vec2(0.8, 1.15)) / 0.00030) * rouge * vorn);
	if (sommer > 0.01) {   // Sommersprossen auf Nase und Wangen
		vec2 z = vec2(v_p.x, q.y) * 240.0, c = floor(z);
		vec2 o = fract(sin(vec2(dot(c, vec2(12.98, 78.23)), dot(c, vec2(39.34, 11.13)))) * 4375.85);
		float da = step(0.45, fract(o.x * 13.7)) * smoothstep(0.30, 0.10, length(fract(z) - 0.25 - 0.5 * o) / (0.55 + 0.7 * o.y));
		f *= mix(vec3(1.0), vec3(0.72, 0.52, 0.42), da * sommer * smoothstep(0.058, 0.040, q.x) * smoothstep(0.024, 0.012, abs(q.y + 0.023)) * vorn);
	}
	ao *= 1.0 - 0.22 * exp(-pow((q.y - 0.013) / 0.012, 2.0)) * smoothstep(0.056, 0.040, q.x) * smoothstep(0.006, 0.016, q.x) * vorn;   // Augenhöhlen
	ao *= 1.0 - 0.20 * exp(-pow((q.y + 0.0485) / 0.0042, 2.0)) * smoothstep(0.013, 0.002, q.x) * vorn;   // unter der Nase
	f *= 1.0 - 0.45 * vorn * exp(-dot((q - vec2(0.0062, -0.0432)) * vec2(1.0, 1.7), (q - vec2(0.0062, -0.0432)) * vec2(1.0, 1.7)) / 0.0000055);   // Nasenlöcher, nur ein Hauch

	// ---- Augen ----
	float offen = auge * (1.0 - zwinkert * step(v_p.x, 0.0));
	float ex = (q.x - 0.0315) / 0.0170;           // -1 innen, 1 außen
	float rund = max(1.0 - ex * ex, 0.0);
	float y = q.y + 0.0005 - auge_schraeg * 0.0034 * ex;
	float ob = mix(-0.0052 * rund, 0.0086 * pow(rund, 0.62) * (1.0 - 0.10 * ex), offen);
	float un = mix(-0.0052 * rund, -0.0054 * pow(rund, 0.85) * (1.0 + 0.12 * ex), offen);
	float im = smoothstep(1.03, 0.98, abs(ex));
	float lidfeld = smoothstep(-0.0005, 0.002, y - ob) * smoothstep(0.0165, 0.004, y - ob) * smoothstep(1.35, 0.75, abs(ex - 0.12));
	f = mix(f, lider, lidfeld * lid_stark * vorn);
	f = mix(f, f * 0.55, smoothstep(0.0010 + px, 0.0, abs(y - ob - 0.0048 - 0.0008 * ex)) * smoothstep(1.02, 0.7, abs(ex)) * 0.55 * offen * vorn);   // Lidfalte
	float spalt = smoothstep(-px, px, ob - y) * smoothstep(-px, px, y - un) * im * step(0.05, offen) * vorn;
	if (spalt > 0.0) {
		float seitl = sign(v_p.x);
		vec2 a = vec2(v_p.x - seitl * 0.0312, y - 0.0014);
		float l = length(a);
		vec3 weiss = vec3(0.93, 0.90, 0.88) * (0.70 + 0.30 * smoothstep(0.0, 0.0050, ob - y)) * (1.0 - 0.22 * pow(abs(ex), 3.0));
		float w = atan(a.y, a.x);
		vec3 ir = iris * (0.75 + 1.25 * smoothstep(0.003, -0.007, a.y)) * (0.82 + 0.30 * sin(w * 23.0) * sin(w * 9.0 + 1.0));
		ir = mix(ir, iris * 0.16, smoothstep(0.0054, 0.0072, l));
		ir = mix(ir, vec3(0.008), smoothstep(0.0033 + px, 0.0033 - px, l));
		vec3 k = mix(weiss, ir, smoothstep(0.0073 + px, 0.0073 - px, l));
		k *= 0.62 + 0.38 * smoothstep(0.0, 0.0034, ob - y);
		k += vec3(1.0) * smoothstep(0.0019 + px, 0.0019 - px, length(a - vec2(-0.0026, 0.0028)));   // das Glitzern im Auge
		k += vec3(0.55) * smoothstep(0.0010 + px, 0.0010 - px, length(a - vec2(0.0024, -0.0026)));
		f = mix(f, k, spalt);
		ao = mix(ao, 1.0, spalt);
		g = mix(g, 0.5, spalt);
	}
	// Lidstrich: innen dünn, außen dick, bei der Katze mit Schwung
	vec3 tusche = vec3(0.014, 0.008, 0.010);
	float dick_l = mix(0.0007, 0.0019, smoothstep(-0.9, 0.9, ex)) * (0.8 + 0.5 * katze);
	float strich = smoothstep(dick_l + px, dick_l - px * 0.5, abs(y - ob - dick_l * 0.4)) * im;
	float zug = (ex - 0.85) / (0.18 + 0.52 * katze);   // der Flügel
	float fluegel = step(0.0, zug) * step(zug, 1.0) * smoothstep(px, -px * 0.5, abs(y - (0.0002 + zug * (0.0012 + 0.0062 * katze))) - 0.0014 * (1.0 - zug)) * step(0.05, katze);
	float unten = smoothstep(0.0004 + px, 0.0, abs(y - un)) * im * smoothstep(-0.7, 0.8, ex) * 0.6 * offen;
	// Wimpern: oben nach außen gefächert, geschlossen nach unten
	float richt = mix(-1.0, 1.0, step(0.3, offen));
	float hoch = (y - ob) * richt;
	float fach = ex - richt * hoch * (22.0 + 42.0 * ex) * 0.55;
	float lang = (0.0030 + 0.0042 * smoothstep(-0.5, 1.0, fach)) * wimpern * 1.35;
	float wi = step(0.0, hoch) * smoothstep(lang, lang * 0.45, hoch) * smoothstep(0.30, 0.75, 0.5 + 0.5 * sin(fach * 31.0)) * smoothstep(1.08, 0.98, abs(fach)) * smoothstep(-0.85, -0.3, fach);
	f = mix(f, tusche, max(max(strich, fluegel), max(unten, wi * 0.9)) * vorn);

	// ---- Brauen ----
	float bx = clamp((q.x - 0.0125) / 0.0405, 0.0, 1.0);
	float by = 0.0215 + 0.0030 * braue_hoch + (0.0034 + 0.0034 * braue_hoch) * sin(bx * 2.35) - 0.0022 * bx;
	float bd = (0.0013 + 0.0017 * braue_dick) * (1.0 - 0.72 * smoothstep(0.45, 1.0, bx));
	float haerchen = 0.80 + 0.20 * sin((q.x * 1.0 - q.y * 0.9) * 3600.0);
	f = mix(f, brauen, smoothstep(bd + px, bd - px - 0.0004, abs(q.y - by)) * smoothstep(0.0110, 0.0165, q.x) * smoothstep(0.0545, 0.0500, q.x) * 0.88 * haerchen * vorn);

	// ---- Mund ----
	float breit = 0.0205 + 0.0040 * laecheln;
	float mx = q.x / breit;
	float my = q.y + 0.0580 - 0.0052 * laecheln * mx * mx + 0.0010 * laecheln;
	float zu = max(1.0 - mx * mx, 0.0);
	float auf = zaehne * 0.0052 * pow(zu, 0.75);                         // so weit ist der Mund offen
	float olippe = auf * 0.35 + (0.0050 + 0.0028 * voll) * pow(zu, 0.80) - 0.0016 * exp(-pow(q.x / 0.0034, 2.0)) * (0.6 + 0.6 * voll);
	float ulippe = -auf * 0.65 - (0.0058 + 0.0044 * voll) * pow(zu, 0.62) * smoothstep(1.02, 0.80, mx);
	float mund = smoothstep(-px, px, olippe - my) * smoothstep(-px, px, my - ulippe) * step(mx, 1.0) * vorn;
	vec3 lf = lippen * (my > 0.0 ? 0.86 : 1.06);
	f = mix(f, lf, mund);
	float innen = zaehne > 0.01 ? smoothstep(-px, px, auf * 0.35 - my) * smoothstep(-px, px, my + auf * 0.65) * mund : 0.0;
	f = mix(f, mix(vec3(0.95, 0.93, 0.90), vec3(0.30, 0.05, 0.06), smoothstep(-auf * 0.30, -auf * 0.62, my)), innen);
	float linie = zaehne > 0.01 ? 0.0 : smoothstep(0.0007 + px, 0.0, abs(my - 0.0007 * cos(q.x * 260.0) * (1.0 - mx)));
	f *= 1.0 - 0.62 * mund * linie;
	f *= 1.0 - 0.30 * vorn * exp(-dot(vec2(q.x - breit - 0.0008, my - 0.0004), vec2(q.x - breit - 0.0008, my - 0.0004)) / 0.0000035);   // Mundwinkel
	ao *= 1.0 - 0.16 * vorn * exp(-pow((my - ulippe + 0.0040) / 0.0030, 2.0)) * smoothstep(0.75, 0.2, mx);
	f += vec3(0.20, 0.17, 0.16) * mund * (1.0 - innen) * exp(-pow((my - ulippe * 0.52) / 0.0013, 2.0)) * smoothstep(0.55, 0.1, abs(v_p.x + 0.003) / breit);   // Glanz auf der Unterlippe
	g = mix(g, 0.85, mund * (1.0 - innen));
	rauh = mix(rauh, 0.12, mund);
}

void fragment() {
	if (v_p.y < ab_hoehe) discard;
	if (teil == 3 && v_p.y > bein_ab) discard;
	if (teil == 0 && bein_ab < 8.0 && v_p.y < 1.08) discard;
	vec3 n = normalize(v_n), v = normalize(CAMERA_POSITION_WORLD - v_w);
	vec3 f = farbe;
	float g = glanz, rauh = 0.35;
	float ao = 1.0;
	if (teil == 0) {   // Mulden am Schlüsselbein, Schatten unter dem Kinn
		ao *= smoothstep(1.72, 1.61, v_p.y) * 0.60 + 0.40;
		float kante_u = 1.10 - v_p.y;   // schlichtes Unterkleid, nur unter dem Rock
		float an = smoothstep(-0.0006, 0.0006, kante_u);
		f = mix(f, waesche * (1.0 - 0.35 * smoothstep(0.0012, 0.0, abs(kante_u - 0.006))), an);
		g = mix(g, 0.25, an);
	}
	if (teil == 1) {
		gesicht(f, g, rauh, ao);
	}
	if (teil == 1) {   // Porträtlicht: weichere Schatten im Gesicht
		vec3 kugel = normalize(v_n * 0.35 + normalize((MODEL_MATRIX * vec4(v_p - vec3(0.0, 1.775, 0.010), 0.0)).xyz) * 0.65);
		n = normalize(mix(n, kugel, 0.55 * smoothstep(-0.02, 0.05, v_p.z)));
		n = normalize(n + vec3(0.0, 0.34 * smoothstep(0.02, -0.09, v_p.y - 1.785), 0.0));
	}
	vec3 l = matt(n, ao);
	vec3 r = reflect(-v, n);
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	vec3 aus = f * l;
	aus += f * vec3(0.55, 0.16, 0.10) * weich(dot(n, L_HAUPT), 0.6) * (1.0 - weich(dot(n, L_HAUPT), 0.0)) * 0.35 * float(teil < 4);   // Licht dringt etwas in die Haut
	aus += spiegel(r, rauh) * (0.035 + 0.40 * fres) * g * ao;
	if (teil >= 5 && teil < 8) {   // Haare: Strähnen und ein Glanzband
		vec3 e0 = v_p - vec3(0.0, 1.785, 0.012);
		bool locken = kraus > 0.5 || (teil == 5 && haarart > 2.5 && haarart < 3.5);
		if (teil == 5) {
			vec3 e = v_p - vec3(0.0, 1.785, 0.012);
			float ansatz = (haarart < 0.5 ? 0.076 : 0.058) - (haarart < 0.5 ? 0.078 : 0.05) * pow(abs(e.x) / 0.07, 2.0) - (haarart > 0.5 && haarart < 2.5 ? 0.016 : 0.0);   // Haaransatz über der Stirn
			float zack = 0.0045 * (rauschen(vec2(UV.x * 210.0, 1.0)) - 0.5);
			if (pony > 2.5) ansatz = 0.068 - 0.030 * abs(e.x + 0.030) / 0.05 - 0.075 * pow(abs(e.x + 0.012) / 0.066, 5.0) + 0.5 * zack;
			else if (pony > 1.5) ansatz = 0.070 - 0.030 * abs(e.x) / 0.05 - 0.085 * pow(abs(e.x) / 0.056, 4.0) + 0.5 * zack;
			else if (pony > 0.5) ansatz = 0.0315 - 1.2 * e.x * e.x + zack * 1.6;
			if (e.z > 0.0 && e.y < ansatz && haarart < 0.5 ) discard;
			if (haarart > 0.5 && haarart < 2.5 && UV.y > 0.985) discard;   // unten offen
			if (haarart > 0.5 && haarart < 2.5 && e.z > 0.018 && abs(e.x) < 0.062 + 0.02 * smoothstep(0.0, -0.1, e.y) && e.y < ansatz) discard;
			if (haarart > 2.5 && haarart < 3.5 && e.z > 0.05 && length(vec2(e.x * 1.1, e.y + 0.035)) < 0.082) discard;
			if (haarart < 0.5 && e.y < (e.z < -0.01 ? mix(-0.078, -0.022, smoothstep(-0.055, -0.01, e.z)) : mix(-0.022, pony > 1.5 && pony < 2.5 ? -0.085 : -0.034, smoothstep(-0.01, 0.045, e.z)))) discard;   // hinter dem Ohr vorbei in den Nacken
			if (haarart > 3.5 && ((e.z > 0.0 && e.y < ansatz) || e.y < -0.06)) discard;
		}
		vec3 t = normalize(v_t);
		float str = locken ? rauschen(UV * vec2(220.0, 150.0)) : rauschen(vec2(UV.x * 260.0, UV.y * 7.0)) * 0.6 + rauschen(vec2(UV.x * 90.0, UV.y * 4.0)) * 0.4;
		vec3 h = normalize(L_HAUPT + v), h2 = normalize(L_KANTE + v);
		float th = dot(normalize(t + n * (str - 0.5) * 0.5), h), th2 = dot(normalize(t + n * (str - 0.5) * 0.5), h2);
		float glanzband = 1.0;
		if (locken) {   // jede Locke ist ein Kringel aus feinen Strähnen
			vec3 k = locke(UV);
			str = 0.5 + 0.5 * sin(k.x * 26.0 + k.y * (k.z > 0.5 ? 1.0 : -1.0) + k.z * 6.0);
			str = mix(str, 0.62, 0.55 * kraus) * (1.0 - (0.75 - 0.30 * kraus) * smoothstep(0.45, 0.85, k.x)) + 0.12 * rauschen(UV * vec2(900.0, 600.0));
			glanzband = 0.22;
		}
		if (spitzen > 0.01) {   // gefärbte Spitzen, Strähnen oder Knoten
			float an = teil == 7 ? 1.0 : (teil == 6 ? smoothstep(0.25, 0.75, UV.y + 0.1 * (str - 0.5)) : 0.0);
			if (teil == 5) {
				float lang_ab = haarart < 1.5 ? -0.02 : -0.10 * haar_lang;
				if (haarart > 0.5 && haarart < 2.5) an = smoothstep(lang_ab + 0.03, lang_ab - 0.09, e0.y + 0.03 * (str - 0.5));
				else if (locken) an = smoothstep(0.35, 0.9, locke(UV).z);
				else an = smoothstep(0.60, 0.70, rauschen(vec2(UV.x * 26.0, 3.0)));
			}
			f = mix(f, farbe2, an * spitzen);
		}
		float eng = teil == 6 && flecht > 0.5 ? 0.55 + 0.45 * pow(abs(sin(UV.y * zopf_lang() * 47.5 + sign(cos(UV.x * PI2)) * 0.785 + abs(sin(UV.x * PI2)) * 0.9)), 0.6) : 1.0;
		aus = f * matt(n, 1.0) * (0.45 + 0.7 * str) * eng;
		aus += (f * 1.5 + 0.06) * pow(sqrt(max(1.0 - th * th, 0.0)), 42.0) * 0.75 * glanzband * weich(dot(n, L_HAUPT), 0.3) * licht_stark;
		aus += (f + 0.08) * pow(sqrt(max(1.0 - th2 * th2, 0.0)), 26.0) * 0.6 * glanzband * weich(dot(n, L_KANTE), 0.2) * kante_stark;
	}
	ALBEDO = abzug(aus) * (1.0 - nur_schwarz);
}
