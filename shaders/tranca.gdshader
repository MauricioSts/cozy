shader_type spatial;
render_mode diffuse_lambert_wrap;
// Queijo tranca. Pronta, a malha ja vem com a forma. Fazendo, ela e fixa: VERTEX = (no ao longo, volta 0..1, qual tira), e a forma inteira nasce aqui.
// UV = (ao longo, em volta) da tira, por onde correm as fibras; UV2 = lugar na face cortada, ou quanto um fiapo sai da pele; COLOR = (face cortada, sombra entre as tiras, qual tira, distancia do meio do corte).
#include "ruido.gdshaderinc"
uniform float fazendo = 0.0;
uniform float feita = 0.0; // quantos nos ja estao trancados
uniform float atras = 0.0; // as pontas soltas chegam um pouco depois da mao
uniform float morno = 0.0; // 1 = acabou de sair da agua quente
uniform float velha = 0.0; // passou o dia na lancheira
varying vec3 fi; varying vec2 na; varying vec2 co; varying float oc;
// ---- a forma. O mesmo calculo esta em tranca.gd: mexeu aqui, mexa la
float aperta(float n) { if (n < 1.0) return n * n * (2.0 - n); if (n > 9.0) { float m = 10.0 - n; return 10.0 - m * m * (2.0 - m); } return n; }
float frente(float f) { return f + 0.9 * smoothstep(8.6, 10.0, f); }
void tira(float k, float n, out vec3 c, out vec3 r) {
	float fim = 10.0 - 0.10 * abs(k - 1.0) - 0.12 * step(1.5, k), de = 0.05 * mod(k * 2.0, 3.0), ra = max(n - 9.0, 0.0); n = max(n - (10.0 - fim) * ra * ra, de);
	float fr = frente(feita), t = n - fr, w = aperta(n), alvo = mix(fr, frente(atras), smoothstep(0.8, 5.0, t));
	float q = w - alvo, e = q <= -0.5 ? w : q >= 0.5 ? alvo : alvo - (0.5 - q) * (0.5 - q) * 0.5;
	float a = (e + 5.0 - 2.0 * k) * 1.0471976, s = sin(a), slot = clamp(s / 0.8660254, -1.0, 1.0), ov = cos(a - 2.6529); ov *= ov; ov *= ov;
	float z = 0.300 * (s + 0.06 * sin(3.0 * a)) / 0.94 + 0.008 * sin(n * 2.9 + k * 2.7);
	float topo = 0.655 - 0.250 * sin(2.0 * a) + 0.012 * sin(n * 2.3 + k * 1.9), fundo = 0.40 * ov, lar = 0.243 + 0.024 * cos(2.0 * a - 4.36) + 0.010 * sin(n * 1.7 + k * 4.1);
	float no = 1.0 - smoothstep(0.35, 0.95, n), b = (n - 0.42) / 0.15; b = exp(-b * b); // o nozinho
	z = mix(z, slot * (0.185 - 0.060 * b), no); topo = mix(topo, 0.56 - 0.07 * b, no); fundo = mix(fundo, 0.02 + 0.03 * b, no); lar = mix(lar, 0.165 - 0.020 * b, no);
	// solta: tres tiras em leque; a da vez sobe por cima da do meio
	float so = n - max(fr, 0.55), d0 = max(so, 0.0) * 0.6, dv = sqrt(d0 * d0 + 0.09), d = dv - 0.3, ab = exp(-d / 1.9), p = clamp(fract(a / PI) * 3.0 - 2.0, 0.0, 1.0), lo = (t - 1.3) / 1.5, ic = 0.853 * slot * ab * d0 / dv;
	float sobe = smoothstep(0.0, 0.3, p) * (1.0 - smoothstep(0.7, 1.0, p)) * (0.50 + 0.22 * exp(-lo * lo)), pt = smoothstep(9.35, 10.0, n), sol = max(smoothstep(-0.1, 1.3, so), pt);
	z += slot * (1.62 * (1.0 - ab) + 0.045 * pt) + 0.05 * sin(n * 1.3 + k * 2.0) * min(d, 1.0);
	topo = mix(topo, sobe + 0.45, sol); fundo = mix(fundo, sobe, sol); lar = mix(lar, (0.232 + 0.012 * sin(n * 1.9 + k * 3.3)) * sqrt(1.0 + ic * ic), sol);
	float af = 1.0 - 0.30 * smoothstep(8.9, 9.9, n), u = 1.0 - min((n - de) / 0.16, 1.0), v = clamp((n - fim + 0.24) / 0.24, 0.0, 1.0), red = sqrt(max(0.0, 1.0 - u * u)) * pow(max(0.0, 1.0 - v * v * v), 0.4);
	c = vec3(-3.0 + 0.6 * n - 0.32 * slot * slot * (1.0 - exp(-d / 2.5)), fundo + (topo - fundo) * af * 0.5, z);
	r = vec3(lar * af * red, (topo - fundo) * af * 0.5 * red, red);
}
float junta(float a, float b, float k) { float x = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, x) - k * x * (1.0 - x); }
// o ponto da pele da tira k: onde ela encosta na vizinha, as duas se achatam uma contra a outra
vec3 pele(float k, float n, float volta, out float som) {
	vec3 c, r, cj, rj; tira(k, n, c, r);
	float g = volta * TAU - PI * 0.5, ro = 1.0; vec2 v = vec2(cos(g), sin(g)) * r.xy * (0.97 + 0.022 * sin(g * 3.0 + n * 1.3 + k * 2.0) + 0.014 * sin(g * 5.0 - n * 0.9 + k)); som = 1.0; // puxada a mao: facetas compridas
	for (int i = 1; i <= 2; i++) {
		tira(mod(k + float(i), 3.0), n, cj, rj);
		vec2 u = cj.zy - c.zy; float l = max(length(u), 1e-4); u /= l; float si = length(u * r.xy), sj = length(u * rj.xy), m = max(0.5 * (l + si - sj) - 0.004, 0.02), du = dot(u, v);
		if (du > 1e-4) ro = junta(ro, m / du, 0.10);
		som *= 1.0 - 0.8 * exp(-max(m - du * min(ro, m / max(du, 1e-4)), 0.0) / 0.07) * exp(-max(l - si - sj, 0.0) / 0.12);
	}
	v *= ro; som *= 1.0 - 0.45 * exp(-max(c.y + v.y, 0.0) / 0.08) * (0.5 - 0.5 * sin(g));
	return vec3(c.x - 0.096 * smoothstep(9.3, 10.0, n) * (1.0 + r.z * (0.6 * sin(g * 2.0 + k * 2.1) + 0.4 * sin(g * 5.0 + k * 4.0))), max(c.y + v.y, 0.0), c.z + v.x); // a ponta foi arrancada, nao cortada
}
void vertex() {
	fi = vec3(UV, COLOR.b * 3.0); na = UV2; co = COLOR.ra; oc = COLOR.g;
	if (fazendo > 0.5 && COLOR.a > 0.5) {
		float k = VERTEX.z, n = VERTEX.x, vo = VERTEX.y, m = clamp(n, 0.02, 9.80), x;
		vec3 p = pele(k, n, vo, oc), dn = pele(k, min(n + 0.05, 9.99), vo, x) - pele(k, max(n - 0.05, 0.01), vo, x), dv = pele(k, m, vo + 0.025, x) - pele(k, m, vo - 0.025, x), nn = cross(dn, dv);
		nn = length(nn) < 1e-7 ? vec3(n < 5.0 ? -1.0 : 1.0, 0.0, 0.0) : normalize(nn);
		if (UV2.y > 0.0) { vec3 b = normalize(dv); p += nn * UV2.y + b * UV2.x; nn = nn * sin(UV.y * TAU) + b * cos(UV.y * TAU); } // um fiapo solto
		NORMAL = nn; VERTEX = p;
	}
	VERTEX.y *= 1.0 - 0.06 * morno; VERTEX.z *= 1.0 + 0.03 * morno;
}
// ruido com a sua inclinacao (yz): o relevo das fibras sai liso, sem os quadradinhos de dFdx
vec3 nd(vec2 p) { vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f), du = 6.0 * f * (1.0 - f); float a = h(i), b = h(i + vec2(1, 0)) - a, c = h(i + vec2(0, 1)) - a, d = h(i + vec2(1, 1)) - a - b - c; return vec3(a + b * u.x + c * u.y + d * u.x * u.y, du * (vec2(b, c) + d * u.yx)); }
void fragment() {
	vec3 c; vec2 uv, g; float k = floor(fi.z + 0.5) * 13.7, ru, vala = 1.0;
	if (co.x > 0.5) { // as fibras vistas de topo: gominhos macios, quase da mesma cor
		uv = na; vec2 q = uv + 0.10 * (vec2(n(uv * 2.5 + k), n(uv * 2.5 + k + 9.0)) - 0.5);
		vec3 a = nd(q * 5.0 + k), b = nd(q * 12.0 + k + 5.0);
		g = 0.012 * a.yz * 5.0 + 0.004 * b.yz * 12.0;
		c = mix(vec3(0.955, 0.895, 0.735), vec3(0.985, 0.95, 0.845), a.x * 0.6 + b.x * 0.4);
		c = mix(c, vec3(0.945, 0.85, 0.63), smoothstep(0.86, 1.0, co.y) * 0.7); ru = 0.42;
	} else {
		uv = fi.xy; float px = fwidth(uv.y), w = uv.y + 0.040 * (n(vec2(uv.x * 0.7, uv.y * 3.0) + k + 31.0) - 0.5); // as fibras se juntam e se separam
		float vb = 1.0 - smoothstep(0.25, 0.7, px * 26.0), vf = 1.0 - smoothstep(0.2, 0.6, px * 62.0); // de longe, a fibra fina some em vez de cintilar
		vec3 a = nd(vec2(uv.x * 0.8, w * 10.0) + k), b = nd(vec2(uv.x * 1.3, w * 26.0) + k + 3.0), f = nd(vec2(uv.x * 2.6, w * 62.0) + k + 7.0);
		g = 0.036 * a.yz * vec2(0.8, 10.0) + vb * 0.017 * b.yz * vec2(1.3, 26.0) + vf * 0.0055 * f.yz * vec2(2.6, 62.0);
		float leite = 0.35 * a.x + mix(0.5, b.x, vb) * 0.40 + mix(0.5, f.x, vf) * 0.25;
		leite = smoothstep(0.14, 0.70, leite); c = mix(vec3(0.890, 0.785, 0.545), vec3(0.980, 0.932, 0.790), leite); vala = 0.82 + 0.18 * leite; // entre um feixe de fibras e outro entra menos luz
		ru = 0.27 + 0.20 * mix(0.5, b.x, vb);
	}
	c = mix(c * vec3(0.88, 0.74, 0.50), c, smoothstep(0.0, 0.9, oc));
	if (OUTPUT_IS_SRGB) c = mix(c, vec3(1.0, 0.985, 0.95), 0.35); // o navegador amarela os claros
	c = pow(c, vec3(OUTPUT_IS_SRGB ? 1.12 : 1.72)); c = mix(c, c * (OUTPUT_IS_SRGB ? vec3(0.97, 0.92, 0.80) : vec3(0.95, 0.87, 0.69)), velha);
	if (!OUTPUT_IS_SRGB) g *= 1.6; // com a luz mais cheia do modo rico, o relevo precisa de mais fundo
	vec3 x = dFdx(VERTEX), y = dFdy(VERTEX), r1 = cross(y, NORMAL), r2 = cross(NORMAL, x); float d = dot(x, r1);
	NORMAL = normalize(abs(d) * NORMAL - sign(d) * (dot(g, dFdx(uv)) * r1 + dot(g, dFdy(uv)) * r2));
	ALBEDO = c; ROUGHNESS = mix(ru, 0.62, velha) - 0.12 * morno; SPECULAR = 0.5;
	AO = oc * vala; AO_LIGHT_AFFECT = 0.35;
	BACKLIGHT = vec3(0.32, 0.27, 0.16); RIM = 0.12; RIM_TINT = 0.8;
}
