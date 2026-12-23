shader_type spatial;
render_mode cull_disabled;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec3 y = mix(vec3(0.92, 0.69, 0.15), vec3(0.975, 0.80, 0.28), n(UV * vec2(12.0, 5.0)));
	y = mix(y, vec3(0.66, 0.70, 0.26), smoothstep(0.10, 0.0, UV.x) * 0.8); y = mix(y, vec3(0.40, 0.27, 0.14), step(0.88, n(UV * vec2(120.0, 30.0))) * 0.55 + smoothstep(0.022, 0.0, UV.x) * 0.8);
	vec3 d = mix(vec3(0.93, 0.86, 0.66), vec3(0.98, 0.93, 0.78), n(vec2(UV.x * 5.0, UV.y * 60.0)));
	if (FRONT_FACING) { ALBEDO = y; ROUGHNESS = 0.42; } else { ALBEDO = d; ROUGHNESS = 0.8; }
	SPECULAR = 0.4;
}
