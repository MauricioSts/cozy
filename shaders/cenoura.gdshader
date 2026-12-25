shader_type spatial;
render_mode diffuse_lambert_wrap;
// Cenoura na tabua. A malha ja e a cenoura descascada; a casca e pintada por cima, em cinco faixas, e recua com o descascador.
#include "ruido.gdshaderinc"
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic;
uniform float quanto[5]; // de 0 a 1: quanto de cada faixa ja saiu
uniform float x0 = -2.27;
uniform float x1 = 2.23;
uniform float meio = 0.0; // onde esta peca ficava na cenoura inteira
varying vec3 q;
// 1 = ainda tem casca. borda = perto do fio em que a lamina parou
float casca(vec3 p, out float borda) {
	float t = atan(p.z, p.y) / TAU;
	t += 0.010 * sin(p.x * 2.3 + 1.0) + 0.006 * sin(p.x * 5.1);
	float f = fract(t + 0.1) * 5.0; int k = int(floor(f)) % 5;
	float u = fract(f); // atravessando a faixa
	float v = quanto[k];
	float x = p.x + 0.05 * sin(u * 9.0 + float(k)) - 0.10 * (1.0 - 4.0 * (u - 0.5) * (u - 0.5));
	float d = (k % 2 == 0) ? x - mix(x0 - 0.3, x1 + 0.3, v) : mix(x1 + 0.3, x0 - 0.3, v) - x;
	borda = smoothstep(0.10, 0.0, abs(d)) * step(0.001, v) * step(v, 0.999);
	return smoothstep(-0.02, 0.02, d);
}
// risquinhos finos em volta da raiz: cada um comeca e acaba em ponta
float risco(float x, float t, float k, float s) {
	float a = x * k + 0.22 * sin(t * 1.3 + s * 5.0) + 0.10 * sin(t * 3.1 + x * 2.0), i = floor(a), m = 0.0;
	for (int j = -1; j <= 1; j++) {
		float c = i + float(j), r0 = h(vec2(c, s)), r1 = h(vec2(c + 3.7, s + 1.9)), r2 = h(vec2(c + 8.1, s + 4.4));
		float dt = abs(mod(t - r0 * TAU + PI, TAU) - PI) / mix(0.30, 1.25, r1), w = mix(0.06, 0.15, r2) * sqrt(max(0.0, 1.0 - dt * dt));
		m = max(m, smoothstep(w, w * 0.25, abs(a - c - mix(0.2, 0.8, r1))) * step(dt, 0.999));
	}
	return m;
}
void vertex() { q = VERTEX + vec3(meio, 0.0, 0.0); float b; VERTEX += NORMAL * 0.020 * casca(q, b); }
void fragment() {
	vec3 c = texture(t_cor, UV).rgb; vec3 o = texture(t_orm, UV).rgb;
	float bo; float ca = casca(q, bo);
	float t = atan(q.z, q.y);
	float verde = smoothstep(0.02, 0.12, c.g - c.r * 0.78); ca *= 1.0 - verde; // os talinhos nao tem casca
	vec2 e = vec2(q.x * 2.1, t * 1.7) + 0.5 * vec2(n(vec2(q.x * 3.0, t * 2.0)), n(vec2(q.x * 2.0 + 9.0, t * 3.0))); float g = fbm(e + 3.0), fino = fbm(vec2(q.x * 26.0, t * 5.0));
	float anel = max(risco(q.x, t, 5.5, 1.0), 0.75 * risco(q.x + 0.31, t + 1.7, 9.0, 2.0)); // risquinhos em volta
	vec3 terra = mix(vec3(0.80, 0.39, 0.12), vec3(0.64, 0.30, 0.10), smoothstep(0.30, 0.75, g)); terra *= 0.90 + 0.16 * fino;
	terra = mix(terra, vec3(0.34, 0.17, 0.07), anel * 0.72); terra = mix(terra, vec3(0.48, 0.29, 0.13), smoothstep(-1.55, -2.25, q.x) * 0.55);
	terra = pow(terra, vec3(OUTPUT_IS_SRGB ? 0.72 : 1.65));
	vec3 polpa = mix(c, c * vec3(1.06, 1.03, 0.86), 0.6);
	c = mix(polpa, terra, ca); c = mix(c, polpa * 0.62, bo * (1.0 - ca) * 0.55);
	ALBEDO = c; ROUGHNESS = mix(min(o.g, 0.34), 0.80, ca); SPECULAR = mix(0.5, 0.25, ca);
	vec3 nm = texture(t_normal, UV).rgb; nm.xy += (vec2(anel, 0.0) - 0.0) * 0.10 * ca; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 1.0;
	AO = o.r; AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = vec3(0.30, 0.10, 0.01) * (1.0 - 0.6 * ca); RIM = 0.16; RIM_TINT = 0.8;
}
