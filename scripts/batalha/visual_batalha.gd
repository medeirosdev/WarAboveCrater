class_name VisualBatalha
extends Node3D
## Desenha a simulação: um RigVoxel por unidade, anéis do time no chão,
## projéteis, golpes que arrancam voxels (buracos + lascas) e mortes em que
## a criatura se despedaça em bloquinhos (RigVoxel do BeneathTheCrater).
## Só LÊ a simulação: pode usar float e randf() à vontade.

signal possuido(peer: int, id: int)
signal solto(peer: int, id: int)
signal heroi_caiu(peer: int, id: int)
signal abate(fonte: int, alvo: int)
signal tremor(pos: Vector3, forca: float)
signal fim(vencedor: int)

const MM := 0.001
const MIOLO := {
	"golem_gelo": Color("#9fdcff"), "vigia_congelado": Color("#9fdcff"), "cao_geada": Color("#9fdcff"),
	"golem_meteorito": Color("#ff7a2a"), "aranha_cristal": Color("#c77dff"), "acolito_meteoro": Color("#c08cff"),
}
const COR_PROJ := {
	"goblin_xama": Color("#7dff6a"), "mago_gelo": Color("#8fe3ff"), "acolito_meteoro": Color("#ff8a2a"),
}

var sim: BatalhaSim
var rigs: Array = []                 # id -> RigVoxel (ou null)
var _angulos: PackedFloat32Array
var _aneis: MultiMeshInstance3D
var _projeteis: Dictionary = {}      # id -> Node3D
var _luzes_proj := 0
## id escondido (cabeça) por estar em 1ª pessoa
var oculto := -1
var mostrar_aneis := true


func iniciar(s: BatalhaSim) -> void:
	sim = s
	limpar()
	_angulos.resize(sim.unidades.size())
	for u in sim.unidades:
		var r := Modelos.soldado(u.tipo, u.time)
		add_child(r)
		r.position = Vector3(u.x * MM, 0, u.z * MM)
		_angulos[u.id] = Fixo.para_rad(u.yaw)
		r.rotation.y = _angulos[u.id]
		r.acao_terminou.connect(_rig_terminou.bind(u.id))
		rigs.append(r)
	_criar_aneis()


func limpar() -> void:
	for r in rigs:
		if is_instance_valid(r):
			r.queue_free()
	rigs.clear()
	for p in _projeteis.values():
		if is_instance_valid(p):
			p.queue_free()
	_projeteis.clear()
	_luzes_proj = 0
	if is_instance_valid(_aneis):
		_aneis.queue_free()


func posicao(id: int, alpha: float) -> Vector3:
	var u := sim.unidades[id]
	return Vector3(lerpf(u.px, u.x, alpha) * MM, 0.0, lerpf(u.pz, u.z, alpha) * MM)


func rig(id: int) -> RigVoxel:
	if id < 0 or id >= rigs.size():
		return null
	var r = rigs[id]
	return r if is_instance_valid(r) else null


## Unidade viva mais perto de um ponto do chão (para clicar/assumir).
func unidade_perto(ponto: Vector3, raio: float, time := -1) -> int:
	var melhor := -1
	var melhor_d := raio
	for u in sim.unidades:
		if not u.viva or (time >= 0 and u.time != time):
			continue
		var d: float = Vector2(u.x * MM - ponto.x, u.z * MM - ponto.z).length() - float(u.f["raio"]) * MM * 0.5
		if d < melhor_d:
			melhor_d = d
			melhor = u.id
	return melhor


func atualizar(alpha: float, delta: float) -> void:
	if sim == null:
		return
	var mm := _aneis.multimesh if is_instance_valid(_aneis) else null
	for u in sim.unidades:
		var r := rig(u.id)
		if r == null:
			continue
		if not u.viva:
			continue
		r.position = posicao(u.id, alpha)
		var alvo_ang := Fixo.para_rad(u.yaw)
		_angulos[u.id] = lerp_angle(_angulos[u.id], alvo_ang, minf(1.0, delta * 14.0))
		r.rotation.y = _angulos[u.id]
		if r.andando != u.movendo:
			r.tocar(RigVoxel.Estado.ANDAR if u.movendo else RigVoxel.Estado.PARADO)
		r.cadencia = float(u.f["vel"]) / 150.0 * (0.6 if u.lento > 0 else 1.0)
		if mm:
			var esc: float = u.f["raio"] * MM * 2.3
			mm.set_instance_transform(u.id, Transform3D(Basis.from_scale(Vector3(esc, 1, esc)), r.position + Vector3(0, 0.03, 0)))
	_atualizar_projeteis(alpha, delta)


func _criar_aneis() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/anel_time.gdshader")
	q.material = mat
	mm.mesh = q
	mm.instance_count = sim.unidades.size()
	for u in sim.unidades:
		var c := Times.cor(u.time)
		mm.set_instance_color(u.id, Color(c.r, c.g, c.b, 1.0))
		var esc: float = u.f["raio"] * MM * 2.3
		mm.set_instance_transform(u.id, Transform3D(Basis.from_scale(Vector3(esc, 1, esc)), Vector3(u.x * MM, 0.03, u.z * MM)))
	_aneis = MultiMeshInstance3D.new()
	_aneis.multimesh = mm
	_aneis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aneis.visible = mostrar_aneis
	add_child(_aneis)


func _esconder_anel(id: int) -> void:
	if is_instance_valid(_aneis):
		_aneis.multimesh.set_instance_transform(id, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))


func _rig_terminou(estado: int, id: int) -> void:
	if estado == RigVoxel.Estado.MORRER:
		var r := rig(id)
		if r:
			r.queue_free()
		rigs[id] = null


# --- Eventos de cada tick ------------------------------------------------------

func processar(eventos: Array) -> void:
	for e: Array in eventos:
		match e[0]:
			"ataque": _ev_ataque(e[1])
			"dano": _ev_dano(e[1], e[2], e[3], e[4])
			"morte": _ev_morte(e[1], e[2], e[3], e[4])
			"proj": _ev_proj(e[1], e[2])
			"proj_fim": _ev_proj_fim(e[1], e[2], e[3], e[4], e[5])
			"impacto_area": _ev_area(e[1], e[2], e[3], e[4])
			"possuir": possuido.emit(e[1], e[2])
			"soltar": solto.emit(e[1], e[2])
			"heroi_caiu": heroi_caiu.emit(e[1], e[2])
			"fim": fim.emit(e[1])


func _ev_ataque(id: int) -> void:
	var r := rig(id)
	if r == null:
		return
	var u := sim.unidades[id]
	r.tocar(RigVoxel.Estado.MAGIA if u.f["magia"] else RigVoxel.Estado.ATACAR)
	if randf() < 0.35:
		var som := "golpe"
		if u.tipo.begins_with("goblin") and randf() < 0.3:
			som = "goblin"
		elif u.tipo.begins_with("golem"):
			som = "golem"
		elif u.tipo == "aranha_cristal":
			som = "aranha"
		Som.tocar(som, r.global_position, -8.0)


func _ev_dano(alvo: int, fonte: int, dano: int, ang: int) -> void:
	var r := rig(alvo)
	if r == null:
		return
	var u := sim.unidades[alvo]
	var dir := Vector3(sin(Fixo.para_rad(ang)), 0, cos(Fixo.para_rad(ang)))
	var esc: float = u.f["escala"]
	var ponto: Vector3 = r.global_position + Vector3(0, randf_range(0.6, 1.2) * esc, 0) - dir * float(u.f["raio"]) * MM * 0.45
	var raio_vox := clampf(1.3 + dano / 18.0, 1.3, 3.6)
	var soltos := r.abrir_buraco(ponto, raio_vox)
	var miolo: Color = MIOLO.get(u.tipo, Color("#5a0d0d"))
	Lascas.soltar(self, soltos, r.tamanho_voxel * r.scale.x, dir, clampf(0.7 + dano / 30.0, 0.7, 2.2), miolo)
	if not r.em_acao() and u.viva:
		r.tocar(RigVoxel.Estado.DANO)
	if randf() < 0.5:
		Som.tocar("impacto_pesado" if dano >= 35 else "impacto", r.global_position, -6.0)


func _ev_morte(alvo: int, fonte: int, super_morte: bool, ang: int) -> void:
	var r := rig(alvo)
	_esconder_anel(alvo)
	abate.emit(fonte, alvo)
	if r == null:
		return
	if alvo == oculto:
		_mostrar_cabeca(r, true)
	var dir := Vector3(sin(Fixo.para_rad(ang)), 0.25, cos(Fixo.para_rad(ang)))
	r.super_morte = super_morte
	r.empurrao = dir
	r.tocar(RigVoxel.Estado.MORRER)
	var som := "morte_desmontar"
	match r.estilo_morte:
		RigVoxel.Morte.EXPLODIR: som = "morte_estilhacar"
		RigVoxel.Morte.DESMORONAR: som = "morte_desmoronar"
		RigVoxel.Morte.DESINTEGRAR: som = "morte_desintegrar"
	Som.tocar("aniquilar" if super_morte else som, r.global_position, -3.0)
	if r.estilo_morte == RigVoxel.Morte.DESMORONAR:
		tremor.emit(r.global_position, 0.6)


func _ev_area(fonte: int, cx: int, cz: int, raio: int) -> void:
	var pos := Vector3(cx * MM, 0, cz * MM)
	var u := sim.unidades[fonte]
	var cor: Color = MIOLO.get(u.tipo, Color("#9a8f80"))
	_poeira(pos, raio * MM, cor)
	Som.tocar("impacto_pesado", pos, -2.0)
	tremor.emit(pos, 0.35 if raio < 1200 else 0.8)


func _poeira(pos: Vector3, raio: float, cor: Color) -> void:
	var itens: Array = []
	var n := int(clampf(raio * 14.0, 10, 40))
	for i in n:
		var a := randf() * TAU
		var d := randf() * raio
		var c := Cenario.NEVE.lerp(cor, randf() * 0.5)
		itens.append([pos + Vector3(cos(a) * d, 0.1, sin(a) * d), Color(c.r, c.g, c.b, 0.0)])
	Lascas.soltar(self, itens, 0.12, Vector3.UP, 0.6, Cenario.NEVE)


# --- Projéteis --------------------------------------------------------------------

func _ev_proj(pid: int, dono: int) -> void:
	var u := sim.unidades[dono]
	var cor: Color = COR_PROJ.get(u.tipo, Color.WHITE)
	var no := Node3D.new()
	var mi := MeshInstance3D.new()
	var cubo := BoxMesh.new()
	var tam := 0.45 if u.tipo == "acolito_meteoro" else 0.22
	cubo.size = Vector3.ONE * tam
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 5.0
	cubo.material = mat
	mi.mesh = cubo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(mi)
	var rastro := CPUParticles3D.new()
	rastro.amount = 16
	rastro.lifetime = 0.35
	rastro.local_coords = false
	var c2 := BoxMesh.new()
	c2.size = Vector3.ONE * tam * 0.45
	c2.material = mat
	rastro.mesh = c2
	rastro.gravity = Vector3.ZERO
	rastro.initial_velocity_min = 0.0
	rastro.initial_velocity_max = 0.3
	rastro.scale_amount_min = 0.3
	rastro.scale_amount_max = 1.0
	no.add_child(rastro)
	if _luzes_proj < 14:
		var luz := OmniLight3D.new()
		luz.light_color = cor
		luz.light_energy = 1.6
		luz.omni_range = 3.5
		no.add_child(luz)
		no.set_meta("luz", true)
		_luzes_proj += 1
	add_child(no)
	_projeteis[pid] = no
	var r := rig(dono)
	no.global_position = (r.global_position if r else Vector3(u.x * MM, 0, u.z * MM)) + Vector3(0, 1.2, 0)
	Som.tocar("projetil_gelo" if u.tipo == "mago_gelo" else "projetil_fogo", no.global_position, -10.0)


func _atualizar_projeteis(alpha: float, delta: float) -> void:
	for p in sim.projeteis:
		var no: Node3D = _projeteis.get(p.id)
		if no == null:
			continue
		var alvo := Vector3(lerpf(p.x - p.vx, p.x, alpha) * MM, 1.1, lerpf(p.z - p.vz, p.z, alpha) * MM)
		no.global_position = no.global_position.lerp(alvo, minf(1.0, delta * 20.0))
		no.rotate_y(delta * 8.0)
		no.rotate_x(delta * 5.0)


func _ev_proj_fim(pid: int, x: int, z: int, area: int, acertou: bool) -> void:
	var no: Node3D = _projeteis.get(pid)
	_projeteis.erase(pid)
	var pos := Vector3(x * MM, 1.0, z * MM)
	if no:
		if no.get_meta("luz", false):
			_luzes_proj -= 1
		no.queue_free()
	if area > 0:
		_explosao(pos, area * MM)
	elif acertou:
		Som.tocar("projetil_impacto", pos, -8.0)


func _explosao(pos: Vector3, raio: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ff8a3a")
	luz.omni_range = raio * 4.0
	add_child(luz)
	luz.global_position = pos + Vector3(0, 1, 0)
	var tw := luz.create_tween()
	tw.tween_property(luz, "light_energy", 8.0, 0.05).from(0.0)
	tw.tween_property(luz, "light_energy", 0.0, 0.6)
	tw.tween_callback(luz.queue_free)
	var itens: Array = []
	for i in 40:
		var c := Color("#ff8a2a").lerp(Color("#ffd36b"), randf())
		itens.append([pos + Vector3(randf_range(-0.5, 0.5), randf_range(-0.3, 0.5), randf_range(-0.5, 0.5)), Color(c.r, c.g, c.b, 1.5)])
	Lascas.soltar(self, itens, 0.14, Vector3.UP, 1.4, Color("#3a2a20"))
	_poeira(Vector3(pos.x, 0, pos.z), raio, Color("#5a4a40"))
	Som.tocar("explosao_bolsa", pos, -2.0)
	tremor.emit(pos, 0.5)


# --- 1ª pessoa ------------------------------------------------------------------------

func esconder_cabeca(id: int) -> void:
	if oculto >= 0:
		var antigo := rig(oculto)
		if antigo:
			_mostrar_cabeca(antigo, true)
	oculto = id
	var r := rig(id)
	if r:
		_mostrar_cabeca(r, false)


func mostrar_cabeca() -> void:
	if oculto >= 0:
		var r := rig(oculto)
		if r:
			_mostrar_cabeca(r, true)
	oculto = -1


## Em 1ª pessoa, a cabeça e o que fica nas costas (bolsa) tampariam a câmera.
func _mostrar_cabeca(r: RigVoxel, visivel: bool) -> void:
	for nome in ["cabeca", "bolsa", "cauda", "braco_e", "braco_d"]:
		var parte := r.no_parte(nome)
		if parte:
			for filho in parte.get_children():
				if filho is MeshInstance3D:
					filho.visible = visivel
