shader_type spatial;
render_mode cull_disabled;
// Barco de papel: o bilhete dobrado, com o desenho no casco e a marca das dobras.
#include "ruido.gdshaderinc"
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform vec3 papel : source_color = vec3(1.0, 0.88, 0.50);
void fragment() {
	vec3 c = FRONT_FACING ? texture(t, UV).rgb : papel * 0.97; // por dentro, o avesso liso
	float f = n(UV * 190.0) * 0.5 + n(UV * vec2(60.0, 170.0)) * 0.5;
	c *= 0.955 + 0.07 * f;
	vec2 b = max(min(UV2, 1.0 - UV2), 0.0); // na beirada, a suavizacao le um tico fora da folha: sem o limite a cor fica negativa e estoura
	c *= 1.0 - 0.16 * exp(-min(b.x, b.y) * 60.0) - 0.07 * exp(-abs(UV2.x - 0.5) * 70.0); // dobras
	c = OUTPUT_IS_SRGB ? c * 0.80 : pow(c, vec3(1.30)) * 0.90;
	ALBEDO = c; ROUGHNESS = 0.82; SPECULAR = 0.25;
	BACKLIGHT = c * 0.35;
}
