shader_type spatial;
render_mode cull_back, depth_draw_never;
// Desenho riscado no esmalte, do lado de dentro da tampa. So aparece onde a sujeira e a espuma ja sairam.
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float mostra = 0.0;
void fragment() {
	vec4 c = texture(t, UV);
	vec2 e = 1.5 / vec2(textureSize(t, 0));
	vec2 g = vec2(texture(t, UV + vec2(e.x, 0.0)).a - texture(t, UV - vec2(e.x, 0.0)).a, texture(t, UV + vec2(0.0, e.y)).a - texture(t, UV - vec2(0.0, e.y)).a);
	ALBEDO = c.rgb; ALPHA = min(1.0, c.a * 1.5) * mostra;
	NORMAL_MAP = vec3(0.5 + g.x * 0.45, 0.5 - g.y * 0.45, 1.0); // sulco: a luz entra ao contrario do adesivo
	ROUGHNESS = 0.55; SPECULAR = 0.4;
}
