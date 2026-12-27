shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Zona de posicionamento (preparação): faixa translúcida com borda animada
// e linhas diagonais. "oculta" = zona do adversário coberta pela névoa.

uniform vec4 cor : source_color = vec4(0.24, 0.55, 1.0, 1.0);
uniform vec2 tamanho = vec2(80.0, 26.0);
uniform float oculta = 0.0;

void fragment() {
	vec2 p = UV * tamanho;
	float borda = min(min(p.x, tamanho.x - p.x), min(p.y, tamanho.y - p.y));
	float linha = 1.0 - smoothstep(0.08, 0.22, borda);
	float pulso = 0.6 + 0.4 * sin(TIME * 2.4);
	float diag = step(0.85, fract((p.x + p.y) * 0.25 - TIME * 0.15));
	vec3 c = cor.rgb;
	float a = 0.07 + diag * 0.05 + linha * 0.75 * pulso;
	if (oculta > 0.5) {
		c = mix(vec3(0.05, 0.06, 0.09), cor.rgb, 0.15);
		a = 0.55 + linha * 0.4;
	}
	ALBEDO = c;
	ALPHA = a;
}
