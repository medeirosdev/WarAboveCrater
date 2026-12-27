shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Anel do time sob cada unidade (MultiMesh: cor da instância = cor do time).

varying vec4 cor;

void vertex() {
	cor = COLOR;
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float d = length(c);
	float anel = smoothstep(0.74, 0.82, d) * (1.0 - smoothstep(0.92, 1.0, d));
	float miolo = (1.0 - smoothstep(0.0, 0.8, d)) * 0.16;
	ALBEDO = cor.rgb * 1.5;
	ALPHA = (anel * 0.85 + miolo) * cor.a;
}
