shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
// Sombra de contato: um desenho macio por peca, com a silhueta dela.
uniform sampler2DArray pegadas : filter_linear_mipmap, repeat_disable;
uniform vec4 cor : source_color = vec4(0.20, 0.10, 0.06, 1.0);
varying flat vec3 d; // camada, forca, o quanto borra por estar longe do chao
void vertex() { d = INSTANCE_CUSTOM.xyz; }
void fragment() {
	float a = textureLod(pegadas, vec3(UV, d.x), d.z).r;
	ALBEDO = cor.rgb; ALPHA = a * (0.55 + 0.45 * a) * d.y;
}
