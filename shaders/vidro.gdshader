shader_type spatial;
render_mode cull_back, specular_schlick_ggx, depth_draw_never;
// Vidro: some no meio, escurece onde a parede fica grossa e acende na borda. Dois reflexos altos da janela dao a leitura de vidro.
uniform vec4 cor : source_color = vec4(0.72, 0.90, 0.92, 1.0);
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap;
varying float alto;
void vertex() { alto = VERTEX.y; }
void fragment() {
	float d = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0); float f = pow(1.0 - d, 1.9);
	float grosso = smoothstep(0.16, 0.42, f) * smoothstep(0.98, 0.62, f); // a parede vista de lado
	vec3 c = mix(cor.rgb, vec3(0.30, 0.50, 0.52), grosso * 0.75); float a = mix(0.12, 0.88, smoothstep(0.02, 0.85, f)); a = max(a, grosso * 0.52);
	float s = smoothstep(0.10, 0.03, abs(NORMAL.x + 0.52)) + 0.55 * smoothstep(0.05, 0.02, abs(NORMAL.x - 0.62)); s *= smoothstep(0.12, 0.45, alto) * smoothstep(2.35, 1.95, alto) * smoothstep(0.75, 0.45, abs(NORMAL.y));
	ALBEDO = mix(c, vec3(1.0), s * 0.8); ALPHA = clamp(a + s * 0.62, 0.0, 0.96); EMISSION = vec3(0.95, 0.98, 1.0) * s * 0.35;
	ROUGHNESS = 0.05; SPECULAR = 0.85; NORMAL_MAP = texture(t_normal, UV).rgb; NORMAL_MAP_DEPTH = 0.25; RIM = 0.45; RIM_TINT = 0.2;
}
