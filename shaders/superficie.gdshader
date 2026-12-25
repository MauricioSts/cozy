shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Topo do liquido no pote: ondas a partir de onde o fio cai, menisco na borda, balanco do recipiente.
#include "ruido.gdshaderinc"
uniform vec4 cor : source_color = vec4(0.985, 0.965, 0.92, 1.0);
uniform float grosso = 1.0;
uniform float cai = 0.0; // 0..1 forca do fio
uniform float giro = 0.0; // quanto o fio ja enrolou
uniform vec2 inclina = vec2(0.0);
uniform float redemoinho = 0.0; // 0..1: a mao gira o liquido e o meio dele afunda
uniform float roda = 0.0; // o angulo a que a corrente ja chegou
varying vec2 q;
float espiral(vec2 p, float r) { return sin(atan(p.y, p.x) * 2.0 - roda * 2.0 + log(r + 0.08) * 6.5); }
float alt(vec2 p) {
	float r = length(p); float m = smoothstep(0.86, 1.0, r) * 0.045;
	if (redemoinho > 0.0) m += redemoinho * (0.05 * r * r - 0.20 * exp(-r * r * 9.0) + 0.022 * espiral(p, r) * smoothstep(0.04, 0.30, r) * smoothstep(1.0, 0.7, r));
	if (grosso > 0.5) {
		float a = atan(p.y, p.x); float s = sin(r * 26.0 - a - giro * 7.0) * exp(-r * 2.4) * 0.030 * smoothstep(0.0, 0.35, giro + cai);
		return m + s + cai * 0.15 * exp(-r * r * 16.0) + 0.012 * fbm(p * 3.0) + dot(p, inclina) * 0.4;
	}
	return m * 0.7 + cai * 0.045 * sin(r * 30.0 - TIME * 20.0) * exp(-r * 2.6) + dot(p, inclina);
}
void vertex() {
	q = VERTEX.xz; float e = 0.03; float a = alt(q);
	NORMAL = normalize(vec3(alt(q - vec2(e, 0.0)) - alt(q + vec2(e, 0.0)), 2.0 * e, alt(q - vec2(0.0, e)) - alt(q + vec2(0.0, e))));
	VERTEX.y += a;
}
void fragment() {
	float r = length(q); ALBEDO = cor.rgb * mix(1.0, 0.94, smoothstep(0.8, 1.0, r)) * (1.0 + (redemoinho > 0.0 ? 0.30 * redemoinho * espiral(q, r) * smoothstep(0.05, 0.3, r) : 0.0)); ROUGHNESS = mix(0.10, 0.26, grosso); SPECULAR = 0.5;
	if (grosso > 0.5) { EMISSION = cor.rgb * 0.04; } else { ALPHA = cor.a; }
}
