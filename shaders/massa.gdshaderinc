vec3 bump(vec3 nr, vec3 v, float a, float f) { vec3 x = dFdx(v), y = dFdy(v); vec3 r1 = cross(y, nr), r2 = cross(nr, x); float d = dot(x, r1); return normalize(abs(d) * nr - f * sign(d) * (dFdx(a) * r1 + dFdy(a) * r2)); }
// face da panqueca: dourada, com manchas da frigideira e furinhos de bolha. claro = 0 no lado que dourou mais
void massa(vec2 p, float claro, out vec3 c, out float alt, out float ru) {
	float g = fbm(p * 0.9 + 3.1), k = fbm(p * 2.3 + 11.0), fi = n(p * 26.0);
	vec2 b1 = celula(p * 3.4 + 0.25 * vec2(n(p * 5.0), n(p * 5.0 + 9.0))), b2 = celula(p * 8.5 + 4.0);
	float furo = smoothstep(0.16, 0.02, b1.x) * step(0.40, b1.y) * 0.8, poro = smoothstep(0.14, 0.0, b2.x) * step(0.35, b2.y);
	vec3 clara = mix(vec3(0.95, 0.77, 0.46), vec3(0.985, 0.86, 0.60), k); // por dentro da dobra
	vec3 tosta = mix(vec3(0.87, 0.58, 0.25), vec3(0.66, 0.36, 0.13), smoothstep(0.36, 0.72, g * 0.62 + k * 0.38));
	tosta = mix(tosta, vec3(0.93, 0.70, 0.37), smoothstep(0.55, 0.30, g) * 0.6);
	c = mix(tosta, clara, clamp(claro, 0.0, 1.0));
	c = mix(c, c * vec3(0.72, 0.58, 0.44), furo * 0.55 + poro * 0.28); c *= 0.95 + 0.09 * fi;
	alt = -0.016 * furo - 0.008 * poro + 0.004 * k; ru = mix(0.62, 0.80, fi);
	c = pow(c, vec3(OUTPUT_IS_SRGB ? 1.15 : 1.75));
}
// geleia de goiaba: vermelha, brilhante, mais escura onde e grossa, com pedacinhos de fruta
void goiaba(vec2 p, float g, out vec3 c, out float alt, out float ru) {
	vec2 b = celula(p * 5.2 + 2.0); float k = fbm(p * 2.4 + 20.0), po = smoothstep(0.10, -0.05, b.x) * step(0.62, b.y);
	c = mix(vec3(0.83, 0.24, 0.20), vec3(0.56, 0.07, 0.09), smoothstep(0.20, 0.95, g + 0.55 * (k - 0.5)));
	c = mix(c, vec3(0.90, 0.46, 0.34), po * 0.40); if (OUTPUT_IS_SRGB) c = mix(c, vec3(0.93, 0.36, 0.29), 0.45); // o navegador escurece os vermelhos
	alt = 0.012 * k + 0.006 * po; ru = 0.13 + 0.10 * k;
	c = pow(c, vec3(OUTPUT_IS_SRGB ? 1.15 : 1.75));
}
