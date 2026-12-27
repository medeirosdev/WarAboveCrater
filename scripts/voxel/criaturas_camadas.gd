class_name CriaturasCamadas
extends RefCounted
## Criaturas dos biomas das Camadas 1 e 2 (ver ideias/biomas_inimigos_bosses.md):
## Anel da Escarcha, Ossuário Submerso, Floresta Pálida, Minas de Brasa e
## Poço das Máquinas. Mesmas convenções de CriaturasVoxel: olha para +Z,
## "_e" em +X, partes nomeadas para o RigVoxel animar.

const S := 0.1
const OSSO := Color("#e6dcc4")
const GELO := Color("#bfe6f7")
const GELO_BRILHO := Color("#8fe3ff")
const METAL := Color("#4a4d52")
const METAL_ESC := Color("#2e3138")
const FERRUGEM := Color("#8a4a2a")
const FERRUGEM_ESC := Color("#5a3020")
const COURO := Color("#5a3a26")
const MADEIRA := Color("#4a3426")
const BRONZE := Color("#a8743a")
const ESPORO := Color("#c9a8ff")
const MUSGO := Color("#3fe0b0")
const BRASA := Color("#ff6a1a")
const ALERTA := Color("#ffc42a")
const EMERGENCIA := Color("#ff3a2a")
const MONITOR := Color("#5aff9a")


# --- Ajudantes -----------------------------------------------------------------

## Corpo humanoide básico (~1.8 m) com as seis partes do bípede.
static func _humano(v: VoxelBuilder, pele: Color, roupa: Color, calca: Color, bota: Color, ombro := 4) -> void:
	v.parte("perna_e", Vector3(2, 6, 0), "", 0.0)
	v.caixa(Vector3i(1, 0, -1), Vector3i(3, 1, 2), bota)
	v.caixa(Vector3i(1, 2, -1), Vector3i(3, 5, 1), calca)
	v.parte("perna_d", Vector3(-2, 6, 0), "", PI)
	v.caixa(Vector3i(-4, 0, -1), Vector3i(-2, 1, 2), bota)
	v.caixa(Vector3i(-4, 2, -1), Vector3i(-2, 5, 1), calca)
	v.parte("tronco", Vector3(0, 6, 0))
	v.caixa(Vector3i(-ombro, 6, -2), Vector3i(ombro - 1, 12, 2), roupa)
	v.parte("braco_e", Vector3(ombro + 1, 12, 0), "tronco")
	v.caixa(Vector3i(ombro, 6, -1), Vector3i(ombro + 1, 12, 1), roupa.darkened(0.15))
	v.caixa(Vector3i(ombro, 5, -1), Vector3i(ombro + 1, 5, 1), pele)
	v.parte("braco_d", Vector3(-ombro - 1, 12, 0), "tronco")
	v.caixa(Vector3i(-ombro - 2, 6, -1), Vector3i(-ombro - 1, 12, 1), roupa.darkened(0.15))
	v.caixa(Vector3i(-ombro - 2, 5, -1), Vector3i(-ombro - 1, 5, 1), pele)
	v.parte("cabeca", Vector3(0, 13, 0), "tronco")
	v.caixa(Vector3i(-3, 13, -2), Vector3i(2, 17, 2), pele)


## Patas de bicho (pata_0..n-1), de um lado e de outro, em marcha alternada.
static func _patas(v: VoxelBuilder, zs: Array, altura: float, abertura: float, cor: Color, pe: Color, grossura := 1) -> void:
	for i in zs.size():
		for lado in [1, -1]:
			var idx: int = i * 2 + (0 if lado == 1 else 1)
			var fase := 0.0 if (i + (0 if lado == 1 else 1)) % 2 == 0 else PI
			var raiz := Vector3(abertura * 0.45 * lado, altura, zs[i])
			v.parte("pata_%d" % idx, raiz, "corpo", fase)
			var joelho := Vector3(abertura * 0.8 * lado, altura * 0.75, zs[i] + 0.5)
			var ponta := Vector3(abertura * lado, 0, zs[i] + 0.8)
			for g in grossura:
				v.linha(raiz + Vector3(0, -g, 0), joelho + Vector3(0, -g, 0), cor)
				v.linha(joelho + Vector3(g * 0.6 * lado, 0, 0), ponta + Vector3(g * 0.6 * lado, 0, 0), cor.darkened(0.2))
			v.por(Vector3i(ponta.floor()), pe)


## Corrente: elos alternados entre dois pontos.
static func _corrente(v: VoxelBuilder, a: Vector3, b: Vector3, cor: Color) -> void:
	var n := int(a.distance_to(b))
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(1.0, n))
		v.por(Vector3i(p.floor()), cor if i % 2 == 0 else cor.darkened(0.3), 0.0, 0.35)


# =============================================================================
# CAMADA 1 · ANEL DA ESCARCHA
# =============================================================================

## Vigia Congelado: guarda antigo coberto de geada, escudo grande e alabarda.
static func vigia_congelado() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var armadura := Color("#5a6a78")
	var armadura_esc := Color("#3a4652")
	_humano(v, armadura_esc, armadura, armadura_esc, METAL_ESC, 5)
	v.parte("tronco")
	v.caixa(Vector3i(-6, 11, -2), Vector3i(5, 13, 2), armadura.lightened(0.1))  # ombreiras
	v.caixa(Vector3i(-3, 6, 3), Vector3i(2, 7, 3), FERRUGEM_ESC)  # cinto
	v.caixa(Vector3i(-2, 8, 3), Vector3i(1, 10, 3), Color("#2a8ab0"), 0.6)  # selo dos vigias
	v.parte("cabeca")
	v.caixa(Vector3i(-3, 13, -3), Vector3i(2, 19, 2), armadura)  # elmo alto
	v.caixa(Vector3i(-3, 15, 3), Vector3i(2, 15, 3), Color("#0a0e14"))  # fresta
	v.por(Vector3i(-2, 15, 3), GELO_BRILHO, 2.5)
	v.por(Vector3i(1, 15, 3), GELO_BRILHO, 2.5)
	v.caixa(Vector3i(-1, 20, -2), Vector3i(0, 21, 1), Color("#2a6a90"))  # crista
	# escudo torre no braço esquerdo
	v.parte("braco_e")
	v.caixa(Vector3i(7, 2, -3), Vector3i(7, 13, 4), armadura_esc)
	v.caixa(Vector3i(8, 3, -2), Vector3i(8, 12, 3), armadura)
	v.caixa(Vector3i(9, 6, 0), Vector3i(9, 9, 1), Color("#2a8ab0"), 0.8)
	# alabarda no direito
	v.parte("braco_d")
	v.caixa(Vector3i(-6, 0, 2), Vector3i(-6, 24, 2), MADEIRA)
	v.caixa(Vector3i(-6, 21, 3), Vector3i(-6, 26, 3), METAL)
	v.caixa(Vector3i(-6, 20, 4), Vector3i(-6, 24, 6), METAL)
	v.caixa(Vector3i(-6, 22, 0), Vector3i(-6, 23, 1), METAL_ESC)
	v.geada(GELO, 0.05, 401, true, 0.22)
	return v


## Cão-de-Geada: quadrúpede esquelético e peludo; caça em dupla.
static func cao_geada() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var pelo := Color("#c8d4dc")
	var pelo_esc := Color("#7a8a98")
	v.parte("corpo", Vector3(0, 6, 0))
	v.elipsoide(Vector3(0, 7.5, -1), Vector3(2.6, 2.4, 5.5), pelo, 0.0, 0.6)
	for z in range(-5, 4, 2):
		v.caixa(Vector3i(-3, 6, z), Vector3i(2, 6, z), OSSO)  # costelas à mostra
	for z in range(-6, 3):
		v.por(Vector3i(0, 10, z), pelo_esc)  # crina
	v.parte("cabeca", Vector3(0, 9, 4), "corpo")
	v.caixa(Vector3i(-2, 7, 4), Vector3i(1, 10, 7), OSSO)  # crânio
	v.caixa(Vector3i(-1, 7, 8), Vector3i(0, 8, 10), OSSO)  # focinho
	for x in [-1, 0]:
		v.por(Vector3i(x, 6, 10), Color("#ffffff"))  # presas
	v.por(Vector3i(-2, 9, 7), GELO_BRILHO, 3.0)
	v.por(Vector3i(1, 9, 7), GELO_BRILHO, 3.0)
	v.caixa(Vector3i(-2, 11, 5), Vector3i(-2, 12, 5), pelo_esc)
	v.caixa(Vector3i(1, 11, 5), Vector3i(1, 12, 5), pelo_esc)
	v.parte("cauda", Vector3(0, 8, -6), "corpo")
	v.linha(Vector3(0, 8, -6), Vector3(0, 10, -10), pelo_esc)
	_patas(v, [-4.0, 2.5], 6.0, 3.5, pelo_esc, OSSO, 2)
	v.geada(GELO, 0.2, 402)
	return v


## Carregador de Corrente: explorador morto arrastando um gancho de escalada.
static func carregador_corrente() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var traje := Color("#4a4a52")
	_humano(v, Color("#8a9098"), traje, Color("#33333a"), Color("#22201e"))
	v.parte("tronco")
	v.caixa(Vector3i(-3, 7, -4), Vector3i(2, 12, -3), COURO)  # mochila rasgada
	_corrente(v, Vector3(-4, 12, 2), Vector3(3, 7, 2), METAL)  # corrente no peito
	v.parte("cabeca")
	v.caixa(Vector3i(-3, 17, -2), Vector3i(2, 18, 2), Color("#6a4030"))  # gorro
	v.por(Vector3i(-2, 15, 3), Color("#ff5a3a"), 2.5)
	v.por(Vector3i(1, 15, 3), Color("#ff5a3a"), 2.5)
	v.caixa(Vector3i(-2, 14, 3), Vector3i(1, 14, 3), Color("#2a2228"))
	v.parte("braco_d")
	_corrente(v, Vector3(-6, 5, 0), Vector3(-6, 0, 3), METAL)
	v.caixa(Vector3i(-7, 0, 3), Vector3i(-5, 0, 6), METAL_ESC)  # gancho
	v.caixa(Vector3i(-7, 1, 6), Vector3i(-5, 3, 6), METAL_ESC)
	v.geada(GELO, 0.25, 403, false, 0.2)
	return v


## O Carcereiro do Primeiro Selo: exoesqueleto de mineração enferrujado,
## fundido com gelo e correntes de elevador.
static func carcereiro() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var aco := Color("#5a4a40")
	var aco_esc := Color("#3a3028")
	v.parte("perna_e", Vector3(5, 8, 0), "", 0.0)
	v.caixa(Vector3i(3, 0, -3), Vector3i(7, 2, 3), aco_esc)
	v.caixa(Vector3i(4, 3, -2), Vector3i(6, 7, 2), aco)
	v.parte("perna_d", Vector3(-5, 8, 0), "", PI)
	v.caixa(Vector3i(-8, 0, -3), Vector3i(-4, 2, 3), aco_esc)
	v.caixa(Vector3i(-7, 3, -2), Vector3i(-5, 7, 2), aco)
	v.parte("tronco", Vector3(0, 8, 0))
	v.caixa(Vector3i(-8, 8, -4), Vector3i(7, 20, 4), aco)
	v.caixa(Vector3i(-9, 18, -5), Vector3i(8, 22, 5), aco_esc)  # gola da cabine
	v.caixa(Vector3i(-4, 11, 5), Vector3i(3, 17, 5), Color("#1a1410"))  # grade da cabine
	for x in range(-4, 4, 2):
		v.caixa(Vector3i(x, 11, 6), Vector3i(x, 17, 6), FERRUGEM)
	v.caixa(Vector3i(-2, 13, 4), Vector3i(1, 15, 4), Color("#ffb040"), 3.0)  # piloto/brasa lá dentro
	for c in [Vector3(-6, 22, -3), Vector3(5, 22, -3), Vector3(0, 23, -4)]:
		v.cristal(c, Vector3(c.x * 0.1, 1, -0.4), 4.0, 1.0, GELO_BRILHO, 0.7)
	_corrente(v, Vector3(-8, 22, -4), Vector3(-6, 8, -5), METAL)
	_corrente(v, Vector3(7, 22, -4), Vector3(5, 8, -5), METAL)
	# braço esquerdo: martelo-britadeira
	v.parte("braco_e", Vector3(10, 20, 0), "tronco")
	v.caixa(Vector3i(9, 10, -2), Vector3i(12, 20, 2), aco_esc)
	v.caixa(Vector3i(8, 2, -4), Vector3i(13, 9, 4), METAL)
	v.caixa(Vector3i(9, 0, -2), Vector3i(12, 1, 2), METAL_ESC)
	# braço direito: gancho de elevador na corrente
	v.parte("braco_d", Vector3(-10, 20, 0), "tronco")
	v.caixa(Vector3i(-13, 10, -2), Vector3i(-10, 20, 2), aco_esc)
	_corrente(v, Vector3(-12, 10, 0), Vector3(-12, 3, 2), METAL)
	v.caixa(Vector3i(-14, 1, 2), Vector3i(-10, 2, 6), METAL_ESC)
	v.caixa(Vector3i(-14, 3, 6), Vector3i(-10, 5, 6), METAL_ESC)
	v.parte("cabeca", Vector3(0, 22, 0), "tronco")
	v.caixa(Vector3i(-3, 22, -2), Vector3i(2, 25, 2), aco_esc)
	v.caixa(Vector3i(-3, 23, 3), Vector3i(2, 23, 3), Color("#ffb040"), 3.0)  # farol
	v.veias(FERRUGEM, 0.0, 404, 0.08, 0.15)
	v.geada(GELO, 0.1, 405, true, 0.2)
	return v


# =============================================================================
# CAMADA 1 · OSSUÁRIO SUBMERSO
# =============================================================================

## Afogado de Escafandro: mergulhador antigo, capacete de bronze rachado e âncora.
static func afogado_escafandro() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var lona := Color("#4a5a50")
	_humano(v, Color("#3a4a44"), lona, lona.darkened(0.2), Color("#2a2a2a"), 5)
	v.parte("tronco")
	v.caixa(Vector3i(-3, 7, -4), Vector3i(2, 12, -3), BRONZE.darkened(0.3))  # tanque
	v.caixa(Vector3i(-5, 6, 3), Vector3i(4, 6, 3), COURO)
	v.parte("cabeca")
	v.esfera(Vector3(-0.5, 16, 0), 4.2, BRONZE, 0.0, 0.3)
	v.esfera(Vector3(-0.5, 16, 3.6), 1.8, MUSGO.darkened(0.3), 1.6, 0.05)  # vigia acesa
	v.linha(Vector3(-2, 18, 3), Vector3(1, 14, 3), Color("#1a1410"))  # rachadura
	for c in [Vector3(3, 16, 2), Vector3(-4, 16, 2), Vector3(-0.5, 20, 0)]:
		v.esfera(c, 0.8, BRONZE.darkened(0.25))
	v.parte("braco_d")
	v.caixa(Vector3i(-7, -1, 0), Vector3i(-6, 11, 1), METAL_ESC)  # haste da âncora
	v.caixa(Vector3i(-9, -1, 1), Vector3i(-4, 0, 1), METAL_ESC)
	v.caixa(Vector3i(-9, 1, 1), Vector3i(-9, 2, 1), METAL_ESC)
	v.caixa(Vector3i(-4, 1, 1), Vector3i(-4, 2, 1), METAL_ESC)
	v.veias(MUSGO, 1.2, 406, 0.04, 0.2)
	return v


## Sanguessuga-Lanterna: verme da água escura com uma isca que brilha.
static func sanguessuga_lanterna() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var pele := Color("#2a3a3e")
	v.parte("corpo", Vector3(0, 4, 0))
	for i in 6:
		var z := 3.0 - i * 2.0
		v.esfera(Vector3(0, 3.5 + sin(i) * 0.5, z), 2.4 - i * 0.25, pele.lerp(Color("#1a2224"), i / 6.0), 0.0, 0.2)
	v.esfera(Vector3(0, 3.5, 5), 2.6, pele.darkened(0.2))
	for a in 8:
		var ang := a * TAU / 8.0
		v.por(Vector3i(Vector3(cos(ang) * 1.8, 3.5 + sin(ang) * 1.8, 7.0).floor()), OSSO)  # dentes em anel
	v.esfera(Vector3(0, 3.5, 6.5), 1.0, Color("#3a0a10"), 0.4)
	v.parte("tentaculo_0", Vector3(0, 5.5, 4), "corpo", 0.0)
	v.linha(Vector3(0, 5.5, 4), Vector3(0, 10, 7), pele)
	v.esfera(Vector3(0, 10.5, 7.5), 1.1, Color("#ffe08a"), 2.2, 0.05)  # a isca
	return v


## Sacerdote da Maré: encapuzado encharcado; ondas que empurram para os poços.
static func sacerdote_mare() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var manto := Color("#1e3a44")
	_humano(v, Color("#9ab0b0"), manto, manto, manto)
	v.parte("tronco")
	for y in range(0, 7):
		v.caixa(Vector3i(-4, y, -2), Vector3i(3, y, 2), manto.darkened(0.1 * (6 - y) / 6.0))  # saia do manto
	v.caixa(Vector3i(-2, 9, 3), Vector3i(1, 11, 3), MUSGO, 1.0)
	v.parte("cabeca")
	v.elipsoide(Vector3(-0.5, 16, -0.5), Vector3(4.2, 3.8, 4.0), manto.lightened(0.05))
	v.esvaziar(Vector3i(-2, 14, 3), Vector3i(1, 16, 4))
	v.por(Vector3i(-2, 15, 2), MUSGO, 3.0)
	v.por(Vector3i(1, 15, 2), MUSGO, 3.0)
	for x in range(-3, 3):
		v.caixa(Vector3i(x, 12, 3), Vector3i(x, 13 - (x % 2), 3), Color("#2a4a3a"))  # algas pingando
	v.parte("braco_e")
	v.caixa(Vector3i(6, 0, 1), Vector3i(6, 16, 1), Color("#6a7a70"))  # cajado de coral
	v.parte("foco", Vector3(6.5, 18, 1.5), "braco_e")
	v.esfera(Vector3(6.5, 18, 1.5), 1.6, Color("#5ae8ff"), 3.0, 0.1)
	return v


## Leviatã da Cisterna: serpente colossal de segmentos articulados.
static func leviata_cisterna() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var escama := Color("#1e3a40")
	var escama_cl := Color("#3a6a6a")
	var barriga := Color("#a8b89a")
	v.parte("corpo", Vector3(0, 10, 0))
	# pescoço erguido
	for i in 6:
		var y := 4.0 + i * 3.0
		var z := -2.0 + i * 1.2
		v.esfera(Vector3(0, y, z), 4.2 - i * 0.2, escama.lerp(escama_cl, i / 6.0), 0.0, 0.3)
		v.esfera(Vector3(0, y, z + 3.0), 1.6, barriga)
		v.por(Vector3i(0, int(y) + 4, int(z)), MUSGO, 2.0)  # barbatana luminosa
	v.parte("cabeca", Vector3(0, 22, 5), "corpo")
	v.caixa(Vector3i(-5, 20, 3), Vector3i(4, 25, 11), escama)
	v.caixa(Vector3i(-4, 18, 5), Vector3i(3, 19, 12), escama.darkened(0.2))  # mandíbula
	for x in range(-4, 4, 2):
		v.por(Vector3i(x, 20, 12), OSSO)
		v.por(Vector3i(x + 1, 19, 12), OSSO)
	v.caixa(Vector3i(-5, 23, 9), Vector3i(-5, 24, 10), MUSGO, 4.0)
	v.caixa(Vector3i(4, 23, 9), Vector3i(4, 24, 10), MUSGO, 4.0)
	for c in [Vector3(-4, 26, 4), Vector3(3, 26, 4), Vector3(0, 26, 2)]:
		v.cristal(c, Vector3(c.x * 0.2, 1, -0.6), 4.0, 0.8, OSSO, 0.0)
	# anéis do corpo boiando atrás (balançam)
	for i in 4:
		var ang := PI + (i - 1.5) * 0.7
		var base := Vector3(sin(ang) * 9.0, 2, cos(ang) * 9.0 - 3.0)
		v.parte("tentaculo_%d" % i, base, "corpo", i * 1.3)
		v.esfera(base + Vector3(0, 2, 0), 3.0, escama, 0.0, 0.3)
		v.por(Vector3i((base + Vector3(0, 5, 0)).floor()), MUSGO, 2.0)
	return v


# =============================================================================
# CAMADA 2 · FLORESTA PÁLIDA
# =============================================================================

## Hospedeiro Esporulado: explorador tomado por fungos; estoura em esporos.
static func hospedeiro_esporulado() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var traje := Color("#5a5a50")
	_humano(v, Color("#9a9a88"), traje, Color("#3a3a34"), Color("#2a2622"))
	v.parte("tronco")
	for c in [Vector3(3, 10, 2), Vector3(-4, 8, 1), Vector3(1, 11, -3)]:
		v.esfera(c, 1.4, Color("#d8d0e8"), 0.0, 0.6)
		v.por(Vector3i(c.floor()) + Vector3i(0, 1, 0), ESPORO, 2.0)
	v.parte("cabeca")
	v.caixa(Vector3i(-3, 16, -2), Vector3i(2, 17, 2), Color("#6a5040"))  # capacete velho
	v.por(Vector3i(-2, 15, 3), ESPORO, 2.5)
	# chapéus de cogumelo saindo do capacete
	for c in [Vector3(-2, 19, 0), Vector3(2, 20, -1), Vector3(0, 21, 1)]:
		v.caixa(Vector3i(c.floor()) - Vector3i(0, 2, 0), Vector3i(c.floor()) - Vector3i(0, 1, 0), Color("#d8d0c0"))
		v.elipsoide(c, Vector3(2.2, 0.9, 2.2), Color("#b0a8c8"), 0.0, 0.6)
		v.por(Vector3i(c.floor()) + Vector3i(0, 1, 0), ESPORO, 2.5)
	return v


## Louva-a-Deus de Raiz: alto, fino, pálido; golpes duplos muito rápidos.
static func louva_deus_raiz() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var casca := Color("#c8c4b0")
	var casca_esc := Color("#8a8670")
	v.parte("perna_e", Vector3(2, 10, 0), "", 0.0)
	v.linha(Vector3(2, 10, 0), Vector3(4, 0, 1), casca_esc)
	v.linha(Vector3(2, 10, -1), Vector3(4, 0, 0), casca_esc)
	v.parte("perna_d", Vector3(-2, 10, 0), "", PI)
	v.linha(Vector3(-2, 10, 0), Vector3(-4, 0, 1), casca_esc)
	v.linha(Vector3(-2, 10, -1), Vector3(-4, 0, 0), casca_esc)
	v.parte("tronco", Vector3(0, 10, 0))
	v.caixa(Vector3i(-2, 10, -4), Vector3i(1, 12, 0), casca)
	v.caixa(Vector3i(-1, 12, -1), Vector3i(0, 22, 1), casca)
	v.linha(Vector3(-1, 11, -4), Vector3(-1, 9, -9), casca_esc)  # abdômen comprido
	v.linha(Vector3(0, 11, -4), Vector3(0, 9, -9), casca_esc)
	for y in range(13, 22, 3):
		v.caixa(Vector3i(-2, y, 0), Vector3i(1, y, 0), casca_esc)
	v.parte("braco_e", Vector3(2, 21, 1), "tronco")
	v.linha(Vector3(2, 21, 1), Vector3(4, 16, 5), casca)
	v.linha(Vector3(4, 16, 5), Vector3(3, 23, 7), Color("#e8e0d0"), 0.0, 0.2)  # lâmina
	v.parte("braco_d", Vector3(-2, 21, 1), "tronco")
	v.linha(Vector3(-2, 21, 1), Vector3(-4, 16, 5), casca)
	v.linha(Vector3(-4, 16, 5), Vector3(-3, 23, 7), Color("#e8e0d0"), 0.0, 0.2)
	v.parte("cabeca", Vector3(0, 23, 0), "tronco")
	v.caixa(Vector3i(-2, 23, -1), Vector3i(1, 25, 2), casca)
	v.por(Vector3i(-3, 24, 1), ESPORO, 3.0)
	v.por(Vector3i(2, 24, 1), ESPORO, 3.0)
	v.linha(Vector3(-1, 26, 0), Vector3(-3, 30, -2), casca_esc)
	v.linha(Vector3(0, 26, 0), Vector3(2, 30, -2), casca_esc)
	return v


## Bolha-Mãe: saco fúngico flutuante; se divide em duas crias.
static func bolha_mae() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	v.parte("corpo", Vector3(0, 10, 0))
	v.esfera(Vector3(0, 11, 0), 5.0, Color("#8a7aa8"), 0.0, 0.5)
	for p in v.voxels_da_parte("corpo"):
		if v.exposto(p) and VoxelBuilder.aleatorio(p, 410) > 0.86:
			v.pintar(p, ESPORO, 2.2)
	v.caixa(Vector3i(-2, 9, 5), Vector3i(1, 10, 5), Color("#2a1a2a"))  # boca
	for i in 5:
		var ang := i * TAU / 5.0
		v.parte("tentaculo_%d" % i, Vector3(cos(ang) * 3, 6, sin(ang) * 3), "corpo", i * 1.2)
		v.linha(Vector3(cos(ang) * 3, 6, sin(ang) * 3), Vector3(cos(ang) * 4, 1, sin(ang) * 4), Color("#5a4a70"))
	return v


static func bolha_cria() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	v.parte("corpo", Vector3(0, 5, 0))
	v.esfera(Vector3(0, 5.5, 0), 2.6, Color("#9a8ab8"), 0.0, 0.5)
	v.por(Vector3i(-1, 6, 2), ESPORO, 3.0)
	v.por(Vector3i(1, 6, 2), ESPORO, 3.0)
	return v


## Besouro-Cova: carapaça blindada na frente; vulnerável pelas costas.
static func besouro_cova() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var carapaca := Color("#2a3440")
	var brilho := Color("#4a6a8a")
	v.parte("corpo", Vector3(0, 5, 0))
	v.elipsoide(Vector3(0, 7, -1), Vector3(5.5, 3.8, 7.0), carapaca, 0.0, 0.2)
	v.linha(Vector3(0, 11, -8), Vector3(0, 11, 5), Color("#10161e"))  # junta dos élitros
	for p in v.voxels_da_parte("corpo"):
		if p.y >= 9 and VoxelBuilder.aleatorio(p, 411) > 0.9:
			v.pintar(p, brilho, 0.6)
	v.caixa(Vector3i(-4, 4, 5), Vector3i(3, 9, 8), carapaca.lightened(0.1), 0.0, 0.2)  # escudo frontal
	v.caixa(Vector3i(-1, 8, 9), Vector3i(0, 12, 10), carapaca.lightened(0.15))  # chifre
	v.por(Vector3i(-3, 6, 9), Color("#ff9a3a"), 2.5)
	v.por(Vector3i(2, 6, 9), Color("#ff9a3a"), 2.5)
	v.caixa(Vector3i(-3, 3, 9), Vector3i(-3, 4, 11), OSSO)  # mandíbulas
	v.caixa(Vector3i(2, 3, 9), Vector3i(2, 4, 11), OSSO)
	_patas(v, [-4.0, 0.0, 4.0], 5.0, 8.0, carapaca.lightened(0.05), carapaca)
	return v


## A Mãe Pálida: árvore fúngica viva com crânios e lanternas no tronco.
static func mae_palida() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var tronco_cor := Color("#b8b0a0")
	var tronco_esc := Color("#7a7464")
	v.parte("perna_e", Vector3(4, 6, 0), "", 0.0)
	for k in 3:
		v.linha(Vector3(3 + k, 6, k - 1), Vector3(7 + k * 2, 0, k * 2 - 2), tronco_esc)  # raízes
	v.parte("perna_d", Vector3(-4, 6, 0), "", PI)
	for k in 3:
		v.linha(Vector3(-3 - k, 6, k - 1), Vector3(-7 - k * 2, 0, k * 2 - 2), tronco_esc)
	v.parte("tronco", Vector3(0, 6, 0))
	v.elipsoide(Vector3(0, 15, 0), Vector3(6.0, 10.0, 5.0), tronco_cor, 0.0, 0.7)
	for p in v.voxels_da_parte("tronco"):
		if absf(fmod(p.x * 0.7 + p.y * 0.2, 3.0)) < 0.5:
			v.pintar(p, tronco_esc)
	for c in [Vector3(-2, 12, 5), Vector3(2, 17, 4), Vector3(-1, 20, 4)]:
		v.caixa(Vector3i(c.floor()), Vector3i(c.floor()) + Vector3i(2, 2, 0), OSSO)  # crânios absorvidos
		v.por(Vector3i(c.floor()) + Vector3i(0, 1, 1), Color("#1a1410"))
		v.por(Vector3i(c.floor()) + Vector3i(2, 1, 1), Color("#1a1410"))
	v.caixa(Vector3i(-2, 14, 5), Vector3i(1, 16, 5), Color("#ff9a3a"), 3.0)  # núcleo/lanterna
	v.parte("braco_e", Vector3(6, 20, 0), "tronco")
	v.linha(Vector3(6, 20, 0), Vector3(12, 14, 3), tronco_esc)
	v.linha(Vector3(12, 14, 3), Vector3(13, 6, 5), tronco_esc)
	v.parte("braco_d", Vector3(-6, 20, 0), "tronco")
	v.linha(Vector3(-6, 20, 0), Vector3(-12, 14, 3), tronco_esc)
	v.linha(Vector3(-12, 14, 3), Vector3(-13, 6, 5), tronco_esc)
	v.parte("cabeca", Vector3(0, 25, 0), "tronco")
	# copa: chapéus de cogumelo
	for c in [Vector3(0, 30, 0), Vector3(-5, 27, -1), Vector3(5, 28, 1), Vector3(-1, 27, -4)]:
		v.linha(Vector3(0, 24, 0), c, tronco_cor)
		v.elipsoide(c + Vector3(0, 1, 0), Vector3(4.5, 1.5, 4.5), Color("#a89ac0"), 0.0, 0.6)
		v.por(Vector3i(c.floor()) + Vector3i(0, 2, 0), ESPORO, 3.0)
	return v


# =============================================================================
# CAMADA 2 · MINAS DE BRASA
# =============================================================================

## Fundidor Cego: corcunda com máscara de ferro soldada; despeja metal derretido.
static func fundidor_cego() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var avental := Color("#3a2a22")
	_humano(v, Color("#8a5a44"), avental, Color("#2a2220"), Color("#1a1614"), 5)
	v.parte("tronco")
	v.elipsoide(Vector3(0, 12, -3), Vector3(4.5, 3.0, 2.5), avental.lightened(0.1))  # corcunda
	v.parte("cabeca")
	v.caixa(Vector3i(-3, 13, 2), Vector3i(2, 17, 3), METAL_ESC)  # máscara soldada
	v.linha(Vector3(-3, 15, 4), Vector3(2, 15, 4), BRASA, 2.0)  # solda brilhando
	v.parte("braco_e")
	v.caixa(Vector3i(5, 1, 1), Vector3i(9, 4, 5), METAL)  # cadinho
	v.caixa(Vector3i(6, 4, 2), Vector3i(8, 4, 4), Color("#ffb040"), 4.0)
	v.veias(BRASA, 1.6, 412, 0.04)
	return v


## Rato-de-Escória: pequeno e veloz, barriga brilhando; explode em brasas.
static func rato_escoria() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var pelo := Color("#2a2220")
	v.parte("corpo", Vector3(0, 3, 0))
	v.elipsoide(Vector3(0, 3.5, 0), Vector3(2.2, 1.8, 3.5), pelo, 0.0, 0.7)
	v.caixa(Vector3i(-1, 2, -2), Vector3i(0, 2, 2), Color("#ffb040"), 3.5)  # barriga em brasa
	v.caixa(Vector3i(-1, 3, 3), Vector3i(0, 4, 5), pelo.lightened(0.1))
	v.por(Vector3i(-1, 4, 5), BRASA, 3.0)
	v.por(Vector3i(0, 4, 5), BRASA, 3.0)
	v.por(Vector3i(-2, 5, 3), pelo)
	v.por(Vector3i(1, 5, 3), pelo)
	v.parte("cauda", Vector3(0, 3, -3), "corpo")
	v.linha(Vector3(0, 3, -3), Vector3(0, 2, -8), Color("#5a3a30"))
	v.por(Vector3i(0, 2, -8), BRASA, 3.0)
	_patas(v, [-1.5, 1.5], 3.0, 2.5, pelo, pelo)
	return v


## Autômato-Britadeira: construto mineiro a brasa; investida imparável.
static func automato_britadeira() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var chapa := Color("#5a5048")
	_humano(v, chapa, chapa, METAL_ESC, METAL_ESC, 6)
	v.parte("tronco")
	v.caixa(Vector3i(-7, 6, -3), Vector3i(6, 13, 3), chapa)
	v.caixa(Vector3i(-2, 8, 4), Vector3i(1, 11, 4), Color("#ffb040"), 3.5)  # fornalha
	v.caixa(Vector3i(-3, 13, -4), Vector3i(-2, 17, -3), METAL_ESC)  # chaminés
	v.caixa(Vector3i(1, 13, -4), Vector3i(2, 18, -3), METAL_ESC)
	v.parte("cabeca")
	v.caixa(Vector3i(-3, 13, -2), Vector3i(2, 15, 2), METAL_ESC)
	v.caixa(Vector3i(-2, 14, 3), Vector3i(1, 14, 3), ALERTA, 3.0)
	v.parte("braco_e")
	v.caixa(Vector3i(7, 2, -2), Vector3i(9, 12, 2), chapa)
	v.cristal(Vector3(8, 2, 1), Vector3(0, -0.3, 1), 6.0, 1.6, METAL, 0.0)  # broca
	v.parte("braco_d")
	v.caixa(Vector3i(-10, 2, -2), Vector3i(-8, 12, 2), chapa)
	v.cristal(Vector3(-9, 2, 1), Vector3(0, -0.3, 1), 6.0, 1.6, METAL, 0.0)
	v.veias(BRASA, 1.4, 413, 0.03)
	return v


# =============================================================================
# CAMADA 2 · POÇO DAS MÁQUINAS
# =============================================================================

## Drone-Holofote: esfera enferrujada que marca o jogador com um feixe.
static func drone_holofote() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	v.parte("corpo", Vector3(0, 12, 0))
	v.esfera(Vector3(0, 12, 0), 3.5, METAL, 0.0, 0.35)
	v.veias(FERRUGEM, 0.0, 414, 0.1, 0.2)
	v.esfera(Vector3(0, 12, 3.2), 1.6, EMERGENCIA, 2.4, 0.05)  # lente
	v.caixa(Vector3i(-5, 12, -1), Vector3i(-4, 12, 0), METAL_ESC)
	v.caixa(Vector3i(4, 12, -1), Vector3i(5, 12, 0), METAL_ESC)
	for i in 3:
		v.parte("orbita_%d" % i, Vector3(0, 12, 0), "corpo", TAU * i / 3.0)
		v.caixa(Vector3i(5, 15, 0), Vector3i(6, 15, 0), METAL_ESC)  # hélices
		v.por(Vector3i(6, 16, 0), ALERTA, 1.5)
	return v


## Soldador Corrompido: traje de contenção, maçarico e tanque nas costas.
static func soldador_corrompido() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var traje := Color("#8a7a3a")
	_humano(v, traje, traje, traje.darkened(0.25), METAL_ESC, 5)
	v.parte("tronco")
	v.caixa(Vector3i(-3, 6, -5), Vector3i(2, 13, -3), Color("#a03a2a"))  # tanque
	v.caixa(Vector3i(-1, 14, -4), Vector3i(0, 14, -4), METAL)
	for y in [8, 11]:
		v.caixa(Vector3i(-3, y, -5), Vector3i(2, y, -5), ALERTA)  # faixas de alerta
	v.parte("cabeca")
	v.caixa(Vector3i(-3, 13, -2), Vector3i(2, 18, 2), traje.darkened(0.1))
	v.caixa(Vector3i(-2, 15, 3), Vector3i(1, 16, 3), Color("#3aff6a"), 1.5)  # visor verde
	v.parte("braco_d")
	v.caixa(Vector3i(-7, 3, 1), Vector3i(-6, 4, 5), METAL)
	v.por(Vector3i(-7, 4, 6), Color("#7ad8ff"), 4.0)  # chama do maçarico
	return v


## Torreta-Aranha: quatro pernas, escudo frontal e canhão.
static func torreta_aranha() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	v.parte("corpo", Vector3(0, 7, 0))
	v.caixa(Vector3i(-4, 6, -4), Vector3i(3, 10, 3), METAL)
	v.caixa(Vector3i(-5, 5, 4), Vector3i(4, 12, 4), METAL_ESC)  # escudo frontal
	for x in range(-5, 5, 3):
		v.caixa(Vector3i(x, 12, 4), Vector3i(x, 12, 4), ALERTA)
	v.caixa(Vector3i(-1, 9, 5), Vector3i(0, 10, 9), METAL_ESC)  # cano
	v.por(Vector3i(-1, 10, 9), EMERGENCIA, 3.0)
	v.por(Vector3i(0, 9, 9), EMERGENCIA, 3.0)
	v.caixa(Vector3i(-2, 11, -3), Vector3i(1, 11, 0), MONITOR.darkened(0.4), 0.8)
	_patas(v, [-3.0, 2.0], 7.0, 7.0, METAL, METAL_ESC, 2)
	return v


## Operário-Sombra: ex-vigia ágil, pé-de-cabra e granadas de fumaça.
static func operario_sombra() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var roupa := Color("#2a2e34")
	_humano(v, Color("#6a6a6a"), roupa, roupa.darkened(0.2), Color("#141416"))
	v.parte("tronco")
	for x in [-3, 0, 2]:
		v.caixa(Vector3i(x, 7, 3), Vector3i(x, 8, 3), Color("#5a6a5a"))  # granadas no cinto
	v.parte("cabeca")
	v.caixa(Vector3i(-3, 13, -2), Vector3i(2, 17, 2), roupa)
	v.caixa(Vector3i(-2, 15, 3), Vector3i(1, 15, 3), ALERTA, 2.0)  # óculos
	v.parte("braco_d")
	v.caixa(Vector3i(-6, 0, 1), Vector3i(-6, 9, 1), Color("#8a2a20"))  # pé-de-cabra
	v.caixa(Vector3i(-6, 0, 2), Vector3i(-6, 0, 3), Color("#8a2a20"))
	return v


## Protocolo Selo-Zero: máquina de contenção quadrúpede com holofote cegante.
static func protocolo_selo_zero() -> VoxelBuilder:
	var v := VoxelBuilder.new(S)
	var casco := Color("#4a5058")
	v.parte("corpo", Vector3(0, 14, 0))
	v.caixa(Vector3i(-8, 12, -8), Vector3i(7, 18, 7), casco)
	v.caixa(Vector3i(-9, 18, -9), Vector3i(8, 19, 8), METAL_ESC)
	for x in range(-8, 8, 4):
		v.caixa(Vector3i(x, 13, 8), Vector3i(x + 1, 13, 8), ALERTA)
		v.caixa(Vector3i(x + 2, 13, 8), Vector3i(x + 3, 13, 8), Color("#1a1a1a"))
	# cabos rompidos pendurados no topo
	for c in [Vector3(-5, 19, -4), Vector3(4, 19, 3), Vector3(0, 19, -6)]:
		v.linha(c, c + Vector3(0, 8, 0), Color("#1a1a1a"))
		v.por(Vector3i((c + Vector3(0, 8, 0)).floor()), Color("#7ad8ff"), 3.0)
	v.parte("cabeca", Vector3(0, 16, 8), "corpo")
	v.caixa(Vector3i(-4, 13, 8), Vector3i(3, 19, 12), METAL_ESC)
	v.esfera(Vector3(-0.5, 16, 12.5), 2.6, Color("#fff4c0"), 5.0, 0.05)  # holofote
	v.parte("braco_e", Vector3(8, 15, 4), "corpo")
	v.caixa(Vector3i(8, 10, 2), Vector3i(10, 15, 5), casco)
	v.esfera(Vector3(9, 8, 7), 3.0, METAL, 0.0, 0.2)  # serra
	v.caixa(Vector3i(9, 8, 7), Vector3i(9, 8, 7), EMERGENCIA, 2.0)
	v.parte("braco_d", Vector3(-8, 15, 4), "corpo")
	v.caixa(Vector3i(-11, 10, 2), Vector3i(-9, 15, 5), casco)
	v.caixa(Vector3i(-11, 9, 6), Vector3i(-9, 10, 10), METAL_ESC)  # bocal criogênico
	v.por(Vector3i(-10, 9, 10), GELO_BRILHO, 3.0)
	_patas(v, [-5.0, 4.0], 13.0, 13.0, casco, METAL_ESC, 3)
	v.veias(FERRUGEM, 0.0, 415, 0.06, 0.12)
	return v
