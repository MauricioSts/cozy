shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, specular_schlick_ggx;
// Lamina de agua onde o jato bate e se espalha (e no fundo da cuba).
#include "ruido.gdshaderinc"
uniform float forca = 1.0;
uniform float cuba = 0.0; // 1 = fundo inteiro da cuba, com corrente para o ralo
varying vec2 q;
float a(vec2 p) {
	float r = length(p);
	if (cuba > 0.5) return 0.5 * fbm(p * 5.0 - normalize(p + 1e-3) * -TIME * 0.5) + 0.25 * sin(r * 26.0 + TIME * 5.0) * exp(-r * 1.6);
	return sin(r * 34.0 - TIME * 26.0) * exp(-r * 3.2) * 0.6 + 0.5 * fbm(p * 7.0 - normalize(p + 1e-3) * TIME * 2.4);
}
void vertex() { q = UV * 2.0 - 1.0; }
void fragment() {
	float r = length(q); float e = 0.02; vec2 g = vec2(a(q + vec2(e, 0)) - a(q - vec2(e, 0)), a(q + vec2(0, e)) - a(q - vec2(0, e))) / e;
	vec3 nn = normalize(vec3(-g.x * 0.045, 1.0, -g.y * 0.045)); NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	float an = 0.10 * fbm(vec2(atan(q.y, q.x) * 2.0, TIME * 1.5));
	float borda = cuba > 0.5 ? smoothstep(1.0, 0.72, max(abs(q.x), abs(q.y))) : smoothstep(0.92 - an, 0.70 - an, r);
	float anel = cuba > 0.5 ? 0.0 : smoothstep(0.10, 0.0, abs(r - 0.74 + an)) * 0.35;
	float brilho = smoothstep(0.80, 1.0, a(q)) * 0.5;
	ALBEDO = vec3(0.86, 0.95, 1.0); ALPHA = clamp(borda * (0.13 + brilho * 0.5) + anel * borda, 0.0, 1.0) * forca; ROUGHNESS = 0.03; SPECULAR = 0.8;
}
