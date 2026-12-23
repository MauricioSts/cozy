shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_always;
// Onde o alimento vai pousar: silhueta clara que respira. Vermelha quando nao cabe.
uniform float ok = 1.0;
void fragment() {
	float r = 0.5 + 0.5 * sin(TIME * 4.0);
	ALBEDO = mix(vec3(0.80, 0.16, 0.10), vec3(0.98, 0.97, 0.86), ok);
	ALPHA = mix(0.50, 0.42 + 0.14 * r, ok) * smoothstep(-0.2, 0.3, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
}
