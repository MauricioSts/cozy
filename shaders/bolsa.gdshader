shader_type spatial;
render_mode cull_back;
// Lona da bolsa de bicicleta. parte 0 = o corpo (malha pronta: aqui so cede em volta do que passa e pende para um lado);
// parte 1 = a aba, modelada plana (x, comprimento, espessura) e enrolada na curva que vem de bolsa.gd; parte 2 = couro solto.
#include "ruido.gdshaderinc"
uniform int parte = 0;
uniform vec3 dobra[33]; // z, y e rumo do pano, da costura ate a ponta da lingueta
uniform float comp = 8.8;
uniform vec2 mole = vec2(0.0); // no ar, os cantos da aba atrasam: z e y
uniform float senta = 0.0; // 1 = aba pousada em cima da boca
uniform vec3 cede = vec3(0.0); // x do que esta passando, largura e quanto a lona da frente vai para fora
uniform vec2 cede_y = vec2(0.0); // o fundo e o topo dele
uniform float pende = 0.0; // -1 a 1
uniform vec4 quinas = vec4(-9.0); // onde, na volta do corpo, passam os quatro vivos de couro em pe
uniform vec4 cor : source_color = vec4(0.12, 0.31, 0.38, 1.0);
uniform vec4 couro : source_color = vec4(0.50, 0.28, 0.15, 1.0);
uniform vec4 forro : source_color = vec4(0.95, 0.89, 0.76, 1.0);
uniform vec4 risco : source_color = vec4(0.80, 0.38, 0.25, 1.0);
uniform vec4 linha : source_color = vec4(0.97, 0.90, 0.74, 1.0);
uniform sampler2D t_cor : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_estrela : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 lp; varying vec2 tu; varying vec2 tipo; // tipo.x: 0 lona, 1 forro, 2 couro, 3 metal
float incha(vec2 p) { // quanto a lona da frente cede em (x, y)
	float d = (p.x - cede.x) / max(cede.y, 0.01); float k = max(0.0, 1.0 - d * d);
	return cede.z * k * k * smoothstep(cede_y.x - 1.1, cede_y.x + 0.2, p.y) * smoothstep(cede_y.y + 1.2, cede_y.y - 0.1, p.y) * smoothstep(0.0, 0.6, p.y);
}
void vertex() {
	vec3 p = VERTEX; vec3 nn = NORMAL; vec3 tg = TANGENT; lp = p; tu = UV; tipo = UV2; float frente = 1.0;
	if (parte == 1) {
		float w = clamp(p.y / comp, 0.0, 0.99999) * 32.0; int i = int(w); float u = w - float(i); vec3 a = dobra[i]; vec3 b = dobra[i + 1];
		float g = mix(a.z, b.z, u); float m = mix(a.z, g, 0.5); float d = u * comp / 32.0; vec2 c = a.xy + d * vec2(cos(m), sin(m)) + (p.y - clamp(p.y, 0.0, comp)) * vec2(cos(g), sin(g));
		vec2 t = vec2(cos(g), sin(g)); vec2 n2 = vec2(-t.y, t.x); c += n2 * p.z;
		float ca = p.x / 4.72; float lo = p.y / comp; vec2 dm = mole * ca * ca * lo * lo;
		float bo = smoothstep(0.7, 2.4, p.y) * smoothstep(5.3, 3.6, p.y); float af = senta * 0.13 * bo * (1.0 - pow(abs(ca), 4.0)); // pousada, a lona afunda um pouco no vao da boca
		vec3 q = vec3(p.x, c.y + dm.y - af, c.x + dm.x);
		vec3 dx = normalize(vec3(1.0, (mole.y * 2.0 * ca * lo * lo + senta * 0.13 * bo * 4.0 * ca * ca * ca) / 4.72, mole.x * 2.0 * ca * lo * lo / 4.72)); vec3 ds = vec3(0.0, t.y, t.x); vec3 nz = normalize(cross(ds, dx));
		p = q; vec3 k = nn; nn = normalize(dx * k.x + ds * k.y + nz * k.z); tg = normalize(dx * tg.x + ds * tg.y + nz * tg.z);
		frente = smoothstep(1.2, 2.2, p.z);
	} else if (parte == 0) frente = smoothstep(0.6, 1.9, p.z);
	if (cede.z > 0.0 && frente > 0.0) {
		float d = incha(p.xy); vec2 gr = vec2(incha(p.xy + vec2(0.05, 0.0)) - d, incha(p.xy + vec2(0.0, 0.05)) - d) / 0.05 * frente;
		p.z += d * frente; nn = normalize(nn - vec3(gr * nn.z, 0.0));
	}
	float al = max(p.y, 0.0) / 6.6; p.x += pende * 0.52 * al * sqrt(al); nn = normalize(nn - vec3(0.0, pende * 0.118 * sqrt(al) * nn.x, 0.0));
	VERTEX = p; NORMAL = nn; TANGENT = tg; BINORMAL = normalize(cross(nn, tg));
}
float tracejo(float d, float ao_longo) { return smoothstep(0.032, 0.017, abs(d)) * smoothstep(0.50, 0.40, abs(fract(ao_longo * 4.4) - 0.5) * 1.25); }
float caixa(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float seta(vec2 p) { // seta de cata-vento de telhado: haste, ponta, rabo aberto e o pino embaixo. Negativo = dentro
	float haste = max(abs(p.y) - 0.020, abs(p.x) - 0.24); vec2 q = vec2(p.x - 0.16, abs(p.y)); float ponta = max(-q.x, q.x * 0.64 + q.y - 0.105);
	vec2 r = vec2(p.x + 0.20, abs(p.y)); float rabo = max(abs(r.x + r.y * 0.75) - 0.060, r.y - 0.10); return min(min(haste, ponta), rabo);
}
vec3 pele(vec2 u, out float ru, out vec2 bump) { // couro caramelo: poro fino, manchas de oleo da mao e riscos de uso
	float v = fbm(u * vec2(1.7, 2.3) + 5.0); float po = n(u * 30.0); float ri = smoothstep(0.80, 0.95, n(u * vec2(2.2, 31.0) + 4.0)) * smoothstep(0.45, 0.70, v);
	bump = (vec2(n(u * 30.0 + vec2(0.4, 0.0)), n(u * 30.0 + vec2(0.0, 0.4))) - po) * 0.30; ru = 0.46 + 0.20 * v + 0.10 * ri; return couro.rgb * (0.72 + 0.50 * v) * (0.95 + 0.10 * po) * (1.0 + 0.45 * ri);
}
void fragment() {
	vec2 w = tu * 0.42; float g = texture(t_cor, w).r; vec3 nm = texture(t_normal, w).rgb * 2.0 - 1.0;
	float nuv = fbm(tu * 0.55 + 3.0); vec3 c = cor.rgb; float ru = 0.92; float me = 0.0; float fo = 1.0; float costura = 0.0; float ao = 1.0; vec2 bump = vec2(0.0); float k = tipo.x;
	if (k < 0.5) { // lona encerada
		c *= 0.88 + 0.22 * nuv; float gasto = 0.0; float vivo = 0.0;
		if (parte == 0) {
			vec4 dq = tu.xxxx - quinas; float q = min(min(abs(dq.x), abs(dq.y)), min(abs(dq.z), abs(dq.w))); float lado = abs(dq.x) == q ? dq.x : abs(dq.y) == q ? dq.y : abs(dq.z) == q ? dq.z : dq.w;
			vivo = smoothstep(0.078, 0.064, q); bump.x += lado / 0.07 * 0.85 * vivo - sign(lado) * 0.35 * smoothstep(0.15, 0.08, q) * (1.0 - vivo); costura += tracejo(q - 0.185, lp.y) * step(lp.y, 5.9);
			costura += tracejo(lp.y - 1.42, tu.x) + tracejo(lp.y - 5.94, tu.x); gasto = smoothstep(0.75, 0.15, q) * 0.7 + smoothstep(4.9, 5.9, lp.y) * 0.4;
			ao = 0.60 + 0.40 * smoothstep(0.0, 2.2, lp.y); c = mix(c, vec3(0.42, 0.33, 0.22), smoothstep(0.80, 0.86, n(tu * 7.0 + 2.0)) * smoothstep(3.0, 1.3, lp.y) * 0.16 * smoothstep(0.4, 0.7, nuv)); // respingo de rua
		} else {
			float d = caixa(vec2(lp.x, lp.y - 3.0), vec2(4.72, 5.0), 1.15); costura += tracejo(d + 0.40, abs(lp.x) > 4.25 ? lp.y : lp.x);
			gasto = exp(-pow((lp.y - 5.45) / 0.34, 2.0)) * 1.0 + exp(-pow((lp.y - 0.75) / 0.25, 2.0)) * 0.8 + smoothstep(-0.95, -0.35, d) * 0.45; // a dobra da frente, a de tras e a beirada
		}
		float fio = smoothstep(0.30, 0.62, g + 0.22 * fbm(tu * 1.6 + 9.0)); c = mix(c, c * 1.55 + vec3(0.035, 0.045, 0.045), clamp(gasto, 0.0, 1.0) * fio * (0.35 + 0.65 * smoothstep(0.30, 0.62, fbm(tu * vec2(1.1, 0.8) + 21.0)))); // desbota primeiro o fio que fica por cima
		if (vivo > 0.0) { float rc; vec2 bc; vec3 cc = pele(tu.yx * 1.3, rc, bc); c = mix(c, cc, vivo); ru = mix(ru, rc, vivo); fo = 1.0 - vivo; }
		if (parte == 1) {
			vec2 e = lp.xy - vec2(-2.55, 6.62); e = vec2(e.x * 0.995 + e.y * 0.10, e.y * 0.995 - e.x * 0.10) / 2.05 + 0.5; // a estrela da mochila antiga, costurada
			vec2 ex = dFdx(e); vec2 ey = dFdy(e); // medidos fora do if: dentro dele, a volta do quadrado riscava
			if (e.x > 0.0 && e.x < 1.0 && e.y > 0.0 && e.y < 1.0) {
				float al = textureGrad(t_estrela, e, ex * 2.0, ey * 2.0).a; vec4 s = textureGrad(t_estrela, e, ex, ey); float b = smoothstep(0.35, 0.65, s.a); vec2 gd = vec2(textureGrad(t_estrela, e + vec2(0.012, 0.0), ex * 2.0, ey * 2.0).a, textureGrad(t_estrela, e + vec2(0.0, 0.012), ex * 2.0, ey * 2.0).a) - al;
				c *= 1.0 - 0.35 * smoothstep(0.0, 0.4, textureGrad(t_estrela, e + vec2(-0.012, 0.018), ex * 4.0, ey * 4.0).a) * (1.0 - b); c = mix(c, s.rgb * (0.80 + 0.12 * nuv) * (0.90 + 0.20 * g), b); bump -= gd * 1.6; ru = mix(ru, 0.88, b); costura *= 1.0 - b;
			}
		}
	} else if (k < 1.5) { // forro claro com setinhas de cata-vento
		vec2 q = tu * 1.12; float col = floor(q.x); q.y += 0.5 * mod(col, 2.0); vec2 id = vec2(col, floor(q.y)); vec2 f = fract(q) - 0.5; float gi = (h(id + 3.7) - 0.5) * 1.1 + (h(id + 9.1) > 0.5 ? 3.1416 : 0.0); float cg = cos(gi); float sg = sin(gi);
		float s = seta(vec2(f.x * cg + f.y * sg, f.y * cg - f.x * sg) * 0.95); float aa = fwidth(s) + 0.004; c = mix(forro.rgb, risco.rgb, smoothstep(aa, -aa, s) * 0.88) * (0.90 + 0.14 * nuv); fo = 0.45; ru = 0.88;
		if (parte == 0) ao = 0.34 + 0.66 * smoothstep(0.0, 6.0, lp.y);
	} else if (k < 2.5) {
		c = pele(tu, ru, bump); fo = 0.0;
		if (tipo.y > 0.0) { costura += tracejo(tipo.y - 0.10, tu.x); c *= 0.72 + 0.28 * smoothstep(0.0, 0.07, tipo.y); bump.y += 0.30 * exp(-pow((tipo.y - 0.10) / 0.03, 2.0)) * sign(tipo.y - 0.10); } // beira queimada, e a costura afunda
		if (parte == 0) ao = 0.60 + 0.40 * smoothstep(0.0, 1.6, lp.y);
	} else { c = vec3(0.86, 0.65, 0.31) * (0.80 + 0.30 * n(tu * 9.0)); me = 0.85; ru = 0.30 + 0.16 * n(tu * 14.0); fo = 0.0; }
	c *= mix(1.0, 0.70 + 0.60 * g, fo); c = mix(c, linha.rgb * (0.84 + 0.16 * nuv), clamp(costura, 0.0, 1.0)); bump.y += costura * 0.2;
	vec2 nn = nm.xy * mix(0.0, 0.62, fo) + bump * vec2(1.0, -1.0); ALBEDO = c; METALLIC = me; ROUGHNESS = ru; SPECULAR = mix(0.42, 0.18, fo);
	NORMAL_MAP = vec3(clamp(nn, -0.95, 0.95) * 0.5 + 0.5, 1.0); NORMAL_MAP_DEPTH = 1.0; RIM = 0.26 * fo; RIM_TINT = 0.7; AO = ao; AO_LIGHT_AFFECT = 0.30;
}
