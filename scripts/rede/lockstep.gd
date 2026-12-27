class_name Lockstep
extends Node
## Avança a BatalhaSim em ticks fixos (20/s) só quando tem os comandos de
## TODOS os jogadores para aquele tick. O comando local de agora é executado
## `atraso` ticks no futuro, o que dá tempo de ele chegar nas outras máquinas.
## Offline (sandbox/menu), é o mesmo laço sem rede.
## A cada INTERVALO_HASH ticks as máquinas comparam o hash do estado.

signal tick_feito(eventos: Array)
signal dessincronia(tick: int)
signal esperando_mudou(esperando: bool)

const DT := 1.0 / BatalhaSim.TICKS
const INTERVALO_HASH := 20

var sim: BatalhaSim
var peers: Array = []
var local := 1
var online := false
var atraso := 2
var rodando := false
var pausado := false
## Só offline: 0.25x a 4x.
var velocidade := 1.0
## Chamado a cada tick para pegar o comando do jogador local (Array).
var fonte_comando: Callable
var esperando := false

var _cmds: Dictionary = {}       # tick -> {peer: cmd}
var _enviado_ate := 0
var _acc := 0.0
var _hashes: Dictionary = {}     # tick -> {peer: hash}


func iniciar(s: BatalhaSim, lista_peers: Array, peer_local: int, em_rede: bool) -> void:
	sim = s
	peers = lista_peers.duplicate()
	peers.sort()
	local = peer_local
	online = em_rede
	atraso = 3 if online else 1
	_cmds.clear()
	_hashes.clear()
	for t in range(1, atraso + 1):
		_cmds[t] = {}
		for p in peers:
			_cmds[t][p] = BatalhaSim.CMD_VAZIO
	_enviado_ate = atraso
	_acc = 0.0
	rodando = true
	if online:
		if not Rede.comando.is_connected(receber_comando):
			Rede.comando.connect(receber_comando)
			Rede.hash_recebido.connect(_receber_hash)


func parar() -> void:
	rodando = false
	if Rede.comando.is_connected(receber_comando):
		Rede.comando.disconnect(receber_comando)
		Rede.hash_recebido.disconnect(_receber_hash)


func receber_comando(tick: int, peer: int, cmd: Array) -> void:
	if tick <= sim.tick:
		return
	if not _cmds.has(tick):
		_cmds[tick] = {}
	_cmds[tick][peer] = cmd


## Fração (0..1) entre o último tick e o próximo, para interpolar o desenho.
func alpha() -> float:
	return clampf(_acc / DT, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if not rodando or sim == null:
		return
	if pausado and not online:
		return
	_acc += delta * (velocidade if not online else 1.0)
	var passos := 0
	var limite := 8 if not online else 4
	while _acc >= DT and passos < limite:
		var t := sim.tick + 1
		_enviar_local(t + atraso)
		if not _tem_todos(t):
			_definir_esperando(true)
			_acc = minf(_acc, DT)
			return
		_definir_esperando(false)
		var cmds: Dictionary = _cmds[t]
		_cmds.erase(t)
		sim.passo(cmds)
		tick_feito.emit(sim.eventos)
		_acc -= DT
		passos += 1
		if online and sim.tick % INTERVALO_HASH == 0:
			var h := sim.hash_estado()
			_guardar_hash(sim.tick, local, h)
			Rede.enviar_hash(sim.tick, h)
		if sim.vencedor != -1:
			rodando = false
			return
	if passos >= limite:
		_acc = minf(_acc, DT)


func _enviar_local(ate: int) -> void:
	while _enviado_ate < ate:
		_enviado_ate += 1
		var cmd: Array = fonte_comando.call() if fonte_comando.is_valid() else BatalhaSim.CMD_VAZIO
		if not _cmds.has(_enviado_ate):
			_cmds[_enviado_ate] = {}
		_cmds[_enviado_ate][local] = cmd
		if online:
			Rede.enviar_comando(_enviado_ate, cmd)


func _tem_todos(t: int) -> bool:
	if not _cmds.has(t):
		return false
	for p in peers:
		if not _cmds[t].has(p):
			return false
	return true


func _definir_esperando(valor: bool) -> void:
	if valor != esperando:
		esperando = valor
		esperando_mudou.emit(valor)


## Um jogador saiu: segue sem ele (os comandos dele viram vazios).
func remover_peer(peer: int) -> void:
	peers.erase(peer)


func _receber_hash(tick: int, peer: int, h: int) -> void:
	_guardar_hash(tick, peer, h)


func _guardar_hash(tick: int, peer: int, h: int) -> void:
	if not _hashes.has(tick):
		_hashes[tick] = {}
	_hashes[tick][peer] = h
	var lista: Dictionary = _hashes[tick]
	if lista.size() >= peers.size():
		var primeiro = lista.values()[0]
		for v in lista.values():
			if v != primeiro:
				push_error("Dessincronia no tick %d: %s" % [tick, lista])
				dessincronia.emit(tick)
				break
		_hashes.erase(tick)
