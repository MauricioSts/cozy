shader_type spatial;
// Polpa da banana. COLOR.r = face cortada, UV2 = coordenada radial, COLOR.g = ponta com casca
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float fib = n(vec2(UV.x * 9.0, UV.y * 46.0)) * 0.6 + n(vec2(UV.x * 3.0, UV.y * 90.0)) * 0.4;
	vec3 c = mix(vec3(0.95, 0.83, 0.56), vec3(0.985, 0.91, 0.70), fib);
	if (COLOR.r > 0.5) {
		float r = length(UV2), a = atan(UV2.y, UV2.x); c = mix(vec3(0.985, 0.915, 0.72), vec3(0.95, 0.82, 0.54), smoothstep(0.55, 1.0, r));
		float raio = smoothstep(0.10, 0.0, abs(sin(a * 1.5))) * smoothstep(0.6, 0.2, r); c = mix(c, vec3(0.90, 0.78, 0.52), raio * 0.6 + n(UV2 * 14.0) * 0.12);
		float k = abs(sin(a * 1.5 + 1.57)); float s = smoothstep(0.07, 0.03, abs(r - 0.27)) * smoothstep(0.55, 0.9, sin(a * 13.0)) * smoothstep(0.2, 0.7, k); c = mix(c, vec3(0.36, 0.24, 0.14), s * 0.85);
	}
	vec3 y = mix(vec3(0.93, 0.70, 0.16), vec3(0.97, 0.79, 0.27), n(UV * vec2(12.0, 5.0))); y = mix(y, vec3(0.42, 0.27, 0.13), smoothstep(0.972, 0.99, UV.x) + step(0.86, n(UV * vec2(120.0, 30.0))) * 0.5);
	c = mix(c, y, COLOR.g * (1.0 - step(0.5, COLOR.r)));
	ALBEDO = c; ROUGHNESS = mix(0.48, 0.62, fib); SPECULAR = 0.35;
	EMISSION = c * 0.05; // falsa translucidez
}
