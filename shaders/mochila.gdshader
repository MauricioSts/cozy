shader_type spatial;
render_mode cull_disabled;
// Lona da mochila. No corpo, VERTEX = (x do anel, z do anel, altura 0..1): a forma inteira nasce aqui a partir do ziper,
// entao abrir e fechar nao refaz malha nenhuma. Bolso, alca e tiras usam a malha como ela e.
#include "ruido.gdshaderinc"
uniform int corpo = 0;
uniform float ziper = -1.0;
uniform vec4 cor : source_color = vec4(0.94, 0.68, 0.24, 1.0);
uniform vec4 couro : source_color = vec4(0.62, 0.30, 0.16, 1.0);
uniform vec4 vivo : source_color = vec4(0.86, 0.36, 0.28, 1.0);
uniform vec4 forro : source_color = vec4(0.96, 0.90, 0.78, 1.0);
uniform vec4 linha : source_color = vec4(1.0, 0.93, 0.76, 1.0);
uniform sampler2D t_cor : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tam = vec3(4.6, 6.8, 2.25);
uniform vec3 passa = vec3(0.0); // o que esta passando pela boca: x, z e raio. A lona da frente cede em volta dele; raio 0 = nada
uniform vec2 passa_y = vec2(0.0); // o fundo e o topo dele
uniform float bolso = 0.0; // altura do ziper pintado no bolso
varying vec2 tu; varying vec3 lp; varying float alto; varying vec2 liso; // liso = antes de enrugar, para as costuras sairem retas
float boca(float x) { // meia abertura em x. O mesmo calculo esta em mochila.gd
	float c = sqrt(max(0.0, 1.0 - x * x / (tam.x * tam.x))); float s = mix(-tam.x - 1.8, tam.x, (ziper + 1.0) * 0.5);
	return 0.07 + 2.05 * c * smoothstep(0.0, 2.2, x - s);
}
vec3 forma(vec2 a, float v, float ruga) {
	const float R = 1.2; const float K = 0.16; float s = 1.0; float y = 0.0; vec2 q = a;
	if (v < 0.2) { float w = v / 0.2; if (w < 0.6) { s = w / 0.6 * (1.0 - K); y = 0.02; } else { float f = (w - 0.6) / 0.4 * 1.5708; s = 1.0 - K + K * sin(f); y = 0.02 + 0.45 * (1.0 - cos(f)); } }
	float par = clamp((v - 0.2) / 0.55, 0.0, 1.0); if (v >= 0.2) y = mix(0.47, tam.y - R, par);
	float inch = 1.0 + 0.07 * sin(par * 3.1416) - 0.03 * par;
	vec3 p = vec3(q.x * tam.x * s * mix(1.0, inch, 0.35), y, q.y * tam.z * s * inch);
	if (v > 0.75) {
		float f = (v - 0.75) / 0.25 * 1.5708; float x = q.x * tam.x; float l = boca(x) * clamp(abs(q.y) * 4.0, 0.0, 1.0) * sign(q.y);
		p.z = l + (p.z - l) * cos(f); p.y = tam.y - R + R * sin(f) - 0.70 * pow(abs(q.x), 4.0) * sin(f); p.x = mix(p.x, x * 0.985, sin(f));
	}
	if (passa.z > 0.0 && q.y > 0.0) { // o mesmo calculo esta em mochila.gd, para os dentes do ziper irem junto
		float d = (p.x - passa.x) / (passa.z * 1.25); float alvo = passa.y + (passa.z + 0.10) * sqrt(max(0.0, 1.0 - d * d));
		float h = clamp(0.5 + (alvo - p.z) / 0.6, 0.0, 1.0) * smoothstep(1.7, 0.9, abs(d)); float f = smoothstep(passa_y.x - 0.9, passa_y.x, p.y) * smoothstep(passa_y.y + 0.9, passa_y.y, p.y);
		p.z += (mix(p.z, alvo, h) + 0.3 * h * (1.0 - h) - p.z) * f;
	}
	float sol = smoothstep(0.12, 0.35, v) * smoothstep(1.0, 0.78, v); // a lona cede e enruga no meio, a costura segura as pontas
	vec2 u = vec2(q.x * 3.1 + q.y * 1.7, y * 0.62); float r = (n(u * vec2(1.3, 1.0) + 3.0) - 0.5) * 0.20 + (n(u * vec2(2.6, 3.4) + 11.0) - 0.5) * 0.09;
	p += vec3(q.x * 0.6, 0.0, q.y) * r * sol * ruga; return p;
}
void vertex() {
	if (corpo == 1) {
		vec2 a = VERTEX.xy; float v = VERTEX.z; vec2 t = UV2; tu = UV; alto = v; vec3 p = forma(a, v, 1.0); float e = 0.02; float ev = v > 0.97 ? -0.012 : 0.012;
		vec3 du = forma(a + t * e, v, 1.0) - forma(a - t * e, v, 1.0); vec3 dv = (forma(a, v + ev, 1.0) - p) * sign(ev); vec3 nn = cross(du, dv);
		NORMAL = length(nn) < 1e-7 ? vec3(0.0, -1.0, 0.0) : normalize(nn); TANGENT = normalize(du + vec3(1e-6, 0.0, 0.0)); BINORMAL = cross(NORMAL, TANGENT); VERTEX = p; liso = forma(a, v, 0.0).xy;
	} else { tu = UV; alto = 0.5; }
	lp = VERTEX;
}
float tracejo(float d, float ao_longo) { return smoothstep(0.034, 0.018, abs(d)) * smoothstep(0.50, 0.40, abs(fract(ao_longo * 4.2) - 0.5) * 1.25); }
float caixa(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 w = tu * 0.42; float g = texture(t_cor, w).r; vec3 nm = texture(t_normal, w).rgb * 2.0 - 1.0; vec3 c = cor.rgb; float ru = 0.93; float me = 0.0; float fo = 1.0;
	vec2 bump = vec2(0.0); float suja = fbm(tu * 0.55); c *= 0.92 + 0.14 * suja; float costura = 0.0;
	if (corpo == 1) {
		if (FRONT_FACING) {
			float base = 1.25; float k = smoothstep(0.025, -0.025, lp.y - base); // reforco de couro embaixo
			c = mix(c, couro.rgb * (0.80 + 0.40 * fbm(tu * vec2(3.0, 5.0))), k); ru = mix(ru, 0.55, k); fo = mix(1.0, 0.25, k);
			bump.y += smoothstep(0.07, 0.0, abs(lp.y - base)) * sign(base - lp.y) * -0.8; costura += tracejo(lp.y - base + 0.13, tu.x);
			if (lp.z > 0.0) { // vivo em volta do painel da frente
				float d = caixa(vec2(liso.x, liso.y - 3.55), vec2(4.02, 2.12), 0.9); float t = smoothstep(0.085, 0.065, abs(d)) * (1.0 - k) * step(alto, 0.93);
				c = mix(c, vivo.rgb, t); ru = mix(ru, 0.6, t); fo = mix(fo, 0.3, t); float e = 0.02;
				vec2 dd = vec2(caixa(vec2(liso.x + e, liso.y - 3.55), vec2(4.02, 2.12), 0.9), caixa(vec2(liso.x, liso.y + e - 3.55), vec2(4.02, 2.12), 0.9)) - d; bump += dd / e * (d / 0.085) * 0.8 * t;
				costura += tracejo(d + 0.20, (abs(liso.y - 3.55) > abs(liso.x) * 0.45 ? liso.x : liso.y)) * (1.0 - k) * step(alto, 0.93);
			}
			float fita = smoothstep(0.945, 0.952, alto); c = mix(c, vivo.rgb * 0.92, fita); costura += tracejo((alto - 0.932) * 8.0, tu.x) + tracejo((alto - 0.970) * 8.0, tu.x) * 0.8;
		} else { // forro com bolinhas
			vec2 q = tu * 1.55; q.x += 0.5 * mod(floor(q.y), 2.0); float b = smoothstep(0.17, 0.14, length(fract(q) - 0.5)); c = mix(forro.rgb, vivo.rgb, b * 0.80 * smoothstep(0.16, 0.24, alto)) * (0.86 + 0.18 * suja); fo = 0.45; ru = 0.85;
			c = mix(c, vivo.rgb * 0.8, smoothstep(0.945, 0.952, alto));
		}
	} else {
		float bd = min(UV2.x, 1.0 - UV2.x); costura += tracejo((bd - 0.13) * UV2.y, tu.y) * step(0.01, UV2.y);
		if (bolso > 0.0 && lp.z > 0.0) {
			float d = lp.y - bolso - 0.10 * cos(lp.x * 0.5); float lim = step(abs(lp.x), 2.35); float fi = smoothstep(0.17, 0.15, abs(d)) * lim;
			c = mix(c, couro.rgb * 0.75, fi); float pt = fract(lp.x * 6.5 + step(0.0, d) * 0.5); float de = smoothstep(0.075, 0.06, abs(d)) * smoothstep(0.42, 0.34, abs(pt - 0.5)) * lim;
			c = mix(c, vec3(0.93, 0.74, 0.36), de); me = de * 0.8; ru = mix(ru, 0.32, de); fo = mix(fo, 0.0, fi); costura += tracejo(abs(d) - 0.26, lp.x) * lim;
		}
	}
	c *= mix(1.0, 0.72 + 0.56 * g, fo); c = mix(c, linha.rgb, clamp(costura, 0.0, 1.0)); bump.y += costura * 0.2;
	vec2 nn = nm.xy * mix(0.2, 0.62, fo) + bump * vec2(1.0, -1.0); ALBEDO = c; METALLIC = me; ROUGHNESS = ru; SPECULAR = mix(0.35, 0.18, fo);
	NORMAL_MAP = vec3(clamp(nn, -0.95, 0.95) * 0.5 + 0.5, 1.0); NORMAL_MAP_DEPTH = 1.0; RIM = 0.30 * fo; RIM_TINT = 0.7;
	AO = mix(0.55, 1.0, FRONT_FACING || corpo == 0 ? 1.0 : smoothstep(0.0, 5.5, lp.y)); AO_LIGHT_AFFECT = 0.25;
}
