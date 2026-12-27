class_name BatalhaSim
extends RefCounted
## Simulação determinística da batalha (o "coração" do PvP em lockstep).
##
## Regras de ouro (ver PLANEJAMENTO.md, seção 6):
##  - só inteiros: posições em mm, ângulos em passos (Fixo), tempo em ticks;
##  - aleatório só pelo Prng da partida;
##  - sempre na ordem dos ids; nada de física do Godot;
##  - a renderização só LÊ daqui (e dos eventos de cada tick).
## Com a mesma semente, os mesmos exércitos e os mesmos comandos, o resultado
## é idêntico em todas as máquinas. A rede troca só os comandos.

const TICKS := TiposUnidade.TICKS_POR_SEGUNDO
const CELULA := 4000
const _DESLOC := 1_000_000            # evita divisão de negativos na grade
const META_X := 40000                  # campo: x em [-40 m, 40 m]
const META_Z := 30000                  #        z em [-30 m, 30 m]
const ZONA_MEIO := 4000                # ninguém se posiciona a menos de 4 m do meio
const BONUS_HEROI := 160               # % de dano de uma unidade controlada por jogador
const TEMPO_MAX := TICKS * 60 * 6      # 6 minutos: depois disso vence quem tem mais valor vivo
const EMPATE := 2

## Comando de um jogador num tick: [lado, frente, yaw, flags, possuir]
##   lado/frente: -1000..1000 (relativos ao yaw), yaw: 0..4095,
##   flags: bit0 atacar, bit1 soltar a unidade, possuir: id+1 (0 = nada)
const CMD_VAZIO := [0, 0, 0, 0, 0]
const F_ATACAR := 1
const F_SOLTAR := 2


class Unidade:
	var id: int
	var tipo: String
	var f: Dictionary
	var time: int
	var x: int
	var z: int
	var px: int
	var pz: int
	var yaw: int
	var vida: int
	var vida_max: int
	var alvo := -1
	var recarga := 0
	var golpe := -1          # ticks até o impacto (-1 = sem golpe)
	var golpe_alvo := -1
	var viva := true
	var dono := 0            # peer que controla em 1ª pessoa (0 = IA)
	var cmd: Array = CMD_VAZIO
	var lento := 0
	var movendo := false
	var abates := 0
	var dano_causado := 0
	var contratante := 0     # peer que pagou por ela (estatística)


class Projetil:
	var id: int
	var dono_id: int
	var time: int
	var tipo: String
	var x: int
	var z: int
	var vx: int
	var vz: int
	var ticks: int
	var dano: int
	var area: int
	var lento: int
	var empurrao: int
	var heroi: bool


var tick := 0
var unidades: Array[Unidade] = []
var projeteis: Array[Projetil] = []
var rng: Prng
var vencedor := -1
## Eventos do último tick, para a renderização (som, golpes, mortes...).
## Cada um é um Array que começa com o nome.
var eventos: Array = []
## peer -> time
var time_do_peer: Dictionary = {}
## peer -> id da unidade controlada
var heroi_do_peer: Dictionary = {}
var _proximo_proj := 0
var _grade: Dictionary = {}
var dano_time := [0, 0]
## Sandbox: o jogador pode assumir soldados dos dois times.
var posse_livre := false


## exercitos: Array de [time, tipo, x, z, contratante], já em ordem canônica.
func iniciar(semente: int, exercitos: Array, peers_times: Dictionary) -> void:
	rng = Prng.new(semente)
	time_do_peer = peers_times.duplicate()
	unidades.clear()
	projeteis.clear()
	tick = 0
	vencedor = -1
	for e: Array in exercitos:
		var tipo: String = e[1]
		if not TiposUnidade.existe(tipo):
			continue
		var u := Unidade.new()
		u.id = unidades.size()
		u.tipo = tipo
		u.f = TiposUnidade.ficha(tipo)
		u.time = e[0]
		u.x = clampi(e[2], -META_X, META_X)
		u.z = clampi(e[3], -META_Z, META_Z)
		u.px = u.x
		u.pz = u.z
		u.yaw = 0 if u.time == 0 else Fixo.MEIA
		u.vida_max = u.f["vida"]
		u.vida = u.vida_max
		u.contratante = e[4] if e.size() > 4 else 0
		unidades.append(u)


## Avança um tick. comandos: peer -> Array (CMD_VAZIO se o peer não mandou nada).
func passo(comandos: Dictionary) -> void:
	tick += 1
	eventos.clear()
	if vencedor != -1:
		return
	_montar_grade()
	_aplicar_comandos(comandos)
	for u in unidades:
		if u.viva:
			_atualizar(u)
	_separar()
	for u in unidades:
		if u.viva:
			u.x = clampi(u.x, -META_X, META_X)
			u.z = clampi(u.z, -META_Z, META_Z)
	_atualizar_projeteis()
	_checar_fim()


# --- Comandos e 1ª pessoa -----------------------------------------------------

func _aplicar_comandos(comandos: Dictionary) -> void:
	var peers := comandos.keys()
	peers.sort()
	for peer: int in peers:
		var cmd: Array = comandos[peer]
		if cmd.size() < 5:
			continue
		if cmd[3] & F_SOLTAR:
			_soltar(peer)
		if cmd[4] > 0:
			_possuir(peer, cmd[4] - 1)
		if heroi_do_peer.has(peer):
			unidades[heroi_do_peer[peer]].cmd = cmd


func _possuir(peer: int, id: int) -> void:
	if id < 0 or id >= unidades.size():
		return
	var u := unidades[id]
	if not u.viva or u.dono != 0 or (not posse_livre and u.time != time_do_peer.get(peer, -1)):
		return
	_soltar(peer)
	u.dono = peer
	u.cmd = CMD_VAZIO
	u.golpe = -1
	heroi_do_peer[peer] = id
	eventos.append(["possuir", peer, id])


func _soltar(peer: int) -> void:
	if not heroi_do_peer.has(peer):
		return
	var u := unidades[heroi_do_peer[peer]]
	u.dono = 0
	u.cmd = CMD_VAZIO
	heroi_do_peer.erase(peer)
	eventos.append(["soltar", peer, u.id])


# --- Unidades -----------------------------------------------------------------

func _atualizar(u: Unidade) -> void:
	u.px = u.x
	u.pz = u.z
	u.movendo = false
	if u.lento > 0:
		u.lento -= 1
	if u.recarga > 0:
		u.recarga -= 1
	if u.golpe >= 0:
		u.golpe -= 1
		if u.golpe <= 0:
			u.golpe = -1
			_resolver_golpe(u)
		return
	if u.dono != 0:
		_controlar(u)
	else:
		_ia(u)


func _vel(u: Unidade) -> int:
	return u.f["vel"] * (55 if u.lento > 0 else 100) / 100


func _ia(u: Unidade) -> void:
	# procura escalonada pelo id: evita todo mundo procurar no mesmo tick
	var vez := (tick + u.id) % 8 == 0
	if (u.alvo < 0 and (tick + u.id) % 3 == 0) or vez or (u.alvo >= 0 and not unidades[u.alvo].viva):
		u.alvo = _procurar_alvo(u)
	if u.alvo < 0:
		return
	var t := unidades[u.alvo]
	var dx := t.x - u.x
	var dz := t.z - u.z
	var d := Fixo.raiz(dx * dx + dz * dz)
	var alcance: int = u.f["alcance"] + u.f["raio"] + t.f["raio"]
	u.yaw = _virar(u.yaw, Fixo.atan2(dx, dz), 360)
	if d <= alcance:
		if u.recarga <= 0:
			_iniciar_golpe(u, t.id)
		return
	var passo_mm := mini(_vel(u), d - alcance + 60)
	if d > 0 and passo_mm > 0:
		u.x += dx * passo_mm / d
		u.z += dz * passo_mm / d
		u.movendo = true


func _virar(de: int, para: int, maximo: int) -> int:
	var dif := Fixo.dif_angulo(de, para)
	return Fixo.angulo(de + clampi(dif, -maximo, maximo))


func _controlar(u: Unidade) -> void:
	var cmd := u.cmd
	u.yaw = Fixo.angulo(cmd[2])
	var lado: int = clampi(cmd[0], -1000, 1000)
	var frente: int = clampi(cmd[1], -1000, 1000)
	if lado != 0 or frente != 0:
		# frente = (sen a, cos a); direita do modelo = ângulo a - 1/4 de volta
		var fx := Fixo.sen(u.yaw)
		var fz := Fixo.cos(u.yaw)
		var rx := Fixo.sen(u.yaw - Fixo.QUARTO)
		var rz := Fixo.cos(u.yaw - Fixo.QUARTO)
		var mx := (fx * frente + rx * lado) / 1000   # 16.16
		var mz := (fz * frente + rz * lado) / 1000
		var tam := Fixo.raiz(mx * mx + mz * mz)
		if tam > 0:
			var k := mini(tam, Fixo.UM)
			var passo_mm := _vel(u) * 115 / 100       # o herói anda um pouco mais rápido
			u.x += mx * passo_mm / tam * k / Fixo.UM
			u.z += mz * passo_mm / tam * k / Fixo.UM
			u.movendo = true
	if (cmd[3] & F_ATACAR) and u.recarga <= 0:
		_iniciar_golpe(u, -1)


func _iniciar_golpe(u: Unidade, alvo_id: int) -> void:
	u.golpe = u.f["preparo"]
	u.golpe_alvo = alvo_id
	u.recarga = u.f["recarga"]
	eventos.append(["ataque", u.id])


func _resolver_golpe(u: Unidade) -> void:
	var f := u.f
	var heroi := u.dono != 0
	var ang := u.yaw
	if not heroi and u.golpe_alvo >= 0 and unidades[u.golpe_alvo].viva:
		var t := unidades[u.golpe_alvo]
		ang = Fixo.atan2(t.x - u.x, t.z - u.z)
		u.yaw = ang
	if f["proj"] > 0:
		_disparar(u, ang, heroi)
		return
	var alcance: int = f["alcance"]
	var alvo: Unidade = null
	if heroi:
		alvo = _alvo_no_cone(u, alcance, 600)
	elif u.golpe_alvo >= 0:
		var t := unidades[u.golpe_alvo]
		if t.viva and Fixo.dist(u.x, u.z, t.x, t.z) <= alcance + u.f["raio"] + t.f["raio"] + 500:
			alvo = t
	if f["area"] > 0:
		var cx: int
		var cz: int
		if alvo != null:
			cx = (u.x + alvo.x) / 2
			cz = (u.z + alvo.z) / 2
		else:
			var alc: int = u.f["raio"] + alcance / 2
			cx = u.x + Fixo.sen(ang) * alc / Fixo.UM
			cz = u.z + Fixo.cos(ang) * alc / Fixo.UM
		_dano_area(u.id, u.time, cx, cz, f["area"], f["dano"], f["empurrao"], f["lento"], heroi)
		eventos.append(["impacto_area", u.id, cx, cz, f["area"]])
	elif alvo != null:
		_dano(u.id, alvo, f["dano"], f["empurrao"], f["lento"], Fixo.atan2(alvo.x - u.x, alvo.z - u.z), heroi)
	else:
		eventos.append(["errou", u.id])


func _alvo_no_cone(u: Unidade, alcance: int, cone: int) -> Unidade:
	var melhor: Unidade = null
	var melhor_d := 1 << 40
	for v in _vizinhos(u.x, u.z, 1):
		if not v.viva or v.time == u.time:
			continue
		var dx := v.x - u.x
		var dz := v.z - u.z
		var d := Fixo.raiz(dx * dx + dz * dz)
		if d > alcance + u.f["raio"] + v.f["raio"] + 300:
			continue
		if absi(Fixo.dif_angulo(u.yaw, Fixo.atan2(dx, dz))) > cone and d > u.f["raio"] + v.f["raio"]:
			continue
		if d < melhor_d or (d == melhor_d and v.id < melhor.id):
			melhor_d = d
			melhor = v
	return melhor


func _disparar(u: Unidade, ang: int, heroi: bool) -> void:
	var f := u.f
	var p := Projetil.new()
	p.id = _proximo_proj
	_proximo_proj += 1
	p.dono_id = u.id
	p.time = u.time
	p.tipo = u.tipo
	var sx := Fixo.sen(ang)
	var sz := Fixo.cos(ang)
	p.x = u.x + sx * (u.f["raio"] + 200) / Fixo.UM
	p.z = u.z + sz * (u.f["raio"] + 200) / Fixo.UM
	p.vx = sx * f["proj"] / Fixo.UM
	p.vz = sz * f["proj"] / Fixo.UM
	p.ticks = (f["alcance"] + 3000) / f["proj"] + 1
	p.dano = f["dano"]
	p.area = f["area"]
	p.lento = f["lento"]
	p.empurrao = f["empurrao"]
	p.heroi = heroi
	projeteis.append(p)
	eventos.append(["proj", p.id, u.id, p.x, p.z, p.vx, p.vz])


func _atualizar_projeteis() -> void:
	if projeteis.is_empty():
		return
	var restantes: Array[Projetil] = []
	for p in projeteis:
		p.x += p.vx
		p.z += p.vz
		p.ticks -= 1
		var acertou: Unidade = null
		var melhor := 1 << 40
		for v in _vizinhos(p.x, p.z, 1):
			if not v.viva or v.time == p.time:
				continue
			var d := Fixo.dist(p.x, p.z, v.x, v.z)
			if d <= v.f["raio"] + 250 and (d < melhor or (d == melhor and v.id < acertou.id)):
				melhor = d
				acertou = v
		if acertou == null and p.ticks > 0 and absi(p.x) <= META_X + 5000 and absi(p.z) <= META_Z + 5000:
			restantes.append(p)
			continue
		if p.area > 0:
			_dano_area(p.dono_id, p.time, p.x, p.z, p.area, p.dano, p.empurrao, p.lento, p.heroi)
		elif acertou != null:
			_dano(p.dono_id, acertou, p.dano, p.empurrao, p.lento, Fixo.atan2(p.vx, p.vz), p.heroi)
		eventos.append(["proj_fim", p.id, p.x, p.z, p.area, acertou != null])
	projeteis = restantes


func _dano_area(fonte: int, time: int, cx: int, cz: int, raio: int, dano: int, empurrao: int, lento: int, heroi: bool) -> void:
	var alvos: Array[Unidade] = []
	for v in _vizinhos(cx, cz, 1 + raio / CELULA):
		if v.viva and v.time != time and Fixo.dist(cx, cz, v.x, v.z) <= raio + v.f["raio"]:
			alvos.append(v)
	alvos.sort_custom(func(a: Unidade, b: Unidade) -> bool: return a.id < b.id)
	for v in alvos:
		var ang := Fixo.atan2(v.x - cx, v.z - cz) if (v.x != cx or v.z != cz) else unidades[fonte].yaw
		_dano(fonte, v, dano, empurrao, lento, ang, heroi)


func _dano(fonte: int, alvo: Unidade, dano: int, empurrao: int, lento: int, ang: int, heroi: bool) -> void:
	if not alvo.viva:
		return
	dano = dano * rng.entre(88, 112) / 100
	if heroi:
		dano = dano * BONUS_HEROI / 100
	var real := maxi(1, dano - int(alvo.f["armadura"]))
	alvo.vida -= real
	alvo.lento = maxi(alvo.lento, lento)
	var emp := empurrao * 8 / (int(alvo.f["massa"]) + 3)
	alvo.x += Fixo.sen(ang) * emp / Fixo.UM
	alvo.z += Fixo.cos(ang) * emp / Fixo.UM
	var atacante := unidades[fonte]
	atacante.dano_causado += real
	dano_time[atacante.time] += real
	eventos.append(["dano", alvo.id, fonte, real, ang])
	if alvo.vida <= 0:
		alvo.viva = false
		atacante.abates += 1
		var super_morte := real >= alvo.vida_max / 2 or -alvo.vida >= alvo.vida_max / 3
		if alvo.dono != 0:
			heroi_do_peer.erase(alvo.dono)
			eventos.append(["heroi_caiu", alvo.dono, alvo.id])
			alvo.dono = 0
		eventos.append(["morte", alvo.id, fonte, super_morte, ang])


# --- Grade espacial e separação ---------------------------------------------------

func _chave(cx: int, cz: int) -> int:
	return cx * 100_000 + cz


func _celula(v: int) -> int:
	return (v + _DESLOC) / CELULA


func _montar_grade() -> void:
	_grade.clear()
	for u in unidades:
		if not u.viva:
			continue
		var k := _chave(_celula(u.x), _celula(u.z))
		if _grade.has(k):
			_grade[k].append(u.id)
		else:
			_grade[k] = [u.id]


## Unidades nas células em volta de (x, z), em ordem determinística.
func _vizinhos(x: int, z: int, aneis: int) -> Array[Unidade]:
	var r: Array[Unidade] = []
	var cx := _celula(x)
	var cz := _celula(z)
	for i in range(cx - aneis, cx + aneis + 1):
		for j in range(cz - aneis, cz + aneis + 1):
			var lista: Array = _grade.get(_chave(i, j), [])
			for id: int in lista:
				r.append(unidades[id])
	return r


func _procurar_alvo(u: Unidade) -> int:
	var cx := _celula(u.x)
	var cz := _celula(u.z)
	var melhor := -1
	var melhor_d := 1 << 60
	var achou_em := -1
	for anel in 5:
		if achou_em >= 0 and anel > achou_em + 1:
			break
		for i in range(cx - anel, cx + anel + 1):
			for j in range(cz - anel, cz + anel + 1):
				if maxi(absi(i - cx), absi(j - cz)) != anel:
					continue
				for id: int in _grade.get(_chave(i, j), []):
					var v := unidades[id]
					if not v.viva or v.time == u.time:
						continue
					var dx := v.x - u.x
					var dz := v.z - u.z
					var d := dx * dx + dz * dz
					if d < melhor_d or (d == melhor_d and id < melhor):
						melhor_d = d
						melhor = id
						if achou_em < 0:
							achou_em = anel
	if melhor >= 0:
		return melhor
	for v in unidades:
		if v.viva and v.time != u.time:
			var dx := v.x - u.x
			var dz := v.z - u.z
			var d := dx * dx + dz * dz
			if d < melhor_d:
				melhor_d = d
				melhor = v.id
	return melhor


func _separar() -> void:
	for a in unidades:
		if not a.viva:
			continue
		var ra: int = a.f["raio"]
		var ma: int = a.f["massa"]
		for b in _vizinhos(a.x, a.z, 1):
			if b.id <= a.id or not b.viva:
				continue
			var minimo: int = ra + int(b.f["raio"])
			var dx := b.x - a.x
			var dz := b.z - a.z
			if absi(dx) >= minimo or absi(dz) >= minimo:
				continue
			var d2 := dx * dx + dz * dz
			if d2 >= minimo * minimo:
				continue
			var d := Fixo.raiz(d2)
			if d == 0:
				dx = 1 if (a.id + b.id) % 2 == 0 else -1
				dz = 0
				d = 1
			var sobra := mini(minimo - d, 260)
			var mb: int = b.f["massa"]
			var ex := dx * sobra / d
			var ez := dz * sobra / d
			a.x -= ex * mb / (ma + mb)
			a.z -= ez * mb / (ma + mb)
			b.x += ex * ma / (ma + mb)
			b.z += ez * ma / (ma + mb)


# --- Fim, estatísticas e hash ------------------------------------------------------

func vivos(time: int) -> int:
	var n := 0
	for u in unidades:
		if u.viva and u.time == time:
			n += 1
	return n


func valor_vivo(time: int) -> int:
	var n := 0
	for u in unidades:
		if u.viva and u.time == time:
			n += int(u.f["custo"]) * u.vida / u.vida_max
	return n


func _checar_fim() -> void:
	var a := vivos(0)
	var b := vivos(1)
	if a > 0 and b > 0 and tick < TEMPO_MAX:
		return
	if a == 0 and b == 0:
		vencedor = EMPATE
	elif b == 0:
		vencedor = 0
	elif a == 0:
		vencedor = 1
	else:
		var va := valor_vivo(0)
		var vb := valor_vivo(1)
		vencedor = 0 if va > vb else (1 if vb > va else EMPATE)
	eventos.append(["fim", vencedor])


## Hash do estado inteiro: comparado entre as máquinas para achar dessincronia.
func hash_estado() -> int:
	var h := tick
	h = (h * 31 + rng.estado) & 0x7FFFFFFF
	for u in unidades:
		h = (h * 31 + u.x) & 0x7FFFFFFF
		h = (h * 31 + u.z) & 0x7FFFFFFF
		h = (h * 31 + u.vida) & 0x7FFFFFFF
		h = (h * 31 + u.yaw + u.golpe * 7 + u.recarga * 13 + u.dono) & 0x7FFFFFFF
	for p in projeteis:
		h = (h * 31 + p.x + p.z * 3 + p.ticks) & 0x7FFFFFFF
	return h


## A unidade que mais causou dano (MVP).
func destaque() -> Unidade:
	var melhor: Unidade = null
	for u in unidades:
		if melhor == null or u.dano_causado > melhor.dano_causado:
			melhor = u
	return melhor
