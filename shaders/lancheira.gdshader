shader_type spatial;
// Plastico da lancheira: cor escolhida pelo jogador + sujeira, espuma e agua por mascara.
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : filter_linear_mipmap;
uniform sampler2D t_tinta : filter_linear_mipmap; // r = luz, g = onde pinta
uniform sampler2D mascara : filter_linear, hint_default_black; // r sujo, g espuma, b agua
uniform vec4 pintura : source_color = vec4(0.31, 0.65, 0.6, 1.0);
uniform vec2 meio = vec2(4.0, 3.0);
uniform vec2 centro = vec2(0.0);
uniform float brilho = -1.0;
uniform float so_dentro = 0.0; // tampa: so a face de dentro suja
varying vec3 lp;
varying float ny;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
vec2 celula(vec2 p) { vec2 i = floor(p), f = fract(p); float d = 9.0, q = 0.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 o = vec2(h(i + g), h(i + g + 7.3)); float r = length(g + o - f) - 0.25 * h(i + g + 3.1); if (r < d) { d = r; q = h(i + g + 1.7); } } return vec2(d, q); }
void vertex() { lp = VERTEX; ny = NORMAL.y; }
void fragment() {
	vec3 c = texture(t_cor, UV).rgb; vec4 t = texture(t_tinta, UV); vec3 orm = texture(t_orm, UV).rgb;
	c = mix(c, pintura.rgb * t.r * 2.0, t.g);
	vec2 u = (lp.xz - centro) / meio * 0.5 + 0.5; vec3 m = texture(mascara, u).rgb * mix(1.0, smoothstep(0.1, -0.3, ny), so_dentro);
	float ru = orm.g; vec3 nm = texture(t_normal, UV).rgb;
	float gr = n(lp.xz * 2.3 + lp.y) * 0.6 + n(lp.xz * 7.0) * 0.4;
	float s = smoothstep(0.32, 0.62, m.r * (0.45 + 0.75 * gr));
	float mg = step(0.80, n(lp.xz * 13.0)) * smoothstep(0.3, 0.6, m.r);
	c = mix(c, mix(vec3(0.93, 0.89, 0.78), vec3(0.86, 0.72, 0.50), n(lp.xz * 1.1)), s * 0.85); c = mix(c, vec3(0.72, 0.50, 0.26), mg * 0.8); ru = mix(ru, 0.85, max(s, mg));
	vec2 b1 = celula(lp.xz * 5.5 + vec2(lp.y * 3.0)); vec2 b2 = celula(lp.xz * 13.0 + 3.0);
	float e = smoothstep(0.25, 0.6, m.g * (0.6 + 0.6 * n(lp.xz * 3.0))); float bol = min(smoothstep(0.0, 0.30, b1.x), smoothstep(0.0, 0.25, b2.x) + 0.25);
	c = mix(c, mix(vec3(0.80, 0.90, 0.93), vec3(1.0), bol), e * 0.93); ru = mix(ru, 0.22, e);
	float a = smoothstep(0.35, 0.75, m.b); vec2 gt = celula(lp.xz * 4.2 + 9.0); float gota = a * (1.0 - smoothstep(0.13, 0.20, gt.x)) * step(0.30, gt.y);
	ru = mix(ru, 0.12, a * 0.75); c = mix(c, c * 0.72 + 0.24 * smoothstep(0.20, 0.0, gt.x), gota); ru = mix(ru, 0.03, gota);
	float bx = smoothstep(0.16, 0.0, abs((lp.x + lp.z * 0.5) / 5.0 - brilho));
	ALBEDO = c; ROUGHNESS = ru; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 0.8; AO = mix(1.0, orm.r, 0.5); SPECULAR = 0.5; EMISSION = vec3(1.0, 0.97, 0.88) * bx * 0.35;
}
