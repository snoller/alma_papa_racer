// DAS STUDIOLICHT: ein großes weiches Fensterlicht von links vorne, eine kühle Kante von rechts hinten, etwas Wärme von unten.
// Selbst gerechnet, damit es auf jedem Gerät gleich edel aussieht und wenig Kraft braucht.

uniform vec3 licht_haupt : source_color = vec3(1.0, 0.965, 0.92);
uniform vec3 licht_kante : source_color = vec3(0.72, 0.82, 1.0);
uniform vec3 licht_boden : source_color = vec3(0.85, 0.66, 0.50);
uniform float licht_stark = 1.0;
uniform float kante_stark = 1.0;

const vec3 L_HAUPT = vec3(-0.510, 0.560, 0.653);
const vec3 L_KANTE = vec3(0.780, 0.300, -0.549);

float weich(float d, float w) {
	return pow(clamp((d + w) / (1.0 + w), 0.0, 1.0), 1.35);
}

// Wie viel Licht fällt auf eine matte Fläche?
vec3 matt(vec3 n, float ao) {
	vec3 l = licht_haupt * weich(dot(n, L_HAUPT), 0.22) * 1.12 * licht_stark;
	l += licht_kante * weich(dot(n, L_KANTE), 0.05) * 0.55 * kante_stark;
	l += mix(licht_boden * 0.10, vec3(0.30, 0.32, 0.36), 0.5 + 0.5 * n.y) * mix(0.35, 1.0, licht_stark);
	return l * mix(0.16, 1.0, ao);
}

// Was spiegelt sich? Leuchtwände im Studio, in Richtung r. weit = wie verschwommen
vec3 spiegel(vec3 r, float weit) {
	float a = 1.0 - smoothstep(0.28, 0.42 + weit * 1.3, distance(r, normalize(vec3(-0.62, 0.38, 0.69))));
	float b = 1.0 - smoothstep(0.10, 0.20 + weit * 1.1, abs(dot(r, normalize(vec3(0.62, 0.0, 0.78))) - 0.99) * 6.0 + max(-r.y, 0.0));
	float c = 1.0 - smoothstep(0.16, 0.34 + weit, distance(r, normalize(vec3(0.85, 0.25, -0.45))));
	vec3 l = licht_haupt * a * 1.5 * licht_stark + licht_haupt * b * 0.45 * licht_stark + licht_kante * c * 1.3 * kante_stark;
	return l + mix(vec3(0.030, 0.026, 0.026), vec3(0.15, 0.16, 0.19), smoothstep(-0.5, 0.9, r.y)) * mix(0.4, 1.0, licht_stark);
}

vec3 abzug(vec3 f) {   // wie ein guter Fotoabzug: helle Stellen laufen weich aus
	f = max(f, vec3(0.0));
	return f * (1.0 + f * 0.18) / (1.0 + f * 0.42);
}
