// Mel: a luz atravessa e sai ambar. O vermelho passa quase todo, o verde um pouco, o azul nada.
// O tom do computador (AgX) lava as cores claras: la o mel precisa nascer mais fundo do que no navegador.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
vec3 ambar(vec3 fundo, float esp) {
	if (OUTPUT_IS_SRGB) { vec3 t = exp(-vec3(0.30, 1.9, 11.0) * esp); float d = 1.0 - exp(-3.2 * esp); return fundo * t * (1.0 - 0.45 * d) + vec3(0.88, 0.47, 0.03) * d * 0.62; }
	vec3 t = exp(-vec3(0.8, 3.7, 24.0) * esp); float d = 1.0 - exp(-3.0 * esp);
	return fundo * t * (1.0 - 0.40 * d) + vec3(0.70, 0.225, 0.0) * d * 0.55;
}
