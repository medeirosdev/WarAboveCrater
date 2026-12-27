extends Node3D
## Menu principal. Ao fundo, uma batalha de verdade (IA contra IA) no campo
## nevado com câmera cinematográfica; à frente, o título e os painéis:
## Batalha livre, Batalha em rede (PvP LAN), Opções e Sair.
## Captura: godot --path . -- --captura=x.png [--tempo=6] [--painel=rede]

const ITENS := [
	["batalha", "BATALHA LIVRE", "Contrate as tropas dos dois exércitos, posicione e assista à batalha. Assuma qualquer soldado em primeira pessoa."],
	["rede", "BATALHA EM REDE", "PvP na rede local. O anfitrião define as moedas e cada comandante monta o seu exército em segredo."],
	["opcoes", "OPÇÕES", "Som, vídeo e controles."],
	["sair", "SAIR", "Voltar para a área de trabalho."],
]

var _sim: BatalhaSim
var _laco: Lockstep
var _visual: VisualBatalha
var _cenario: Cenario
var _camera: Camera3D
var _t := 0.0
var _plano := 0
var _t_plano := 0.0
var _foco := Vector3.ZERO
var _tremor := 0.0

var _ui: Control
var _titulo: Control
var _menu: VBoxContainer
var _descricao: Label
var _itens: Array[Control] = []
var _painel_atual: Control
var _painel_aberto := ""
var _rede_estado := "inicio"
var _painel_rede: PanelContainer
var _captura := ""


func _ready() -> void:
	_captura = Jogo.arg("captura")
	_cenario = Cenario.new()
	add_child(_cenario)
	_cenario.construir(11)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.far = 400.0
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = 55.0
	attr.dof_blur_far_transition = 40.0
	attr.dof_blur_amount = 0.06
	_camera.attributes = attr
	add_child(_camera)
	_cenario.seguir(_camera)
	_visual = VisualBatalha.new()
	add_child(_visual)
	_visual.tremor.connect(func(_p: Vector3, f: float) -> void: _tremor = maxf(_tremor, f * 0.4))
	_laco = Lockstep.new()
	add_child(_laco)
	_laco.tick_feito.connect(func(ev: Array) -> void: _visual.processar(ev))
	_nova_batalha()
	_criar_ui()
	Som.musica(true)
	Som.combate(0.0)
	Rede.saiu.connect(_rede_caiu)
	Rede.falhou.connect(_rede_falhou)
	Rede.lobby_mudou.connect(_atualizar_painel_rede)
	Rede.partidas_mudou.connect(_atualizar_painel_rede)
	Rede.conectado.connect(func() -> void:
		_rede_estado = "sala"
		_atualizar_painel_rede())
	if Rede.ativo:
		_rede_estado = "sala"
		_abrir("rede", true)
	if _teste_pvp():
		return
	if _captura.is_empty():
		Jogo.clarear(2.2)
		_animar_entrada()
	else:
		get_viewport().gui_disable_input = true
		var painel := Jogo.arg("painel")
		if painel != "":
			_abrir(painel, true)


## Teste do PvP sem clicar: --pvp=host (começa quando houver 2) ou
## --pvp=entrar[=IP]. Use junto com --auto=pvp para a batalha jogar sozinha.
func _teste_pvp() -> bool:
	var modo := Jogo.arg("pvp")
	if modo == "":
		return false
	_captura = ""
	if modo == "host":
		Rede.hospedar("Anfitrião", int(Jogo.arg("moedas", "600")))
		Rede.lobby_mudou.connect(func() -> void:
			if Rede.pode_comecar() and not Rede.em_partida:
				get_tree().create_timer(0.5).timeout.connect(Rede.comecar))
	else:
		var ip := Jogo.arg("ip", "127.0.0.1")
		get_tree().create_timer(1.0).timeout.connect(func() -> void: Rede.entrar(ip, "Convidado"))
	return true


# --- Batalha de fundo -------------------------------------------------------------

func _nova_batalha() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var lista: Array = []
	var linhas := [
		["vigia_congelado", 12, 7000], ["explorador", 14, 9500], ["goblin_catador", 16, 12000],
		["carregador_corrente", 8, 14500], ["goblin_xama", 8, 17000], ["mago_gelo", 6, 19500],
	]
	for time in 2:
		var s := -1 if time == 0 else 1
		for l: Array in linhas:
			var n: int = l[1]
			for i in n:
				var x := int((i - (n - 1) * 0.5) * 1700) + rng.randi_range(-300, 300)
				lista.append([time, l[0], x, s * (int(l[2]) + rng.randi_range(-400, 400)), 0])
		lista.append([time, "golem_meteorito" if time == 0 else "golem_gelo", rng.randi_range(-4000, 4000), s * 11000, 0])
		lista.append([time, "aranha_cristal", -16000, s * 9000, 0])
		lista.append([time, "aranha_cristal", 16000, s * 9000, 0])
		lista.append([time, "cao_geada", rng.randi_range(-20000, 20000), s * 8000, 0])
	_sim = BatalhaSim.new()
	_sim.iniciar(rng.randi(), lista, {})
	_visual.iniciar(_sim)
	_laco.iniciar(_sim, [1], 1, false)
	_laco.velocidade = 0.75


func _process(delta: float) -> void:
	_t += delta
	if _sim:
		_visual.atualizar(_laco.alpha(), delta)
		if _sim.vencedor != -1 and not _laco.rodando:
			_t_plano += 0.0
			if not has_meta("reinicio"):
				set_meta("reinicio", true)
				get_tree().create_timer(3.0).timeout.connect(func() -> void:
					remove_meta("reinicio")
					_nova_batalha())
	_camera_cinema(delta)
	if not _captura.is_empty() and _t >= float(Jogo.arg("tempo", "6")):
		var img := get_viewport().get_texture().get_image()
		img.save_png(_captura)
		print("captura salva em ", _captura)
		get_tree().quit()
		_captura = ""


func _centro_da_luta() -> Vector3:
	var soma := Vector3.ZERO
	var n := 0
	for u in _sim.unidades:
		if u.viva:
			soma += Vector3(u.x * 0.001, 0, u.z * 0.001)
			n += 1
	return soma / n if n > 0 else Vector3.ZERO


func _camera_cinema(delta: float) -> void:
	_t_plano += delta
	if _t_plano > 14.0:
		_t_plano = 0.0
		_plano = (_plano + 1) % 3
	_foco = _foco.lerp(_centro_da_luta(), minf(1.0, delta * 0.6))
	var a := _t * 0.045
	var pos: Vector3
	var olhar: Vector3
	match _plano:
		0: # órbita baixa, perto da linha de frente
			pos = _foco + Vector3(cos(a) * 21.0, 3.2 + sin(_t * 0.3) * 0.4, sin(a) * 21.0)
			olhar = _foco + Vector3(0, 1.4, 0)
		1: # aberto e alto, mostra os dois exércitos
			pos = _foco + Vector3(cos(a + 2.0) * 38.0, 15.0, sin(a + 2.0) * 38.0)
			olhar = _foco
		_: # travelling lateral rente ao chão
			var x := sin(_t * 0.07) * 18.0
			pos = Vector3(_foco.x + x, 1.6, _foco.z - 13.0)
			olhar = Vector3(_foco.x + x * 0.6, 1.5, _foco.z + 4.0)
	_tremor = move_toward(_tremor, 0.0, delta * 1.5)
	var tremida := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor * 0.15
	var alvo := Transform3D(Basis(), pos).looking_at(olhar, Vector3.UP)
	var k := minf(1.0, delta * (0.8 if _t_plano > 1.5 else 3.5))
	_camera.global_transform = _camera.global_transform.interpolate_with(alvo, k)
	_camera.global_position += tremida


# --- Interface ---------------------------------------------------------------------

func _criar_ui() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_ui)

	# gradientes de leitura (esquerda e embaixo) e vinheta
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.38, 0.7])
	g.colors = PackedColorArray([Color(0.01, 0.015, 0.03, 0.92), Color(0.01, 0.015, 0.03, 0.6), Color(0, 0, 0, 0)])
	var tg := GradientTexture2D.new()
	tg.gradient = g
	tg.width = 512
	tg.height = 4
	var esq := TextureRect.new()
	esq.texture = tg
	esq.stretch_mode = TextureRect.STRETCH_SCALE
	esq.set_anchors_preset(Control.PRESET_FULL_RECT)
	esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(esq)
	var g2 := Gradient.new()
	g2.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.01, 0.015, 0.03, 0.85)])
	var tg2 := GradientTexture2D.new()
	tg2.gradient = g2
	tg2.fill_from = Vector2(0, 0)
	tg2.fill_to = Vector2(0, 1)
	tg2.width = 4
	tg2.height = 256
	var baixo := TextureRect.new()
	baixo.texture = tg2
	baixo.stretch_mode = TextureRect.STRETCH_SCALE
	baixo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	baixo.offset_top = -300
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(baixo)
	var vinheta := ColorRect.new()
	vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
	vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/vinheta.gdshader")
	vinheta.material = mat
	_ui.add_child(vinheta)

	# título
	_titulo = VBoxContainer.new()
	_titulo.position = Vector2(140, 120)
	_titulo.add_theme_constant_override("separation", 0)
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_titulo)
	var sub := Estilo.rotulo(Jogo.SUBTITULO, 19, Estilo.F_FORTE, Estilo.OURO, 9)
	_titulo.add_child(sub)
	var nome := Estilo.rotulo(Jogo.TITULO, 92, Estilo.F_TITULO, Estilo.TEXTO, 5)
	Estilo.sombra(nome, 18, Color(0, 0, 0, 0.55))
	nome.add_theme_constant_override("line_spacing", -20)
	_titulo.add_child(nome)
	var orn := Estilo.ornamento(560)
	_titulo.add_child(orn)
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 14)
	_titulo.add_child(esp)
	var frase := Estilo.rotulo("As guerras pela superfície congelada", 30, Estilo.F_ITALICO, Color("#c3cad6"))
	Estilo.sombra(frase, 8)
	_titulo.add_child(frase)

	# itens do menu
	_menu = VBoxContainer.new()
	_menu.position = Vector2(140, 560)
	_menu.add_theme_constant_override("separation", 6)
	_ui.add_child(_menu)
	for i in ITENS.size():
		var item := _criar_item(i)
		_menu.add_child(item)
		_itens.append(item)

	_descricao = Estilo.rotulo("", 19, Estilo.F_NORMAL, Estilo.SUAVE)
	_descricao.position = Vector2(140, 940)
	_descricao.size = Vector2(760, 60)
	_descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ui.add_child(_descricao)

	var versao := Estilo.rotulo("v%s  ·  GODOT 4.8" % Jogo.VERSAO, 13, Estilo.F_MEDIA, Color(1, 1, 1, 0.35), 3)
	versao.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	versao.position = Vector2(1920 - 420, 1040)
	versao.size = Vector2(380, 20)
	versao.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ui.add_child(versao)
	_itens[0].grab_focus.call_deferred()


func _criar_item(i: int) -> Control:
	var dados: Array = ITENS[i]
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(640, 64)
	b.focus_mode = Control.FOCUS_ALL
	for estado in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	var barra := ColorRect.new()
	barra.color = Estilo.OURO
	barra.position = Vector2(0, 31)
	barra.size = Vector2(0, 2)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(barra)
	var num := Estilo.rotulo("%02d" % (i + 1), 16, Estilo.F_FORTE, Color(Estilo.OURO, 0.75), 2)
	num.position = Vector2(0, 21)
	b.add_child(num)
	var txt := Estilo.rotulo(dados[1], 40, Estilo.F_FORTE, Color(Estilo.TEXTO, 0.82), 6)
	Estilo.sombra(txt, 10, Color(0, 0, 0, 0.5))
	txt.position = Vector2(48, 4)
	b.add_child(txt)
	var brilho := ColorRect.new()
	brilho.color = Color(Estilo.OURO, 0.0)
	brilho.position = Vector2(40, 8)
	brilho.size = Vector2(560, 50)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brilho.show_behind_parent = false
	b.add_child(brilho)
	b.move_child(brilho, 0)
	var destacar := func(sim: bool) -> void:
		var tw := b.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(txt, "position:x", 72.0 if sim else 48.0, 0.25)
		tw.tween_property(num, "position:x", 24.0 if sim else 0.0, 0.25)
		tw.tween_property(barra, "size:x", 18.0 if sim else 0.0, 0.25)
		tw.tween_property(txt, "theme_override_colors/font_color", Estilo.OURO_CLARO if sim else Color(Estilo.TEXTO, 0.82), 0.2)
		if sim:
			_descricao.text = dados[2]
			_descricao.modulate.a = 0.0
			b.create_tween().tween_property(_descricao, "modulate:a", 1.0, 0.3)
	b.mouse_entered.connect(func() -> void:
		b.grab_focus())
	b.focus_entered.connect(func() -> void:
		Som.ui("mover")
		destacar.call(true))
	b.focus_exited.connect(func() -> void: destacar.call(false))
	b.pressed.connect(func() -> void:
		Som.ui("ok")
		_escolher(dados[0]))
	return b


func _animar_entrada() -> void:
	_titulo.modulate.a = 0.0
	_titulo.position.x = 110
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(_titulo, "modulate:a", 1.0, 1.4)
	tw.parallel().tween_property(_titulo, "position:x", 140.0, 1.6)
	for i in _itens.size():
		var it := _itens[i]
		it.modulate.a = 0.0
		var tw2 := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw2.tween_interval(1.2 + i * 0.12)
		tw2.tween_property(it, "modulate:a", 1.0, 0.6)


func _escolher(id: String) -> void:
	match id:
		"sair":
			get_tree().quit()
		_:
			_abrir(id)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel") and _painel_atual:
		_fechar_painel()


# --- Painéis ---------------------------------------------------------------------------

func _abrir(id: String, instantaneo := false) -> void:
	if _painel_aberto == id and _painel_atual:
		return
	_fechar_painel(true)
	_painel_aberto = id
	var p: PanelContainer
	match id:
		"batalha": p = _painel_batalha()
		"rede": p = _painel_rede_criar()
		"opcoes": p = _painel_opcoes()
		_: return
	p.position = Vector2(1150, 150)
	p.custom_minimum_size = Vector2(680, 0)
	_ui.add_child(p)
	_painel_atual = p
	Som.ui("abrir")
	if instantaneo:
		return
	p.modulate.a = 0.0
	p.position.x = 1210
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.35)
	tw.tween_property(p, "position:x", 1150.0, 0.45)


func _fechar_painel(sem_som := false) -> void:
	if _painel_aberto == "rede":
		Rede.escutar_salas(false)
	if _painel_atual:
		var p := _painel_atual
		var tw := create_tween().set_parallel()
		tw.tween_property(p, "modulate:a", 0.0, 0.2)
		tw.tween_property(p, "position:x", p.position.x + 40.0, 0.2)
		tw.chain().tween_callback(p.queue_free)
		if not sem_som:
			Som.ui("fechar")
	_painel_atual = null
	_painel_aberto = ""
	_painel_rede = null


func _cabecalho(vb: VBoxContainer, titulo: String, subtitulo: String) -> void:
	var t := Estilo.rotulo(titulo, 48, Estilo.F_TITULO, Estilo.TEXTO, 2)
	vb.add_child(t)
	var o := Estilo.ornamento(240)
	vb.add_child(o)
	var s := Estilo.rotulo(subtitulo, 17, Estilo.F_NORMAL, Estilo.SUAVE)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(600, 0)
	vb.add_child(s)
	var e := Control.new()
	e.custom_minimum_size = Vector2(0, 10)
	vb.add_child(e)


func _seletor_moedas(inicial: int, ao_mudar: Callable, com_ilimitado: bool) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	var valores := [500, 1000, 2500, 5000]
	var rotulos := ["500", "1.000", "2.500", "5.000"]
	if com_ilimitado:
		valores.append(0)
		rotulos.append("∞")
	var spin := SpinBox.new()
	spin.min_value = 50
	spin.max_value = 100000
	spin.step = 50
	spin.value = inicial if inicial > 0 else 1000
	spin.suffix = "moedas"
	spin.custom_minimum_size = Vector2(220, 0)
	var fichas: HBoxContainer
	fichas = Estilo.fichas(valores, rotulos, func(v: int) -> void:
		if v > 0:
			spin.set_value_no_signal(v)
		ao_mudar.call(v))
	Estilo.marcar_ficha(fichas, inicial)
	spin.value_changed.connect(func(v: float) -> void:
		Estilo.marcar_ficha(fichas, int(v))
		ao_mudar.call(int(v)))
	vb.add_child(fichas)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.add_child(Estilo.rotulo("Personalizado", 16, Estilo.F_MEDIA, Estilo.SUAVE))
	hb.add_child(spin)
	vb.add_child(hb)
	return vb


func _painel_batalha() -> PanelContainer:
	var p := Estilo.painel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	_cabecalho(vb, "Batalha livre", "Você monta os dois exércitos. Contrate tropas com as moedas de cada lado, posicione no campo e aperte Lutar. Durante a batalha, aperte F para assumir um soldado em primeira pessoa.")
	vb.add_child(Estilo.secao("Moedas por exército"))
	vb.add_child(_seletor_moedas(Jogo.moedas, func(v: int) -> void: Jogo.moedas = v, true))
	var e := Control.new()
	e.custom_minimum_size = Vector2(0, 16)
	vb.add_child(e)
	var b := Estilo.botao("MONTAR EXÉRCITOS", true, 20)
	b.pressed.connect(func() -> void:
		Jogo.modo = "sandbox"
		Jogo.semente = randi_range(1, 999_999)
		Jogo.ultimo_exercito = []
		Jogo.salvar_config()
		Jogo.trocar_cena(Jogo.CENA_BATALHA))
	vb.add_child(b)
	return p


# --- Rede ----------------------------------------------------------------------------

func _painel_rede_criar() -> PanelContainer:
	_painel_rede = Estilo.painel()
	_atualizar_painel_rede()
	return _painel_rede


func _atualizar_painel_rede() -> void:
	if _painel_rede == null or not is_instance_valid(_painel_rede):
		return
	# não reconstruir enquanto o jogador digita
	var foco := get_viewport().gui_get_focus_owner()
	if foco is LineEdit and _painel_rede.is_ancestor_of(foco) and _rede_estado == "inicio":
		_atualizar_lista_salas()
		return
	for filho in _painel_rede.get_children():
		filho.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_painel_rede.add_child(vb)
	match _rede_estado:
		"inicio": _rede_inicio(vb)
		"conectando": _rede_conectando(vb)
		"sala": _rede_sala(vb)


func _rede_inicio(vb: VBoxContainer) -> void:
	Rede.escutar_salas(true)
	_cabecalho(vb, "Batalha em rede", "PvP na rede local (2 a 4 comandantes). Quem cria a sala define quantas moedas cada um terá para contratar o exército.")
	var hb_nome := HBoxContainer.new()
	hb_nome.add_theme_constant_override("separation", 12)
	hb_nome.add_child(Estilo.rotulo("Seu nome", 16, Estilo.F_MEDIA, Estilo.SUAVE))
	var nome := LineEdit.new()
	nome.text = Jogo.nome_jogador
	nome.max_length = 20
	nome.custom_minimum_size = Vector2(300, 0)
	nome.text_changed.connect(func(t: String) -> void: Jogo.nome_jogador = t.strip_edges() if t.strip_edges() != "" else "Comandante")
	hb_nome.add_child(nome)
	vb.add_child(hb_nome)

	vb.add_child(Estilo.secao("Criar sala"))
	vb.add_child(_seletor_moedas(Jogo.moedas, func(v: int) -> void: Jogo.moedas = v, false))
	var criar := Estilo.botao("CRIAR SALA", true)
	criar.pressed.connect(func() -> void:
		Jogo.salvar_config()
		var erro := Rede.hospedar(Jogo.nome_jogador, Jogo.moedas)
		if erro != "":
			_aviso(erro)
			return
		_rede_estado = "sala"
		_atualizar_painel_rede())
	vb.add_child(criar)

	vb.add_child(Estilo.secao("Salas na rede local"))
	var lista := VBoxContainer.new()
	lista.name = "ListaSalas"
	lista.add_theme_constant_override("separation", 6)
	vb.add_child(lista)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var ip := LineEdit.new()
	ip.placeholder_text = "IP do anfitrião (ex.: 192.168.0.10)"
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ip)
	var entrar := Estilo.botao("ENTRAR")
	entrar.custom_minimum_size = Vector2(150, 48)
	entrar.pressed.connect(func() -> void: _entrar(ip.text))
	ip.text_submitted.connect(func(t: String) -> void: _entrar(t))
	hb.add_child(entrar)
	vb.add_child(hb)
	_atualizar_lista_salas()


func _atualizar_lista_salas() -> void:
	if _painel_rede == null:
		return
	var lista: VBoxContainer = _painel_rede.find_child("ListaSalas", true, false)
	if lista == null:
		return
	for f in lista.get_children():
		f.queue_free()
	if Rede.partidas.is_empty():
		lista.add_child(Estilo.rotulo("Procurando salas na rede…", 16, Estilo.F_ITALICO, Estilo.SUAVE))
		return
	for ip: String in Rede.partidas:
		var d: Dictionary = Rede.partidas[ip]
		var b := Estilo.botao("%s   ·   %d/%d   ·   %s moedas" % [d.get("nome", "?"), d.get("jogadores", 0), d.get("max", 4), str(d.get("moedas", "?"))])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: _entrar(ip))
		lista.add_child(b)


func _entrar(ip: String) -> void:
	if ip.strip_edges() == "":
		_aviso("Digite o IP do anfitrião ou escolha uma sala da lista.")
		return
	Jogo.salvar_config()
	var erro := Rede.entrar(ip, Jogo.nome_jogador)
	if erro != "":
		_aviso(erro)
		return
	_rede_estado = "conectando"
	set_meta("ip", ip)
	_atualizar_painel_rede()


func _rede_conectando(vb: VBoxContainer) -> void:
	_cabecalho(vb, "Conectando…", "Entrando na sala de %s." % str(get_meta("ip", "?")))
	var cancelar := Estilo.botao("CANCELAR")
	cancelar.pressed.connect(func() -> void:
		Rede.sair()
		_rede_estado = "inicio"
		_atualizar_painel_rede())
	vb.add_child(cancelar)


func _rede_sala(vb: VBoxContainer) -> void:
	Rede.escutar_salas(false)
	var anfitriao: Dictionary = Rede.jogadores.get(1, {"nome": "?"})
	_cabecalho(vb, "Sala de %s" % anfitriao["nome"], "Cada comandante contrata o próprio exército com as moedas abaixo e posiciona as tropas na sua metade do campo, sem ver o adversário.")
	if Rede.eh_anfitriao():
		var ips := Rede.ips_locais()
		vb.add_child(Estilo.rotulo("Seu IP: %s   ·   porta %d" % [", ".join(ips) if not ips.is_empty() else "?", Rede.PORTA], 16, Estilo.F_MEDIA, Estilo.OURO_CLARO))
	vb.add_child(Estilo.secao("Comandantes (%d/%d)" % [Rede.jogadores.size(), Rede.MAX_JOGADORES]))
	var peers := Rede.jogadores.keys()
	peers.sort()
	for peer: int in peers:
		var j: Dictionary = Rede.jogadores[peer]
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 14)
		var chip := ColorRect.new()
		chip.color = Times.cor(j["time"])
		chip.custom_minimum_size = Vector2(6, 34)
		linha.add_child(chip)
		var n := Estilo.rotulo(j["nome"] + ("  (você)" if peer == Rede.meu_id() else "") + ("  ★" if peer == 1 else ""), 20, Estilo.F_FORTE)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(n)
		linha.add_child(Estilo.rotulo(Times.NOMES_EXERCITO[j["time"]].to_upper(), 14, Estilo.F_FORTE, Times.clara(j["time"]), 3))
		if Rede.eh_anfitriao():
			var trocar := Estilo.botao("TROCAR", false, 13)
			trocar.custom_minimum_size = Vector2(100, 36)
			trocar.pressed.connect(func() -> void: Rede.trocar_time(peer))
			linha.add_child(trocar)
		vb.add_child(linha)
	vb.add_child(Estilo.secao("Moedas de cada comandante"))
	if Rede.eh_anfitriao():
		vb.add_child(_seletor_moedas(int(Rede.config["moedas"]), func(v: int) -> void:
			Jogo.moedas = v
			Rede.definir_moedas(v), false))
	else:
		vb.add_child(Estilo.rotulo("%d moedas" % int(Rede.config["moedas"]), 34, Estilo.F_TITULO, Estilo.OURO_CLARO))
	var e := Control.new()
	e.custom_minimum_size = Vector2(0, 8)
	vb.add_child(e)
	if Rede.eh_anfitriao():
		var comecar := Estilo.botao("COMEÇAR — CONTRATAR TROPAS", true, 19)
		comecar.disabled = not Rede.pode_comecar()
		comecar.pressed.connect(func() -> void: Rede.comecar())
		vb.add_child(comecar)
		if not Rede.pode_comecar():
			vb.add_child(Estilo.rotulo("Precisa de pelo menos um comandante em cada exército.", 15, Estilo.F_ITALICO, Estilo.SUAVE))
	else:
		vb.add_child(Estilo.rotulo("Aguardando o anfitrião começar…", 18, Estilo.F_ITALICO, Estilo.SUAVE))
	var sair := Estilo.botao("SAIR DA SALA")
	sair.pressed.connect(func() -> void:
		Rede.sair()
		_rede_estado = "inicio"
		_atualizar_painel_rede())
	vb.add_child(sair)


func _rede_caiu(motivo: String) -> void:
	_rede_estado = "inicio"
	_atualizar_painel_rede()
	_aviso(motivo)


func _rede_falhou(motivo: String) -> void:
	_rede_estado = "inicio"
	_atualizar_painel_rede()
	_aviso(motivo)


func _aviso(texto: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.25, 0.05, 0.04, 0.92), Color("#ff6a4a"), 1, 3, 16))
	var l := Estilo.rotulo(texto, 17, Estilo.F_MEDIA)
	p.add_child(l)
	p.position = Vector2(1150, 70)
	_ui.add_child(p)
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
	Som.ui("nao")


# --- Opções ---------------------------------------------------------------------------------

func _painel_opcoes() -> PanelContainer:
	var p := Estilo.painel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	_cabecalho(vb, "Opções", "As opções ficam salvas para as próximas partidas.")
	vb.add_child(Estilo.secao("Som"))
	for bus in [["Musica", "Música"], ["Efeitos", "Efeitos"], ["Ambiente", "Ambiente"]]:
		vb.add_child(_linha_slider(bus[1], Som.volumes[bus[0]], func(v: float) -> void: Som.definir_volume(bus[0], v)))
	vb.add_child(Estilo.secao("Vídeo e controles"))
	var cheia := CheckButton.new()
	cheia.text = "Tela cheia"
	cheia.button_pressed = Jogo.tela_cheia
	cheia.toggled.connect(func(v: bool) -> void:
		Jogo.tela_cheia = v
		Jogo.aplicar_video()
		Jogo.salvar_config())
	vb.add_child(cheia)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var l := Estilo.rotulo("Sombras", 16, Estilo.F_MEDIA, Estilo.SUAVE)
	l.custom_minimum_size = Vector2(200, 0)
	hb.add_child(l)
	var ob := OptionButton.new()
	for q in ["Baixa", "Média", "Alta"]:
		ob.add_item(q)
	ob.selected = Jogo.sombras
	ob.item_selected.connect(func(i: int) -> void:
		Jogo.sombras = i
		Jogo.aplicar_video()
		Jogo.salvar_config())
	hb.add_child(ob)
	vb.add_child(hb)
	vb.add_child(_linha_slider("Sensibilidade do mouse", Jogo.sensibilidade / 2.0, func(v: float) -> void:
		Jogo.sensibilidade = maxf(0.1, v * 2.0)
		Jogo.salvar_config()))
	return p


func _linha_slider(texto: String, valor: float, ao_mudar: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var l := Estilo.rotulo(texto, 16, Estilo.F_MEDIA, Estilo.SUAVE)
	l.custom_minimum_size = Vector2(230, 0)
	hb.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = valor
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(ao_mudar)
	hb.add_child(s)
	return hb
