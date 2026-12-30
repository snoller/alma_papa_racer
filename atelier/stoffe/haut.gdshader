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
uniform float haarart = 0.0;    // beim Teil 5: 0 Chignon, 1 Bob, 2 lang, 3 Locken, 4 ganz kurz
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
	vec2 q = uv * vec2(20.0, 13.0);
	vec2 z = floor(q);
	vec3 best = vec3(9.0, 0.0, 0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = z + vec2(float(x), float(y));
		vec2 k = vec2(mod(c.x, 20.0), c.y);
		vec2 o = fract(sin(vec2(dot(k, vec2(12.98, 78.23)), dot(k, vec2(39.34, 11.13)))) * 4375.85) * 0.7 + 0.15;
		vec2 d = q - c - o;
		float l = length(d);
		if (l < best.x) best = vec3(l, atan(d.y, d.x), fract(o.x * 17.0));
	}
	return best;
}

vec3 haar(vec2 uv) {
	if (haarart > 9.0) {   // der Knoten hinten am Chignon
		float w = uv.x * PI2, h = uv.y * 3.14159265;
		vec3 e = vec3(sin(h) * sin(w), cos(h), -sin(h) * cos(w));
		return vec3(0.0, 1.815, -0.098) + e * vec3(0.047, 0.043, 0.036) * (1.0 + 0.03 * sin(w * 2.0 + uv.y * 16.0));
	}
	vec3 p = kopf(uv, 0.011);
	vec3 m = vec3(0.0, 1.785, 0.012);
	vec3 e = normalize(p - m);
	float hinten = smoothstep(0.35, -0.6, e.z);
	if (haarart < 0.5) {   // streng zurückgekämmt
		p += e * 0.004 * hinten;
	} else if (haarart < 1.5) {   // Bob: fällt glatt bis zum Kinn
		float t = smoothstep(0.42, 0.95, uv.y);
		p.xz = mix(p.xz, normalize(e.xz + 1e-4) * vec2(0.098, 0.100) + vec2(0.0, 0.006), smoothstep(0.25, 0.6, uv.y));
		p.y = mix(p.y, 1.785 + 0.05 - (uv.y - 0.42) * 0.31, smoothstep(0.36, 0.52, uv.y));
		p.xz *= 1.0 - 0.16 * smoothstep(0.85, 1.0, uv.y);
	} else if (haarart < 2.5) {   // lange Wellen
		float w = uv.x * PI2;
		p.xz = mix(p.xz, normalize(e.xz + 1e-4) * vec2(0.100, 0.098), smoothstep(0.25, 0.55, uv.y));
		p.y = mix(p.y, 1.835 - (uv.y - 0.42) * 0.88, smoothstep(0.36, 0.5, uv.y));
		float l = smoothstep(0.55, 1.0, uv.y);
		p.z -= 0.045 * l; p.x *= 1.0 + 0.30 * l;
		p.xz += normalize(e.xz + 1e-4) * 0.010 * sin(uv.y * 26.0 + sin(w * 2.0) * 1.4) * smoothstep(0.45, 0.65, uv.y);
	} else if (haarart < 3.5) {   // große Lockenpracht
		vec3 k = locke(uv);
		p = m + vec3(0.0, 0.026, -0.012) + e * vec3(0.138, 0.134, 0.130) * (0.90 + 0.16 * sqrt(max(1.0 - k.x * k.x * 1.1, 0.0)) + 0.03 * k.z);
	} else {
		p -= e * 0.006;
	}
	return p;
}

vec3 punkt(vec2 uv) {
	if (teil == 0) return rumpf(uv.x * PI2, mix(1.735, 0.875, uv.y), dick) * vec3(1.0);
	if (teil == 1) return kopf(uv, 0.0);
	if (teil == 2) return arm(uv);
	if (teil == 3) return bein(uv);
	if (teil == 4) return schuh(uv);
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
	if (teil == 1 || teil == 5) p.y -= 0.036;   // der Kopf sitzt etwas tiefer, sonst wird der Hals zum Schwanenhals
	VERTEX = p;
	NORMAL = n;
	v_n = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	v_t = normalize((MODEL_MATRIX * vec4(dv + vec3(0.0, 1e-6, 0.0), 0.0)).xyz);
	v_w = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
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
		vec2 q = vec2(abs(v_p.x), v_p.y - 1.785);
		float vorn = smoothstep(0.02, 0.05, v_p.z);
		f *= mix(vec3(1.0), vec3(1.10, 0.86, 0.84), exp(-dot(q - vec2(0.040, -0.028), q - vec2(0.040, -0.028)) / 0.00035) * 0.55 * vorn);   // Wangenrot
		ao *= 1.0 - 0.38 * exp(-pow((q.y - 0.004) / 0.013, 2.0)) * smoothstep(0.058, 0.040, q.x) * smoothstep(0.008, 0.018, q.x) * vorn;
		ao *= 1.0 - 0.30 * exp(-pow((q.y + 0.047) / 0.005, 2.0)) * smoothstep(0.012, 0.0, q.x) * vorn;
		// geschlossenes Lid mit Lidstrich und Wimpern
		float bogen = 0.0015 - 0.0062 * (1.0 - pow((q.x - 0.031) / 0.0155, 2.0));
		float im_auge = smoothstep(0.0172, 0.0150, abs(q.x - 0.031));
		float strich = smoothstep(0.0019, 0.0009, abs(q.y - bogen)) * im_auge;
		float wimper = smoothstep(0.0, 0.0010, bogen - q.y) * smoothstep(0.0062, 0.0030, bogen - q.y) * smoothstep(0.55, 0.9, sin(q.x * 2600.0) * 0.5 + 0.5) * im_auge * smoothstep(0.014, 0.036, q.x);
		float schatten = smoothstep(0.0, 0.002, q.y - bogen) * smoothstep(0.017, 0.003, q.y - bogen) * smoothstep(0.0215, 0.012, abs(q.x - 0.033));
		f = mix(f, lider, schatten * 0.55 * vorn);
		f = mix(f, vec3(0.012, 0.008, 0.010), max(strich, wimper * 0.85) * vorn);
		float braue = 0.0225 + 0.0050 * sin(clamp((q.x - 0.012) / 0.040, 0.0, 1.0) * 2.4) - 0.0015;
		f = mix(f, lider * 0.45, smoothstep(0.0026, 0.0012, abs(q.y - braue)) * smoothstep(0.012, 0.018, q.x) * smoothstep(0.055, 0.040, q.x) * 0.85 * vorn);
		// Lippen
		float ob = -0.0500 - 0.0016 * exp(-pow(q.x / 0.0032, 2.0)) - 0.0062 * pow(q.x / 0.0215, 2.0);
		float un = -0.0668 + 0.0105 * pow(q.x / 0.0215, 2.0);
		float mund = smoothstep(ob + 0.0006, ob - 0.0006, q.y) * smoothstep(un - 0.0006, un + 0.0006, q.y) * smoothstep(0.0222, 0.0208, q.x) * vorn;
		f = mix(f, lippen, mund);
		f *= 1.0 - 0.62 * mund * smoothstep(0.0014, 0.0004, abs(q.y + 0.0582 - 0.0010 * cos(q.x * 200.0)));
		g = mix(g, 0.85, mund);
		rauh = mix(rauh, 0.12, mund);
	}
	vec3 l = matt(n, ao);
	vec3 r = reflect(-v, n);
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	vec3 aus = f * l;
	aus += f * vec3(0.55, 0.16, 0.10) * weich(dot(n, L_HAUPT), 0.6) * (1.0 - weich(dot(n, L_HAUPT), 0.0)) * 0.35 * float(teil != 5 && teil != 4);   // Licht dringt etwas in die Haut
	aus += spiegel(r, rauh) * (0.035 + 0.40 * fres) * g * ao;
	if (teil == 5) {   // Haare: Strähnen und ein Glanzband
		if (haarart < 9.0) {
			vec3 e = v_p - vec3(0.0, 1.785, 0.012);
			float ansatz = (haarart < 0.5 ? 0.086 : 0.058) - (haarart < 0.5 ? 0.085 : 0.05) * pow(abs(e.x) / 0.07, 2.0) - (haarart > 0.5 && haarart < 2.5 ? 0.016 : 0.0);   // Haaransatz über der Stirn
			if (e.z > 0.0 && e.y < ansatz && haarart < 0.5 ) discard;
			if (haarart > 0.5 && haarart < 2.5 && e.z > 0.018 && abs(e.x) < 0.062 + 0.02 * smoothstep(0.0, -0.1, e.y) && e.y < ansatz) discard;
			if (haarart > 2.5 && haarart < 3.5 && e.z > 0.05 && length(vec2(e.x * 1.1, e.y + 0.035)) < 0.082) discard;
			if (haarart < 0.5 && e.y < -0.075) discard;
			if (haarart > 3.5 && ((e.z > 0.0 && e.y < ansatz) || e.y < -0.06)) discard;
		}
		vec3 t = normalize(v_t);
		float str = haarart > 2.5 && haarart < 3.5 ? rauschen(UV * vec2(220.0, 150.0)) : rauschen(vec2(UV.x * 260.0, UV.y * 7.0)) * 0.6 + rauschen(vec2(UV.x * 90.0, UV.y * 4.0)) * 0.4;
		vec3 h = normalize(L_HAUPT + v), h2 = normalize(L_KANTE + v);
		float th = dot(normalize(t + n * (str - 0.5) * 0.5), h), th2 = dot(normalize(t + n * (str - 0.5) * 0.5), h2);
		float glanzband = 1.0;
		if (haarart > 2.5 && haarart < 3.5) {   // jede Locke ist ein Kringel aus feinen Strähnen
			vec3 k = locke(UV);
			str = 0.5 + 0.5 * sin(k.x * 26.0 + k.y * (k.z > 0.5 ? 1.0 : -1.0) + k.z * 6.0);
			str = str * (1.0 - 0.75 * smoothstep(0.45, 0.85, k.x)) + 0.12 * rauschen(UV * vec2(900.0, 600.0));
			glanzband = 0.22;
		}
		aus = f * matt(n, 1.0) * (0.45 + 0.7 * str);
		aus += (f * 1.5 + 0.06) * pow(sqrt(max(1.0 - th * th, 0.0)), 42.0) * 0.75 * glanzband * weich(dot(n, L_HAUPT), 0.3) * licht_stark;
		aus += (f + 0.08) * pow(sqrt(max(1.0 - th2 * th2, 0.0)), 26.0) * 0.6 * glanzband * weich(dot(n, L_KANTE), 0.2) * kante_stark;
	}
	ALBEDO = abzug(aus) * (1.0 - nur_schwarz);
}
