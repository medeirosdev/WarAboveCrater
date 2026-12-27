shader_type canvas_item;

// Vinheta e granulação leve por cima da tela (menu e batalha).

uniform float forca = 0.55;
uniform float grao = 0.035;

float aleatorio(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	float v = smoothstep(0.35, 0.95, length(uv * vec2(1.15, 1.0)));
	float g = (aleatorio(SCREEN_UV * 1000.0 + fract(TIME) * 37.0) - 0.5) * grao;
	COLOR = vec4(vec3(g * 0.5), v * forca + abs(g));
}
