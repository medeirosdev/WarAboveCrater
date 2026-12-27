extends Node
## Autoload "Jogo": configuração da partida, opções do jogador e transições.

const TITULO := "WAR ABOVE CRATER"
const SUBTITULO := "SIMULADOR DE GUERRA VOXEL"
const VERSAO := "0.1.0"
const CONFIG := "user://config.cfg"
const CENA_MENU := "res://scenes/menu/menu.tscn"
const CENA_BATALHA := "res://scenes/batalha/batalha.tscn"

## "sandbox" (local, os dois exércitos) ou "rede" (PvP LAN)
var modo := "sandbox"
## Moedas por jogador (PvP) ou por time (sandbox). 0 = ilimitado (só sandbox).
var moedas := 1000
var semente := 0
## Exércitos da última partida (para a revanche): Array de [time, tipo, x, z, peer]
var ultimo_exercito: Array = []

# opções
var sensibilidade := 1.0
var tela_cheia := true
var sombras := 2            # 0 baixa, 1 média, 2 alta
var nome_jogador := "Comandante"

var _fade: ColorRect
var _trocando := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ler_config()
	var camada := CanvasLayer.new()
	camada.layer = 100
	add_child(camada)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	camada.add_child(_fade)
	aplicar_video()


## Troca de cena com escurecimento.
func trocar_cena(caminho: String, duracao := 0.45) -> void:
	if _trocando:
		return
	_trocando = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, duracao)
	await tw.finished
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(caminho)
	await get_tree().process_frame
	await get_tree().process_frame
	_trocando = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw2 := create_tween()
	tw2.tween_property(_fade, "modulate:a", 0.0, duracao * 1.4)


## Começa escuro e clareia (abertura do jogo).
func clarear(duracao := 1.6) -> void:
	_fade.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(_fade, "modulate:a", 0.0, duracao).set_ease(Tween.EASE_IN_OUT)


func aplicar_video() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if arg("captura") != "":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1920, 1080))
		return
	if tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	var tamanhos := [1024, 2048, 4096]
	RenderingServer.directional_shadow_atlas_set_size(tamanhos[sombras], true)


func salvar_config() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)
	cfg.set_value("jogo", "sensibilidade", sensibilidade)
	cfg.set_value("jogo", "tela_cheia", tela_cheia)
	cfg.set_value("jogo", "sombras", sombras)
	cfg.set_value("jogo", "nome", nome_jogador)
	cfg.set_value("jogo", "moedas", moedas)
	cfg.save(CONFIG)


func _ler_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG) != OK:
		return
	sensibilidade = cfg.get_value("jogo", "sensibilidade", sensibilidade)
	tela_cheia = cfg.get_value("jogo", "tela_cheia", tela_cheia)
	sombras = cfg.get_value("jogo", "sombras", sombras)
	nome_jogador = cfg.get_value("jogo", "nome", nome_jogador)
	moedas = cfg.get_value("jogo", "moedas", moedas)


## Argumentos de linha de comando depois de "--" (ex.: --captura=x.png).
func arg(nome: String, padrao := "") -> String:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		if p[0] == nome:
			return p[1] if p.size() > 1 else "1"
	return padrao
