shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// O rolo pronto, ou um pedaco dele. COLOR.r = 1 nas pontas, onde se ve o caracol; COLOR.g = 1 quando a ponta e a da panqueca, nao um corte da faca.
// UV = (largura, volta) da panqueca, em unidades do jogo; UV2 = lugar na ponta, medido do eixo.
#include "ruido.gdshaderinc"
#include "massa.gdshaderinc"
uniform float esp = 0.18;
uniform float rm = 0.48; // raio do meio da ultima volta
uniform float velha = 0.0; // passou o dia na lancheira
varying float ponta;
varying float inteira;
varying vec2 na;
void vertex() { ponta = COLOR.r; inteira = COLOR.g; na = UV2; }
void fragment() {
	vec3 c; float alt, ru;
	if (ponta > 0.5) {
		vec2 q = na + 0.012 * vec2(n(na * 9.0) - 0.5, n(na * 9.0 + 5.0) - 0.5);
		float d = length(q), f = atan(q.x, -q.y); f = f < 0.0 ? f + TAU : f; // 0 = embaixo, onde a panqueca termina
		float v = (rm + esp * 0.5 - esp * f / TAU - d) / esp + 0.10 * (n(vec2(f * 2.2, d * 6.0)) - 0.5); float k = floor(v), x = fract(v);
		float volta = rm - esp * (f / TAU + k); // raio desta volta: no miolo so ha geleia espremida
		float gel = smoothstep(0.70, 0.78, x + 0.05 * (n(na * 22.0) - 0.5)) * smoothstep(1.01, 0.965, x); float pele = smoothstep(0.075, 0.03, x) + smoothstep(0.97, 1.0, x) * 0.6;
		if (volta < 0.075) { gel = smoothstep(0.075, 0.045, d); pele = 0.0; }
		if (v < 0.0) { gel = 0.0; pele = 1.0; }
		// miolo da massa: claro, com bolhinhas
		vec2 b1 = celula(na * 15.0), b2 = celula(na * 34.0 + 3.0); float po = smoothstep(0.10, -0.06, b1.x) * step(0.45, b1.y), pm = smoothstep(0.08, -0.04, b2.x) * step(0.40, b2.y);
		c = mix(vec3(0.985, 0.87, 0.60), vec3(0.95, 0.77, 0.45), n(na * 12.0)); c = mix(c, vec3(0.80, 0.56, 0.27), po * 0.55 + pm * 0.35);
		c = mix(c, vec3(0.70, 0.40, 0.15), clamp(pele, 0.0, 1.0) * 0.78); c = pow(c, vec3(OUTPUT_IS_SRGB ? 1.15 : 1.75));
		alt = -0.010 * po - 0.005 * pm; ru = 0.86;
		vec3 gc; float ga, gr; goiaba(na * 1.6, 0.55 + 0.4 * n(na * 7.0), gc, ga, gr);
		c = mix(c, gc, gel); ru = mix(ru, gr, gel); alt = mix(alt, 0.010 + ga * 0.5, gel);
		alt += inteira * (-0.045 * smoothstep(0.20, 0.0, x) - 0.045 * smoothstep(0.86, 1.0, x)); // a ponta da panqueca nao foi cortada: cada volta e uma beirada redonda
		c = mix(c, c * vec3(0.80, 0.62, 0.42), inteira * smoothstep(0.35, 0.05, abs(x - 0.35)) * 0.35 * (1.0 - gel));
	} else {
		massa(UV, 0.0, c, alt, ru);
	}
	c = mix(c, c * vec3(0.80, 0.72, 0.62), velha); ru = mix(ru, 0.9, velha * 0.6);
	ALBEDO = c; ROUGHNESS = ru; SPECULAR = 0.42;
	NORMAL = bump(NORMAL, VERTEX, alt, 1.0);
	BACKLIGHT = vec3(0.30, 0.17, 0.05); RIM = 0.08; RIM_TINT = 0.8;
}
