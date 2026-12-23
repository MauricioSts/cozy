shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_never, shadows_disabled;
// Lamina de agua que transborda de uma borda: estreita ao cair e se rasga em fios quando a vazao diminui.
#include "ruido.gdshaderinc"
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 a; uniform vec3 b; // pontas da borda, no mundo
uniform vec3 v0 = vec3(0.0, 0.0, 1.0);
uniform float chao = -2.2;
uniform float vazao = 0.0;
uniform float cabeca = 0.0;
uniform float cauda = 0.0;
varying float vu; varying float vt;
const float GR = 44.0;
vec3 onde(float u, float t) {
	float y0 = mix(a.y, b.y, u); float T = (v0.y + sqrt(max(0.0, v0.y * v0.y + 2.0 * GR * max(0.02, y0 - chao)))) / GR; float s = t * T;
	float fino = mix(1.0, mix(0.52, 0.84, vazao), smoothstep(0.0, 1.0, t));
	float uu = 0.5 + (u - 0.5) * fino + 0.018 * sin(t * 8.0 - TIME * 9.0 + u * 5.0) * t;
	vec3 p = mix(a, b, uu) + v0 * s - vec3(0.0, 0.5 * GR * s * s, 0.0);
	return p + vec3(0.0, 0.3, 1.0) * 0.10 * vazao * (n(vec2(u * 6.0, t * 3.0 - TIME * 6.0)) - 0.4) * smoothstep(0.0, 0.15, t);
}
void vertex() {
	float t = mix(cauda, cabeca, VERTEX.y); vu = VERTEX.x; vt = t; float e = 0.02;
	vec3 p = onde(vu, t); vec3 du = onde(vu + e, t) - onde(vu - e, t); vec3 dt = onde(vu, t + e) - onde(vu, max(0.0, t - e));
	VERTEX = p; NORMAL = normalize(cross(dt, du) + vec3(0.0, 1e-4, 0.0));
}
float corpo(vec2 p) { return n(vec2(p.x * 9.0, p.y * 2.2 - TIME * 6.5)) * 0.6 + n(vec2(p.x * 23.0, p.y * 4.0 - TIME * 9.0)) * 0.4; }
void fragment() {
	vec2 p = vec2(vu, vt); float c = corpo(p); float e = 0.012;
	vec2 g = vec2(corpo(p + vec2(e, 0.0)) - c, corpo(p + vec2(0.0, e)) - c) / e;
	float lim = mix(0.72, -0.10, smoothstep(0.0, 0.40, vazao)) + vt * mix(0.20, 0.06, vazao);
	float al = smoothstep(lim - 0.10, lim + 0.14, c + 0.12);
	float ponta = max(0.0, cabeca - vt); al *= smoothstep(0.0, 0.10, ponta + (cabeca >= 1.0 ? 1.0 : 0.0) - 0.08 * n(vec2(vu * 9.0, TIME * 3.0)));
	al *= smoothstep(0.0, 0.05, vu) * smoothstep(1.0, 0.95, vu);
	vec3 nn = normalize(NORMAL * (FRONT_FACING ? 1.0 : -1.0) + vec3(-g.x * 0.10, g.y * 0.03, 0.0));
	float f = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 3.0);
	vec3 baixo = textureLod(tela, SCREEN_UV - nn.xy * vec2(0.022, -0.022), 0.6).rgb;
	NORMAL = nn; ALBEDO = vec3(0.02);
	EMISSION = baixo * mix(vec3(0.95, 1.0, 1.02), vec3(0.72, 0.90, 0.96), vazao * 0.7) * (1.0 - 0.30 * f) + vec3(0.10, 0.15, 0.17) * vazao + vec3(0.34, 0.38, 0.40) * smoothstep(0.55, 0.85, c) * (0.45 + 0.8 * vt);
	ROUGHNESS = 0.05; SPECULAR = 0.7; ALPHA = al * 0.96;
}
