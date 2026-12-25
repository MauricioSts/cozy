shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A lente da lupa. O rotulo e lido direto da textura dele, em volta do ponto que fica atras do meio da lente; o resto da cozinha vem da tela.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D rotulo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform mat4 para_rotulo; // do mundo para a folha: ela fica no plano y = 0
uniform mat4 do_rotulo;
uniform vec2 tam = vec2(1.22, 0.86);
uniform float aumento = 4.0;
uniform float tem = 0.0; // ha um rotulo para ler?
varying vec3 w;
varying vec3 c;
varying vec2 r;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; c = MODEL_MATRIX[3].xyz; r = VERTEX.xz; }
vec2 no_plano(vec3 olho, vec3 p) { float d = olho.y - p.y; return olho.xz + (p.xz - olho.xz) * olho.y / (abs(d) < 0.0001 ? 0.0001 : d); }
void fragment() {
	float b = length(r); // 0 no meio, 1 no aro
	float borda = smoothstep(0.80, 1.0, b);
	vec4 z = PROJECTION_MATRIX * VIEW_MATRIX * vec4(c, 1.0); vec2 mt = z.xy / z.w * 0.5 + 0.5;
	vec2 na_tela = mt + (SCREEN_UV - mt) / 1.7; float folha = 0.0, le = 0.0; vec3 texto = vec3(0.0);
	if (tem > 0.5) {
		vec3 olho = (para_rotulo * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz, meio = (para_rotulo * vec4(c, 1.0)).xyz;
		vec2 a = no_plano(olho, (para_rotulo * vec4(w, 1.0)).xyz), m = no_plano(olho, meio);
		le = step(0.0, meio.y) * smoothstep(0.55, 0.15, max(abs(m.x) - tam.x * 0.5, abs(m.y) - tam.y * 0.5)); // so quando a lente esta mesmo diante da folha
		vec2 p = m + (a - m) / aumento * (1.0 + 0.55 * b * b * b); // na beirada a imagem se estica, como em vidro de verdade
		vec2 uv = p / tam + 0.5; vec2 q = smoothstep(vec2(0.0), vec2(0.004), uv) * smoothstep(vec2(1.0), vec2(0.996), uv); folha = q.x * q.y * le;
		texto = textureLod(rotulo, uv, 0.0).rgb;
		vec4 y = PROJECTION_MATRIX * VIEW_MATRIX * do_rotulo * vec4(p.x, 0.0, p.y, 1.0); na_tela = mix(na_tela, y.xy / y.w * 0.5 + 0.5, le);
	}
	vec3 fundo = textureLod(tela, clamp(na_tela, vec2(0.002), vec2(0.998)), 0.0).rgb;
	if (OUTPUT_IS_SRGB) fundo *= 1.25; // medido: no navegador a tela volta um quinto mais escura do que foi lida
	texto = OUTPUT_IS_SRGB ? texto * 0.80 : pow(texto, vec3(1.30)) * 0.90; // o mesmo tom que a folha tem fora da lente
	ALBEDO = texto * folha * (1.0 - 0.45 * borda);
	EMISSION = fundo * (1.0 - folha) * (1.0 - 0.45 * borda) + texto * folha * 0.10;
	vec3 nr = normalize((VIEW_MATRIX * do_rotulo * vec4(0.0, 1.0, 0.0, 0.0)).xyz); // a letra recebe a luz que a folha recebe
	NORMAL = normalize(mix(NORMAL, nr, le));
	ROUGHNESS = 0.9; SPECULAR = 0.1;
}
