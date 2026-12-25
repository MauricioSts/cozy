shader_type spatial;
render_mode cull_back, depth_draw_always, specular_schlick_ggx;
// Mel agarrado ao pegador: a capa engorda com a carga e escorre para o lado de baixo.
#include "mel.gdshaderinc"
#include "ruido.gdshaderinc"
uniform float carga : hint_range(0.0, 1.0) = 1.0;
uniform vec3 baixo = vec3(0.0, -1.0, 0.0); // para onde ele escorre, no espaco da peca
varying float esp;
void vertex() {
	float a = atan(NORMAL.z, NORMAL.x); float o = 0.5 + 0.5 * sin(VERTEX.y * 24.0 + a * 1.0 + 1.5 * n(vec2(a * 1.3, VERTEX.y * 3.0)));
	esp = carga * (0.035 + 0.030 * o + 0.085 * smoothstep(-0.2, 1.0, dot(NORMAL, baixo))) - 0.012 * (1.0 - carga);
	VERTEX += NORMAL * esp;
}
void fragment() {
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); vec3 fundo = textureLod(tela, SCREEN_UV - NORMAL.xy * 0.014, 0.6).rgb;
	ALBEDO = vec3(0.03); EMISSION = ambar(fundo, 0.05 + esp * 2.4 / max(nv, 0.35)); ROUGHNESS = 0.05; SPECULAR = 0.75; ALPHA = 1.0;
}
