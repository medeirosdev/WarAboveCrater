extends Node
## Autoload "Rede": PvP em rede local (LAN).
##
## - Lobby: o anfitrião define as MOEDAS de cada jogador antes de começar.
## - Descoberta automática: o anfitrião anuncia a sala por broadcast UDP.
## - Preparação: cada um contrata as tropas com as suas moedas e manda o
##   exército ao ficar "pronto"; o anfitrião confere custo e zona.
## - Batalha: lockstep. Só os COMANDOS dos jogadores trafegam
##   (ver Lockstep e BatalhaSim); cada máquina simula a mesma batalha.

const PORTA := 24690
const PORTA_DESCOBERTA := 24691
const MAX_JOGADORES := 4

signal lobby_mudou
signal partidas_mudou
signal conectado
signal falhou(motivo: String)
signal saiu(motivo: String)
signal batalha_iniciada(exercito: Array, semente: int, peers_times: Dictionary)
signal comando(tick: int, peer: int, cmd: Array)
signal hash_recebido(tick: int, peer: int, h: int)
signal jogador_saiu(peer: int)

var ativo := false
var em_partida := false
var config := {"moedas": 1000, "semente": 0}
## peer -> {"nome": String, "time": int, "pronto": bool}
var jogadores: Dictionary = {}
## ip -> {"nome", "jogadores", "max", "moedas", "visto"}
var partidas: Dictionary = {}

var _peer: ENetMultiplayerPeer
var _nome_pendente := ""
var _exercitos: Dictionary = {}       # (anfitrião) peer -> Array de [tipo, x, z]
var _anuncio: PacketPeerUDP
var _escuta: PacketPeerUDP
var _t_anuncio := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_peer_conectou)
	multiplayer.peer_disconnected.connect(_peer_saiu)
	multiplayer.connected_to_server.connect(_conectou)
	multiplayer.connection_failed.connect(func() -> void:
		_fechar()
		falhou.emit("Não foi possível conectar a esse endereço."))
	multiplayer.server_disconnected.connect(func() -> void:
		_fechar()
		saiu.emit("O anfitrião fechou a partida."))


func eh_anfitriao() -> bool:
	return ativo and multiplayer.is_server()


func meu_id() -> int:
	return multiplayer.get_unique_id() if ativo else 1


func meu_time() -> int:
	return jogadores.get(meu_id(), {}).get("time", 0)


func ips_locais() -> Array:
	var r: Array = []
	for ip: String in IP.get_local_addresses():
		if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			r.append(ip)
	return r


# --- Conexão -----------------------------------------------------------------------

## Abre a sala. Devolve "" ou a mensagem de erro.
func hospedar(nome: String, moedas: int) -> String:
	sair()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(PORTA, MAX_JOGADORES - 1)
	if err != OK:
		_peer = null
		return "Não deu para abrir a porta %d (já está em uso?)." % PORTA
	multiplayer.multiplayer_peer = _peer
	ativo = true
	em_partida = false
	config = {"moedas": maxi(50, moedas), "semente": randi_range(1, 999_999)}
	jogadores = {1: {"nome": nome, "time": 0, "pronto": false}}
	_exercitos.clear()
	_anuncio = PacketPeerUDP.new()
	_anuncio.set_broadcast_enabled(true)
	_anuncio.set_dest_address("255.255.255.255", PORTA_DESCOBERTA)
	lobby_mudou.emit()
	return ""


func entrar(ip: String, nome: String) -> String:
	sair()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(ip.strip_edges(), PORTA)
	if err != OK:
		_peer = null
		return "Endereço inválido."
	multiplayer.multiplayer_peer = _peer
	_nome_pendente = nome
	return ""


func sair() -> void:
	if _peer:
		_peer.close()
	_fechar()


func _fechar() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_peer = null
	ativo = false
	em_partida = false
	jogadores.clear()
	_exercitos.clear()
	_anuncio = null


func _conectou() -> void:
	ativo = true
	_rpc_registrar.rpc_id(1, _nome_pendente, Jogo.VERSAO, TiposUnidade.hash_dados())
	conectado.emit()


func _peer_conectou(_id: int) -> void:
	pass


func _peer_saiu(id: int) -> void:
	jogadores.erase(id)
	_exercitos.erase(id)
	if eh_anfitriao():
		_sincronizar()
	jogador_saiu.emit(id)
	lobby_mudou.emit()


# --- Lobby ------------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_registrar(nome: String, versao: String, hash_dados: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if versao != Jogo.VERSAO or hash_dados != TiposUnidade.hash_dados():
		_rpc_recusado.rpc_id(id, "Versão do jogo diferente da do anfitrião (%s)." % Jogo.VERSAO)
		return
	if em_partida:
		_rpc_recusado.rpc_id(id, "A partida já começou.")
		return
	var contagem := [0, 0]
	for j: Dictionary in jogadores.values():
		contagem[j["time"]] += 1
	jogadores[id] = {"nome": nome.substr(0, 20), "time": 0 if contagem[0] < contagem[1] else 1, "pronto": false}
	_sincronizar()


@rpc("authority", "reliable")
func _rpc_recusado(motivo: String) -> void:
	falhou.emit(motivo)
	sair()


func _sincronizar() -> void:
	_rpc_lobby.rpc(config, jogadores)
	lobby_mudou.emit()


@rpc("authority", "reliable")
func _rpc_lobby(c: Dictionary, j: Dictionary) -> void:
	config = c
	jogadores = j
	lobby_mudou.emit()


## Anfitrião: moedas que cada jogador terá para contratar tropas.
func definir_moedas(n: int) -> void:
	if not eh_anfitriao():
		return
	config["moedas"] = clampi(n, 50, 1_000_000)
	_sincronizar()


func trocar_time(peer: int) -> void:
	if not eh_anfitriao() or not jogadores.has(peer):
		return
	jogadores[peer]["time"] = 1 - int(jogadores[peer]["time"])
	_sincronizar()


func pode_comecar() -> bool:
	if not eh_anfitriao() or jogadores.size() < 2:
		return false
	var tem := [false, false]
	for j: Dictionary in jogadores.values():
		tem[j["time"]] = true
	return tem[0] and tem[1]


## Anfitrião: todos vão para a preparação (contratar tropas).
func comecar() -> void:
	if not pode_comecar():
		return
	_rpc_preparacao.rpc(config)
	_rpc_preparacao(config)


@rpc("authority", "reliable")
func _rpc_preparacao(c: Dictionary) -> void:
	config = c
	em_partida = true
	_exercitos.clear()
	for j: Dictionary in jogadores.values():
		j["pronto"] = false
	Jogo.modo = "rede"
	Jogo.moedas = int(config["moedas"])
	Jogo.semente = int(config["semente"])
	Jogo.trocar_cena(Jogo.CENA_BATALHA)


# --- Preparação ---------------------------------------------------------------------

## Manda o exército (Array de [tipo, x, z]) e fica pronto.
func enviar_exercito(lista: Array) -> void:
	if eh_anfitriao():
		_receber_exercito(1, lista)
	else:
		_rpc_exercito.rpc_id(1, lista)


func cancelar_pronto() -> void:
	if eh_anfitriao():
		_desfazer(1)
	else:
		_rpc_desfazer.rpc_id(1)


@rpc("any_peer", "reliable")
func _rpc_exercito(lista: Array) -> void:
	if multiplayer.is_server():
		_receber_exercito(multiplayer.get_remote_sender_id(), lista)


@rpc("any_peer", "reliable")
func _rpc_desfazer() -> void:
	if multiplayer.is_server():
		_desfazer(multiplayer.get_remote_sender_id())


func _desfazer(peer: int) -> void:
	_exercitos.erase(peer)
	if jogadores.has(peer):
		jogadores[peer]["pronto"] = false
	_sincronizar()


func _receber_exercito(peer: int, lista: Array) -> void:
	if not jogadores.has(peer):
		return
	var time: int = jogadores[peer]["time"]
	var valido: Array = []
	var gasto := 0
	for e in lista:
		if not (e is Array) or e.size() < 3 or not TiposUnidade.existe(str(e[0])):
			continue
		var custo := TiposUnidade.custo(e[0])
		if gasto + custo > int(config["moedas"]):
			break
		if not Exercito.na_zona(time, int(e[1]), int(e[2])):
			continue
		gasto += custo
		valido.append([str(e[0]), int(e[1]), int(e[2])])
	_exercitos[peer] = valido
	jogadores[peer]["pronto"] = true
	_sincronizar()
	for j: Dictionary in jogadores.values():
		if not j["pronto"]:
			return
	# todos prontos: monta a lista canônica e começa em todas as máquinas
	var peers := jogadores.keys()
	peers.sort()
	var exercito: Array = []
	var peers_times := {}
	for p: int in peers:
		peers_times[p] = jogadores[p]["time"]
		for e: Array in _exercitos.get(p, []):
			exercito.append([jogadores[p]["time"], e[0], e[1], e[2], p])
	var semente := randi_range(1, 999_999)
	_rpc_iniciar.rpc(exercito, semente, peers_times)
	_rpc_iniciar(exercito, semente, peers_times)


@rpc("authority", "reliable")
func _rpc_iniciar(exercito: Array, semente: int, peers_times: Dictionary) -> void:
	for j: Dictionary in jogadores.values():
		j["pronto"] = false
	batalha_iniciada.emit(exercito, semente, peers_times)


## Anfitrião: volta todos para a preparação (revanche).
func revanche() -> void:
	if eh_anfitriao():
		_rpc_preparacao.rpc(config)
		_rpc_preparacao(config)


## Anfitrião: volta todos para o menu (a sala continua aberta).
func voltar_ao_lobby() -> void:
	if eh_anfitriao():
		_rpc_lobby_volta.rpc()
		_rpc_lobby_volta()


@rpc("authority", "reliable")
func _rpc_lobby_volta() -> void:
	em_partida = false
	for j: Dictionary in jogadores.values():
		j["pronto"] = false
	Jogo.trocar_cena(Jogo.CENA_MENU)


# --- Batalha (lockstep) ----------------------------------------------------------------

func enviar_comando(tick: int, cmd: Array) -> void:
	if ativo:
		_rpc_cmd.rpc(tick, meu_id(), cmd)


@rpc("any_peer", "reliable")
func _rpc_cmd(tick: int, peer: int, cmd: Array) -> void:
	comando.emit(tick, peer, cmd)


func enviar_hash(tick: int, h: int) -> void:
	if ativo:
		_rpc_hash.rpc(tick, meu_id(), h)


@rpc("any_peer", "reliable")
func _rpc_hash(tick: int, peer: int, h: int) -> void:
	hash_recebido.emit(tick, peer, h)


# --- Descoberta na LAN ----------------------------------------------------------------

func escutar_salas(ligar: bool) -> void:
	if ligar and _escuta == null:
		_escuta = PacketPeerUDP.new()
		if _escuta.bind(PORTA_DESCOBERTA) != OK:
			_escuta = null
	elif not ligar and _escuta:
		_escuta.close()
		_escuta = null
		partidas.clear()


func _process(delta: float) -> void:
	if eh_anfitriao() and not em_partida and _anuncio:
		_t_anuncio -= delta
		if _t_anuncio <= 0.0:
			_t_anuncio = 1.0
			var msg := {"jogo": "wargame", "versao": Jogo.VERSAO, "nome": jogadores.get(1, {}).get("nome", "?"),
				"jogadores": jogadores.size(), "max": MAX_JOGADORES, "moedas": config["moedas"]}
			_anuncio.put_packet(JSON.stringify(msg).to_utf8_buffer())
	if _escuta:
		var mudou := false
		while _escuta.get_available_packet_count() > 0:
			var pacote := _escuta.get_packet()
			var ip := _escuta.get_packet_ip()
			var dados = JSON.parse_string(pacote.get_string_from_utf8())
			if dados is Dictionary and dados.get("jogo") == "wargame":
				dados["visto"] = Time.get_ticks_msec()
				partidas[ip] = dados
				mudou = true
		var agora := Time.get_ticks_msec()
		for ip in partidas.keys():
			if agora - int(partidas[ip]["visto"]) > 3500:
				partidas.erase(ip)
				mudou = true
		if mudou:
			partidas_mudou.emit()
