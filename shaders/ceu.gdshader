shader_type spatial;
render_mode unshaded;
uniform float hora = 0.12; // 0 manha, 1 noite
uniform sampler2D paisagem : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D luzes : source_color, filter_linear_mipmap, repeat_disable; // janelas e postes acesos, para somar de noite
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
vec3 r4(float t, vec3 a, vec3 b, vec3 c, vec3 d) { return t < 0.45 ? mix(a, b, t / 0.45) : (t < 0.8 ? mix(b, c, (t - 0.45) / 0.35) : mix(c, d, (t - 0.8) / 0.2)); }
void fragment() {
	vec2 u = UV; float t = hora;
	vec3 alto = r4(t, vec3(0.42, 0.72, 0.90), vec3(0.33, 0.66, 0.90), vec3(0.42, 0.45, 0.68), vec3(0.09, 0.12, 0.28));
	vec3 baixo = r4(t, vec3(0.99, 0.90, 0.74), vec3(0.80, 0.92, 0.95), vec3(1.0, 0.62, 0.38), vec3(0.28, 0.26, 0.45));
	vec3 c = mix(alto, baixo, smoothstep(0.0, 0.55, u.y));
	vec2 s = vec2(0.12 + 0.76 * t, 0.42 - 0.34 * sin(clamp(t, 0.0, 1.0) * 3.0)); float d = length((u - s) * vec2(1.75, 1.0));
	c += vec3(1.0, 0.86, 0.6) * (0.35 * exp(-d * 7.0)) * (1.0 - smoothstep(0.85, 1.0, t)); c = mix(c, vec3(1.0, 0.96, 0.84), smoothstep(0.052, 0.045, d));
	float nu = n(vec2(u.x * 5.0 + t * 3.0, u.y * 13.0)) * 0.6 + n(vec2(u.x * 11.0 + t * 5.0, u.y * 26.0)) * 0.4; c = mix(c, mix(vec3(1.0), baixo, 0.45), smoothstep(0.56, 0.78, nu) * smoothstep(0.55, 0.2, u.y) * 0.75);
	c += step(0.9975, h(floor(u * vec2(320.0, 180.0)))) * smoothstep(0.88, 1.0, t) * smoothstep(0.5, 0.2, u.y) * 0.8;
	vec4 p = texture(paisagem, u); vec3 lz = r4(t, vec3(1.0, 0.97, 0.90), vec3(1.0), vec3(0.95, 0.66, 0.55), vec3(0.24, 0.27, 0.45)); vec3 pc = p.rgb * lz;
	if (!OUTPUT_IS_SRGB) { vec3 lu = vec3(0.30, 0.59, 0.11); c = max(vec3(0.0), mix(vec3(dot(c, lu)), c, 1.50)); pc = max(vec3(0.0), mix(vec3(dot(pc, lu)), pc, 1.14)); } // o tom do computador lava o ceu
	c = mix(c, pc, p.a);
	vec2 fv = (u - vec2(0.4871, 0.4961)) * vec2(1.75, 1.0); float fr = length(fv); // o farol da ponta pisca de noite
	float fa = smoothstep(0.82, 0.96, t) * pow(max(0.0, sin(TIME * 1.15)), 20.0);
	vec3 farol = vec3(1.0, 0.86, 0.56) * fa * (1.6 * exp(-fr * 300.0) + 0.42 * exp(-fr * 46.0) + 0.30 * exp(-abs(fv.y) * 330.0 - abs(fv.x) * 14.0));
	ALBEDO = farol + c * mix(1.42, 0.62, smoothstep(0.84, 1.0, t)) + texture(luzes, u).rgb * smoothstep(0.80, 1.0, t) * 1.1; // compensa a exposicao da cena
}
