shader_type spatial;
render_mode cull_disabled;
#include "curva.gdshaderinc"
varying float vt;
void vertex() {
	float t = VERTEX.y; vec3 a, b; quadro(t, a, b); vec3 d = a * VERTEX.x + b * VERTEX.z; vt = t;
	float r = raio * (1.0 + 0.45 * smoothstep(0.93, 0.95, t) + 0.25 * smoothstep(0.03, 0.02, t));
	VERTEX = curva(t) + d * r; NORMAL = d;
}
void fragment() {
	float g = smoothstep(0.02, 0.05, vt) * smoothstep(0.94, 0.92, vt); float s = sin(vt * 420.0);
	ALBEDO = vec3(0.80, 0.82, 0.84) * mix(1.0, 0.72 + 0.28 * s, g); METALLIC = 0.9; ROUGHNESS = mix(0.18, 0.30, g);
	NORMAL = normalize(NORMAL + g * 0.35 * cos(vt * 420.0) * VIEW * 0.4);
}
