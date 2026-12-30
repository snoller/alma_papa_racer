// DIE STOFFE: Samt schluckt das Licht, Seide gleitet, Tüll ist ein Hauch, Pailletten funkeln.

#include "res://stoffe/figur.gdshaderinc"
#include "res://stoffe/licht.gdshaderinc"

uniform float richtung = 1.0;
uniform int stoff = 0;           // 0 Baumwolle, 1 Samt, 2 Seide, 3 Jeans, 4 Tüll, 5 Pailletten, 6 Leder, 7 Wolle/Tweed, 8 Spitze
uniform vec3 farbe : source_color = vec3(0.5, 0.1, 0.15);
uniform vec3 farbe2 : source_color = vec3(0.95, 0.9, 0.8);
uniform vec3 farbe3 : source_color = vec3(0.1, 0.1, 0.12);
uniform sampler2D muster : source_color, repeat_enable, filter_linear_mipmap_anisotropic;   // Rot, Grün, Blau = welche der drei Farben
uniform float muster_an = 0.0;
uniform float muster_gross = 0.25;   // so viele Meter ist eine Wiederholung breit
uniform sampler2D details : source_color, repeat_disable, filter_linear_mipmap;    // gemalte und gestickte Verzierungen
uniform float details_an = 0.0;
// Ausschnitt
uniform int ausschnitt = 0;      // 0 V, 1 rund, 2 Herz (trägerlos), 3 U-Boot, 4 Neckholder, 5 eine Schulter, 6 Stehkragen, 7 Carmen, 8 gerade mit Trägern
uniform float tief = 0.5;        // wie tief
uniform float ruecken = 0.2;     // wie tief der Rücken ist
uniform float aermel_da = 0.0;
uniform float frei_l = 0.0;      // 1 = diese Schulter ist frei (l: +x, rechts im Bild)
uniform float frei_r = 0.0;
// Rock
uniform float schlitz = 0.0;     // Höhe vom Schlitz (0 bis 1)
uniform float lage = 0.0;        // bei mehreren Tülllagen: die wievielte

varying vec3 v_n;
varying vec3 v_p;
varying vec3 v_w;
varying vec3 v_tu;
varying vec3 v_tv;
varying float v_tal;
varying vec2 v_m;     // Stoffkoordinaten in Metern

vec3 punkt(vec2 uv, out float tal) {
	tal = 1.0;
	if (teil == 10) {
		float w = uv.x * PI2, y = mix(1.63, ober_unten, uv.y);
		float lose = ober_weit * (0.018 + 0.034 * smoothstep(1.34, 1.20, y)) * smoothstep(ober_unten, ober_unten + 0.035, y) * smoothstep(1.55, 1.42, y);
		float f = 0.5 + 0.5 * sin(w * 11.0 + sin(w * 3.0) * 1.7);
		tal = mix(1.0, f, clamp(ober_weit * smoothstep(1.36, 1.2, y) * 0.7, 0.0, 0.7));
		return rumpf(w, y, abstand + lose * (0.75 + 0.5 * (f - 0.5)));
	}
	if (teil == 11) return rock(uv, tal);
	if (teil == 12) return aermel(uv, tal);
	if (teil == 13) return hose(uv, tal);
	if (teil == 16) return stoffprobe(uv, tal);
	float w = uv.x * PI2;   // Gürtel
	return rumpf(w, rock_bund + guertel_hoch * (0.62 - uv.y), abstand + 0.0035 * sin(uv.y * 3.14159));
}

void vertex() {
	vec2 e = vec2(0.0022, 0.0);
	float d;
	float tal;
	vec3 p = punkt(UV, tal);
	vec3 du = punkt(UV + e.xy, d) - punkt(UV - e.xy, d);
	vec3 dv = punkt(UV + e.yx, d) - punkt(UV - e.yx, d);
	vec3 n = cross(du, dv) * richtung;
	n = length(n) > 1e-10 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	VERTEX = p;
	NORMAL = n;
	v_p = p;
	v_tal = tal;
	v_n = (MODEL_MATRIX * vec4(n, 0.0)).xyz;
	v_tu = (MODEL_MATRIX * vec4(normalize(du + 1e-7), 0.0)).xyz;
	v_tv = (MODEL_MATRIX * vec4(normalize(dv + 1e-7), 0.0)).xyz;
	v_w = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	float rund = teil == 11 ? 0.80 + rock_weite * 1.6 : (teil == 10 ? 0.80 : (teil == 13 ? 0.42 : 0.28));
	float lang = teil == 11 ? rock_bund - rock_saum : (teil == 10 ? 1.63 - ober_unten : (teil == 13 ? rock_bund - hose_saum : 0.56 * aermel_lang));
	v_m = vec2((UV.x - 0.5) * rund, UV.y * lang);
}

// ---------- Wo ist der Stoff abgeschnitten? Abstand zur Kante in Metern (negativ = weg) ----------

// Höhe der schrägen Kante bei einer freien Schulter (x > 0 ist die angezogene Seite)
float schulterkante(float x) {
	float a = 1.445 + 0.80 * x, b = 1.408;
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + 0.0016)) + 70.0 * pow(max(x - 0.022, 0.0), 2.0);
}

float kante(vec3 p, vec2 uv) {
	if (teil == 11) {
		float d = (1.0 - uv.y) * max(rock_bund - rock_saum, 0.05);
		if (schlitz > 0.01) {
			float w = (uv.x - 0.5) * PI2 - 0.42;   // vorne, etwas zur Seite
			float auf = max(uv.y - (1.0 - schlitz), 0.0);
			float r = 0.16 + rock_weite * uv.y;
			float s = auf > 0.0 ? (abs(w) - auf * 0.34) * r : length(vec2(w * r, (1.0 - schlitz - uv.y) * (rock_bund - rock_saum)));
			d = min(d, s);
		}
		return d;
	}
	if (teil == 12) return min((1.0 - uv.y) * 0.5, aermel_ab > 0.01 ? (uv.y - aermel_ab) * 0.56 * aermel_lang : 1.0);
	if (teil == 13) return (1.0 - uv.y) * 0.5;
	if (teil == 16) return min((1.0 - uv.y) * 0.5, 0.5);
	if (teil != 10) return 1.0;
	float x = abs(p.x), y = p.y, d = 1.0;
	bool vorn = p.z > -0.004;
	float arm = 0.1500 - x + 0.06 * smoothstep(1.44, 1.39, y);   // Armloch
	if (vorn) {
		if (ausschnitt == 0) d = (mix(1.545, 1.30, tief) + x * mix(1.6, 3.6, tief)) - y;
		else if (ausschnitt == 1) d = (mix(1.555, 1.42, tief) + 9.0 * x * x + 260.0 * x * x * x * x) - y;
		else if (ausschnitt == 2) d = (mix(1.425, 1.385, tief) + 0.022 * exp(-pow((x - 0.058) / 0.038, 2.0)) - 0.020 * exp(-pow(x / 0.018, 2.0)) - 0.10 * smoothstep(0.10, 0.17, x) * 0.35) - y;
		else if (ausschnitt == 3) d = (1.530 - 0.10 * max(0.1 - x, 0.0)) - y;
		else if (ausschnitt == 4) d = min((mix(1.60, 1.46, tief) + x * 1.2) - y, (mix(0.155, 0.052, smoothstep(1.37, 1.56, y)) - x));
		else if (ausschnitt == 5) d = (1.455 + p.x * 0.86 * seite) - y;
		else if (ausschnitt == 6) d = 1.628 - y;
		else if (ausschnitt == 7) d = (1.452 - 0.25 * x * x) - y;
		else d = max((1.432 + 0.012 * exp(-pow((x - 0.06) / 0.04, 2.0))) - y, (0.0055 - abs(x - 0.084)) * step(y, 1.60));
	} else {
		float r = mix(1.555, 1.20, ruecken);
		if (ausschnitt == 2) d = mix(1.39, 1.24, ruecken) - y;
		else if (ausschnitt == 4) d = max(mix(1.30, 1.20, ruecken) + x * 0.35 - y, min(y - 1.55, mix(1.60, 1.60, tief) - y));
		else if (ausschnitt == 5) d = (1.455 + p.x * 0.86 * seite) - y;
		else if (ausschnitt == 6) d = max(1.628 - y, -1.0);
		else if (ausschnitt == 7) d = 1.452 - y;
		else if (ausschnitt == 8) d = max(mix(1.40, 1.26, ruecken) - y, (0.0055 - abs(x - 0.084)) * step(y, 1.60));
		else d = (r + x * x * 14.0) - y;
	}
	if (ausschnitt != 2 && ausschnitt != 7) d = min(d, mix(arm + 0.0, 1.0, 0.0));
	// Freie Schulter: Die Kante läuft schräg vom Hals bis unter den Arm
	if (frei_r > 0.01 && frei_l > 0.01) d = min(d, 1.436 - 1.1 * x * x + (1.0 - min(frei_l, frei_r)) * 0.25 - y);
	else if (frei_r > 0.01) d = min(d, schulterkante(p.x) + (1.0 - frei_r) * 0.25 - y);
	else if (frei_l > 0.01) d = min(d, schulterkante(-p.x) + (1.0 - frei_l) * 0.25 - y);
	return min(d, 1.0);
}

float fbm(vec2 p) {
	return rauschen(p) * 0.5 + rauschen(p * 2.1 + 3.7) * 0.3 + rauschen(p * 4.3 + 9.1) * 0.2;
}

#ifdef WAHL
// Unsichtbares Bild zum Antippen: Die Farbe verrät, welche Stelle auf welchem Teil man getroffen hat
uniform float nummer = 0.0;
void fragment() {
	if (kante(v_p, UV) < 0.0) discard;
	vec2 q = floor(clamp(UV, 0.0, 0.99999) * 256.0);
	vec3 c = vec3(floor(q.x / 4.0), mod(q.x, 4.0) * 16.0 + floor(q.y / 16.0), mod(q.y, 16.0) * 4.0 + nummer);
	ALBEDO = (c + 0.5) / 64.0;
}
#else
void fragment() {
	float d = kante(v_p, UV);
	float px = max(fwidth(d), 1e-5);
	if (d < 0.0) discard;
	vec3 v = normalize(CAMERA_POSITION_WORLD - v_w);
	vec3 n = normalize(v_n), tu = normalize(v_tu), tv = normalize(v_tv);
	bool innen = dot(n, v) < 0.0;
	if (innen) n = -n;
	vec2 m = v_m;

	// Muster und Farbe
	vec3 f = farbe;
	if (muster_an > 0.5) {
		vec3 k = texture(muster, m / muster_gross).rgb;
		f = farbe * k.r + farbe2 * k.g + farbe3 * k.b;
	}

	// Kleine Knitter und Webstruktur verbiegen das Licht
	float weich_faellt = stoff == 2 ? 0.62 : (stoff == 1 ? 0.55 : (stoff == 3 || stoff == 6 ? 0.75 : (stoff == 7 ? 0.35 : 0.5)));
	vec2 kn = vec2(m.x * 22.0, m.y * 7.0);
	float h0 = fbm(kn), hx = fbm(kn + vec2(0.12, 0.0)), hy = fbm(kn + vec2(0.0, 0.12));
	vec3 nk = normalize(n - (tu * (hx - h0) * 1.5 + tv * (hy - h0) * 0.55) * weich_faellt);
	float ao = mix(0.20, 1.0, smoothstep(0.0, 0.85, v_tal));
	if (teil == 10) ao *= mix(0.88, 1.0, smoothstep(0.0, 0.05, abs(v_p.y - 1.312) + (1.0 - smoothstep(0.0, 0.05, v_p.z)) * 0.1));   // Schatten unter der Büste
	if (teil == 11) ao *= mix(0.55, 1.0, smoothstep(0.0, 0.035, UV.y));
	if (innen) ao *= 0.42;

	float ndl = weich(dot(nk, L_HAUPT), 0.22);
	float ndv = clamp(dot(nk, v), 0.0, 1.0);
	vec3 l = matt(nk, ao);
	vec3 r = reflect(-v, nk);
	vec3 aus = f * l;
	float deckt = 1.0;

	if (stoff == 0) {            // Baumwolle: matt, feine Fäden
		float web = 0.94 + 0.06 * sin(m.x * 5200.0) * sin(m.y * 5200.0) * (1.0 - smoothstep(0.0004, 0.0012, fwidth(m.x)));
		aus *= web;
		aus += f * pow(1.0 - ndv, 3.0) * 0.22 * l;
	} else if (stoff == 1) {     // Samt: von vorne dunkel, an den Rändern leuchtet der Flor
		float strich = 0.80 + 0.35 * fbm(m * vec2(9.0, 5.0) + h0);
		float saum = pow(1.0 - ndv, 1.9);
		aus = f * l * 0.50 * strich;
		aus += (f * 1.9 + 0.035) * saum * (l * 1.05 + 0.05) * strich;
		vec3 h = normalize(L_HAUPT + v);
		aus += (f * 1.2 + 0.02) * pow(clamp(1.0 - abs(dot(nk, h)), 0.0, 1.0), 1.6) * ndl * 0.75 * ao;
	} else if (stoff == 2) {     // Seide: lange, fließende Glanzlichter
		vec3 ns = normalize(mix(nk, n, 0.35));
		vec3 rs = reflect(-v, ns);
		vec3 s = spiegel(rs, 0.42);
		aus = f * l * 0.62;
		aus += (f * 0.80 + 0.20) * s * (0.42 + 0.58 * pow(1.0 - ndv, 2.0)) * mix(0.25, 1.0, ao);
		vec3 h = normalize(L_HAUPT + v);
		float th = dot(tv, h);
		aus += (f * 0.6 + 0.4) * pow(sqrt(max(1.0 - th * th, 0.0)), 36.0) * pow(ndl, 0.7) * 0.34 * ao * licht_stark;
	} else if (stoff == 3) {     // Jeans: Köper, ausgewaschene Stellen, orange Nähte
		float nah = 1.0 - smoothstep(0.0003, 0.0009, max(fwidth(m.x), fwidth(m.y)));
		float koeper = sin((m.x + m.y * 0.8) * 2600.0);
		float faden = rauschen(vec2(m.x * 900.0, m.y * 60.0));
		vec3 j = f * (0.86 + 0.20 * faden) + vec3(0.09, 0.11, 0.14) * smoothstep(0.2, 1.0, koeper) * nah;
		j = mix(j, vec3(0.46, 0.55, 0.66), 0.26 * smoothstep(0.45, 0.8, fbm(m * vec2(7.0, 4.0))) + 0.22 * smoothstep(0.75, 1.0, v_tal) * step(0.5, float(teil == 11 || teil == 13)));
		aus = j * l;
	} else if (stoff == 4) {     // Tüll: ein Hauch, am Rand dichter
		float netz = max(smoothstep(0.86, 1.0, sin(m.x * 1500.0 + m.y * 860.0)), smoothstep(0.86, 1.0, sin(m.x * 1500.0 - m.y * 860.0)));
		netz *= 1.0 - smoothstep(0.0005, 0.0014, max(fwidth(m.x), fwidth(m.y)));
		aus = f * (l * 0.85 + 0.12) + (f * 0.5 + 0.12) * spiegel(r, 0.6) * 0.35;
		deckt = 0.17 + 0.62 * pow(1.0 - ndv, 1.6) + 0.14 * (1.0 - v_tal) + netz * 0.25;
		deckt = clamp(deckt, 0.0, 0.94);
		if (d < 0.004) deckt = 0.85;
	} else if (stoff == 5) {     // Pailletten: jede hat ihre eigene Richtung
		vec2 q = m * 260.0;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 z = floor(q), c = fract(q) - 0.5;
		vec3 zufall = fract(sin(vec3(dot(z, vec2(12.98, 78.23)), dot(z, vec2(39.34, 11.13)), dot(z, vec2(73.15, 52.23)))) * 43758.54);
		vec3 np = normalize(nk + (zufall.x - 0.5) * tu * 0.75 + (zufall.y - 0.5) * tv * 0.75);
		float fern = smoothstep(0.35, 1.1, fwidth(q.x));
		float rund = mix(smoothstep(0.54, 0.44, length(c)), 0.85, fern);
		vec3 h = normalize(L_HAUPT + v), h2 = normalize(L_KANTE + v);
		float blink = pow(max(dot(np, h), 0.0), 70.0) * 3.4 * licht_stark + pow(max(dot(np, h2), 0.0), 40.0) * 1.8 * kante_stark;
		float funkel = pow(max(dot(np, normalize(vec3(sin(zufall.z * 40.0 + zeit * 0.7), 0.6, 0.8) + v)), 0.0), 220.0) * 5.0;
		aus = f * l * (0.30 + 0.25 * zufall.z) * rund;
		aus += (f * 0.85 + 0.15) * (spiegel(reflect(-v, np), 0.15) * 0.75 + blink + funkel) * rund * mix(0.35, 1.0, ao);
	} else if (stoff == 6) {     // Leder: satter, scharfer Glanz
		float narbe = fbm(m * 420.0);
		vec3 nl = normalize(nk + (narbe - 0.5) * 0.10 * tu);
		aus = f * l * 0.72;
		aus += spiegel(reflect(-v, nl), 0.26) * (0.11 + 0.60 * pow(1.0 - ndv, 2.6)) * mix(0.3, 1.0, ao) * 1.25;
		aus += vec3(0.9) * pow(max(dot(nl, normalize(L_HAUPT + v)), 0.0), 60.0) * 0.30 * licht_stark;
	} else if (stoff == 7) {     // Tweed / Bouclé: dicke Schlingen in drei Farben
		vec2 q = m * vec2(210.0, 210.0);
		float a = rauschen(q), b = rauschen(q * 1.7 + 40.0);
		float nah = 1.0 - smoothstep(0.5, 1.6, fwidth(q.x));
		float bunt = muster_an > 0.5 ? 0.22 : 0.8;
		f = mix(f, farbe2, smoothstep(0.58, 0.72, a) * bunt);
		f = mix(f, farbe3, smoothstep(0.66, 0.78, b) * bunt * 0.9);
		aus = f * l * mix(1.0, 0.72 + 0.55 * rauschen(q * 0.9 + 9.0), nah);
		aus += f * pow(1.0 - ndv, 2.4) * 0.35 * l;
	} else {                     // Spitze: Blüten auf feinem Netz
		vec3 k = texture(muster, m / muster_gross).rgb;
		float bl = k.r;
		float netz = max(smoothstep(0.80, 1.0, sin(m.x * 1100.0 + m.y * 640.0)), smoothstep(0.80, 1.0, sin(m.x * 1100.0 - m.y * 640.0)));
		float fern = smoothstep(0.0010, 0.0024, fwidth(m.x));
		deckt = max(bl, mix(netz * 0.75, 0.20, fern) + 0.35 * pow(1.0 - ndv, 2.0));
		if (d < 0.007) deckt = 0.95;
		aus = farbe * l * (0.80 + 0.25 * bl) + farbe * pow(1.0 - ndv, 3.0) * 0.3 * l;
	}

	// Saum: eine feine Naht knapp neben der Kante, der Rand selbst hat etwas Dicke
	if (stoff != 4 && stoff != 5 && stoff != 8) {
		float naht = smoothstep(0.0011, 0.0004, abs(d - 0.011)) * step(0.35, fract((abs(v_p.x) + abs(v_p.z) + v_p.y * 0.3) * 150.0));
		vec3 garn = stoff == 3 ? vec3(0.72, 0.34, 0.08) : f * 0.42;
		aus = mix(aus, garn * l, naht * (stoff == 1 ? 0.35 : 0.85));
		aus *= mix(0.62, 1.0, smoothstep(0.0, 0.0022, d));
		aus += aus * 0.25 * smoothstep(0.0022, 0.0035, d) * smoothstep(0.0062, 0.0035, d);
	}

	if (details_an > 0.5) {      // Verzierungen: liegen erhaben auf dem Stoff
		vec4 z = texture(details, UV);
		vec2 e = vec2(0.0012, 0.0);
		float zx = texture(details, UV + e.xy).a - z.a, zy = texture(details, UV + e.yx).a - z.a;
		vec3 nz = normalize(nk - tu * zx * 0.8 - tv * zy * 0.8);
		vec3 zl = z.rgb * matt(nz, mix(0.6, 1.0, ao)) + (z.rgb * 0.5 + 0.15) * spiegel(reflect(-v, nz), 0.3) * 0.30;
		aus = mix(aus, zl, z.a);
		deckt = max(deckt, z.a);
	}
	ALBEDO = abzug(aus);
	ALPHA = clamp(deckt, 0.0, 1.0) * smoothstep(0.0, px * 1.2, d);
}
#endif
