shader_type canvas_item;
// Der Stoff von oben, wie er unter der Nadel durchläuft. Gleiche Stoffe und Muster wie am Model, nur ganz aus der Nähe.
uniform vec2 groesse = vec2(1280.0, 720.0);
uniform float weg = 0.0;          // so weit ist der Stoff schon gewandert
uniform float breite = 760.0;     // Breite der Stoffbahn
uniform float zeit = 0.0;
uniform int stoff = 0;
uniform vec4 farbe : source_color = vec4(1.0);
uniform vec4 farbe2 : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 farbe3 : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform sampler2D muster : repeat_enable, filter_linear_mipmap;
uniform float muster_an = 0.0;
uniform float muster_gross = 260.0;
uniform vec4 tisch1 : source_color = vec4(0.42, 0.27, 0.16, 1.0);
uniform vec4 tisch2 : source_color = vec4(0.26, 0.16, 0.10, 1.0);
uniform float maserung = 1.0;     // 1 = Holz, 0 = glatter Tisch
uniform vec2 nadel = vec2(640.0, 480.0);
uniform float lampe = 300.0;      // so weit reicht das Licht
uniform float dunkel = 0.8;

float zufall(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float rauschen(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1, 0)), f.x), mix(zufall(i + vec2(0, 1)), zufall(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 b = UV * groesse;                        // Bildschirm
	vec2 p = vec2(b.x - groesse.x * 0.5, b.y - weg);   // auf dem Stoff
	p.y += 20000.0;
	// Tisch
	float brett = rauschen(vec2(b.x * 0.012, b.y * 0.16)) * 0.6 + rauschen(vec2(b.x * 0.03, b.y * 0.7)) * 0.4;
	vec3 tisch = mix(tisch1.rgb, tisch2.rgb, mix(0.45 + 0.1 * b.y / groesse.y, brett, maserung));
	// Rand der Stoffbahn, leicht gewellt
	float kante = breite * 0.5 + 7.0 * sin(p.y * 0.008) + 4.0 * sin(p.y * 0.021 + sign(p.x)) - abs(p.x);
	tisch *= mix(0.45, 1.0, smoothstep(0.0, 34.0, -kante));
	vec3 f = farbe.rgb;
	if (muster_an > 0.5) {
		vec3 k = texture(muster, p / muster_gross).rgb;
		f = farbe.rgb * k.r + farbe2.rgb * k.g + farbe3.rgb * k.b;
	}
	// Weiche Wellen im Stoff geben ihm Tiefe
	float w1 = rauschen(p * vec2(0.0075, 0.0028)), w2 = rauschen(p * vec2(0.021, 0.006) + 9.0);
	float welle = w1 * 0.65 + w2 * 0.35;
	float hang = rauschen(p * vec2(0.0075, 0.0028) + vec2(0.10, 0.03)) - w1;
	float licht = 0.80 + 0.32 * welle + hang * 1.1;
	float deckt = 1.0;
	vec3 aus = f * licht;
	if (stoff == 0) {
		aus *= 0.95 + 0.05 * sin(p.x * 1.25) * sin(p.y * 1.25);
	} else if (stoff == 1) {   // Samt
		float flor = rauschen(p * vec2(0.35, 0.12)) * 0.25 + rauschen(p * 0.9) * 0.15;
		aus = f * (0.42 + 1.15 * pow(clamp(welle + hang * 2.0, 0.0, 1.0), 2.0) + flor * 0.5) + 0.05 * pow(welle, 4.0);
	} else if (stoff == 2) {   // Seide
		float g = pow(0.5 + 0.5 * sin(p.x * 0.022 + w1 * 9.0 + w2 * 3.0), 5.0);
		aus = f * (0.62 + 0.28 * welle) + (f * 0.6 + 0.30) * g * mix(0.52, 0.22, dot(f, vec3(0.3, 0.6, 0.1)));
	} else if (stoff == 3) {   // Jeans
		float k = sin((p.x + p.y * 0.8) * 0.95);
		aus = f * (0.86 + 0.16 * rauschen(vec2(p.x * 0.7, p.y * 0.05))) * licht + vec3(0.10, 0.12, 0.15) * smoothstep(0.1, 1.0, k);
	} else if (stoff == 4) {   // Tüll
		float n = max(smoothstep(0.80, 1.0, sin(p.x * 0.42 + p.y * 0.25)), smoothstep(0.80, 1.0, sin(p.x * 0.42 - p.y * 0.25)));
		deckt = 0.50 + 0.38 * n + 0.18 * welle;
		aus = f * (licht + 0.05);
	} else if (stoff == 5) {   // Pailletten
		vec2 q = p / 17.0;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 z = floor(q), c = fract(q) - 0.5;
		float r = zufall(z);
		float funkel = pow(0.5 + 0.5 * sin(r * 40.0 + zeit * (0.6 + r) + (b.y + b.x) * 0.012), 10.0);
		aus = f * (0.42 + 0.55 * r) * smoothstep(0.56, 0.42, length(c)) + (f * 0.7 + 0.35) * funkel * smoothstep(0.5, 0.2, length(c + 0.1)) * 1.3;
	} else if (stoff == 6) {   // Leder
		float narbe = rauschen(p * 0.16) * 0.6 + rauschen(p * 0.4) * 0.4;
		aus = f * (0.72 + 0.35 * narbe) * licht + vec3(0.20) * pow(clamp(welle + hang * 2.5, 0.0, 1.0), 4.0);
	} else if (stoff == 7) {   // Tweed
		float bunt = muster_an > 0.5 ? 0.2 : 0.8;
		f = mix(f, farbe2.rgb, smoothstep(0.58, 0.72, rauschen(p * 0.16)) * bunt);
		f = mix(f, farbe3.rgb, smoothstep(0.66, 0.78, rauschen(p * 0.27 + 40.0)) * bunt * 0.9);
		aus = f * licht * (0.72 + 0.5 * rauschen(p * 0.34 + 9.0));
	} else {                   // Spitze
		float bl = texture(muster, p / muster_gross).r;
		float n = max(smoothstep(0.72, 1.0, sin(p.x * 0.36 + p.y * 0.21)), smoothstep(0.72, 1.0, sin(p.x * 0.36 - p.y * 0.21)));
		deckt = clamp(bl + 0.30 + 0.45 * n, 0.0, 1.0);
		aus = farbe.rgb * (licht * 0.92 + 0.08 * bl);
	}
	// Versäuberte Kante
	float zick = abs(fract(p.y / 26.0) - 0.5) * 2.0;
	aus = mix(aus, aus * 0.55 + 0.25, smoothstep(3.0, 1.0, abs(kante - 6.0 - zick * 15.0)));
	aus *= mix(0.72, 1.0, smoothstep(0.0, 5.0, kante));
	vec3 bild = mix(tisch, mix(tisch * 0.55, aus, deckt), smoothstep(-0.7, 0.7, kante));
	// Lampenlicht rund um die Nadel
	float d = length((b - nadel - vec2(0.0, -lampe * 0.42)) * vec2(0.80, 1.0));
	float an = 1.0 - smoothstep(lampe * 0.55, lampe * 1.25, d);
	bild *= mix(1.0 - dunkel, 1.06, an) * mix(vec3(0.80, 0.86, 1.10), vec3(1.05, 1.0, 0.92), an);
	COLOR = vec4(bild, 1.0);
}
