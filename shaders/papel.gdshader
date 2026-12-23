shader_type spatial;
render_mode cull_disabled;
// Folha de papel: nunca plana, com os cantos um pouco soltos, fibra e marca de dobra. A malha (Papelaria.chapa) ja vem com cantos redondos.
#include "res://shaders/ruido.gdshaderinc"
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform vec3 cor : source_color = vec3(1.0);
uniform vec2 tam = vec2(5.0);
uniform vec4 pontas = vec4(0.05, 0.12, 0.10, 0.07); // quanto levanta cada canto: esquerda e direita de cima, esquerda e direita de baixo
uniform float raio = 2.0; // ate onde a curva do canto entra na folha
uniform float onda = 0.02;
uniform float vinco = 0.0; // dobrada em quatro
uniform float brilho = 0.0;
uniform vec4 area = vec4(0.0); // no desenho dela, onde esta a lancheira (canto e canto, em UV): ganha a cor que o jogador escolheu
uniform vec3 area_cor : source_color = vec3(0.18, 0.56, 0.52);
varying vec2 q;
float alt(vec2 p) {
	vec2 m = tam * 0.5;
	vec4 d = max(vec4(0.0), 1.0 - vec4(length(p + m), length(p - vec2(m.x, -m.y)), length(p - vec2(-m.x, m.y)), length(p - m)) / raio);
	float h = dot(pontas, d * d) + onda * (0.5 + 0.5 * sin(p.x * 1.7 + 0.8) * cos(p.y * 1.3 - 0.4));
	return h + vinco * (exp(-abs(p.x) * 5.0) + exp(-abs(p.y) * 5.0));
}
void vertex() {
	q = VERTEX.xz;
	const float D = 0.04;
	float h = alt(q);
	VERTEX.y += h;
	NORMAL = normalize(vec3(h - alt(q + vec2(D, 0.0)), D, h - alt(q + vec2(0.0, D))));
}
void fragment() {
	vec3 c = texture(t, UV).rgb * cor;
	if (area.z > 0.0) {
		vec2 z = step(area.xy, UV) * step(UV, area.zw);
		c = mix(c, area_cor * clamp(dot(c, vec3(0.3, 0.6, 0.1)) / (OUTPUT_IS_SRGB ? 0.46 : 0.185), 0.45, 1.2), z.x * z.y * smoothstep(0.02, 0.10, c.g - c.r));
	}
	float f = fbm(q * vec2(9.0, 26.0)) * 0.6 + n(q * 46.0) * 0.4;
	c *= 0.955 + 0.07 * f;
	if (vinco > 0.0) c *= 1.0 - 0.10 * max(exp(-abs(q.x) * 34.0), exp(-abs(q.y) * 34.0));
	// o tom do computador (AgX) lava as cores claras: o papel continua claro e o desenho volta a ter cor
	c = OUTPUT_IS_SRGB ? c * 0.80 : pow(c, vec3(1.30)) * 0.90;
	ALBEDO = c;
	EMISSION = c * brilho;
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
	BACKLIGHT = c * 0.18;
}
