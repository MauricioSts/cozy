shader_type spatial;
render_mode cull_disabled;
uniform vec4 cor : source_color = vec4(0.9, 0.97, 1.0, 0.55);
uniform float corre = 1.0;
void fragment() {
	float o = 0.5 + 0.5 * sin(UV.x * 25.0 + sin(UV.y * 9.0 + TIME * 14.0 * corre) * 2.0);
	ALBEDO = cor.rgb; ALPHA = cor.a * (0.7 + 0.3 * o); ROUGHNESS = 0.08; SPECULAR = 0.7;
}
