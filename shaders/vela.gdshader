shader_type spatial;
render_mode cull_disabled;
// A vela do mensageiro dos ventos: o bilhete da manha, pendurado por um furo. A malha (Papelaria.chapa) esta deitada em xz, com o alto da folha em -z.
// O papel ja tomou vento: os cantos de baixo enrolam, ele estufa com a rajada e treme na beirada solta. Com bate e curva em 0, fica parado e nao custa nada a mais.
#include "res://shaders/ruido.gdshaderinc"
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform vec2 tam = vec2(1.5);
uniform float curva = 0.0; // estufado pelo vento, para a frente ou para tras
uniform float bate = 0.0; // 0 a 1: quanto a beirada treme
uniform vec4 pontas = vec4(0.03, 0.05, 0.16, 0.10);
varying vec2 q;
float alt(vec2 p) {
	vec2 m = tam * 0.5; float y = p.y / tam.y + 0.5; float x = p.x / m.x;
	vec4 d = max(vec4(0.0), 1.0 - vec4(length(p + m), length(p - vec2(m.x, -m.y)), length(p - vec2(-m.x, m.y)), length(p - m)) / 0.75);
	return dot(pontas, d * d) + 0.05 * x * x + curva * y * (0.6 + 0.4 * (1.0 - x * x)) + bate * y * y * (0.11 * sin(p.y * 4.2 - TIME * 11.0 + p.x * 1.3) + 0.05 * sin(p.x * 6.0 + TIME * 17.0));
}
void vertex() {
	q = VERTEX.xz; const float D = 0.03; float h0 = alt(q);
	VERTEX.y += h0; NORMAL = normalize(vec3(h0 - alt(q + vec2(D, 0.0)), D, h0 - alt(q + vec2(0.0, D))));
}
void fragment() {
	vec2 u = q - vec2(0.0, -tam.y * 0.5 + 0.13); float r = length(u); // o furo, com o reforco de papel colado em volta
	if (r < 0.032) discard;
	vec3 c = FRONT_FACING ? texture(t, UV).rgb : mix(vec3(0.93, 0.88, 0.76), texture(t, UV).rgb, 0.22); // do outro lado o giz so transparece
	float f = fbm(q * vec2(9.0, 26.0)) * 0.6 + n(q * 46.0) * 0.4; c *= 0.955 + 0.07 * f;
	float an = smoothstep(0.100, 0.092, r); c = mix(c, vec3(0.96, 0.93, 0.86) * (1.0 - 0.18 * smoothstep(0.080, 0.100, r)), an);
	c *= 1.0 - 0.07 * exp(-abs(q.y + 0.02) * 40.0); // veio dobrado ao meio
	c = OUTPUT_IS_SRGB ? c * 0.80 : pow(c, vec3(1.30)) * 0.90;
	ALBEDO = c; ROUGHNESS = 0.94; SPECULAR = 0.2; BACKLIGHT = c * 0.34;
}
