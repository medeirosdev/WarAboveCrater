extends SceneTree
## Mede altura e largura de cada criatura (para o raio de colisão).
## godot --headless --path . --script tools/medir_unidades.gd

func _init() -> void:
	for nome in ["explorador", "goblin_catador", "goblin_xama", "vigia_congelado", "carregador_corrente", "cao_geada", "mago_gelo", "golem_gelo", "golem_meteorito", "aranha_cristal", "acolito_meteoro"]:
		var v: VoxelBuilder = CriaturasVoxel.builder(nome)
		var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
		var mx := -mn
		for p: Vector3i in v.voxels:
			mn = mn.min(p)
			mx = mx.max(p)
		var t := (mx - mn + Vector3i.ONE)
		var cab: Vector3 = v.partes.get("cabeca", {}).get("pivo", Vector3.ZERO)
		print("%s: L=%.2f A=%.2f P=%.2f  cabeca_y=%.2f partes=%s" % [nome, t.x * v.tamanho, t.y * v.tamanho, t.z * v.tamanho, (cab.y - mn.y) * v.tamanho, v.ordem_partes])
	quit()
