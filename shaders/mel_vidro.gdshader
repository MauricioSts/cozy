shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx;
// Mel dentro do vidro. Opaco de proposito: assim ele tambem aparece atraves da lente da lupa. Escuro no miolo, aceso na beirada, onde ha menos mel.
#include "ruido.gdshaderinc"
uniform float alto = 0.6;
uniform vec2 inclina = vec2(0.0);
uniform vec4 cava = vec4(0.0, 0.0, 0.0, 0.0); // onde o fio cai ou o pegador entra (xz), quanto afunda, e giro
varying vec3 q; varying float cima;
float parede(float y) { return y < 0.16 ? mix(0.655, 0.772, smoothstep(0.0, 0.16, y)) : mix(0.772, 0.632, smoothstep(0.50, 0.73, y)); } // o vidro por dentro
void vertex() {
	cima = smoothstep(0.7, 0.95, NORMAL.y); VERTEX.xz *= parede(VERTEX.y * alto); float r = length(VERTEX.xz - cava.xy); float k = smoothstep(0.0, 0.3, VERTEX.y);
	VERTEX.y = VERTEX.y * alto + k * (dot(VERTEX.xz, inclina) - cava.z * exp(-r * r * 16.0) + 0.35 * abs(cava.z) * sin(r * 30.0 - cava.w) * exp(-r * 5.0)); q = VERTEX;
}
void fragment() {
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float borda = pow(1.0 - nv, 1.5); float r = length(q.xz);
	vec3 funda = OUTPUT_IS_SRGB ? vec3(0.74, 0.345, 0.02) : vec3(0.33, 0.082, 0.0), clara = OUTPUT_IS_SRGB ? vec3(1.0, 0.71, 0.15) : vec3(0.88, 0.37, 0.003);
	float luz = mix(borda * 0.9 + 0.35 * smoothstep(0.0, alto, q.y), 0.22 + 0.62 * smoothstep(0.35, 0.80, r) + 0.25 * smoothstep(0.35, 0.0, alto), cima);
	vec3 c = mix(funda, clara, clamp(luz, 0.0, 1.0)); ALBEDO = c; EMISSION = c * 0.12; ROUGHNESS = 0.05; SPECULAR = 0.65; BACKLIGHT = vec3(0.55, 0.22, 0.01);
}
