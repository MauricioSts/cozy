shader_type spatial;
render_mode cull_back, depth_draw_always, specular_schlick_ggx;
// O fio de mel. Os pontos vem prontos do roteiro (cada um caiu do lugar em que saiu do pegador); aqui so se veste a curva. xyz = lugar, w = raio.
#include "mel.gdshaderinc"
uniform vec4 p[24];
varying float gro;
vec3 cr(vec3 a, vec3 b, vec3 c, vec3 d, float t) { return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t); }
void vertex() {
	float s = VERTEX.y * 23.0; int i = min(int(s), 22); float f = s - float(i);
	vec4 a = p[max(i - 1, 0)], b = p[i], c = p[i + 1], d = p[min(i + 2, 23)];
	vec3 k = normalize(mix(c.xyz - a.xyz, d.xyz - b.xyz, f) + vec3(0.0, -0.0004, 0.0));
	vec3 u = normalize(cross(k, vec3(0.0, 0.0, 1.0) + k.yzx * 0.01)), w = cross(k, u); vec3 r = u * VERTEX.x + w * VERTEX.z;
	gro = mix(b.w, c.w, f); VERTEX = cr(a.xyz, b.xyz, c.xyz, d.xyz, f) + r * gro; NORMAL = r;
}
void fragment() {
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 fundo = textureLod(tela, SCREEN_UV - NORMAL.xy * 0.030, 0.8).rgb;
	ALBEDO = vec3(0.03); EMISSION = ambar(fundo, (0.05 + gro * 2.0 * nv) * 1.6) * (0.90 + 0.35 * (1.0 - nv)); ROUGHNESS = 0.05; SPECULAR = 0.75; ALPHA = 1.0;
}
