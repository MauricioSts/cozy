shader_type spatial;
render_mode cull_back, specular_schlick_ggx, depth_draw_always;
// Agua dentro da garrafa: coluna com topo que balanca, refracao e bolhinhas subindo.
#include "ruido.gdshaderinc"
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 cor : source_color = vec4(0.90, 0.97, 0.90, 0.46);
uniform float nivel = 0.0; // altura da agua
uniform vec2 inclina = vec2(0.0);
uniform float agita = 0.0;
varying vec3 lp; varying float topo;
float onda(vec2 p) { return dot(p, inclina) + agita * (0.05 * sin(p.x * 9.0 + TIME * 14.0) + 0.04 * sin(p.y * 11.0 - TIME * 17.0)); }
void vertex() {
	topo = step(0.5, NORMAL.y); float v = VERTEX.y + 0.5; VERTEX.y = v * nivel + v * onda(VERTEX.xz); lp = VERTEX;
	if (topo > 0.5) { float e = 0.05; NORMAL = normalize(vec3(onda(VERTEX.xz - vec2(e, 0)) - onda(VERTEX.xz + vec2(e, 0)), 2.0 * e, onda(VERTEX.xz - vec2(0, e)) - onda(VERTEX.xz + vec2(0, e)))); }
}
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); vec3 fundo = textureLod(tela, SCREEN_UV + NORMAL.xy * vec2(-0.035, 0.02), 0.6).rgb;
	float a = atan(lp.z, lp.x); vec2 b = celula(vec2(a * 5.0, lp.y * 6.0 - TIME * 1.6)); float bol = (1.0 - topo) * step(0.62, b.y) * smoothstep(0.10, 0.02, b.x) * agita;
	float turvo = smoothstep(0.85, 0.95, cor.a); // suco nao deixa ver atraves: quem o ilumina e a luz da cozinha, nao o fundo
	ALBEDO = mix(vec3(0.02), cor.rgb * (1.0 + 0.10 * topo + 0.5 * bol), turvo); EMISSION = (1.0 - turvo) * mix(fundo, cor.rgb, cor.a * (1.0 - 0.35 * topo)) * (1.0 - 0.2 * f) + (1.0 - turvo) * (bol * 0.35 + topo * 0.09) + turvo * cor.rgb * 0.10;
	ROUGHNESS = mix(0.05, 0.22, turvo); SPECULAR = 0.7; ALPHA = 1.0;
}
