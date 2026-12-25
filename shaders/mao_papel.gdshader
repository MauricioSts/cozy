shader_type spatial;
render_mode cull_disabled;
// Folha de caderno recortada em volta da mao dela. UV = lugar na folha antes de dobrar, COLOR.r = 0 na beira recortada.
#include "ruido.gdshaderinc"
uniform float amassada = 0.0;
varying vec2 q;
float ruga(vec2 p) { return abs(n(p * 2.3 + 3.0) - 0.5) + 0.6 * abs(n(p * 5.1 + 9.0) - 0.5); }
void vertex() { q = UV; float a = ruga(q) - 0.25; VERTEX.y += amassada * a * (a > 0.0 ? 0.02 : 0.10); } // amassa para baixo: um calombo alto cobria a letra da palma
void fragment() {
	vec3 c = OUTPUT_IS_SRGB ? vec3(0.95, 0.94, 0.90) : vec3(0.80, 0.78, 0.71);
	float f = fbm(q * vec2(9.0, 26.0)) * 0.6 + n(q * 46.0) * 0.4;
	c *= 0.95 + 0.08 * f;
	float l = abs(fract(q.y / 0.27 + 0.15) - 0.5) * 0.27; float lw = fwidth(q.y);
	c = mix(c, OUTPUT_IS_SRGB ? vec3(0.62, 0.76, 0.90) : vec3(0.30, 0.50, 0.76), (1.0 - smoothstep(0.004, 0.004 + lw * 1.4, l)) * 0.75); // a pauta
	c = mix(c, OUTPUT_IS_SRGB ? vec3(0.90, 0.55, 0.52) : vec3(0.76, 0.24, 0.20), (1.0 - smoothstep(0.004, 0.004 + fwidth(q.x) * 1.4, abs(q.x + 0.86))) * 0.7); // e a margem
	float e = COLOR.r * 0.12; float giz = smoothstep(0.026, 0.012, abs(e - 0.050)) * (0.55 + 0.45 * n(q * 38.0)); // o contorno a giz de cera
	c = mix(c, OUTPUT_IS_SRGB ? vec3(0.90, 0.42, 0.30) : vec3(0.78, 0.13, 0.06), giz * 0.92);
	if (amassada > 0.0) {
		vec2 d = vec2(0.03, 0.0); float a = ruga(q); vec2 g = vec2(ruga(q + d.xy) - a, ruga(q + d.yx) - a) / 0.03;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(-g.x, 0.0, -g.y, 0.0)).xyz * 0.32 * amassada * (FRONT_FACING ? 1.0 : -1.0));
		c *= 1.0 - 0.22 * amassada * smoothstep(0.09, 0.0, a);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c * 0.86 : c * 0.96; ROUGHNESS = 0.93; SPECULAR = 0.2; BACKLIGHT = c * 0.14;
}
