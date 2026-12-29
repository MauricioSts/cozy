shader_type spatial;
render_mode cull_disabled;
// Guardanapo: dobra por linhas ou veste o relevo do que esta embaixo. Trama com normal e fio.
#include "ruido.gdshaderinc"
uniform vec4 cor : source_color = vec4(0.985, 0.95, 0.88, 1.0);
uniform vec4 cor2 : source_color = vec4(0.90, 0.46, 0.40, 1.0);
uniform sampler2D trama : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int nd = 0;
uniform vec4 dob[4]; // ponto xz, normal xz
uniform vec4 qt = vec4(0.0);
uniform sampler2D relevo : repeat_disable, filter_linear;
uniform float mole = 0.0;
uniform vec4 mapa = vec4(0.0, 0.0, 1.0, 1.0); // centro e meia largura do relevo, no mundo
uniform float espelha = 1.0;
uniform float chao = 0.0;
uniform float aperto = 0.0;
uniform sampler2D vulto : hint_default_black, repeat_disable, filter_linear; // o que vai embrulhado: a altura do pano esticado por cima dele
uniform vec4 lugar = vec4(0.0, 0.0, 1.0, 1.0); // centro e meia largura do vulto, no pano
uniform vec2 alto = vec2(0.0); // escala da altura e onde ele pousa; escala 0 = nada embrulhado
uniform sampler2D umido : hint_default_black, repeat_disable, filter_linear; // onde o pano bebeu agua
uniform float peso = 0.0; // encharcado ele fica pesado: menos prega, mais colado
uniform float seta = 0.0; // 1 = setas de cata-vento de telhado no lugar do xadrez: o guardanapo do dia de vento
float flecha(vec2 p) { // uma seta deitada, da cauda (-x) a ponta (+x), com a beirada macia da tinta no pano
	float d = max(abs(p.y) - 0.032, abs(p.x) - 0.33); d = min(d, max(abs(p.y) - (0.40 - p.x) * 0.55, 0.15 - p.x));
	d = min(d, max(abs(abs(p.y) - (0.075 - (p.x + 0.30) * 0.30)) - 0.024, abs(p.x + 0.29) - 0.075)); d = min(d, abs(length(p + vec2(0.02, 0.0)) - 0.105) - 0.022); return d;
}
vec3 forma(vec2 q, mat4 mo) {
	vec3 p = vec3(q.x, 0.03, q.y); p.y += 0.022 * sin(p.x * 2.1 + p.z) * sin(p.z * 1.7);
	float ar = -1.0; float corre = 0.0; float cam = 0.0; // a camada que ja passou por cima: quanto falta para ela pousar, a distancia ate o vinco e qual e
	for (int k = 0; k < nd; k++) {
		vec3 o = vec3(dob[k].x, 0.0, dob[k].y); vec3 m = vec3(dob[k].z, 0.0, dob[k].w); float x = dot(p - o, m);
		if (x > 0.0 && qt[k] > 0.0) {
			float a = qt[k] * PI; float y = p.y; vec3 b = p - m * x; float g = 0.05 * float(k + 1); float e = clamp(x / 0.12, 0.0, 1.0);
			p = vec3(b.x, 0.0, b.z) + m * (x * cos(a) - y * sin(a)) + vec3(0.0, x * sin(a) + mix(y, g + 0.05 - y, (1.0 - cos(a)) * 0.5 * e), 0.0);
			if (k > 0) { ar = max(ar, x * sin(a)); corre = x; cam = float(k - 1); }
		}
	}
	if (alto.x > 0.0 && ar >= 0.0) { // a dobra desce ate encostar no que esta embrulhado, e fica com o volume dele
		float h = textureLod(vulto, (p.xz - lugar.xy) / lugar.zw * 0.5 + 0.5, 0.0).r * alto.x;
		p.y += max(0.0, h + (alto.y + 0.06 * cam) * smoothstep(0.0, 0.08, h) - ar) * smoothstep(0.0, 0.12, corre);
	}
	if (mole > 0.5) {
		float r = length(q) / 2.3; p.xz *= 1.0 - 0.16 * aperto * (1.0 - r * 0.5);
		float d = fbm(q * 1.5 + 3.0) - 0.5; vec3 w = (mo * vec4(p, 1.0)).xyz; vec2 u = (w.xz - mapa.xy) / mapa.zw; u.y *= espelha;
		float al = textureLod(relevo, u * 0.5 + 0.5, 0.0).r; w.y = chao + al + mix(0.07, 0.045, peso) + mix(0.42, 0.16, peso) * max(0.0, d) * (1.0 - r * 0.4) + 0.10 * aperto * exp(-r * r * 5.0);
		return w;
	}
	return (mo * vec4(p, 1.0)).xyz;
}
void vertex() {
	vec2 q = VERTEX.xz; float e = 0.045; vec3 c = forma(q, MODEL_MATRIX);
	vec3 dx = forma(q + vec2(e, 0.0), MODEL_MATRIX) - forma(q - vec2(e, 0.0), MODEL_MATRIX); vec3 dz = forma(q + vec2(0.0, e), MODEL_MATRIX) - forma(q - vec2(0.0, e), MODEL_MATRIX);
	vec3 nn = normalize(cross(dz, dx)); vec3 tg = normalize(dx); mat3 inv = inverse(mat3(MODEL_MATRIX));
	VERTEX = inv * (c - MODEL_MATRIX[3].xyz); NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * nn); TANGENT = normalize(inv * tg); BINORMAL = normalize(cross(NORMAL, TANGENT));
}
void fragment() {
	vec2 q = UV * 9.0; vec2 f = smoothstep(vec2(0.47), vec2(0.53), abs(fract(q * 0.5) - 0.5) * 2.0); vec3 c = mix(cor.rgb, cor2.rgb, (f.x + f.y) * 0.5);
	if (seta > 0.5) { // todas para o mesmo lado, que e o do vento, cada uma um pouco torta
		vec2 r = UV * vec2(5.0, 9.0); r.x += 0.5 * mod(floor(r.y), 2.0); vec2 i = floor(r); float a = (h(i) - 0.5) * 0.36 - 0.10; vec2 l = (fract(r) - 0.5) * vec2(1.0, 0.5556);
		l = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * l * 1.12; float fd = flecha(l); c = mix(cor.rgb, cor2.rgb, smoothstep(0.012, -0.012, fd) * (0.86 + 0.14 * n(UV * 160.0)));
	}
	float barra = smoothstep(0.485, 0.492, max(abs(UV.x - 0.5), abs(UV.y - 0.5))); c = mix(c, cor.rgb * 0.92, barra);
	c *= 0.93 + 0.12 * n(UV * vec2(240.0, 240.0)); vec3 tn = texture(trama, UV * 7.0).rgb;
	vec2 wb = vec2(n(UV * 26.0), n(UV * 26.0 + 9.0)) - 0.5 + 0.5 * (vec2(n(UV * 90.0), n(UV * 90.0 + 5.0)) - 0.5);
	float u = texture(umido, UV + wb * 0.06).r; float m = smoothstep(0.05, 0.30, u);
	float beira = smoothstep(0.03, 0.09, u) * smoothstep(0.26, 0.12, u); // linha mais escura onde a agua parou de andar
	vec3 molhado = pow(c, vec3(1.7)) * vec3(0.50, 0.52, 0.54); c = mix(c, molhado, m * 0.92) * (1.0 - 0.14 * beira);
	float en = smoothstep(0.55, 1.0, u); // encharcado: a agua aparece por cima da trama
	ALBEDO = c; NORMAL_MAP = tn; NORMAL_MAP_DEPTH = mix(0.9, 0.55, m); ROUGHNESS = mix(0.95, mix(0.58, 0.36, en), m); SPECULAR = mix(0.12, 0.34, m); RIM = mix(0.35, 0.0, m); RIM_TINT = 0.6;
}
