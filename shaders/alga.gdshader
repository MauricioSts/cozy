shader_type spatial;
render_mode cull_disabled;
// Tira de alga seca: a ponta solta dobra para cima e se deita no arroz. A mesma conta esta em alga.gd (curva).
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float dobra = 0.0;
const float BEIRA = 0.80;
float giro(float x) { return dobra * (1.60 * smoothstep(0.0, 0.20, x) + 0.95 * smoothstep(0.62, 0.90, x)); }
void vertex() {
	float s = VERTEX.z - BEIRA;
	if (s > 0.0) {
		vec2 p = vec2(0.0);
		for (int i = 0; i < 12; i++) { float a = giro(s * (float(i) + 0.5) / 12.0); p += vec2(cos(a), sin(a)) * s / 12.0; }
		float a = giro(s); float y = VERTEX.y;
		VERTEX = vec3(VERTEX.x, p.y + y * cos(a), BEIRA + p.x - y * sin(a));
		NORMAL = vec3(0.0, cos(a), -sin(a)); BINORMAL = vec3(0.0, sin(a), cos(a));
	}
}
void fragment() {
	vec3 o = texture(t_orm, UV).rgb;
	ALBEDO = texture(t_cor, UV).rgb; NORMAL_MAP = texture(t_normal, UV).rgb; ROUGHNESS = o.g; METALLIC = 0.0; SPECULAR = 0.5;
	BACKLIGHT = vec3(0.035, 0.085, 0.015);
}
