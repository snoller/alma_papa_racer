// DER LICHTRECHNER: verfolgt für jeden Bildpunkt Hunderte Lichtstrahlen durch den Raum (Path Tracing), wie in der Wirklichkeit.
// Wird nur zum Herstellen der Hintergrundbilder gebraucht, nicht im Spiel. Bauen und benutzen: siehe raeume.sh
#pragma once
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <string>
#include <thread>
#include <vector>
using namespace std;

typedef float F;
const F PI = 3.14159265f, INF = 1e30f;
struct V { F x = 0, y = 0, z = 0; V() {} V(F a) : x(a), y(a), z(a) {} V(F a, F b, F c) : x(a), y(b), z(c) {} F operator[](int i) const { return (&x)[i]; } F &operator[](int i) { return (&x)[i]; } };
inline V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
inline V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
inline V operator*(V a, V b) { return {a.x * b.x, a.y * b.y, a.z * b.z}; }
inline V operator/(V a, F b) { return {a.x / b, a.y / b, a.z / b}; }
inline V operator-(V a) { return {-a.x, -a.y, -a.z}; }
inline V &operator+=(V &a, V b) { a = a + b; return a; }
inline V &operator*=(V &a, V b) { a = a * b; return a; }
inline F dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
inline V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
inline F len(V a) { return sqrtf(dot(a, a)); }
inline V norm(V a) { F l = len(a); return l > 1e-12f ? a / l : V(0, 1, 0); }
inline F mix(F a, F b, F t) { return a + (b - a) * t; }
inline V mix(V a, V b, F t) { return a + (b - a) * V(t); }
inline F klemm(F x, F a = 0, F b = 1) { return x < a ? a : x > b ? b : x; }
inline F weich(F a, F b, F x) { F t = klemm((x - a) / (b - a)); return t * t * (3 - 2 * t); }
inline F teil(F x) { return x - floorf(x); }
inline F hell(V c) { return 0.2126f * c.x + 0.7152f * c.y + 0.0722f * c.z; }
inline V farbe(uint32_t h) { auto f = [](int c) { F x = c / 255.f; return x <= 0.04045f ? x / 12.92f : powf((x + 0.055f) / 1.055f, 2.4f); }; return {f(h >> 16 & 255), f(h >> 8 & 255), f(h & 255)}; }

struct Zufall { uint64_t s; Zufall(uint64_t a) : s(a * 0x9E3779B97F4A7C15ull + 0x1234567) { (*this)(); (*this)(); } F operator()() { s ^= s >> 12; s ^= s << 25; s ^= s >> 27; return (uint32_t)((s * 0x2545F4914F6CDD1Dull) >> 40) / 16777216.f; } };

// ---------- Rauschen ----------
inline F streu(int x, int y, int z) { uint32_t h = x * 374761393u + y * 668265263u + z * 2147483647u; h = (h ^ (h >> 13)) * 1274126177u; h ^= h >> 16; h *= 2654435761u; h ^= h >> 15; return (h & 0xffffff) / 16777216.f; }
inline F rausch(V p) {
	int x = floorf(p.x), y = floorf(p.y), z = floorf(p.z); F u = p.x - x, v = p.y - y, w = p.z - z; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); w = w * w * (3 - 2 * w);
	auto e = [&](int a, int b) { return mix(mix(streu(x, y + a, z + b), streu(x + 1, y + a, z + b), u), 0.f, 0.f); };
	return mix(mix(e(0, 0), e(1, 0), v), mix(e(0, 1), e(1, 1), v), w);
}
inline F wolke(V p, int n = 5) { F s = 0, a = 0.5f; for (int i = 0; i < n; i++) { s += a * rausch(p); p = p * V(2.03f) + V(17.1f, 3.7f, 9.2f); a *= 0.5f; } return s / (1 - powf(0.5f, n)); }

// ---------- Lage im Raum ----------
struct M { V a{1, 0, 0}, b{0, 1, 0}, c{0, 0, 1}, o{0, 0, 0}; V p(V q) const { return a * V(q.x) + b * V(q.y) + c * V(q.z) + o; } V r(V q) const { return a * V(q.x) + b * V(q.y) + c * V(q.z); } };
inline M operator*(const M &m, const M &n) { M e; e.a = m.r(n.a); e.b = m.r(n.b); e.c = m.r(n.c); e.o = m.p(n.o); return e; }
inline M nach(V o) { M m; m.o = o; return m; }
inline M nach(F x, F y, F z) { return nach(V(x, y, z)); }
inline M dreh(V achse, F w) { V u = norm(achse); F c = cosf(w), s = sinf(w); auto R = [&](V v) { return v * V(c) + cross(u, v) * V(s) + u * V(dot(u, v) * (1 - c)); }; M m; m.a = R({1, 0, 0}); m.b = R({0, 1, 0}); m.c = R({0, 0, 1}); return m; }
inline M dY(F w) { return dreh({0, 1, 0}, w); }
inline M dX(F w) { return dreh({1, 0, 0}, w); }
inline M dZ(F w) { return dreh({0, 0, 1}, w); }
inline M gross(V s) { M m; m.a = {s.x, 0, 0}; m.b = {0, s.y, 0}; m.c = {0, 0, s.z}; return m; }

// ---------- Material ----------
struct Punkt { V p, n, ng, q; F u = 0, v = 0; int stoff = 0; F t = 0; };   // q = Ort im Bauteil, damit Maserung mitdreht
struct Ober { V farbe; F rauh = 0.6f, glanz = 0.04f; V leucht; F hoehe = 0; };
struct Stoff {
	V farbe{0.5f}; F rauh = 0.6f, glanz = 0.04f; bool metall = false; int art = 0;   // art: 0 fest, 1 dünnes Glas, 2 dickes Glas, 3 lichtdurchlässig (Lampenschirm, Vorhang), 4 unsichtbar für Kamera
	F durch = 0; V leucht{0}; bool lampe = false; F bump = 0; function<void(const Punkt &, Ober &)> tex;
};

struct Licht { int art; V o, u, v, n; V farbe; F r = 0, eng = 0, weit = 0; };   // art: 0 Rechteck, 1 Kugel, 2 Scheinwerfer, 3 Sonne

struct Szene {
	vector<V> P, N, Q; vector<F> U, W; vector<int> S; vector<Stoff> stoffe; vector<Licht> lichter;
	function<V(V)> himmel = [](V) { return V(0); }; bool tor = false;   // tor: Himmelslicht kommt nur über die Rechteck-Lichter herein
	vector<V> maschine, schild; F nebel = 0; F belichtung = 1; V schatten{1}, lichtton{1}; F bluete = 0.08f;
	struct Kn { V lo, hi; int l, n; }; vector<Kn> baum; vector<int> reihe;
	int stoff(Stoff s) { stoffe.push_back(s); return stoffe.size() - 1; }
	int matt(V f, F rauh = 0.7f, F bump = 0) { Stoff s; s.farbe = f; s.rauh = rauh; s.bump = bump; return stoff(s); }
	int metall(V f, F rauh) { Stoff s; s.farbe = f; s.rauh = rauh; s.metall = true; return stoff(s); }
	int leuchte(V f) { Stoff s; s.farbe = V(0); s.leucht = f; return stoff(s); }
	void ecke(V p, V n, V q, F u, F v) { P.push_back(p); N.push_back(n); Q.push_back(q); U.push_back(u); W.push_back(v); }
	// Ein Gitter f(u,v) -> Ort. Normalen aus den Nachbarn, zu = schließt sich in u-Richtung
	void netz(int nu, int nv, function<V(F, F)> f, int st, const M &m = M(), bool zu = false, bool um = false) {
		vector<V> g((nu + 1) * (nv + 1)), n(g.size());
		for (int j = 0; j <= nv; j++) for (int i = 0; i <= nu; i++) g[j * (nu + 1) + i] = f((F)i / nu, (F)j / nv);
		auto G = [&](int i, int j) { if (zu) i = (i % nu + nu) % nu; else i = max(0, min(nu, i)); return g[max(0, min(nv, j)) * (nu + 1) + i]; };
		for (int j = 0; j <= nv; j++) for (int i = 0; i <= nu; i++) { V du = G(i + 1, j) - G(i - 1, j), dv = G(i, j + 1) - G(i, j - 1); V k = cross(du, dv); if (len(k) < 1e-12f) { dv = G(i, j + 2) - G(i, j - 2); du = G(i + 1, max(1, min(nv - 1, j))) - G(i - 1, max(1, min(nv - 1, j))); k = cross(du, dv); } n[j * (nu + 1) + i] = norm(k) * V(um ? -1.f : 1.f); }
		for (int j = 0; j < nv; j++) for (int i = 0; i < nu; i++) { int a = j * (nu + 1) + i, id[6] = {a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1}; for (int k : id) ecke(m.p(g[k]), norm(m.r(n[k])), g[k], (F)(k % (nu + 1)) / nu, (F)(k / (nu + 1)) / nv); S.push_back(st); S.push_back(st); }
	}
	void flaeche(V o, V u, V v, int st, const M &m = M()) { V n = norm(cross(u, v)); V e[4] = {o, o + u, o + u + v, o + v}; int id[6] = {0, 1, 2, 0, 2, 3}; F U4[4] = {0, 1, 1, 0}, V4[4] = {0, 0, 1, 1}; for (int k : id) ecke(m.p(e[k]), norm(m.r(n)), e[k], U4[k], V4[k]); S.push_back(st); S.push_back(st); }
	void dreieck(V a, V b, V c, int st, const M &m = M()) { V n = norm(cross(b - a, c - a)); for (V p : {a, b, c}) ecke(m.p(p), norm(m.r(n)), p, 0, 0); S.push_back(st); }
	// Kasten mit abgerundeten Kanten (echte Dinge haben nie scharfe Kanten, darum glänzen sie dort)
	void kasten(V m0, V g, int st, const M &m = M(), F r = 0.006f) {
		V h = g * V(0.5f); r = min(r, min(h.x, min(h.y, h.z)) * 0.9f);
		for (int ax = 0; ax < 3; ax++) for (int s = -1; s <= 1; s += 2) {
			int iu = (ax + 1) % 3, iv = (ax + 2) % 3; F Lu[6] = {-h[iu], -h[iu] + r * 0.42f, -h[iu] + r, h[iu] - r, h[iu] - r * 0.42f, h[iu]}, Lv[6] = {-h[iv], -h[iv] + r * 0.42f, -h[iv] + r, h[iv] - r, h[iv] - r * 0.42f, h[iv]};
			V p[6][6], n[6][6];
			for (int i = 0; i < 6; i++) for (int j = 0; j < 6; j++) { V q; q[ax] = s * h[ax]; q[iu] = Lu[i]; q[iv] = Lv[j]; V in; for (int k = 0; k < 3; k++) in[k] = klemm(q[k], -(h[k] - r), h[k] - r); V d = norm(q - in); p[i][j] = in + d * V(r) + m0; n[i][j] = d; }
			for (int i = 0; i < 5; i++) for (int j = 0; j < 5; j++) { int a[6][2] = {{i, j}, {i + 1, j}, {i + 1, j + 1}, {i, j}, {i + 1, j + 1}, {i, j + 1}}; for (auto &k : a) ecke(m.p(p[k[0]][k[1]]), norm(m.r(n[k[0]][k[1]])), p[k[0]][k[1]], (F)k[0] / 5, (F)k[1] / 5); S.push_back(st); S.push_back(st); }
		}
	}
	void dreher(vector<V> prof, int st, const M &m = M(), int seg = 40, F oval = 1) {   // Drehteil: prof = (Radius, Höhe)
		vector<V> p; int n = prof.size(); for (int i = 0; i < n - 1; i++) { V a = prof[max(0, i - 1)], b = prof[i], c = prof[i + 1], d = prof[min(n - 1, i + 2)]; for (int k = 0; k < 6; k++) { F t = k / 6.f; p.push_back((b * V(2) + (c - a) * V(t) + (a * V(2) - b * V(5) + c * V(4) - d) * V(t * t) + (b * V(3) - a - c * V(3) + d) * V(t * t * t)) * V(0.5f)); } } p.push_back(prof[n - 1]);
		int nv = p.size() - 1; netz(seg, nv, [&](F u, F v) { V q = p[(int)roundf(v * nv)]; F w = u * 2 * PI; return V(cosf(w) * max(q.x, 0.f), q.y, sinf(w) * max(q.x, 0.f) * oval); }, st, m, true, true);
	}
	void kugel(V o, V r, int st, const M &m = M(), int n = 20) { netz(n, n / 2, [=](F u, F v) { F a = u * 2 * PI, b = v * PI; return o + V(cosf(a) * sinf(b), cosf(b), sinf(a) * sinf(b)) * r; }, st, m, true); }
	void rohr(vector<V> w, F r, int st, const M &m = M(), int seg = 10, F ende = -1) {   // Rohr entlang von Punkten (weich verbunden)
		vector<V> p; int n = w.size(); int fein = n > 2 ? 8 : 1; for (int i = 0; i < n - 1; i++) { V a = w[max(0, i - 1)], b = w[i], c = w[i + 1], d = w[min(n - 1, i + 2)]; for (int k = 0; k < fein; k++) { F t = (F)k / fein; p.push_back((b * V(2) + (c - a) * V(t) + (a * V(2) - b * V(5) + c * V(4) - d) * V(t * t) + (b * V(3) - a - c * V(3) + d) * V(t * t * t)) * V(0.5f)); } } p.push_back(w[n - 1]);
		int nv = p.size() - 1; V alt(0); vector<V> A(nv + 1), B(nv + 1); for (int i = 0; i <= nv; i++) { V t = norm(p[min(nv, i + 1)] - p[max(0, i - 1)]); V a = i == 0 ? cross(t, fabsf(t.y) < 0.9f ? V(0, 1, 0) : V(1, 0, 0)) : alt - t * V(dot(alt, t)); a = norm(a); A[i] = a; B[i] = cross(t, a); alt = a; }
		netz(seg, nv, [&](F u, F v) { int i = (int)roundf(v * nv); F a = u * 2 * PI, q = ende < 0 ? r : mix(r, ende, v); return p[i] + A[i] * V(cosf(a) * q) + B[i] * V(sinf(a) * q); }, st, m, true, true);
	}
	void scheibe(V o, F r, int st, const M &m = M(), int seg = 40, F r2 = 0) { netz(seg, 1, [=](F u, F v) { F a = u * 2 * PI, q = mix(r2, r, v); return o + V(cosf(a) * q, 0, sinf(a) * q); }, st, m, true, false); }

	// ---------- Suchbaum ----------
	void baue() {
		int n = S.size(); reihe.resize(n); vector<V> lo(n), hi(n), mi(n);
		for (int i = 0; i < n; i++) { reihe[i] = i; V a = P[i * 3], b = P[i * 3 + 1], c = P[i * 3 + 2]; for (int k = 0; k < 3; k++) { lo[i][k] = min(a[k], min(b[k], c[k])); hi[i][k] = max(a[k], max(b[k], c[k])); } mi[i] = (lo[i] + hi[i]) * V(0.5f); }
		baum.clear(); baum.reserve(n * 2); baum.push_back({});
		function<void(int, int, int)> teile = [&](int k, int a, int b) {
			V l(INF), h(-INF), cl(INF), ch(-INF); for (int i = a; i < b; i++) { int t = reihe[i]; for (int q = 0; q < 3; q++) { l[q] = min(l[q], lo[t][q]); h[q] = max(h[q], hi[t][q]); cl[q] = min(cl[q], mi[t][q]); ch[q] = max(ch[q], mi[t][q]); } }
			baum[k].lo = l; baum[k].hi = h; if (b - a <= 4) { baum[k].l = a; baum[k].n = b - a; return; }
			V d = ch - cl; int ax = d.x > d.y ? (d.x > d.z ? 0 : 2) : (d.y > d.z ? 1 : 2); int m = (a + b) / 2;
			if (d[ax] > 1e-9f) {   // günstigster Schnitt (SAH mit 16 Fächern)
				const int B = 16; V bl[B], bh[B]; int cn[B] = {}; for (int i = 0; i < B; i++) bl[i] = V(INF), bh[i] = V(-INF);
				auto fach = [&](int t) { return min(B - 1, (int)((mi[t][ax] - cl[ax]) / d[ax] * B)); };
				for (int i = a; i < b; i++) { int t = reihe[i], f = fach(t); cn[f]++; for (int q = 0; q < 3; q++) { bl[f][q] = min(bl[f][q], lo[t][q]); bh[f][q] = max(bh[f][q], hi[t][q]); } }
				auto fl = [](V l, V h) { V e = h - l; return e.x < 0 ? 0.f : e.x * e.y + e.y * e.z + e.z * e.x; }; F best = INF; int wo = -1;
				for (int s = 1; s < B; s++) { V l1(INF), h1(-INF), l2(INF), h2(-INF); int n1 = 0, n2 = 0; for (int i = 0; i < B; i++) for (int q = 0; q < 3; q++) { if (i < s) { l1[q] = min(l1[q], bl[i][q]); h1[q] = max(h1[q], bh[i][q]); } else { l2[q] = min(l2[q], bl[i][q]); h2[q] = max(h2[q], bh[i][q]); } } for (int i = 0; i < B; i++) (i < s ? n1 : n2) += cn[i]; F c = fl(l1, h1) * n1 + fl(l2, h2) * n2; if (n1 && n2 && c < best) best = c, wo = s; }
				if (wo > 0) m = partition(reihe.begin() + a, reihe.begin() + b, [&](int t) { return fach(t) < wo; }) - reihe.begin();
			}
			if (m == a || m == b) m = (a + b) / 2; int c = baum.size(); baum.push_back({}); baum.push_back({}); baum[k].l = c; baum[k].n = 0; teile(c, a, m); teile(c + 1, m, b);
		};
		teile(0, 0, n);
	}
	// Was trifft der Strahl zuerst? tr: Tri-Nummer, baryzentrisch
	int treffe(V o, V d, F &t, F &bu, F &bv, bool irgend = false, int ohne = -1) const {
		V inv(1 / (fabsf(d.x) < 1e-12f ? 1e-12f : d.x), 1 / (fabsf(d.y) < 1e-12f ? 1e-12f : d.y), 1 / (fabsf(d.z) < 1e-12f ? 1e-12f : d.z)); int st[64], sp = 0, erg = -1; st[sp++] = 0;
		auto kiste = [&](const Kn &k) { F a = 1e-5f, b = t; for (int i = 0; i < 3; i++) { F x = (k.lo[i] - o[i]) * inv[i], y = (k.hi[i] - o[i]) * inv[i]; if (x > y) swap(x, y); a = max(a, x); b = min(b, y); } return a <= b ? a : INF; };
		while (sp) {
			const Kn &k = baum[st[--sp]];
			if (k.n) { for (int i = k.l; i < k.l + k.n; i++) { int tr = reihe[i]; if (tr == ohne) continue; V a = P[tr * 3], e1 = P[tr * 3 + 1] - a, e2 = P[tr * 3 + 2] - a, h = cross(d, e2); F det = dot(e1, h); if (fabsf(det) < 1e-14f) continue; F f = 1 / det; V s = o - a; F u = f * dot(s, h); if (u < 0 || u > 1) continue; V q = cross(s, e1); F v = f * dot(d, q); if (v < 0 || u + v > 1) continue; F x = f * dot(e2, q); if (x > 2e-4f && x < t) { t = x; bu = u; bv = v; erg = tr; if (irgend) return erg; } } }
			else { F a = kiste(baum[k.l]), b = kiste(baum[k.l + 1]); int c1 = k.l, c2 = k.l + 1; if (a > b) swap(a, b), swap(c1, c2); if (b < INF) st[sp++] = c2; if (a < INF) st[sp++] = c1; }
		}
		return erg;
	}
	void fuelle(int tr, V o, V d, F t, F u, F v, Punkt &h) const { F w = 1 - u - v; int i = tr * 3; h.t = t; h.p = o + d * V(t); h.ng = norm(cross(P[i + 1] - P[i], P[i + 2] - P[i])); h.n = norm(N[i] * V(w) + N[i + 1] * V(u) + N[i + 2] * V(v)); h.q = Q[i] * V(w) + Q[i + 1] * V(u) + Q[i + 2] * V(v); h.u = U[i] * w + U[i + 1] * u + U[i + 2] * v; h.v = W[i] * w + W[i + 1] * u + W[i + 2] * v; h.stoff = S[tr]; }

	V sicht(V o, V d, F weit) const {   // wie viel Licht kommt durch? Glas lässt fast alles, Stoffe ein wenig
		V k(1); for (int i = 0; i < 8; i++) { F t = weit, u, v; int tr = treffe(o, d, t, u, v); if (tr < 0) return k; const Stoff &s = stoffe[S[tr]]; if (s.art == 4) {} else if (s.art == 1) k *= V(0.93f) * mix(V(1), s.farbe, 0.6f); else if (s.art == 2) k *= V(0.75f); else if (s.lampe) {} else return V(0); o = o + d * V(t + 1e-3f); weit -= t + 1e-3f; if (weit <= 0) return k; } return V(0);
	}
	static void achsen(V n, V &a, V &b) { a = norm(cross(fabsf(n.y) < 0.9f ? V(0, 1, 0) : V(1, 0, 0), n)); b = cross(n, a); }
	static V kosinus(V n, Zufall &z) { V a, b; achsen(n, a, b); F r = sqrtf(z()), w = 2 * PI * z(); return norm(a * V(r * cosf(w)) + b * V(r * sinf(w)) + n * V(sqrtf(max(0.f, 1 - r * r)))); }
	// Licht direkt von einer Lampe: Richtung, Entfernung, Stärke (schon geteilt durch die Wahrscheinlichkeit)
	bool beleuchte(const Licht &l, V p, Zufall &z, V &d, F &weit, V &st) const {
		if (l.art == 0) { V q = l.o + l.u * V(z()) + l.v * V(z()); d = q - p; F r2 = dot(d, d); weit = sqrtf(r2); d = d / weit; F c = dot(-d, l.n); if (c <= 0) return false; st = l.farbe * V(c * len(cross(l.u, l.v)) / max(r2, 0.01f)); return true; }
		if (l.art == 1) { V w = p - l.o; F dd = len(w); if (dd <= l.r * 1.01f) return false; w = w / dd; F cm = sqrtf(max(0.f, 1 - l.r * l.r / (dd * dd))), c = mix(1, cm, z()), s = sqrtf(max(0.f, 1 - c * c)), f = 2 * PI * z(); V a, b; V g = -w; achsen(g, a, b); d = norm(a * V(s * cosf(f)) + b * V(s * sinf(f)) + g * V(c)); weit = dd * c - sqrtf(max(0.f, l.r * l.r - dd * dd * (1 - c * c))) - 1e-3f; st = l.farbe * V(2 * PI * (1 - cm)); return true; }
		if (l.art == 2) { V q = l.o + V(z() - 0.5f, z() - 0.5f, z() - 0.5f) * V(l.r * 2); d = q - p; F r2 = dot(d, d); weit = sqrtf(r2); d = d / weit; F c = dot(-d, l.n), k = weich(l.weit, l.eng, c); if (k <= 0) return false; st = l.farbe * V(k / r2); return true; }
		V a, b; achsen(l.n, a, b); F r = l.r * sqrtf(z()), w = 2 * PI * z(); d = norm(-l.n + a * V(r * cosf(w)) + b * V(r * sinf(w))); weit = 1e6f; st = l.farbe; return true;
	}
	static F ggx(F nh, F a) { F a2 = a * a, k = nh * nh * (a2 - 1) + 1; return a2 / (PI * k * k); }
	static F smith(F c, F a) { return 2 * c / (c + sqrtf(a * a + (1 - a * a) * c * c)); }

	V strahl(V o, V d, Zufall &z, V *alb, V *nor, F *tief, int maxt = 7) const {
		V L(0), T(1); bool klar = true; bool erster = true;
		for (int tiefe = 0; tiefe < maxt; tiefe++) {
			F t = 1e6f, u, v; int tr = treffe(o, d, t, u, v);
			if (nebel > 0 && tiefe == 0) { F bis = min(t, 12.f), s = z() * bis; V p = o + d * V(s); for (const Licht &l : lichter) if (l.art == 2) { V ld, st; F w; if (beleuchte(l, p, z, ld, w, st)) L += T * st * sicht(p, ld, w) * V(nebel * bis); } }
			if (tr < 0) { if (klar || !tor) L += T * himmel(d); if (erster && alb) { *alb = V(1); *nor = V(0); *tief = 100; } return L; }
			Punkt h; fuelle(tr, o, d, t, u, v, h); const Stoff &s = stoffe[h.stoff];
			if (s.art == 4) { o = h.p + d * V(1e-3f); tiefe--; if (z() < 0.02f) return L; continue; }
			bool innen = dot(h.ng, d) > 0; V ng = innen ? -h.ng : h.ng, n = dot(h.n, ng) < 0 ? -h.n : h.n; Ober ob; ob.farbe = s.farbe; ob.rauh = s.rauh; ob.glanz = s.glanz; ob.leucht = s.leucht;
			if (s.tex) s.tex(h, ob);
			if (s.bump > 0 && s.tex && tiefe < 2 && !(tiefe == 1 && !klar)) {   // Unebenheiten: Höhe in zwei Nachbarpunkten vergleichen
				V a, b; achsen(n, a, b); F e = 0.0012f; Punkt h1 = h, h2 = h; Ober o1 = ob, o2 = ob; h1.p = h.p + a * V(e); h2.p = h.p + b * V(e); h1.q = h.q + a * V(e); h2.q = h.q + b * V(e); s.tex(h1, o1); s.tex(h2, o2); n = norm(n - a * V((o1.hoehe - ob.hoehe) / e * s.bump) - b * V((o2.hoehe - ob.hoehe) / e * s.bump)); if (dot(n, ng) < 0.05f) n = norm(n + ng * V(0.1f - dot(n, ng)));
			}
			if (erster && alb && s.art != 1) { *alb = s.metall ? V(0.7f) : ob.farbe + V(0.04f) + ob.leucht; *nor = n; *tief = len(h.p - o) + tiefe * 3; erster = false; }
			if (hell(ob.leucht) > 0 && (klar || !s.lampe)) { V e = T * ob.leucht; F q = hell(e); if (tiefe > 0 && q > 2) e = e * V(2 / q); L += e; }
			F cv = klemm(-dot(n, d), 0.001f, 1); V F0 = s.metall ? ob.farbe : V(ob.glanz); V Fr = F0 + (V(1) - F0) * V(powf(1 - cv, 5) * (s.metall ? 1 : 1 - 0.7f * ob.rauh));
			if (s.art == 1 && erster && alb) { *alb = V(1); *nor = V(0); erster = false; }   // hinter Glas zählt nur das Bild selbst, sonst bleibt es körnig
			if (s.art == 1) { F r = 0.04f + 0.96f * powf(1 - cv, 5); r = min(r * 1.9f, 1.f); F pr = tiefe == 0 ? 0.10f : r; if (z() < pr) { d = norm(d - n * V(2 * dot(d, n))); o = h.p + ng * V(2e-4f); T *= V(r / pr); } else { T *= mix(V(1), s.farbe, 0.8f) * V((1 - r) / (1 - pr)); o = h.p + d * V(3e-4f); } continue; }
			if (s.art == 2) { F eta = innen ? 1.5f : 1 / 1.5f, k = 1 - eta * eta * (1 - cv * cv), r = 1; if (k > 0) { F ct = sqrtf(k), a = (1.5f * (innen ? 1 : 1) * cv - ct) / (1.5f * cv + ct); r = 0.04f + 0.96f * powf(1 - (innen ? ct : cv), 5); (void)a; } if (k <= 0 || z() < r) { d = norm(d - n * V(2 * dot(d, n))); o = h.p + ng * V(2e-4f); } else { d = norm(d * V(eta) + n * V(eta * cv - sqrtf(k))); T *= s.farbe; o = h.p - ng * V(2e-4f); } klar = true; continue; }
			F a = max(ob.rauh * ob.rauh, 0.0015f); bool spiegel = a < 0.004f; F ps = s.metall ? 1 : klemm(hell(Fr) / (hell(Fr) + hell(ob.farbe) * (1 - hell(Fr)) + 1e-4f), 0.08f, 0.92f);
			o = h.p + ng * V(2e-4f);
			int nl = lichter.size(), eins = tiefe > 0 && nl > 1 ? min(nl - 1, (int)(z() * nl)) : -1;   // nach dem ersten Treffer reicht eine zufällige Lampe
			if (!spiegel || !s.metall) for (int li = 0; li < nl; li++) {
				if (eins >= 0 && li != eins) continue; const Licht &l = lichter[li]; V ld, st; F w; if (!beleuchte(l, h.p, z, ld, w, st)) continue; F c = dot(n, ld), cg = dot(ng, ld); V f(0); V von = o;
				if (c > 0 && cg > 0) { if (!s.metall) f = ob.farbe * (V(1) - Fr) * V((1 - s.durch) / PI * c); if (!spiegel && (a > 0.03f || (l.art == 0 && l.o.z > 4))) {   // auf blankem Boden spiegeln sich die sichtbaren Dinge selbst, nur das Fotolicht ist unsichtbar
					 V hv = norm(ld - d); F nh = klemm(dot(n, hv)), vh = klemm(-dot(d, hv)); V Fh = F0 + (V(1) - F0) * V(powf(1 - vh, 5)); f += Fh * V(ggx(nh, a) * smith(c, a) * smith(cv, a) / (4 * cv)); } }
				else if (s.art == 3 && cg < 0) { f = ob.farbe * V(s.durch / PI * fabsf(c)); von = h.p - ng * V(2e-4f); }
				if (hell(f) <= 0) continue; V k = T * f * st * V(eins >= 0 ? nl : 1); F q = hell(k); if (q < 1e-6f) continue; k = k * sicht(von, ld, w); F grenze = tiefe == 0 ? 60.f : 1.6f; q = hell(k); if (q > grenze) k = k * V(grenze / q); L += k;
			}
			if (z() < ps) {
				if (spiegel) { d = norm(d - n * V(2 * dot(d, n))); T *= Fr / ps; klar = true; }
				else { V x, y; achsen(n, x, y); F r1 = z(), r2 = z(), ct = sqrtf((1 - r1) / (1 + (a * a - 1) * r1)), sn = sqrtf(max(0.f, 1 - ct * ct)), w = 2 * PI * r2; V hv = norm(x * V(sn * cosf(w)) + y * V(sn * sinf(w)) + n * V(ct)); V nd = norm(d - hv * V(2 * dot(d, hv))); F c = dot(n, nd), nh = klemm(dot(n, hv), 1e-4f), vh = klemm(-dot(d, hv), 1e-4f); if (c <= 0 || dot(ng, nd) <= 0) return L; V Fh = F0 + (V(1) - F0) * V(powf(1 - vh, 5)); T *= Fh * V(smith(c, a) * smith(cv, a) * vh / (cv * nh) / ps); d = nd; klar = a < 0.03f; }
			} else {
				V k = ob.farbe * (V(1) - Fr) / (1 - ps); if (s.art == 3 && z() < s.durch) { d = kosinus(-n, z); o = h.p - ng * V(2e-4f); } else d = kosinus(n, z); T *= k; klar = false;
			}
			if (tiefe > 2) { F p = klemm(max(T.x, max(T.y, T.z)), 0.05f, 0.95f); if (z() > p) return L; T = T / p; }
		}
		return L;
	}
};

struct Kamera { V o{0, 1.27f, 6.0f}, ziel{0, 0.94f, 0}; F proM = 0.00294f, ax = 0.5f, ay = 0.5f, linse = 0.03f, scharf = 6.0f; };   // proM: Meter pro Bildpunkt in der Ebene vom Model, ax/ay: wo das Model im Bild steht

inline void male(const Szene &sz, const Kamera &k, int B, int H, int proben, vector<V> &bild, vector<V> &alb, vector<V> &nor, int x0, int y0, int b, int h) {
	bild.assign(b * h, V(0)); alb = nor = bild; V vor = norm(k.ziel - k.o), re = norm(cross(vor, V(0, 1, 0))), auf = cross(re, vor); F ent = len(k.ziel - k.o); atomic<int> zeile{0}; vector<thread> t;
	for (int i = 0; i < (int)thread::hardware_concurrency(); i++) t.emplace_back([&]() { for (int y; (y = zeile++) < h;) { for (int x = 0; x < b; x++) {
		Zufall z((uint64_t)(y + y0) * 65537 + x + x0 + 1); V s(0), sa(0), sn(0); int w = max(1, (int)sqrtf(proben));
		for (int i = 0; i < w * w; i++) { F px = x + x0 + (i % w + z()) / w, py = y + y0 + (i / w + z()) / w; V q = k.o + vor * V(ent) + re * V((px - k.ax * B) * k.proM) + auf * V((k.ay * H - py) * k.proM); V d = norm(q - k.o); V f = k.o + d * V(k.scharf / dot(d, vor)); F r = sqrtf(z()) * k.linse, a = 2 * PI * z(); V o = k.o + re * V(r * cosf(a)) + auf * V(r * sinf(a)); V al(0), no(0); F ti = 0; V L = sz.strahl(o, norm(f - o), z, &al, &no, &ti); F m = max(L.x, max(L.y, L.z)); if (!(m >= 0)) continue; if (m > 40) L = L * V(40 / m); s += L; sa += al; sn += no; }
		int id = y * b + x; bild[id] = s / (F)(w * w); alb[id] = sa / (F)(w * w); nor[id] = sn / (F)(w * w); } } });
	for (auto &x : t) x.join();
}
// Restrauschen glätten, ohne Kanten zu verwischen: nur ähnliche Nachbarn (Farbe, Normale) zählen
inline void glaette(vector<V> &bild, const vector<V> &alb, const vector<V> &nor, int b, int h, F stark) {
	{ vector<V> c = bild; for (int y = 1; y < h - 1; y++) for (int x = 1; x < b - 1; x++) { F m = 0, su = 0; for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) if (dx || dy) { F q = hell(c[(y + dy) * b + x + dx]); m = max(m, q); su += q; } F q = hell(c[y * b + x]), g = su / 8; if (q > 2.2f * g + 0.01f) bild[y * b + x] = c[y * b + x] * V((1.2f * g + 0.005f) / q); } }   // einzelne Glühpunkte weg
	vector<V> a(bild.size()); for (size_t i = 0; i < a.size(); i++) for (int k = 0; k < 3; k++) a[i][k] = bild[i][k] / (alb[i][k] + 0.02f);
	for (int stufe = 0; stufe < 4; stufe++) { vector<V> n(a.size()); int s = 1 << stufe; vector<F> lu(a.size()); for (int y = 0; y < h; y++) for (int x = 0; x < b; x++) { F q = 0, c = 0; for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) { int X = x + dx, Y = y + dy; if (X >= 0 && Y >= 0 && X < b && Y < h) q += hell(a[Y * b + X]), c++; } lu[y * b + x] = q / c; } atomic<int> zeile{0}; vector<thread> t; for (int i = 0; i < 10; i++) t.emplace_back([&]() { for (int y; (y = zeile++) < h;) for (int x = 0; x < b; x++) { int id = y * b + x; V sum(0); F g = 0; F hl = lu[id], st = dot(nor[id], nor[id]) < 0.02f ? stark * 0.32f : stark; for (int dy = -2; dy <= 2; dy++) for (int dx = -2; dx <= 2; dx++) { int X = x + dx * s, Y = y + dy * s; if (X < 0 || Y < 0 || X >= b || Y >= h) continue; int j = Y * b + X; V dn = nor[id] - nor[j], da = alb[id] - alb[j]; F dl = (lu[j] - hl) / (0.02f + hl); F w = expf(-(dx * dx + dy * dy) * 0.22f - dot(dn, dn) * 14 - dot(da, da) * 60 - dl * dl / (st * st)); sum += a[j] * V(w); g += w; } n[id] = sum / g; } }); for (auto &x : t) x.join(); a = n; }
	for (size_t i = 0; i < a.size(); i++) for (int k = 0; k < 3; k++) bild[i][k] = a[i][k] * (alb[i][k] + 0.02f);
}
inline void bluehe(vector<V> &bild, int b, int h, F stark, F radius) {   // helle Lichter strahlen ein wenig aus, wie in einer echten Linse
	vector<V> q(bild.size()); for (size_t i = 0; i < q.size(); i++) { F m = hell(bild[i]); q[i] = bild[i] * V(weich(0.8f, 3.f, m)); for (int k = 0; k < 3; k++) q[i][k] = min(q[i][k], 12.f); }
	for (int d = 0; d < 3; d++) for (int r = 0; r < 2; r++) { vector<V> n(q.size()); int R = max(1, (int)radius); for (int y = 0; y < h; y++) for (int x = 0; x < b; x++) { if (r == 0) { V s(0); for (int k = -R; k <= R; k += max(1, R / 12)) s += q[y * b + klemm(x + k, 0, b - 1)]; n[y * b + x] = s / (F)(2 * R / max(1, R / 12) + 1); } else { V s(0); for (int k = -R; k <= R; k += max(1, R / 12)) s += q[(int)klemm(y + k, 0, h - 1) * b + x]; n[y * b + x] = s / (F)(2 * R / max(1, R / 12) + 1); } } q = n; }
	for (size_t i = 0; i < q.size(); i++) bild[i] += q[i] * V(stark);
}
inline void schreibe(const char *datei, const vector<V> &bild, int b, int h, F hl, V kalt, V warm) {   // PPM mit Filmkurve
	FILE *f = fopen(datei, "wb"); fprintf(f, "P6\n%d %d\n255\n", b, h); for (V c : bild) { c = c * V(hl); for (int k = 0; k < 3; k++) { F x = c[k]; x = x * (2.51f * x + 0.03f) / (x * (2.43f * x + 0.59f) + 0.14f); c[k] = klemm(x); } F l = hell(c); c = c * mix(kalt, warm, weich(0.05f, 0.7f, l)); for (int k = 0; k < 3; k++) { F x = klemm(c[k]); x = x <= 0.0031308f ? 12.92f * x : 1.055f * powf(x, 1 / 2.4f) - 0.055f; fputc((int)(x * 255 + 0.5f), f); } } fclose(f);
}
