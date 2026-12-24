shader_type spatial;
render_mode diffuse_lambert_wrap;
// Meio ovo cozido. frio: encostou no pinguim de gelo, se embaca e brilha. suor: ficou longe dele; o calor junta gotinhas na clara.
#include "ruido.gdshaderinc"
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic;
uniform float frio : hint_range(0.0, 1.0) = 0.0;
uniform float suor : hint_range(0.0, 1.0) = 0.0;
varying vec3 q;
void vertex() { q = VERTEX; }
void fragment() {
	vec3 c = texture(t_cor, UV).rgb;
	vec3 o = texture(t_orm, UV).rgb;
	float gema = smoothstep(0.10, 0.45, c.r - c.b);
	// geada: entra pela beirada, em veu e cristais
	float beira = length(vec2(q.x / 0.56, (q.z - 0.02) / 0.81));
	float veu = smoothstep(0.35, 1.05, beira + 0.55 * (n(q.xz * 3.2) - 0.5) + 0.20 * (n(q.xz * 9.0) - 0.5)) * frio;
	vec2 e = celula(q.xz * 11.0 + q.y * 7.0); float cristal = smoothstep(0.30, 0.05, e.x) * step(0.35, e.y) * veu;
	c = mix(c, vec3(0.80, 0.90, 1.0), veu * 0.42 + cristal * 0.35);
	// suor: gotas de tres tamanhos, cada uma no seu tempo; as maiores escorregam um pouco
	float g = 0.0; vec2 dir = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		float k = 5.5 + 4.5 * float(i); vec2 p = q.xz * k + vec2(3.7, 1.9) * float(i) + q.y * 1.7;
		vec2 id = floor(p); vec2 r = vec2(h(id), h(id + 7.3)); vec2 d = fract(p) - (0.28 + 0.44 * r);
		float nasce = smoothstep(r.x * 0.75, r.x * 0.75 + 0.25, suor); float raio = (0.13 + 0.16 * r.y) * nasce * step(0.42, h(id + 2.1));
		float a = 1.0 - smoothstep(raio * 0.82, raio + 0.001, length(d)); if (a > g) { g = a; dir = d / max(raio, 0.02); }
	}
	c = mix(c, c * vec3(0.97, 0.90, 0.74), suor * 0.55); c *= 1.0 - 0.10 * g;
	ALBEDO = c;
	ROUGHNESS = mix(mix(mix(o.g, 0.62, veu), 0.24, suor * 0.7), 0.04, g); SPECULAR = mix(0.45, 0.7, max(g, cristal));
	vec3 nm = texture(t_normal, UV).rgb; nm.xy = mix(nm.xy, 0.5 + 0.34 * dir, g * step(0.01, g)); NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 1.0;
	AO = o.r; AO_LIGHT_AFFECT = 0.35;
	BACKLIGHT = mix(vec3(0.24, 0.21, 0.16), vec3(0.40, 0.20, 0.02), gema) * (1.0 - 0.4 * veu); RIM = 0.10 + 0.25 * veu; RIM_TINT = 0.6;
}
