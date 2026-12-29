shader_type spatial;
render_mode unshaded;
uniform float hora = 0.12; // 0 manha, 1 noite
uniform float chuva = 0.0; // 0 seco, 1 chovendo: escurece la fora e o vidro se enche de gotas
uniform float arco = 0.0; // arco-iris
uniform float calor = 0.0; // dia de calor: ceu limpo que desbota no horizonte, sol grande, ar tremendo e, de noite, vaga-lumes
uniform float neblina = 0.0; // manha fria: o longe some no branco e o sol vira uma moeda palida
uniform float festa = 0.0; // dia de festa junina: cordoes de bandeirinhas atravessam a rua, e no fim da tarde a fogueira acende na areia
uniform float vento = 0.0; // dia de vento: as nuvens correm e ha pipas no ceu ate escurecer
uniform float treme = 1.0; // 0 = quem pediu menos movimento: o ar fica parado e os vaga-lumes so acendem e apagam
uniform sampler2D paisagem : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D luzes : source_color, filter_linear_mipmap, repeat_disable; // janelas e postes acesos, para somar de noite
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
vec3 r4(float t, vec3 a, vec3 b, vec3 c, vec3 d) { return t < 0.45 ? mix(a, b, t / 0.45) : (t < 0.8 ? mix(b, c, (t - 0.45) / 0.35) : mix(c, d, (t - 0.8) / 0.2)); }
// gotas no vidro: as pequenas ficam, as grandes escorrem aos trancos e deixam rastro. xy = desvio da paisagem, z = quanto de gota ha aqui
vec3 gotas(vec2 p, float t) {
	vec3 r = vec3(0.0);
	for (int k = 0; k < 2; k++) { // paradas
		vec2 q = p * (k == 0 ? 26.0 : 44.0) + float(k) * 13.7; vec2 i = floor(q); vec2 c = vec2(h(i + 1.3), h(i + 8.1)) * 0.6 + 0.2; vec2 v = fract(q) - c;
		float viva = fract(h(i + 4.4) + t * (0.02 + 0.03 * h(i))); float ra = 0.26 * h(i + 2.2) * smoothstep(0.0, 0.1, viva) * smoothstep(1.0, 0.8, viva);
		float m = smoothstep(ra, ra * 0.55, length(v)) * step(0.45, h(i + 6.6)); r += vec3(v * m, m); }
	vec2 g = vec2(p.x * 13.0, p.y * 1.7); float co = floor(g.x); float n0 = h(vec2(co, 3.0)); // correndo
	float de = t * (0.10 + 0.13 * n0) + 0.35 * sin(t * (0.7 + n0) + n0 * 40.0) * 0.3; float y = g.y - de - n0 * 7.0; float ce = floor(y); float s = h(vec2(co, ce));
	vec2 v = vec2(fract(g.x) - 0.5 - 0.22 * (s - 0.5) * 2.0 - 0.07 * sin(p.y * 38.0 + s * 9.0), (fract(y) - 0.75));
	float go = smoothstep(0.17, 0.09, length(v * vec2(1.0, 7.0))) * step(0.42, s); float ras = smoothstep(0.085, 0.03, abs(v.x)) * smoothstep(-0.55, 0.0, v.y) * step(v.y, 0.0) * step(0.42, s) * 0.45;
	r += vec3(v * vec2(1.0, 4.0) * go, go) + vec3(v.x * ras, 0.0, ras * 0.6);
	return vec3(r.xy, min(r.z, 1.0));
}
// um cordao de bandeirinhas de a ate b, em UV. rgb = o papel, a = quanto dele cobre; e = um ponto da tela
vec4 cordao(vec2 u, vec2 a, vec2 b, float barriga, float tam, float sem, float e) {
	float k = (u.x - a.x) / (b.x - a.x);
	if (k <= 0.0 || k >= 1.0 || u.y < min(a.y, b.y) - 0.01 || u.y > max(a.y, b.y) + barriga + tam * 1.5) return vec4(0.0);
	float ba = barriga * 4.0 * (1.0 + 0.05 * treme * sin(TIME * 0.5 + sem)); float y = mix(a.y, b.y, k) + ba * k * (1.0 - k);
	vec4 r = vec4(vec3(0.42, 0.33, 0.22), smoothstep(e * 1.2, 0.0, abs(u.y - y)) * 0.75);
	float np = max(1.0, floor((b.x - a.x) * 1.75 / (tam * 1.24))); float i = floor(k * np); float kc = (i + 0.5) / np;
	vec2 v = (u - vec2(mix(a.x, b.x, kc), mix(a.y, b.y, kc) + ba * kc * (1.0 - kc))) * vec2(1.75, 1.0) / tam; // 1 = a altura da folha
	v.x -= v.y * 0.17 * treme * sin(TIME * (1.2 + h(vec2(i, sem))) + i * 1.7 + sem);
	float q = e / tam; float m = smoothstep(-q, q, 0.41 - abs(v.x)) * smoothstep(-q, q, v.y) * smoothstep(-q, q, 1.0 - 0.34 * (1.0 - abs(v.x) / 0.41) - v.y);
	int g = int(mod(i * 5.0 + sem * 3.0, 6.0));
	vec3 c = g == 0 ? vec3(0.76, 0.05, 0.03) : g == 1 ? vec3(0.92, 0.56, 0.04) : g == 2 ? vec3(0.04, 0.22, 0.62) : g == 3 ? vec3(0.07, 0.40, 0.13) : g == 4 ? vec3(0.86, 0.20, 0.36) : vec3(0.92, 0.27, 0.03);
	return vec4(mix(r.rgb, c * (0.88 + 0.16 * sin(v.x * 3.4 + i)), m), max(m, r.a));
}
// uma pipa: o losango, a rabiola que ondula e a linha que desce ate quem a segura. o = onde ela paira, em UV; tam = metade da altura dela
vec4 pipa(vec2 u, vec2 o, float tam, float sem, vec3 ca, vec3 cb, float e) {
	float ti = TIME * mix(0.12, 1.0, treme); vec2 c = o + vec2(0.016 * sin(ti * 0.61 + sem * 2.1) + 0.006 * sin(ti * 1.9 + sem), 0.014 * sin(ti * 0.83 + sem * 3.7) + 0.004 * sin(ti * 2.7 + sem));
	vec2 v = (u - c) * vec2(1.75, 1.0) / tam; if (v.x < -9.0 || v.x > 5.0 || v.y < -1.4) return vec4(0.0);
	float q = e / tam; vec4 r = vec4(0.0);
	float li = v.x + 0.40 * v.y + 0.020 * v.y * v.y; r = vec4(vec3(0.32), smoothstep(q * 1.3, 0.0, abs(li)) * step(0.2, v.y) * 0.30 * step(v.y, 24.0)); // a linha
	float a = 0.42 + 0.20 * sin(ti * 1.3 + sem); mat2 g = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))); vec2 w = g * v;
	float k = w.y - 1.0; if (k > 0.0 && k < 3.6) { // rabiola: um barbante com lacinhos
		float x = w.x + 0.16 * k * sin(k * 2.1 - ti * 5.2 + sem) + 0.07 * k * k; float la = abs(fract(k * 1.6) - 0.5);
		float f = max(smoothstep(0.06 + q, 0.06 - q, abs(x)), smoothstep(q, -q, abs(x) - 0.30 * (la * 2.0) * step(0.30, la)) * step(0.4, k)); r = mix(r, vec4(mix(cb, ca, step(0.5, fract(k * 0.8))), 1.0), f); }
	float d = abs(w.x) * 1.28 + abs(w.y) - 1.0; float m = smoothstep(q * 1.4, -q * 1.4, d);
	vec3 pa = mix(ca, cb, step(0.0, w.x * w.y)); pa *= 1.0 - 0.45 * smoothstep(0.05 + q, 0.05, min(abs(w.x), abs(w.y))); // duas cores e a armacao de vareta
	return mix(r, vec4(pa, 1.0), m);
}
void fragment() {
	vec2 u = UV; float t = hora; float ep = fwidth(UV.y);
	vec3 go = chuva > 0.0 ? gotas(UV * vec2(1.75, 1.0), TIME) * smoothstep(0.0, 0.6, chuva) : vec3(0.0);
	u = clamp(u - go.xy * vec2(0.17, 0.30), 0.0, 1.0); // cada gota e uma lente: mostra a paisagem virada
	u.x += calor * treme * 0.0011 * (sin(u.y * 330.0 - TIME * 5.3) + 0.6 * sin(u.y * 191.0 - TIME * 3.7 + u.x * 30.0)) * smoothstep(0.50, 0.56, u.y) * smoothstep(0.80, 0.66, u.y) * smoothstep(0.90, 0.70, t); // o ar quente treme em cima da areia e do mar
	vec3 alto = r4(t, vec3(0.42, 0.72, 0.90), vec3(0.33, 0.66, 0.90), vec3(0.42, 0.45, 0.68), vec3(0.09, 0.12, 0.28));
	vec3 baixo = r4(t, vec3(0.99, 0.90, 0.74), vec3(0.80, 0.92, 0.95), vec3(1.0, 0.62, 0.38), vec3(0.28, 0.26, 0.45));
	if (calor > 0.0) {
		alto = mix(alto, r4(t, vec3(0.30, 0.66, 0.93), vec3(0.20, 0.57, 0.92), vec3(0.45, 0.38, 0.62), vec3(0.06, 0.10, 0.27)), calor);
		baixo = mix(baixo, r4(t, vec3(1.0, 0.92, 0.70), vec3(0.93, 0.95, 0.88), vec3(1.0, 0.50, 0.24), vec3(0.32, 0.25, 0.44)), calor); }
	vec3 c = mix(alto, baixo, smoothstep(0.0, 0.55, u.y));
	vec2 s = vec2(0.12 + 0.76 * t, 0.42 - 0.34 * sin(clamp(t, 0.0, 1.0) * 3.0)); float d = length((u - s) * vec2(1.75, 1.0));
	c += vec3(1.0, 0.86, 0.6) * (mix(0.35, 0.50, calor) * exp(-d * mix(7.0, 4.6, calor))) * (1.0 - smoothstep(0.85, 1.0, t)); float so = mix(0.052, 0.064, calor), disco = smoothstep(so, so - 0.007, d); c = mix(c, vec3(1.0, 0.96, 0.84), disco);
	float nu = n(vec2(u.x * 5.0 + t * 3.0, u.y * 13.0)) * 0.6 + n(vec2(u.x * 11.0 + t * 5.0, u.y * 26.0)) * 0.4; c = mix(c, mix(vec3(1.0), baixo, 0.45), smoothstep(0.56, 0.78, nu) * smoothstep(0.55, 0.2, u.y) * 0.75 * (1.0 - 0.80 * calor));
	c += step(mix(0.9975, 0.9950, calor), h(floor(u * vec2(320.0, 180.0)))) * smoothstep(0.88, 1.0, t) * smoothstep(0.5, 0.2, u.y) * 0.8;
	if (chuva > 0.0) { // ceu fechado, nuvens que correm
		float nv = n(vec2(u.x * 3.0 + TIME * 0.030, u.y * 5.0)) * 0.6 + n(vec2(u.x * 7.0 + TIME * 0.05, u.y * 11.0)) * 0.4;
		c = mix(c, mix(vec3(0.43, 0.50, 0.57), vec3(0.66, 0.71, 0.75), nv * 0.7 + 0.3 * u.y), chuva); }
	if (vento > 0.0) { // nuvens esgarcadas que correm, umas mais depressa do que as outras
		float tv = TIME * mix(0.10, 1.0, treme); float nv = n(vec2(u.x * 2.7 - tv * 0.115 + t * 9.0, u.y * 8.0)) * 0.56 + n(vec2(u.x * 7.3 - tv * 0.23 + t * 17.0, u.y * 23.0 + 5.0)) * 0.30 + n(vec2(u.x * 19.0 - tv * 0.41, u.y * 47.0)) * 0.14;
		c = mix(c, mix(vec3(1.0), baixo, 0.35), smoothstep(0.47, 0.70, nv) * smoothstep(0.60, 0.22, u.y) * 0.88 * vento * mix(1.0, 0.45, smoothstep(0.84, 1.0, t))); }
	if (arco > 0.0) { // arco-iris largo, atras do morro
		float ra = length((u - vec2(0.60, 0.86)) * vec2(1.75, 1.0)); float k = (ra - 0.66) / 0.085; vec3 co = clamp(vec3(1.4 - abs(k - 0.98) * 3.2, 1.35 - abs(k - 0.56) * 3.0, 1.35 - abs(k - 0.16) * 3.0) + vec3(0.0, 0.0, 0.0), 0.0, 1.0);
		float fx = smoothstep(-0.06, 0.12, k) * smoothstep(1.10, 0.90, k); c = mix(c, c * 0.72 + co * 0.62, fx * arco * 0.62 * smoothstep(0.80, 0.45, u.y)); }
	vec4 p = texture(paisagem, u); vec3 lz = r4(t, vec3(1.0, 0.97, 0.90), vec3(1.0), vec3(0.95, 0.66, 0.55), vec3(0.24, 0.27, 0.45)); vec3 pc = p.rgb * lz;
	if (!OUTPUT_IS_SRGB) { vec3 lu = vec3(0.30, 0.59, 0.11); c = max(vec3(0.0), mix(vec3(dot(c, lu)), c, mix(1.50, 2.05, calor)) * mix(1.0, 0.88, calor)); pc = max(vec3(0.0), mix(vec3(dot(pc, lu)), pc, 1.14)); } // o tom do computador lava o ceu
	c = mix(c, vec3(1.45, 1.30, 0.98), disco * calor * (1.0 - smoothstep(0.80, 0.90, t))); // sol a pino: mais claro que tudo
	if (chuva > 0.0) { // a paisagem perde cor e o longe some na chuva
		float cz = dot(pc, vec3(0.30, 0.59, 0.11)); pc = mix(pc, mix(vec3(cz), vec3(0.52, 0.59, 0.64), 0.35 + 0.35 * smoothstep(0.75, 0.40, u.y)) * vec3(0.90, 0.97, 1.04) * 0.86 + pc * 0.16, chuva * 0.80); }
	pc = mix(pc, baixo, calor * (OUTPUT_IS_SRGB ? 0.28 : 0.13) * smoothstep(0.09, 0.0, abs(u.y - 0.545)) * (1.0 - smoothstep(0.82, 0.96, t))); // o longe some na claridade
	c = mix(c, pc, p.a);
	if (vento > 0.0 && t < 0.93) { // as pipas do bairro: a mais perto e a do menino da frente
		vec3 lp = r4(t, vec3(1.0, 0.96, 0.88), vec3(1.0), vec3(0.95, 0.62, 0.48), vec3(0.20, 0.20, 0.34)); float so2 = (1.0 - p.a) * (1.0 - smoothstep(0.84, 0.92, t));
		vec4 k[5] = { pipa(u, vec2(0.690, 0.310), 0.0130, 1.0, vec3(0.86, 0.12, 0.09), vec3(0.96, 0.78, 0.22), ep), pipa(u, vec2(0.545, 0.225), 0.0170, 2.3, vec3(0.10, 0.38, 0.66), vec3(0.93, 0.93, 0.90), ep),
			pipa(u, vec2(0.860, 0.235), 0.0190, 3.1, vec3(0.13, 0.50, 0.30), vec3(0.97, 0.66, 0.12), ep), pipa(u, vec2(0.400, 0.335), 0.0110, 4.7, vec3(0.62, 0.16, 0.44), vec3(0.96, 0.80, 0.30), ep),
			pipa(u, vec2(0.265, 0.190), 0.0360, 5.9, vec3(0.93, 0.34, 0.12), vec3(0.99, 0.86, 0.30), ep) };
		for (int i = 0; i < 5; i++) { vec3 b = k[i].rgb; if (OUTPUT_IS_SRGB) b = pow(b, vec3(0.4545)); c = mix(c, b * lp, k[i].a * so2); } }
	if (chuva > 0.0) { // fios de chuva em tres distancias
		float fi = 0.0; for (int k = 0; k < 3; k++) { float e = 1.0 + float(k) * 0.8; vec2 q = vec2((UV.x + UV.y * 0.05) * 105.0 * e, UV.y * 2.6 * e - TIME * (5.2 - float(k))); float co = floor(q.x); q.y += h(vec2(co, 4.0)) * 9.0; fi += step(0.80, h(vec2(co, floor(q.y)))) * smoothstep(0.5, 0.1, abs(fract(q.x) - 0.5)) * smoothstep(0.0, 0.7, fract(q.y)) * smoothstep(1.0, 0.92, fract(q.y)) / e; }
		c += vec3(0.62, 0.70, 0.78) * fi * 0.20 * chuva * (1.0 - go.z);
		c = mix(c, c * 1.10 + 0.05, go.z * 0.8); c *= 1.0 - 0.30 * go.z * smoothstep(0.0, 0.09, -go.y);
		if (!OUTPUT_IS_SRGB) c = mix(c, pow(max(c, vec3(0.0)), vec3(1.75)) * vec3(0.78, 0.82, 0.88), chuva); } // o tom do computador clareia o cinza: aqui ele volta a ser chumbo
	if (neblina > 0.0) { // bancos de nevoa que passam devagar, mais densos la longe
		vec3 ne = r4(t, vec3(0.80, 0.84, 0.88), vec3(0.90, 0.93, 0.95), vec3(0.80, 0.67, 0.64), vec3(0.20, 0.23, 0.36));
		float ba = n(vec2(u.x * 2.6 + TIME * 0.014 * treme, u.y * 8.0)) * 0.6 + n(vec2(u.x * 6.1 - TIME * 0.009 * treme, u.y * 19.0 + 4.0)) * 0.4;
		float fu = mix(0.70, 0.97, smoothstep(0.18, 0.48, u.y)) * mix(1.0, 0.34, smoothstep(0.54, 0.98, u.y));
		c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, 1.0 - 0.35 * neblina); c = mix(c, ne, clamp(fu * (0.76 + 0.40 * ba), 0.0, 1.0) * neblina * 0.96);
		float ds = 1.0 - smoothstep(0.80, 0.94, t); c = mix(c, vec3(1.0, 0.97, 0.90), neblina * ds * (0.75 * smoothstep(0.050, 0.044, d) + 0.26 * exp(-d * 5.0)));
		if (!OUTPUT_IS_SRGB) c = mix(c, pow(max(c, vec3(0.0)), vec3(1.35)) * vec3(0.93, 0.97, 1.02), neblina * 0.7); }
	vec3 fogo = vec3(0.0);
	if (festa > 0.0) {
		vec3 el = r4(t, vec3(1.0, 0.95, 0.86), vec3(1.0), vec3(0.98, 0.66, 0.50), vec3(0.17, 0.15, 0.24)); float no = smoothstep(0.84, 1.0, t);
		vec4 k[7] = { // do mais longe para o mais perto: o da escola, os dos postes, os das palmeiras
			cordao(u, vec2(0.7700, 0.5120), vec2(0.8370, 0.5020), 0.010, 0.0100, 1.0, ep), cordao(u, vec2(0.8370, 0.5020), vec2(0.9010, 0.5120), 0.010, 0.0100, 2.0, ep),
			cordao(u, vec2(0.4860, 0.6620), vec2(0.5780, 0.6880), 0.020, 0.0165, 3.0, ep), cordao(u, vec2(0.4430, 0.7080), vec2(0.5780, 0.6900), 0.030, 0.0210, 4.0, ep),
			cordao(u, vec2(0.5930, 0.6350), vec2(0.6720, 0.6500), 0.020, 0.0230, 5.0, ep), cordao(u, vec2(0.2710, 0.6500), vec2(0.3530, 0.5600), 0.028, 0.0270, 6.0, ep),
			cordao(u, vec2(0.3520, 0.5350), vec2(0.5990, 0.5700), 0.062, 0.0310, 7.0, ep) };
		for (int i = 0; i < 7; i++) { vec3 b = k[i].rgb; if (OUTPUT_IS_SRGB) b = pow(b, vec3(0.4545)); c = mix(c, b * el * mix(1.0, 1.9, no * smoothstep(0.52, 0.72, u.y)), k[i].a); } // de noite, os postes acendem os que passam perto
		vec2 fo = (u - vec2(0.4645, 0.7450)) * vec2(1.75, 1.0); // a fogueira, na areia onde a rua acaba
		float ma = step(abs(fo.x), 0.0120 + 0.14 * min(0.0, fo.y + 0.005)) * step(-0.0230, fo.y) * step(fo.y, 0.0); c = mix(c, vec3(0.30, 0.17, 0.09) * el * (0.55 + 0.75 * step(0.4, fract(fo.y / 0.0058))), ma);
		float ac = smoothstep(0.70, 0.84, t), ti = TIME * mix(0.25, 1.0, treme); float pu = 0.86 + 0.14 * sin(ti * 7.1) * sin(ti * 4.3 + 1.0);
		float al = -(fo.y + 0.009) / 0.068; float bo = fo.x + 0.0060 * al * sin(ti * 5.0 + al * 7.0); float la = 0.0138 * (1.0 - al) * (0.62 + 0.62 * n(vec2(fo.x * 180.0, al * 4.0 - ti * 3.4)));
		float ch = smoothstep(la, la * 0.35, abs(bo)) * step(0.0, al) * step(al, 1.0);
		fogo = ac * (mix(vec3(1.5, 0.34, 0.04), vec3(2.2, 1.15, 0.28), ch * (1.0 - al)) * ch + vec3(1.0, 0.42, 0.10) * pu * (0.75 * exp(-length(fo * vec2(0.8, 1.2)) * 34.0) + 0.22 * exp(-length(fo) * 11.0)));
		for (int i = 0; i < 9; i++) { float f = float(i); float fa_ = fract(ti * (0.16 + 0.10 * h(vec2(f, 2.0))) + h(vec2(f, 7.0))); // fagulhas
			vec2 fp = vec2(0.010 * sin(f * 2.4 + fa_ * 6.0) + 0.012 * fa_ * sin(f * 5.1), -0.020 - 0.115 * fa_); fogo += ac * vec3(1.6, 0.62, 0.14) * smoothstep(0.0024, 0.0008, length(fo - fp)) * (1.0 - fa_) * step(0.05, fa_); }
	}
	vec2 fv = (u - vec2(0.4871, 0.4961)) * vec2(1.75, 1.0); float fr = length(fv); // o farol da ponta pisca de noite
	float fa = smoothstep(0.82, 0.96, t) * pow(max(0.0, sin(TIME * 1.15)), 20.0);
	vec3 farol = vec3(1.0, 0.86, 0.56) * fa * (1.6 * exp(-fr * 300.0) + 0.42 * exp(-fr * 46.0) + 0.30 * exp(-abs(fv.y) * 330.0 - abs(fv.x) * 14.0));
	if (calor > 0.0 && t > 0.86) { // vaga-lumes no jardim: cada um acende no seu tempo e passeia um pouco enquanto isso
		float no = smoothstep(0.88, 1.0, t) * calor;
		for (int k = 0; k < 20; k++) { float i = float(k); vec2 a = vec2(h(vec2(i, 1.7)), h(vec2(i, 5.3))); float ri = 0.55 + 0.75 * h(vec2(i, 9.1));
			vec2 o = vec2(a.x, 0.66 + 0.29 * a.y) + treme * vec2(0.020 * sin(TIME * 0.31 * ri + i * 2.1), 0.014 * sin(TIME * 0.43 * ri + i * 4.7));
			float ac = pow(max(0.0, sin(TIME * ri + i * 1.9)), 3.0); float dv = length((UV - o) * vec2(1.75, 1.0)) / mix(0.7, 1.25, a.y);
			farol += vec3(0.84, 1.0, 0.34) * ac * no * (1.8 * smoothstep(0.0062, 0.0024, dv) + 0.62 * exp(-dv * 62.0)); } }
	ALBEDO = farol + fogo + c * mix(1.42, 0.62, smoothstep(0.84, 1.0, t)) + texture(luzes, u).rgb * smoothstep(0.80, 1.0, t) * 1.1; // compensa a exposicao da cena
}
