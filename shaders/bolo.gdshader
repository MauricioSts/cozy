shader_type spatial;
render_mode diffuse_lambert_wrap;
// Bolo de fuba: casca dourada por fora, miolo granulado onde a faca passou, e o acucar que caiu pelos furos do molde. q = lugar no bolo inteiro.
#include "ruido.gdshaderinc"
#include "bandeirinhas.gdshaderinc"
uniform sampler2D t_cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // metade de cima = casca, metade de baixo = miolo
uniform sampler2D t_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D acucar : repeat_disable, filter_linear;
uniform vec2 meio = vec2(0.0);
uniform float na_forma = 0.0; // de cabeca para cima na forma: cresceu no meio e rachou
uniform float molde = 1.0; // 0 = nenhum furo: neva em tudo
varying vec3 q; varying vec3 no; varying float corte;
void vertex() {
	q = VERTEX + vec3(meio.x, 0.0, meio.y); no = NORMAL; corte = COLOR.r;
	if (na_forma > 0.5) { vec2 u = q.xz / 1.8; float d = (1.0 - u.x * u.x) * (1.0 - u.y * u.y); VERTEX.y += step(0.3, VERTEX.y) * (0.10 * d + 0.05 * (fbm(q.xz * 1.6) - 0.5) * d); }
	else VERTEX += NORMAL * (0.016 * (n(q.xz * 5.0 + q.y * 7.0) - 0.5)) * (1.0 - corte);
}
void fragment() {
	vec2 u; vec3 t, b; vec3 a = abs(no); vec3 np = no;
	if (a.y > 0.55) { u = vec2(q.x, q.z) / 4.0; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, -1.0); }
	else if (a.z > a.x) { u = vec2(q.x, -q.y) / 4.0 + vec2(0.0, 0.37 + 0.11 * floor(q.z * 3.0 + 0.5)); t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0); }
	else { u = vec2(q.z, -q.y) / 4.0 + vec2(0.43, 0.13 + 0.17 * floor(q.x * 3.0 + 0.5)); t = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); }
	float miolo = step(0.5, corte);
	vec2 w = vec2(u.x, (fract(u.y) * 0.96 + 0.02 + miolo) * 0.5); // cada metade da imagem e uma pele
	vec2 dx = dFdx(u) * vec2(1.0, 0.5), dy = dFdy(u) * vec2(1.0, 0.5);
	vec3 c = textureGrad(t_cor, w, dx, dy).rgb; vec3 o = textureGrad(t_orm, w, dx, dy).rgb; vec2 nm = textureGrad(t_normal, w, dx, dy).xy * 2.0 - 1.0;
	float beira = miolo * smoothstep(0.075, 0.0, min(min(q.y, 0.80 - q.y), min(1.8 - abs(q.x), 1.8 - abs(q.z)))); // a casca, vista de lado
	vec3 dourado = OUTPUT_IS_SRGB ? vec3(0.78, 0.50, 0.20) : vec3(0.52, 0.20, 0.035);
	c = mix(c, dourado, beira * 0.80);
	float alto = (1.0 - miolo) * smoothstep(0.80, 0.30, q.y) * step(a.y, 0.6);
	c *= 1.0 - 0.16 * alto;
	float forca = mix(0.85, 1.25, miolo);
	float s = 0.0;
	if (na_forma > 0.5) { // rachou onde cresceu
		float r = abs(fbm(q.xz * 1.15 + 4.0) - 0.47) + 0.10 * length(q.xz) / 1.8; float f = smoothstep(0.05, 0.012, r) * step(0.5, no.y);
		c = mix(c * 0.92, OUTPUT_IS_SRGB ? vec3(0.93, 0.76, 0.40) : vec3(0.84, 0.52, 0.13), f * 0.8);
	} else if (miolo < 0.5) {
		float m = texture(acucar, q.xz / 4.2 + 0.5).r; float d = bandeirinha(q.xz) + 0.018 * (n(q.xz * 34.0) - 0.5);
		float furo = mix(1.0, smoothstep(-0.006, 0.010, d), molde);
		float g = 0.55 * n(q.xz * 60.0) + 0.45 * n(q.xz * 23.0);
		s = furo * smoothstep(0.15 + 0.5 * g, 0.42 + 0.5 * g, m) * smoothstep(0.35, 0.8, no.y);
		c = mix(c, OUTPUT_IS_SRGB ? vec3(0.97, 0.95, 0.92) : vec3(0.92, 0.89, 0.83), s * 0.95);
		vec2 e = vec2(0.02, 0.0); vec2 inc = vec2(bandeirinha(q.xz + e.xy) - bandeirinha(q.xz - e.xy), bandeirinha(q.xz + e.yx) - bandeirinha(q.xz - e.yx)) / 0.04;
		np += vec3(-inc.x, 0.0, -inc.y) * furo * smoothstep(0.045, 0.0, d) * 0.7 * step(0.2, m) + vec3(n(q.xz * 48.0) - 0.5, 0.0, n(q.xz * 48.0 + 9.0) - 0.5) * 0.35 * s;
	}
	vec3 nn = normalize(np + (t * nm.x + b * nm.y) * forca * (1.0 - 0.7 * s));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = c; ROUGHNESS = mix(o.g, 0.95, s); SPECULAR = mix(0.32, 0.18, s);
	AO = mix(1.0, o.r, 0.85 * (1.0 - s)); AO_LIGHT_AFFECT = 0.35;
	BACKLIGHT = mix(mix(vec3(0.10, 0.06, 0.01), vec3(0.30, 0.20, 0.05), miolo), vec3(0.14, 0.13, 0.12), s);
}
