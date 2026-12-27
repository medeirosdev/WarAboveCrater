class_name PainelPreparacao
extends Control
## Interface da preparação: cartas das unidades (contratar com moedas),
## moedas restantes, formação, e os botões Limpar / Trocar exército / Pronto.

signal tipo_escolhido(tipo: String)
signal formacao_escolhida(n: int)
signal limpar
signal trocar_time
signal espelhar
signal pronto
signal sair

const FORMACOES := [1, 5, 10, 20]

var tipo_atual := "explorador"
var formacao := 1
var _cartas: Dictionary = {}       # tipo -> Button
var _retratos: Dictionary = {}     # tipo -> TextureRect
var _moedas: Label
var _moedas_sub: Label
var _contagem: Label
var _time_rot: Label
var _botao_pronto: Button
var _botao_time: Button
var _botao_espelhar: Button
var _status: VBoxContainer
var _fichas_form: HBoxContainer
var _dica: Label
var _ficha_info: Label


func construir(sandbox: bool) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Estilo.tema()

	# faixa de baixo com as cartas
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.01, 0.015, 0.03, 0.92)])
	var tg := GradientTexture2D.new()
	tg.gradient = g
	tg.fill_to = Vector2(0, 1)
	tg.width = 4
	tg.height = 128
	var fundo := TextureRect.new()
	fundo.texture = tg
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	fundo.offset_top = -330
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)

	var cartas := HBoxContainer.new()
	cartas.add_theme_constant_override("separation", 10)
	cartas.alignment = BoxContainer.ALIGNMENT_CENTER
	cartas.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cartas.position = Vector2(960 - 760, 1080 - 232)
	cartas.size = Vector2(1520, 200)
	add_child(cartas)
	for i in TiposUnidade.ORDEM.size():
		var tipo: String = TiposUnidade.ORDEM[i]
		cartas.add_child(_carta(tipo, i))

	_ficha_info = Estilo.rotulo("", 16, Estilo.F_MEDIA, Color("#d5dbe5"))
	Estilo.sombra(_ficha_info, 6)
	_ficha_info.position = Vector2(200, 1080 - 268)
	_ficha_info.size = Vector2(1520, 24)
	_ficha_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_ficha_info)

	# topo: faixa escura para leitura das moedas e dos botões
	var g2 := Gradient.new()
	g2.colors = PackedColorArray([Color(0.01, 0.015, 0.03, 0.8), Color(0, 0, 0, 0)])
	var tg2 := GradientTexture2D.new()
	tg2.gradient = g2
	tg2.fill_to = Vector2(0, 1)
	tg2.width = 4
	tg2.height = 128
	var faixa := TextureRect.new()
	faixa.texture = tg2
	faixa.stretch_mode = TextureRect.STRETCH_SCALE
	faixa.position = Vector2.ZERO
	faixa.size = Vector2(1920, 300)
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(faixa)

	# topo: moedas
	var topo := VBoxContainer.new()
	topo.position = Vector2(60, 40)
	topo.add_theme_constant_override("separation", 0)
	add_child(topo)
	_time_rot = Estilo.rotulo("", 18, Estilo.F_FORTE, Color.WHITE, 5)
	topo.add_child(_time_rot)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	topo.add_child(hb)
	var moeda := Estilo.rotulo("◆", 40, Estilo.F_FORTE, Estilo.OURO)
	hb.add_child(moeda)
	_moedas = Estilo.rotulo("0", 64, Estilo.F_TITULO, Estilo.OURO_CLARO)
	Estilo.sombra(_moedas, 10)
	hb.add_child(_moedas)
	_moedas_sub = Estilo.rotulo("", 18, Estilo.F_MEDIA, Color("#d5dbe5"))
	Estilo.sombra(_moedas_sub, 6)
	topo.add_child(_moedas_sub)
	_contagem = Estilo.rotulo("", 18, Estilo.F_MEDIA, Color("#d5dbe5"))
	Estilo.sombra(_contagem, 6)
	topo.add_child(_contagem)

	# direita: botões
	var dir := VBoxContainer.new()
	dir.position = Vector2(1920 - 370, 40)
	dir.size = Vector2(320, 0)
	dir.custom_minimum_size = Vector2(320, 0)
	dir.add_theme_constant_override("separation", 10)
	add_child(dir)
	_botao_pronto = Estilo.botao("LUTAR!" if sandbox else "PRONTO", true, 22)
	_botao_pronto.custom_minimum_size = Vector2(320, 64)
	_botao_pronto.pressed.connect(func() -> void: pronto.emit())
	dir.add_child(_botao_pronto)
	if sandbox:
		_botao_time = Estilo.botao("TROCAR LADO  [TAB]")
		_botao_time.pressed.connect(func() -> void: trocar_time.emit())
		dir.add_child(_botao_time)
		_botao_espelhar = Estilo.botao("ESPELHAR EXÉRCITO")
		_botao_espelhar.pressed.connect(func() -> void: espelhar.emit())
		dir.add_child(_botao_espelhar)
	var lim := Estilo.botao("LIMPAR")
	lim.pressed.connect(func() -> void: limpar.emit())
	dir.add_child(lim)
	var s := Estilo.botao("MENU")
	s.pressed.connect(func() -> void: sair.emit())
	dir.add_child(s)
	_status = VBoxContainer.new()
	_status.add_theme_constant_override("separation", 4)
	dir.add_child(_status)

	# formação
	var form := HBoxContainer.new()
	form.add_theme_constant_override("separation", 10)
	form.position = Vector2(60, 1080 - 300)
	add_child(form)
	form.add_child(Estilo.rotulo("FORMAÇÃO [G]", 14, Estilo.F_FORTE, Estilo.OURO, 3))
	_fichas_form = Estilo.fichas(FORMACOES, ["1", "5", "10", "20"], func(n: int) -> void:
		formacao = n
		formacao_escolhida.emit(n))
	form.add_child(_fichas_form)
	Estilo.marcar_ficha(_fichas_form, 1)

	_dica = Estilo.rotulo("Clique: contratar   ·   Arraste: pincel   ·   Botão direito: dispensar   ·   1-9, 0, -: unidade   ·   WASD / Q E / roda: câmera", 15, Estilo.F_MEDIA, Color(1, 1, 1, 0.45))
	_dica.position = Vector2(0, 1080 - 30)
	_dica.size = Vector2(1920, 24)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_dica)
	escolher(tipo_atual)


func _carta(tipo: String, i: int) -> Button:
	var f := TiposUnidade.ficha(tipo)
	var b := Button.new()
	b.custom_minimum_size = Vector2(128, 196)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", Estilo.caixa(Color(0.06, 0.07, 0.1, 0.85), Color(1, 1, 1, 0.12), 1, 4))
	b.add_theme_stylebox_override("hover", Estilo.caixa(Color(0.1, 0.1, 0.13, 0.92), Estilo.OURO, 1, 4))
	b.add_theme_stylebox_override("pressed", Estilo.caixa(Color(0.18, 0.14, 0.06, 0.95), Estilo.OURO_CLARO, 2, 4))
	b.add_theme_stylebox_override("hover_pressed", Estilo.caixa(Color(0.2, 0.16, 0.07, 0.95), Estilo.OURO_CLARO, 2, 4))
	b.add_theme_stylebox_override("disabled", Estilo.caixa(Color(0.04, 0.04, 0.05, 0.8), Color(1, 1, 1, 0.05), 1, 4))
	var ret := TextureRect.new()
	ret.position = Vector2(6, 6)
	ret.size = Vector2(116, 116)
	ret.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ret.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ret)
	_retratos[tipo] = ret
	var tecla := Estilo.rotulo(str((i + 1) % 10) if i < 10 else "-", 13, Estilo.F_FORTE, Color(1, 1, 1, 0.4))
	tecla.position = Vector2(8, 4)
	b.add_child(tecla)
	var nome := Estilo.rotulo(f["titulo"], 13, Estilo.F_FORTE, Estilo.TEXTO)
	nome.position = Vector2(4, 122)
	nome.size = Vector2(120, 36)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(nome)
	var custo := Estilo.rotulo("◆ %d" % f["custo"], 18, Estilo.F_FORTE, Estilo.OURO_CLARO)
	custo.position = Vector2(4, 162)
	custo.size = Vector2(120, 26)
	custo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(custo)
	b.pressed.connect(func() -> void:
		Som.ui("mover")
		escolher(tipo))
	b.mouse_entered.connect(func() -> void: _mostrar_ficha(tipo))
	b.mouse_exited.connect(func() -> void: _mostrar_ficha(tipo_atual))
	_cartas[tipo] = b
	return b


func definir_retrato(tipo: String, tex: Texture2D) -> void:
	if _retratos.has(tipo):
		_retratos[tipo].texture = tex
		_retratos[tipo].modulate.a = 0.0
		create_tween().tween_property(_retratos[tipo], "modulate:a", 1.0, 0.3)


func escolher(tipo: String) -> void:
	tipo_atual = tipo
	for t in _cartas:
		(_cartas[t] as Button).set_pressed_no_signal(t == tipo)
	_mostrar_ficha(tipo)
	tipo_escolhido.emit(tipo)


func ciclar_formacao() -> void:
	var i := FORMACOES.find(formacao)
	formacao = FORMACOES[(i + 1) % FORMACOES.size()]
	Estilo.marcar_ficha(_fichas_form, formacao)
	formacao_escolhida.emit(formacao)


func _mostrar_ficha(tipo: String) -> void:
	var f := TiposUnidade.ficha(tipo)
	var alcance := "distância %d m" % (int(f["alcance"]) / 1000) if f["proj"] > 0 else "corpo a corpo"
	_ficha_info.text = "%s — %s   ·   Vida %d   ·   Dano %d%s   ·   Armadura %d   ·   %s   ·   Velocidade %.1f m/s" % [
		f["titulo"], f["papel"], f["vida"], f["dano"], " (área)" if f["area"] > 0 else "", f["armadura"], alcance, f["vel"] / 50.0]


## restante < 0 = ilimitado
func atualizar(time: int, restante: int, total: int, unidades: int, valor: int) -> void:
	_time_rot.text = Times.NOMES_EXERCITO[time].to_upper()
	_time_rot.add_theme_color_override("font_color", Times.clara(time))
	if restante < 0:
		_moedas.text = "∞"
		_moedas_sub.text = "moedas ilimitadas  ·  exército vale ◆ %d" % valor
	else:
		_moedas.text = str(restante)
		_moedas_sub.text = "de %d moedas" % total
	_contagem.text = "%d unidades contratadas" % unidades
	for t in _cartas:
		var b: Button = _cartas[t]
		b.disabled = restante >= 0 and TiposUnidade.custo(t) > restante
		b.modulate.a = 0.45 if b.disabled else 1.0


func definir_pronto(esta_pronto: bool, sandbox: bool) -> void:
	_botao_pronto.text = ("LUTAR!" if sandbox else ("CANCELAR" if esta_pronto else "PRONTO"))


func mostrar_status(linhas: Array) -> void:
	for f in _status.get_children():
		f.queue_free()
	for l: Array in linhas:
		var r := Estilo.rotulo(l[0], 16, Estilo.F_MEDIA, l[1])
		_status.add_child(r)
