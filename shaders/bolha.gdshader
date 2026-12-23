shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Bolha de sabao da espuma. INSTANCE_CUSTOM.x = transparencia propria
varying float op;
void vertex() { op = INSTANCE_CUSTOM.x; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6); vec3 iris = 0.5 + 0.5 * cos(6.2832 * (f * 1.3 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(vec3(0.95, 0.98, 1.0), iris, 0.16 * f); EMISSION = vec3(0.10, 0.11, 0.12); ALPHA = mix(op, 0.96, f); ROUGHNESS = 0.06; SPECULAR = 0.7;
}
