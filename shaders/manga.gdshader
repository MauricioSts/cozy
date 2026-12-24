shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Meia manga. A mesma tinta serve para os cubos e para a casca: COLOR.b = 1 no lado da casca que fica para fora.
// UV = lugar na face cortada, em unidades do jogo; UV2 = (altura dentro da polpa, distancia ate o corte mais perto)
#include "ruido.gdshaderinc"
uniform vec2 meio = vec2(0.72, 1.0);
uniform vec2 riscos_x[3]; // de onde ate onde a faca ja andou em cada risco ao comprido
uniform vec2 riscos_z[3]; // e em cada risco de lado a lado
uniform vec2 passo = vec2(0.36, 0.50); // distancia entre os riscos
uniform float solto = 0.0; // os cubos ja se separaram
uniform float vira = 0.0; // so a casca usa: 0 = tigela, 1 = morro
uniform vec4 forma = vec4(0.62, 0.36, 2.4, 0.0); // fundo da tigela, altura do morro, expoente do contorno, e se esta malha e a casca
uniform float velha = 0.0;
varying vec2 lugar;
varying float fundo;
varying float corte;
varying float fora;
float q_(vec2 p) { vec2 a = pow(abs(p / meio), vec2(forma.z)); return pow(a.x + a.y, 1.0 / forma.z); }
void vertex() {
	lugar = UV; fundo = UV2.x; corte = UV2.y; fora = COLOR.b;
	if (forma.w > 0.5) { // a pele muda de concava para convexa
		float q = min(q_(UV), 1.0), e = 0.012; vec2 d = vec2(min(q_(UV + vec2(e, 0.0)), 1.0) - q, min(q_(UV + vec2(0.0, e)), 1.0) - q) / e;
		float s = sqrt(max(0.0, 1.0 - q * q)), t = forma.x * (1.0 - s), m = forma.y * (1.0 - q * q);
		float dt = forma.x * q / max(s, 0.30), dm = -2.0 * forma.y * q;
		VERTEX.y = mix(t, m, vira) + (fora > 0.5 ? 0.0 : 0.035); vec2 g = d * mix(dt, dm, vira);
		NORMAL = normalize(vec3(-g.x, 1.0, -g.y)) * (fora > 0.5 ? -1.0 : 1.0);
	} else VERTEX.y -= 0.055 * solto * COLOR.r * (1.0 - smoothstep(0.0, 0.09, corte)); // o cubo solto tem a quina de cima arredondada
}
vec3 bump(vec3 nr, vec3 v, float a, float f) { vec3 x = dFdx(v), y = dFdy(v); vec3 r1 = cross(y, nr), r2 = cross(nr, x); float d = dot(x, r1); return normalize(abs(d) * nr - f * sign(d) * (dFdx(a) * r1 + dFdy(a) * r2)); }
float risco(float d, float ao, vec2 k) { return smoothstep(0.022, 0.007, abs(d) + 0.004 * sin(ao * 23.0)) * smoothstep(k.x - 0.02, k.x, ao) * smoothstep(k.y + 0.02, k.y, ao); }
void fragment() {
	// polpa: laranja no miolo, amarela perto da casca, com fibras que correm do cabo para a ponta
	float fi = n(vec2(lugar.x * 34.0, lugar.y * 3.2 + fundo * 2.0)) * 0.6 + n(vec2(lugar.x * 70.0 + 5.0, lugar.y * 6.0)) * 0.4;
	float g = fbm(lugar * 2.2 + 5.0);
	float q = q_(lugar); vec3 c = mix(vec3(0.97, 0.45, 0.02), vec3(1.0, 0.56, 0.05), clamp(g * 0.8 + 0.45 * smoothstep(0.35, 0.95, q) - 0.1, 0.0, 1.0)); c = mix(c, vec3(0.88, 0.32, 0.01), fi * mix(0.46, 0.26, q));
	c = mix(c, vec3(0.96, 0.66, 0.16), smoothstep(0.16, 0.02, fundo) * 0.8); // perto da casca, mais clara
	float alt = 0.0022 * fi, ru = mix(0.36, 0.50, fi);
	if (forma.w < 0.5) {
		float r = 0.0;
		for (int i = 0; i < 3; i++) {
			r = max(r, risco(lugar.x - passo.x * float(i - 1), 0.5 - lugar.y / meio.y * 0.5, riscos_x[i]));
			r = max(r, risco(lugar.y - passo.y * float(i - 1), lugar.x / meio.x * 0.5 + 0.5, riscos_z[i]));
		}
		r *= (1.0 - solto) * COLOR.r; c = mix(c, vec3(0.70, 0.27, 0.01), r * 0.85); alt -= 0.020 * r;
		float b = smoothstep(0.945, 0.965, q + 0.012 * (n(lugar * 9.0) - 0.5)) * smoothstep(0.55, 0.95, COLOR.r); // o fio de casca em volta da face cortada
		c = mix(c, mix(vec3(0.50, 0.55, 0.12), vec3(0.84, 0.24, 0.10), smoothstep(-0.3, 0.7, lugar.y / meio.y + 0.4 * lugar.x)), b * 0.9);
	}
	if (fora > 0.5) { // casca: verde, amarela e vermelha, com pontinhos
		float k = fbm(lugar * 1.3 + 2.0), a = lugar.y / meio.y; vec3 v = mix(vec3(0.36, 0.50, 0.13), vec3(0.90, 0.62, 0.14), smoothstep(-0.5, 0.5, a + 0.9 * (k - 0.5)));
		v = mix(v, vec3(0.80, 0.22, 0.12), smoothstep(0.1, 0.9, a + 1.1 * (k - 0.45) + lugar.x * 0.4));
		v = mix(v, vec3(0.95, 0.84, 0.52), smoothstep(0.10, 0.02, celula(lugar * 11.0).x) * 0.35); c = v; ru = 0.36; alt = 0.0;
	}
	if (OUTPUT_IS_SRGB && fora < 0.5) c = mix(c, vec3(1.0, 0.76, 0.24), 0.45); // o navegador nao clareia as cores como o computador
	c = mix(c, c * vec3(0.78, 0.62, 0.42), velha);
	ALBEDO = pow(c, vec3(OUTPUT_IS_SRGB ? 1.15 : 1.85)); ROUGHNESS = ru; SPECULAR = 0.5;
	NORMAL = bump(NORMAL, VERTEX, alt, 1.0);
	BACKLIGHT = fora > 0.5 ? vec3(0.10, 0.08, 0.02) : vec3(0.42, 0.17, 0.01); RIM = 0.10; RIM_TINT = 0.7;
}
