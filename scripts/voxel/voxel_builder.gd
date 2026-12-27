class_name VoxelBuilder
extends RefCounted
## Monta modelos voxel bloco a bloco e gera um ArrayMesh.
##
## Cada voxel guarda: cor, brilho (emissão) e rugosidade.
## A malha só gera as faces visíveis e aplica oclusão ambiente (AO) por vértice,
## o que dá o visual "diorama" dos modelos.
## Convenção: +Y para cima, +Z é a frente do modelo (Vector3.MODEL_FRONT).

const DIRECOES: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]
const CANTOS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
const AO_CURVA: Array[float] = [0.40, 0.60, 0.80, 1.0]
const RUGOSIDADE_PADRAO := 0.85

static var _material: ShaderMaterial

var tamanho: float
## Variação aleatória de tom por voxel (0 = cor chapada).
var variacao := 0.06
## Vector3i -> [Color, brilho: float, rugosidade: float]
var voxels: Dictionary = {}

## Partes articuladas (para animação). Todo voxel pertence à parte ativa
## no momento em que foi colocado. Sem chamar parte(), tudo fica em "corpo".
var dono: Dictionary = {}  # Vector3i -> nome da parte
var partes: Dictionary = {"corpo": {"pivo": Vector3.ZERO, "pai": "", "fase": 0.0}}
var ordem_partes: Array[String] = ["corpo"]
var parte_atual := "corpo"


func _init(tamanho_voxel := 0.1) -> void:
	tamanho = tamanho_voxel


# --- Partes -------------------------------------------------------------------

## Ativa (e cria, se preciso) uma parte. O pivô é em coordenadas de voxel
## (o voxel p ocupa o cubo [p, p+1]); `pai` é outra parte; `fase` defasa o
## movimento (ex.: perna esquerda 0, direita PI).
func parte(nome: String, pivo := Vector3.ZERO, pai := "", fase := 0.0) -> void:
	if not partes.has(nome):
		partes[nome] = {"pivo": pivo, "pai": pai, "fase": fase}
		ordem_partes.append(nome)
	parte_atual = nome


func voxels_da_parte(nome: String) -> Array:
	var lista := []
	for p: Vector3i in voxels:
		if dono[p] == nome:
			lista.append(p)
	return lista


# --- Primitivas ---------------------------------------------------------------

func por(p: Vector3i, cor: Color, brilho := 0.0, rug := RUGOSIDADE_PADRAO) -> void:
	voxels[p] = [cor, brilho, rug]
	dono[p] = parte_atual


func tirar(p: Vector3i) -> void:
	voxels.erase(p)
	dono.erase(p)


func tem(p: Vector3i) -> bool:
	return voxels.has(p)


func caixa(a: Vector3i, b: Vector3i, cor: Color, brilho := 0.0, rug := RUGOSIDADE_PADRAO) -> void:
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				por(Vector3i(x, y, z), cor, brilho, rug)


## Caixa + seu espelho no eixo X (o modelo é simétrico em torno de x = 0).
func caixa_espelho(a: Vector3i, b: Vector3i, cor: Color, brilho := 0.0, rug := RUGOSIDADE_PADRAO) -> void:
	caixa(a, b, cor, brilho, rug)
	caixa(Vector3i(-1 - a.x, a.y, a.z), Vector3i(-1 - b.x, b.y, b.z), cor, brilho, rug)


func esvaziar(a: Vector3i, b: Vector3i) -> void:
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				tirar(Vector3i(x, y, z))


func esfera(centro: Vector3, raio: float, cor: Color, brilho := 0.0, rug := RUGOSIDADE_PADRAO) -> void:
	for x in range(floori(centro.x - raio), ceili(centro.x + raio) + 1):
		for y in range(floori(centro.y - raio), ceili(centro.y + raio) + 1):
			for z in range(floori(centro.z - raio), ceili(centro.z + raio) + 1):
				if Vector3(x + 0.5, y + 0.5, z + 0.5).distance_to(centro) <= raio:
					por(Vector3i(x, y, z), cor, brilho, rug)


func elipsoide(centro: Vector3, raios: Vector3, cor: Color, brilho := 0.0, rug := RUGOSIDADE_PADRAO) -> void:
	for x in range(floori(centro.x - raios.x), ceili(centro.x + raios.x) + 1):
		for y in range(floori(centro.y - raios.y), ceili(centro.y + raios.y) + 1):
			for z in range(floori(centro.z - raios.z), ceili(centro.z + raios.z) + 1):
				var d := (Vector3(x + 0.5, y + 0.5, z + 0.5) - centro) / raios
				if d.length_squared() <= 1.0:
					por(Vector3i(x, y, z), cor, brilho, rug)


## Linha 3D de voxels (Bresenham simples por amostragem).
func linha(a: Vector3, b: Vector3, cor: Color, brilho := 0.0, rug := RUGOSIDADE_PADRAO) -> void:
	var passos := ceili(a.distance_to(b) * 2.0) + 1
	for i in passos:
		var p := a.lerp(b, float(i) / float(maxi(passos - 1, 1)))
		por(Vector3i(floori(p.x), floori(p.y), floori(p.z)), cor, brilho, rug)


## Cristal: coluna inclinada que afina até a ponta.
func cristal(base: Vector3, direcao: Vector3, comprimento: float, raio: float, cor: Color, brilho := 0.6) -> void:
	var dir := direcao.normalized()
	var t := 0.0
	while t <= comprimento:
		var r := raio * (1.0 - pow(t / comprimento, 1.6)) + 0.35
		esfera(base + dir * t, r, cor, brilho, 0.12)
		t += 0.5


# --- Pintura ------------------------------------------------------------------

func pintar(p: Vector3i, cor: Color, brilho := -1.0, rug := -1.0) -> void:
	if not voxels.has(p):
		return
	var d: Array = voxels[p]
	d[0] = cor
	if brilho >= 0.0:
		d[1] = brilho
	if rug >= 0.0:
		d[2] = rug


func exposto(p: Vector3i) -> bool:
	for n in DIRECOES:
		if not voxels.has(p + n):
			return true
	return false


## Cobre de gelo as superfícies expostas onde o ruído passa do limiar.
func geada(cor: Color, limiar: float, semente: int, so_topo := true, frequencia := 0.18) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = frequencia
	for p: Vector3i in voxels.keys():
		var livre := not voxels.has(p + Vector3i.UP) if so_topo else exposto(p)
		if livre and ruido.get_noise_3d(p.x, p.y, p.z) > limiar:
			pintar(p, cor.lerp(Color.WHITE, aleatorio(p, semente) * 0.25), -1.0, 0.25)


## Rachaduras brilhantes nas superfícies (veias de meteorito, líquen etc).
func veias(cor: Color, brilho: float, semente: int, espessura := 0.07, frequencia := 0.12) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = frequencia
	for p: Vector3i in voxels.keys():
		if exposto(p) and absf(ruido.get_noise_3d(p.x, p.y, p.z)) < espessura:
			pintar(p, cor, brilho)


## Valor pseudoaleatório estável (0..1) para uma posição.
static func aleatorio(p: Vector3i, semente := 0) -> float:
	return float(hash(Vector4i(p.x, p.y, p.z, semente)) & 0xFFFF) / 65535.0


# --- Malha --------------------------------------------------------------------

## Gera uma malha única (objetos estáticos). Base em y = 0, centro em x/z = 0.
func construir(centralizar := true) -> ArrayMesh:
	var desloc := _deslocamento() if centralizar else Vector3.ZERO
	return _malha("", desloc, Vector3.ZERO)


## Gera um rig animável: RigVoxel > Raiz > partes (Node3D no pivô) > malhas.
func construir_rig() -> RigVoxel:
	var desloc := _deslocamento()
	var rig := RigVoxel.new()
	var raiz := Node3D.new()
	raiz.name = "Raiz"
	rig.add_child(raiz)
	var nos := {}
	var pivos := {}
	for nome in ordem_partes:
		var info: Dictionary = partes[nome]
		var pivo_m: Vector3 = (info["pivo"] + desloc) * tamanho
		pivos[nome] = pivo_m
		var pai: String = info["pai"]
		var no_pai: Node3D = nos.get(pai, raiz)
		var no := Node3D.new()
		no.name = nome
		no.position = pivo_m - pivos.get(pai, Vector3.ZERO)
		no.set_meta("parte", nome)
		no.set_meta("fase", info["fase"])
		no_pai.add_child(no)
		nos[nome] = no
		_guardar_voxels(no, nome, desloc, pivo_m)
		var malha := _malha(nome, desloc, pivo_m)
		if malha.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = "Malha"
			mi.mesh = malha
			# material das criaturas (aceita buracos de golpes)
			mi.material_override = material_rig()
			var g := desloc * tamanho - pivo_m
			mi.set_instance_shader_parameter("grade", Vector4(g.x, g.y, g.z, tamanho))
			no.set_meta("grade", g)
			no.add_child(mi)
	rig.tamanho_voxel = tamanho
	return rig


## Guarda os voxels da superfície de cada parte (posição local e cor linear,
## com o brilho no alfa) para a criatura poder se despedaçar ao morrer.
func _guardar_voxels(no: Node3D, nome: String, desloc: Vector3, origem: Vector3) -> void:
	var posicoes := PackedVector3Array()
	var cores := PackedColorArray()
	for p: Vector3i in voxels:
		if dono[p] != nome or not exposto(p):
			continue
		var d: Array = voxels[p]
		var c: Color = (d[0] as Color).srgb_to_linear()
		c.a = d[1]
		posicoes.append((Vector3(p) + Vector3(0.5, 0.5, 0.5) + desloc) * tamanho - origem)
		cores.append(c)
	no.set_meta("voxels_pos", posicoes)
	no.set_meta("voxels_cor", cores)


func _deslocamento() -> Vector3:
	if voxels.is_empty():
		return Vector3.ZERO
	var mn := Vector3i(1 << 30, 1 << 30, 1 << 30)
	var mx := -mn
	for p: Vector3i in voxels:
		mn = mn.min(p)
		mx = mx.max(p)
	return Vector3(-(mn.x + mx.x + 1) * 0.5, -mn.y, -(mn.z + mx.z + 1) * 0.5)


## Malha de uma parte (ou de tudo, com filtro ""). Faces entre partes diferentes
## são mantidas, porque as partes se movem; a AO usa o modelo inteiro.
func _malha(filtro: String, desloc: Vector3, origem: Vector3) -> ArrayMesh:
	var malha := ArrayMesh.new()
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	for p: Vector3i in voxels:
		if filtro != "" and dono[p] != filtro:
			continue
		var dados: Array = voxels[p]
		var cor: Color = dados[0]
		var brilho: float = dados[1]
		var fator := 1.0 + (aleatorio(p, 7) - 0.5) * 2.0 * variacao
		var base := Color(cor.r * fator, cor.g * fator, cor.b * fator).srgb_to_linear()

		for n in DIRECOES:
			var viz := p + n
			if voxels.has(viz) and (filtro == "" or dono[viz] == filtro):
				continue
			var u: Vector3i
			var v: Vector3i
			if n.x != 0:
				u = Vector3i(0, 1, 0); v = Vector3i(0, 0, 1)
			elif n.y != 0:
				u = Vector3i(1, 0, 0); v = Vector3i(0, 0, 1)
			else:
				u = Vector3i(1, 0, 0); v = Vector3i(0, 1, 0)

			var centro := Vector3(p) + Vector3(0.5, 0.5, 0.5) + Vector3(n) * 0.5
			var i0 := verts.size()
			var aos: Array[int] = []
			for c in CANTOS:
				var s1 := voxels.has(p + n + u * c.x)
				var s2 := voxels.has(p + n + v * c.y)
				var sc := voxels.has(p + n + u * c.x + v * c.y)
				var ao := 0 if (s1 and s2) else 3 - (int(s1) + int(s2) + int(sc))
				aos.append(ao)
				var pos := centro + (Vector3(u) * c.x + Vector3(v) * c.y) * 0.5
				verts.append((pos + desloc) * tamanho - origem)
				normais.append(Vector3(n))
				var luz := 1.0 if brilho > 0.0 else AO_CURVA[ao]
				cores.append(Color(base.r * luz, base.g * luz, base.b * luz))
				uvs.append(Vector2(brilho, dados[2]))

			# Diagonal escolhida pela AO para evitar faixas estranhas.
			var quad: Array = [0, 1, 2, 0, 2, 3] if aos[0] + aos[2] >= aos[1] + aos[3] else [1, 2, 3, 1, 3, 0]
			# Godot usa sentido horário como face da frente.
			var a := verts[i0 + quad[0]]
			var b := verts[i0 + quad[1]]
			var cc := verts[i0 + quad[2]]
			var inverter := (b - a).cross(cc - a).dot(Vector3(n)) > 0.0
			for t in [0, 3]:
				if inverter:
					indices.append_array([i0 + quad[t], i0 + quad[t + 2], i0 + quad[t + 1]])
				else:
					indices.append_array([i0 + quad[t], i0 + quad[t + 1], i0 + quad[t + 2]])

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
	malha.surface_set_material(0, material())
	return malha


static var _material_rig: ShaderMaterial


static func material_rig() -> ShaderMaterial:
	if _material_rig == null:
		_material_rig = ShaderMaterial.new()
		_material_rig.shader = load("res://assets/shaders/voxel_rig.gdshader")
	return _material_rig


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://assets/shaders/voxel.gdshader")
	return _material
