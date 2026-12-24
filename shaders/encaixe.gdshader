shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_always;
// Onde o alimento vai pousar: silhueta clara que respira. Vermelha quando nao cabe. Azulada, com gotas, quando ali algo ficaria molhado.
#include "ruido.gdshaderinc"
uniform float ok = 1.0;
uniform float molha = 0.0;
void fragment() {
	float r = 0.5 + 0.5 * sin(TIME * 4.0);
	ALBEDO = mix(vec3(0.80, 0.16, 0.10), vec3(0.98, 0.97, 0.86), ok);
	vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float g = molha * smoothstep(0.10, 0.0, celula(p * 4.2 + vec2(0.0, -TIME * 0.25)).x);
	ALBEDO = mix(ALBEDO, vec3(0.50, 0.72, 0.88), molha * 0.75); ALBEDO = mix(ALBEDO, vec3(0.90, 0.97, 1.0), g);
	ALPHA = mix(0.50, 0.42 + 0.14 * r, ok) * smoothstep(-0.2, 0.3, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
}
