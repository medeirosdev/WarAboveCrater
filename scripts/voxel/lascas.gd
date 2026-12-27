class_name Lascas
extends MultiMeshInstance3D
## Voxels arrancados de uma criatura por um golpe (espada, flecha...):
## voam na direção do golpe, quicam no chão e somem. Um MultiMesh por golpe.

const VIDA := 1.6

var _pedacos: Array = []
var _t := 0.0
var _chao := 0.0
var _tam := 0.1


## itens: Array de [posição global, cor (alfa = brilho)]. `dir` = direção do golpe.
static func soltar(pai: Node, itens: Array, tamanho: float, dir: Vector3, forca: float, miolo: Color, chao := 0.0) -> void:
	if itens.is_empty() or pai == null:
		return
	var l := Lascas.new()
	l._tam = tamanho
	l._chao = chao
	var extra := mini(10, 3 + itens.size() / 3)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * tamanho
	mm.mesh = cubo
	mm.instance_count = itens.size() + extra
	var centro := Vector3.ZERO
	for it in itens:
		centro += it[0]
	centro /= itens.size()
	var d := Vector3(dir.x, 0, dir.z).normalized()
	for i in mm.instance_count:
		var pos: Vector3
		var cor: Color
		if i < itens.size():
			pos = itens[i][0]
			cor = itens[i][1]
		else:
			# miolo: lascas menores da cor de dentro (sangue, pedra, gelo...)
			pos = centro + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * tamanho
			cor = Color(miolo.r, miolo.g, miolo.b, 0.0)
		var v := d * randf_range(1.5, 3.5) * forca + (pos - centro).normalized() * randf_range(0.3, 1.2) \
			+ Vector3(randf_range(-0.6, 0.6), randf_range(1.0, 2.6), randf_range(-0.6, 0.6))
		l._pedacos.append({
			"pos": pos, "vel": v, "rot": Vector3.ZERO,
			"giro": Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14)),
			"esc": 1.0 if i < itens.size() else randf_range(0.4, 0.75),
		})
		mm.set_instance_color(i, Color(cor.r, cor.g, cor.b))
		mm.set_instance_custom_data(i, Color(cor.a, 0, 0, 0))
		mm.set_instance_transform(i, Transform3D(Basis(), pos))
	l.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/destrocos.gdshader")
	l.material_override = mat
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(l)
	l.top_level = true
	l.global_transform = Transform3D.IDENTITY


func _process(delta: float) -> void:
	_t += delta
	var some := clampf((_t - (VIDA - 0.5)) / 0.5, 0.0, 1.0)
	var mm := multimesh
	for i in _pedacos.size():
		var p: Dictionary = _pedacos[i]
		var vel: Vector3 = p["vel"]
		vel.y -= 9.8 * delta
		var pos: Vector3 = p["pos"] + vel * delta
		if pos.y < _chao + _tam * 0.5:
			pos.y = _chao + _tam * 0.5
			vel = Vector3(vel.x * 0.55, -vel.y * 0.3, vel.z * 0.55)
			p["giro"] = (p["giro"] as Vector3) * 0.5
		p["vel"] = vel
		p["pos"] = pos
		p["rot"] = (p["rot"] as Vector3) + (p["giro"] as Vector3) * delta
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(p["rot"]).scaled(Vector3.ONE * p["esc"] * (1.0 - some)), pos))
	if _t >= VIDA:
		queue_free()
