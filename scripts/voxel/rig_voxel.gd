class_name RigVoxel
extends Node3D
## Animação procedural de criaturas voxel montadas por partes.
##
## A hierarquia é criada pelo VoxelBuilder.construir_rig():
##   RigVoxel > Raiz > partes (Node3D no pivô, meta "parte" e "fase") > Malha
##
## Nomes de parte reconhecidos:
##   tronco, cabeca, braco_e, braco_d, perna_e, perna_d, corpo, cauda, foco,
##   pata_*, tentaculo_*, orbita_*
## Uso: rig.tocar(RigVoxel.Estado.ATACAR)

enum Locomocao { BIPEDE, ARANHA, FLUTUANTE }
enum Estado {
	PARADO, ANDAR, ATACAR, MAGIA, DANO, MORRER,
	# golpes de bolsa do explorador
	GOLPE_LADO, GOLPE_REVES, GIRO, MERGULHO, FORTE, ARREMESSO, SOCO, CORTE, DESLIZE,
	# combate de postura
	APARAR, BEBER, RECUO, ROLAR,
	# golpes com arma na mão
	ESTOCADA, VARRER, DISPARO, PANCADA,
}
## Como a criatura se despedaça ao morrer.
enum Morte { DESMONTAR, EXPLODIR, DESMORONAR, DESINTEGRAR }

const DURACAO := {
	Estado.ATACAR: 0.75,
	Estado.MAGIA: 1.3,
	Estado.DANO: 0.45,
	Estado.GOLPE_LADO: 0.66,
	Estado.GOLPE_REVES: 0.66,
	Estado.GIRO: 0.9,
	Estado.MERGULHO: 0.7,
	Estado.FORTE: 0.8,
	Estado.ARREMESSO: 0.6,
	Estado.SOCO: 0.42,
	Estado.CORTE: 0.55,
	Estado.DESLIZE: 0.3,
	Estado.APARAR: 0.32,
	Estado.BEBER: 1.0,
	Estado.RECUO: 0.6,
	Estado.ROLAR: 0.5,
	Estado.ESTOCADA: 0.6,
	Estado.VARRER: 0.75,
	Estado.DISPARO: 0.5,
	Estado.PANCADA: 0.95,
}
## Ponto (0..1) da animação em que o golpe fica "preso" durante o aviso
## (preparar/soltar) e ponto do impacto.
const PONTO_PREPARO := {Estado.ATACAR: 0.42, Estado.MAGIA: 0.42, Estado.FORTE: 0.02}
## Fração da animação em que o golpe com arma acerta (para casar com GolpesArmas).
const CONTATO_ARMA := {Estado.CORTE: 0.4, Estado.VARRER: 0.48, Estado.ESTOCADA: 0.45, Estado.PANCADA: 0.4737}
const PONTO_IMPACTO := {Estado.ATACAR: 0.56, Estado.MAGIA: 0.6, Estado.FORTE: 0.24}
## Tempo de "aviso" (tremor e clarão) antes de quebrar, por estilo de morte.
const PRE_MORTE := {Morte.DESMONTAR: 0.25, Morte.EXPLODIR: 0.4, Morte.DESMORONAR: 0.75, Morte.DESINTEGRAR: 0.5}
const VIDA_DESTROCOS := 4.0
const MAX_DESTROCOS := 900

signal acao_terminou(estado: Estado)

## War Above Crater: quantas criaturas estão se despedaçando agora. Com muitas mortes
## juntas (batalha grande), cada uma solta menos voxels e não acende luz.
static var mortes_ativas := 0
var _contou_morte := false

@export var locomocao := Locomocao.BIPEDE
## Multiplica a velocidade de todas as animações (golens < 1).
@export var velocidade := 1.0
## Ataca com os dois braços ao mesmo tempo (golens).
@export var ataque_duplo := false
@export var cor_magia := Color("#8fe3ff")
@export var estilo_morte := Morte.DESMONTAR
## Tamanho de um voxel em metros (preenchido pelo VoxelBuilder).
@export var tamanho_voxel := 0.1

var andando := false
## Ritmo da passada (1 = andar normal) e quanto está correndo (0..1).
var cadencia := 1.0
var corrida := 0.0
var _fase_passo := 0.0
var morto := false
## Carga do golpe forte (0 = não está carregando; 1 = carga máxima).
var carga := 0.0
## Arco seguro demais no máximo: o braço cansa e treme (0..1).
var tremor_arco := 0.0
## No ar (pulo): encolhe as pernas.
var no_ar := false
## Falso enquanto a bolsa foi arremessada (esconde a parte "bolsa").
var bolsa_na_mao := true
## Lado do soco (alterna a cada SOCO).
var _lado_soco := 1.0
## Guarda erguida (bolsa ou braços na frente do corpo).
var guarda := false
## Postura quebrada: cambaleia, aberto para o golpe fatal.
var atordoado := false
## Agachado (furtividade).
var agachado := false
## Arma na mão: "" (bolsa ou nada), "corpo" (lâminas, machados...) ou "arco".
## Muda as poses de guarda, carga e golpe forte.
var arma := ""
## Preso no ponto de preparo do golpe (aviso) até soltar().
var _segurando := false
var _t_segura := 0.0
var _suave_guarda := 0.0
var _suave_agachado := 0.0
var _suave_atordoado := 0.0

var _t := 0.0
var _acao := -1
var _p := 0.0
var _passo := 0.0
var _flash := 0.0
var _t_morte := 0.0
var _fase_morte := 0  # 1 aviso, 2 peças voando, 3 destroços, 4 fim
var _pecas: Array[Dictionary] = []
var _destrocos: MultiMeshInstance3D
var _pedacos: Array[Dictionary] = []
var _t_destrocos := 0.0
var _raiz: Node3D
var _partes: Dictionary = {}
## Escala extra por parte (ex.: bolsa maior). Aplicada a cada quadro.
var escala_partes: Dictionary = {}
var _repouso: Dictionary = {}
var _malhas: Array[MeshInstance3D] = []
var _altura := -1.0
## Arma de duas mãos: o braço esquerdo acompanha o direito.
var duas_maos := false
## Base da arma na mão ("lanca", "espada"...): cada uma tem pose e golpes
## próprios (GolpesArmas). Vazio = animação genérica.
var tipo_arma := ""
## Passo do combo do golpe atual (escolhe a animação da arma).
var passo_golpe := 0
## Nó na mão direita que segura a arma (ModelosItens.prender): gira a arma
## em relação ao braço.
var punho: Node3D
## Morte "aniquilado" (morreu num golpe só): explode na hora, muito mais forte,
## jogando os voxels na direção do golpe.
var super_morte := false
var empurrao := Vector3.ZERO
## Buracos abertos por golpes: parte -> Array[Vector4] (centro local, raio)
var _buracos: Dictionary = {}


func _ready() -> void:
	_raiz = get_node("Raiz")
	for no in find_children("*", "Node3D", true, false):
		if no.has_meta("parte"):
			_partes[no.get_meta("parte")] = no
			_repouso[no.get_meta("parte")] = no.transform
		if no is MeshInstance3D:
			_malhas.append(no)
	_t = randf() * 10.0


## Ações para replicar na rede (co-op): 0 tocar, 1 preparar, 2 soltar, 3 parar.
signal acao_rede(tipo: int, estado: int)
var _preparando := false


func tocar(estado: Estado) -> void:
	if morto:
		return
	if not _preparando and estado != Estado.PARADO and estado != Estado.ANDAR:
		acao_rede.emit(0, estado)
	match estado:
		Estado.MORRER:
			pass
		Estado.PARADO:
			andando = false
		Estado.ANDAR:
			andando = true
		_:
			_acao = estado
			_p = 0.0
			_segurando = false
			if estado == Estado.SOCO:
				_lado_soco = -_lado_soco
			if estado == Estado.MAGIA:
				_emitir_magia()

	if estado == Estado.MORRER:
		_acao = -1
		morto = true
		_t_morte = 0.0
		_fase_morte = 1


## Começa um golpe e para no ponto de preparo (o aviso), tremendo, até soltar().
func preparar(estado: Estado) -> void:
	_preparando = true
	tocar(estado)
	_preparando = false
	acao_rede.emit(1, estado)
	_segurando = PONTO_PREPARO.has(estado)
	_t_segura = 0.0


## Solta o golpe preparado: a animação segue até o impacto.
func soltar() -> void:
	_segurando = false
	acao_rede.emit(2, 0)


## Segundos entre soltar() e o impacto (depende da velocidade).
func tempo_ate_impacto(estado: Estado) -> float:
	return (PONTO_IMPACTO.get(estado, 0.5) - PONTO_PREPARO.get(estado, 0.0)) * DURACAO.get(estado, 0.6) / maxf(0.05, velocidade)


## Segundos do começo até o ponto de preparo.
func tempo_ate_preparo(estado: Estado) -> float:
	return PONTO_PREPARO.get(estado, 0.0) * DURACAO.get(estado, 0.6) / maxf(0.05, velocidade)


func em_acao() -> bool:
	return _acao != -1


func acao_atual() -> int:
	return _acao


## Interrompe a ação atual (sem tocar outra).
func parar_acao() -> void:
	if _acao != -1:
		acao_rede.emit(3, 0)
	_acao = -1
	_p = 0.0
	_segurando = false


## Volta à vida (limpa os destroços e remonta as partes).
func reviver() -> void:
	morto = false
	guarda = false
	atordoado = false
	agachado = false
	_segurando = false
	_fase_morte = 0
	_acao = -1
	_p = 0.0
	if is_instance_valid(_destrocos):
		_destrocos.queue_free()
	_destrocos = null
	_pedacos.clear()
	for peca in _pecas:
		var no: Node3D = peca["no"]
		no.top_level = false
		no.visible = true
	_pecas.clear()
	for nome in _partes:
		_partes[nome].transform = _repouso[nome]
		_partes[nome].visible = true
	_raiz.transform = Transform3D.IDENTITY
	_raiz.visible = true
	_aplicar_flash(0.0)


func tem_parte(nome: String) -> bool:
	return _partes.has(nome)


## Nó de uma parte (para prender luzes/partículas nela). null se não existir.
func no_parte(nome: String) -> Node3D:
	return _partes.get(nome)


## Aura elemental (cor.a = força) nas malhas das partes dadas; vazio = corpo todo.
func definir_aura(cor: Color, partes: Array = []) -> void:
	var alvos: Array = []
	if partes.is_empty():
		alvos = _malhas
	else:
		for nome: String in partes:
			if _partes.has(nome):
				for filho in _partes[nome].get_children():
					if filho is MeshInstance3D:
						alvos.append(filho)
	for m: MeshInstance3D in alvos:
		m.set_instance_shader_parameter("aura", cor)


## Tinge as malhas das partes dadas (cor.a = quanto).
func definir_tinta(cor: Color, partes: Array) -> void:
	for nome: String in partes:
		if _partes.has(nome):
			for filho in _partes[nome].get_children():
				if filho is MeshInstance3D and filho.name == "Malha":
					filho.set_instance_shader_parameter("tinta", cor)


# --- Laço ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta * velocidade
	_passo = move_toward(_passo, 1.0 if andando and not morto else 0.0, delta * 6.0)
	_fase_passo += delta * 7.0 * cadencia
	if morto:
		_processar_morte(delta)
		return
	_suave_guarda = move_toward(_suave_guarda, 1.0 if guarda else 0.0, delta * 9.0)
	_suave_agachado = move_toward(_suave_agachado, 1.0 if agachado else 0.0, delta * 6.0)
	_suave_atordoado = move_toward(_suave_atordoado, 1.0 if atordoado else 0.0, delta * 5.0)
	if _acao != -1:
		_p = minf(_p + delta * velocidade / DURACAO[_acao], 1.0)
		if _segurando and _p >= PONTO_PREPARO.get(_acao, 0.0):
			_p = PONTO_PREPARO[_acao]
			_t_segura += delta
		if _p >= 1.0:
			var fim: int = _acao
			_acao = -1
			_p = 0.0
			acao_terminou.emit(fim)

	for nome in _partes:
		_partes[nome].transform = _repouso[nome]
	if is_instance_valid(punho):
		punho.basis = Basis.IDENTITY
	for nome in escala_partes:
		if _partes.has(nome):
			_partes[nome].scale = Vector3.ONE * escala_partes[nome]
	_raiz.transform = Transform3D.IDENTITY

	match locomocao:
		Locomocao.BIPEDE: _bipede()
		Locomocao.ARANHA: _aranha()
		Locomocao.FLUTUANTE: _flutuante()
	_extras()
	if arma != "" and _acao == -1 and carga <= 0.0 and locomocao == Locomocao.BIPEDE and _suave_guarda < 0.5:
		_prontidao()
	if no_ar:
		_rot("perna_e", Vector3.RIGHT, -0.9)
		_rot("perna_d", Vector3.RIGHT, -0.5)
		_rot("braco_e", Vector3.BACK, 0.5)
		_rot("braco_d", Vector3.BACK, -0.5)
	if carga > 0.0 and _acao == -1:
		_carregando()
	if _suave_agachado > 0.0:
		_agachar(_suave_agachado)
	if _suave_guarda > 0.0 and _acao == -1:
		_guarda(_suave_guarda)
	if _suave_atordoado > 0.0:
		_atordoar(_suave_atordoado)
	_pose_da_acao()
	if _acao in [Estado.ROLAR, Estado.DESLIZE, Estado.MERGULHO, Estado.RECUO]:
		_nao_afundar()


func _pose_da_acao() -> void:
	if _golpe_proprio():
		_animar_golpe_arma()
	else:
		_pose_padrao()
	_pos_acao()


## O golpe atual tem animação própria da arma na mão?
func _golpe_proprio() -> bool:
	return arma == "corpo" and CONTATO_ARMA.has(_acao) and GolpesArmas.tem(tipo_arma) and locomocao == Locomocao.BIPEDE


func _pose_padrao() -> void:
	match _acao:
		Estado.ATACAR: _atacar(_p)
		Estado.MAGIA: _magia(_p)
		Estado.DANO: _dano(_p)
		Estado.GOLPE_LADO: _varrida(_p, 1.0)
		Estado.GOLPE_REVES: _varrida(_p, -1.0)
		Estado.GIRO: _giro(_p)
		Estado.MERGULHO: _mergulho(_p)
		Estado.FORTE: _forte(_p)
		Estado.ARREMESSO: _arremesso(_p)
		Estado.SOCO: _soco(_p)
		Estado.CORTE: _corte(_p)
		Estado.DESLIZE: _deslize(_p)
		Estado.APARAR: _aparar(_p)
		Estado.BEBER: _beber(_p)
		Estado.RECUO: _recuo(_p)
		Estado.ROLAR: _rolar(_p)
		Estado.ESTOCADA: _estocada(_p)
		Estado.VARRER: _varrer(_p)
		Estado.DISPARO: _disparo_besta(_p) if arma == "besta" else _disparo(_p)
		Estado.PANCADA: _pancada_arma(_p)


func _pos_acao() -> void:
	if _segurando:
		# aviso: treme no ponto de preparo
		var k := minf(1.0, _t_segura * 2.0)
		_raiz.position.x += sin(_t * 60.0) * 0.012 * k
	if duas_maos and _partes.has("braco_e") and _partes.has("braco_d"):
		_partes["braco_e"].basis = _partes["braco_d"].basis
	if _partes.has("bolsa"):
		_partes["bolsa"].visible = bolsa_na_mao
	var fl := 0.0
	if _acao == Estado.DANO:
		fl = (1.0 - _p) * 0.8
	elif _segurando:
		fl = 0.12 + 0.12 * sin(_t_segura * 22.0)
	elif atordoado:
		fl = 0.18 + 0.12 * sin(_t * 9.0)
	_aplicar_flash(fl)


# --- Locomoção ----------------------------------------------------------------

func _bipede() -> void:
	var c := _fase_passo if cadencia != 1.0 else _t * 7.0
	var a := _passo
	var cr := corrida * a
	var respira := sin(_t * 2.0)
	_rot("perna_e", Vector3.RIGHT, sin(c) * (0.7 + 0.3 * cr) * a)
	_rot("perna_d", Vector3.RIGHT, -sin(c) * (0.7 + 0.3 * cr) * a)
	_rot("braco_e", Vector3.RIGHT, -sin(c) * (0.6 + 0.35 * cr) * a + respira * 0.05)
	_rot("braco_d", Vector3.RIGHT, sin(c) * (0.6 + 0.35 * cr) * a - respira * 0.05)
	_mover("tronco", Vector3(0, absf(sin(c)) * (0.035 + 0.03 * cr) * a + respira * 0.008, 0))
	if cr > 0.0:
		_rot("tronco", Vector3.RIGHT, 0.2 * cr)
	_rot("tronco", Vector3.UP, sin(c) * 0.08 * a)
	_rot("cabeca", Vector3.RIGHT, sin(_t * 1.7) * 0.04)
	_rot("cabeca", Vector3.UP, sin(_t * 0.6) * 0.15 * (1.0 - a))
	_rot("bolsa", Vector3.RIGHT, absf(sin(c)) * 0.12 * a + respira * 0.03)


func _aranha() -> void:
	var c := _t * 9.0
	for nome: String in _partes:
		if not nome.begins_with("pata_"):
			continue
		var f: float = _partes[nome].get_meta("fase", 0.0)
		var lado := signf(_repouso[nome].origin.x)
		_rot(nome, Vector3.UP, sin(c + f) * 0.35 * _passo + sin(_t * 3.0 + f) * 0.04)
		_rot(nome, Vector3.BACK, lado * maxf(0.0, cos(c + f)) * 0.4 * _passo)
	_mover("corpo", Vector3(0, sin(c * 2.0) * 0.015 * _passo + sin(_t * 2.0) * 0.01, 0))


func _flutuante() -> void:
	_raiz.position.y += sin(_t * 2.0) * 0.08
	var principal := "tronco" if _partes.has("tronco") else "corpo"
	_rot(principal, Vector3.UP, sin(_t * 0.7) * 0.15)
	_rot(principal, Vector3.RIGHT, 0.15 * _passo)
	_rot("braco_e", Vector3.RIGHT, sin(_t * 1.6) * 0.15 - 0.2 * _passo)
	_rot("braco_d", Vector3.RIGHT, sin(_t * 1.6 + 1.5) * 0.15 - 0.2 * _passo)
	_rot("cabeca", Vector3.RIGHT, sin(_t * 1.3) * 0.06)


## Partes que se movem do mesmo jeito em qualquer criatura.
func _extras() -> void:
	for nome: String in _partes:
		var f: float = _partes[nome].get_meta("fase", 0.0)
		if nome.begins_with("tentaculo_"):
			_rot(nome, Vector3.RIGHT, sin(_t * 2.4 + f) * 0.35)
			_rot(nome, Vector3.BACK, cos(_t * 1.9 + f) * 0.25)
		elif nome.begins_with("orbita_"):
			_rot(nome, Vector3.UP, _t * 1.6 + f)
	_rot("cauda", Vector3.RIGHT, sin(_t * 2.5) * 0.2 + 0.3 * _passo)
	_rot("cauda", Vector3.BACK, sin(_t * 1.7) * 0.15)
	_rot("foco", Vector3.UP, _t * 1.2)


# --- Ações --------------------------------------------------------------------

func _atacar(p: float) -> void:
	var investida := sin(clampf((p - 0.4) / 0.6, 0.0, 1.0) * PI)
	if _partes.has("bolsa"):
		_golpe_bolsa(p)
	elif _partes.has("braco_d"):
		var ang: float
		if p < 0.45:
			ang = lerpf(0.0, -2.6, ease(p / 0.45, 0.5))
		elif p < 0.6:
			ang = lerpf(-2.6, -0.5, (p - 0.45) / 0.15)
		else:
			ang = lerpf(-0.5, 0.0, (p - 0.6) / 0.4)
		_rot("braco_d", Vector3.RIGHT, ang)
		if ataque_duplo:
			_rot("braco_e", Vector3.RIGHT, ang)
		_rot("tronco", Vector3.RIGHT, investida * 0.25)
		_raiz.position.z += investida * 0.15
	else:
		# Sem braços: empina e dá o bote (aranhas, olhos, insetos).
		var empina := sin(clampf(p / 0.45, 0.0, 1.0) * PI * 0.5) * (1.0 - investida)
		var principal := "corpo" if _partes.has("corpo") else "tronco"
		_rot(principal, Vector3.RIGHT, -0.5 * empina + 0.2 * investida)
		for nome: String in ["pata_0", "pata_1"]:
			_rot(nome, Vector3.RIGHT, -1.0 * empina + 0.4 * investida)
		_raiz.position.z += investida * 0.3
		_raiz.scale = Vector3.ONE * (1.0 + 0.08 * investida)


## O explorador gira a bolsa por cima do ombro e a esmaga na frente.
func _golpe_bolsa(p: float) -> void:
	var ang: float
	var corpo: float
	if p < 0.3:  # puxa a bolsa para trás e se abaixa
		var k := ease(p / 0.3, 0.5)
		ang = lerpf(0.0, -0.5, k)
		corpo = lerpf(0.0, -0.2, k)
	elif p < 0.5:  # arco por cima da cabeça até o chão
		var k := ease((p - 0.3) / 0.2, 2.2)
		ang = lerpf(-0.5, 3.75, k)
		corpo = lerpf(-0.2, 0.45, k)
	elif p < 0.66:  # impacto
		ang = 3.75
		corpo = 0.45
	else:  # recolhe
		var k := ease((p - 0.66) / 0.34, 0.45)
		ang = lerpf(3.75, 0.0, k)
		corpo = lerpf(0.45, 0.0, k)
	_rot("tronco", Vector3.RIGHT, corpo)
	_rot("bolsa", Vector3.RIGHT, ang)
	# bolsa estica no ar e achata no impacto
	if _partes.has("bolsa"):
		var achata := 0.0
		if p >= 0.48 and p < 0.66:
			achata = sin((p - 0.48) / 0.18 * PI)
		var esc: float = escala_partes.get("bolsa", 1.0)
		_partes["bolsa"].scale = Vector3(1.0 + 0.25 * achata, 1.0 - 0.2 * achata, 1.0 + 0.15 * achata) * esc
	var braco := clampf(ang, -0.5, 3.0) / 3.0
	_rot("braco_d", Vector3.RIGHT, -2.9 * braco)
	_rot("braco_e", Vector3.RIGHT, -2.9 * braco)
	_rot("cabeca", Vector3.RIGHT, corpo * 0.4)
	_raiz.position.z += maxf(0.0, corpo) * 0.35
	_raiz.position.y -= maxf(0.0, corpo) * 0.12


# --- Golpes de bolsa -------------------------------------------------------------
# A bolsa pende do ombro (pivô na alça). Inclinar em X levanta a bolsa para
# trás/cima; girar em Y a leva em volta do corpo (PI = na frente).

## Bolsa esticada na horizontal (inclina) e girando em volta do corpo.
func _bolsa_orbita(inclina: float, volta: float) -> void:
	if not _partes.has("bolsa"):
		return
	_partes["bolsa"].rotate_object_local(Vector3.UP, volta)
	_partes["bolsa"].rotate_object_local(Vector3.RIGHT, inclina)


## Varrida de lado: lado = 1 da direita para a esquerda, -1 o revés.
func _varrida(p: float, lado: float) -> void:
	var volta: float
	var inclina: float
	var torcao: float
	if p < 0.38:  # prepara: bolsa vai para o lado, tronco torce para trás
		var k := ease(p / 0.38, 0.5)
		volta = lerpf(0.0, PI * 0.5, k)
		inclina = lerpf(0.0, 1.25, k)
		torcao = lerpf(0.0, 0.7, k)
	elif p < 0.55:  # varre pela frente
		var k := ease((p - 0.38) / 0.17, 1.8)
		volta = lerpf(PI * 0.5, PI * 1.55, k)
		inclina = 1.25
		torcao = lerpf(0.7, -0.8, k)
	else:  # recolhe
		var k := ease((p - 0.55) / 0.45, 0.5)
		volta = lerpf(PI * 1.55, TAU, k)
		inclina = lerpf(1.25, 0.0, k)
		torcao = lerpf(-0.8, 0.0, k)
	_rot("tronco", Vector3.UP, torcao * lado)
	_bolsa_orbita(inclina, volta * lado)
	var braco := sin(clampf(p / 0.8, 0.0, 1.0) * PI)
	_rot("braco_d", Vector3.RIGHT, -1.4 * braco)
	_rot("braco_e", Vector3.RIGHT, -1.1 * braco)
	_rot("braco_d", Vector3.BACK, 0.6 * braco * lado)
	_raiz.position.z += sin(clampf((p - 0.2) / 0.5, 0.0, 1.0) * PI) * 0.15


## Giro de 360°: o corpo roda com a bolsa esticada, acertando tudo em volta.
func _giro(p: float) -> void:
	var k := ease(clampf((p - 0.1) / 0.7, 0.0, 1.0), -1.6)
	_raiz.rotate_y(-k * TAU)
	var abre := sin(clampf(p / 0.9, 0.0, 1.0) * PI)
	_bolsa_orbita(1.35 * abre, PI * 0.5 * abre)
	_rot("braco_d", Vector3.BACK, -1.2 * abre)
	_rot("braco_e", Vector3.BACK, 1.2 * abre)
	_raiz.position.y += sin(clampf(p / 0.8, 0.0, 1.0) * PI) * 0.18


## Golpe vertical: bolsa por cima da cabeça até o chão.
## `ini` = inclinação de partida, `t_subida`/`t_desce` = fases.
func _pancada(p: float, ini: float, t_subida: float, t_desce: float) -> void:
	var ang: float
	var corpo: float
	if p < t_subida:
		var k := ease(p / t_subida, 0.5)
		ang = lerpf(ini, 2.3, k)
		corpo = lerpf(0.0, -0.25, k)
	elif p < t_subida + t_desce:
		var k := ease((p - t_subida) / t_desce, 2.2)
		ang = lerpf(2.3, 3.8, k)
		corpo = lerpf(-0.25, 0.5, k)
	elif p < t_subida + t_desce + 0.18:
		ang = 3.8
		corpo = 0.5
	else:
		var k := ease((p - t_subida - t_desce - 0.18) / maxf(0.01, 1.0 - t_subida - t_desce - 0.18), 0.45)
		ang = lerpf(3.8, 0.0, k)
		corpo = lerpf(0.5, 0.0, k)
	_rot("tronco", Vector3.RIGHT, corpo)
	_rot("bolsa", Vector3.RIGHT, ang)
	if _partes.has("bolsa"):
		var esc: float = escala_partes.get("bolsa", 1.0)
		var achata := 0.0
		var t0 := t_subida + t_desce - 0.04
		if p >= t0 and p < t0 + 0.2:
			achata = sin((p - t0) / 0.2 * PI)
		_partes["bolsa"].scale = Vector3(1.0 + 0.3 * achata, 1.0 - 0.25 * achata, 1.0 + 0.2 * achata) * esc
	var braco := clampf(ang, 0.0, 3.0) / 3.0
	_rot("braco_d", Vector3.RIGHT, -2.9 * braco)
	_rot("braco_e", Vector3.RIGHT, -2.9 * braco)
	_rot("cabeca", Vector3.RIGHT, corpo * 0.4)
	_raiz.position.z += maxf(0.0, corpo) * 0.3


func _mergulho(p: float) -> void:
	_pancada(p, 0.0, 0.25, 0.2)


func _forte(p: float) -> void:
	if arma != "":
		_forte_arma(p)
		return
	_pancada(p, 2.3, 0.02, 0.22)
	_raiz.position.y -= sin(clampf((p - 0.2) / 0.4, 0.0, 1.0) * PI) * 0.1


## Arma na mão, sem golpear: braço armado à frente, lâmina erguida (e o
## balanço da corrida amortecido para a arma não sacudir).
func _prontidao() -> void:
	var c := _fase_passo if cadencia != 1.0 else _t * 7.0
	var a := _passo
	if arma == "arco":
		_rot("braco_e", Vector3.RIGHT, -0.45 + sin(c) * 0.35 * a)
		_rot("braco_e", Vector3.BACK, -0.12)
		return
	if arma == "besta":
		# besta baixa, as duas mãos nela, pronta para erguer
		_rot("braco_d", Vector3.RIGHT, -1.25 - sin(c) * 0.1 * a + sin(_t * 2.0) * 0.02)
		_rot("braco_d", Vector3.BACK, 0.1)
		_rot("braco_e", Vector3.RIGHT, -1.3 + sin(c) * 0.1 * a)
		_rot("braco_e", Vector3.BACK, -0.55)
		return
	if arma == "corpo" and GolpesArmas.PRONTO.has(tipo_arma):
		_aplicar_canais(GolpesArmas.PRONTO[tipo_arma], 0.75)
		_rot("braco_d", Vector3.RIGHT, sin(_t * 2.0) * 0.03)
		return
	_rot("braco_d", Vector3.RIGHT, -0.6 - sin(c) * 0.4 * a + sin(_t * 2.0) * 0.03)
	_rot("braco_d", Vector3.BACK, 0.18)
	if duas_maos:
		_rot("braco_e", Vector3.RIGHT, -0.6 + sin(c) * 0.4 * a)


## Pose de carga: bolsa erguida atrás da cabeça, tremendo cada vez mais.
func _carregando() -> void:
	var c := clampf(carga, 0.0, 1.0)
	var tremor := sin(_t * 70.0) * 0.04 * c
	if arma == "arco":
		# puxa a corda: braço esquerdo esticado, direito recuando
		_rot("tronco", Vector3.UP, 0.35)
		_rot("braco_e", Vector3.RIGHT, -1.55)
		_rot("braco_e", Vector3.BACK, -0.35)
		var cansa := (sin(_t * 41.0) * 0.6 + sin(_t * 67.0) * 0.4) * 0.09 * tremor_arco
		_rot("braco_e", Vector3.UP, cansa)
		_rot("braco_d", Vector3.RIGHT, -1.45 + 0.1 * c + tremor + cansa)
		_rot("braco_d", Vector3.BACK, 0.5 + 0.5 * c)
		_rot("tronco", Vector3.RIGHT, -0.08 * c)
		_raiz.position.x += cansa * 0.12
		return
	if arma == "besta":
		_pose_mira_besta(1.0, sin(_t * 70.0) * 0.02 * c)
		return
	if arma == "corpo":
		# arma erguida acima do ombro, tremendo
		_rot("braco_d", Vector3.RIGHT, -2.8 - 0.2 * c + tremor)
		_rot("braco_e", Vector3.RIGHT, -2.2)
		_rot("tronco", Vector3.UP, 0.35 * c)
		_rot("tronco", Vector3.RIGHT, -0.2 - 0.1 * c)
		_raiz.position.y -= 0.06 * c
		_raiz.position.x += tremor * 0.5
		return
	_rot("bolsa", Vector3.RIGHT, 2.1 + 0.3 * c + tremor)
	_rot("tronco", Vector3.RIGHT, -0.25 - 0.1 * c)
	_rot("braco_d", Vector3.RIGHT, -2.7)
	_rot("braco_e", Vector3.RIGHT, -2.7)
	_raiz.position.y -= 0.08 * c
	_raiz.position.x += tremor * 0.5
	if _partes.has("bolsa"):
		var esc: float = escala_partes.get("bolsa", 1.0)
		_partes["bolsa"].scale = Vector3.ONE * esc * (1.0 + 0.12 * c + absf(tremor))


## Arremesso: puxa a bolsa para trás e lança por cima do ombro.
func _arremesso(p: float) -> void:
	var ang: float
	if p < 0.35:
		ang = lerpf(0.0, -0.9, ease(p / 0.35, 0.5))
	elif p < 0.5:
		ang = lerpf(-0.9, 2.6, ease((p - 0.35) / 0.15, 2.0))
	else:
		ang = 2.6
	_rot("bolsa", Vector3.RIGHT, ang)
	var lanca := sin(clampf((p - 0.3) / 0.6, 0.0, 1.0) * PI)
	_rot("tronco", Vector3.UP, 0.5 * (1.0 - lanca) - 0.4 * lanca)
	_rot("tronco", Vector3.RIGHT, 0.35 * lanca)
	_rot("braco_d", Vector3.RIGHT, lerpf(0.6, -2.4, clampf((p - 0.3) / 0.25, 0.0, 1.0)) * (1.0 - clampf((p - 0.75) / 0.25, 0.0, 1.0)))


## Soco (alterna os braços).
func _soco(p: float) -> void:
	var k := sin(clampf(p / 0.7, 0.0, 1.0) * PI)
	var braco := "braco_d" if _lado_soco > 0.0 else "braco_e"
	_rot(braco, Vector3.RIGHT, -1.6 * k)
	_rot("tronco", Vector3.UP, -0.45 * k * _lado_soco)
	_raiz.position.z += 0.12 * k


## Corte com a arma do bolso (braço direito, de cima para baixo).
func _corte(p: float) -> void:
	var ang: float
	if p < 0.3:
		ang = lerpf(0.0, -2.7, ease(p / 0.3, 0.5))
	elif p < 0.55:
		ang = lerpf(-2.7, -0.3, ease((p - 0.3) / 0.25, 2.0))
	else:
		ang = lerpf(-0.3, 0.0, (p - 0.55) / 0.45)
	_rot("braco_d", Vector3.RIGHT, ang)
	_rot("tronco", Vector3.RIGHT, clampf(-ang, 0.0, 1.0) * 0.15)
	_rot("tronco", Vector3.UP, -0.3 * sin(p * PI))


## Guarda: bolsa (ou braços) na frente do corpo.
func _guarda(k: float) -> void:
	if arma != "":
		_rot("braco_d", Vector3.RIGHT, -1.35 * k)
		_rot("braco_d", Vector3.BACK, 0.9 * k)
		_rot("braco_e", Vector3.RIGHT, -1.2 * k)
		_rot("braco_e", Vector3.BACK, -0.5 * k)
		_rot("tronco", Vector3.RIGHT, 0.12 * k)
		_raiz.position.z -= 0.05 * k
		return
	if _partes.has("bolsa") and bolsa_na_mao:
		_bolsa_orbita(1.0 * k, PI * 0.85 * k)
		_rot("braco_d", Vector3.RIGHT, -1.3 * k)
		_rot("braco_e", Vector3.RIGHT, -1.1 * k)
		_rot("braco_d", Vector3.BACK, 0.35 * k)
		_rot("tronco", Vector3.RIGHT, 0.12 * k)
	elif _partes.has("braco_d"):
		_rot("braco_d", Vector3.RIGHT, -1.6 * k)
		_rot("braco_e", Vector3.RIGHT, -1.6 * k)
		_rot("braco_d", Vector3.BACK, 0.7 * k)
		_rot("braco_e", Vector3.BACK, -0.7 * k)
		_rot("tronco", Vector3.RIGHT, 0.15 * k)
	else:
		var principal := "corpo" if _partes.has("corpo") else "tronco"
		_rot(principal, Vector3.RIGHT, -0.25 * k)
	_raiz.position.z -= 0.05 * k


## Postura quebrada: curvado, cabeça baixa, balançando.
func _atordoar(k: float) -> void:
	var balanca := sin(_t * 3.0) * 0.12
	var principal := "tronco" if _partes.has("tronco") else "corpo"
	_rot(principal, Vector3.RIGHT, 0.55 * k)
	_rot(principal, Vector3.BACK, balanca * k)
	_rot("cabeca", Vector3.RIGHT, 0.45 * k)
	_rot("braco_d", Vector3.RIGHT, 0.4 * k)
	_rot("braco_e", Vector3.RIGHT, 0.4 * k)
	_raiz.position.y -= 0.1 * k


func _agachar(k: float) -> void:
	_rot("tronco", Vector3.RIGHT, 0.35 * k)
	_rot("perna_e", Vector3.RIGHT, -0.7 * k)
	_rot("perna_d", Vector3.RIGHT, -0.5 * k)
	_rot("cabeca", Vector3.RIGHT, -0.2 * k)
	_raiz.position.y -= 0.2 * k


## Aparar: a bolsa estala para a frente com um tranco.
func _aparar(p: float) -> void:
	var k := sin(clampf(p / 0.9, 0.0, 1.0) * PI)
	if arma != "":
		_rot("braco_d", Vector3.BACK, 1.1)
		_rot("braco_e", Vector3.BACK, -0.6)
	elif bolsa_na_mao:
		_bolsa_orbita(1.15, PI * 0.9)
	_rot("braco_d", Vector3.RIGHT, -1.5)
	_rot("braco_e", Vector3.RIGHT, -1.3)
	_rot("tronco", Vector3.RIGHT, -0.15 * k)
	_raiz.position.z -= 0.12 * k


## Bebe do frasco: braço à boca, cabeça para trás.
func _beber(p: float) -> void:
	var k := sin(clampf(p / 0.95, 0.0, 1.0) * PI)
	_rot("braco_e", Vector3.RIGHT, -2.4 * k)
	_rot("braco_e", Vector3.BACK, -0.5 * k)
	_rot("cabeca", Vector3.RIGHT, -0.45 * k)
	_rot("tronco", Vector3.RIGHT, -0.1 * k)


## Recuo: golpe aparado ou guarda quebrada; tropeça para trás.
func _recuo(p: float) -> void:
	var k := sin(clampf(p, 0.0, 1.0) * PI)
	var principal := "tronco" if _partes.has("tronco") else "corpo"
	_rot(principal, Vector3.RIGHT, -0.5 * k)
	_rot("cabeca", Vector3.RIGHT, -0.35 * k)
	_rot("braco_d", Vector3.RIGHT, -0.9 * k)
	_rot("braco_e", Vector3.RIGHT, -0.7 * k)
	_rot("braco_d", Vector3.BACK, 0.8 * k)
	_rot("braco_e", Vector3.BACK, -0.8 * k)
	_raiz.position.z -= 0.18 * k


## Rolamento de esquiva: cambalhota para a frente.
func _rolar(p: float) -> void:
	var q := clampf(p / 0.85, 0.0, 1.0)
	var k := ease(q, -1.4)
	var dobra := sin(q * PI)
	if _altura < 0.0:
		_altura = _medir_altura()
	# encolhe (bola) e gira em volta do PRÓPRIO centro, não dos pés
	_rot("perna_e", Vector3.RIGHT, -1.4 * dobra)
	_rot("perna_d", Vector3.RIGHT, -1.4 * dobra)
	_rot("braco_e", Vector3.RIGHT, -1.0 * dobra)
	_rot("braco_d", Vector3.RIGHT, -1.0 * dobra)
	_rot("tronco", Vector3.RIGHT, 0.6 * dobra)
	_rot("cabeca", Vector3.RIGHT, 0.4 * dobra)
	var s := 1.0 - 0.38 * dobra
	var escala := Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	var giro := Transform3D(Basis(Vector3.RIGHT, k * TAU), Vector3.ZERO)
	var pivo := Transform3D(Basis(), Vector3(0, _altura * 0.42 * s, 0))
	_raiz.transform = pivo * giro * pivo.affine_inverse() * escala * _raiz.transform


## Altura do corpo em repouso (topo das malhas, no espaço do rig).
func _medir_altura() -> float:
	var topo := 0.6
	for mi in _malhas:
		var aabb := mi.get_aabb()
		var t := _ate_raiz(mi)
		for k in 8:
			topo = maxf(topo, (t * aabb.get_endpoint(k)).y)
	return topo


## Ponto mais baixo das malhas no espaço do rig (com a pose atual).
func _fundo_local() -> float:
	var fundo := INF
	for mi in _malhas:
		if not mi.visible:
			continue
		var aabb := mi.get_aabb()
		var t := _raiz.transform * _ate_raiz(mi)
		# 4 cantos de baixo e 4 de cima: o menor y é o que importa
		for k in 8:
			fundo = minf(fundo, (t * aabb.get_endpoint(k)).y)
	return fundo if fundo != INF else 0.0


## Transformação da malha até a Raiz (sem depender de estar na árvore).
func _ate_raiz(no: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var atual: Node = no
	while atual != null and atual != _raiz:
		t = (atual as Node3D).transform * t
		atual = atual.get_parent()
	return t


func _nao_afundar() -> void:
	var fundo := _fundo_local()
	if fundo < -0.02:
		_raiz.position.y -= fundo + 0.02


## Estocada (lança): recua o braço e estica para a frente com o corpo.
func _estocada(p: float) -> void:
	var braco: float
	var torcao: float
	var avanco: float
	if p < 0.4:
		var k := ease(p / 0.4, 0.5)
		braco = lerpf(0.0, -1.1, k)
		torcao = lerpf(0.0, 0.5, k)
		avanco = lerpf(0.0, -0.08, k)
	elif p < 0.55:
		var k := ease((p - 0.4) / 0.15, 2.0)
		braco = lerpf(-1.1, -1.6, k)
		torcao = lerpf(0.5, -0.35, k)
		avanco = lerpf(-0.08, 0.3, k)
	else:
		var k := ease((p - 0.55) / 0.45, 0.5)
		braco = lerpf(-1.6, 0.0, k)
		torcao = lerpf(-0.35, 0.0, k)
		avanco = lerpf(0.3, 0.0, k)
	_rot("braco_d", Vector3.RIGHT, braco)
	_rot("braco_e", Vector3.RIGHT, braco * 0.7)
	_rot("tronco", Vector3.UP, torcao)
	_rot("tronco", Vector3.RIGHT, maxf(0.0, avanco) * 0.6)
	_raiz.position.z += avanco


## Varrida larga com a arma (foice): da direita para a esquerda.
func _varrer(p: float) -> void:
	var torcao: float
	if p < 0.4:
		torcao = lerpf(0.0, 1.0, ease(p / 0.4, 0.5))
	elif p < 0.58:
		torcao = lerpf(1.0, -1.2, ease((p - 0.4) / 0.18, 1.8))
	else:
		torcao = lerpf(-1.2, 0.0, ease((p - 0.58) / 0.42, 0.5))
	var braco := sin(clampf(p / 0.85, 0.0, 1.0) * PI)
	_rot("tronco", Vector3.UP, torcao)
	_rot("braco_d", Vector3.RIGHT, -1.5 * braco)
	_rot("braco_d", Vector3.BACK, 0.4 * braco)
	_rot("braco_e", Vector3.RIGHT, -1.2 * braco)
	_raiz.position.z += sin(clampf((p - 0.3) / 0.4, 0.0, 1.0) * PI) * 0.12


## Disparo de arco: mira, solta e o braço da corda dá o tranco para trás.
func _disparo(p: float) -> void:
	var mira := sin(clampf(p / 0.95, 0.0, 1.0) * PI * 0.5 + PI * 0.5 * clampf((p - 0.6) / 0.4, 0.0, 1.0))
	var solta := clampf((p - 0.4) / 0.12, 0.0, 1.0)
	_rot("tronco", Vector3.UP, 0.35 * mira)
	_rot("braco_e", Vector3.RIGHT, -1.55 * mira)
	_rot("braco_e", Vector3.BACK, -0.35 * mira)
	_rot("braco_d", Vector3.RIGHT, (-1.45 + 0.4 * solta) * mira)
	_rot("braco_d", Vector3.BACK, (0.9 - 0.3 * solta) * mira)


## Besta no ombro: os dois braços esticados, cabeça baixa mirando.
func _pose_mira_besta(k: float, tremor := 0.0) -> void:
	_rot("tronco", Vector3.UP, 0.2 * k)
	_rot("braco_d", Vector3.RIGHT, -1.5 * k + tremor)
	_rot("braco_d", Vector3.BACK, 0.12 * k)
	_rot("braco_e", Vector3.RIGHT, -1.42 * k)
	_rot("braco_e", Vector3.BACK, -0.62 * k)
	_rot("cabeca", Vector3.RIGHT, 0.12 * k)
	_rot("cabeca", Vector3.UP, 0.15 * k)


## Disparo de besta: ergue ao ombro, dispara (coice forte), abaixa e
## recarrega puxando a corda com a mão esquerda, depois volta a ficar pronto.
func _disparo_besta(p: float) -> void:
	var ergue := smoothstep(0.0, 0.16, p) * (1.0 - smoothstep(0.34, 0.46, p))
	var coice := 0.0
	if p > 0.2 and p < 0.36:
		coice = sin((p - 0.2) / 0.16 * PI)
	var recarga := smoothstep(0.38, 0.48, p) * (1.0 - smoothstep(0.86, 0.98, p))
	_pose_mira_besta(ergue)
	# coice: arma e corpo jogados para trás e para cima
	_rot("braco_d", Vector3.RIGHT, -0.35 * coice)
	_rot("braco_e", Vector3.RIGHT, -0.3 * coice)
	_rot("tronco", Vector3.RIGHT, -0.18 * coice)
	_raiz.position.z -= 0.06 * coice
	if recarga > 0.0:
		# besta apontada para o chão, corpo curvado, mão esquerda puxa a corda
		var puxa := sin(clampf((p - 0.48) / 0.34, 0.0, 1.0) * PI)
		_rot("tronco", Vector3.RIGHT, 0.3 * recarga)
		_rot("cabeca", Vector3.RIGHT, 0.25 * recarga)
		_rot("braco_d", Vector3.RIGHT, -0.35 * recarga)
		_rot("braco_d", Vector3.BACK, 0.25 * recarga)
		_rot("braco_e", Vector3.RIGHT, (-1.1 + 0.85 * puxa) * recarga)
		_rot("braco_e", Vector3.BACK, (-0.5 + 0.25 * puxa) * recarga)
		_raiz.position.y -= 0.05 * recarga


## Pancada com as duas mãos (martelo, maça): ergue alto e desce com o corpo.
func _pancada_arma(p: float) -> void:
	var ang: float
	var corpo: float
	if p < 0.42:
		var k := ease(p / 0.42, 0.5)
		ang = lerpf(0.0, -3.0, k)
		corpo = lerpf(0.0, -0.25, k)
	elif p < 0.52:
		var k := ease((p - 0.42) / 0.1, 2.2)
		ang = lerpf(-3.0, -0.4, k)
		corpo = lerpf(-0.25, 0.45, k)
	elif p < 0.66:
		ang = -0.4
		corpo = 0.45
	else:
		var k := ease((p - 0.66) / 0.34, 0.5)
		ang = lerpf(-0.4, 0.0, k)
		corpo = lerpf(0.45, 0.0, k)
	_rot("braco_d", Vector3.RIGHT, ang)
	_rot("braco_e", Vector3.RIGHT, ang)
	_rot("braco_e", Vector3.BACK, -0.3 * clampf(-ang / 3.0, 0.0, 1.0))
	_rot("tronco", Vector3.RIGHT, corpo)
	_rot("cabeca", Vector3.RIGHT, corpo * 0.4)
	_raiz.position.z += maxf(0.0, corpo) * 0.3
	_raiz.position.y -= maxf(0.0, corpo) * 0.1


## Golpe forte com arma: desce de cima (já erguida na carga).
func _forte_arma(p: float) -> void:
	var ang: float
	var corpo: float
	if p < 0.24:
		var k := ease(p / 0.24, 2.2)
		ang = lerpf(-3.0, -0.3, k)
		corpo = lerpf(-0.25, 0.5, k)
	elif p < 0.45:
		ang = -0.3
		corpo = 0.5
	else:
		var k := ease((p - 0.45) / 0.55, 0.5)
		ang = lerpf(-0.3, 0.0, k)
		corpo = lerpf(0.5, 0.0, k)
	_rot("braco_d", Vector3.RIGHT, ang)
	_rot("braco_e", Vector3.RIGHT, ang * 0.8)
	_rot("tronco", Vector3.RIGHT, corpo)
	_raiz.position.z += maxf(0.0, corpo) * 0.35


## Deslize: abaixa e inclina para a frente.
func _deslize(p: float) -> void:
	var k := sin(clampf(p / 0.85, 0.0, 1.0) * PI)
	_rot("tronco", Vector3.RIGHT, 0.55 * k)
	_rot("perna_e", Vector3.RIGHT, -0.9 * k)
	_rot("perna_d", Vector3.RIGHT, 0.7 * k)
	_rot("braco_e", Vector3.RIGHT, 0.9 * k)
	_rot("braco_d", Vector3.RIGHT, 0.9 * k)
	_raiz.position.y -= 0.22 * k


func _magia(p: float) -> void:
	var k := sin(p * PI)
	_rot("braco_e", Vector3.RIGHT, -2.3 * k)
	_rot("braco_d", Vector3.RIGHT, -2.3 * k)
	_rot("cabeca", Vector3.RIGHT, -0.25 * k)
	_raiz.position.y += 0.12 * k
	for nome: String in _partes:
		if nome.begins_with("orbita_"):
			_rot(nome, Vector3.UP, k * 4.0)


func _dano(p: float) -> void:
	var k := sin(p * PI)
	var principal := "tronco" if _partes.has("tronco") else "corpo"
	_rot(principal, Vector3.RIGHT, -0.35 * k)
	_rot("cabeca", Vector3.RIGHT, -0.3 * k)
	_raiz.position.z -= 0.1 * k


# --- Morte -------------------------------------------------------------------

func _processar_morte(delta: float) -> void:
	_t_morte += delta
	match _fase_morte:
		1:
			var pre: float = 0.04 if super_morte else PRE_MORTE[estilo_morte]
			var k := clampf(_t_morte / pre, 0.0, 1.0)
			_aplicar_flash(0.25 + 0.25 * sin(_t_morte * 45.0))
			var tremor := 0.02 + 0.04 * k
			_raiz.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * tremor
			match estilo_morte:
				Morte.EXPLODIR:
					_raiz.scale = Vector3.ONE * (1.0 + 0.2 * k * k)
				Morte.DESINTEGRAR:
					_raiz.scale = Vector3.ONE * (1.0 - 0.15 * k)
					_raiz.position.y += 0.15 * k
			if _t_morte >= pre:
				_aplicar_flash(0.0)
				_explosao_de_luz()
				if estilo_morte == Morte.DESMONTAR:
					_soltar_pecas()
					_fase_morte = 2
				else:
					_quebrar()
				_t_morte = 0.0
		2:
			_simular_pecas(delta)
			if _t_morte >= 0.8:
				_quebrar()
		3:
			_simular_destrocos(delta)


## As partes se soltam e voam como peças inteiras (cabeça, braços, saco...).
func _soltar_pecas() -> void:
	var centro := _centro()
	for nome: String in _partes:
		var no: Node3D = _partes[nome]
		if no.get_meta("voxels_pos", PackedVector3Array()).is_empty():
			continue
		var xf := no.global_transform
		no.top_level = true
		no.global_transform = xf
		var dir := (xf.origin - centro)
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.01 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		_pecas.append({
			"no": no,
			"vel": dir * randf_range(1.0, 2.5) + Vector3(0, randf_range(2.0, 4.0), 0),
			"giro": Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8)),
		})


func _simular_pecas(delta: float) -> void:
	var chao := global_position.y
	for peca in _pecas:
		var no: Node3D = peca["no"]
		var vel: Vector3 = peca["vel"]
		vel.y -= 9.8 * delta
		var pos := no.global_position + vel * delta
		if pos.y < chao + 0.1:
			pos.y = chao + 0.1
			vel = Vector3(vel.x * 0.6, -vel.y * 0.35, vel.z * 0.6)
		peca["vel"] = vel
		var giro: Vector3 = peca["giro"]
		no.global_basis = (no.global_basis * Basis.from_euler(giro * delta)).orthonormalized()
		no.global_position = pos


## Troca o modelo por voxels soltos que voam, quicam e somem.
func _quebrar() -> void:
	var itens: Array = []
	for nome: String in _partes:
		var no: Node3D = _partes[nome]
		var posicoes: PackedVector3Array = no.get_meta("voxels_pos", PackedVector3Array())
		var cores: PackedColorArray = no.get_meta("voxels_cor", PackedColorArray())
		var xf := no.global_transform
		for i in posicoes.size():
			itens.append([xf * posicoes[i], cores[i]])
		no.visible = false
	_raiz.visible = false

	mortes_ativas += 1
	_contou_morte = true
	var tamanho := tamanho_voxel * scale.x
	var limite := MAX_DESTROCOS * 2 if super_morte else MAX_DESTROCOS
	if mortes_ativas > 20:
		limite = 140
	elif mortes_ativas > 8:
		limite = 380
	var fator := 1.0
	if estilo_morte == Morte.DESMORONAR:
		fator = 2.0
	while true:
		var lista := itens
		if fator > 1.0:
			var grupos := {}
			for item in itens:
				var chave := Vector3i((item[0] as Vector3 / (tamanho * fator)).floor())
				if not grupos.has(chave):
					grupos[chave] = item
			lista = grupos.values()
		if lista.size() <= limite or fator >= 4.0:
			itens = lista
			break
		fator += 1.0
	tamanho *= fator

	var centro := Vector3.ZERO
	for item in itens:
		centro += item[0]
	centro /= maxf(itens.size(), 1)

	var forca: float = {Morte.DESMONTAR: 1.8, Morte.EXPLODIR: 4.5, Morte.DESMORONAR: 0.8, Morte.DESINTEGRAR: 0.6}[estilo_morte]
	if super_morte:
		forca = 9.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * tamanho
	mm.mesh = cubo
	mm.instance_count = itens.size()
	_pedacos.clear()
	for i in itens.size():
		var pos: Vector3 = itens[i][0]
		var cor: Color = itens[i][1]
		var dir := (pos - centro).normalized() + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 0.9), randf_range(-0.4, 0.4))
		if super_morte:
			dir += empurrao * randf_range(0.6, 1.6)
		_pedacos.append({
			"pos": pos,
			"vel": dir * randf_range(0.4, 1.0) * forca,
			"rot": Vector3.ZERO,
			"giro": Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12)),
			"brilho": cor.a,
		})
		mm.set_instance_color(i, Color(cor.r, cor.g, cor.b))
		mm.set_instance_custom_data(i, Color(cor.a, 0, 0, 0))
		mm.set_instance_transform(i, Transform3D(Basis(), pos))

	_destrocos = MultiMeshInstance3D.new()
	_destrocos.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/destrocos.gdshader")
	_destrocos.material_override = mat
	add_child(_destrocos)
	_destrocos.top_level = true
	_destrocos.global_transform = Transform3D.IDENTITY

	_faiscas(centro, cor_magia, 60)
	if estilo_morte == Morte.DESMORONAR:
		_faiscas(centro, Color("#8a8f99"), 40, 0.0)
	_t_destrocos = 0.0
	_fase_morte = 3


func _simular_destrocos(delta: float) -> void:
	_t_destrocos += delta
	var chao := global_position.y
	var sobe := estilo_morte == Morte.DESINTEGRAR
	var gravidade := -1.2 if sobe else 9.8
	var vida := 2.2 if sobe else VIDA_DESTROCOS
	var some := clampf((_t_destrocos - (vida - 1.2)) / 1.2, 0.0, 1.0)
	var escala := 1.0 - some
	var mm := _destrocos.multimesh
	for i in _pedacos.size():
		var d: Dictionary = _pedacos[i]
		var vel: Vector3 = d["vel"]
		vel.y -= gravidade * delta
		var pos: Vector3 = d["pos"] + vel * delta
		var giro: Vector3 = d["giro"]
		if not sobe and pos.y < chao + tamanho_voxel * 0.5:
			pos.y = chao + tamanho_voxel * 0.5
			vel = Vector3(vel.x * 0.6, -vel.y * 0.3, vel.z * 0.6)
			giro *= 0.6
			d["giro"] = giro
		if sobe:
			vel *= 1.0 - delta * 0.8
		d["vel"] = vel
		d["pos"] = pos
		d["rot"] = (d["rot"] as Vector3) + giro * delta
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(d["rot"]).scaled(Vector3.ONE * escala), pos))
		if sobe:
			mm.set_instance_custom_data(i, Color(maxf(d["brilho"], 1.0) * (1.0 - some * 0.5), 0, 0, 0))
	if _t_destrocos >= vida:
		_destrocos.queue_free()
		_destrocos = null
		_descontar_morte()
		_fase_morte = 4
		acao_terminou.emit(Estado.MORRER)


func _descontar_morte() -> void:
	if _contou_morte:
		_contou_morte = false
		mortes_ativas = maxi(0, mortes_ativas - 1)


func _exit_tree() -> void:
	_descontar_morte()


func _centro() -> Vector3:
	return global_position + Vector3(0, 0.8, 0)


## Arranca um pedaço do corpo perto de `ponto` (global): abre um buraco na
## malha da parte mais próxima e devolve os voxels removidos
## ([posição global, cor]) para virarem lascas voando.
func abrir_buraco(ponto: Vector3, raio_voxels: float) -> Array:
	var melhor := INF
	var parte := ""
	var idx := -1
	for nome: String in _partes:
		var no: Node3D = _partes[nome]
		if not no.visible or not no.has_meta("grade"):
			continue
		var pos: PackedVector3Array = no.get_meta("voxels_pos", PackedVector3Array())
		var local := no.global_transform.affine_inverse() * ponto
		for i in pos.size():
			var d := pos[i].distance_squared_to(local)
			if d < melhor:
				melhor = d
				parte = nome
				idx = i
	if parte == "":
		return []
	var no2: Node3D = _partes[parte]
	var posicoes: PackedVector3Array = no2.get_meta("voxels_pos")
	var cores: PackedColorArray = no2.get_meta("voxels_cor")
	var centro := posicoes[idx]
	var raio := raio_voxels * tamanho_voxel
	# junta com um buraco perto (ou o maior cresce) quando já há 4
	var lista: Array = _buracos.get(parte, [])
	var juntou := false
	for k in lista.size():
		var b: Vector4 = lista[k]
		if Vector3(b.x, b.y, b.z).distance_to(centro) < b.w + raio * 0.5:
			lista[k] = Vector4(b.x, b.y, b.z, maxf(b.w, Vector3(b.x, b.y, b.z).distance_to(centro) + raio * 0.7))
			juntou = true
			break
	if not juntou:
		if lista.size() >= 4:
			var b: Vector4 = lista[0]
			lista[0] = Vector4(b.x, b.y, b.z, b.w + raio * 0.4)
		else:
			lista.append(Vector4(centro.x, centro.y, centro.z, raio))
	_buracos[parte] = lista
	var malha: MeshInstance3D = no2.get_node_or_null("Malha")
	if malha:
		for k in 4:
			malha.set_instance_shader_parameter("buraco%d" % k, lista[k] if k < lista.size() else Vector4.ZERO)
	# tira os voxels de dentro do buraco (não voltam a sair ao morrer)
	var soltos: Array = []
	var novas_pos := PackedVector3Array()
	var novas_cor := PackedColorArray()
	var xf := no2.global_transform
	for i in posicoes.size():
		var dentro := false
		for b: Vector4 in lista:
			if posicoes[i].distance_to(Vector3(b.x, b.y, b.z)) < b.w:
				dentro = true
				break
		if dentro:
			soltos.append([xf * posicoes[i], cores[i]])
		else:
			novas_pos.append(posicoes[i])
			novas_cor.append(cores[i])
	no2.set_meta("voxels_pos", novas_pos)
	no2.set_meta("voxels_cor", novas_cor)
	return soltos


func definir_miolo(cor: Color) -> void:
	for m in _malhas:
		if m.name == "Malha":
			m.set_instance_shader_parameter("miolo", cor)


func _explosao_de_luz() -> void:
	if mortes_ativas > 6:
		return
	var luz := OmniLight3D.new()
	luz.light_color = cor_magia
	luz.omni_range = 6.0
	add_child(luz)
	luz.top_level = true
	luz.global_position = _centro()
	var tw := luz.create_tween()
	tw.tween_property(luz, "light_energy", 6.0, 0.06).from(0.0)
	tw.tween_property(luz, "light_energy", 0.0, 0.7)
	tw.tween_callback(luz.queue_free)


func _faiscas(pos: Vector3, cor: Color, quantidade: int, energia := 6.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = quantidade
	p.lifetime = 1.2
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.05
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	if energia > 0.0:
		mat.emission_enabled = true
		mat.emission = cor
		mat.emission_energy_multiplier = energia
	cubo.material = mat
	p.mesh = cubo
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.spread = 180.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -2.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	add_child(p)
	p.top_level = true
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


# --- Golpes próprios de cada arma ---------------------------------------------

func _animar_golpe_arma() -> void:
	var pc: float = CONTATO_ARMA[_acao]
	var u: float
	if _p < pc:
		u = _p / pc * GolpesArmas.CONTATO
	else:
		u = GolpesArmas.CONTATO + (_p - pc) / maxf(0.001, 1.0 - pc) * (1.0 - GolpesArmas.CONTATO)
	_aplicar_canais(GolpesArmas.amostrar(tipo_arma, passo_golpe, u), 1.0)


## Balanço dos braços que a passada (_bipede) colocou.
func _balanco_bracos() -> float:
	var c := _fase_passo if cadencia != 1.0 else _t * 7.0
	return sin(c) * (0.6 + 0.35 * corrida * _passo) * _passo


## Aplica os canais de GolpesArmas. `firmeza` = quanto do balanço da
## corrida os braços cancelam (a arma não sacode).
func _aplicar_canais(v: Dictionary, firmeza: float) -> void:
	var bal := _balanco_bracos() * firmeza
	_rot("braco_d", Vector3.RIGHT, v.get("bdx", 0.0) - bal)
	_rot("braco_d", Vector3.BACK, v.get("bdz", 0.0))
	_rot("braco_d", Vector3.UP, v.get("bdy", 0.0))
	if v.has("bex") or v.has("bez"):
		_rot("braco_e", Vector3.RIGHT, v.get("bex", 0.0) + bal)
		_rot("braco_e", Vector3.BACK, v.get("bez", 0.0))
		_rot("braco_e", Vector3.UP, v.get("bey", 0.0))
	_rot("tronco", Vector3.RIGHT, v.get("trx", 0.0))
	_rot("tronco", Vector3.UP, v.get("try", 0.0))
	_rot("tronco", Vector3.BACK, v.get("trz", 0.0))
	_rot("cabeca", Vector3.RIGHT, v.get("cbx", 0.0))
	_rot("perna_e", Vector3.RIGHT, v.get("pex", 0.0))
	_rot("perna_d", Vector3.RIGHT, v.get("pdx", 0.0))
	if is_instance_valid(punho):
		var puy: float = v.get("puy", 0.0)
		var pux: float = v.get("pux", 0.0)
		if puy != 0.0:
			punho.rotate_object_local(Vector3.UP, puy)
		if pux != 0.0:
			punho.rotate_object_local(Vector3.RIGHT, pux)
	_raiz.position += Vector3(v.get("rx", 0.0), v.get("ry", 0.0), v.get("rz", 0.0))
	var g: float = v.get("g", 0.0)
	if g != 0.0:
		_raiz.rotate_y(g)


## Passo do combo do próximo golpe (replicado no co-op).
func definir_golpe(passo: int) -> void:
	passo_golpe = passo
	acao_rede.emit(4, passo)


# --- Ajudantes ----------------------------------------------------------------

func _rot(nome: String, eixo: Vector3, ang: float) -> void:
	if ang != 0.0 and _partes.has(nome):
		_partes[nome].rotate_object_local(eixo, ang)


func _mover(nome: String, desloc: Vector3) -> void:
	if _partes.has(nome):
		_partes[nome].position += desloc


func _aplicar_flash(valor: float) -> void:
	if is_equal_approx(valor, _flash):
		return
	_flash = valor
	for m in _malhas:
		m.set_instance_shader_parameter("flash", valor)


func _emitir_magia() -> void:
	var alvo: Node3D = _partes.get("foco", _partes.get("cabeca", _raiz))
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.5
	p.amount = 48
	p.lifetime = 1.1
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.05
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor_magia
	mat.emission_enabled = true
	mat.emission = cor_magia
	mat.emission_energy_multiplier = 6.0
	cubo.material = mat
	p.mesh = cubo
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.spread = 180.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	alvo.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

	var luz := OmniLight3D.new()
	luz.light_color = cor_magia
	luz.omni_range = 4.0
	alvo.add_child(luz)
	var tw := luz.create_tween()
	tw.tween_property(luz, "light_energy", 4.0, 0.25).from(0.0)
	tw.tween_property(luz, "light_energy", 0.0, 0.9)
	tw.tween_callback(luz.queue_free)
