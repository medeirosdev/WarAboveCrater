shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Chão voxel: cor do vértice (já com AO) + textura procedural em pixel-art
// dentro de cada bloco (8x8 "pixels"), borda chanfrada entre blocos,
// cristais de neve que cintilam conforme o ângulo da câmera e gelo liso.
// UV.x = brilho (gelo/poça), UV.y = rugosidade.

uniform float voxel = 0.5;
uniform float pixels = 8.0;

varying vec3 wpos;
varying vec3 wnormal;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = NORMAL;
}

void fragment() {
	vec3 n = abs(wnormal);
	vec2 uv = n.y > 0.5 ? wpos.xz : (n.x > 0.5 ? wpos.zy : wpos.xy);
	vec2 cel = uv / voxel;
	vec2 f = fract(cel);
	vec2 bloco = floor(cel);
	vec2 sub = floor(cel * pixels);
	float r = h21(sub);
	float r2 = h21(sub * 0.5 + bloco * 3.1);
	vec3 base = COLOR.rgb;
	float luma = dot(base, vec3(0.3, 0.59, 0.11));
	float neve = smoothstep(0.42, 0.62, luma) * step(0.5, n.y);
	float gelo = UV.x;

	// variação em pixel-art (menor no gelo)
	float var = mix(0.16, 0.05, gelo);
	vec3 c = base * (1.0 - var * 0.5 + var * r);
	// pontinhos escuros (terra, pedrinhas) fora da neve e do gelo
	c *= 1.0 - step(0.93, r2) * 0.25 * (1.0 - neve) * (1.0 - gelo);
	// neve: leve tom azulado nos "pixels" mais baixos
	c = mix(c, c * vec3(0.9, 0.95, 1.05), neve * step(r, 0.3));

	// borda chanfrada de cada bloco
	float borda = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float chanfro = smoothstep(0.0, 0.07, borda);
	c *= mix(0.84, 1.0, chanfro);
	// gelo: riscos claros
	float risco = step(0.97, h21(floor(uv * 6.0 + vec2(floor(uv.y * 3.0), 0.0))));
	c = mix(c, c + vec3(0.15, 0.2, 0.25) * risco, gelo);

	// cintilar da neve: depende do ângulo de visão
	float faisca = step(0.9965, h21(floor(wpos.xz * 22.0) + floor(VIEW.xy * 9.0)));
	ALBEDO = c;
	ROUGHNESS = mix(UV.y, 0.12, gelo);
	SPECULAR = mix(0.3, 0.7, max(neve * 0.4, gelo));
	METALLIC = 0.0;
	EMISSION = vec3(0.9, 0.95, 1.0) * faisca * neve * 1.6;
}
