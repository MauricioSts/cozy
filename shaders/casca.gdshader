shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Casca da banana: cera por fora, fiapos por dentro.
#include "ruido.gdshaderinc"
vec3 bump(vec3 nr, vec3 v, float a, float f) { vec3 x = dFdx(v), y = dFdy(v); vec3 r1 = cross(y, nr), r2 = cross(nr, x); float d = dot(x, r1); return normalize(abs(d) * nr - f * sign(d) * (dFdx(a) * r1 + dFdy(a) * r2)); }
void fragment() {
	float lar = n(UV * vec2(12.0, 5.0)); float fio = n(vec2(UV.x * 26.0, UV.y * 95.0));
	vec3 y = mix(vec3(0.90, 0.66, 0.13), vec3(0.98, 0.80, 0.27), lar); y *= 0.95 + 0.08 * fio;
	y = mix(y, vec3(0.62, 0.68, 0.24), smoothstep(0.13, 0.0, UV.x) * 0.85 + smoothstep(0.86, 0.90, UV.x) * 0.18);
	float sar = smoothstep(0.80, 0.90, n(UV * vec2(90.0, 24.0))) + smoothstep(0.84, 0.90, n(UV * vec2(34.0, 9.0) + 3.0)) * 0.5; y = mix(y, vec3(0.46, 0.29, 0.13), clamp(sar, 0.0, 1.0) * 0.62 + smoothstep(0.024, 0.0, UV.x) * 0.85);
	float fi = n(vec2(UV.x * 6.0, UV.y * 70.0)) * 0.6 + n(vec2(UV.x * 22.0, UV.y * 130.0)) * 0.4;
	vec3 d = mix(vec3(0.90, 0.80, 0.56), vec3(0.985, 0.94, 0.79), smoothstep(0.2, 0.8, fi));
	if (UV.x >= 1.0) { // cabinho: verde na base, palha no meio, corte escuro
		float t = (UV.x - 1.0) / 0.12; y = mix(vec3(0.80, 0.72, 0.24), vec3(0.62, 0.55, 0.25), smoothstep(0.1, 0.7, t)) * (0.88 + 0.16 * fio); y = mix(y, vec3(0.27, 0.18, 0.11), smoothstep(0.86, 0.98, t)); }
	y = pow(y, vec3(1.75)); d = pow(d, vec3(1.5)); // cores escolhidas na tela, levadas para luz linear
	if (FRONT_FACING) { ALBEDO = y; ROUGHNESS = mix(0.32, 0.46, lar); SPECULAR = 0.5; NORMAL = bump(NORMAL, VERTEX, fio * 0.004 - sar * 0.004, 1.0); }
	else { ALBEDO = d; ROUGHNESS = 0.72; SPECULAR = 0.25; NORMAL = bump(NORMAL, VERTEX, fi * 0.022, 1.0); }
	BACKLIGHT = vec3(0.36, 0.26, 0.08);
}
