// Tubo de malha fixa entortado aqui: nada e refeito no processador. VERTEX.xz = circulo, VERTEX.y = 0..1 no comprimento.
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2; uniform vec3 p3;
uniform float raio = 0.1;
vec3 curva(float t) { float u = 1.0 - t; return u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3; }
vec3 reta(float t) { float u = 1.0 - t; vec3 d = 3.0 * u * u * (p1 - p0) + 6.0 * u * t * (p2 - p1) + 3.0 * t * t * (p3 - p2); return length(d) < 1e-4 ? vec3(0.0, -1.0, 0.0) : normalize(d); }
void quadro(float t, out vec3 a, out vec3 b) { vec3 k = reta(t); a = normalize(cross(k, vec3(0.0, 0.0, 1.0) + k.yzx * 0.01)); b = cross(k, a); }
