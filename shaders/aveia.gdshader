shader_type spatial;
render_mode diffuse_lambert_wrap;
// Aveia: solta na forma, melada pelo fio, prensada pela palma e, por fim, barrinha. q = lugar na barrinha inteira, para o desenho continuar de um pedaco ao outro.
#include "ruido.gdshaderinc"
uniform sampler2D t_cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D massa : repeat_disable, filter_linear; // R = mel por cima, G = mel que ja entrou, B = quanto a palma apertou
uniform float x0 = 0.0;
uniform float pronta = 0.0;
uniform float velha = 0.0;
uniform float folga = 0.0; // 1 = ainda encostada nas paredes da forma
varying vec3 q; varying vec3 no; varying vec2 lu; varying float corte;
void vertex() {
	q = VERTEX + vec3(x0, 0.0, 0.0); no = NORMAL; corte = COLOR.r; lu = vec2(q.x / 6.0 + 0.5, q.z / 1.24 + 0.5);
	if (pronta < 0.5) {
		vec3 k = textureLod(massa, lu, 0.0).rgb; float solto = 1.0 - k.b;
		VERTEX.y += COLOR.g * (solto * (0.055 + 0.17 * (fbm(q.xz * 2.7 + 3.0) - 0.42)) + 0.045 * k.r);
		VERTEX.xz *= mix(vec2(1.0), vec2(1.024, 1.135), folga);
	} else { VERTEX += NORMAL * 0.020 * (n(q.xz * 7.0 + q.y * 9.0) - 0.5); }
}
void fragment() {
	vec2 u; vec3 t, b; vec3 a = abs(no);
	if (corte > 0.5) { u = vec2(q.z / 6.0 + 0.137 * floor(q.x * 5.0 + 0.5), 0.31 - q.y / 2.0); t = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); }
	else if (a.y > 0.55) { u = vec2(q.x / 6.0, q.z / 2.0); t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, -1.0); }
	else if (a.z > a.x) { u = vec2(q.x / 6.0, 0.66 - q.y / 2.0); t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0); }
	else { u = vec2(q.z / 6.0 + 0.4, 0.86 - q.y / 2.0); t = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); }
	vec3 c = texture(t_cor, u).rgb; vec3 o = texture(t_orm, u).rgb; vec2 nm = texture(t_normal, u).xy * 2.0 - 1.0;
	vec3 k = pronta > 0.5 ? vec3(0.0, 0.78 + 0.25 * (fbm(q.xz * 1.9 + q.y * 3.0) - 0.4), 1.0) : texture(massa, lu).rgb;
	if (pronta < 0.5 && no.y < 0.5) k.r = 0.0;
	float entrou = clamp(k.g, 0.0, 1.0); float por_cima = smoothstep(0.10, 0.62, k.r);
	vec3 mel = OUTPUT_IS_SRGB ? vec3(0.90, 0.55, 0.08) : vec3(0.66, 0.225, 0.0);
	c = mix(c, c * (OUTPUT_IS_SRGB ? vec3(0.98, 0.76, 0.46) : vec3(0.80, 0.45, 0.13)), entrou); // molhada de mel, ela escurece e doura
	c = mix(c, mix(c * mel * 1.5, mel * 0.85, 0.55), por_cima * 0.78);
	float forca = (pronta > 0.5 ? 0.80 : mix(1.15, 0.62, k.b)) * (1.0 - 0.75 * por_cima);
	vec3 nn = no;
	if (pronta < 0.5 && no.y > 0.5) { vec2 px = 1.0 / vec2(textureSize(massa, 0)); float gx = texture(massa, lu + vec2(px.x, 0.0)).r - texture(massa, lu - vec2(px.x, 0.0)).r, gy = texture(massa, lu + vec2(0.0, px.y)).r - texture(massa, lu - vec2(0.0, px.y)).r; nn += vec3(-gx, 0.0, -gy) * 1.1; }
	nn = normalize(nn + (t * nm.x + b * nm.y) * forca);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nn, 0.0)).xyz);
	c = mix(c, c * vec3(0.80, 0.72, 0.64), velha * 0.6);
	ALBEDO = c; ROUGHNESS = mix(mix(o.g, mix(0.42, 0.24, o.b), entrou * (1.0 - 0.7 * velha)), 0.05, por_cima); SPECULAR = mix(0.35, 0.6, max(por_cima, entrou * 0.6));
	AO = mix(1.0, o.r, 0.9); AO_LIGHT_AFFECT = 0.35 * (1.0 - por_cima); BACKLIGHT = mix(vec3(0.22, 0.16, 0.07), vec3(0.34, 0.15, 0.02), entrou);
}
