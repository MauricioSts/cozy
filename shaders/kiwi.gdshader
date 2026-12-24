shader_type spatial;
render_mode diffuse_lambert_wrap;
// Kiwi inteiro. O corte em zigue-zague aparece ate onde a faca ja passou; cada metade so desenha o seu lado dele.
#include "ruido.gdshaderinc"
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec4 pele : source_color = vec4(1.0);
uniform float lado = 1.0; // 1 = metade de cima, -1 = de baixo
uniform float meio = 0.9;
uniform float dentes = 10.0;
uniform float amp = 0.15;
uniform float corte = 0.0;
uniform float torce = 0.0;
varying vec3 q;
void vertex() { q = VERTEX; }
void fragment() {
	float a = atan(q.z, q.x); // a volta comeca na frente, onde a faca entra
	float volta = fract((a - PI * 0.5) / TAU + 1.0);
	float z = abs(fract(a / TAU * dentes) * 2.0 - 1.0) * 2.0 - 1.0;
	float d = q.y - (meio + amp * z);
	if (d * lado < 0.0) discard;
	vec3 c = texture(t_cor, UV).rgb * pele.rgb; vec3 o = texture(t_orm, UV).rgb;
	float ja = smoothstep(0.0, 0.004, corte - volta) * step(0.0005, corte);
	float risco = smoothstep(0.030, 0.012, abs(d)) * ja;
	c = mix(c, vec3(0.50, 0.72, 0.18), risco * 0.85); c *= 1.0 - 0.45 * smoothstep(0.010, 0.0, abs(d)) * ja;
	ALBEDO = c; ROUGHNESS = mix(o.g, 0.25, risco); SPECULAR = 0.35;
	NORMAL_MAP = texture(t_normal, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
	AO = o.r; AO_LIGHT_AFFECT = 0.3;
	BACKLIGHT = vec3(0.16, 0.14, 0.05); RIM = 0.35; RIM_TINT = 0.8;
}
