shader_type spatial;
render_mode diffuse_lambert_wrap;
// Geleia de goiaba dentro do vidro
#include "ruido.gdshaderinc"
#include "massa.gdshaderinc"
uniform float cheio = 1.0;
uniform float nivel = 1.0;
varying vec3 q;
void vertex() { q = VERTEX * vec3(1.0, cheio * nivel, 1.0); }
void fragment() {
	vec3 c; float alt, ru; goiaba(q.xz * 1.4 + q.y * vec2(0.7, 1.1), 0.75, c, alt, ru);
	ALBEDO = c; ROUGHNESS = ru; SPECULAR = 0.5; NORMAL = bump(NORMAL, VERTEX, alt, 1.0); BACKLIGHT = vec3(0.40, 0.05, 0.04);
}
