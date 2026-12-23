shader_type spatial;
render_mode cull_disabled;
uniform vec4 cor : source_color = vec4(0.93, 0.70, 0.30, 1.0);
uniform vec4 cor2 : source_color = vec4(0.93, 0.70, 0.30, 1.0);
uniform vec4 dentro : source_color = vec4(0.45, 0.32, 0.22, 1.0);
uniform float trama = 60.0;
uniform int padrao = 0; // 1 = xadrez
void fragment() {
	vec2 u = UV * trama; float w = 0.5 + 0.5 * sin(u.x * 6.283) * sin(u.y * 6.283);
	vec3 c = cor.rgb;
	if (padrao == 1) { vec2 q = floor(UV * 9.0); c = mix(cor.rgb, cor2.rgb, (mod(q.x, 2.0) + mod(q.y, 2.0)) * 0.5); }
	c *= 0.90 + 0.12 * w; if (!FRONT_FACING) c = padrao == 1 ? c * 0.96 : dentro.rgb * (0.90 + 0.12 * w);
	ALBEDO = c * COLOR.rgb; ROUGHNESS = 0.92; SPECULAR = 0.2;
}
