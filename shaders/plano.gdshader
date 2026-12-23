shader_type spatial;
// Balcao, azulejo e parede: um so plano de projecao por face, com relevo, rugosidade e sujeirinha de uso.
#include "ruido.gdshaderinc"
uniform sampler2D cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap;
uniform vec2 tam = vec2(10.0);
uniform vec4 tinta : source_color = vec4(1.0);
uniform float fundo = 1.0; // forca do relevo
uniform float brilho = 0.0; // verniz: baixa a rugosidade
uniform float varia = 0.10; // manchas largas de luz e tempo, para a repeticao sumir
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 a = abs(NORMAL);
	if (a.y >= a.x && a.y >= a.z) { UV = wp.xz / tam; TANGENT = vec3(1, 0, 0); BINORMAL = vec3(0, 0, 1); }
	else if (a.z >= a.x) { UV = vec2(wp.x, -wp.y) / tam; TANGENT = vec3(1, 0, 0); BINORMAL = vec3(0, -1, 0); }
	else { UV = vec2(wp.z, -wp.y) / tam; TANGENT = vec3(0, 0, 1); BINORMAL = vec3(0, -1, 0); }
}
void fragment() {
	vec3 c = texture(cor, UV).rgb * tinta.rgb; vec3 o = texture(orm, UV).rgb;
	float v = fbm((wp.xz + wp.yy * vec2(0.7, 1.3)) * 0.16) - 0.5; c *= 1.0 + v * varia * 2.0;
	ALBEDO = c; ROUGHNESS = clamp(o.g * (1.0 - brilho) + v * 0.12, 0.05, 1.0); AO = o.r; AO_LIGHT_AFFECT = 0.25; SPECULAR = 0.45;
	NORMAL_MAP = texture(relevo, UV).rgb; NORMAL_MAP_DEPTH = fundo;
}
