shader_type spatial;
render_mode diffuse_lambert_wrap;
// Polpa da banana: fibras, quinas suaves, umidade e a luz que entra na fruta.
// COLOR.r = face cortada, UV2 = coordenada radial, COLOR.g = ponta com casca
#include "ruido.gdshaderinc"
uniform float velha = 0.0; // passou o dia na lancheira: escurece nas quinas e no corte
vec3 bump(vec3 nr, vec3 v, float a, float f) { vec3 x = dFdx(v), y = dFdy(v); vec3 r1 = cross(y, nr), r2 = cross(nr, x); float d = dot(x, r1); return normalize(abs(d) * nr - f * sign(d) * (dFdx(a) * r1 + dFdy(a) * r2)); }
void fragment() {
	float an = abs(UV.y * 2.0 - 1.0); // espelhado, para nao aparecer emenda
	float fib = n(vec2(UV.x * 7.0, an * 34.0)) * 0.5 + n(vec2(UV.x * 16.0, an * 70.0)) * 0.3 + n(vec2(UV.x * 3.0, an * 9.0)) * 0.2;
	float quina = 0.5 + 0.5 * cos(5.0 * UV.y * 6.2832);
	vec3 c = mix(vec3(0.925, 0.785, 0.47), vec3(0.975, 0.875, 0.60), smoothstep(0.1, 0.9, fib)); c = mix(c, vec3(0.86, 0.68, 0.36), (1.0 - quina) * 0.42);
	c = mix(c, vec3(0.80, 0.63, 0.36), smoothstep(0.10, 0.0, UV.x) * 0.55 + smoothstep(0.93, 1.0, UV.x) * 0.45); // pontas mais escuras
	c *= 0.94 + 0.10 * fbm(UV * vec2(9.0, 3.0));
	c = mix(c, vec3(0.80, 0.60, 0.33), smoothstep(0.80, 0.90, n(UV * vec2(38.0, 15.0) + 4.0)) * 0.28); // batidinhas
	float alt = fib * 0.017 + quina * 0.010; float ru = mix(0.40, 0.60, fib);
	if (COLOR.r > 0.5) {
		float r = length(UV2), a = atan(UV2.y, UV2.x); float gr = n(vec2(a * 9.0, r * 5.0)) * 0.6 + n(UV2 * 26.0) * 0.4;
		c = mix(vec3(0.99, 0.925, 0.74), vec3(0.94, 0.80, 0.50), smoothstep(0.62, 1.0, r)); c = mix(c, vec3(0.95, 0.84, 0.58), gr * 0.35);
		float t = abs(sin(a * 1.5)); float raio = smoothstep(0.14, 0.0, t) * smoothstep(0.62, 0.16, r); c = mix(c, vec3(0.86, 0.71, 0.42), raio * 0.75);
		c = mix(c, vec3(0.90, 0.79, 0.52), smoothstep(0.34, 0.24, r) * 0.55);
		float k = abs(sin(a * 1.5 + 1.57)); float s = smoothstep(0.06, 0.025, abs(r - 0.26 - 0.03 * sin(a * 9.0))) * smoothstep(0.35, 0.85, sin(a * 15.0)) * smoothstep(0.2, 0.7, k); c = mix(c, vec3(0.30, 0.19, 0.11), s * 0.9);
		alt = gr * 0.012 - raio * 0.02 - s * 0.015; ru = mix(0.26, 0.42, gr); // corte fresco: molhadinho
	}
	vec3 y = mix(vec3(0.90, 0.66, 0.13), vec3(0.97, 0.79, 0.26), n(UV * vec2(12.0, 5.0))); float sar = smoothstep(0.80, 0.92, n(UV * vec2(90.0, 24.0)));
	y = mix(y, vec3(0.42, 0.27, 0.13), smoothstep(0.968, 0.99, UV.x) + sar * 0.55); float cs = COLOR.g * (1.0 - step(0.5, COLOR.r)); c = mix(c, y, cs);
	if (OUTPUT_IS_SRGB) c = mix(c, vec3(1.0, 0.965, 0.90), 0.50 * (1.0 - cs)); // no Compatibility o sol amarela a polpa: clareia para voltar ao creme
	c = mix(c, vec3(0.56, 0.38, 0.21), velha * clamp(0.22 + 0.75 * smoothstep(0.35, 0.75, n(UV * vec2(30.0, 6.0) + UV2 * 3.0)) , 0.0, 1.0) * 0.8);
	c = pow(c, vec3(mix(OUTPUT_IS_SRGB ? 1.12 : 1.72, 1.75, cs))); // cores escolhidas na tela, levadas para luz linear; o Compatibility nao lava os claros e pede menos
	ALBEDO = c; ROUGHNESS = mix(ru, 0.36, cs); SPECULAR = 0.42; NORMAL = bump(NORMAL, VERTEX, alt * (1.0 - cs), 1.0);
	BACKLIGHT = vec3(0.34, 0.24, 0.11) * (1.0 - cs * 0.6); RIM = 0.12; RIM_TINT = 0.8;
}
