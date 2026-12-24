shader_type spatial;
render_mode specular_schlick_ggx;
// Plastico da lancheira: cor escolhida + mancha, crosta, espuma e agua, cada uma com relevo e brilho proprios.
#include "ruido.gdshaderinc"
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : filter_linear_mipmap;
uniform sampler2D t_tinta : filter_linear_mipmap; // r = luz, g = onde pinta
uniform sampler2D mascara : filter_linear, hint_default_transparent; // r mancha, g espuma, b agua, a crosta
uniform vec4 pintura : source_color = vec4(0.31, 0.65, 0.6, 1.0);
uniform vec2 meio = vec2(4.0, 3.0);
uniform vec2 centro = vec2(0.0);
uniform float brilho = -2.0;
uniform float so_dentro = 0.0; // tampa: so a face de dentro suja
uniform vec4 aro = vec4(0.0); // meia largura x e z, raio do canto e centro z do contorno interno: fora dele a comida nao chega
uniform float mostra = 0.0; // pulsa o que falta limpar
uniform float escorre = 1.0; // quanta agua ainda desce pelas paredes
uniform vec3 mancha_a = vec3(0.95, 0.90, 0.78); // iogurte; outro dia, suco
uniform vec3 mancha_b = vec3(0.90, 0.76, 0.52);
uniform vec3 crosta_a = vec3(0.90, 0.78, 0.57);
uniform vec3 crosta_b = vec3(0.82, 0.64, 0.40);
uniform vec3 crosta_c = vec3(0.62, 0.40, 0.20); // a beira, de quem secou devagar
varying vec3 lp;
varying float ny; varying vec3 nl; varying float wy;
varying vec3 lx; varying vec3 lz; // eixos x e z da peca, na camera
float relevo(vec2 p, vec4 m) {
	float f = 0.0;
	if (m.g > 0.05) { vec2 a = celula(p * 2.6); vec2 b = celula(p * 6.4 + 4.0); f += m.g * (sqrt(max(0.0, 1.0 - a.x * 1.35)) * 0.085 + sqrt(max(0.0, 1.0 - b.x * 1.35)) * 0.022 + 0.10 * fbm(p * 1.4)); }
	f += m.a * step(0.05, m.a) * 0.06 * fbm(p * 7.0) + m.r * 0.022 * fbm(p * vec2(2.2, 5.5));
	if (m.b > 0.2) { vec2 g = celula(p * 10.0 + 9.0); f += smoothstep(0.2, 0.7, m.b) * step(0.55, g.y) * sqrt(max(0.0, 1.0 - g.x * 5.0)) * 0.014; }
	return f;
}
void vertex() { lp = VERTEX; ny = NORMAL.y; nl = NORMAL; wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; lx = (MODELVIEW_MATRIX * vec4(1, 0, 0, 0)).xyz; lz = (MODELVIEW_MATRIX * vec4(0, 0, 1, 0)).xyz; }
void fragment() {
	vec3 c = texture(t_cor, UV).rgb; vec4 t = texture(t_tinta, UV); vec3 orm = texture(t_orm, UV).rgb;
	c = mix(c, pintura.rgb * t.r * 2.0, t.g);
	vec2 p = lp.xz; vec2 u = (p - centro) / meio * 0.5 + 0.5;
	vec4 m = texture(mascara, u) * mix(1.0, smoothstep(0.1, -0.3, ny), so_dentro);
	if (aro.x > 0.0) { vec2 q = abs(p - vec2(0.0, aro.w)) - aro.xy + aro.z; m.ra *= smoothstep(0.03, -0.08, length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - aro.z); }
	float ru = orm.g; NORMAL_MAP = texture(t_normal, UV).rgb; NORMAL_MAP_DEPTH = 0.8;
	float cima = smoothstep(0.25, 0.7, abs(ny)); float ap = 0.0;
	if (m.r + m.g + m.b + m.a > 0.02) {
		float gr = fbm(p * vec2(2.6, 4.2)); float s = smoothstep(0.30, 0.66, m.r * (0.55 + 0.75 * gr));
		vec3 cm = mix(mancha_a, mancha_b, n(p * 1.3)); c = mix(c, OUTPUT_IS_SRGB ? cm : pow(cm, vec3(1.9)), s * 0.82); ru = mix(ru, 0.38, s);
		float k = 0.0;
		if (m.a > 0.03) { // crosta: contorno que o noise come, beira escura de quem secou devagar e miolo claro rachado
			float q1 = fbm(p * 5.2 + 3.0); float q2 = fbm(p * 19.0);
			float cr = m.a + (q1 - 0.5) * 0.85 + (q2 - 0.5) * 0.34; k = smoothstep(0.42, 0.54, cr) * smoothstep(0.03, 0.12, m.a);
			float be = smoothstep(0.86, 0.50, cr); float ra = smoothstep(0.045, 0.0, abs(celula(p * 4.3 + 2.0).x - 0.42)) * (1.0 - be);
			vec3 cc = mix(mix(crosta_a, crosta_b, q2), crosta_c, be * 0.85); cc *= 1.0 - 0.22 * ra;
			c = mix(c, pow(cc, vec3(OUTPUT_IS_SRGB ? 1.0 : 1.85)), k * (0.74 + 0.22 * be)); ru = mix(ru, 0.86, k);
		}
		float w = smoothstep(0.25, 0.7, m.b); vec2 gt = celula(p * 10.0 + 9.0); float gota = w * smoothstep(0.21, 0.15, gt.x) * step(0.55, gt.y) * cima;
		c *= mix(1.0, 0.90, w); ru = mix(ru, 0.20, w * 0.8); ru = mix(ru, 0.05, gota); c = mix(c, c * 0.88 + 0.10 * smoothstep(0.02, 0.18, gt.x), gota);
		float par = w * smoothstep(0.55, 0.20, abs(ny)); float fio = 0.0; // gotas descendo a parede, cada coluna no seu passo
		if (par > 0.01) {
			float lu = (abs(nl.x) > abs(nl.z) ? lp.z : lp.x) * 5.2; float co = floor(lu); float fx = fract(lu) - 0.5 + 0.10 * sin(wy * 9.0 + co);
			float yy = wy * 1.15 + TIME * (0.10 + 0.55 * h(vec2(co, 3.0))) * escorre + h(vec2(co, 7.0)) * 9.0; float fy = fract(yy);
			float vivo = step(0.42, h(vec2(co, floor(yy)))); float cab = smoothstep(0.20, 0.13, length(vec2(fx, (fy - 0.16) * 0.95)));
			fio = par * vivo * max(cab, 0.45 * smoothstep(0.09, 0.03, abs(fx)) * smoothstep(0.16, 0.24, fy) * smoothstep(0.95, 0.35, fy));
			ru = mix(ru, 0.02, fio); c = mix(c, c * 0.80 + vec3(0.22) * smoothstep(-0.10, 0.14, fx) * cab, fio);
		}
		float e = smoothstep(0.18, 0.55, m.g * (0.55 + 0.7 * fbm(p * 2.4)));
		vec2 b1 = celula(p * 2.6); float oc = smoothstep(0.75, 0.10, b1.x);
		c = mix(c, mix(vec3(0.62, 0.74, 0.81), vec3(0.94, 0.96, 0.97), oc), e * 0.97); ru = mix(ru, 0.30, e); ap = e;
		vec4 mm = vec4(s, e, m.b, k); float d = 0.022; float a = relevo(p, mm);
		vec2 g = vec2(relevo(p + vec2(d, 0.0), mm) - a, relevo(p + vec2(0.0, d), mm) - a) / d * cima;
		if (s * (1.0 - e) > 0.02) { // o iogurte tem corpo: a beirada da mancha faz degrau
			float r0 = texture(mascara, u).r; vec2 du = vec2(0.05) / meio * 0.5;
			g += vec2(texture(mascara, u + vec2(du.x, 0.0)).r - r0, texture(mascara, u + vec2(0.0, du.y)).r - r0) / 0.05 * 0.075 * s * (1.0 - e) * cima;
		}
		NORMAL = normalize(NORMAL - g.x * lx * 0.8 - g.y * lz * 0.8); if (s + e + k + gota > 0.5) NORMAL_MAP_DEPTH = 0.2;
		c = mix(c, vec3(1.0, 0.72, 0.30), mostra * max(s, k) * (1.0 - e) * 0.45);
	}
	float bx = smoothstep(0.16, 0.0, abs((lp.x + lp.z * 0.5) / 5.0 - brilho));
	ALBEDO = c; ROUGHNESS = ru; AO = mix(orm.r, 1.0, ap * 0.7); AO_LIGHT_AFFECT = 0.15; SPECULAR = 0.5; EMISSION = vec3(1.0, 0.97, 0.88) * bx * 0.45 + ap * vec3(0.070, 0.080, 0.090);
}
