shader_type spatial;
render_mode cull_disabled;
// Papel com as bandeirinhas recortadas. O acucar que nao passou fica em cima dele. Sai como quem descola uma folha: a parte solta se curva para cima.
#include "ruido.gdshaderinc"
#include "bandeirinhas.gdshaderinc"
uniform sampler2D acucar : repeat_disable, filter_linear;
uniform float solta = 0.0;
uniform float curva = 0.0; // na mao, ele pende um pouco
varying vec2 q;
void vertex() {
	q = VERTEX.xz;
	const float M = 2.1; const float R = 1.15;
	float c = mix(M, -M, solta); float d = VERTEX.x - c; // dali para a direita, ja soltou
	vec3 nn = vec3(0.0, 1.0, 0.0);
	if (d > 0.0) {
		float a = min(d / R, 1.35 * smoothstep(0.0, 0.25, solta) * (1.0 - 0.75 * smoothstep(0.8, 1.0, solta)) + 0.0001); float reto = max(0.0, d - a * R);
		VERTEX.x = c + sin(a) * R + cos(a) * reto; VERTEX.y += (1.0 - cos(a)) * R + sin(a) * reto; nn = vec3(-sin(a), cos(a), 0.0);
	}
	VERTEX.y += curva * (0.10 * q.x * q.x - 0.05 * q.y * q.y) + 0.010 * (0.5 + 0.5 * sin(q.x * 2.3 + 1.0) * cos(q.y * 1.9));
	NORMAL = nn;
}
void fragment() {
	float b = bandeirinha(q) + 0.004 * (n(q * 30.0) - 0.5);
	if (b > 0.0) discard;
	float f = fbm(q * vec2(9.0, 26.0)) * 0.6 + n(q * 46.0) * 0.4;
	vec3 c = (OUTPUT_IS_SRGB ? vec3(0.86, 0.80, 0.68) : vec3(0.69, 0.57, 0.38)) * (0.93 + 0.12 * f);
	c *= 1.0 - 0.30 * smoothstep(-0.020, 0.0, b); // a beira cortada
	float lapis = smoothstep(0.012, 0.004, abs(b + 0.035)) * 0.35 * n(q * 60.0); // o risco que ela seguiu com a tesoura
	c = mix(c, c * vec3(0.45, 0.45, 0.50), lapis);
	float m = texture(acucar, q / 4.2 + 0.5).r; float g = 0.55 * n(q * 60.0) + 0.45 * n(q * 23.0);
	float s = smoothstep(0.15 + 0.5 * g, 0.42 + 0.5 * g, m) * (FRONT_FACING ? 1.0 : 0.0);
	ALBEDO = mix(c, OUTPUT_IS_SRGB ? vec3(0.97, 0.95, 0.92) : vec3(0.92, 0.89, 0.83), s * 0.92);
	ROUGHNESS = 0.94; SPECULAR = 0.2; BACKLIGHT = c * 0.25;
}
