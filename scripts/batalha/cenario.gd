class_name Cenario
extends Node3D
## O campo de batalha: terreno voxel nevado, morros em volta, pinheiros,
## pedras, ruínas, estandartes, o meteoro ao longe, céu, luz e neve.
## Só visual: a simulação considera o campo plano (y = 0).
## Usado pelo menu (fundo) e pela batalha.

const V := 0.5                      # tamanho do voxel do terreno (m)
const EXT_X := 72.0                 # metade do terreno em x (m)
const EXT_Z := 62.0
const CAMPO_X := 42.0               # área plana (onde as tropas lutam)
const CAMPO_Z := 32.0
const CHUNK := 40                   # colunas por chunk

const NEVE := Color("#e3ecf4")
const NEVE_SOMBRA := Color("#c9d6e4")
const GRAMA := Color("#56654a")
const GRAMA_ESC := Color("#3f4d39")
const TERRA := Color("#6b5a4b")
const ROCHA := Color("#6c727c")
const ROCHA_ESC := Color("#4b505a")

var semente := 7
var _ruido_alt := FastNoiseLite.new()
var _ruido_cor := FastNoiseLite.new()
var _ruido_det := FastNoiseLite.new()
var _neve: GPUParticles3D
var _alvo_neve: Node3D
var sol: DirectionalLight3D
var ambiente: WorldEnvironment


func construir(s: int = 7, com_neve := true) -> void:
	semente = s
	_ruido_alt.seed = s
	_ruido_alt.frequency = 0.035
	_ruido_alt.fractal_octaves = 4
	_ruido_cor.seed = s + 11
	_ruido_cor.frequency = 0.06
	_ruido_det.seed = s + 23
	_ruido_det.frequency = 0.45
	_criar_ambiente()
	_criar_terreno()
	_criar_pinheiros()
	_criar_pedras()
	_criar_ruinas()
	_criar_estandartes()
	_criar_meteoro()
	if com_neve:
		_criar_neve()


func seguir(no: Node3D) -> void:
	_alvo_neve = no


func _process(_delta: float) -> void:
	if _neve and is_instance_valid(_alvo_neve):
		_neve.global_position = _alvo_neve.global_position + Vector3(0, 12, 0)


# --- Altura ---------------------------------------------------------------------

## Altura do terreno em voxels (inteiro) na coluna (i, j).
func _h(i: int, j: int) -> int:
	var x := (i + 0.5) * V
	var z := (j + 0.5) * V
	var dx := maxf(0.0, absf(x) - CAMPO_X)
	var dz := maxf(0.0, absf(z) - CAMPO_Z)
	var d := sqrt(dx * dx + dz * dz)
	if d <= 0.0:
		return 0
	var n := (_ruido_alt.get_noise_2d(x, z) + 1.0) * 0.5
	var alt := d * 0.32 + n * (1.0 + d * 0.22) * 3.0 - 0.6
	return maxi(0, int(alt / V))


## Altura do chão em metros num ponto (para colocar enfeites).
func altura(x: float, z: float) -> float:
	return _topo(floori(x / V), floori(z / V))


# --- Terreno --------------------------------------------------------------------

static var _mat_terreno: ShaderMaterial


static func material_terreno() -> ShaderMaterial:
	if _mat_terreno == null:
		_mat_terreno = ShaderMaterial.new()
		_mat_terreno.shader = load("res://assets/shaders/terreno.gdshader")
		_mat_terreno.set_shader_parameter("voxel", V)
	return _mat_terreno


func _criar_terreno() -> void:
	var ni := int(EXT_X * 2.0 / V)
	var nj := int(EXT_Z * 2.0 / V)
	var i0 := -ni / 2
	var j0 := -nj / 2
	# alturas (em metros, já com o micro-relevo) com borda de 1 coluna
	var alturas := {}
	for i in range(i0 - 1, i0 + ni + 1):
		for j in range(j0 - 1, j0 + nj + 1):
			alturas[Vector2i(i, j)] = _topo(i, j)
	for ci in range(0, ni, CHUNK):
		for cj in range(0, nj, CHUNK):
			var malha := _malha_chunk(i0 + ci, j0 + cj, mini(CHUNK, ni - ci), mini(CHUNK, nj - cj), alturas)
			var mi := MeshInstance3D.new()
			mi.mesh = malha
			mi.name = "Chunk_%d_%d" % [ci, cj]
			add_child(mi)
	_criar_tufos()


## Altura do topo da coluna em metros. No campo, blocos de neve sobem um
## pouquinho (0 a 6 cm) para o chão ter relevo sem atrapalhar as tropas.
func _topo(i: int, j: int) -> float:
	var h := _h(i, j)
	if h > 0:
		return h * V
	var x := (i + 0.5) * V
	var z := (j + 0.5) * V
	var tipo := _tipo_chao(x, z)
	if tipo == "gelo" or tipo == "lama":
		return 0.0
	var r := VoxelBuilder.aleatorio(Vector3i(i, 0, j), 9)
	var n := _ruido_det.get_noise_2d(x * 0.4, z * 0.4)
	return snappedf(clampf(n * 0.05 + r * 0.035, 0.0, 0.06), 0.02)


## Tipo de chão no campo plano: neve, pisada, grama, lama, gelo.
func _tipo_chao(x: float, z: float) -> String:
	var n := _ruido_cor.get_noise_2d(x, z)
	var poca := _ruido_alt.get_noise_2d(x * 2.3 + 100.0, z * 2.3)
	if poca > 0.42:
		return "gelo"
	# faixa pisoteada no meio do campo, onde os exércitos se chocam
	var meio := absf(z) + _ruido_det.get_noise_2d(x * 0.15, 3.0) * 4.0
	if meio < 5.0 and n > -0.2:
		return "lama" if n > 0.25 else "pisada"
	if n > 0.33:
		return "grama"
	if n < -0.45:
		return "pisada"
	return "neve"


func _cor_topo(i: int, j: int, h: int, inclinado: bool) -> Array:
	var x := (i + 0.5) * V
	var z := (j + 0.5) * V
	var det := _ruido_det.get_noise_2d(x, z) * 0.5 + 0.5
	var r := VoxelBuilder.aleatorio(Vector3i(i, h, j), 3)
	var c: Color
	var gelo := 0.0
	var rug := 0.9
	if h > 0:
		if inclinado and h > 2:
			c = ROCHA.lerp(ROCHA_ESC, det)
		else:
			c = NEVE.lerp(NEVE_SOMBRA, clampf(det * 0.7, 0.0, 1.0))
	else:
		match _tipo_chao(x, z):
			"gelo":
				c = Color("#a9d4ea").lerp(Color("#7fb6d6"), det)
				gelo = 1.0
				rug = 0.1
			"lama":
				c = Color("#5a4a3e").lerp(Color("#3f342c"), det)
				rug = 0.6
			"pisada":
				c = NEVE_SOMBRA.lerp(Color("#8f8a86"), 0.35 + det * 0.3)
			"grama":
				c = GRAMA.lerp(Color("#7a7a4e"), det * 0.6)
				if r > 0.7:
					c = c.lerp(NEVE, 0.55)
			_:
				c = NEVE.lerp(NEVE_SOMBRA, clampf(det * 0.8 - 0.1, 0.0, 1.0))
				if r > 0.985:
					c = ROCHA
	var fator := 1.0 + (r - 0.5) * 0.06
	return [Color(c.r * fator, c.g * fator, c.b * fator), gelo, rug]


func _malha_chunk(ia: int, ja: int, ni: int, nj: int, alturas: Dictionary) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var ao_curva: Array[float] = [0.55, 0.72, 0.87, 1.0]
	var cantos := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
	for i in range(ia, ia + ni):
		for j in range(ja, ja + nj):
			var y: float = alturas[Vector2i(i, j)]
			var h := int(round(y / V)) if y >= V * 0.5 else 0
			var yn: float = alturas[Vector2i(i, j - 1)]
			var ys: float = alturas[Vector2i(i, j + 1)]
			var yo: float = alturas[Vector2i(i - 1, j)]
			var yl: float = alturas[Vector2i(i + 1, j)]
			var inclinado := maxf(maxf(yn, ys), maxf(yo, yl)) - y >= 2 * V - 0.01 or y - minf(minf(yn, ys), minf(yo, yl)) >= 2 * V - 0.01
			var info := _cor_topo(i, j, h, inclinado)
			var cor: Color = (info[0] as Color).srgb_to_linear()
			var x0 := i * V
			var z0 := j * V
			var base := verts.size()
			var aos: Array[int] = []
			for c: Vector2i in cantos:
				var sx := 1 if c.x == 1 else -1
				var sz := 1 if c.y == 1 else -1
				var s1: bool = alturas.get(Vector2i(i + sx, j), y) > y + V * 0.5
				var s2: bool = alturas.get(Vector2i(i, j + sz), y) > y + V * 0.5
				var sc: bool = alturas.get(Vector2i(i + sx, j + sz), y) > y + V * 0.5
				var ao := 0 if (s1 and s2) else 3 - (int(s1) + int(s2) + int(sc))
				aos.append(ao)
				verts.append(Vector3(x0 + c.x * V, y, z0 + c.y * V))
				normais.append(Vector3.UP)
				var l: float = ao_curva[ao]
				cores.append(Color(cor.r * l, cor.g * l, cor.b * l))
				uvs.append(Vector2(info[1], info[2]))
			if aos[0] + aos[2] >= aos[1] + aos[3]:
				indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
			else:
				indices.append_array([base + 1, base + 2, base + 3, base + 1, base + 3, base])
			# laterais onde o vizinho é mais baixo: uma faixa por voxel inteiro,
			# e uma faixa fina para o micro-relevo do campo
			for lado in [[Vector3(0, 0, -1), yn], [Vector3(0, 0, 1), ys], [Vector3(-1, 0, 0), yo], [Vector3(1, 0, 0), yl]]:
				var n: Vector3 = lado[0]
				var y2: float = lado[1]
				if y2 >= y - 0.001:
					continue
				if y - y2 < V * 0.5:
					_face_lateral(verts, normais, cores, uvs, indices, i, j, y2, y, n, 1, 0)
					continue
				var k := int(round(y2 / V)) if y2 >= V * 0.5 else 0
				var ybase := y2
				while ybase < y - 0.001:
					var ytopo := minf(y, (k + 1) * V)
					if ytopo <= ybase + 0.001:
						k += 1
						continue
					_face_lateral(verts, normais, cores, uvs, indices, i, j, ybase, ytopo, n, int(round((y - ytopo) / V)) + 1, k)
					ybase = ytopo
					k += 1
	var malha := ArrayMesh.new()
	if verts.is_empty():
		return malha
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	malha.surface_set_material(0, material_terreno())
	return malha


func _face_lateral(verts: PackedVector3Array, normais: PackedVector3Array, cores: PackedColorArray, uvs: PackedVector2Array, indices: PackedInt32Array, i: int, j: int, y0: float, y1: float, n: Vector3, profundidade: int, k: int) -> void:
	var x0 := i * V
	var z0 := j * V
	var p: Array[Vector3]
	if n.z < 0:
		p = [Vector3(x0, y0, z0), Vector3(x0 + V, y0, z0), Vector3(x0 + V, y1, z0), Vector3(x0, y1, z0)]
	elif n.z > 0:
		p = [Vector3(x0 + V, y0, z0 + V), Vector3(x0, y0, z0 + V), Vector3(x0, y1, z0 + V), Vector3(x0 + V, y1, z0 + V)]
	elif n.x < 0:
		p = [Vector3(x0, y0, z0 + V), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z0 + V)]
	else:
		p = [Vector3(x0 + V, y0, z0), Vector3(x0 + V, y0, z0 + V), Vector3(x0 + V, y1, z0 + V), Vector3(x0 + V, y1, z0)]
	var det := VoxelBuilder.aleatorio(Vector3i(i, k, j), 5)
	var c: Color
	if profundidade == 1:
		c = NEVE_SOMBRA.lerp(NEVE, det * 0.5)    # a camada de cima é neve
	else:
		c = ROCHA.lerp(ROCHA_ESC, det).lerp(TERRA, 0.15 if det > 0.7 else 0.0)
	c = c.srgb_to_linear()
	var base := verts.size()
	for q in 4:
		verts.append(p[q])
		normais.append(n)
		var l := 0.8 if q < 2 else 1.0
		cores.append(Color(c.r * l, c.g * l, c.b * l))
		uvs.append(Vector2(0.0, 0.95))
	var a := p[0]
	var b := p[1]
	var cc := p[2]
	if (b - a).cross(cc - a).dot(n) > 0.0:
		indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	else:
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## Tufos de capim seco e pedrinhas no campo (só enfeite).
func _criar_tufos() -> void:
	var malhas: Array = []
	for variante in 3:
		var v := VoxelBuilder.new(0.06)
		var rng := RandomNumberGenerator.new()
		rng.seed = 50 + variante
		var cor := Color("#8b8a55").lerp(Color("#5f6b45"), variante * 0.4)
		for f in 7:
			var bx := rng.randi_range(-2, 2)
			var bz := rng.randi_range(-2, 2)
			var alto := rng.randi_range(3, 7)
			for y in alto:
				v.por(Vector3i(bx + (y / 3) * (1 if f % 2 == 0 else -1), y, bz), cor.lerp(Color("#c9c08a"), float(y) / alto * 0.5))
		malhas.append(v.construir(false))
	var pedra := VoxelBuilder.new(0.08)
	pedra.elipsoide(Vector3.ZERO, Vector3(2.2, 1.2, 1.8), ROCHA)
	pedra.geada(Color("#eef4fa"), 0.2, 3, true, 0.5)
	malhas.append(pedra.construir(false))
	var rng := RandomNumberGenerator.new()
	rng.seed = semente * 17 + 5
	var listas: Array = [[], [], [], []]
	for n in 900:
		var x := rng.randf_range(-CAMPO_X, CAMPO_X)
		var z := rng.randf_range(-CAMPO_Z, CAMPO_Z)
		var tipo := _tipo_chao(x, z)
		if tipo == "gelo" or tipo == "lama":
			continue
		var k := rng.randi() % 3 if (tipo == "grama" or rng.randf() < 0.25) else 3
		if tipo == "neve" and rng.randf() < 0.6:
			continue
		var y := _topo(floori(x / V), floori(z / V))
		listas[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), Vector3(x, y, z)))
	for k in 4:
		if listas[k].is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malhas[k]
		mm.instance_count = listas[k].size()
		for n in listas[k].size():
			mm.set_instance_transform(n, listas[k][n])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


# --- Enfeites -------------------------------------------------------------------

func _pinheiro(variante: int) -> ArrayMesh:
	var v := VoxelBuilder.new(0.25)
	var tronco := Color("#4a3426")
	var folha := Color("#2c4636").lerp(Color("#24392f"), variante * 0.3)
	var alto := 14 + variante * 4
	v.caixa(Vector3i(-1, 0, -1), Vector3i(0, alto, 0), tronco)
	var camadas := 4 + variante
	for c in camadas:
		var y0 := 3 + c * 3 + variante
		var raio := 5.5 - c * (4.0 / camadas)
		for dy in 4:
			var r := raio - dy * 1.1
			if r < 0.6:
				continue
			for x in range(-ceili(r), ceili(r) + 1):
				for z in range(-ceili(r), ceili(r) + 1):
					if x * x + z * z <= r * r:
						v.por(Vector3i(x, y0 + dy, z), folha)
	v.por(Vector3i(0, alto + 1, 0), folha)
	v.geada(Color("#eef4fa"), 0.15, variante * 7 + 1, true, 0.3)
	return v.construir(false)


func _espalhar(malhas: Array, quantidade: int, dentro_min: float, escala_min: float, escala_max: float, sem: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente * 131 + sem
	var por_malha: Array = []
	for m in malhas:
		por_malha.append([])
	var tentativas := 0
	while tentativas < quantidade * 6 and por_malha.reduce(func(acc, l): return acc + l.size(), 0) < quantidade:
		tentativas += 1
		var x := rng.randf_range(-EXT_X + 2.0, EXT_X - 2.0)
		var z := rng.randf_range(-EXT_Z + 2.0, EXT_Z - 2.0)
		var dx := maxf(0.0, absf(x) - CAMPO_X)
		var dz := maxf(0.0, absf(z) - CAMPO_Z)
		if sqrt(dx * dx + dz * dz) < dentro_min:
			continue
		var k := rng.randi() % malhas.size()
		var esc := rng.randf_range(escala_min, escala_max)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * esc), Vector3(x, altura(x, z) - 0.05, z))
		por_malha[k].append(xf)
	for k in malhas.size():
		var lista: Array = por_malha[k]
		if lista.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malhas[k]
		mm.instance_count = lista.size()
		for n in lista.size():
			mm.set_instance_transform(n, lista[n])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


func _criar_pinheiros() -> void:
	_espalhar([_pinheiro(0), _pinheiro(1), _pinheiro(2)], 320, 3.0, 0.8, 1.5, 1)


func _pedra(variante: int) -> ArrayMesh:
	var v := VoxelBuilder.new(0.25)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + variante
	var cor := ROCHA.lerp(ROCHA_ESC, rng.randf())
	for n in 3:
		v.elipsoide(Vector3(rng.randf_range(-2, 2), 1.0 + n, rng.randf_range(-2, 2)), Vector3(rng.randf_range(2.5, 4.5), rng.randf_range(1.8, 3.2), rng.randf_range(2.5, 4.5)), cor)
	v.geada(Color("#eef4fa"), 0.1, variante, true, 0.25)
	return v.construir(false)


func _criar_pedras() -> void:
	_espalhar([_pedra(0), _pedra(1), _pedra(2), _pedra(3)], 70, 1.0, 0.7, 1.8, 2)


func _criar_ruinas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente * 7 + 3
	var pedra := Color("#7d8088")
	var pedra_esc := Color("#5d6069")
	var pontos := [Vector2(-50, -20), Vector2(52, 14), Vector2(-30, 41), Vector2(34, -42), Vector2(-56, 30), Vector2(58, -30)]
	for p: Vector2 in pontos:
		var v := VoxelBuilder.new(0.25)
		var largura := rng.randi_range(10, 18)
		for x in largura:
			var alto := rng.randi_range(4, 16) if rng.randf() < 0.8 else 2
			for y in alto:
				for z in 3:
					if rng.randf() < 0.94:
						v.por(Vector3i(x, y, z), pedra if (x + y) % 3 else pedra_esc)
		# pilar
		var px := rng.randi_range(0, largura - 3)
		v.caixa(Vector3i(px, 0, 4), Vector3i(px + 2, rng.randi_range(12, 22), 6), pedra_esc)
		v.geada(Color("#eef4fa"), 0.12, int(p.x), true, 0.3)
		var mi := MeshInstance3D.new()
		mi.mesh = v.construir(false)
		add_child(mi)
		mi.position = Vector3(p.x, altura(p.x, p.y) - 0.1, p.y)
		mi.rotation.y = rng.randf() * TAU


func _criar_estandartes() -> void:
	for time in 2:
		var cor := Times.cor(time)
		var z := -CAMPO_Z - 1.5 if time == 0 else CAMPO_Z + 1.5
		for k in 5:
			var x := -24.0 + k * 12.0
			var v := VoxelBuilder.new(0.15)
			v.caixa(Vector3i(0, 0, 0), Vector3i(0, 34, 0), Color("#3b2c22"))
			v.caixa(Vector3i(-1, 34, -1), Vector3i(1, 35, 1), Color("#d4a94a"), 0.4)
			for y in range(18, 33):
				var largura := 9 if y > 20 else 9 - (21 - y) * 2
				for x2 in range(1, maxi(2, largura)):
					var c := cor.darkened(0.15) if (y + x2) % 5 == 0 else cor
					v.por(Vector3i(x2, y, 0), c)
			# emblema
			v.caixa(Vector3i(4, 26, 0), Vector3i(5, 28, 0), Color("#f2e4c0"), 0.2)
			var mi := MeshInstance3D.new()
			mi.mesh = v.construir(false)
			add_child(mi)
			mi.position = Vector3(x, 0, z)
			mi.rotation.y = PI * 0.5 if time == 0 else -PI * 0.5


func _criar_meteoro() -> void:
	var v := VoxelBuilder.new(0.6)
	v.elipsoide(Vector3.ZERO, Vector3(9, 7, 8), Color("#2a2426"))
	v.elipsoide(Vector3(4, 3, 2), Vector3(5, 4, 4), Color("#352b2b"))
	v.veias(Color("#ff6a1a"), 1.6, 41, 0.08, 0.14)
	var mi := MeshInstance3D.new()
	mi.mesh = v.construir()
	add_child(mi)
	var pos := Vector3(-18.0, 0.0, EXT_Z + 28.0)
	pos.y = 2.0
	mi.position = pos
	mi.rotation = Vector3(0.3, 0.8, 0.2)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ff7a2a")
	luz.light_energy = 6.0
	luz.omni_range = 40.0
	luz.position = pos + Vector3(0, 6, -6)
	add_child(luz)


func _criar_neve() -> void:
	_neve = GPUParticles3D.new()
	_neve.amount = 2600
	_neve.lifetime = 9.0
	_neve.preprocess = 9.0
	_neve.visibility_aabb = AABB(Vector3(-50, -30, -50), Vector3(100, 50, 100))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(45, 2, 45)
	pm.direction = Vector3(0.3, -1, 0.15)
	pm.spread = 15.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0.4, -0.6, 0.2)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	_neve.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0.85)
	q.material = mat
	_neve.draw_pass_1 = q
	add_child(_neve)


# --- Céu, luz, pós-processamento -------------------------------------------------

func _criar_ambiente() -> void:
	var ceu_mat := ProceduralSkyMaterial.new()
	ceu_mat.sky_top_color = Color("#22324d")
	ceu_mat.sky_horizon_color = Color("#a3b3c4")
	ceu_mat.sky_curve = 0.12
	ceu_mat.ground_horizon_color = Color("#a3b3c4")
	ceu_mat.ground_bottom_color = Color("#2b3545")
	ceu_mat.sun_angle_max = 25.0
	ceu_mat.sun_curve = 0.08
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.8
	env.fog_enabled = true
	env.fog_light_color = Color("#a9b9cb")
	env.fog_light_energy = 0.9
	env.fog_density = 0.0055
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	ambiente = WorldEnvironment.new()
	ambiente.environment = env
	add_child(ambiente)

	sol = DirectionalLight3D.new()
	sol.light_color = Color("#ffe1c2")
	sol.light_energy = 1.35
	sol.rotation_degrees = Vector3(-30, -38, 0)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 130.0
	sol.directional_shadow_blend_splits = true
	sol.shadow_blur = 1.2
	add_child(sol)
	var preenchimento := DirectionalLight3D.new()
	preenchimento.light_color = Color("#8fb0ff")
	preenchimento.light_energy = 0.28
	preenchimento.rotation_degrees = Vector3(-50, 140, 0)
	add_child(preenchimento)
