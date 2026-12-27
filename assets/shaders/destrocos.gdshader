shader_type spatial;
render_mode cull_back, diffuse_burley;

// Voxels soltos quando uma criatura morre (MultiMesh).
// Cor da instância = cor do voxel; INSTANCE_CUSTOM.x = brilho.

uniform float energia_brilho = 3.0;
global uniform float brilho_emissao;
varying float brilho;

void vertex() {
	brilho = INSTANCE_CUSTOM.x;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	EMISSION = COLOR.rgb * brilho * energia_brilho * brilho_emissao;
}
