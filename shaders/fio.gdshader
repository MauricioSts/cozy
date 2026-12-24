shader_type spatial;
render_mode cull_back, depth_draw_always, specular_schlick_ggx;
// Fio de liquido: afina ao cair, ondula, enrola se for grosso, e se solta em cima quando a mao para.
#include "ruido.gdshaderinc"
#include "curva.gdshaderinc"
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 cor : source_color = vec4(0.9, 0.97, 1.0, 0.5);
uniform float grosso = 0.0; // 0 = agua, 1 = iogurte
uniform float cabeca = 1.0; // ate onde ja caiu
uniform float cauda = 0.0; // de onde se soltou
uniform float vel = 9.0;
varying float vt; varying float va; varying vec3 wn;
void vertex() {
	float t = mix(cauda, cabeca, VERTEX.y); float a = atan(VERTEX.z, VERTEX.x); vt = t; va = a / 6.2832;
	vec3 u, w; quadro(t, u, w); vec3 d = u * VERTEX.x + w * VERTEX.z;
	float r = raio * mix(mix(1.30, 0.62, pow(t, 0.55)), mix(1.25, 0.80, t), grosso);
	float o = t * 9.0 - TIME * vel;
	r *= 1.0 + (1.0 - grosso) * (0.13 * sin(o * 2.0 + a) + 0.10 * sin(o * 3.7 - a * 2.0)) * smoothstep(0.05, 0.5, t) + grosso * 0.07 * sin(t * 7.0 - TIME * 3.0);
	r *= mix(1.0, sqrt(max(0.0, 1.0 - pow(abs(VERTEX.y * 2.0 - 1.0), 22.0))), step(0.001, cauda + (1.0 - cabeca)));
	r *= 1.0 + smoothstep(0.93, 1.0, t) * mix(0.8, 1.4, grosso);
	vec3 p = curva(t);
	float e = grosso * smoothstep(0.62, 1.0, t) * 0.13; p.xz += e * vec2(cos(TIME * 7.0 + t * 9.0), sin(TIME * 7.0 + t * 9.0));
	p.xz += (1.0 - grosso) * 0.022 * t * vec2(sin(TIME * 13.0 + t * 6.0), cos(TIME * 11.0 + t * 5.0));
	VERTEX = p + d * r; NORMAL = d; wn = d;
}
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	if (grosso > 0.5) {
		ALBEDO = cor.rgb * mix(1.0, 0.95, f); ROUGHNESS = 0.24; SPECULAR = 0.5; EMISSION = cor.rgb * 0.05; ALPHA = 1.0;
	} else {
		float o = n(vec2(va * 9.0, vt * 7.0 - TIME * vel * 0.55)); vec3 nn = normalize(NORMAL + (o - 0.5) * 0.7 * vec3(1.0, 0.3, 0.0)); NORMAL = nn;
		vec3 fundo = textureLod(tela, SCREEN_UV - nn.xy * 0.028, 0.0).rgb;
		float turvo = smoothstep(0.85, 0.95, cor.a); // suco: opaco e aceso pela luz
		ALBEDO = mix(vec3(0.02), cor.rgb * (0.94 + 0.16 * o), turvo); EMISSION = turvo * cor.rgb * 0.08 + (1.0 - turvo) * fundo * mix(vec3(1.0), cor.rgb, cor.a) * (0.92 - 0.25 * f) + (1.0 - turvo) * cor.rgb * smoothstep(0.62, 0.95, o) * 0.10;
		ROUGHNESS = 0.03; SPECULAR = 0.75; ALPHA = 1.0;
	}
}
