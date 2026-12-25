// Uma bandeirinha de papel por casa do bolo, com o corte em V embaixo. p em unidades, com o meio do bolo no zero. Devolve quanto falta para a beira, positivo dentro.
float bandeirinha(vec2 p) {
	vec2 c = p / 0.6 + 3.0; vec2 f = fract(c) - 0.5; vec2 i = floor(c);
	float x = abs(f.x); float t = 0.88 + 0.12 * mod(i.x + i.y, 2.0);
	float d = min(min(0.33 * t - x, f.y + 0.32 * t), 0.36 * t - 0.62 * (0.33 * t - x) - f.y);
	float dentro = min(min(c.x, c.y), 6.0 - max(c.x, c.y));
	return min(d, dentro) * 0.6;
}
