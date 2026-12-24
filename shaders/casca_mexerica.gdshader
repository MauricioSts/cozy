shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Casca da mexerica: poros e cera por fora, branco esponjoso por dentro. COLOR.r = lado de dentro; UV = (do fundo ao topo, volta)
#include "ruido.gdshaderinc"
vec3 bump(vec3 nr, vec3 v, float a, float f) { vec3 x = dFdx(v), y = dFdy(v); vec3 r1 = cross(y, nr), r2 = cross(nr, x); float d = dot(x, r1); return normalize(abs(d) * nr - f * sign(d) * (dFdx(a) * r1 + dFdy(a) * r2)); }
void fragment() {
	vec2 p = vec2(UV.x * 30.0, UV.y * 60.0 * max(0.35, sin(UV.x * 3.1416))); // o poro nao estica perto das pontas
	float poro = smoothstep(0.05, 0.42, celula(p).x);
	float lar = fbm(UV * vec2(5.0, 9.0));
	vec3 y = mix(vec3(0.93, 0.44, 0.07), vec3(0.985, 0.60, 0.13), lar);
	y = mix(y, vec3(0.72, 0.66, 0.20), smoothstep(0.90, 1.0, UV.x) * 0.55); // esverdeada em volta do cabinho
	y *= 0.90 + 0.12 * poro;
	float fi = n(vec2(UV.x * 26.0, UV.y * 44.0)) * 0.6 + n(vec2(UV.x * 60.0, UV.y * 120.0)) * 0.4;
	float veia = smoothstep(0.62, 0.78, n(vec2(UV.x * 5.0, UV.y * 62.0)));
	vec3 d = mix(vec3(0.945, 0.83, 0.62), vec3(0.985, 0.945, 0.85), smoothstep(0.15, 0.8, fi) * 0.7 + veia * 0.3);
	float k = smoothstep(0.35, 0.65, COLOR.r);
	vec3 c = pow(mix(y, d, k), vec3(mix(1.75, 1.45, k))); // cores escolhidas na tela, levadas para luz linear
	ALBEDO = c; ROUGHNESS = mix(mix(0.34, 0.50, lar), 0.85, k); SPECULAR = mix(0.5, 0.2, k);
	NORMAL = bump(NORMAL, VERTEX, mix(poro * 0.007, fi * 0.020 + veia * 0.012, k), 1.0);
	BACKLIGHT = vec3(0.42, 0.20, 0.05);
}
