shader_type spatial;
render_mode cull_disabled;
// Cortina de algodao: pregas, balanco leve da brisa e a luz da janela passando pela trama.
#include "ruido.gdshaderinc"
uniform sampler2D trama : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 cor : source_color = vec4(0.97, 0.90, 0.78, 1.0);
uniform vec4 faixa : source_color = vec4(0.36, 0.64, 0.60, 1.0);
uniform vec4 luz : source_color = vec4(1.0, 0.86, 0.62, 1.0); // cor de fora
uniform float brisa = 1.0;
varying float prega;
void vertex() {
	float y = UV.y; float x = UV.x * 38.0; float q = 0.20 + 0.16 * y;
	float s = brisa * y * y * (0.16 + 0.10 * sin(TIME * 0.7 + UV.x * 2.0) + 0.06 * sin(TIME * 1.7 + UV.x * 5.0)); // so enche para dentro da cozinha: para tras fica o trinco da janela
	prega = sin(x + 0.6 * sin(y * 3.0)); VERTEX.z += q * prega + s; VERTEX.x += s * 0.5;
	float d = q * cos(x + 0.6 * sin(y * 3.0)) * 38.0 / 3.6; NORMAL = normalize(vec3(-d * 0.45, 0.0, 1.0)); TANGENT = normalize(vec3(1.0, 0.0, d * 0.45)); BINORMAL = vec3(0, -1, 0);
}
void fragment() {
	vec3 c = cor.rgb; float f = smoothstep(0.86, 0.865, UV.y) * smoothstep(0.93, 0.925, UV.y) + smoothstep(0.945, 0.95, UV.y) * smoothstep(0.965, 0.96, UV.y); c = mix(c, faixa.rgb, f * 0.9);
	c *= 0.86 + 0.14 * prega; ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.15; NORMAL_MAP = texture(trama, UV * vec2(9.0, 16.0)).rgb; NORMAL_MAP_DEPTH = 0.7;
	BACKLIGHT = luz.rgb * 0.45; EMISSION = c * luz.rgb * 0.10 * (0.6 + 0.4 * prega);
}
