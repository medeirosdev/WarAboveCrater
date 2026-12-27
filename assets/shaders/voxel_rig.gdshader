shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Material das criaturas: igual ao voxel.gdshader, mais BURACOS abertos pelos
// golpes (espada, flecha): até 4 esferas por parte, recortadas no grid dos
// voxels. Pelo buraco aparece o "miolo" escuro (faces de trás).

uniform float energia_brilho = 3.0;
global uniform float brilho_emissao;
instance uniform float flash = 0.0;
instance uniform vec4 aura = vec4(0.0);
instance uniform vec4 tinta = vec4(0.0);
// xyz = centro (espaço local da parte), w = raio (0 = sem buraco)
instance uniform vec4 buraco0 = vec4(0.0);
instance uniform vec4 buraco1 = vec4(0.0);
instance uniform vec4 buraco2 = vec4(0.0);
instance uniform vec4 buraco3 = vec4(0.0);
// xyz = deslocamento do grid, w = tamanho do voxel
instance uniform vec4 grade = vec4(0.0, 0.0, 0.0, 0.1);
// cor do miolo (sangue, pedra, gelo...)
instance uniform vec4 miolo = vec4(0.25, 0.03, 0.03, 1.0);

varying vec3 pos_local;
varying vec3 normal_local;

void vertex() {
	pos_local = VERTEX;
	normal_local = NORMAL;
}

bool furado(vec3 c, vec4 b) {
	return b.w > 0.0 && distance(c, b.xyz) < b.w;
}

void fragment() {
	float t = grade.w;
	vec3 dentro = pos_local - normal_local * t * 0.5;
	vec3 c = (floor((dentro - grade.xyz) / t) + 0.5) * t + grade.xyz;
	if (FRONT_FACING && (furado(c, buraco0) || furado(c, buraco1) || furado(c, buraco2) || furado(c, buraco3))) {
		discard;
	}
	if (!FRONT_FACING) {
		ALBEDO = miolo.rgb * 0.6;
		ROUGHNESS = 0.9;
		EMISSION = miolo.rgb * 0.25;
	} else {
		vec3 base = mix(COLOR.rgb, tinta.rgb * (0.4 + 1.6 * dot(COLOR.rgb, vec3(0.3, 0.59, 0.11))), tinta.a);
		ALBEDO = mix(mix(base, aura.rgb, aura.a * 0.35), vec3(1.0), flash * 0.8);
		ROUGHNESS = UV.y;
		SPECULAR = 0.45;
		EMISSION = COLOR.rgb * UV.x * energia_brilho * brilho_emissao + vec3(1.0, 0.92, 0.85) * flash * 1.2
			+ aura.rgb * aura.a * (0.6 + 1.4 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
	}
}
