class_name TiposUnidade
extends RefCounted
## Fichas das unidades que podem ser contratadas com moedas.
##
## Tudo em inteiros (a simulação é determinística):
##   distâncias em mm, velocidade em mm por tick (20 ticks/s), tempos em ticks.
## O modelo voxel vem de CriaturasVoxel (BeneathTheCrater) com o mesmo nome.
##
## Campos:
##   custo      moedas para contratar
##   vida       pontos de vida
##   armadura   dano subtraído de cada golpe
##   dano       por golpe
##   alcance    mm além da soma dos raios
##   vel        mm/tick (3 m/s = 150)
##   raio       mm (colisão e alcance)
##   massa      empurra e é empurrado (maior = mais firme)
##   recarga    ticks entre golpes
##   preparo    ticks do início do golpe até o impacto
##   proj       0 = corpo a corpo; >0 = velocidade do projétil (mm/tick)
##   area       raio do dano em área (0 = só o alvo)
##   lento      ticks de lentidão aplicados no acerto
##   empurrao   mm de empurrão no acerto
##   magia      usa a animação de magia em vez de ataque
##   escala     só visual

const TICKS_POR_SEGUNDO := 20

const ORDEM := [
	"goblin_catador", "explorador", "cao_geada", "vigia_congelado", "carregador_corrente",
	"aranha_cristal", "goblin_xama", "mago_gelo", "acolito_meteoro", "golem_gelo", "golem_meteorito",
]

const FICHAS := {
	"goblin_catador": {
		"titulo": "Goblin Catador", "papel": "Barato e rápido. Vem em bando.",
		"custo": 6, "vida": 55, "armadura": 0, "dano": 9, "alcance": 700, "vel": 170,
		"raio": 350, "massa": 3, "recarga": 14, "preparo": 6, "proj": 0, "area": 0,
		"lento": 0, "empurrao": 80, "magia": false, "escala": 0.95,
	},
	"explorador": {
		"titulo": "Explorador", "papel": "Soldado equilibrado da cratera.",
		"custo": 12, "vida": 110, "armadura": 2, "dano": 15, "alcance": 800, "vel": 150,
		"raio": 400, "massa": 5, "recarga": 18, "preparo": 8, "proj": 0, "area": 0,
		"lento": 0, "empurrao": 120, "magia": false, "escala": 1.0,
	},
	"cao_geada": {
		"titulo": "Cão-de-Geada", "papel": "Muito rápido. Flanqueia e caça magos.",
		"custo": 16, "vida": 75, "armadura": 0, "dano": 12, "alcance": 600, "vel": 290,
		"raio": 500, "massa": 4, "recarga": 13, "preparo": 6, "proj": 0, "area": 0,
		"lento": 10, "empurrao": 100, "magia": false, "escala": 1.0,
	},
	"vigia_congelado": {
		"titulo": "Vigia Congelado", "papel": "Lança e escudo. Segura a linha.",
		"custo": 20, "vida": 170, "armadura": 5, "dano": 13, "alcance": 1500, "vel": 125,
		"raio": 450, "massa": 7, "recarga": 20, "preparo": 10, "proj": 0, "area": 0,
		"lento": 0, "empurrao": 200, "magia": false, "escala": 1.0,
	},
	"carregador_corrente": {
		"titulo": "Carregador de Corrente", "papel": "Corrente pesada que acerta em área.",
		"custo": 25, "vida": 160, "armadura": 3, "dano": 24, "alcance": 1100, "vel": 130,
		"raio": 450, "massa": 7, "recarga": 26, "preparo": 10, "proj": 0, "area": 900,
		"lento": 0, "empurrao": 300, "magia": false, "escala": 1.0,
	},
	"aranha_cristal": {
		"titulo": "Aranha de Cristal", "papel": "Rápida e resistente. Rompe linhas.",
		"custo": 30, "vida": 150, "armadura": 3, "dano": 17, "alcance": 700, "vel": 230,
		"raio": 800, "massa": 8, "recarga": 18, "preparo": 7, "proj": 0, "area": 0,
		"lento": 0, "empurrao": 250, "magia": false, "escala": 1.0,
	},
	"goblin_xama": {
		"titulo": "Goblin Xamã", "papel": "Dispara orbes de longe. Frágil.",
		"custo": 22, "vida": 50, "armadura": 0, "dano": 11, "alcance": 12000, "vel": 140,
		"raio": 350, "massa": 3, "recarga": 34, "preparo": 14, "proj": 650, "area": 0,
		"lento": 0, "empurrao": 60, "magia": true, "escala": 0.95,
	},
	"mago_gelo": {
		"titulo": "Mago de Gelo", "papel": "Projéteis de gelo que deixam o alvo lento.",
		"custo": 38, "vida": 65, "armadura": 1, "dano": 18, "alcance": 15000, "vel": 120,
		"raio": 380, "massa": 4, "recarga": 40, "preparo": 18, "proj": 750, "area": 0,
		"lento": 40, "empurrao": 80, "magia": true, "escala": 1.0,
	},
	"acolito_meteoro": {
		"titulo": "Acólito do Meteoro", "papel": "Meteoros que explodem em área.",
		"custo": 50, "vida": 80, "armadura": 0, "dano": 22, "alcance": 14000, "vel": 120,
		"raio": 400, "massa": 4, "recarga": 52, "preparo": 16, "proj": 450, "area": 1800,
		"lento": 0, "empurrao": 400, "magia": true, "escala": 1.0,
	},
	"golem_gelo": {
		"titulo": "Golem de Gelo", "papel": "Gigante. Esmaga e congela quem está perto.",
		"custo": 95, "vida": 900, "armadura": 8, "dano": 40, "alcance": 900, "vel": 85,
		"raio": 1200, "massa": 30, "recarga": 36, "preparo": 15, "proj": 0, "area": 1500,
		"lento": 30, "empurrao": 900, "magia": false, "escala": 1.5,
	},
	"golem_meteorito": {
		"titulo": "Golem de Meteorito", "papel": "O mais forte. Golpes que arremessam tropas.",
		"custo": 130, "vida": 1100, "armadura": 10, "dano": 55, "alcance": 1000, "vel": 85,
		"raio": 1300, "massa": 35, "recarga": 40, "preparo": 14, "proj": 0, "area": 1700,
		"lento": 0, "empurrao": 1400, "magia": false, "escala": 1.55,
	},
}


static func ficha(tipo: String) -> Dictionary:
	return FICHAS[tipo]


static func existe(tipo: String) -> bool:
	return FICHAS.has(tipo)


static func custo(tipo: String) -> int:
	return FICHAS[tipo]["custo"]


## Hash dos dados de balanceamento: o lobby recusa versões diferentes
## (qualquer número diferente causaria dessincronia no PvP).
static func hash_dados() -> int:
	var h := 17
	for tipo: String in ORDEM:
		var f: Dictionary = FICHAS[tipo]
		for chave in ["custo", "vida", "armadura", "dano", "alcance", "vel", "raio", "massa", "recarga", "preparo", "proj", "area", "lento", "empurrao"]:
			h = (h * 31 + int(f[chave])) & 0x7FFFFFFF
	return h
