shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Fita de casca. Presa a lamina, ela sobe e se enrola em caracol; solta, abre numa mola frouxa e se deita.
#include "ruido.gdshaderinc"
uniform float comp = 1.0;   // quanto ja saiu
uniform float solta : hint_range(0.0, 1.0) = 0.0;
uniform float lado = 1.0;   // para onde a lamina anda
uniform float larg = 0.50;
uniform float jeito = 0.0;  // cada fita se enrola a sua maneira
varying vec2 fi;
vec3 onde(float a, float w) {
	// caracol: o raio cresce a partir da ponta que saiu primeiro (espiral logaritmica, com conta fechada)
	const float C = 0.046; float r0 = 0.15 + 0.03 * jeito;
	float ra = r0 + C * comp, rb = r0 + C * (comp - a);
	float f0 = 0.75, f = f0 + log(ra / rb) / C;
	vec2 K = vec2(-C, -1.0) / (1.0 + C * C); // 1 / (i - C)
	vec2 za = ra * vec2(cos(f0), sin(f0)), zb = rb * vec2(cos(f), sin(f)); vec2 d = zb - za;
	vec2 z = vec2(d.x * K.x - d.y * K.y, d.x * K.y + d.y * K.x);
	float volta = (f - f0) / TAU;
	vec3 p = vec3(-lado * z.x, z.y, w + 0.09 * volta * sin(jeito * 3.0 + 1.0));
	// mola frouxa, deitada ao longo de x
	float R = 0.27 + 0.05 * sin(jeito * 5.0) + 0.02 * sin(a * 2.0); float t = a / R;
	vec3 s = vec3((0.60 + 0.06 * sin(jeito * 7.0)) * t / TAU + w * 0.94, R * (1.0 - cos(t)) + 0.012, R * sin(t) + w * 0.22 * sin(t * 0.5 + jeito));
	return mix(p, s, smoothstep(0.0, 1.0, solta));
}
void vertex() {
	float u = VERTEX.x + 0.5; float a = u * comp;
	float ponta = smoothstep(0.0, 0.22, comp - a) * mix(1.0, smoothstep(0.0, 0.22, a), solta);
	float m = larg * (0.30 + 0.70 * sqrt(ponta)) * (1.0 + 0.10 * sin(a * 3.1 + jeito)); float w = VERTEX.z * m;
	vec3 p = onde(a, w); float e = 0.02;
	vec3 da = onde(min(a + e, comp), w) - onde(max(a - e, 0.0), w), dw = onde(a, w + e) - onde(a, w - e);
	VERTEX = p; vec3 nn = cross(dw, da); NORMAL = length(nn) > 1e-7 ? normalize(nn) : vec3(0.0, 1.0, 0.0);
	fi = vec2(a, VERTEX.z); UV = vec2(a, w);
}
void fragment() {
	float g = fbm(UV * vec2(2.0, 7.0) + jeito * 9.0), fi2 = n(UV * vec2(60.0, 6.0));
	vec3 dentro = mix(vec3(1.0, 0.50, 0.10), vec3(0.97, 0.40, 0.06), g); dentro *= 0.94 + 0.10 * fi2;
	float ax = UV.x * 6.0 + 0.3 * sin(UV.y * 5.0), ai = floor(ax), r1 = h(vec2(ai, jeito * 7.0 + 1.0)), r2 = h(vec2(ai + 5.3, jeito * 3.0)); float al = clamp(1.0 - pow((UV.y - (r1 - 0.5) * 0.5) / mix(0.10, 0.30, r2), 2.0), 0.0, 1.0);
	float anel = smoothstep(0.10, 0.03, abs(ax - ai - 0.5) / max(0.05, sqrt(al))) * step(0.01, al);
	vec3 fora = mix(vec3(0.80, 0.39, 0.12), vec3(0.62, 0.30, 0.11), smoothstep(0.35, 0.75, g)); fora = mix(fora, vec3(0.36, 0.18, 0.08), anel * 0.6);
	bool pele = FRONT_FACING == (lado > 0.0);
	vec3 c = pele ? fora : dentro;
	ALBEDO = pow(c, vec3(OUTPUT_IS_SRGB ? 0.80 : 1.70));
	ROUGHNESS = pele ? 0.75 : 0.36; SPECULAR = 0.4;
	BACKLIGHT = vec3(0.42, 0.15, 0.02); RIM = 0.2; RIM_TINT = 0.8;
}
