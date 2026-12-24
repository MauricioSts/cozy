shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Casca do ovo. Trinca em cacos onde bate e onde rola; depois sai em placas, sempre por inteiro de caco.
#include "ruido.gdshaderinc"
uniform vec2 meio = vec2(0.61, 0.87); // raio e meio comprimento
uniform float racha[12]; // quanto ja trincou, em volta do eixo
uniform vec4 batida = vec4(0.0, 1.0, 0.0, 0.0); // onde bateu primeiro (direcao) e com que forca
uniform int grupo = -1; // -1 = casca inteira; 0 a 2 = so os cacos desta placa
uniform float curva = 0.0; // a placa solta se abre um pouco
varying vec3 q;
void vertex() {
	q = VERTEX;
	if (grupo >= 0) VERTEX *= 1.0 + 0.012 * curva;
}
vec3 h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float setor(vec3 c) { // o quanto o lado deste caco ja trincou
	float f = atan(c.x, c.y) / TAU; f = (f < 0.0 ? f + 1.0 : f) * 12.0;
	int a = int(floor(f)) % 12, b = (a + 1) % 12;
	float r = mix(racha[a], racha[b], smoothstep(0.0, 1.0, fract(f)));
	return max(r, batida.w * smoothstep(0.62, 0.95, dot(normalize(c), batida.xyz)));
}
int placa(vec3 c, float s) { float f = atan(c.x, c.y) / TAU + 0.5 + 0.05 * (s - 0.5); return int(floor(fract(f + 1.0) * 3.0)); }
vec3 bump(vec3 nr, vec3 v, float a, float f) { vec3 x = dFdx(v), y = dFdy(v); vec3 r1 = cross(y, nr), r2 = cross(nr, x); float d = dot(x, r1); return normalize(abs(d) * nr - f * sign(d) * (dFdx(a) * r1 + dFdy(a) * r2)); }
void fragment() {
	vec3 u = normalize(q / vec3(meio.x, meio.x, meio.y));
	vec3 p = u * 3.4 + 7.0;
	vec3 ip = floor(p), fp = fract(p);
	float d1 = 9.0, d2 = 9.0; vec3 c1 = vec3(0.0), c2 = vec3(0.0), r1 = vec3(0.0), r2 = vec3(0.0);
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec3 g = vec3(float(x), float(y), float(z)); vec3 r = g + 0.15 + 0.70 * h3(ip + g) - fp; float d = dot(r, r);
		if (d < d1) { d2 = d1; c2 = c1; r2 = r1; d1 = d; c1 = ip + g; r1 = r; } else if (d < d2) { d2 = d; c2 = ip + g; r2 = r; }
	}
	vec3 em = normalize(r2 - r1); // distancia ate a emenda, medida sobre a casca: onde o plano entre dois cacos quase acompanha a superficie, a fenda nao pode virar mancha
	float incl = length(em - u * dot(em, u)); float b = dot(0.5 * (r1 + r2), em) / max(0.12, incl);
	vec3 k1 = p + r1 - 7.0, k2 = p + r2 - 7.0; // meio de cada caco
	float s1 = h3(c1 + 3.7).x, s2 = h3(c2 + 3.7).x;
	if (grupo >= 0 && placa(k1, s1) != grupo) discard;
	float t1 = setor(k1), t2 = setor(k2);
	float solto = smoothstep(s1 * 0.62 + 0.06, s1 * 0.62 + 0.30, t1);
	float linha = max(solto, smoothstep(s2 * 0.62 + 0.06, s2 * 0.62 + 0.30, t2)) * smoothstep(0.16, 0.42, incl);
	b += 0.020 * (n(u.xy * 22.0 + u.z * 9.0) - 0.5);
	float fenda = linha * smoothstep(0.034, 0.012, b), labio = linha * smoothstep(0.085, 0.035, b);
	// casca marrom de ovo caipira: fosca, com poros e sardas
	float g = fbm(vec2(atan(u.x, u.y) * 1.3, u.z * 2.6) + 4.0), f = n(u.xz * 60.0 + u.y * 31.0);
	vec3 c = mix(vec3(0.80, 0.55, 0.38), vec3(0.90, 0.69, 0.51), g);
	c = mix(c, vec3(0.62, 0.35, 0.21), smoothstep(0.80, 0.90, n(u.xy * 17.0 + u.z * 13.0)) * 0.6); c *= 0.96 + 0.07 * f;
	c = mix(c, vec3(0.97, 0.92, 0.84), labio * 0.62); // a borda quebrada mostra o branco da casca
	c = mix(c, vec3(0.30, 0.17, 0.10), fenda * (grupo >= 0 ? 0.70 : 0.9));
	vec3 v = normalize(h3(c1 + 9.1) - 0.5) * 0.16 * solto; // cada caco cede para um lado
	ALBEDO = pow(c, vec3(OUTPUT_IS_SRGB ? 1.15 : 1.70)); ROUGHNESS = 0.70; SPECULAR = 0.25;
	NORMAL = normalize(bump(NORMAL, VERTEX, 0.0012 * f - 0.014 * fenda, 1.0) + (VIEW_MATRIX * MODEL_MATRIX * vec4(v, 0.0)).xyz);
	BACKLIGHT = vec3(0.20, 0.09, 0.04);
	if (!FRONT_FACING) { // por dentro, a pele branca do ovo
		c = mix(vec3(0.93, 0.85, 0.75), vec3(0.72, 0.52, 0.38), linha * smoothstep(0.05, 0.015, b)); // puxa para o tom da casca, para nao sumir na louca branca
		ALBEDO = pow(c, vec3(OUTPUT_IS_SRGB ? 1.15 : 1.70)); ROUGHNESS = 0.42; SPECULAR = 0.4; BACKLIGHT = vec3(0.12, 0.07, 0.04);
	}
}
