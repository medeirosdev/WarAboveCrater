class_name CriaturasVoxel
extends RefCounted
## Personagens e inimigos montados por partes articuladas (animáveis).
## Cada função devolve um VoxelBuilder; use ModelosVoxel.rig(nome) para obter
## a criatura pronta e animada, ou ModelosVoxel.obter(nome) para a malha estática.
##
## Lados: a criatura olha para +Z. "_e" (esquerda) fica em +X e "_d" (direita) em -X.

const S := 0.1
const L := RigVoxel.Locomocao
const M := RigVoxel.Morte

## nome -> ficha da criatura
const INFO := {
	# Personagens
	"explorador": {"titulo": "Explorador", "grupo": "Personagens", "loc": L.BIPEDE, "morte": M.DESMONTAR, "cor": Color("#ffb347")},
	"mercador": {"titulo": "Mercador", "grupo": "Personagens", "loc": L.BIPEDE, "morte": M.DESMONTAR, "cor": Color("#ffd36b")},
	# Goblins
	"goblin_catador": {"titulo": "Goblin Catador", "grupo": "Goblins", "loc": L.BIPEDE, "vel": 1.3, "morte": M.DESMONTAR, "cor": Color("#c6ff6a")},
	"goblin_xama": {"titulo": "Goblin Xamã", "grupo": "Goblins", "loc": L.BIPEDE, "vel": 1.1, "morte": M.DESMONTAR, "cor": Color("#7dff6a")},
	# Magos
	"mago_gelo": {"titulo": "Mago de Gelo", "grupo": "Magos", "loc": L.BIPEDE, "vel": 0.9, "morte": M.DESMONTAR, "cor": Color("#8fe3ff")},
	"acolito_meteoro": {"titulo": "Acólito do Meteoro", "grupo": "Magos", "loc": L.FLUTUANTE, "morte": M.DESINTEGRAR, "cor": Color("#c08cff")},
	# Golens e construtos
	"golem_meteorito": {"titulo": "Golem de Meteorito", "grupo": "Golens", "loc": L.BIPEDE, "vel": 0.6, "duplo": true, "morte": M.DESMORONAR, "cor": Color("#ff6a2a")},
	"golem_gelo": {"titulo": "Golem de Gelo", "grupo": "Golens", "loc": L.BIPEDE, "vel": 0.55, "duplo": true, "morte": M.DESMORONAR, "cor": Color("#8fe3ff")},
	"sentinela_selada": {"titulo": "Sentinela Selada", "grupo": "Golens", "loc": L.BIPEDE, "vel": 0.8, "morte": M.EXPLODIR, "cor": Color("#59e1ff")},
	# Aranhas e insetos
	"aranha_cristal": {"titulo": "Aranha de Cristal", "grupo": "Aranhas", "loc": L.ARANHA, "vel": 1.2, "morte": M.EXPLODIR, "cor": Color("#d38cff")},
	"rastejador_gelo": {"titulo": "Rastejador de Gelo", "grupo": "Aranhas", "loc": L.ARANHA, "morte": M.EXPLODIR, "cor": Color("#5ff3ff")},
	# Entidades
	"eco_perdido": {"titulo": "Eco Perdido", "grupo": "Entidades", "loc": L.FLUTUANTE, "vel": 0.8, "morte": M.DESINTEGRAR, "cor": Color("#9ff0ff")},
	"olho_abismo": {"titulo": "Olho do Abismo", "grupo": "Entidades", "loc": L.FLUTUANTE, "vel": 0.7, "morte": M.DESINTEGRAR, "cor": Color("#ffb02e")},
	"forjador_brasa": {"titulo": "O Forjador da Fenda", "grupo": "Golens", "loc": L.BIPEDE, "vel": 0.55, "morte": M.DESMORONAR, "cor": Color("#ff6a2a")},
	"rainha_cristal": {"titulo": "A Rainha de Cristal", "grupo": "Entidades", "loc": L.BIPEDE, "vel": 0.8, "morte": M.EXPLODIR, "cor": Color("#8fe3ff")},
	"coisa_abismo": {"titulo": "A Coisa do Abismo", "grupo": "Entidades", "loc": L.FLUTUANTE, "vel": 0.6, "morte": M.DESINTEGRAR, "cor": Color("#b06aff")},
	"mimico": {"titulo": "Mímico", "grupo": "Entidades", "loc": L.BIPEDE, "vel": 1.1, "morte": M.DESMONTAR, "cor": Color("#ffc65a")},
	"explorador_corrompido": {"titulo": "O Corrompido", "grupo": "Entidades", "loc": L.BIPEDE, "vel": 1.0, "morte": M.EXPLODIR, "cor": Color("#b06aff")},
	"explorador_caido": {"titulo": "Explorador Caído", "grupo": "Entidades", "loc": L.BIPEDE, "vel": 0.6, "morte": M.DESMONTAR, "cor": Color("#ff5a3a")},
	# --- Camada 1 · Anel da Escarcha
	"vigia_congelado": {"titulo": "Vigia Congelado", "grupo": "Escarcha", "loc": L.BIPEDE, "vel": 0.8, "morte": M.DESMONTAR, "cor": Color("#8fe3ff")},
	"cao_geada": {"titulo": "Cão-de-Geada", "grupo": "Escarcha", "loc": L.ARANHA, "vel": 1.5, "morte": M.EXPLODIR, "cor": Color("#8fe3ff")},
	"carregador_corrente": {"titulo": "Carregador de Corrente", "grupo": "Escarcha", "loc": L.BIPEDE, "vel": 0.8, "morte": M.DESMONTAR, "cor": Color("#ff5a3a")},
	"carcereiro": {"titulo": "O Carcereiro do Primeiro Selo", "grupo": "Escarcha", "loc": L.BIPEDE, "vel": 0.55, "duplo": true, "morte": M.DESMORONAR, "cor": Color("#ffb040")},
	# --- Camada 1 · Ossuário Submerso
	"afogado_escafandro": {"titulo": "Afogado de Escafandro", "grupo": "Ossuário", "loc": L.BIPEDE, "vel": 0.6, "morte": M.DESMONTAR, "cor": Color("#3fe0b0")},
	"sanguessuga_lanterna": {"titulo": "Sanguessuga-Lanterna", "grupo": "Ossuário", "loc": L.FLUTUANTE, "vel": 1.2, "morte": M.DESINTEGRAR, "cor": Color("#ffe08a")},
	"sacerdote_mare": {"titulo": "Sacerdote da Maré", "grupo": "Ossuário", "loc": L.BIPEDE, "vel": 0.9, "morte": M.DESINTEGRAR, "cor": Color("#5ae8ff")},
	"leviata_cisterna": {"titulo": "Leviatã da Cisterna", "grupo": "Ossuário", "loc": L.FLUTUANTE, "vel": 0.6, "morte": M.DESINTEGRAR, "cor": Color("#3fe0b0")},
	# --- Camada 2 · Floresta Pálida
	"hospedeiro_esporulado": {"titulo": "Hospedeiro Esporulado", "grupo": "Floresta", "loc": L.BIPEDE, "vel": 0.55, "morte": M.EXPLODIR, "cor": Color("#c9a8ff")},
	"louva_deus_raiz": {"titulo": "Louva-a-Deus de Raiz", "grupo": "Floresta", "loc": L.BIPEDE, "vel": 1.4, "morte": M.DESMONTAR, "cor": Color("#c9a8ff")},
	"bolha_mae": {"titulo": "Bolha-Mãe", "grupo": "Floresta", "loc": L.FLUTUANTE, "vel": 0.6, "morte": M.EXPLODIR, "cor": Color("#c9a8ff")},
	"bolha_cria": {"titulo": "Cria de Bolha", "grupo": "Floresta", "loc": L.FLUTUANTE, "vel": 1.3, "morte": M.EXPLODIR, "cor": Color("#c9a8ff")},
	"besouro_cova": {"titulo": "Besouro-Cova", "grupo": "Floresta", "loc": L.ARANHA, "vel": 0.9, "morte": M.EXPLODIR, "cor": Color("#ff9a3a")},
	"mae_palida": {"titulo": "A Mãe Pálida", "grupo": "Floresta", "loc": L.BIPEDE, "vel": 0.45, "duplo": true, "morte": M.DESMORONAR, "cor": Color("#c9a8ff")},
	# --- Camada 2 · Minas de Brasa
	"fundidor_cego": {"titulo": "Fundidor Cego", "grupo": "Brasa", "loc": L.BIPEDE, "vel": 0.7, "morte": M.DESMONTAR, "cor": Color("#ff6a1a")},
	"rato_escoria": {"titulo": "Rato-de-Escória", "grupo": "Brasa", "loc": L.ARANHA, "vel": 2.0, "morte": M.EXPLODIR, "cor": Color("#ff6a1a")},
	"automato_britadeira": {"titulo": "Autômato-Britadeira", "grupo": "Brasa", "loc": L.BIPEDE, "vel": 0.7, "duplo": true, "morte": M.DESMORONAR, "cor": Color("#ffc42a")},
	# --- Camada 2 · Poço das Máquinas
	"drone_holofote": {"titulo": "Drone-Holofote", "grupo": "Máquinas", "loc": L.FLUTUANTE, "vel": 1.0, "morte": M.EXPLODIR, "cor": Color("#ff3a2a")},
	"soldador_corrompido": {"titulo": "Soldador Corrompido", "grupo": "Máquinas", "loc": L.BIPEDE, "vel": 0.8, "morte": M.EXPLODIR, "cor": Color("#7ad8ff")},
	"torreta_aranha": {"titulo": "Torreta-Aranha", "grupo": "Máquinas", "loc": L.ARANHA, "vel": 0.9, "morte": M.EXPLODIR, "cor": Color("#ff3a2a")},
	"operario_sombra": {"titulo": "Operário-Sombra", "grupo": "Máquinas", "loc": L.BIPEDE, "vel": 1.3, "morte": M.DESMONTAR, "cor": Color("#ffc42a")},
	"protocolo_selo_zero": {"titulo": "Protocolo Selo-Zero", "grupo": "Máquinas", "loc": L.ARANHA, "vel": 0.6, "morte": M.EXPLODIR, "cor": Color("#fff4c0")},
}

# Paleta compartilhada
const PELE := Color("#d9a27e")
const PELO := Color("#d8d0bd")
const COURO := Color("#5a3a26")
const COURO_ESC := Color("#3e281b")
const METAL := Color("#4a4d52")
const METAL_ESC := Color("#2e3138")
const LATAO := Color("#a88a4a")
const OURO := Color("#d4a94a")
const BOTA := Color("#2b2320")
const CALCA := Color("#3d3a40")
const OLHO := Color("#16161c")
const GELO := Color("#bfe6f7")
const GELO_BRILHO := Color("#8fe3ff")
const MADEIRA := Color("#4a3426")
const OSSO := Color("#e6dcc4")


static func existe(nome: String) -> bool:
	return INFO.has(nome)


static func builder(nome: String) -> VoxelBuilder:
	match nome:
		"explorador": return explorador()
		"mercador": return mercador()
		"goblin_catador": return goblin_catador()
		"goblin_xama": return goblin_xama()
		"mago_gelo": return mago_gelo()
		"acolito_meteoro": return acolito_meteoro()
		"golem_meteorito": return golem_meteorito()
		"golem_gelo": return golem_gelo()
		"sentinela_selada": return sentinela_selada()
		"aranha_cristal": return aranha_cristal()
		"rastejador_gelo": return rastejador_gelo()
		"eco_perdido": return eco_perdido()
		"olho_abismo": return olho_abismo()
		"explorador_caido": return explorador_caido()
		"explorador_corrompido": return explorador_corrompido()
		"forjador_brasa": return forjador_brasa()
		"rainha_cristal": return rainha_cristal()
		"coisa_abismo": return coisa_abismo()
		"mimico": return mimico()
		"vigia_congelado": return CriaturasCamadas.vigia_congelado()
		"cao_geada": return CriaturasCamadas.cao_geada()
		"carregador_corrente": return CriaturasCamadas.carregador_corrente()
		"carcereiro": return CriaturasCamadas.carcereiro()
		"afogado_escafandro": return CriaturasCamadas.afogado_escafandro()
		"sanguessuga_lanterna": return CriaturasCamadas.sanguessuga_lanterna()
		"sacerdote_mare": return CriaturasCamadas.sacerdote_mare()
		"leviata_cisterna": return CriaturasCamadas.leviata_cisterna()
		"hospedeiro_esporulado": return CriaturasCamadas.hospedeiro_esporulado()
		"louva_deus_raiz": return CriaturasCamadas.louva_deus_raiz()
		"bolha_mae": return CriaturasCamadas.bolha_mae()
		"bolha_cria": return CriaturasCamadas.bolha_cria()
		"besouro_cova": return CriaturasCamadas.besouro_cova()
		"mae_palida": return CriaturasCamadas.mae_palida()
		"fundidor_cego": return CriaturasCamadas.fundidor_cego()
		"rato_escoria": return CriaturasCamadas.rato_escoria()
		"automato_britadeira": return CriaturasCamadas.automato_britadeira()
		"drone_holofote": return CriaturasCamadas.drone_holofote()
		"soldador_corrompido": return CriaturasCamadas.soldador_corrompido()
		"torreta_aranha": return CriaturasCamadas.torreta_aranha()
		"operario_sombra": return CriaturasCamadas.operario_sombra()
		"protocolo_selo_zero": return CriaturasCamadas.protocolo_selo_zero()
	push_error("Criatura desconhecida: %s" % nome)
	return VoxelBuilder.new(S)


## Aplica a ficha (locomoção, velocidade, morte, cor) a um rig recém-criado.
static func configurar(rig: RigVoxel, nome: String) -> void:
	var f: Dictionary = INFO[nome]
	rig.name = nome
	rig.locomocao = f.get("loc", L.BIPEDE)
	rig.velocidade = f.get("vel", 1.0)
	rig.ataque_duplo = f.get("duplo", false)
	rig.estilo_morte = f.get("morte", M.DESMONTAR)
	rig.cor_magia = f.get("cor", Color("#8fe3ff"))


# =============================================================================
# PERSONAGENS
# =============================================================================

## O explorador escolhido: traje escuro e limpo, capuz laranja justo com
## visor redondo e um saco nas costas (opcional como arma).
static func explorador() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var traje := Color("#2a2a36")
	var traje_esc := Color("#1e1e28")
	var laranja := Color("#f07a22")
	var laranja_esc := Color("#c45d1a")
	var cinto := Color("#5a3a26")
	var saco := Color("#3a4b57")
	var vidro := Color("#a59cf0")
	var bota := Color("#3a2420")

	v.parte("perna_e", Vector3(1.5, 5, 0), "", 0.0)
	v.caixa(Vector3i(0, 0, -1), Vector3i(2, 1, 1), bota)
	v.caixa(Vector3i(0, 0, 2), Vector3i(2, 0, 2), bota)
	v.caixa(Vector3i(0, 2, -1), Vector3i(2, 4, 0), traje_esc)
	v.parte("perna_d", Vector3(-1.5, 5, 0), "", PI)
	v.caixa(Vector3i(-3, 0, -1), Vector3i(-1, 1, 1), bota)
	v.caixa(Vector3i(-3, 0, 2), Vector3i(-1, 0, 2), bota)
	v.caixa(Vector3i(-3, 2, -1), Vector3i(-1, 4, 0), traje_esc)

	v.parte("tronco", Vector3(0, 5, 0))
	v.caixa(Vector3i(-4, 5, -2), Vector3i(3, 11, 1), traje)
	# cantos chanfrados: o tronco deixa de ser um tijolo
	for x in [-4, 3]:
		for z in [-2, 1]:
			v.esvaziar(Vector3i(x, 5, z), Vector3i(x, 11, z))
	v.esvaziar(Vector3i(-4, 11, -2), Vector3i(-4, 11, 1))
	v.esvaziar(Vector3i(3, 11, -2), Vector3i(3, 11, 1))
	# peito levemente mais largo que a cintura
	v.caixa(Vector3i(-3, 8, 2), Vector3i(2, 10, 2), traje)
	v.caixa(Vector3i(-2, 11, -2), Vector3i(1, 11, 2), traje_esc)
	# cinto laranja: a cor que identifica o explorador de longe
	v.caixa(Vector3i(-4, 6, -1), Vector3i(3, 6, 0), laranja)
	v.caixa(Vector3i(-3, 6, -2), Vector3i(2, 6, 1), laranja)
	v.caixa(Vector3i(-1, 6, 2), Vector3i(0, 6, 2), Color("#d9b26a"), 0.0, 0.35)
	# lanterna pendurada no cinto (a luz do explorador)
	v.por(Vector3i(3, 6, 2), METAL)
	v.por(Vector3i(3, 5, 2), Color("#ffb347"), 2.2)
	v.por(Vector3i(3, 4, 2), METAL)
	# uma alça só, na diagonal
	for k in 6:
		v.por(Vector3i(-3 + k, 11 - k, 2), cinto)
	# Saco nas costas (parte própria para girar no golpe de bolsa)
	v.parte("bolsa", Vector3(0, 12, -3), "tronco")
	v.elipsoide(Vector3(0, 9.5, -6.0), Vector3(4.6, 4.8, 3.2), saco)
	v.caixa(Vector3i(-1, 13, -7), Vector3i(0, 14, -5), Color("#2c3a44"))
	v.caixa(Vector3i(-2, 12, -7), Vector3i(1, 12, -5), cinto)
	v.geada(GELO, 0.45, 12)

	_braco_explorador(v, "braco_e", 1, traje, traje_esc, laranja_esc)
	_braco_explorador(v, "braco_d", -1, traje, traje_esc, laranja_esc)

	# Capuz justo, sem aba: lê como "cabeça laranja com visor"
	v.parte("cabeca", Vector3(0, 11.5, -0.5), "tronco")
	v.elipsoide(Vector3(0, 14.6, -0.4), Vector3(4.3, 3.9, 4.1), laranja)
	v.caixa(Vector3i(-2, 11, -1), Vector3i(1, 11, 1), laranja_esc)
	_visor(v, Vector2(0.0, 14.8), 2.3, vidro, Color("#5a4fb0"), Color("#4a2416"))
	return v


## Braço do explorador (lado 1 = esquerdo, -1 = direito): ombreira redonda,
## braço, cotovelo, punho largo e luva com polegar. A mão fica em y 2..4.
static func _braco_explorador(v: VoxelBuilder, nome: String, lado: int, traje: Color, traje_esc: Color, laranja_esc: Color) -> void:
	var x0 := 4 if lado > 0 else -6
	var fora := 6 if lado > 0 else -7
	v.parte(nome, Vector3(5 * lado, 10.5, -0.5), "tronco")
	v.elipsoide(Vector3(5.0 * lado, 10.0, -0.5), Vector3(1.6, 1.3, 1.6), laranja_esc)
	v.caixa(Vector3i(x0, 7, -1), Vector3i(x0 + 1, 9, 0), traje)
	v.caixa(Vector3i(x0, 6, -1), Vector3i(x0 + 1, 6, 0), traje_esc)
	v.caixa(Vector3i(x0, 5, -1), Vector3i(x0 + 1, 5, 0), traje_esc)
	# punho da luva, alargado
	v.caixa(Vector3i(x0, 5, -2), Vector3i(x0 + 1, 5, 1), Color("#6a4630"))
	v.caixa(Vector3i(fora, 5, -1), Vector3i(fora, 5, 0), Color("#6a4630"))
	# luva
	var luva := Color("#4e3324")
	v.caixa(Vector3i(x0, 3, -1), Vector3i(x0 + 1, 4, 0), luva)
	v.caixa(Vector3i(x0, 2, -1), Vector3i(x0 + 1, 2, 0), luva.darkened(0.2))
	v.por(Vector3i(x0 if lado > 0 else x0 + 1, 4, 1), luva.lightened(0.1))


## Visor redondo recortado na frente do capuz: aro escuro + vidro com reflexo.
static func _visor(v: VoxelBuilder, centro: Vector2, raio: float, vidro: Color, vidro_esc: Color, aro: Color, brilho := 0.08) -> void:
	for x in range(-6, 6):
		for y in range(floori(centro.y - raio - 2), ceili(centro.y + raio + 2)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(centro)
			if d <= raio:
				v.esvaziar(Vector3i(x, y, 3), Vector3i(x, y, 7))
				var cor := vidro.lerp(vidro_esc, clampf((x - y + centro.y) / 6.0, 0.0, 1.0))
				v.por(Vector3i(x, y, 2), cor, brilho, 0.05)
			elif d <= raio + 0.9:
				for z in range(7, -1, -1):
					if v.tem(Vector3i(x, y, z)):
						v.pintar(Vector3i(x, y, z), aro, -1.0, 0.4)
						break
	v.por(Vector3i(-1, int(centro.y) + 1, 2), Color("#ffffff"), 1.2, 0.05)
	v.por(Vector3i(-2, int(centro.y) + 1, 2), Color("#ddd8ff"), 0.6, 0.05)


static func mercador() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var casaco := Color("#6b3b2e")
	var avental := Color("#8b7a5a")
	var barba := Color("#bfb8ad")
	var chapeu := Color("#5b4636")

	v.parte("perna_e", Vector3(1.5, 4, 0), "", 0.0)
	v.caixa(Vector3i(0, 0, -1), Vector3i(2, 1, 1), BOTA)
	v.caixa(Vector3i(0, 2, -1), Vector3i(2, 3, 0), CALCA)
	v.parte("perna_d", Vector3(-1.5, 4, 0), "", PI)
	v.caixa(Vector3i(-3, 0, -1), Vector3i(-1, 1, 1), BOTA)
	v.caixa(Vector3i(-3, 2, -1), Vector3i(-1, 3, 0), CALCA)

	v.parte("tronco", Vector3(0, 4, 0))
	v.caixa(Vector3i(-5, 4, -3), Vector3i(4, 4, 2), PELO)
	v.caixa(Vector3i(-5, 5, -3), Vector3i(4, 10, 2), casaco)
	v.caixa(Vector3i(-3, 5, 3), Vector3i(2, 8, 3), avental)
	v.caixa(Vector3i(-5, 9, -3), Vector3i(4, 9, 3), COURO)
	v.caixa(Vector3i(-1, 9, 4), Vector3i(0, 9, 4), OURO, 0.0, 0.35)
	v.caixa(Vector3i(3, 6, 3), Vector3i(4, 8, 3), Color("#7a5a2a"))
	v.por(Vector3i(3, 7, 4), OURO, 0.3, 0.3)
	v.caixa(Vector3i(-4, 6, -7), Vector3i(3, 14, -4), COURO)
	v.caixa(Vector3i(-3, 8, -8), Vector3i(2, 11, -8), COURO_ESC)
	v.caixa(Vector3i(-5, 15, -7), Vector3i(4, 16, -5), Color("#7a3d4a"))
	v.caixa(Vector3i(-6, 11, -6), Vector3i(-5, 12, -5), METAL)
	v.caixa(Vector3i(4, 12, -6), Vector3i(4, 13, -6), Color("#ffb347"), 2.0)

	v.parte("braco_e", Vector3(6, 10.5, -0.5), "tronco")
	v.caixa(Vector3i(5, 6, -1), Vector3i(6, 10, 0), casaco)
	v.caixa(Vector3i(5, 5, -1), Vector3i(6, 5, 0), PELE)
	v.parte("braco_d", Vector3(-6, 10.5, -0.5), "tronco")
	v.caixa(Vector3i(-7, 6, -1), Vector3i(-6, 10, 0), casaco)
	v.caixa(Vector3i(-7, 5, -1), Vector3i(-6, 5, 0), PELE)

	v.parte("cabeca", Vector3(0, 11, 0), "tronco")
	v.caixa(Vector3i(-3, 11, -2), Vector3i(2, 15, 2), PELE)
	v.caixa(Vector3i(-3, 10, 3), Vector3i(2, 11, 3), barba)
	v.caixa(Vector3i(-3, 11, 1), Vector3i(-3, 12, 2), barba)
	v.caixa(Vector3i(2, 11, 1), Vector3i(2, 12, 2), barba)
	v.caixa_espelho(Vector3i(-3, 12, 3), Vector3i(-2, 12, 3), barba)
	v.caixa(Vector3i(-1, 12, 3), Vector3i(0, 13, 3), Color("#c98b67"))
	v.por(Vector3i(-2, 13, 2), OLHO)
	v.por(Vector3i(1, 13, 2), OLHO)
	v.caixa_espelho(Vector3i(-3, 14, 3), Vector3i(-2, 14, 3), barba)
	v.caixa(Vector3i(-4, 15, -3), Vector3i(3, 18, 3), chapeu)
	v.caixa(Vector3i(-4, 15, -3), Vector3i(3, 15, 3), PELO)
	for x in [-4, 3]:
		for z in [-3, 3]:
			v.tirar(Vector3i(x, 18, z))
	v.geada(GELO, 0.5, 21)
	return v


# =============================================================================
# GOBLINS
# =============================================================================

## Base comum dos goblins: baixinhos, orelhas enormes, olhos amarelos.
static func _goblin(v: VoxelBuilder, pele: Color, roupa: Color) -> void:
	var pele_esc := pele.darkened(0.25)
	v.parte("perna_e", Vector3(1, 4, 0), "", 0.0)
	v.caixa(Vector3i(0, 0, -1), Vector3i(1, 0, 2), Color("#3e2c22"))
	v.caixa(Vector3i(0, 1, -1), Vector3i(1, 3, 0), pele_esc)
	v.parte("perna_d", Vector3(-1, 4, 0), "", PI)
	v.caixa(Vector3i(-2, 0, -1), Vector3i(-1, 0, 2), Color("#3e2c22"))
	v.caixa(Vector3i(-2, 1, -1), Vector3i(-1, 3, 0), pele_esc)

	v.parte("tronco", Vector3(0, 4, 0))
	v.caixa(Vector3i(-3, 4, -2), Vector3i(2, 8, 1), roupa)
	v.caixa(Vector3i(-2, 5, 2), Vector3i(1, 7, 2), pele)  # barriga
	v.caixa(Vector3i(-3, 5, -2), Vector3i(2, 5, 2), COURO_ESC)

	v.parte("braco_e", Vector3(3.5, 8.5, -0.5), "tronco")
	v.caixa(Vector3i(3, 5, -1), Vector3i(3, 8, 0), pele)
	v.caixa(Vector3i(3, 4, -1), Vector3i(4, 4, 0), pele_esc)
	v.parte("braco_d", Vector3(-3.5, 8.5, -0.5), "tronco")
	v.caixa(Vector3i(-4, 5, -1), Vector3i(-4, 8, 0), pele)
	v.caixa(Vector3i(-5, 4, -1), Vector3i(-4, 4, 0), pele_esc)

	v.parte("cabeca", Vector3(0, 9, 0), "tronco")
	v.caixa(Vector3i(-3, 9, -2), Vector3i(2, 13, 2), pele)
	v.caixa(Vector3i(3, 11, 0), Vector3i(5, 11, 0), pele)
	v.caixa(Vector3i(3, 12, 0), Vector3i(4, 12, 0), pele)
	v.por(Vector3i(6, 12, 0), pele_esc)
	v.caixa(Vector3i(-6, 11, 0), Vector3i(-4, 11, 0), pele)
	v.caixa(Vector3i(-5, 12, 0), Vector3i(-4, 12, 0), pele)
	v.por(Vector3i(-7, 12, 0), pele_esc)
	v.por(Vector3i(-2, 11, 3), Color("#ffd23f"), 1.5)
	v.por(Vector3i(1, 11, 3), Color("#ffd23f"), 1.5)
	v.caixa(Vector3i(-1, 10, 3), Vector3i(0, 11, 4), pele_esc)  # narigão
	v.caixa(Vector3i(-2, 9, 3), Vector3i(1, 9, 3), Color("#2a1a18"))
	v.por(Vector3i(-2, 9, 3), OSSO)
	v.por(Vector3i(1, 9, 3), OSSO)


## Goblin catador: carrega o que acha pelos andares. Faca enferrujada.
static func goblin_catador() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	_goblin(v, Color("#7d9a5a"), Color("#6b5a48"))
	v.parte("tronco")
	v.caixa(Vector3i(-2, 5, -4), Vector3i(1, 9, -3), Color("#8a7350"))
	v.caixa(Vector3i(-1, 10, -4), Vector3i(0, 10, -3), COURO_ESC)
	v.parte("cabeca")
	v.caixa(Vector3i(-3, 13, -2), Vector3i(2, 14, 1), Color("#4a3a2e"))
	v.caixa(Vector3i(-3, 13, 2), Vector3i(2, 13, 2), Color("#4a3a2e"))
	v.caixa_espelho(Vector3i(-3, 12, 3), Vector3i(-2, 12, 3), METAL_ESC)  # óculos na testa
	v.parte("braco_d")
	v.por(Vector3i(-5, 4, 1), COURO)
	v.caixa(Vector3i(-5, 4, 2), Vector3i(-5, 4, 5), Color("#8a6a5a"), 0.0, 0.4)
	v.por(Vector3i(-5, 5, 5), Color("#8a6a5a"), 0.0, 0.4)
	v.geada(GELO, 0.45, 101)
	return v


## Goblin xamã: máscara de crânio, cocar de penas e cajado com fogo-fátuo verde.
static func goblin_xama() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	_goblin(v, Color("#6f8a5a"), Color("#3c4a3a"))
	var fogo := Color("#7dff6a")
	v.parte("tronco")
	v.caixa(Vector3i(-3, 3, -2), Vector3i(2, 3, 1), Color("#3c4a3a"))
	for x in range(-3, 3):
		v.por(Vector3i(x, 2, 1 if x % 2 == 0 else -2), Color("#2e3a2c"))
	v.caixa(Vector3i(-2, 8, 2), Vector3i(1, 8, 2), OSSO)  # colar de ossos
	v.parte("cabeca")
	v.caixa(Vector3i(-2, 10, 3), Vector3i(1, 13, 3), OSSO)
	v.por(Vector3i(-2, 12, 3), fogo, 2.0)
	v.por(Vector3i(1, 12, 3), fogo, 2.0)
	v.caixa(Vector3i(-1, 10, 3), Vector3i(0, 10, 3), Color("#2a1a18"))
	var penas := [Color("#b8432f"), Color("#3fa7a0"), Color("#e0c060")]
	for i in 6:
		var x := -3 + i
		v.caixa(Vector3i(x, 14, -1), Vector3i(x, 15 + (i % 3), -1), penas[i % 3])
	v.parte("braco_d")
	v.caixa(Vector3i(-5, 0, 1), Vector3i(-5, 13, 1), MADEIRA)
	v.caixa(Vector3i(-6, 13, 0), Vector3i(-4, 13, 2), OSSO)
	v.parte("foco", Vector3(-4.5, 15.5, 1.5), "braco_d")
	v.esfera(Vector3(-4.5, 15.5, 1.5), 1.6, fogo, 3.0, 0.2)
	return v


# =============================================================================
# MAGOS
# =============================================================================

## Mago de gelo: manto longo, rosto escondido no capuz, cajado de cristal.
static func mago_gelo() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var manto := Color("#24345a")
	var barra := Color("#8fb7d9")
	var mao := Color("#c9d6e0")

	v.parte("perna_e", Vector3(1.5, 3, 0), "", 0.0)
	v.caixa(Vector3i(0, 0, -1), Vector3i(2, 2, 1), BOTA)
	v.parte("perna_d", Vector3(-1.5, 3, 0), "", PI)
	v.caixa(Vector3i(-3, 0, -1), Vector3i(-1, 2, 1), BOTA)

	v.parte("tronco", Vector3(0, 3, 0))
	v.caixa(Vector3i(-5, 3, -3), Vector3i(4, 5, 2), manto)
	v.caixa(Vector3i(-5, 3, -3), Vector3i(4, 3, 2), barra, 0.2)
	v.caixa(Vector3i(-4, 6, -2), Vector3i(3, 13, 1), manto)
	v.caixa(Vector3i(-1, 4, 2), Vector3i(0, 12, 2), barra, 0.2)
	v.caixa(Vector3i(-4, 8, -2), Vector3i(3, 8, 1), COURO_ESC)
	v.caixa(Vector3i(-2, 8, 2), Vector3i(1, 8, 2), GELO_BRILHO, 1.2, 0.1)

	v.parte("braco_e", Vector3(5, 13.5, -0.5), "tronco")
	v.caixa(Vector3i(4, 8, -2), Vector3i(6, 13, 1), manto)
	v.caixa(Vector3i(4, 8, -2), Vector3i(6, 8, 1), barra, 0.2)
	v.caixa(Vector3i(5, 7, -1), Vector3i(5, 7, 0), mao)
	v.caixa(Vector3i(4, 13, -2), Vector3i(6, 14, 1), GELO, 0.3, 0.1)
	v.parte("braco_d", Vector3(-6, 13.5, -0.5), "tronco")
	v.caixa(Vector3i(-7, 8, -2), Vector3i(-5, 13, 1), manto)
	v.caixa(Vector3i(-7, 8, -2), Vector3i(-5, 8, 1), barra, 0.2)
	v.caixa(Vector3i(-6, 7, -1), Vector3i(-6, 7, 0), mao)
	v.caixa(Vector3i(-7, 13, -2), Vector3i(-5, 14, 1), GELO, 0.3, 0.1)
	v.caixa(Vector3i(-6, 0, 2), Vector3i(-6, 17, 2), MADEIRA)
	v.parte("foco", Vector3(-5.5, 19, 2.5), "braco_d")
	v.cristal(Vector3(-5.5, 17.5, 2.5), Vector3(0, 1, 0), 5.0, 1.4, GELO_BRILHO, 2.0)

	v.parte("cabeca", Vector3(0, 14, 0), "tronco")
	v.caixa(Vector3i(-4, 14, -3), Vector3i(3, 20, 2), manto)
	v.caixa(Vector3i(-2, 21, -3), Vector3i(1, 21, -1), manto)
	v.caixa(Vector3i(-1, 22, -4), Vector3i(0, 22, -3), manto)
	v.esvaziar(Vector3i(-2, 15, 2), Vector3i(1, 18, 2))
	v.caixa(Vector3i(-2, 15, 1), Vector3i(1, 18, 1), Color("#0b0d14"))
	v.por(Vector3i(-2, 17, 1), GELO_BRILHO, 3.0)
	v.por(Vector3i(1, 17, 1), GELO_BRILHO, 3.0)
	v.caixa(Vector3i(-2, 12, 2), Vector3i(1, 15, 3), Color("#dfe8f0"))
	v.caixa(Vector3i(-1, 10, 3), Vector3i(0, 11, 3), GELO, 0.3, 0.1)
	v.caixa(Vector3i(-4, 14, 2), Vector3i(3, 14, 2), barra, 0.2)
	v.geada(GELO, 0.3, 111)
	return v


## Acólito do meteoro: flutua, mãos em chamas roxas, pedras do meteoro orbitando.
static func acolito_meteoro() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var manto := Color("#2a1f33")
	var barra := Color("#ff7a3a")
	var chama := Color("#c08cff")
	var rocha := Color("#3a3640")

	v.parte("tronco", Vector3(0, 6, 0))
	v.caixa(Vector3i(-4, 6, -2), Vector3i(3, 14, 1), manto)
	v.caixa(Vector3i(-5, 5, -3), Vector3i(4, 7, 2), manto)
	v.caixa(Vector3i(-5, 5, -3), Vector3i(4, 5, 2), barra, 0.8)
	v.caixa(Vector3i(-1, 6, 2), Vector3i(0, 13, 2), barra, 0.8)
	v.caixa(Vector3i(-2, 11, 2), Vector3i(1, 12, 2), chama, 2.0)  # fragmento no peito

	v.parte("cauda", Vector3(0, 5, 0), "tronco")
	v.caixa(Vector3i(-4, 3, -2), Vector3i(3, 4, 1), manto)
	v.caixa(Vector3i(-3, 1, -2), Vector3i(2, 2, 1), manto)
	v.caixa(Vector3i(-1, 0, -1), Vector3i(0, 0, 0), manto)
	for p in v.voxels_da_parte("cauda"):
		if VoxelBuilder.aleatorio(p, 3) < 0.25:
			v.pintar(p, chama, 0.8)

	v.parte("braco_e", Vector3(5, 13.5, -0.5), "tronco")
	v.caixa(Vector3i(4, 9, -1), Vector3i(5, 13, 0), manto)
	v.esfera(Vector3(5, 8, -0.5), 1.3, chama, 3.0)
	v.parte("braco_d", Vector3(-5, 13.5, -0.5), "tronco")
	v.caixa(Vector3i(-6, 9, -1), Vector3i(-5, 13, 0), manto)
	v.parte("foco", Vector3(-5, 8, -0.5), "braco_d")
	v.esfera(Vector3(-5, 8, -0.5), 1.3, chama, 3.0)

	v.parte("cabeca", Vector3(0, 15, 0), "tronco")
	v.caixa(Vector3i(-3, 15, -3), Vector3i(2, 20, 2), manto)
	v.caixa(Vector3i(-2, 21, -2), Vector3i(1, 21, 1), manto)
	v.caixa(Vector3i(-2, 17, 2), Vector3i(1, 17, 2), chama, 3.0)  # fenda brilhante
	v.esvaziar(Vector3i(-2, 16, 2), Vector3i(1, 16, 2))
	v.caixa(Vector3i(-2, 16, 1), Vector3i(1, 16, 1), Color("#0a0610"))

	for i in 3:
		v.parte("orbita_%d" % i, Vector3(0, 10, 0), "", TAU * i / 3.0)
		v.caixa(Vector3i(8, 10 + i, 0), Vector3i(9, 11 + i, 1), rocha)
		v.por(Vector3i(9, 11 + i, 1), barra, 2.0)
	return v


# =============================================================================
# GOLENS E CONSTRUTOS
# =============================================================================

## Golem de meteorito: rocha viva com veias incandescentes e núcleo no peito.
static func golem_meteorito() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var rocha := Color("#4a4850")
	var rocha_esc := Color("#34333a")
	var nucleo := Color("#ffc46b")
	var cristal_meteoro := Color("#c08cff")

	v.parte("perna_e", Vector3(4, 7, 0), "", 0.0)
	v.caixa(Vector3i(2, 0, -2), Vector3i(5, 6, 2), rocha_esc)
	v.parte("perna_d", Vector3(-4, 7, 0), "", PI)
	v.caixa(Vector3i(-6, 0, -2), Vector3i(-3, 6, 2), rocha_esc)

	v.parte("tronco", Vector3(0, 7, 0))
	v.caixa(Vector3i(-6, 7, -3), Vector3i(5, 9, 3), rocha)
	v.caixa(Vector3i(-7, 10, -4), Vector3i(6, 17, 4), rocha)
	v.caixa(Vector3i(-8, 15, -4), Vector3i(7, 19, 4), rocha)

	v.parte("braco_e", Vector3(10, 18, 0), "tronco")
	v.caixa(Vector3i(8, 8, -3), Vector3i(11, 18, 2), rocha)
	v.caixa(Vector3i(8, 3, -3), Vector3i(12, 7, 3), rocha_esc)
	v.parte("braco_d", Vector3(-10, 18, 0), "tronco")
	v.caixa(Vector3i(-12, 8, -3), Vector3i(-9, 18, 2), rocha)
	v.caixa(Vector3i(-13, 3, -3), Vector3i(-9, 7, 3), rocha_esc)

	v.parte("cabeca", Vector3(0, 20, 0), "tronco")
	v.caixa(Vector3i(-3, 20, -2), Vector3i(2, 23, 2), rocha_esc)

	v.veias(Color("#ff5a2a"), 1.8, 5, 0.06)
	v.geada(GELO, 0.25, 31)
	v.parte("tronco")
	v.caixa(Vector3i(-3, 11, 5), Vector3i(2, 17, 5), rocha_esc)
	v.esvaziar(Vector3i(-2, 12, 5), Vector3i(1, 16, 5))
	v.caixa(Vector3i(-2, 12, 4), Vector3i(1, 16, 4), nucleo, 3.0)
	v.cristal(Vector3(-6.5, 19.5, -1.0), Vector3(-0.4, 1.0, -0.2), 4.5, 1.2, cristal_meteoro, 1.2)
	v.cristal(Vector3(-4.0, 19.5, 1.5), Vector3(-0.1, 1.0, 0.3), 3.0, 0.8, cristal_meteoro, 1.2)
	v.cristal(Vector3(6.0, 19.5, 0.0), Vector3(0.5, 1.0, 0.0), 3.5, 1.0, cristal_meteoro, 1.2)
	v.parte("cabeca")
	v.por(Vector3i(-2, 21, 2), nucleo, 3.0)
	v.por(Vector3i(1, 21, 2), nucleo, 3.0)
	return v


## Golem de gelo: corpo de gelo maciço, espinhos nas costas, punhos de estalactite.
static func golem_gelo() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var gelo := Color("#9cc9e0")
	var gelo_esc := Color("#6a9ab8")
	var neve := Color("#eef6fb")

	v.parte("perna_e", Vector3(3, 6, 0), "", 0.0)
	v.caixa(Vector3i(1, 0, -2), Vector3i(4, 5, 2), gelo_esc, 0.0, 0.15)
	v.parte("perna_d", Vector3(-3, 6, 0), "", PI)
	v.caixa(Vector3i(-5, 0, -2), Vector3i(-2, 5, 2), gelo_esc, 0.0, 0.15)

	v.parte("tronco", Vector3(0, 6, 0))
	v.elipsoide(Vector3(0, 11.5, 0), Vector3(6.5, 6.0, 4.5), gelo, 0.0, 0.12)
	for c in [Vector3(-3, 15, -3), Vector3(0, 16, -3.5), Vector3(3, 15, -3), Vector3(-1.5, 12, -4.5), Vector3(2, 12, -4.5)]:
		v.cristal(c, Vector3(c.x * 0.1, 0.6, -1.0), 4.0, 1.0, GELO_BRILHO, 0.6)
	for x in range(-2, 2):
		for y in range(9, 14):
			if Vector2(x + 0.5, y + 0.5).distance_to(Vector2(0, 11.5)) < 2.3:
				v.por(Vector3i(x, y, 4), GELO_BRILHO, 2.5, 0.1)

	v.parte("braco_e", Vector3(8, 15, 0), "tronco")
	v.caixa(Vector3i(6, 7, -2), Vector3i(9, 15, 1), gelo, 0.0, 0.12)
	v.caixa(Vector3i(6, 2, -3), Vector3i(10, 6, 2), gelo_esc, 0.0, 0.12)
	v.cristal(Vector3(8, 2, 2), Vector3(0.3, -0.5, 1), 3.0, 0.8, GELO_BRILHO, 0.8)
	v.parte("braco_d", Vector3(-8, 15, 0), "tronco")
	v.caixa(Vector3i(-10, 7, -2), Vector3i(-7, 15, 1), gelo, 0.0, 0.12)
	v.caixa(Vector3i(-11, 2, -3), Vector3i(-7, 6, 2), gelo_esc, 0.0, 0.12)
	v.cristal(Vector3(-8, 2, 2), Vector3(-0.3, -0.5, 1), 3.0, 0.8, GELO_BRILHO, 0.8)

	v.parte("cabeca", Vector3(0, 16, 0), "tronco")
	v.caixa(Vector3i(-2, 16, -1), Vector3i(1, 18, 2), gelo_esc, 0.0, 0.12)
	v.caixa(Vector3i(-2, 17, 3), Vector3i(1, 17, 3), GELO_BRILHO, 3.0)
	v.geada(neve, 0.0, 121, true, 0.2)
	return v


## Sentinela selada: construto que vigia os andares selados. Um olho só.
static func sentinela_selada() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var olho := Color("#59e1ff")

	v.parte("perna_e", Vector3(2, 8, 0), "", 0.0)
	v.caixa(Vector3i(1, 1, 0), Vector3i(2, 7, 0), METAL)
	v.caixa(Vector3i(1, 4, -1), Vector3i(2, 4, 1), LATAO, 0.0, 0.35)
	v.caixa(Vector3i(0, 0, -1), Vector3i(3, 0, 2), METAL_ESC)
	v.parte("perna_d", Vector3(-2, 8, 0), "", PI)
	v.caixa(Vector3i(-3, 1, 0), Vector3i(-2, 7, 0), METAL)
	v.caixa(Vector3i(-3, 4, -1), Vector3i(-2, 4, 1), LATAO, 0.0, 0.35)
	v.caixa(Vector3i(-4, 0, -1), Vector3i(-1, 0, 2), METAL_ESC)

	v.parte("tronco", Vector3(0, 8, 0))
	v.caixa(Vector3i(-3, 8, -1), Vector3i(2, 9, 1), METAL_ESC)
	v.caixa(Vector3i(-4, 10, -2), Vector3i(3, 16, 2), METAL, 0.0, 0.4)
	v.caixa(Vector3i(-4, 12, -2), Vector3i(3, 12, 2), LATAO, 0.0, 0.35)
	v.caixa(Vector3i(-4, 15, -2), Vector3i(3, 15, 2), LATAO, 0.0, 0.35)
	for x in range(-2, 2):
		for y in range(12, 16):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(0, 14))
			if d > 1.0 and d < 2.1:
				v.por(Vector3i(x, y, 3), olho, 2.0, 0.2)
	v.caixa(Vector3i(-2, 11, -3), Vector3i(1, 14, -3), olho, 1.0)

	v.parte("braco_e", Vector3(5, 16.5, 0), "tronco")
	v.caixa(Vector3i(4, 10, -1), Vector3i(5, 16, 0), METAL)
	v.caixa(Vector3i(4, 7, -1), Vector3i(5, 9, 1), METAL_ESC)
	v.caixa(Vector3i(4, 7, 2), Vector3i(5, 8, 2), olho, 3.0)
	v.parte("braco_d", Vector3(-5, 16.5, 0), "tronco")
	v.caixa(Vector3i(-6, 10, -1), Vector3i(-5, 16, 0), METAL)
	v.caixa(Vector3i(-6, 8, -1), Vector3i(-5, 9, 1), METAL_ESC)
	v.caixa(Vector3i(-6, 8, 2), Vector3i(-5, 8, 8), METAL, 0.0, 0.3)
	v.por(Vector3i(-6, 8, 9), olho, 2.0)

	v.parte("cabeca", Vector3(0, 17, 0), "tronco")
	v.elipsoide(Vector3(0, 19.5, 0), Vector3(3.5, 3.0, 3.2), LATAO, 0.0, 0.35)
	for x in range(-3, 3):
		for y in range(17, 23):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(0, 19.5))
			if d < 2.2:
				v.esvaziar(Vector3i(x, y, 2), Vector3i(x, y, 4))
				v.por(Vector3i(x, y, 2), Color("#06222a") if d < 0.8 else olho, 0.0 if d < 0.8 else 2.5, 0.05)
	v.caixa(Vector3i(0, 23, 0), Vector3i(0, 25, 0), METAL)
	v.por(Vector3i(0, 26, 0), olho, 3.0)
	v.geada(GELO, 0.4, 131)
	return v


# =============================================================================
# ARANHAS E INSETOS
# =============================================================================

## Aranha de cristal: quitina escura, cristais lilás no abdômen, oito olhos.
static func aranha_cristal() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var quitina := Color("#2a2238")
	var quitina_cl := Color("#43365a")
	var cristal := Color("#d38cff")

	v.parte("corpo", Vector3(0, 6, 0))
	v.elipsoide(Vector3(0, 6.5, 3), Vector3(3.5, 2.5, 3.0), quitina_cl, 0.0, 0.4)
	v.elipsoide(Vector3(0, 8, -4.5), Vector3(5.0, 4.0, 5.5), quitina, 0.0, 0.4)
	for c in [Vector3(-2, 11, -4), Vector3(1.5, 11.5, -5.5), Vector3(0, 11, -2.5), Vector3(-1, 10, -8)]:
		v.cristal(c, Vector3(c.x * 0.15, 1, c.z * 0.05), 4.0, 1.0, cristal, 1.2)
	for p in [Vector3i(-2, 7, 6), Vector3i(1, 7, 6), Vector3i(-1, 8, 5), Vector3i(0, 8, 5), Vector3i(-3, 7, 5), Vector3i(2, 7, 5), Vector3i(-2, 8, 5), Vector3i(1, 8, 5)]:
		v.por(p, Color("#ff4b6e"), 2.5)
	v.caixa(Vector3i(-2, 4, 6), Vector3i(-2, 5, 7), OSSO)
	v.caixa(Vector3i(1, 4, 6), Vector3i(1, 5, 7), OSSO)

	var zs := [5.0, 3.5, 2.0, 0.5]
	var abertura := [2.5, 1.0, -1.0, -2.5]
	for i in 4:
		for lado in [1, -1]:
			var idx := i * 2 + (0 if lado == 1 else 1)
			var fase := 0.0 if (i + (0 if lado == 1 else 1)) % 2 == 0 else PI
			var raiz := Vector3(3.5 * lado, 7, zs[i])
			v.parte("pata_%d" % idx, raiz, "corpo", fase)
			var joelho := Vector3(7.5 * lado, 11, zs[i] + abertura[i] * 0.6)
			var pe := Vector3(10.5 * lado, 0, zs[i] + abertura[i])
			for dy in 2:
				v.linha(raiz + Vector3(0, dy, 0), joelho + Vector3(0, dy, 0), quitina_cl, 0.0, 0.4)
			v.linha(joelho, pe, quitina, 0.0, 0.4)
			v.linha(joelho + Vector3(0.6 * lado, 0, 0), pe + Vector3(0.6 * lado, 1, 0), quitina, 0.0, 0.4)
			v.por(Vector3i(pe.floor()), cristal, 1.0)
	return v


## Rastejador de gelo: seis patas, cristais nas costas, quatro olhos.
static func rastejador_gelo() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var carapaca := Color("#7fa9c4")
	var carapaca_esc := Color("#4e7390")
	var barriga := Color("#2e3d4c")
	var olho := Color("#5ff3ff")

	v.parte("corpo", Vector3(0, 4, 0))
	v.caixa(Vector3i(-3, 3, -6), Vector3i(2, 5, 4), barriga)
	v.caixa(Vector3i(-4, 5, -5), Vector3i(3, 7, 3), carapaca, 0.0, 0.4)
	v.caixa(Vector3i(-3, 8, -4), Vector3i(2, 8, 2), carapaca, 0.0, 0.4)
	for z in [-3, 0]:
		for x in range(-4, 4):
			for y in range(5, 9):
				v.pintar(Vector3i(x, y, z), carapaca_esc)
	v.caixa(Vector3i(-3, 3, 5), Vector3i(2, 6, 8), carapaca_esc, 0.0, 0.4)
	v.caixa(Vector3i(-2, 7, 5), Vector3i(1, 7, 7), carapaca, 0.0, 0.4)
	v.por(Vector3i(-3, 5, 8), olho, 2.5)
	v.por(Vector3i(2, 5, 8), olho, 2.5)
	v.por(Vector3i(-2, 6, 8), olho, 2.5)
	v.por(Vector3i(1, 6, 8), olho, 2.5)
	v.caixa_espelho(Vector3i(-3, 3, 9), Vector3i(-3, 3, 10), GELO, 0.0, 0.15)
	v.caixa_espelho(Vector3i(-2, 3, 11), Vector3i(-2, 3, 11), GELO, 0.0, 0.15)
	v.caixa(Vector3i(-1, 5, -8), Vector3i(0, 6, -6), carapaca_esc)
	v.caixa(Vector3i(-1, 7, -9), Vector3i(0, 8, -9), carapaca_esc)
	v.por(Vector3i(0, 9, -9), GELO_BRILHO, 1.0, 0.1)
	for c in [Vector3(-1.5, 9, -2.5), Vector3(1.5, 9, -1.0), Vector3(-0.5, 9, 0.8), Vector3(2.0, 8.5, 1.8), Vector3(-2.5, 8.5, 1.0)]:
		v.cristal(c, Vector3(c.x * 0.25, 1.0, c.z * 0.15), 3.0 + VoxelBuilder.aleatorio(Vector3i(c), 3) * 2.5, 0.9, GELO_BRILHO, 0.7)

	var zs := [-4, 0, 3]
	for i in 3:
		var z: int = zs[i]
		# Marcha em tripé: E0, D1, E2 juntas; D0, E1, D2 juntas.
		v.parte("pata_%d" % (i * 2), Vector3(4, 6.5, z + 0.5), "corpo", 0.0 if i % 2 == 0 else PI)
		v.caixa(Vector3i(4, 6, z), Vector3i(5, 6, z), carapaca_esc)
		v.caixa(Vector3i(6, 6, z), Vector3i(6, 7, z), carapaca_esc)
		v.caixa(Vector3i(7, 1, z), Vector3i(7, 6, z), carapaca_esc)
		v.por(Vector3i(7, 0, z), GELO, 0.0, 0.15)
		v.parte("pata_%d" % (i * 2 + 1), Vector3(-4, 6.5, z + 0.5), "corpo", PI if i % 2 == 0 else 0.0)
		v.caixa(Vector3i(-6, 6, z), Vector3i(-5, 6, z), carapaca_esc)
		v.caixa(Vector3i(-7, 6, z), Vector3i(-7, 7, z), carapaca_esc)
		v.caixa(Vector3i(-8, 1, z), Vector3i(-8, 6, z), carapaca_esc)
		v.por(Vector3i(-8, 0, z), GELO, 0.0, 0.15)
	return v


# =============================================================================
# ENTIDADES
# =============================================================================

## Eco perdido: o que sobrou de um explorador que não voltou. Fumaça, capuz
## desbotado e o visor rachado ainda brilhando.
static func eco_perdido() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var sombra := Color("#141a2a")
	var sombra_cl := Color("#26314a")
	var capuz := Color("#7a4a2a")
	var alma := Color("#9ff0ff")

	v.parte("tronco", Vector3(0, 8, 0))
	v.caixa(Vector3i(-3, 6, -2), Vector3i(2, 13, 1), sombra)
	v.caixa(Vector3i(-4, 10, -2), Vector3i(3, 12, 1), sombra_cl)
	for p in v.voxels_da_parte("tronco"):
		if v.exposto(p) and VoxelBuilder.aleatorio(p, 9) < 0.2:
			v.tirar(p)
	v.parte("cauda", Vector3(0, 6.5, 0), "tronco")
	for y in range(0, 6):
		var r := 0.6 + y * 0.45
		for x in range(-4, 4):
			for z in range(-3, 3):
				if Vector2(x + 0.5, z + 0.5).length() <= r and VoxelBuilder.aleatorio(Vector3i(x, y, z), 4) > 0.15:
					v.por(Vector3i(x, y, z), sombra.lerp(alma, 0.35) if y < 2 else sombra, 0.6 if y < 2 else 0.0)

	v.parte("braco_e", Vector3(4.5, 12.5, 0), "tronco")
	v.caixa(Vector3i(4, 4, 0), Vector3i(4, 12, 0), sombra_cl)
	v.caixa(Vector3i(4, 2, 1), Vector3i(4, 3, 1), alma, 1.2)
	v.caixa(Vector3i(5, 2, 0), Vector3i(5, 3, 0), alma, 1.2)
	v.parte("braco_d", Vector3(-4.5, 12.5, 0), "tronco")
	v.caixa(Vector3i(-5, 4, 0), Vector3i(-5, 12, 0), sombra_cl)
	v.caixa(Vector3i(-5, 2, 1), Vector3i(-5, 3, 1), alma, 1.2)
	v.caixa(Vector3i(-6, 2, 0), Vector3i(-6, 3, 0), alma, 1.2)

	v.parte("cabeca", Vector3(0, 13.5, 0), "tronco")
	v.elipsoide(Vector3(0, 16.5, -0.5), Vector3(4.6, 3.8, 4.4), capuz)
	for p in v.voxels_da_parte("cabeca"):
		if VoxelBuilder.aleatorio(p, 5) < 0.12:
			v.tirar(p)
	_visor(v, Vector2(0.0, 16.5), 2.2, alma, Color("#3a8aa0"), Color("#2a1a12"), 1.0)
	v.linha(Vector3(-1.5, 18.5, 2), Vector3(1.5, 14.5, 2), Color("#0a1218"))

	for i in 3:
		v.parte("orbita_%d" % i, Vector3(0, 9, 0), "", TAU * i / 3.0)
		v.por(Vector3i(7, 8 + i * 2, 0), alma, 3.0)
	return v


## Olho do abismo: um olho enorme coberto de rocha e gelo, com tentáculos.
static func olho_abismo() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var esclera := Color("#d8c8c0")
	var iris := Color("#ffb02e")
	var carne := Color("#3a1f3a")
	var rocha := Color("#34333a")
	var centro := Vector3(0, 16, 0)

	v.parte("corpo", centro)
	v.elipsoide(centro, Vector3(6, 6, 6), esclera, 0.0, 0.3)
	v.veias(Color("#b8322e"), 0.4, 77, 0.05, 0.25)
	for p in v.voxels_da_parte("corpo"):
		var rel := Vector3(p) + Vector3(0.5, 0.5, 0.5) - centro
		if rel.z < -0.5 or rel.y > 3.5:
			v.pintar(p, rocha, 0.0, 0.8)
		var d := Vector2(rel.x, rel.y).length()
		if rel.z > 3.0 and d < 3.4:
			v.pintar(p, iris, 2.0, 0.2)
			if absf(rel.x) < 0.9 and absf(rel.y) < 2.6:
				v.pintar(p, Color("#0a0508"), 0.0, 0.1)
	v.geada(GELO, 0.1, 141, true, 0.2)
	for c in [Vector3(-2, 21, -1), Vector3(2.5, 20.5, -2), Vector3(0, 21.5, -3)]:
		v.cristal(c, Vector3(c.x * 0.2, 1, -0.3), 3.5, 0.9, GELO_BRILHO, 0.8)

	for i in 6:
		var ang := TAU * i / 6.0
		var raiz := Vector3(cos(ang) * 3.5, 11, sin(ang) * 3.5)
		v.parte("tentaculo_%d" % i, raiz, "corpo", ang)
		var pos := raiz
		var dir := Vector3(cos(ang) * 0.35, -1, sin(ang) * 0.35).normalized()
		for k in 11:
			var r := 1.3 * (1.0 - k / 12.0) + 0.3
			v.esfera(pos, r, carne if k % 3 != 0 else carne.lightened(0.15), 0.0, 0.4)
			pos += dir
			dir = (dir + Vector3(sin(k + ang) * 0.15, 0, cos(k + ang) * 0.15)).normalized()
		v.por(Vector3i(pos.floor()), iris, 1.5)
	return v


## Recolore um builder: escuro -> base, claro -> realce; brilhos viram `brilho`.
static func _recolorir(v: VoxelBuilder, base: Color, realce: Color, brilho: Color, veia_chance: float, semente: int) -> void:
	for p: Vector3i in v.voxels.keys():
		var d: Array = v.voxels[p]
		var cor: Color = d[0]
		d[0] = base.lerp(realce, cor.get_luminance())
		if d[1] > 0.0:
			d[0] = brilho
			d[1] = minf(d[1], 1.6)
		elif VoxelBuilder.aleatorio(p, semente) > 1.0 - veia_chance:
			d[0] = brilho
			d[1] = 1.4


## Forjador de Brasa (chefe das Minas): golem de ferro com o peito em brasa.
static func forjador_brasa() -> VoxelBuilder:
	var v := golem_meteorito()
	_recolorir(v, Color("#1c1614"), Color("#5a4a44"), Color("#ff6a1a"), 0.03, 501)
	v.parte("cabeca")
	for x in [-4, 4]:
		v.cristal(Vector3(x, 26, 0), Vector3(x * 0.15, 1, 0.2), 5.0, 1.0, Color("#ff8a3a"), 3.0)
	v.parte("tronco")
	v.elipsoide(Vector3(0, 17, 4), Vector3(3, 3, 1.5), Color("#ffb040"), 4.0)
	return v


## Rainha de Cristal (chefe do Jardim): maga coroada de cristais, vestido de gelo.
static func rainha_cristal() -> VoxelBuilder:
	var v := mago_gelo()
	_recolorir(v, Color("#1a2a40"), Color("#9fc8e8"), Color("#8fe3ff"), 0.02, 502)
	v.parte("cabeca")
	for i in 7:
		var x := -3.0 + i
		v.cristal(Vector3(x, 19, 0), Vector3(x * 0.12, 1, 0), 2.5 + (3.0 if i == 3 else (1.5 if i % 2 == 1 else 0.5)), 0.7, Color("#c6f4ff"), 1.4)
	v.parte("tronco")
	for c in [Vector3(-5, 12, -2), Vector3(5, 12, -2), Vector3(0, 13, -4)]:
		v.cristal(c, Vector3(c.x * 0.2, 0.6, -1), 4.0, 1.0, Color("#8fe3ff"), 2.0)
	return v


## A Coisa do Abismo (chefe da Garganta): o olho do abismo, maior e roxo.
static func coisa_abismo() -> VoxelBuilder:
	var v := olho_abismo()
	_recolorir(v, Color("#150a1e"), Color("#7a4aa0"), Color("#d58aff"), 0.05, 503)
	v.parte("corpo")
	for c in [Vector3(-5, 20, 0), Vector3(5, 20, 0), Vector3(0, 23, -2), Vector3(-3, 22, -4), Vector3(3, 22, -4)]:
		v.cristal(c, Vector3(c.x * 0.25, 1, -0.4), 5.0, 1.1, Color("#9a4aff"), 3.0)
	return v


## Mímico: um baú com perninhas, tampa-boca cheia de dentes e língua.
static func mimico() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var mad := Color("#6a4630")
	var mad_esc := Color("#45301f")
	var ferro := Color("#3a3a40")
	v.parte("perna_e", Vector3(2, 3, 0), "", 0.0)
	v.caixa(Vector3i(1, 0, -1), Vector3i(3, 2, 1), Color("#3a2a3a"))
	v.parte("perna_d", Vector3(-2, 3, 0), "", PI)
	v.caixa(Vector3i(-4, 0, -1), Vector3i(-2, 2, 1), Color("#3a2a3a"))
	v.parte("tronco", Vector3(0, 3, 0))
	v.caixa(Vector3i(-6, 3, -4), Vector3i(5, 8, 3), mad)
	v.caixa(Vector3i(-6, 3, -4), Vector3i(5, 3, 3), ferro)
	for x in [-6, 5]:
		v.caixa(Vector3i(x, 3, -4), Vector3i(x, 8, 3), ferro)
	for x in range(-5, 5, 2):
		v.por(Vector3i(x, 8, 4), OSSO)  # dentes de baixo
	v.caixa(Vector3i(-3, 7, -2), Vector3i(2, 8, 2), Color("#b8323a"), 0.3)  # língua
	v.parte("cabeca", Vector3(0, 9, -4), "tronco")
	v.caixa(Vector3i(-6, 9, -4), Vector3i(5, 12, 3), mad_esc)
	v.caixa(Vector3i(-6, 12, -4), Vector3i(5, 12, 3), mad)
	v.caixa(Vector3i(-1, 9, 4), Vector3i(0, 11, 4), Color("#d4a94a"), 1.0)  # fecho
	for x in range(-6, 6, 2):
		v.por(Vector3i(x, 9, 4), OSSO)  # dentes de cima
	v.por(Vector3i(-3, 11, 4), Color("#ffd040"), 3.0)
	v.por(Vector3i(2, 11, 4), Color("#ffd040"), 3.0)
	v.parte("braco_e", Vector3(6, 6, 0), "tronco")
	v.parte("braco_d", Vector3(-6, 6, 0), "tronco")
	return v


## O Corrompido: mesmo traje do explorador, tomado pelo abismo. Roxo-escuro,
## rachaduras que brilham, visor violeta e cristais nascendo das costas.
static func explorador_corrompido() -> VoxelBuilder:
	var v := explorador()
	var escuro := Color("#1e1428")
	var claro := Color("#4e3468")
	for p: Vector3i in v.voxels.keys():
		var d: Array = v.voxels[p]
		var cor: Color = d[0]
		d[0] = escuro.lerp(claro, cor.get_luminance() * 0.9)
		if d[1] > 0.0:
			d[0] = Color("#d58aff")
			d[1] = 4.0
		elif VoxelBuilder.aleatorio(p, 313) > 0.94:
			d[0] = Color("#a65cff")
			d[1] = 2.5
	v.parte("cabeca")
	v.linha(Vector3(-2.5, 17.5, 2), Vector3(1.5, 13.0, 2), Color("#e7b8ff"), 3.0)
	v.parte("tronco")
	for c in [Vector3(-3, 18, -3), Vector3(3, 18, -3), Vector3(0, 19, -5), Vector3(-1, 16, -6)]:
		v.cristal(c, Vector3(c.x * 0.3, 1, -0.6), 4.5, 0.9, Color("#9a4aff"), 2.8)
	return v


## Explorador caído: um explorador de uma descida anterior, congelado e
## tomado pelo que vive no fundo. Mesmo traje, olhos vermelhos no visor.
static func explorador_caido() -> VoxelBuilder:
	var v := explorador()
	var cinza := Color("#6a7078")
	for p: Vector3i in v.voxels.keys():
		var d: Array = v.voxels[p]
		var cor: Color = d[0]
		d[0] = cor.lerp(cinza, 0.55).darkened(0.25)
		if d[1] > 0.0:
			d[1] = 0.0
			d[0] = Color("#1a1520")
	v.parte("cabeca")
	v.por(Vector3i(-2, 16, 2), Color("#ff5a3a"), 3.0)
	v.por(Vector3i(1, 16, 2), Color("#ff5a3a"), 3.0)
	v.linha(Vector3(-2.5, 17.5, 2), Vector3(0.5, 13.5, 2), Color("#0a0a0e"))
	v.geada(GELO, 0.0, 151, false, 0.2)
	v.parte("tronco")
	for c in [Vector3(-4, 19, -3), Vector3(3, 17, -6), Vector3(-2, 17, -10)]:
		v.cristal(c, Vector3(c.x * 0.2, 1, -0.4), 3.0, 0.8, GELO_BRILHO, 0.7)
	return v
