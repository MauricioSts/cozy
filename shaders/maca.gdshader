shader_type spatial;
render_mode diffuse_lambert_wrap;
// Maca seca. murcha: encostou em coisa molhada; cede, escurece e fica com gotinhas. Longe da agua, volta a ficar crocante.
#include "ruido.gdshaderinc"
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic;
uniform float murcha : hint_range(0.0, 1.0) = 0.0;
varying vec3 q;
void vertex() {
	q = VERTEX;
	float r = length(VERTEX.xz) / 0.55;
	VERTEX.y *= 1.0 - murcha * (0.30 + 0.22 * r * r); // as bordas caem primeiro
	VERTEX.xz *= 1.0 + 0.05 * murcha;
}
void fragment() {
	vec3 c = texture(t_cor, UV).rgb;
	vec3 o = texture(t_orm, UV).rgb;
	float m = murcha * (0.75 + 0.25 * n(q.xz * 6.0));
	c = mix(c, c * vec3(0.62, 0.50, 0.38), m);
	vec3 g = q * 9.0;
	float gota = murcha * smoothstep(0.20, 0.02, celula(g.xz + g.y * 0.6).x) * step(0.45, celula(g.xz + g.y * 0.6).y);
	ALBEDO = c * (1.0 - 0.15 * gota);
	ROUGHNESS = mix(mix(o.g, 0.34, m), 0.06, gota); SPECULAR = mix(0.4, 0.6, gota);
	NORMAL_MAP = texture(t_normal, UV).rgb; NORMAL_MAP_DEPTH = 1.0 - 0.4 * m;
	AO = o.r; AO_LIGHT_AFFECT = 0.4;
	BACKLIGHT = vec3(0.34, 0.24, 0.12) * (1.0 - 0.3 * m); RIM = 0.10; RIM_TINT = 0.8;
}
