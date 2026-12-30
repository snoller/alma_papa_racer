// DIE FIGUR UND IHRE KLEIDER ALS FORMELN
// Jede Fläche (Körper, Oberteil, Rock, Ärmel ...) ist ein Gitter mit den Koordinaten u (einmal herum) und v (von oben nach unten).
// Hier steht, wo ein Punkt davon im Raum liegt. Weil die Grafikkarte das ausrechnet, verwandelt sich ein Schnitt
// ganz weich in den nächsten, wenn man etwas ändert, und der Stoff kann schwingen.
// Maße in Metern. Die Figur schaut nach +z, u = 0 ist hinten, u = 0.5 vorne.

uniform int teil = 0;            // 0 Körper, 1 Kopf, 2 Arm, 3 Bein, 4 Schuh, 5 Haare, 10 Oberteil, 11 Rock, 12 Ärmel, 13 Hose, 14 Gürtel
uniform float seite = 1.0;       // 1 = links von der Figur aus gesehen, -1 = rechts
uniform float zeit = 0.0;
uniform float schwung = 0.0;     // wie stark sich die Figur gerade dreht: der Stoff hängt hinterher
uniform float abstand = 0.0;     // wie weit der Stoff vom Körper absteht

// Rock
uniform float rock_saum = 0.35;  // Höhe vom Saum über dem Boden
uniform float rock_weite = 0.18; // wie weit er unten absteht
uniform float rock_form = 1.0;   // Verlauf: klein = sofort weit (Ballkleid), groß = erst unten weit (Meerjungfrau)
uniform float rock_eng = 0.0;    // zieht ihn über den Knien zusammen
uniform float rock_falten = 0.5; // Tiefe der Falten
uniform float rock_zahl = 12.0;  // Anzahl der Falten
uniform float rock_plissee = 0.0;// 1 = scharfe, gebügelte Falten
uniform float rock_stufen = 0.0; // Anzahl der Volants
uniform float rock_hinten = 0.0; // hinten länger (Schleppe)
uniform float guertel_hoch = 0.03;
uniform float rock_bund = 1.17;  // Höhe der Taille
// Oberteil
uniform float ober_weit = 0.0;   // 0 eng, 1 locker fallend
uniform float ober_unten = 1.165;
// Ärmel und Arme
uniform vec3 arm_a = vec3(0.133, 1.462, -0.006);
uniform vec3 arm_b = vec3(0.225, 1.245, -0.035);
uniform vec3 arm_c = vec3(0.235, 1.005, 0.045);
uniform float aermel_lang = 1.0; // bis wohin er reicht (1 = Handgelenk)
uniform float aermel_oben = 0.0; // Puff an der Schulter
uniform float aermel_mitte = 0.0;
uniform float aermel_unten = 0.0;// Weite am Ende
uniform float aermel_bund = 0.0; // unten wieder zusammengenommen
uniform float aermel_ab = 0.0;   // bei freier Schulter: erst hier fängt der Ärmel an, mit einem Gummizug
// Hose
uniform float hose_saum = 0.12;
uniform float hose_oben = 0.0;
uniform float hose_unten = 0.02;

const float PI2 = 6.28318530718;

// Höhe -> halbe Breite, Tiefe vorne, Tiefe hinten
vec3 _zeile(int i) {
	if (i <= 0) return vec3(0.118, 0.068, 0.078);
	if (i == 1) return vec3(0.147, 0.078, 0.104);
	if (i == 2) return vec3(0.153, 0.082, 0.111);
	if (i == 3) return vec3(0.143, 0.081, 0.096);
	if (i == 4) return vec3(0.120, 0.075, 0.073);
	if (i == 5) return vec3(0.103, 0.070, 0.063);
	if (i == 6) return vec3(0.107, 0.073, 0.066);
	if (i == 7) return vec3(0.125, 0.084, 0.078);
	if (i == 8) return vec3(0.135, 0.090, 0.084);
	if (i == 9) return vec3(0.141, 0.087, 0.086);
	if (i == 10) return vec3(0.146, 0.073, 0.078);
	if (i == 11) return vec3(0.139, 0.058, 0.065);
	if (i == 12) return vec3(0.094, 0.047, 0.054);
	if (i == 13) return vec3(0.057, 0.043, 0.048);
	if (i == 14) return vec3(0.041, 0.040, 0.042);
	return vec3(0.036, 0.036, 0.038);
}

float _hoehe(int i) {
	if (i <= 0) return 0.875;
	if (i == 1) return 0.94;
	if (i == 2) return 1.00;
	if (i == 3) return 1.06;
	if (i == 4) return 1.12;
	if (i == 5) return 1.175;
	if (i == 6) return 1.225;
	if (i == 7) return 1.29;
	if (i == 8) return 1.35;
	if (i == 9) return 1.41;
	if (i == 10) return 1.465;
	if (i == 11) return 1.505;
	if (i == 12) return 1.538;
	if (i == 13) return 1.565;
	if (i == 14) return 1.60;
	return 1.70;
}

vec3 rumpf_mass(float y) {
	int i = 0;
	for (int k = 0; k < 15; k++) if (y >= _hoehe(k)) i = k;
	float y0 = _hoehe(i), y1 = _hoehe(i + 1);
	float t = clamp((y - y0) / max(y1 - y0, 0.001), 0.0, 1.0);
	vec3 a = _zeile(i - 1), b = _zeile(i), c = _zeile(i + 1), d = _zeile(i + 2);
	return 0.5 * ((2.0 * b) + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
}

// Ein Querschnitt vom Rumpf: w = Winkel (0 hinten), dick = Abstand nach außen
vec3 rumpf(float w, float y, float dick) {
	vec3 m = rumpf_mass(y);
	float s = sin(w), c = -cos(w);
	float tief = mix(m.z, m.y, smoothstep(-0.25, 0.25, c));
	float e = 2.25;   // etwas eckiger als ein Kreis
	float k = pow(pow(abs(s), e) + pow(abs(c), e), -1.0 / e);
	vec3 p = vec3(s * k * (m.x + dick), y, c * k * (tief + dick));
	// Büste
	vec2 b = vec2(abs(p.x) - 0.060, y - 1.352);
	p.z += step(0.0, c) * 0.027 * exp(-dot(b * vec2(1.0, y > 1.352 ? 0.66 : 1.0), b * vec2(1.0, y > 1.352 ? 0.66 : 1.0)) / 0.0026);
	p.z += 0.010 * smoothstep(1.2, 1.5, y) - 0.012 * smoothstep(1.60, 1.72, y);
	return p;
}

vec3 _bogen(vec3 a, vec3 b, vec3 c, float t) {   // weiche Kurve durch drei Punkte
	vec3 m = 2.0 * b - 0.5 * (a + c);
	return mix(mix(a, m, t), mix(m, c, t), t);
}

float rauschen(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// ---------- Rock ----------

// Faltenprofil: runde Rücken, schmale Täler. Gibt 0 (Tal) bis 1 (Rücken) zurück
float falte(float w) {
	float n = floor(rock_zahl + 0.5);
	float ph = w * n + 1.1 * sin(w * 2.0 + 0.7) + 0.8 * sin(w * 3.0 + 2.1);
	float rund = pow(0.5 + 0.5 * cos(ph), 0.7) * (0.72 + 0.28 * sin(w * 5.0 + 1.3));
	float p = fract(w / PI2 * n * 2.0);
	float scharf = p < 0.82 ? p / 0.82 : (1.0 - p) / 0.18;
	return mix(rund, scharf, rock_plissee);
}

vec3 rock(vec2 uv, out float tal) {
	float w = uv.x * PI2;
	float hinten = 0.5 + 0.5 * cos(w);
	float saum = rock_saum - rock_hinten * pow(hinten, 1.6);
	float y = mix(rock_bund, saum, uv.y);
	float huefte = 1.0;
	float ab_hier = mix(huefte, rock_bund - 0.012, clamp((1.5 - rock_form) / 0.7, 0.0, 1.0));   // weite Röcke schwingen schon ab der Taille aus
	float t = clamp((ab_hier - y) / max(ab_hier - rock_saum, 0.05), 0.0, 1.6);
	// Oben liegt er am Körper, unter der Hüfte fällt er frei
	float s = sin(w), c = -cos(w);
	vec3 oben = rumpf(w, max(y, huefte), abstand);
	oben.y = y;
	float unter = clamp((huefte - y) / max(huefte - rock_saum, 0.05), 0.0, 1.5);
	float rx = 0.155 + abstand, tiefe = mix(0.113, 0.086, smoothstep(-0.25, 0.25, c)) + abstand;
	float eck = mix(pow(pow(abs(s), 2.25) + pow(abs(c), 2.25), -1.0 / 2.25), 1.0, smoothstep(0.0, 0.5, unter));   // erst wie die Hüfte, dann rund
	vec3 frei = vec3(s * rx * eck, y, c * eck * mix(tiefe, rx * 0.88, smoothstep(0.0, 0.5, unter)));
	vec3 p = mix(oben, frei, smoothstep(huefte + 0.004, huefte - 0.09, y));
	vec2 aussen = normalize(vec2(s * 1.0, c * 0.96));
	float zug = rock_eng * exp(-pow((unter - 0.62) / 0.42, 2.0)) * smoothstep(0.05, 0.45, unter);
	float weit = rock_weite * pow(t, rock_form) - zug;
	// Falten werden nach unten tiefer
	float f = falte(w);
	float ab = smoothstep(0.02, 1.0, (rock_bund - y) / max(rock_bund - rock_saum, 0.05));
	float stark = rock_falten * (0.006 + 0.088 * ab) * (0.35 + min(rock_weite * 3.2, 1.5)) * mix(1.0, 0.45, rock_plissee);
	float kraus = rock_falten * 0.0055 * (1.0 - smoothstep(0.0, 0.16, uv.y)) * (0.5 + 0.5 * sin(w * floor(rock_zahl) * 3.0 + 2.0 * sin(w * 4.0)));   // an der Taille gekräuselt
	float welle = (f - mix(0.0, 0.45, smoothstep(0.05, 0.4, ab))) * stark + kraus;
	p.xz += aussen * max(weit + welle, 0.003 - 0.026 * smoothstep(0.1, 0.8, unter));   // nie durch den Körper
	tal = mix(1.0, f, clamp(rock_falten * (0.3 + ab) * (0.5 + rock_weite * 2.0), 0.0, 0.95));
	if (rock_stufen > 0.5) {   // Volants
		float q = uv.y * rock_stufen;
		float g = fract(q);
		float rand = smoothstep(0.0, 1.0, g);
		p.xz += aussen * (rand * 0.045 + 0.016 * rand * sin(w * rock_zahl * 2.0 + floor(q) * 2.4)) * (0.5 + uv.y);
		tal *= 0.45 + 0.55 * smoothstep(0.0, 0.22, g);
	}
	// Schwung: unten hinkt der Stoff der Drehung hinterher und fliegt nach außen
	float frei_haengt = smoothstep(0.1, 1.0, ab) * min(rock_weite * 3.5 + 0.25, 1.0);
	float dreh = -schwung * 0.55 * frei_haengt * ab;
	p.xz = mat2(vec2(cos(dreh), sin(dreh)), vec2(-sin(dreh), cos(dreh))) * p.xz;
	p.xz *= 1.0 + abs(schwung) * 0.16 * frei_haengt * ab;
	p.y += abs(schwung) * 0.05 * frei_haengt * ab;
	p.xz += aussen * 0.006 * frei_haengt * ab * sin(zeit * 1.3 + w * 3.0);
	p.x += 0.007 * frei_haengt * ab * sin(zeit * 0.9);
	// Was länger ist als bis zum Boden, legt sich nach hinten
	float zuviel = max(0.012 - p.y, 0.0);
	p.z -= zuviel * 0.95;
	p.y = max(p.y, 0.012 + 0.018 * f * smoothstep(0.0, 0.1, zuviel));
	return p;
}

// ---------- Ärmel und Arme ----------

float arm_dick(float t) {
	float r = mix(0.043, 0.036, smoothstep(0.0, 0.25, t));
	r = mix(r, 0.0285, smoothstep(0.3, 0.52, t));
	r += 0.0035 * exp(-pow((t - 0.62) / 0.1, 2.0));
	return mix(r, 0.0185, smoothstep(0.62, 1.0, t));
}

vec3 roehre(vec3 a, vec3 b, vec3 c, float t, float w, float r, vec2 quetsch) {
	vec3 m = _bogen(a, b, c, t);
	vec3 r1 = normalize(_bogen(a, b, c, t + 0.02) - _bogen(a, b, c, t - 0.02));
	vec3 q = normalize(cross(r1, vec3(0.0, 0.0, 1.0)));
	vec3 n = cross(q, r1);
	return m + (q * cos(w) * quetsch.x + n * sin(w) * quetsch.y) * r;
}

vec3 aermel(vec2 uv, out float tal) {
	float w = uv.x * PI2, t = uv.y * aermel_lang;
	float r = arm_dick(t) + abstand;
	float oben = aermel_oben * exp(-pow((uv.y - 0.32) / 0.33, 2.0)) * 0.085;
	float unten = aermel_unten * pow(uv.y, 2.2) * 0.12;
	float bauch = aermel_mitte * sin(min(uv.y * 1.05, 1.0) * 3.14159) * 0.05;
	float bund = 1.0 - aermel_bund * smoothstep(0.86, 0.97, uv.y);
	float weit = (oben + unten + bauch) * bund;
	if (aermel_ab > 0.01) weit *= smoothstep(aermel_ab - 0.02, aermel_ab + 0.16, uv.y);
	float n = 9.0;
	float f = pow(0.5 + 0.5 * cos(w * n + 1.5 * sin(w * 2.0) + uv.y * 2.0), 0.75);
	tal = mix(1.0, f, clamp(weit * 16.0, 0.0, 0.85));
	r += weit * (0.78 + 0.44 * (f - 0.4));
	// weiter Stoff hängt nach unten durch
	float zu = clamp(1.0 - uv.y / 0.09, 0.0, 1.0);   // Ärmelkugel: oben rund geschlossen
	r *= sqrt(max(1.0 - zu * zu, 0.0));
	vec3 p = roehre(arm_a, arm_b, arm_c, max(uv.y - 0.09, 0.0) / 0.91 * aermel_lang - zu * (0.105 + oben * 0.35), w, r, vec2(1.0));
	p.y -= weit * 0.55 * uv.y;
	float knick = exp(-pow((t - 0.5) / 0.08, 2.0)) * (1.0 - clamp(weit * 20.0, 0.0, 1.0));
	p += normalize(p - _bogen(arm_a, arm_b, arm_c, t)) * 0.0022 * sin(t * 90.0 + sin(w) * 2.0) * knick;
	p.x += weit * 0.12 * sin(zeit * 1.1) * uv.y - schwung * weit * 0.5 * uv.y;
	p.x *= seite;
	return p;
}

vec3 arm(vec2 uv) {
	float t = uv.y;
	if (t < 0.80) {   // oben eine runde Schulterkappe
		float k = t / 0.80, kappe = 0.085, q = clamp(1.0 - k / kappe, 0.0, 1.0);
		float r = arm_dick(max(k, kappe) - kappe * 0.4) * sqrt(max(1.0 - q * q, 0.0));
		return roehre(arm_a, arm_b, arm_c, max(k - kappe, 0.0) / (1.0 - kappe) - q * 0.105, uv.x * PI2, r, vec2(1.0)) * vec3(seite, 1.0, 1.0);
	}
	// Hand: flach und schmal, die Finger laufen zusammen
	float h = (t - 0.80) / 0.20;
	vec3 r1 = normalize(arm_c - _bogen(arm_a, arm_b, arm_c, 0.94));
	r1 = normalize(r1 + vec3(-0.12, -0.35, 0.10) * h);
	vec3 m = arm_c + r1 * h * 0.165;
	float breit = mix(0.0185, 0.036, smoothstep(0.0, 0.32, h)) * (1.0 - 0.42 * smoothstep(0.45, 0.95, h)) * sqrt(max(1.0 - pow(max(h - 0.86, 0.0) / 0.14, 2.0), 0.0));
	float flach = mix(1.0, 0.36, smoothstep(0.0, 0.35, h));
	float w = uv.x * PI2;
	vec3 q = normalize(cross(r1, vec3(-0.42 * smoothstep(0.0, 0.4, h), 0.0, 1.0))), n = cross(q, r1);   // schmale Seite nach außen, breite nach vorne
	vec3 p = m + n * sin(w) * breit + q * cos(w) * breit * flach;
	float finger = smoothstep(0.52, 0.62, h) * smoothstep(1.0, 0.9, h);   // angedeutete Finger
	p -= q * sign(cos(w)) * 0.0022 * finger * pow(abs(sin(sin(w) * 6.4)), 6.0);
	return p * vec3(seite, 1.0, 1.0);
}

// ---------- Beine, Hose, Schuhe ----------

vec3 bein_a() { return vec3(0.066, 0.965, -0.008); }
vec3 bein_b() { return seite > 0.0 ? vec3(0.066, 0.52, 0.018) : vec3(0.062, 0.525, 0.052); }
vec3 bein_c() { return seite > 0.0 ? vec3(0.056, 0.115, -0.030) : vec3(0.030, 0.115, 0.045); }

float bein_dick(float t) {
	float r = mix(0.074, 0.045, smoothstep(0.02, 0.52, t));
	r += 0.0115 * exp(-pow((t - 0.66) / 0.13, 2.0));
	return mix(r, 0.0245, smoothstep(0.62, 0.97, t));
}

vec3 bein(vec2 uv) {
	float w = uv.x * PI2, t = uv.y;
	vec3 p = roehre(bein_a(), bein_b(), bein_c(), t, w, bein_dick(t), vec2(1.0, 1.04));
	p.z -= 0.012 * exp(-pow((t - 0.68) / 0.14, 2.0)) * step(0.0, -sin(w)) * -1.0 * 0.0;
	return p * vec3(seite, 1.0, 1.0);
}

// Ein Hosenbein beginnt oben als halber Rumpf und wird unterm Schritt zur Röhre. So passt die Hose ohne Lücke
vec3 hose(vec2 uv, out float tal) {
	float w = uv.x * PI2, y = mix(rock_bund, hose_saum, uv.y);
	float t = (bein_a().y - y) / (bein_a().y - bein_c().y);
	float v = clamp(t, 0.0, 1.2);
	float weit = hose_oben * 0.026 * (1.0 - 0.3 * v) + hose_unten * 0.20 * pow(v, hose_unten > 0.35 ? 1.4 : 2.6);
	float f = pow(0.5 + 0.5 * cos(w * 5.0 + 1.2 * sin(w * 2.0) + seite), 0.8);
	tal = mix(1.0, f, clamp(weit * 7.0, 0.0, 0.8) * smoothstep(0.0, 0.2, v));
	float r = bein_dick(clamp(t, 0.0, 1.0)) + abstand + weit * (0.8 + 0.5 * (f - 0.5) * smoothstep(0.02, 0.2, v));
	vec3 unten = roehre(bein_a(), bein_b(), bein_c(), max(t, -0.12), w, r, vec2(1.0, 1.04));
	float innen = max(cos(w), 0.0);   // oben berühren sich die Beine, sonst sieht man im Schritt ein Loch
	unten.x -= innen * innen * max(unten.x + 0.002, 0.0) * smoothstep(0.62, 0.36, t);
	float falte_vorn = exp(-pow((sin(w) - 1.0) / 0.012, 2.0));   // Bügelfalte
	unten.z += 0.004 * falte_vorn * step(0.0, sin(w));
	float mehr = abstand + hose_oben * 0.020 * smoothstep(rock_bund, rock_bund - 0.12, y);
	float yo = max(y, 0.89);
	vec3 oben = cos(w) < 0.0 ? rumpf(4.71238898 - w, yo, mehr) : vec3(0.0, yo, mix(rumpf(0.0, yo, mehr).z, rumpf(3.14159265, yo, mehr).z, 0.5 + 0.5 * sin(w)));
	oben.y = y;
	vec3 p = mix(oben, unten, smoothstep(0.985, 0.845, y));
	p.x += (weit * 0.06 * sin(zeit * 1.2 + seite) - schwung * weit * 0.4) * v;
	p.y = max(p.y, 0.012);
	return p * vec3(seite, 1.0, 1.0);
}

vec3 schuh(vec2 uv) {   // Pumps: von der Ferse zur Spitze
	float t = uv.y, w = uv.x * PI2;
	vec3 fuss = bein_c();
	vec3 a = fuss + vec3(0.0, -0.022, -0.038), c = vec3(fuss.x + 0.012, 0.016, fuss.z + 0.150);
	vec3 b = fuss + vec3(0.002, -0.052, 0.052);
	float breit = 0.027 * pow(sin(clamp(t * 0.93 + 0.055, 0.0, 1.0) * 3.14159), 0.55) + 0.006 * exp(-pow((t - 0.66) / 0.16, 2.0));
	vec3 m = _bogen(a, b, c, t);
	float hoch = mix(0.036, 0.013, smoothstep(0.1, 0.85, t));
	float spitze = sqrt(clamp((1.0 - t) * 9.0, 0.0, 1.0));   // vorne geschlossen
	breit *= spitze; hoch *= spitze;
	vec3 p = m + vec3(cos(w) * breit, (sin(w) > 0.0 ? sin(w) * hoch * (1.0 - 0.25 * t) : sin(w) * 0.012 * spitze), 0.0);
	return p * vec3(seite, 1.0, 1.0);
}

vec3 absatz(vec2 uv) {   // schlank und nach unten schmaler
	float w = uv.x * PI2, t = min(uv.y * 1.08, 1.0);
	vec3 oben = bein_c() + vec3(0.0, -0.028, -0.036), fuss = vec3(bein_c().x, 0.001, bein_c().z - 0.044);
	float r = mix(0.0165, 0.0055, smoothstep(0.0, 0.55, t)) * (uv.y > 0.98 ? 0.0 : 1.0);
	return (mix(oben, fuss, t) + vec3(cos(w) * r, 0.0, sin(w) * r)) * vec3(seite, 1.0, 1.0);
}

vec3 stoffprobe(vec2 uv, out float tal) {
	float x = (uv.x - 0.5), y = uv.y;
	float f = 0.5 + 0.5 * sin(x * 24.0 + 1.4 * sin(y * 3.0 + 0.4) + 2.2 * x * y);
	tal = mix(1.0, f, 0.75 * smoothstep(0.05, 0.6, y));
	return vec3(x * (0.44 + 0.12 * y), 0.5 - y * 0.5, 0.055 * f * smoothstep(-0.1, 0.8, y));
}

// ---------- Kopf ----------

// Kopfform (die Zahlen stehen in entwurf.gd bei KOPFFORMEN). Die Haare benutzen dieselben, darum passen sie immer
uniform float kopf_breit = 1.0;
uniform float kopf_lang = 1.0;   // nur nach unten: langes oder kurzes Kinn
uniform float kinn_spitz = 1.0;
uniform float wangen = 0.0;
uniform float kiefer = 0.0;
uniform float nase = 1.0;

vec3 kopf(vec2 uv, float dick) {
	float w = uv.x * PI2, h = uv.y * 3.14159265;
	float voll_rund = pow(max(sin(h), 0.0), 0.78);   // oben schön gewölbt, unten ein weiches Kinn
	vec3 e = vec3(voll_rund * sin(w), cos(h), -voll_rund * cos(w));
	float unten = smoothstep(0.25, -1.0, e.y);
	float breit = 0.070 * kopf_breit * (1.0 - 0.40 * kinn_spitz * unten * unten);
	breit += 0.0075 * wangen * exp(-pow((e.y + 0.28) / 0.30, 2.0)) + 0.0120 * kiefer * exp(-pow((e.y + 0.70) / 0.24, 2.0));
	vec3 r = vec3(breit, 0.112 * mix(1.0, kopf_lang, smoothstep(0.0, -0.5, e.y)), 0.084 * (1.0 - 0.10 * unten));
	vec3 p = e * (r + dick);
	p.z += 0.010 * unten - 0.020 * unten * step(0.0, -e.z) * -e.z * -1.0 * 0.0;
	if (e.z > 0.0) {   // Gesicht: angedeutet, wie bei einer edlen Schaufensterfigur
		float x = p.x, y = p.y;
		p.z -= 0.006 * smoothstep(0.05, 0.0, abs(y - 0.006)) * smoothstep(0.012, 0.030, abs(x)) * smoothstep(0.062, 0.040, abs(x));   // Augenhöhlen
		p.z += 0.0165 * nase * exp(-x * x / 0.000085) * smoothstep(0.024, -0.030, y) * smoothstep(-0.049, -0.036, y);   // Nase
		p.z += 0.0055 * exp(-x * x / 0.00045) * exp(-pow((y + 0.058) / 0.0085, 2.0));   // Lippen
		p.z += 0.0065 * exp(-x * x / 0.0004) * exp(-pow((y + 0.092) / 0.014, 2.0));   // Kinn
		p.z += 0.0035 * exp(-pow((abs(x) - 0.038) / 0.014, 2.0)) * exp(-pow((y + 0.022) / 0.02, 2.0));   // Wangenknochen
	}
	return p + vec3(0.0, 1.785, 0.020);
}
