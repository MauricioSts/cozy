shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Panqueca que se enrola. A malha nasce esticada; enrolado = quanto do comprimento ja virou rolo, da beira da frente para tras.
// UV = (largura, comprimento), de 0 a 1. COLOR.r = 1 no lado de cima, o que recebe a geleia.
#include "ruido.gdshaderinc"
uniform sampler2D geleia : filter_linear, repeat_disable; // espessura da geleia, vista de cima
uniform float enrolado = 0.0;
uniform vec2 meio = vec2(2.4, 1.94);
uniform float esp = 0.18; // massa e geleia
uniform float r0 = 0.09; // raio do miolo
varying vec2 lugar;
varying float cima;
float gel(vec2 u) { return textureLod(geleia, u, 0.0).r; }
void vertex() {
	cima = COLOR.r; lugar = vec2(UV.x * 2.0 - 1.0, UV.y * 2.0 - 1.0) * meio;
	float g = gel(UV) * cima * COLOR.g; // COLOR.g: some perto da borda
	VERTEX.y += 0.046 * g;
	float s = meio.y - VERTEX.z; float r = enrolado;
	if (s < r) {
		float rs = sqrt(r0 * r0 + max(s, 0.0) * esp / PI), rr = sqrt(r0 * r0 + r * esp / PI);
		float f = TAU / esp * (rr - rs); float ra = rs + esp * 0.5 - VERTEX.y;
		float yc = esp * 0.5 + rr, zc = meio.y - r; float cf = cos(f), sf = sin(f);
		VERTEX.yz = vec2(yc - ra * cf, zc + ra * sf);
		NORMAL.yz = vec2(NORMAL.y * cf + NORMAL.z * sf, NORMAL.z * cf - NORMAL.y * sf);
	}
}
#include "massa.gdshaderinc"
void fragment() {
	vec3 c; float alt, ru;
	float dentro = 1.0;
	massa(lugar, cima, c, alt, ru);
	if (cima > 0.5) {
		vec2 px = vec2(1.0) / vec2(textureSize(geleia, 0));
		float g = texture(geleia, UV).r; float gx = texture(geleia, UV + vec2(px.x, 0.0)).r - texture(geleia, UV - vec2(px.x, 0.0)).r, gy = texture(geleia, UV + vec2(0.0, px.y)).r - texture(geleia, UV - vec2(0.0, px.y)).r;
		float m = smoothstep(0.10, 0.34, g + 0.10 * (n(lugar * 7.0) - 0.5));
		vec3 gc; float ga, gr; goiaba(lugar, g, gc, ga, gr);
		c = mix(c, gc, m); ru = mix(ru, gr, m); alt = mix(alt, ga + 0.055 * g, m);
	}
	ALBEDO = c; ROUGHNESS = ru; SPECULAR = 0.45;
	NORMAL = bump(NORMAL, VERTEX, alt, 1.0);
	BACKLIGHT = vec3(0.30, 0.17, 0.05); RIM = 0.08; RIM_TINT = 0.8;
}
