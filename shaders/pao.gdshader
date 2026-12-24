shader_type spatial;
render_mode diffuse_lambert_wrap;
// Pao de queijo. assa: da massa crua e lisa ao dourado com manchas. torto: torrao que ainda nao foi enrolado. duro: frio, opaco e enrugado.
#include "ruido.gdshaderinc"
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic, hint_default_white;
uniform float assa : hint_range(0.0, 1.0) = 1.0;
uniform float torto : hint_range(0.0, 1.0) = 0.0;
uniform float duro : hint_range(0.0, 1.0) = 0.0;
uniform float semente = 0.0;
varying vec3 q;
float calombo(vec3 p) { vec2 a = p.xz * 2.6 + semente; return (n(a * 0.75 + p.y * 1.3) - 0.5) * 0.40 + (n(a * 1.7 - p.y * 2.1) - 0.5) * 0.13; }
float tira(vec3 p) { return torto * smoothstep(0.0, 0.16, p.y) * calombo(p) + duro * 0.035 * (n(p.xz * 9.0 + semente) - 0.6) * smoothstep(0.05, 0.2, p.y); }
void vertex() {
	q = VERTEX;
	vec3 d = normalize(vec3(VERTEX.x, max(VERTEX.y, 0.02) * 1.1, VERTEX.z));
	VERTEX += d * tira(q);
	if (torto > 0.0) { // a luz acompanha os calombos de verdade
		vec2 e = vec2(0.05, 0.0); vec3 g = vec3(tira(q + e.xyy) - tira(q - e.xyy), tira(q + e.yxy) - tira(q - e.yxy), tira(q + e.yyx) - tira(q - e.yyx)) / 0.10;
		NORMAL = normalize(NORMAL - 0.85 * (g - NORMAL * dot(g, NORMAL))); }
}
void fragment() {
	vec3 b = texture(t_cor, UV).rgb; vec3 o = texture(t_orm, UV).rgb;
	vec3 cru = vec3(0.93, 0.85, 0.62) * (0.96 + 0.07 * n(q.xz * 14.0 + semente));
	float topo = smoothstep(0.05, 0.5, q.y);
	float doura = smoothstep(0.35, 1.0, assa + 0.20 * (n(q.xz * 3.1 + semente) - 0.5));
	vec3 c = mix(cru, b, smoothstep(0.10, 0.95, doura * mix(0.86, 1.0, topo)));
	c = mix(c, c * vec3(0.80, 0.74, 0.70) + 0.02, duro * 0.75);
	ALBEDO = c;
	ROUGHNESS = mix(0.62, mix(0.50, o.g, 0.7), assa) + 0.25 * duro; SPECULAR = 0.35 * (1.0 - 0.6 * duro);
	NORMAL_MAP = texture(t_normal, UV).rgb; NORMAL_MAP_DEPTH = mix(0.15, 1.0, assa) + 0.6 * duro;
	AO = mix(1.0, o.r, assa); AO_LIGHT_AFFECT = 0.3;
	BACKLIGHT = mix(vec3(0.34, 0.27, 0.13), vec3(0.34, 0.20, 0.06), assa) * (1.0 - 0.7 * duro); RIM = 0.12 * (1.0 - duro); RIM_TINT = 0.7;
}
