shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_lambert_wrap;
// Abobora amassada: comeca aos torroes e termina em creme, com o risco do amassador.
#include "ruido.gdshaderinc"
uniform float liso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 toque = vec4(0.0, 0.0, 0.0, 0.0); // onde o amassador bateu (xy) e o quanto a marca ainda aparece (z)
uniform vec4 cor : source_color = vec4(0.98, 0.58, 0.12, 1.0);
varying vec2 p;
float alt(vec2 q) {
	float grumo = (n(q * 5.5) * 0.6 + n(q * 11.0 + 3.1) * 0.4 - 0.5) * mix(0.17, 0.035, smoothstep(0.2, 1.0, liso));
	float onda = 0.022 * sin(q.x * 7.0 + 2.6 * n(q * 1.6 + 4.0) + q.y * 3.0) * smoothstep(0.55, 1.0, liso);
	vec2 v = q - toque.xy; float r = length(v * vec2(1.0, 1.15));
	float marca = -0.10 * smoothstep(0.62, 0.45, r) + 0.055 * smoothstep(0.16, 0.0, abs(r - 0.62));
	float grade = 0.035 * smoothstep(0.55, 0.40, r) * step(0.5, fract(v.x * 4.2));
	return grumo + onda + (marca + grade) * toque.z;
}
void vertex() {
	p = VERTEX.xz; float e = 0.02; float a = alt(p);
	NORMAL = normalize(vec3(alt(p - vec2(e, 0.0)) - alt(p + vec2(e, 0.0)), 2.0 * e, alt(p - vec2(0.0, e)) - alt(p + vec2(0.0, e))));
	VERTEX.y += a;
}
void fragment() {
	float e = 0.012; vec3 nn = normalize(vec3(alt(p - vec2(e, 0.0)) - alt(p + vec2(e, 0.0)), 2.0 * e, alt(p - vec2(0.0, e)) - alt(p + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nn, 0.0)).xyz);
	float v = n(p * 2.3 + 1.7) * 0.6 + n(p * 7.0) * 0.4;
	vec3 c = mix(cor.rgb * vec3(0.93, 0.80, 0.60), cor.rgb * vec3(1.02, 1.12, 1.25), v);
	c *= mix(0.80 + 0.35 * n(p * 5.5), 1.0, smoothstep(0.3, 1.0, liso));
	ALBEDO = c; ROUGHNESS = mix(0.55, 0.30, liso); SPECULAR = 0.45; BACKLIGHT = vec3(0.30, 0.12, 0.01);
}
