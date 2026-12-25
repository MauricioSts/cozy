shader_type spatial;
render_mode diffuse_lambert_wrap;
// A pera madura. machuca: viajou solta, e onde bateu a casca escureceu e afundou um pouco.
#include "ruido.gdshaderinc"
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic;
uniform float machuca : hint_range(0.0, 1.0) = 0.0;
varying vec3 q;
const vec4 B[5] = {vec4(-0.46, 0.70, 0.46, 0.30), vec4(-0.70, 0.74, -0.34, 0.24), vec4(0.26, 0.66, 0.34, 0.20), vec4(-0.16, 1.02, -0.10, 0.17), vec4(0.40, 0.70, -0.30, 0.16)};
float bate(vec3 p) { // quanto este ponto apanhou
	float a = 0.0, r = 0.55 * (n(p.xz * 5.0 + p.y * 3.0) - 0.5) + 0.25 * (n(p.zx * 13.0 + p.y * 7.0) - 0.5);
	for (int i = 0; i < 5; i++) a = max(a, 1.0 - smoothstep(0.62, 1.0, length(p - B[i].xyz) / B[i].w + r));
	return a * machuca;
}
void vertex() { q = VERTEX; if (machuca > 0.0) VERTEX -= NORMAL * 0.022 * bate(q); }
void fragment() {
	vec3 c = texture(t_cor, UV).rgb, o = texture(t_orm, UV).rgb;
	c = OUTPUT_IS_SRGB ? c * vec3(0.90, 1.05, 0.62) : c * vec3(0.72, 0.98, 0.50); // a luz da cozinha e quente: sem isto a pera madura parece manga
	if (machuca > 0.0) {
		float b = bate(q), meio = smoothstep(0.35, 1.0, b * (0.75 + 0.5 * n(q.xz * 9.0 + q.y * 5.0)));
		c = mix(c, c * vec3(0.66, 0.44, 0.24), smoothstep(0.0, 0.6, b)); c = mix(c, vec3(0.20, 0.085, 0.030), meio * 0.62);
		o.g = mix(o.g, 0.78, b);
	}
	ALBEDO = c;
	ROUGHNESS = o.g; SPECULAR = 0.45;
	NORMAL_MAP = texture(t_normal, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
	AO = o.r; AO_LIGHT_AFFECT = 0.2;
	BACKLIGHT = vec3(0.22, 0.22, 0.04); RIM = 0.12; RIM_TINT = 0.7;
}
