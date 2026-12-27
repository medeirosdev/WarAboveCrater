extends Node3D
## Cena da batalha: PREPARAÇÃO (contratar e posicionar tropas com moedas),
## BATALHA (simulação em lockstep, câmera livre, F assume um soldado em
## primeira pessoa) e FIM (resultado, estatísticas, revanche).
## Vale para o sandbox (local) e para o PvP em rede.
##
## Testes automáticos (depois de "--"):
##   --auto=sandbox [--captura=prefixo]   monta, luta, assume um soldado e captura telas
##   --auto=pvp                           (com o menu em --pvp=host / --pvp=entrar)

enum Fase { PREPARACAO, BATALHA, FIM }

const VELOCIDADES := [0.25, 0.5, 1.0, 2.0, 4.0]
const MM := 0.001

var fase := Fase.PREPARACAO
var rede := false
var _cenario: Cenario
var _cam: CameraLivre
var _visual: VisualBatalha
var _laco: Lockstep
var _sim: BatalhaSim
var _prep: PainelPreparacao
var _hud: HudBatalha
var _icones: IconesUnidades
var _pausa: Control

# preparação
var _time_edit := 0
var _tropas: Array = []          # Dictionary: tipo, x, z, time, rig, anel
var _zonas: Array = []
var _cursor: MeshInstance3D
var _pronto := false
var _pincel := false
var _apagando := false
var _ultimo_pincel := Vector3(INF, 0, INF)

# batalha
var _local := 1
var _meu_time := 0
var _heroi := -1
var _fp_yaw := 0.0
var _fp_pitch := 0.0
var _fp_altura := 1.4
var _atk := false
var _soltar := false
var _possuir := -1
var _vel_idx := 2
var _intensidade := 0.0
var _acabou_por_saida := false

# testes
var _auto := ""
var _captura := ""
var _t := 0.0
var _t_fase := 0.0
var _capturas_feitas: Dictionary = {}
var _dessincronias := 0


func _ready() -> void:
	_auto = Jogo.arg("auto")
	_captura = Jogo.arg("captura")
	rede = Jogo.modo == "rede" and Rede.ativo
	_local = Rede.meu_id() if rede else 1
	_meu_time = Rede.meu_time() if rede else 0
	_time_edit = _meu_time

	_cenario = Cenario.new()
	add_child(_cenario)
	_cenario.construir(7 + (Jogo.semente % 5))
	_cam = CameraLivre.new()
	_cam.fov = 50.0
	_cam.far = 500.0
	add_child(_cam)
	_cenario.seguir(_cam)
	var lado := -1.0 if _meu_time == 0 else 1.0
	_cam.posicionar(Vector3(0, 0, 14.0 * lado), PI if _meu_time == 0 else 0.0, 0.9, 46.0)
	_cam.girar_com_direito = false

	_visual = VisualBatalha.new()
	add_child(_visual)
	_visual.possuido.connect(_ao_possuir)
	_visual.solto.connect(func(peer: int, id: int) -> void:
		if peer == _local:
			_sair_fp(id, false))
	_visual.heroi_caiu.connect(func(peer: int, id: int) -> void:
		if peer == _local:
			_sair_fp(id, true))
	_visual.abate.connect(func(f: int, a: int) -> void:
		_hud.abate(_sim, f, a)
		_intensidade = minf(1.0, _intensidade + 0.08))
	_visual.tremor.connect(func(pos: Vector3, forca: float) -> void:
		var d := pos.distance_to(_cam.global_position)
		_cam.tremer(forca * clampf(1.0 - d / 60.0, 0.0, 1.0)))
	_visual.fim.connect(_ao_fim)

	_laco = Lockstep.new()
	add_child(_laco)
	_laco.tick_feito.connect(func(ev: Array) -> void: _visual.processar(ev))
	_laco.dessincronia.connect(func(t: int) -> void:
		_dessincronias += 1
		_hud.avisar("Dessincronia detectada no tick %d" % t, Color("#ff6a4a"), 4.0))
	_laco.esperando_mudou.connect(func(esp: bool) -> void:
		if esp and fase == Fase.BATALHA:
			_hud.avisar("Aguardando os outros comandantes…", Estilo.SUAVE, 1.0))

	var camada := CanvasLayer.new()
	add_child(camada)
	var vinheta := ColorRect.new()
	vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
	vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/vinheta.gdshader")
	mat.set_shader_parameter("forca", 0.35)
	vinheta.material = mat
	camada.add_child(vinheta)
	_prep = PainelPreparacao.new()
	camada.add_child(_prep)
	_prep.construir(not rede)
	_prep.pronto.connect(_apertar_pronto)
	_prep.limpar.connect(_limpar)
	_prep.trocar_time.connect(_trocar_time_edit)
	_prep.espelhar.connect(_espelhar)
	_prep.sair.connect(_ir_menu)
	_hud = HudBatalha.new()
	camada.add_child(_hud)
	_hud.construir()
	_hud.visible = false
	_hud.botao.connect(_botao_resultado)

	_icones = IconesUnidades.new()
	add_child(_icones)
	_icones.pronto.connect(func(tipo: String, tex: Texture2D) -> void: _prep.definir_retrato(tipo, tex))
	_icones.gerar(TiposUnidade.ORDEM)

	_criar_zonas()
	_criar_cursor()
	_restaurar_exercito()
	_atualizar_prep_ui()

	if rede:
		Rede.batalha_iniciada.connect(_comecar_batalha)
		Rede.lobby_mudou.connect(_atualizar_status)
		Rede.jogador_saiu.connect(_jogador_saiu)
		Rede.saiu.connect(func(motivo: String) -> void:
			_hud.visible = true
			_hud.avisar(motivo, Color("#ff6a4a"), 3.0)
			get_tree().create_timer(2.5).timeout.connect(func() -> void: Jogo.trocar_cena(Jogo.CENA_MENU)))
		_atualizar_status()
	Som.musica(true)
	Som.combate(0.0)
	if _auto != "":
		get_tree().create_timer(1.0).timeout.connect(_auto_montar)


# --- Preparação ---------------------------------------------------------------------

func _total_moedas() -> int:
	if not rede and Jogo.moedas <= 0:
		return -1
	return Jogo.moedas


func _gasto(time: int) -> int:
	var g := 0
	for t: Dictionary in _tropas:
		if t["time"] == time:
			g += TiposUnidade.custo(t["tipo"])
	return g


func _restante(time: int) -> int:
	var total := _total_moedas()
	return -1 if total < 0 else total - _gasto(time)


func _criar_zonas() -> void:
	for time in 2:
		var r := Exercito.zona_m(time)
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = r.size
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/zona.gdshader")
		m.set_shader_parameter("cor", Times.cor(time))
		m.set_shader_parameter("tamanho", r.size)
		m.set_shader_parameter("oculta", 1.0 if rede and time != _meu_time else 0.0)
		q.material = m
		mi.mesh = q
		mi.position = Vector3(r.position.x + r.size.x * 0.5, 0.04, r.position.y + r.size.y * 0.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_zonas.append(mi)
		if rede and time != _meu_time:
			var l := Label3D.new()
			l.text = "TERRITÓRIO INIMIGO"
			l.font = Estilo.fonte(Estilo.F_TITULO, 6)
			l.font_size = 260
			l.pixel_size = 0.01
			l.modulate = Color(1, 1, 1, 0.35)
			l.rotation_degrees = Vector3(-90, 0 if _meu_time == 1 else 180, 0)
			l.position = Vector3(0, 0.1, r.position.y + r.size.y * 0.5)
			add_child(l)
			_zonas.append(l)


func _criar_cursor() -> void:
	_cursor = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	_cursor.mesh = q
	_cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cursor)


func _anel(time: int, raio_mm: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * raio_mm * MM * 2.3
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat2 := StandardMaterial3D.new()
	mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat2.albedo_texture = _textura_anel()
	mat2.albedo_color = Times.cor(time) * Color(1.4, 1.4, 1.4, 1.0)
	q.material = mat2
	return mi


static var _tex_anel: Texture2D


func _textura_anel() -> Texture2D:
	if _tex_anel:
		return _tex_anel
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.72, 0.8, 0.92, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_tex_anel = t
	return t


func _pode_por(tipo: String, x: int, z: int, time: int) -> bool:
	if not Exercito.na_zona(time, x, z):
		return false
	var r: int = TiposUnidade.ficha(tipo)["raio"]
	for t: Dictionary in _tropas:
		var r2: int = TiposUnidade.ficha(t["tipo"])["raio"]
		var dx: int = t["x"] - x
		var dz: int = t["z"] - z
		var minimo := (r + r2) * 85 / 100
		if dx * dx + dz * dz < minimo * minimo:
			return false
	return true


func _adicionar(tipo: String, x: int, z: int, time: int) -> bool:
	var rest := _restante(time)
	if rest >= 0 and TiposUnidade.custo(tipo) > rest:
		return false
	if not _pode_por(tipo, x, z, time):
		return false
	var rig := Modelos.soldado(tipo, time)
	add_child(rig)
	rig.position = Vector3(x * MM, 0, z * MM)
	rig.rotation.y = 0.0 if time == 0 else PI
	var anel := _anel(time, TiposUnidade.ficha(tipo)["raio"])
	add_child(anel)
	anel.position = rig.position + Vector3(0, 0.03, 0)
	_tropas.append({"tipo": tipo, "x": x, "z": z, "time": time, "rig": rig, "anel": anel})
	return true


func _pontos_formacao(n: int, centro: Vector3, tipo: String, time: int) -> Array:
	var r: int = TiposUnidade.ficha(tipo)["raio"]
	var s := r * 2 + 350
	var cols := mini(n, 5)
	var linhas := ceili(float(n) / cols)
	var cx := roundi(centro.x * 1000.0)
	var cz := roundi(centro.z * 1000.0)
	var tras := -1 if time == 0 else 1
	var pts: Array = []
	for i in n:
		var c := i % cols
		var l := i / cols
		pts.append(Vector2i(cx + int((c - (cols - 1) * 0.5) * s), cz + tras * int((l - (linhas - 1) * 0.5) * s)))
	return pts


func _colocar(ponto: Vector3) -> int:
	if _pronto:
		return 0
	var n := 0
	for p: Vector2i in _pontos_formacao(_prep.formacao, ponto, _prep.tipo_atual, _time_edit):
		if _adicionar(_prep.tipo_atual, p.x, p.y, _time_edit):
			n += 1
	if n > 0:
		Som.tocar("moeda", null, -6.0)
	_atualizar_prep_ui()
	return n


func _remover_perto(ponto: Vector3, raio: float) -> void:
	if _pronto:
		return
	for i in range(_tropas.size() - 1, -1, -1):
		var t: Dictionary = _tropas[i]
		if t["time"] != _time_edit:
			continue
		if Vector2(t["x"] * MM - ponto.x, t["z"] * MM - ponto.z).length() <= raio:
			_tirar(i)
			Som.tocar("item_pegar", null, -10.0)
	_atualizar_prep_ui()


func _tirar(i: int) -> void:
	var t: Dictionary = _tropas[i]
	(t["rig"] as Node).queue_free()
	(t["anel"] as Node).queue_free()
	_tropas.remove_at(i)


func _limpar() -> void:
	if _pronto:
		return
	for i in range(_tropas.size() - 1, -1, -1):
		if _tropas[i]["time"] == _time_edit:
			_tirar(i)
	_atualizar_prep_ui()


func _trocar_time_edit() -> void:
	if rede:
		return
	_time_edit = 1 - _time_edit
	var lado := -1.0 if _time_edit == 0 else 1.0
	_cam.posicionar(Vector3(0, 0, 14.0 * lado), PI if _time_edit == 0 else 0.0, 0.9, 46.0, false)
	_atualizar_prep_ui()


## Sandbox: copia o exército atual, espelhado, para o outro lado.
func _espelhar() -> void:
	if rede:
		return
	var outro := 1 - _time_edit
	for i in range(_tropas.size() - 1, -1, -1):
		if _tropas[i]["time"] == outro:
			_tirar(i)
	var copia: Array = []
	for t: Dictionary in _tropas:
		if t["time"] == _time_edit:
			copia.append([t["tipo"], -int(t["x"]), -int(t["z"])])
	for c: Array in copia:
		_adicionar(c[0], c[1], c[2], outro)
	_atualizar_prep_ui()
	_hud.visible = true
	_hud.avisar("Exército copiado para o lado %s" % Times.nome(outro).to_lower(), Times.clara(outro), 1.5)


func _restaurar_exercito() -> void:
	for e: Array in Jogo.ultimo_exercito:
		if rede and e[0] != _meu_time:
			continue
		_adicionar(e[1], e[2], e[3], e[0])


func _atualizar_prep_ui() -> void:
	var n := 0
	for t: Dictionary in _tropas:
		if t["time"] == _time_edit:
			n += 1
	_prep.atualizar(_time_edit, _restante(_time_edit), _total_moedas(), n, _gasto(_time_edit))
	_prep.definir_pronto(_pronto, not rede)


func _atualizar_status() -> void:
	if not rede or fase != Fase.PREPARACAO:
		return
	var linhas: Array = []
	var peers := Rede.jogadores.keys()
	peers.sort()
	for p: int in peers:
		var j: Dictionary = Rede.jogadores[p]
		var txt := "%s  —  %s" % [j["nome"], "PRONTO ✓" if j["pronto"] else "montando o exército…"]
		linhas.append([txt, Times.clara(j["time"]) if j["pronto"] else Estilo.SUAVE])
	_prep.mostrar_status(linhas)


func _apertar_pronto() -> void:
	if fase != Fase.PREPARACAO:
		return
	if not rede:
		var tem := [false, false]
		for t: Dictionary in _tropas:
			tem[t["time"]] = true
		if not (tem[0] and tem[1]):
			_hud.visible = true
			_hud.avisar("Os dois exércitos precisam de pelo menos uma tropa (TAB troca de lado).", Color("#ff8a6a"), 2.5)
			Som.ui("nao")
			return
		var lista: Array = []
		for time in 2:
			for t: Dictionary in _tropas:
				if t["time"] == time:
					lista.append([time, t["tipo"], t["x"], t["z"], 1])
		_comecar_batalha(lista, maxi(1, Jogo.semente), {1: _time_edit})
		return
	if not _pronto:
		var lista: Array = []
		for t: Dictionary in _tropas:
			if t["time"] == _meu_time:
				lista.append([t["tipo"], t["x"], t["z"]])
		if lista.is_empty():
			_hud.visible = true
			_hud.avisar("Contrate pelo menos uma tropa.", Color("#ff8a6a"), 2.0)
			Som.ui("nao")
			return
		_pronto = true
		Rede.enviar_exercito(lista)
	else:
		_pronto = false
		Rede.cancelar_pronto()
	_atualizar_prep_ui()


# --- Batalha ---------------------------------------------------------------------------

func _comecar_batalha(exercito: Array, semente: int, peers_times: Dictionary) -> void:
	if fase != Fase.PREPARACAO:
		return
	var guardar: Array = []
	for t: Dictionary in _tropas:
		guardar.append([t["time"], t["tipo"], t["x"], t["z"]])
	Jogo.ultimo_exercito = guardar
	for i in range(_tropas.size() - 1, -1, -1):
		_tirar(i)
	for z in _zonas:
		z.queue_free()
	_zonas.clear()
	_cursor.visible = false
	_prep.visible = false
	_hud.visible = true
	_sim = BatalhaSim.new()
	_sim.posse_livre = not rede
	_sim.iniciar(semente, exercito, peers_times)
	_visual.iniciar(_sim)
	_laco.fonte_comando = _comando_local
	_laco.iniciar(_sim, peers_times.keys(), _local, rede)
	fase = Fase.BATALHA
	_t_fase = 0.0
	_cam.girar_com_direito = true
	_cam.posicionar(Vector3(0, 0, 0), _cam.yaw, 0.7, 48.0, false)
	_hud.avisar("À BATALHA!", Estilo.OURO_CLARO, 1.6)
	Som.tocar("despertar", null, -2.0)
	_hud.definir_dica("F: assumir o soldado sob o cursor   ·   Clique: seguir   ·   WASD / Q E / roda / botão direito: câmera" +
		("" if rede else "   ·   - / +: velocidade   ·   P: pausa") + "   ·   Esc: menu")


func _comando_local() -> Array:
	var cmd: Array = [0, 0, 0, 0, 0]
	if _heroi >= 0:
		var lado := 0
		var frente := 0
		if _auto != "":
			frente = 1000
			_fp_yaw = _yaw_para_inimigo()
			if _sim.tick % 6 == 0:
				_atk = true
		else:
			if Input.is_key_pressed(KEY_W): frente += 1000
			if Input.is_key_pressed(KEY_S): frente -= 1000
			if Input.is_key_pressed(KEY_D): lado += 1000
			if Input.is_key_pressed(KEY_A): lado -= 1000
		cmd[0] = lado
		cmd[1] = frente
		cmd[2] = Fixo.de_rad(_fp_yaw + PI)
	if _atk:
		cmd[3] |= BatalhaSim.F_ATACAR
	if _soltar:
		cmd[3] |= BatalhaSim.F_SOLTAR
	if _possuir >= 0:
		cmd[4] = _possuir + 1
	_atk = false
	_soltar = false
	_possuir = -1
	return cmd


func _ao_possuir(peer: int, id: int) -> void:
	if peer != _local:
		return
	_heroi = id
	var r := _visual.rig(id)
	var u := _sim.unidades[id]
	_fp_altura = 1.45 * float(u.f["escala"])
	if r:
		var cab := r.no_parte("cabeca")
		if cab:
			_fp_altura = cab.global_position.y - r.global_position.y + 0.18 * float(u.f["escala"])
	_visual.esconder_cabeca(id)
	_fp_yaw = Fixo.para_rad(u.yaw) - PI
	_fp_pitch = -0.1
	_cam.ativa = false
	_cam.fov = 78.0
	_cam.near = 0.3
	if _auto == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_hud.modo_fp(true)
	_hud.avisar("Você é o %s" % u.f["titulo"], Times.clara(u.time), 1.5)
	Som.tocar("equipar", null, -4.0)


func _sair_fp(id: int, caiu: bool) -> void:
	if _heroi != id and _heroi != -1:
		return
	_heroi = -1
	_visual.mostrar_cabeca()
	var pos := _visual.posicao(id, 1.0)
	_cam.ativa = true
	_cam.fov = 50.0
	_cam.near = 0.05
	_cam.posicionar(pos, _fp_yaw, 0.6, 16.0, true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.modo_fp(false)
	if caiu:
		_hud.avisar("Seu soldado caiu!", Color("#ff6a4a"), 2.0)
		Som.tocar("jogador_morte", null, -4.0)


func _yaw_para_inimigo() -> float:
	if _heroi < 0:
		return _fp_yaw
	var u := _sim.unidades[_heroi]
	var alvo := _sim._procurar_alvo(u)
	if alvo < 0:
		return _fp_yaw
	var t := _sim.unidades[alvo]
	# câmera olha para -Z: yaw da câmera = ângulo da direção + PI
	return atan2(float(t.x - u.x), float(t.z - u.z)) + PI


func _ao_fim(vencedor: int) -> void:
	if fase == Fase.FIM:
		return
	fase = Fase.FIM
	_t_fase = 0.0
	if _heroi >= 0:
		_soltar = true
		_sair_fp(_heroi, false)
	Som.combate(0.0)
	get_tree().create_timer(2.2).timeout.connect(_mostrar_resultado.bind(vencedor))
	if _auto == "pvp":
		print("RESULTADO_PVP vencedor=%d tick=%d hash=%d dessincronias=%d peer=%d" % [vencedor, _sim.tick, _sim.hash_estado(), _dessincronias, _local])


func _mostrar_resultado(vencedor: int) -> void:
	var titulo := "EMPATE"
	var cor := Estilo.TEXTO
	var sub := "Os dois exércitos caíram."
	if vencedor != BatalhaSim.EMPATE:
		cor = Times.clara(vencedor)
		sub = "O %s venceu a batalha." % Times.NOMES_EXERCITO[vencedor]
		if rede:
			titulo = "VITÓRIA" if vencedor == _meu_time else "DERROTA"
			if vencedor != _meu_time:
				cor = Color("#ff8a7a")
		else:
			titulo = "VITÓRIA"
	var botoes: Array = []
	if rede:
		if Rede.eh_anfitriao():
			botoes = [["revanche", "REVANCHE", true], ["sala", "VOLTAR À SALA", false], ["menu", "SAIR", false]]
		else:
			botoes = [["texto", "Aguardando o anfitrião…", false], ["menu", "SAIR", false]]
	else:
		botoes = [["revanche", "REVANCHE", true], ["nova", "NOVA BATALHA", false], ["menu", "MENU", false]]
	_hud.mostrar_resultado(titulo, cor, sub, _sim, botoes)
	Som.tocar("titulo", null, -4.0)


func _botao_resultado(id: String) -> void:
	match id:
		"revanche":
			if rede:
				Rede.revanche()
			else:
				Jogo.semente = randi_range(1, 999_999)
				Jogo.trocar_cena(Jogo.CENA_BATALHA)
		"nova":
			Jogo.ultimo_exercito = []
			Jogo.trocar_cena(Jogo.CENA_BATALHA)
		"sala":
			Rede.voltar_ao_lobby()
		"menu":
			_ir_menu()
		"continuar":
			_fechar_pausa()


func _jogador_saiu(peer: int) -> void:
	if fase == Fase.PREPARACAO:
		_atualizar_status()
		_hud.visible = true
		_hud.avisar("Um comandante saiu da partida.", Color("#ff8a6a"), 2.5)
		return
	if fase == Fase.BATALHA:
		_acabou_por_saida = true
		_laco.parar()
		fase = Fase.FIM
		if _heroi >= 0:
			_sair_fp(_heroi, false)
		_hud.mostrar_resultado("PARTIDA INTERROMPIDA", Estilo.TEXTO, "Um comandante se desconectou.", _sim,
			[["sala", "VOLTAR À SALA", true], ["menu", "SAIR", false]] if Rede.eh_anfitriao() else [["menu", "SAIR", true]])


func _ir_menu() -> void:
	_laco.parar()
	if rede:
		Rede.sair()
	Jogo.trocar_cena(Jogo.CENA_MENU)


# --- Pausa -----------------------------------------------------------------------------------

func _abrir_pausa() -> void:
	if _pausa:
		return
	if not rede:
		_laco.pausado = true
	_pausa = ColorRect.new()
	(_pausa as ColorRect).color = Color(0, 0, 0, 0.55)
	_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(_pausa)
	_pausa.position = Vector2.ZERO
	_pausa.size = Vector2(1920, 1080)
	var vb := VBoxContainer.new()
	vb.position = Vector2(960 - 170, 380)
	vb.custom_minimum_size = Vector2(340, 0)
	vb.add_theme_constant_override("separation", 12)
	_pausa.add_child(vb)
	var t := Estilo.rotulo("PAUSA" if not rede else "MENU", 64, Estilo.F_TITULO, Estilo.TEXTO, 6)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var c := Estilo.botao("CONTINUAR", true)
	c.pressed.connect(_fechar_pausa)
	vb.add_child(c)
	var s := Estilo.botao("SAIR DA PARTIDA")
	s.pressed.connect(_ir_menu)
	vb.add_child(s)
	if rede:
		vb.add_child(Estilo.rotulo("No PvP a batalha continua enquanto o menu está aberto.", 15, Estilo.F_ITALICO, Estilo.SUAVE))


func _fechar_pausa() -> void:
	if _pausa:
		_pausa.queue_free()
		_pausa = null
	_laco.pausado = false


# --- Entrada ----------------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	match fase:
		Fase.PREPARACAO: _entrada_prep(e)
		Fase.BATALHA: _entrada_batalha(e)


func _entrada_prep(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		var p = _cam.ponto_no_chao(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_pincel = mb.pressed
			if mb.pressed and p != null:
				_colocar(p)
				_ultimo_pincel = p
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_apagando = mb.pressed
			if mb.pressed and p != null:
				_remover_perto(p, 1.4)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_9:
			_selecionar_indice(k - KEY_1)
		elif k == KEY_0:
			_selecionar_indice(9)
		elif k == KEY_MINUS:
			_selecionar_indice(10)
		elif k == KEY_G:
			_prep.ciclar_formacao()
		elif k == KEY_TAB:
			_trocar_time_edit()
		elif k == KEY_SPACE or k == KEY_ENTER:
			_apertar_pronto()
		elif k == KEY_ESCAPE:
			_ir_menu()


func _selecionar_indice(i: int) -> void:
	if i < TiposUnidade.ORDEM.size():
		_prep.escolher(TiposUnidade.ORDEM[i])


func _entrada_batalha(e: InputEvent) -> void:
	if _heroi >= 0:
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm := e as InputEventMouseMotion
			_fp_yaw -= mm.relative.x * 0.0024 * Jogo.sensibilidade
			_fp_pitch = clampf(_fp_pitch - mm.relative.y * 0.0024 * Jogo.sensibilidade, -1.3, 1.2)
		elif e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_atk = true
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e is InputEventKey and e.pressed and not e.echo:
			var k := (e as InputEventKey).physical_keycode
			if k == KEY_F or k == KEY_ESCAPE:
				_soltar = true
		return
	if e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var p = _cam.ponto_no_chao((e as InputEventMouseButton).position)
		if p != null:
			var id := _visual.unidade_perto(p, 2.0)
			_cam.seguir = _visual.rig(id) if id >= 0 else null
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		match k:
			KEY_F:
				var p = _cam.ponto_no_chao(get_viewport().get_mouse_position())
				var id := -1
				var time := -1 if not rede else _meu_time
				if p != null:
					id = _visual.unidade_perto(p, 3.0, time)
				if id < 0:
					id = _visual.unidade_perto(_cam.foco, 30.0, time)
				if id >= 0:
					_possuir = id
				else:
					_hud.avisar("Nenhum soldado seu por perto.", Estilo.SUAVE, 1.2)
			KEY_ESCAPE:
				if _pausa:
					_fechar_pausa()
				else:
					_abrir_pausa()
			KEY_P:
				if not rede:
					if _pausa:
						_fechar_pausa()
					else:
						_abrir_pausa()
			KEY_MINUS, KEY_KP_SUBTRACT:
				if not rede:
					_vel_idx = maxi(0, _vel_idx - 1)
					_laco.velocidade = VELOCIDADES[_vel_idx]
			KEY_EQUAL, KEY_KP_ADD:
				if not rede:
					_vel_idx = mini(VELOCIDADES.size() - 1, _vel_idx + 1)
					_laco.velocidade = VELOCIDADES[_vel_idx]
			KEY_H:
				_visual._aneis.visible = not _visual._aneis.visible


# --- Laço --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_t_fase += delta
	match fase:
		Fase.PREPARACAO:
			_process_prep()
		Fase.BATALHA, Fase.FIM:
			if _sim:
				_visual.atualizar(_laco.alpha(), delta)
				if fase == Fase.BATALHA:
					var vel := "" if rede or _vel_idx == 2 else "%sx" % str(VELOCIDADES[_vel_idx])
					if _laco.pausado:
						vel = "PAUSA"
					_hud.atualizar(_sim, [], vel)
					_intensidade = move_toward(_intensidade, 0.25, delta * 0.08)
					Som.combate(_intensidade)
				if _heroi >= 0:
					_camera_fp()
	_auto_passo()


func _process_prep() -> void:
	var p = _cam.ponto_no_chao(get_viewport().get_mouse_position())
	if p == null:
		_cursor.visible = false
		return
	_cursor.visible = not _pronto
	var tipo := _prep.tipo_atual
	var r: int = TiposUnidade.ficha(tipo)["raio"]
	var ok := Exercito.na_zona(_time_edit, roundi(p.x * 1000.0), roundi(p.z * 1000.0))
	var esc := r * MM * 2.3
	_cursor.scale = Vector3(esc, 1, esc)
	_cursor.position = Vector3(p.x, 0.05, p.z)
	var cor := Times.cor(_time_edit) if ok else Color("#ff3a2a")
	_cursor.material_override = _material_cursor(cor)
	if _pincel and not _pronto:
		var passo := (r * 2 + 350) * MM * (2.2 if _prep.formacao > 1 else 1.0)
		if Vector2(p.x - _ultimo_pincel.x, p.z - _ultimo_pincel.z).length() >= passo:
			_colocar(p)
			_ultimo_pincel = p
	if _apagando:
		_remover_perto(p, 1.4)


var _mat_cursor: StandardMaterial3D


func _material_cursor(cor: Color) -> StandardMaterial3D:
	if _mat_cursor == null:
		_mat_cursor = StandardMaterial3D.new()
		_mat_cursor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_cursor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_cursor.albedo_texture = _textura_anel()
	_mat_cursor.albedo_color = Color(cor.r * 1.5, cor.g * 1.5, cor.b * 1.5, 1.0)
	return _mat_cursor


func _camera_fp() -> void:
	var r := _visual.rig(_heroi)
	if r == null:
		return
	var frente := Vector3(-sin(_fp_yaw), 0, -cos(_fp_yaw))
	var esc: float = _sim.unidades[_heroi].f["escala"]
	_cam.global_position = r.global_position + Vector3(0, _fp_altura, 0) + frente * (0.32 * esc + float(_sim.unidades[_heroi].f["raio"]) * MM * 0.25)
	_cam.rotation = Vector3(_fp_pitch, _fp_yaw, 0)
	_hud.atualizar_fp(_sim.unidades[_heroi])


# --- Testes automáticos ---------------------------------------------------------------------------

func _auto_montar() -> void:
	if fase != Fase.PREPARACAO:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + _local * 77 + Jogo.semente
	var times := [_meu_time] if rede else [0, 1]
	for time: int in times:
		_time_edit = time
		var tentativas := 0
		while tentativas < 400:
			tentativas += 1
			var rest := _restante(time)
			if rest >= 0 and rest < 6:
				break
			if rest < 0 and _gasto(time) > 900:
				break
			var tipo: String = TiposUnidade.ORDEM[rng.randi() % TiposUnidade.ORDEM.size()]
			var zr := Exercito.zona_m(time)
			var x := roundi(rng.randf_range(zr.position.x * 0.6, (zr.position.x + zr.size.x) * 0.6) * 1000.0)
			var z := roundi(rng.randf_range(zr.position.y, zr.position.y + zr.size.y) * 1000.0)
			_adicionar(tipo, x, z, time)
	_time_edit = _meu_time
	_atualizar_prep_ui()
	var espera := 2.5 if _captura != "" else 0.5
	get_tree().create_timer(espera).timeout.connect(func() -> void:
		await _capturar("prep")
		_apertar_pronto())


func _auto_passo() -> void:
	if _auto == "":
		return
	if fase == Fase.BATALHA:
		if _t_fase > 5.0 and _heroi < 0 and not has_meta("assumiu"):
			set_meta("assumiu", true)
			_capturar("batalha")
			var melhor := -1
			var melhor_d := INF
			for u in _sim.unidades:
				if u.viva and u.time == _meu_time and u.f["proj"] == 0:
					var d := absf(u.z * MM)
					if d < melhor_d:
						melhor_d = d
						melhor = u.id
			if melhor >= 0:
				_possuir = melhor
		if _heroi >= 0 and not has_meta("fp_captura") and _t_fase > 9.0:
			set_meta("fp_captura", true)
			_capturar("fp")
	elif fase == Fase.FIM and _t_fase > 4.0 and not has_meta("saindo"):
		set_meta("saindo", true)
		_capturar("fim")
		get_tree().create_timer(0.5).timeout.connect(func() -> void: get_tree().quit())
	if _t > 240.0:
		print("AUTO: tempo esgotado")
		get_tree().quit()


func _capturar(nome: String) -> void:
	if _captura == "" or _capturas_feitas.has(nome):
		return
	_capturas_feitas[nome] = true
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var caminho := "%s_%s.png" % [_captura.trim_suffix(".png"), nome]
	img.save_png(caminho)
	print("captura: ", caminho)
