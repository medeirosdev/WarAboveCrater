class_name HudBatalha
extends Control
## HUD da batalha: barra de forças, tempo, mortes recentes, mira e vida em
## primeira pessoa, avisos e o painel de resultado.

signal botao(id: String)

var _barra_azul: ColorRect
var _barra_verm: ColorRect
var _vivos: Array[Label] = []
var _tempo: Label
var _feed: VBoxContainer
var _mira: Control
var _fp: Control
var _fp_nome: Label
var _fp_vida: ColorRect
var _fp_vida_txt: Label
var _fp_recarga: ColorRect
var _aviso: Label
var _dica: Label
var _velocidade: Label
var _resultado: Control
var _largura_barra := 720.0


func construir() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Estilo.tema()
	# barra de forças
	var topo := Control.new()
	topo.position = Vector2(960 - _largura_barra * 0.5, 34)
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(topo)
	var fundo := Panel.new()
	fundo.add_theme_stylebox_override("panel", Estilo.caixa(Color(0, 0, 0, 0.55), Color(1, 1, 1, 0.15), 1, 2))
	fundo.size = Vector2(_largura_barra, 14)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(fundo)
	_barra_azul = ColorRect.new()
	_barra_azul.color = Times.cor(0)
	_barra_azul.position = Vector2(1, 1)
	_barra_azul.size = Vector2(_largura_barra * 0.5, 12)
	topo.add_child(_barra_azul)
	_barra_verm = ColorRect.new()
	_barra_verm.color = Times.cor(1)
	_barra_verm.size = Vector2(_largura_barra * 0.5, 12)
	_barra_verm.position = Vector2(_largura_barra * 0.5, 1)
	topo.add_child(_barra_verm)
	var meio := ColorRect.new()
	meio.color = Color(1, 1, 1, 0.8)
	meio.position = Vector2(_largura_barra * 0.5 - 1, -4)
	meio.size = Vector2(2, 22)
	topo.add_child(meio)
	for time in 2:
		var l := Estilo.rotulo("0", 30, Estilo.F_TITULO, Times.clara(time))
		Estilo.sombra(l, 8)
		l.position = Vector2(-90 if time == 0 else _largura_barra + 18, -14)
		l.size = Vector2(72, 40)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if time == 0 else HORIZONTAL_ALIGNMENT_LEFT
		topo.add_child(l)
		_vivos.append(l)
	_tempo = Estilo.rotulo("0:00", 18, Estilo.F_FORTE, Color(1, 1, 1, 0.8), 2)
	_tempo.position = Vector2(_largura_barra * 0.5 - 60, 20)
	_tempo.size = Vector2(120, 24)
	_tempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	topo.add_child(_tempo)
	_velocidade = Estilo.rotulo("", 16, Estilo.F_FORTE, Estilo.OURO_CLARO, 2)
	_velocidade.position = Vector2(_largura_barra * 0.5 - 60, 44)
	_velocidade.size = Vector2(120, 24)
	_velocidade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	topo.add_child(_velocidade)

	# mortes recentes
	_feed = VBoxContainer.new()
	_feed.position = Vector2(1920 - 520, 90)
	_feed.size = Vector2(480, 400)
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	_feed.add_theme_constant_override("separation", 4)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed)

	# primeira pessoa
	_mira = Control.new()
	_mira.position = Vector2(960, 540)
	_mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mira)
	for r in [Rect2(-12, -1, 8, 2), Rect2(4, -1, 8, 2), Rect2(-1, -12, 2, 8), Rect2(-1, 4, 2, 8), Rect2(-1, -1, 2, 2)]:
		var c := ColorRect.new()
		c.color = Color(1, 1, 1, 0.85)
		c.position = r.position
		c.size = r.size
		_mira.add_child(c)
	_fp = Control.new()
	_fp.position = Vector2(60, 1080 - 150)
	_fp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fp)
	_fp_nome = Estilo.rotulo("", 30, Estilo.F_TITULO, Color.WHITE)
	Estilo.sombra(_fp_nome, 8)
	_fp.add_child(_fp_nome)
	var vfundo := ColorRect.new()
	vfundo.color = Color(0, 0, 0, 0.5)
	vfundo.position = Vector2(0, 50)
	vfundo.size = Vector2(380, 16)
	_fp.add_child(vfundo)
	_fp_vida = ColorRect.new()
	_fp_vida.color = Color("#e5484d")
	_fp_vida.position = Vector2(2, 52)
	_fp_vida.size = Vector2(376, 12)
	_fp.add_child(_fp_vida)
	_fp_vida_txt = Estilo.rotulo("", 14, Estilo.F_FORTE, Color.WHITE)
	_fp_vida_txt.position = Vector2(390, 47)
	_fp.add_child(_fp_vida_txt)
	_fp_recarga = ColorRect.new()
	_fp_recarga.color = Estilo.OURO_CLARO
	_fp_recarga.position = Vector2(0, 72)
	_fp_recarga.size = Vector2(380, 4)
	_fp.add_child(_fp_recarga)
	var fp_dica := Estilo.rotulo("WASD andar  ·  Mouse mirar  ·  Clique atacar  ·  F / Esc sair do soldado", 14, Estilo.F_MEDIA, Color(1, 1, 1, 0.5))
	fp_dica.position = Vector2(0, 86)
	_fp.add_child(fp_dica)
	modo_fp(false)

	_aviso = Estilo.rotulo("", 30, Estilo.F_TITULO, Estilo.OURO_CLARO)
	Estilo.sombra(_aviso, 10)
	_aviso.position = Vector2(0, 160)
	_aviso.size = Vector2(1920, 50)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.modulate.a = 0.0
	add_child(_aviso)
	_dica = Estilo.rotulo("", 15, Estilo.F_MEDIA, Color(1, 1, 1, 0.5))
	_dica.position = Vector2(0, 1080 - 34)
	_dica.size = Vector2(1920, 24)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_dica)


func definir_dica(t: String) -> void:
	_dica.text = t


func modo_fp(ligado: bool) -> void:
	_mira.visible = ligado
	_fp.visible = ligado
	if _dica:
		_dica.visible = not ligado


func atualizar(sim: BatalhaSim, valor_inicial: Array, velocidade: String) -> void:
	var v0 := maxf(1.0, sim.valor_vivo(0))
	var v1 := maxf(1.0, sim.valor_vivo(1))
	var k := v0 / (v0 + v1)
	_barra_azul.size.x = lerpf(_barra_azul.size.x, (_largura_barra - 2) * k, 0.15)
	_barra_verm.position.x = 1 + _barra_azul.size.x
	_barra_verm.size.x = _largura_barra - 2 - _barra_azul.size.x
	_vivos[0].text = str(sim.vivos(0))
	_vivos[1].text = str(sim.vivos(1))
	var s := sim.tick / BatalhaSim.TICKS
	_tempo.text = "%d:%02d" % [s / 60, s % 60]
	_velocidade.text = velocidade


func atualizar_fp(u: BatalhaSim.Unidade) -> void:
	if u == null:
		return
	_fp_nome.text = u.f["titulo"]
	_fp_nome.add_theme_color_override("font_color", Times.clara(u.time))
	var k := clampf(float(u.vida) / u.vida_max, 0.0, 1.0)
	_fp_vida.size.x = 376.0 * k
	_fp_vida_txt.text = "%d / %d" % [maxi(0, u.vida), u.vida_max]
	var rec := 1.0 - float(u.recarga) / float(u.f["recarga"])
	_fp_recarga.size.x = 380.0 * clampf(rec, 0.0, 1.0)
	_fp_recarga.color = Estilo.OURO_CLARO if rec >= 1.0 else Color(1, 1, 1, 0.35)


func abate(sim: BatalhaSim, fonte: int, alvo: int) -> void:
	var a := sim.unidades[fonte]
	var b := sim.unidades[alvo]
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var na := Estilo.rotulo(a.f["titulo"] + (" ★" if a.dono != 0 else ""), 16, Estilo.F_FORTE, Times.clara(a.time))
	var x := Estilo.rotulo("✕", 16, Estilo.F_FORTE, Color(1, 1, 1, 0.6))
	var nb := Estilo.rotulo(b.f["titulo"], 16, Estilo.F_FORTE, Times.clara(b.time))
	for l in [na, x, nb]:
		Estilo.sombra(l, 6)
		hb.add_child(l)
	_feed.add_child(hb)
	_feed.move_child(hb, 0)
	while _feed.get_child_count() > 7:
		_feed.get_child(_feed.get_child_count() - 1).queue_free()
		_feed.remove_child(_feed.get_child(_feed.get_child_count() - 1))
	var tw := hb.create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(hb, "modulate:a", 0.0, 0.6)
	tw.tween_callback(hb.queue_free)


func avisar(texto: String, cor := Estilo.OURO_CLARO, duracao := 2.5) -> void:
	_aviso.text = texto
	_aviso.add_theme_color_override("font_color", cor)
	var tw := create_tween()
	tw.tween_property(_aviso, "modulate:a", 1.0, 0.2)
	tw.tween_interval(duracao)
	tw.tween_property(_aviso, "modulate:a", 0.0, 0.5)


## Painel de resultado. linhas_botoes: Array de [id, texto, primario].
func mostrar_resultado(titulo: String, cor: Color, subtitulo: String, sim: BatalhaSim, botoes: Array) -> void:
	modo_fp(false)
	if _resultado:
		_resultado.queue_free()
	var escuro := ColorRect.new()
	escuro.color = Color(0, 0, 0, 0.0)
	add_child(escuro)
	escuro.position = Vector2.ZERO
	escuro.size = Vector2(1920, 1080)
	_resultado = escuro
	create_tween().tween_property(escuro, "color:a", 0.55, 0.6)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	escuro.add_child(vb)
	vb.position = Vector2.ZERO
	vb.size = Vector2(1920, 1080)
	var t := Estilo.rotulo(titulo, 120, Estilo.F_TITULO, cor, 8)
	Estilo.sombra(t, 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var cc := CenterContainer.new()
	cc.add_child(Estilo.ornamento(520))
	vb.add_child(cc)
	var st := Estilo.rotulo(subtitulo, 26, Estilo.F_ITALICO, Color("#c3cad6"))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(st)
	var e := Control.new()
	e.custom_minimum_size = Vector2(0, 20)
	vb.add_child(e)
	# tabela
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 60)
	grade.add_theme_constant_override("v_separation", 8)
	var cg := CenterContainer.new()
	cg.add_child(grade)
	vb.add_child(cg)
	var stats := [_stats(sim, 0), _stats(sim, 1)]
	var linhas := [["", Times.NOMES_EXERCITO[0].to_upper(), Times.NOMES_EXERCITO[1].to_upper()],
		["Tropas contratadas", str(stats[0]["total"]), str(stats[1]["total"])],
		["Sobreviventes", str(stats[0]["vivos"]), str(stats[1]["vivos"])],
		["Abates", str(stats[0]["abates"]), str(stats[1]["abates"])],
		["Dano causado", str(sim.dano_time[0]), str(sim.dano_time[1])],
		["Moedas investidas", "◆ %d" % stats[0]["custo"], "◆ %d" % stats[1]["custo"]]]
	for i in linhas.size():
		for c in 3:
			var cor_txt := Estilo.SUAVE if c == 0 else (Times.clara(c - 1) if i == 0 else Estilo.TEXTO)
			var l := Estilo.rotulo(linhas[i][c], 18 if i > 0 else 15, Estilo.F_FORTE if c > 0 else Estilo.F_MEDIA, cor_txt, 3 if i == 0 else 0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if c == 0 else HORIZONTAL_ALIGNMENT_CENTER
			l.custom_minimum_size = Vector2(240 if c == 0 else 200, 0)
			grade.add_child(l)
	var mvp := sim.destaque()
	if mvp:
		var e2 := Control.new()
		e2.custom_minimum_size = Vector2(0, 14)
		vb.add_child(e2)
		var m := Estilo.rotulo("DESTAQUE DA BATALHA:  %s (%s)  ·  %d abates  ·  %d de dano" % [mvp.f["titulo"].to_upper(), Times.nome(mvp.time), mvp.abates, mvp.dano_causado], 16, Estilo.F_FORTE, Estilo.OURO_CLARO, 2)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(m)
	var e3 := Control.new()
	e3.custom_minimum_size = Vector2(0, 26)
	vb.add_child(e3)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	for b: Array in botoes:
		if b[0] == "texto":
			hb.add_child(Estilo.rotulo(b[1], 18, Estilo.F_ITALICO, Estilo.SUAVE))
			continue
		var bt := Estilo.botao(b[1], b[2], 18)
		bt.custom_minimum_size = Vector2(240, 56)
		var id: String = b[0]
		bt.pressed.connect(func() -> void: botao.emit(id))
		hb.add_child(bt)
	vb.add_child(hb)
	vb.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(vb, "modulate:a", 1.0, 0.8)


func _stats(sim: BatalhaSim, time: int) -> Dictionary:
	var d := {"total": 0, "vivos": 0, "abates": 0, "custo": 0}
	for u in sim.unidades:
		if u.time != time:
			continue
		d["total"] += 1
		d["custo"] += int(u.f["custo"])
		d["abates"] += u.abates
		if u.viva:
			d["vivos"] += 1
	return d
