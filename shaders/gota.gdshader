shader_type spatial;
render_mode cull_back, specular_schlick_ggx, shadows_disabled;
// Gota pousada: lente que inverte o fundo, sombra na borda de cima e luz juntada embaixo. INSTANCE_CUSTOM.x = quanto esticou.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void vertex() {
	float c = smoothstep(0.25, -1.0, VERTEX.x) * clamp(INSTANCE_CUSTOM.x * 1.6, 0.0, 1.0); // rabinho fino atras
	VERTEX.z *= 1.0 - 0.62 * c; VERTEX.y *= 1.0 - 0.55 * c;
}
void fragment() {
	float v = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float f = pow(1.0 - v, 2.0);
	vec3 baixo = textureLod(tela, SCREEN_UV - NORMAL.xy * vec2(0.016, -0.020), 0.8).rgb;
	vec2 d = normalize(NORMAL.xy + 1e-4); float luz = max(0.0, dot(d, normalize(vec2(-0.45, -0.9)))) * smoothstep(0.25, 0.8, length(NORMAL.xy));
	float escuro = max(0.0, dot(d, normalize(vec2(0.45, 0.9)))) * smoothstep(0.35, 0.95, length(NORMAL.xy));
	ALBEDO = vec3(0.0); EMISSION = baixo * (1.05 + 0.75 * luz - 0.42 * escuro - 0.12 * f) + vec3(0.05) * luz;
	ROUGHNESS = 0.03; SPECULAR = 0.8; ALPHA = smoothstep(0.02, 0.22, v);
}
