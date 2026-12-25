shader_type spatial;
render_mode cull_disabled;
// O varal inteiro num desenho so. O barbante passa pelos pontos p; cada folha de papel pende do pedaco de barbante em que foi colada, e balanca por conta propria.
// UV2.x = -1 no barbante; senao, qual bandeirinha. UV2.y = onde ela esta no barbante. UV = lugar na folha, em unidades: y desce, e negativo e a dobra por cima do fio.
#include "ruido.gdshaderinc"
const int N = 42;
uniform vec3 p[42];
uniform float balanco[9]; // para a frente ou para tras, em radianos
uniform float comp = 14.6;
uniform float brisa = 1.0;
uniform float chao = -100.0; // altura do balcao: perto dele, a folha deita em vez de atravessar
uniform sampler2D folhas : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // o bilhete e as tres letras, lado a lado
const vec2 TAM = vec2(1.25, 1.60);
varying vec2 u;
varying flat float qual;
vec3 em(float s) {
	float k = clamp(s, 0.0, 1.0) * float(N - 1); int i = min(int(k), N - 2); float f = k - float(i);
	vec3 a = p[max(i - 1, 0)]; vec3 b = p[i]; vec3 c = p[i + 1]; vec3 d = p[min(i + 2, N - 1)];
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}
void vertex() {
	u = UV; qual = UV2.x;
	if (UV2.x < -0.5) {
		vec3 t = normalize(em(UV.x + 0.012) - em(UV.x - 0.012) + vec3(0.00001, 0.0, 0.0));
		vec3 a = normalize(cross(t, abs(t.z) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))); vec3 b = cross(t, a);
		float g = UV.y * TAU; NORMAL = a * cos(g) + b * sin(g); VERTEX = em(UV.x) + NORMAL * 0.034;
	} else {
		float s = UV2.y; vec3 o = em(s + UV.x / comp);
		vec3 t = normalize(em(s + 0.5 * TAM.x / comp) - em(s - 0.5 * TAM.x / comp) + vec3(0.00001, 0.0, 0.0));
		vec3 g = vec3(0.0, -1.0, 0.0); vec3 d = g - t * dot(g, t); float m = length(d);
		vec3 lado = cross(t, vec3(0.0, 0.0, 1.0)) * (t.x < 0.0 ? -1.0 : 1.0); // fio na vertical: a folha fica de lado
		d = normalize(mix(normalize(lado + vec3(0.0, -0.0001, 0.0)), d / max(m, 0.0001), smoothstep(0.05, 0.35, m)));
		vec3 n = cross(d, t);
		int i = int(UV2.x + 0.5); float f = float(i);
		float a = balanco[i] + brisa * (0.055 * sin(TIME * 1.15 + f * 1.9) + 0.030 * sin(TIME * 2.4 + f * 4.1));
		float cabe = acos(clamp((o.y - chao - 0.02) / TAM.y, 0.0, 1.0)); // deitada sobre o balcao, sempre para quem olha
		if (cabe > 0.0) a = mix(a, cabe * sign(n.z + 0.0001), smoothstep(0.0, 0.5, cabe));
		float y = UV.y;
		if (y < 0.0) { // por cima do barbante e um pouco para baixo, do outro lado
			float r = 0.045; float v = -y; float w = min(v, 1.0) * PI;
			vec3 q = n * cos(w) - d * sin(w); VERTEX = o + q * r + d * max(0.0, v - 1.0); NORMAL = q;
		} else {
			float c = a * (0.55 + 0.90 * y / TAM.y) * step(cabe, 0.0001) + a * (1.0 - step(cabe, 0.0001)); // a ponta atrasa mais do que a dobra
			vec3 dd = d * cos(c) + n * sin(c); vec3 nn = n * cos(c) - d * sin(c);
			float x = UV.x / TAM.x; VERTEX = o + n * 0.045 + dd * y + nn * (0.05 * sin(f * 2.1) * (x * x * 4.0 - 0.4) * y / TAM.y);
			NORMAL = normalize(nn - t * (0.12 * sin(f * 2.1) * x * y / TAM.y));
		}
	}
}
vec3 tom(int i) { // papel de seda, das cores da festa
	return i == 0 ? vec3(0.86, 0.22, 0.18) : i == 1 ? vec3(0.98, 0.76, 0.20) : i == 2 ? vec3(0.20, 0.50, 0.76) : i == 3 ? vec3(0.26, 0.62, 0.42) : i == 5 ? vec3(0.93, 0.50, 0.62) : i == 6 ? vec3(0.98, 0.78, 0.26) : i == 7 ? vec3(0.95, 0.52, 0.22) : i == 8 ? vec3(0.42, 0.70, 0.60) : vec3(1.0);
}
void fragment() {
	vec3 c;
	if (qual < -0.5) {
		float w = fract(u.y * 2.0 - u.x * 62.0); // duas pernas torcidas
		c = mix(vec3(0.93, 0.87, 0.74), vec3(0.72, 0.60, 0.42), smoothstep(0.30, 0.0, w) + smoothstep(0.70, 1.0, w) * 0.7); ROUGHNESS = 0.95; BACKLIGHT = vec3(0.05);
	} else {
		int i = int(qual + 0.5); vec2 q = u; c = tom(i);
		if (i == 0) { vec2 g = fract(q * 3.2 + vec2(0.0, 0.5 * floor(q.x * 3.2))) - 0.5; c = mix(c, vec3(1.0, 0.93, 0.80), smoothstep(0.19, 0.16, length(g))); } // bolinhas
		else if (i == 1) c = mix(c, vec3(0.90, 0.36, 0.20), smoothstep(0.06, 0.03, abs(fract(q.x * 3.2) - 0.5) - 0.10)); // listras
		else if (i == 2) { vec2 g = fract(q * 2.4) - 0.5; float a = atan(g.y, g.x); float r = length(g) / (0.70 + 0.30 * cos(a * 5.0)); c = mix(c, vec3(1.0, 0.95, 0.86), smoothstep(0.34, 0.30, r)); c = mix(c, vec3(0.98, 0.76, 0.20), smoothstep(0.10, 0.07, length(g))); } // chita
		else if (i == 3) { vec2 g = abs(fract(q * 2.6) - 0.5); c = mix(c, vec3(0.93, 0.92, 0.72), 0.45 * (step(0.25, g.x) + step(0.25, g.y))); } // xadrez
		else if (i == 5) { float z = abs(fract(q.y * 2.6 + 0.30 * abs(fract(q.x * 3.2) - 0.5) * 2.0) - 0.5); c = mix(c, vec3(1.0, 0.95, 0.90), smoothstep(0.12, 0.08, z)); } // ondinhas
		if (q.y >= 0.0 && (i == 4 || i > 5)) {
			float k = i == 4 ? 0.0 : float(i - 5);
			vec4 f = textureGrad(folhas, vec2((clamp(q.x / TAM.x + 0.5, 0.004, 0.996) + k) * 0.25, q.y / TAM.y), dFdx(vec2(q.x / TAM.x * 0.25, q.y / TAM.y)), dFdy(vec2(q.x / TAM.x * 0.25, q.y / TAM.y)));
			c = mix(c, f.rgb, f.a);
		}
		float fi = fbm(q * vec2(9.0, 26.0) + float(i) * 7.0) * 0.6 + n(q * 46.0) * 0.4; c *= 0.93 + 0.10 * fi;
		c *= 1.0 - 0.16 * smoothstep(0.30, 0.24, q.y) * step(0.0, q.y); // duas folhas, onde a dobra foi colada
		c = OUTPUT_IS_SRGB ? c * 0.86 : pow(c, vec3(1.45)) * 0.92;
		ROUGHNESS = 0.90; BACKLIGHT = c * 0.55;
	}
	if (qual < -0.5 && !OUTPUT_IS_SRGB) c = pow(c, vec3(1.5)) * 0.85;
	ALBEDO = c; SPECULAR = 0.2;
}
