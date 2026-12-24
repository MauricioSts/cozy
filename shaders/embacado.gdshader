shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Vidro embacado: um veu de gotinhas, mais grosso embaixo e nos cantos. O dedo (R) abre um risco limpo, com agua juntando na beirada.
#include "ruido.gdshaderinc"
uniform sampler2D dedo : filter_linear, repeat_disable;
uniform float forca : hint_range(0.0, 1.0) = 1.0;
uniform vec3 cor : source_color = vec3(0.86, 0.91, 0.95);
void fragment() {
	vec2 p = UV * vec2(16.4, 10.0);
	float r = texture(dedo, UV).r;
	vec2 e = vec2(1.0 / 512.0, 1.0 / 312.0) * 1.6;
	float volta = 0.25 * (texture(dedo, UV + vec2(e.x, 0.0)).r + texture(dedo, UV - vec2(e.x, 0.0)).r + texture(dedo, UV + vec2(0.0, e.y)).r + texture(dedo, UV - vec2(0.0, e.y)).r);
	float beira = clamp(abs(r - volta) * 3.0 + (volta - r) * 1.5, 0.0, 1.0);
	// pingos que escorrem de onde o dedo passou
	float col = floor(p.x * 5.0); float s = h(vec2(col, 3.7)); float acima = 0.0;
	for (int i = 1; i <= 6; i++) { float k = float(i) * 0.030 * (0.4 + s); acima = max(acima, texture(dedo, vec2((col + 0.5) / 5.0 / 16.4, UV.y - k)).r * (1.0 - float(i) / 7.0)); }
	float fio = acima * smoothstep(0.16, 0.05, abs(fract(p.x * 5.0) - 0.5 - 0.10 * sin(p.y * 7.0 + s * 9.0))) * step(0.70, s) * (1.0 - r);
	float veu = 0.62 + 0.20 * fbm(p * 0.7) + 0.16 * smoothstep(0.35, 1.0, UV.y) + 0.10 * smoothstep(0.35, 0.5, abs(UV.x - 0.5));
	vec2 c = celula(p * 9.0); float grao = smoothstep(0.20, 0.0, c.x) * step(0.5, c.y);
	float some = smoothstep(0.0, 1.0, forca * 1.35 - 0.35 * (1.0 - fbm(p * 0.45 + 3.0))); // ao secar, abre primeiro em manchas
	float a = clamp(veu + 0.10 * grao, 0.0, 0.94) * some;
	float t = smoothstep(0.15, 0.85, r); // onde o dedo passou o vidro esta limpo e molhado: mais escuro que o veu, mesmo com nevoa la fora
	a = mix(a * (1.0 - 0.6 * fio), 0.42 * some, t);
	vec3 q = mix(cor * (1.0 + 0.05 * grao), cor * cor * vec3(0.30, 0.42, 0.50), t);
	q = mix(q, vec3(1.0), beira * 0.35); a = mix(a, min(1.0, a + 0.10), beira * some);
	ALBEDO = q; ALPHA = clamp(a, 0.0, 1.0);
}
