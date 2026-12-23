shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Adesivo de vinil recortado: a borda e grossa e pega luz.
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec4 c = texture(t, UV);
	vec2 px = vec2(textureSize(t, 0));
	vec2 e = 3.5 / px;
	vec2 g = vec2(texture(t, UV + vec2(e.x, 0.0)).a - texture(t, UV - vec2(e.x, 0.0)).a, texture(t, UV + vec2(0.0, e.y)).a - texture(t, UV - vec2(0.0, e.y)).a);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * px;
	ALBEDO = OUTPUT_IS_SRGB ? c.rgb * 0.88 : pow(c.rgb, vec3(1.45)) * 0.93; // o tom do computador (AgX) lava as cores claras
	NORMAL_MAP = vec3(0.5 - g.x * 0.34, 0.5 + g.y * 0.34, 1.0);
	ROUGHNESS = 0.36;
	SPECULAR = 0.5;
}
