shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_never, shadows_disabled;
// Agua parada num vao (compartimento, pote, tampa) ou na cuba: enche, ondula onde o jato bate, continua na
// horizontal quando a peca inclina, leva a espuma boiando e faz redemoinho no ralo.
#include "ruido.gdshaderinc"
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D mascara : hint_default_black, repeat_disable, filter_linear; // g = espuma da peca
uniform vec4 mapa = vec4(0.0, 0.0, 1.0, 1.0); // centro e meia largura da mascara
uniform vec2 centro = vec2(0.0); // do vao, nos eixos da peca
uniform float lado = 1.0;
uniform vec2 escala = vec2(1.0);
uniform float sup = 0.0; // altura da agua no meio
uniform float fundo = 0.0;
uniform vec2 incl = vec2(0.0);
uniform vec2 bate = vec2(0.0);
uniform float forca = 0.0;
uniform float agita = 0.0;
uniform vec4 tinta : source_color = vec4(0.78, 0.95, 0.97, 1.0);
uniform float cuba = 0.0;
uniform vec4 furo = vec4(0.0); // o que esta de pe dentro da cuba: centro e meia largura
uniform float canto = 0.0;
uniform vec2 ralo = vec2(4.53, 2.35);
uniform float suga = 0.0;
uniform float sabao = 0.0; // espuma solta na cuba
varying vec2 q;
float onda(vec2 p) {
	float r = length(p - bate);
	float a = forca * (0.042 * sin(r * 21.0 - TIME * 19.0) * exp(-r * 1.25) - 0.07 * exp(-r * r * 16.0));
	a += (0.012 + 0.045 * agita) * (n(p * 2.4 + vec2(TIME * 0.9, TIME * 0.6)) + n(p * 4.3 - vec2(TIME * 1.2, TIME * -0.7)) - 1.0);
	if (cuba > 0.5) {
		vec2 d = p - ralo; float k = length(d);
		a -= suga * (0.20 * exp(-k * k * 2.6) + 0.018 * sin(atan(d.y, d.x) * 2.0 + 7.0 / (k + 0.25) + TIME * 8.0) * exp(-k * 0.9));
	}
	return a;
}
void vertex() {
	q = VERTEX.xz * escala;
	VERTEX = vec3(q.x, sup + dot(incl, q) + onda(q), q.y);
}
void fragment() {
	float e = 0.03; float o = onda(q);
	vec2 g = vec2(onda(q + vec2(e, 0.0)) - o, onda(q + vec2(0.0, e)) - o) / e;
	float prof = max(0.0, sup + dot(incl, q) + o - fundo);
	float sd = 9.0;
	if (cuba > 0.5) { // a peca dentro da cuba fica seca por dentro e a agua encosta em volta
		vec2 k = abs(q - furo.xy) - furo.zw + canto; sd = length(max(k, 0.0)) + min(max(k.x, k.y), 0.0) - canto;
		if (sd < 0.0) discard;
		g += normalize(q - furo.xy + 1e-3) * 0.30 * sin(sd * 24.0 - TIME * 6.0) * exp(-sd * 5.0);
	}
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
	vec3 calma = normalize((mv * vec4(-incl.x, 1.0, -incl.y, 0.0)).xyz);
	vec3 nn = normalize((mv * vec4(-incl.x - g.x, 1.0, -incl.y - g.y, 0.0)).xyz);
	if (!FRONT_FACING) nn = nn;
	vec2 torce = (nn.xy - calma.xy) * vec2(-0.055, 0.055) * min(1.0, prof * 2.5 + 0.15);
	vec3 baixo = textureLod(tela, SCREEN_UV + torce, min(2.0, prof * 0.8)).rgb;
	// espuma boiando: ep = espessura, 0 na beirada de uma bolha so
	float ep = 0.0; float sm_ = 0.0; vec2 fp = q + g * 0.05; vec4 b1 = vec4(0.0); vec4 b2 = vec4(0.0);
	if (cuba > 0.5) {
		if (sabao > 0.02) {
			vec2 d = q - ralo; float k = length(d); float gi = suga * 1.6 / (k + 0.7) + TIME * 0.05; mat2 ro = mat2(vec2(cos(gi), sin(gi)), vec2(-sin(gi), cos(gi))); fp = ro * d + vec2(TIME * 0.05);
			float beira = 0.30 * exp(-sd * 2.2) + 0.12 * smoothstep(3.2, 4.0, max(abs(q.x) * 0.72, abs(q.y))); float li = 0.86 - sabao * 0.62;
			sm_ = smoothstep(li - 0.10, li + 0.10, fbm((fp + ro * vec2(0.20, 0.16)) * 0.75) + beira - 0.10);
			b1 = bolha(fp * 2.6); b2 = bolha(fp * 6.4 + 4.0);
			ep = fbm(fp * 0.75) + beira - 0.24 * max(0.0, b1.z) - 0.16 * max(0.0, b2.z) - li;
		}
	} else {
		vec2 u = (centro + q * vec2(1.0, lado) - mapa.xy) / mapa.zw * 0.5 + 0.5; u += (vec2(n(q * 1.6 + TIME * 0.35), n(q * 1.6 - TIME * 0.3 + 9.0)) - 0.5) * 0.035;
		fp = q + vec2(TIME * 0.03, 0.0); float mk = texture(mascara, u).g;
		if (mk > 0.05) { b1 = bolha(fp * 2.6); b2 = bolha(fp * 6.4 + 4.0); ep = mk * (0.80 + 0.6 * fbm(q * 2.4 + TIME * 0.12)) - 0.26 * max(0.0, b1.z) - 0.10 * max(0.0, b2.z) - 0.36; sm_ = smoothstep(0.1, 0.5, mk); }
	}
	float esp = smoothstep(0.0, 0.035, ep); float grossa = smoothstep(0.0, 0.26, ep);
	// rede de luz no fundo, mais fraca sobre peca clara; a espuma faz sombra nela
	float clara = dot(baixo, vec3(0.30, 0.59, 0.11));
	if (esp * grossa < 0.98) { float lz = rede(q * 0.95 + g * 0.16, TIME * 1.3); float bl = (OUTPUT_IS_SRGB ? 0.36 : 1.0) * mix(0.70, 1.0, cuba) * (1.0 - 0.6 * (OUTPUT_IS_SRGB ? smoothstep(0.45, 0.90, clara) : smoothstep(0.30, 1.20, clara))); baixo *= 1.0 + bl * (0.95 * exp(-lz * 8.5) + 0.22 * exp(-lz * 2.2) - 0.10) * smoothstep(0.02, 0.25, prof) * (1.0 - 0.8 * sm_); }
	baixo *= 1.0 - 0.26 * sm_ * smoothstep(0.05, 0.4, prof);
	float v = clamp(dot(nn, VIEW), 0.0, 1.0); float f = pow(1.0 - v, 4.0);
	float fu = clamp(prof * 0.8, 0.0, 0.85); vec3 lava = baixo * tinta.rgb;
	vec3 azul = vec3(0.28, 0.52, 0.58) * 0.17;
	if (OUTPUT_IS_SRGB) { float cl = smoothstep(0.30, 0.95, clara); lava = mix(lava, mix(baixo, vec3(clara), 0.50) * vec3(0.99, 0.94, 0.99), cl); azul = mix(vec3(0.073, 0.135, 0.151), vec3(0.080, 0.078, 0.105), cl); } // no Compatibility o creme ja vem amarelo: so o azul da agua o deixaria verde
	vec3 agua = mix(baixo, lava, fu) + azul * min(prof, 1.0);
	vec3 cor = vec3(0.0); float ru = 0.03; vec3 em = agua * (1.0 - 0.55 * f);
	if (esp > 0.01) { // no miolo e branca e fofa; na beirada cada bolha e um anel que deixa ver a agua
		vec2 v1 = b1.xy * smoothstep(0.80, 0.0, b1.z) * 0.95; vec2 v2 = b2.xy * smoothstep(0.80, 0.0, b2.z) * 0.60;
		float oc = smoothstep(0.62, 0.02, b1.z) * 0.65 + smoothstep(0.60, 0.05, b2.z) * 0.35; float anel = smoothstep(0.22, 0.44, b2.z);
		vec3 br = mix(vec3(0.60, 0.72, 0.80), vec3(0.93, 0.95, 0.96), oc) * mix(0.90, 1.0, grossa); br *= 1.0 + 0.05 * cos(6.283 * (b2.w + oc * 0.8) + vec3(0.0, 2.1, 4.2)) * (1.0 - grossa);
		float op = esp * mix(0.42 + 0.40 * anel, 0.98, grossa);
		cor = br * op; em = mix(em, br * 0.09, op); ru = mix(ru, 0.30, op);
		nn = normalize(mix(nn, normalize((mv * vec4(-incl.x - v1.x - v2.x, 1.0, -incl.y - v1.y - v2.y, 0.0)).xyz), esp));
	}
	// menisco: linha clara onde a agua encosta
	vec2 bo = escala - abs(q); float mb = cuba > 0.5 ? min(sd, 9.0) : min(bo.x, bo.y) - 0.05;
	em += vec3(0.16, 0.19, 0.20) * smoothstep(0.09, 0.015, abs(mb)) * (1.0 - esp);
	NORMAL = nn; ALBEDO = cor; EMISSION = em; ROUGHNESS = ru; SPECULAR = 0.65;
	ALPHA = smoothstep(0.0, 0.035, prof);
}
